import AppKit
import WebKit
import sijia_page_router

final class JJWebViewController: JJNativeViewController {
    var url: URL?
    let jsSupport = JJJsBridgeSupport()

    private lazy var webView: JJWebView = {
        let web = JJWebView(frame: .zero, configuration: JJWebView.setupConfig())
        web.beforeLoadUrlBlock = JJWebWhiteList.allows
        web.jsSupport = jsSupport
        return web
    }()

    override func loadView() {
        let back = NSButton(title: "返回", target: self, action: #selector(closePage))
        let container = NSView()
        for subview in [back, webView] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            container.addSubview(subview)
        }
        NSLayoutConstraint.activate([
            back.topAnchor.constraint(equalTo: container.topAnchor, constant: 8),
            back.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            webView.topAnchor.constraint(equalTo: back.bottomAnchor, constant: 8),
            webView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])
        view = container
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = getRouteRequest().queryString(forKey: "title")
        if let target = url ?? URL(string: getRouteRequest().url),
           JJWebWhiteList.allows(target.absoluteString) {
            webView.load(URLRequest(url: target))
        }
    }

    @objc private func closePage() {
        close(true)
    }
}
