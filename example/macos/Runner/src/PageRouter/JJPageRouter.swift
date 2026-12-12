import AppKit
import sijia_base_kit
import sijia_page_router

protocol JJRouteInterceptor: AnyObject {
    func intercept(_ request: SJPageRouteRequest) -> Bool
}

@MainActor
final class JJPageRouter: NSObject {
    private nonisolated static let TAG = "PageRouter"
    private nonisolated static let TAG1 = "JJPageRouter"

    private struct Page {
        let controller: NSViewController & SJPage
        let window: NSWindow
    }

    static let shared = JJPageRouter()

    private let interceptors = NSHashTable<AnyObject>.weakObjects()
    private var pages: [Page] = []
    private weak var rootWindow: NSWindow?
    private weak var lastFocusedWindow: NSWindow?
    private var isTerminating = false

    var rootViewController: NSViewController? { rootWindow?.contentViewController }
    var topViewController: NSViewController? { currentPage?.controller }

    private var currentPage: Page? {
        if let page = pages.first(where: { $0.window === NSApp.keyWindow && !$0.window.isMiniaturized }) {
            return page
        }
        if let page = pages.first(where: { $0.window === lastFocusedWindow && !$0.window.isMiniaturized }) {
            return page
        }
        return pages.last { !$0.window.isMiniaturized }
    }

    private override init() {
        super.init()
        interceptors.add(JJWebWhiteList.shared)
    }

    // MARK: - Root window

    func install(in window: NSWindow? = nil) -> Bool {
        guard !isTerminating else { return false }
        guard rootWindow == nil else { return true }
        let request = SJPageRouteRequest(url: "sijia://flutter/main")
        guard let root = JJFlutterViewController(pageRouteRequest: request) else {
            return false
        }
        let window = window ?? JJWindowFactory.makeWindow(for: request)
        rootWindow = window
        register(root, in: window)
        return true
    }

    func backToRoot() {
        guard install(), let rootWindow else { return }
        focus(rootWindow)
    }

    // MARK: - Window lifecycle

    private func register(_ controller: NSViewController & SJPage, in window: NSWindow) {
        window.delegate = self
        window.tabbingMode = .disallowed
        pages.append(Page(controller: controller, window: window))
        JJWindowFactory.install(controller, in: window)
    }

    private func focus(_ window: NSWindow) {
        if window.isMiniaturized { window.deminiaturize(nil) }
        lastFocusedWindow = window
        window.makeKeyAndOrderFront(nil)
        refreshFlutterVisibility(in: window)
    }

    private func refreshFlutterVisibility(in window: NSWindow) {
        guard !isTerminating, window.isKeyWindow, window.occlusionState.contains(.visible),
              NSApp.occlusionState.contains(.visible),
              let page = window.contentViewController as? SJFlutterViewController else { return }
        // 换回已打开的窗口时，应用的遮挡状态可能没有产生新的通知。
        let notification = Notification(name: NSApplication.didChangeOcclusionStateNotification, object: NSApp)
        SJPageManager.shared().engine(page.getPageId())?.handleDidChangeOcclusionState(notification)
    }

    func close(pageId: String, animated: Bool) {
        guard let window = pages.first(where: { $0.controller.getPageId() == pageId })?.window else { return }
        if !animated { window.animationBehavior = .none }
        window.close()
    }

    func closeWindowsForTermination() {
        isTerminating = true
        for window in pages.reversed().map(\.window) {
            window.animationBehavior = .none
            window.close()
        }
    }

    // MARK: - Native entry points

    @objc static func open(_ request: SJPageRouteRequest) {
        if request.fromPageId == nil {
            request.fromPageId = shared.currentPage?.controller.getPageId()
        }
        shared.open(request)
    }

    @objc public static func open(url: String) {
        open(SJPageRouteRequest(url: url))
    }

    @objc public static func open(url: String, body: [AnyHashable: Any]?) {
        open(SJPageRouteRequest(url: url, body: body))
    }

