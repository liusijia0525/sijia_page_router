@preconcurrency import FlutterMacOS
import AppKit
import sijia_invoke
import sijia_page_router
import sijia_base_kit

/// The Dart example test channel tracks engines and controllers without retaining them.
@MainActor
final class RouteTestChannel: SJMethodChannel {
  private nonisolated static let TAG = "PageRouter"
  private nonisolated static let TAG1 = "SJRouteHost"

  private final class WeakObject {
    weak var value: AnyObject?
    init(_ value: AnyObject) { self.value = value }
  }

  static let shared = RouteTestChannel(sessionId: UUID())

  private static let channelName = "sijia_page_router_example/host"
  private var engines: [String: WeakObject] = [:]
  private var controllers: [String: WeakObject] = [:]
  private var eventCount = 0
  private var reportCount = 0
  private var sessionFailures: [[String: Any]] = []
  private let sessionDirectory: URL

  private init(sessionId: UUID) {
    sessionDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
      .appendingPathComponent("route-tests", isDirectory: true)
      .appendingPathComponent(sessionId.uuidString, isDirectory: true)
    super.init(name: Self.channelName)
    do {
      try FileManager.default.createDirectory(at: sessionDirectory, withIntermediateDirectories: true)
    } catch {
      log("ERROR creating report directory: \(error.localizedDescription)")
    }
  }

  private func track(_ controller: NSViewController, pageId: String, manager: SJPageManager) {
    if controllers[pageId]?.value !== controller {
      controllers[pageId] = WeakObject(controller)
    }
    if let engine = manager.engine(pageId), engines[pageId]?.value !== engine {
      engines[pageId] = WeakObject(engine)
    }
  }

  // MARK: - SJMethodChannel

