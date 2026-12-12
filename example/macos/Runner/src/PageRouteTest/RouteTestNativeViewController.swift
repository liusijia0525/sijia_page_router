import AppKit
import sijia_page_router
import sijia_base_kit

final class RouteTestNativeViewController: JJNativeViewController {
    private nonisolated static let TAG = "PageRouter"
    private nonisolated static let TAG1 = "SJRouteHost"

    private var resultCount = 0
    private var scheduledAutoReturn = false
    private var openedMixedRoute = false
    private let resultLabel = NSTextField(labelWithString: "已发送结果 0 次")

    override func loadView() {
        let request = getRouteRequest()
        let heading = (request.body["mixedRouteStep"] as? String).map { "Native \($0)\n" } ?? ""
        let pageInfo = NSTextField(wrappingLabelWithString: "\(heading)\(request.url)\n\(getPageId())\n\(String(describing: request.allQuery))")
        let sendButton = NSButton(title: "发送 native-result", target: self, action: #selector(sendResult))
        let pushFlutterButton = NSButton(title: "打开 Flutter 窗口", target: self, action: #selector(pushFlutter))
        let pushNativeButton = NSButton(title: "打开 Native 窗口", target: self, action: #selector(pushNative))
        let closeButton = NSButton(title: "关闭原生页面", target: self, action: #selector(closePage))
        let stack = NSStackView(views: [pushFlutterButton, pushNativeButton, pageInfo, resultLabel, sendButton, closeButton])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false

        let container = NSView()
        container.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: container.topAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: container.trailingAnchor, constant: -24),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: container.bottomAnchor, constant: -24)
        ])
        view = container
    }

    override func viewDidAppear() {
        super.viewDidAppear()
        openNextMixedRoute()
        let request = getRouteRequest()
        guard !scheduledAutoReturn, let milliseconds = request.body["autoReturnMillis"] as? NSNumber else { return }
        scheduledAutoReturn = true
        let delay = min(30_000, max(0, milliseconds.doubleValue)) / 1000
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            guard let self, self.view.window != nil else { return }
            let count = (self.getRouteRequest().body["callbackCount"] as? NSNumber)?.intValue ?? 1
            for _ in 0..<min(100, max(0, count)) { self.sendResult() }
            self.closePage()
        }
    }

    private func openNextMixedRoute() {
      guard !openedMixedRoute,
            let arguments = getRouteRequest().body["mixedRouteNext"] as? [AnyHashable: Any] else { return }
      let request = SJPageRouteRequest(callArguments: arguments)
      guard request.isFlutter() else { return }
      openedMixedRoute = true
      request.fromPageId = getPageId()
      DispatchQueue.main.async { [weak self] in
        guard let self, self.isViewLoaded, self.view.window != nil else { return }
        JJPageRouter.open(request)
      }
    }

    @objc private func pushFlutter() {
        JJPageRouter.open(url: "sijia://flutter/test", body: nil, fromPageId: getPageId(), fromFuncId: nil)
    }

    @objc private func pushNative() {
        JJPageRouter.open(url: "sijia://native/test", body: nil, fromPageId: getPageId(), fromFuncId: nil)
    }

    @objc private func sendResult() {
        let request = getRouteRequest()
        let info: [String: Any] = ["token": request.body["token"] ?? NSNull(), "value": 42, "index": resultCount]
        resultCount += 1
        resultLabel.stringValue = "已发送结果 \(resultCount) 次"
        if let sourceId = request.fromPageId, let source = SJPageManager.shared().hostPage(for: sourceId) {
            source.onResult(withName: "native-result", info: info, pageRouteRequest: request)
        } else if let callback = request.onResult {
            callback("native-result", info)
        } else {
            SJLogUtils.logE("ERROR native-result has no source page", extra: nil, tag: RouteTestNativeViewController.TAG, tag1: RouteTestNativeViewController.TAG1, tag2: "", tag3: "")
        }
    }

    override func onResult(withName name: String, info: [AnyHashable: Any]?, pageRouteRequest: SJPageRouteRequest?) {
        super.onResult(withName: name, info: info, pageRouteRequest: pageRouteRequest)
        SJLogUtils.logI("native received result id=\(getPageId()) name=\(name) fromPageId=\(pageRouteRequest?.fromPageId ?? "") fromFuncId=\(pageRouteRequest?.fromFuncId ?? "") info=\(String(describing: info))", extra: nil, tag: RouteTestNativeViewController.TAG, tag1: RouteTestNativeViewController.TAG1, tag2: "", tag3: "")
    }

    @objc private func closePage() {
        close(true)
    }
}