    @objc public static func open(url: String, body: [AnyHashable: Any]?, fromPageId: String?, fromFuncId: String?) {
        let request = SJPageRouteRequest(url: url, body: body)
        request.fromPageId = fromPageId
        request.fromFuncId = fromFuncId
        open(request)
    }
}

extension JJPageRouter: NSWindowDelegate {
    func windowDidBecomeKey(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        lastFocusedWindow = window
        refreshFlutterVisibility(in: window)
    }

    func windowDidChangeOcclusionState(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        refreshFlutterVisibility(in: window)
    }

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow,
              let index = pages.firstIndex(where: { $0.window === window }) else { return }
        let page = pages.remove(at: index)
        if lastFocusedWindow === window {
            lastFocusedWindow = nil
        }
        if rootWindow === window {
            rootWindow = nil
        }
        (page.controller as? SJFlutterViewController)?.notifyPageDisappear()
        window.contentViewController = nil
    }
}

extension JJPageRouter: @preconcurrency SJPageRouteBridgeDelegate {

    private func makeViewController(for request: SJPageRouteRequest) -> (NSViewController & SJPage)? {
        if request.isWeb() {
            guard let target = JJWebWhiteList.webURL(for: request), let url = URL(string: target) else { return nil }
            let controller = JJWebViewController(pageRouteRequest: request)
            controller.url = url
            return controller
        }
        if request.isFlutter() {
            let controller = JJFlutterViewController(pageRouteRequest: request)
            if controller == nil {
                SJLogUtils.logE("Flutter engine failed to start for \(request.url)", extra: nil, tag: JJPageRouter.TAG, tag1: JJPageRouter.TAG1, tag2: "", tag3: "")
            }
            return controller
        }
        return JJPageFactory.createNativeViewController(pageRouteRequest: request)
    }

    private func applyBackground(to controller: NSViewController, for request: SJPageRouteRequest) {
        let options = request.options
        let color: NSColor
        if options.pageBgClear {
            color = .clear
        } else {
            color = options.pageBgColor.isEmpty ? .white : SJColor.color(with: options.pageBgColor) ?? .white
        }
        if let flutter = controller as? SJFlutterViewController {
            flutter.backgroundColor = color
        } else {
            controller.view.wantsLayer = true
            controller.view.layer?.backgroundColor = color.cgColor
        }
    }

    // MARK: - Route lookup and navigation

    func open(_ request: SJPageRouteRequest) {
        guard !isTerminating else { return }
        SJLogUtils.logI("open", extra: String(describing: request.toMap()), tag: JJPageRouter.TAG, tag1: JJPageRouter.TAG1, tag2: "", tag3: "")
        for interceptor in interceptors.allObjects {
            if (interceptor as? JJRouteInterceptor)?.intercept(request) == true {
                return
            }
        }

        guard let controller = makeViewController(for: request) else { return }
        applyBackground(to: controller, for: request)
        let window = JJWindowFactory.makeWindow(for: request)
        register(controller, in: window)
        focus(window)
    }

    func close(forPageURL pageURL: String, animated: Bool) {
        guard let id = find(forPageURL: pageURL) else { return }
        close(pageId: id, animated: animated)
    }

    func close(forPageList pageList: [String], animated: Bool) {
        let pageIds = pageList.compactMap { find(forPageURL: $0) }
        var closedIds = Set<String>()
        for pageId in pageIds where closedIds.insert(pageId).inserted {
            close(pageId: pageId, animated: animated)
        }
    }

    func back(toPageURL pageURL: String, animated _: Bool) {
        guard let page = page(forURL: pageURL) else { return }
        focus(page.window)
    }

    func find(forPageURL pageURL: String) -> String? {
        page(forURL: pageURL)?.controller.getPageId()
    }

    private func page(forURL pageURL: String) -> Page? {
        guard !pageURL.isEmpty else { return nil }
        let route = SJPageRouteRequest(url: pageURL).urlHeadPart
        return pages.last { $0.controller.getRouteRequest().urlHeadPart == route }
    }
}
