//
//  JJWebViewController.swift
//  Sijia
//
//  Created by Sijia on 2024/10/10.
//

import UIKit

class JJWebViewController: JJNativeViewController {
    
    var url: URL?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupSubViews()
        addJsCalls()
        
        // load
        if let target = url ?? URL(string: getRouteRequest().url),
           JJWebWhiteList.allows(target.absoluteString) {
            webView.load(URLRequest(url: target))
        }
    }
    
    private func setupSubViews() {
        navigationController?.navigationBar.backgroundColor = UIColor.white
        title = getRouteRequest().queryString(forKey: "title")
        view.addSubview(webView)
        webView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: view.topAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }
    
    private func addJsCalls() {
        
        
    }
    
    lazy var webView: JJWebView = {
        let config = JJWebView.setupConfig()
        let web = JJWebView(frame: .zero, configuration: config)
        web.backgroundColor = .white
        web.scrollView.backgroundColor = web.backgroundColor
        web.hasRefreshHeader = false // 关闭下拉刷新
        web.loadFailedBlock = { duration in
            
        }
        web.loadSucceedBlock = { duration in
            
        }
        web.beforeLoadUrlBlock = JJWebWhiteList.allows
        web.jsSupport = jsSupport
        return web
    }()
    
    lazy var jsSupport: JJJsBridgeSupport = {
        let support = JJJsBridgeSupport()
        return support
    } ()
}