  override nonisolated func onMethodCall(
    _ method: String, arguments: [AnyHashable: Any], result: @escaping FlutterResult
  ) {
    // SJMethodChannelRegistrar 在主线程分发，回调和参数仅在这次同步调用内使用。
    nonisolated(unsafe) let channel = self
    nonisolated(unsafe) let arguments = arguments
    nonisolated(unsafe) let result = result
    MainActor.assumeIsolated {
      let payload = arguments["payload"] ?? NSNull()
      switch method {
      case "bootstrap":
        guard let pageId = arguments["pageId"] as? String, !pageId.isEmpty else {
          result(FlutterError(code: "invalid_arguments", message: "A page ID is required.", details: nil))
          return
        }
        channel.bootstrap(pageId: pageId, result: result)
      case "snapshot":
        result(channel.snapshot())
      case "diagnostic":
        guard let args = payload as? [String: Any],
              let action = args["action"] as? String,
              let pageId = args["pageId"] as? String,
              let page = SJPageManager.shared().page(for: pageId) as? NSViewController, page.isViewLoaded,
              let window = page.view.window else {
          result(FlutterError(code: "window_not_found", message: "The requested page has no window.", details: nil))
          return
        }
        switch action {
        case "closeWindow":
          window.performClose(nil)
          result(["closed": !window.isVisible])
        case "showWindow":
          channel.show(window)
          result(["shown": window.isVisible])
        case "commitTrackpadBack":
          result(channel.commitTrackpadBack(on: page, in: window))
        default:
          result(FlutterMethodNotImplemented)
        }
      case "recordEvent":
        channel.recordEvent(payload, result: result)
      case "finish":
        channel.finish(payload, result: result)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func show(_ window: NSWindow) {
    if !NSApp.isActive {
      if #available(macOS 14.0, *) {
        NSApp.activate()
      } else {
        NSApp.activate(ignoringOtherApps: true)
      }
    }
    window.orderFrontRegardless()
    window.makeKeyAndOrderFront(nil)
  }

  private func commitTrackpadBack(on page: NSViewController, in window: NSWindow) -> [String: Any] {
    guard NSApp.isActive, window.isKeyWindow else {
      show(window)
      return ["status": "waitingForFocus", "appActive": NSApp.isActive, "windowKey": window.isKeyWindow]
    }
    let selector = NSSelectorFromString(page is SJFlutterViewController ? "popFlutterPage" : "pop")
    guard window.contentViewController === page, window.attachedSheet == nil,
          page.responds(to: selector), page.responds(to: NSSelectorFromString("trackpadBackGesture")),
          page.value(forKey: "trackpadBackGesture") != nil,
          page.responds(to: NSSelectorFromString("canPop")), page.value(forKey: "canPop") as? Bool == true else {
      return ["status": "unavailable"]
    }
    // 测试侧提交已识别手势的返回回调，页面退出由 Dart 等待并验证。
    _ = page.perform(selector)
    return ["status": "submitted"]
  }

  private func bootstrap(pageId: String, result: FlutterResult) {
    let manager = SJPageManager.shared()
      guard let controller = manager.page(for: pageId) as? SJFlutterViewController else {
      result(FlutterError(code: "page_not_registered", message: "No page is registered for this engine.", details: pageId))
      return
    }
    let actualPageId = controller.getPageId()
    track(controller, pageId: actualPageId, manager: manager)
    let isRoot = controller === JJPageRouter.shared.rootViewController
    let autoRun = isRoot ? ProcessInfo.processInfo.environment["SJ_ROUTER_AUTORUN"] ?? "" : ""
    result([
      "pageId": actualPageId, "pageRouteRequest": controller.getRouteRequest().toMap(), "nativeRouting": true, "platform": "macOS",
      "autoRun": !autoRun.isEmpty && autoRun != "0",
      "autoRunCase": autoRun == "1" ? "" : autoRun
    ])
  }

  private func recordEvent(_ payload: Any, result: FlutterResult) {
    do {
      try appendEvent(payload)
      result(nil)
    } catch {
      result(FlutterError(code: "event_write_failed", message: error.localizedDescription, details: nil))
    }
  }

  private func finish(_ payload: Any, result: FlutterResult) {
    do {
      // Keep every manual rerun in this session instead of replacing a prior report.
      reportCount += 1
      let reportName = "report-\(reportCount).json"
      let reportURL = sessionDirectory.appendingPathComponent(reportName)
      let data = try JSONSerialization.data(withJSONObject: payload,
                                            options: [.prettyPrinted, .sortedKeys, .fragmentsAllowed])
      try data.write(to: reportURL, options: .withoutOverwriting)
      log("finished report=\(reportURL.path) snapshot=\(snapshot())")
      result(nil)
    } catch {
      result(FlutterError(code: "report_write_failed", message: error.localizedDescription, details: nil))
    }
  }

  private func snapshot() -> [String: Any] {
    let manager = SJPageManager.shared()
    let pages: [[String: Any]] = manager.getAllPages().compactMap { controller in
      guard let page = controller as? SJPage else { return nil }
      let pageId = page.getPageId()
      track(controller, pageId: pageId, manager: manager)
      let flutterRoutes = (controller as? SJFlutterViewController)?.flutterRouteList as? [SJFlutterRoute] ?? []
      let routes = flutterRoutes.map { $0.pageName }
      let window = controller.isViewLoaded ? controller.view.window : nil
      return ["pageId": pageId, "url": page.getRouteRequest().url,
              "kind": controller is SJFlutterViewController ? "flutter" : "native", "routes": routes,
              "request": page.getRouteRequest().toMap(),
              "windowNumber": window?.windowNumber ?? -1,
              "windowVisible": window?.isVisible == true,
              "engineBound": (controller as? SJFlutterViewController).map { manager.engine(pageId)?.viewController === $0 } ?? false]
    }
    let pageIds = controllers.keys.sorted()
    let engineInstances = Set(pageIds.compactMap { manager.engine($0).map { ObjectIdentifier($0) } })
    let topController = JJPageRouter.shared.topViewController
    return [
      "pages": pages,
      "engineIds": pageIds.filter { manager.engine($0) != nil },
      "engineInstanceCount": engineInstances.count,
      "engineAliveIds": pageIds.filter { engines[$0]?.value != nil },
      "controllerAliveIds": pageIds.filter { controllers[$0]?.value != nil },
      "sessionFailures": sessionFailures,
      "isTransitioning": false,
      "topId": (topController as? SJPage)?.getPageId() ?? ""
    ]
  }

  private func appendEvent(_ event: Any) throws {
    guard eventCount < 10_000 else {
      throw NSError(domain: "RouteTestChannel", code: 1,
                    userInfo: [NSLocalizedDescriptionKey: "This test session reached its 10000 event limit."])
    }
    let url = sessionDirectory.appendingPathComponent("events.jsonl")
    var data = try JSONSerialization.data(withJSONObject: event, options: [.sortedKeys, .fragmentsAllowed])
    data.append(0x0A)
    if !FileManager.default.fileExists(atPath: url.path) {
      try data.write(to: url, options: .withoutOverwriting)
    } else {
      let file = try FileHandle(forWritingTo: url)
      defer { try? file.close() }
      try file.seekToEnd()
      try file.write(contentsOf: data)
    }
    eventCount += 1
    // Aggregate failures across isolates only after their source event was saved.
    if let entry = event as? [String: Any], entry["event"] as? String == "check",
       entry["passed"] as? Bool == false {
      sessionFailures.append(entry)
    }
  }

  private func log(_ message: String) { SJLogUtils.logI("\(message)", extra: nil, tag: RouteTestChannel.TAG, tag1: RouteTestChannel.TAG1, tag2: "", tag3: "") }
}
