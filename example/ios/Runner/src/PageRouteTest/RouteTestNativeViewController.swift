import UIKit
import sijia_page_router
import sijia_base_kit

@MainActor
final class RouteTestNativeViewController: JJNativeViewController {
  private nonisolated static let TAG = "PageRouter"
  private nonisolated static let TAG1 = "SJRouteHost"

  private var resultCount = 0
  private var scheduledAutoReturn = false
  private var openedMixedRoute = false
  private let resultLabel = UILabel()

  override func viewDidLoad() {
    super.viewDidLoad()
    let request = getRouteRequest()
    title = (request.body["mixedRouteStep"] as? String).map { "Native \($0)" } ?? "UIKit Native Page"
    view.backgroundColor = .systemBackground
    let description = UILabel()
    description.numberOfLines = 0
    description.font = .monospacedSystemFont(ofSize: 13, weight: .regular)
    let parameters = (try? JSONSerialization.data(withJSONObject: request.allQuery, options: [.prettyPrinted, .sortedKeys]))
      .flatMap { String(data: $0, encoding: .utf8) } ?? String(describing: request.allQuery)
    description.text = "id: \(getPageId())\n\nurl: \(request.url)\n\n\(parameters)"
    resultLabel.text = "Sent results: 0"
    let pushFlutterButton = UIButton(type: .system)
    pushFlutterButton.setTitle("手动 Push Flutter", for: .normal)
    pushFlutterButton.addTarget(self, action: #selector(pushFlutter), for: .touchUpInside)
    let pushNativeButton = UIButton(type: .system)
    pushNativeButton.setTitle("手动 Push Native", for: .normal)
    pushNativeButton.addTarget(self, action: #selector(pushNative), for: .touchUpInside)
    let resultButton = UIButton(type: .system)
    resultButton.setTitle("Send native-result (repeatable)", for: .normal)
    resultButton.addTarget(self, action: #selector(sendResult), for: .touchUpInside)
    let closeButton = UIButton(type: .system)
    closeButton.setTitle("Close native page", for: .normal)
    closeButton.addTarget(self, action: #selector(closePage), for: .touchUpInside)
    navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Close", style: .plain, target: self, action: #selector(closePage))
    let stack = UIStackView(arrangedSubviews: [pushFlutterButton, pushNativeButton, description, resultLabel, resultButton, closeButton])
    stack.axis = .vertical
    stack.spacing = 20
    stack.translatesAutoresizingMaskIntoConstraints = false
    let scroll = UIScrollView()
    scroll.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(scroll)
    scroll.addSubview(stack)
    NSLayoutConstraint.activate([
      scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
      scroll.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
      scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
      scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
      stack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 24),
      stack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -24),
      stack.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor, constant: 20),
      stack.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor, constant: -20),
      stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -40)
    ])
  }

  override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    openNextMixedRoute()
    guard !scheduledAutoReturn,
          let milliseconds = getRouteRequest().body["autoReturnMillis"] as? NSNumber else { return }
    scheduledAutoReturn = true
    let delay = min(30_000, max(0, milliseconds.doubleValue)) / 1000
    DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
      guard let self, self.viewIfLoaded?.window != nil else { return }
      let requested = (self.getRouteRequest().body["callbackCount"] as? NSNumber)?.intValue ?? 1
      for _ in 0..<min(100, max(0, requested)) { self.sendResult() }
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
    resultLabel.text = "Sent results: \(resultCount)"
    SJLogUtils.logI("native-result id=\(getPageId()) fromPageId=\(request.fromPageId ?? "") fromFuncId=\(request.fromFuncId ?? "") info=\(info)", extra: nil, tag: RouteTestNativeViewController.TAG, tag1: RouteTestNativeViewController.TAG1, tag2: "", tag3: "")
      if let source = request.fromPageId, let page = SJPageManager.shared().page(for: source) {
      page.onResult(withName: "native-result", info: info, pageRouteRequest: request)
    } else if let callback = request.onResult {
      callback("native-result", info)
    } else {
      SJLogUtils.logE("ERROR native-result has no source page", extra: nil, tag: RouteTestNativeViewController.TAG, tag1: RouteTestNativeViewController.TAG1, tag2: "", tag3: "")
    }
  }

  @objc private func closePage() {
    SJLogUtils.logI("close native id=\(getPageId())", extra: nil, tag: RouteTestNativeViewController.TAG, tag1: RouteTestNativeViewController.TAG1, tag2: "", tag3: "")
    close(true)
  }

  override func onResult(withName name: String, info: [AnyHashable: Any]?, pageRouteRequest: SJPageRouteRequest?) {
    super.onResult(withName: name, info: info, pageRouteRequest: pageRouteRequest)
    SJLogUtils.logI("native received result id=\(getPageId()) name=\(name) fromPageId=\(pageRouteRequest?.fromPageId ?? "") fromFuncId=\(pageRouteRequest?.fromFuncId ?? "") info=\(String(describing: info))", extra: nil, tag: RouteTestNativeViewController.TAG, tag1: RouteTestNativeViewController.TAG1, tag2: "", tag3: "")
  }
}
