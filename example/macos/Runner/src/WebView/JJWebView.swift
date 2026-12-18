//
//  JJWebView.swift
//  Sijia
//
//  Created by Sijia on 2024/10/11.
//

import Foundation
import sijia_base_kit
#if os(iOS)
import MJRefresh
#endif
@preconcurrency import WebKit

// MARK: - Weak
@objc public class JJWebViewScriptProxy: NSObject, WKScriptMessageHandler {
    private weak var target: WKScriptMessageHandler?

    public init(target: WKScriptMessageHandler) {
        self.target = target
        super.init()
    }
    
    public func userContentController(_ userContentController: WKUserContentController,
                                      didReceive message: WKScriptMessage) {
        target?.userContentController(userContentController, didReceive: message)
    }
}

public class JJWebView : WKWebView {
    
    private var loadStart: TimeInterval = 0
    private var loadFinish: TimeInterval = 0
    private var canInteractive: TimeInterval = 0
    private var reloadTime: Int = 0
    public var jsToOcMethods: [String]?
    public var refreshTitleBlock: ((String) -> Void)?
    // （白名单机制）过滤URL true:允许load；false:被拦截
    public var beforeLoadUrlBlock: ((String) -> Bool)?
    // 失败回调 回传加载时间
    public var loadFailedBlock: ((TimeInterval) -> Void)?
    // 成功回调 回传加载时间
    public var loadSucceedBlock: ((TimeInterval) -> Void)?
    // 终止回调 回传加载时间
    public var loadDidTerminate: ((TimeInterval) -> Void)?
    // js
    public var jsSupport : JJJsBridgeSupport?
    
    // MARK: - override
    public override init(frame: CGRect, configuration: WKWebViewConfiguration) {
        super.init(frame: frame, configuration: configuration)
        SJLogUtils.logI("==========webview==========:init", extra: nil, tag: "PageRouter")
        configUI()
        configAction()
        setupJSToOC()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    isolated deinit {
        SJLogUtils.logI("==========webview==========:deinit释放", extra: nil, tag: "PageRouter")
        
        //移除注册的js方法
        jsToOcMethods?.forEach({ methodName in
            self.configuration.userContentController.removeScriptMessageHandler(forName: methodName)
        })
        
        self.removeObserver(self, forKeyPath: "estimatedProgress")
        self.removeObserver(self, forKeyPath: "title")
    }
    
    private func configUI() {
        
    }
    
    private func configAction() {
        //禁止缩放
        #if os(iOS)
        self.scrollView.delegate = self
        self.scrollView.zoomScale = 1
        self.scrollView.minimumZoomScale = 1
        self.scrollView.maximumZoomScale = 1
        #endif
        // 是否允许手势左滑返回上一级
        self.allowsBackForwardNavigationGestures = false
        // UI代理
        self.uiDelegate = self
        // 导航代理
        self.navigationDelegate = self
        // 监听
        self.addObserver(self, forKeyPath: "estimatedProgress", options: .new, context: nil)
        self.addObserver(self, forKeyPath: "title", options: .new, context: nil)
    }
    
    private func setupJSToOC() {
        jsToOcMethods = ["call"]
        //解决内存不释放的问题
        let scriptMessageHandler = JJWebViewScriptProxy(target: self)
        //设置处理接收JS方法的对象
        configuration.userContentController.add(scriptMessageHandler, name: "call")
    }
    
    // MARK: observe
    public override func observeValue(forKeyPath keyPath: String?,
                               of object: Any?,
                               change: [NSKeyValueChangeKey : Any]?,
                               context: UnsafeMutableRawPointer?) {
        if keyPath == "title" {
            MainActor.assumeIsolated {
                refreshTitleBlock?(title ?? "")
            }
        }
    }
    
    // MARK: static func
    public static func setupConfig() -> WKWebViewConfiguration{
        //创建网页配置对象
        let config = WKWebViewConfiguration()
        //创建设置对象
        let preference = WKPreferences()
        //最小字体大小 当将javaScriptEnabled属性设置为NO时，可以看到明显的效果
        preference.minimumFontSize = 10;
        //设置是否支持javaScript 默认是支持的
        preference.javaScriptEnabled = true
        //在iOS上默认为NO，表示是否允许不经过用户交互由javaScript自动打开窗口
        preference.javaScriptCanOpenWindowsAutomatically = true
        config.preferences = preference
        //是使用h5的视频播放器在线播放, 还是使用原生播放器全屏播放
        #if os(iOS)
        config.allowsInlineMediaPlayback = true
        #endif
        //设置视频是否需要用户手动播放  设置为NO则会允许自动播放
        config.mediaTypesRequiringUserActionForPlayback = .all
        //设置是否允许画中画技术 在特定设备上有效
        #if os(iOS)
        config.allowsPictureInPictureMediaPlayback = true
        #endif
        //设置请求的User-Agent信息中应用程序名称
        config.applicationNameForUserAgent = String.init(format: "whale_space_sight/%@", Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.0.0")
        SJLogUtils.logI("==========webview==========:User Agent: \(config.applicationNameForUserAgent!)", extra: nil, tag: "PageRouter")
        
        //以下代码适配文本大小
        let jSStr = "var meta = document.createElement('meta'); meta.setAttribute('name', 'viewport'); meta.setAttribute('content', 'width=device-width'); document.getElementsByTagName('head')[0].appendChild(meta);"
        //用于进行JavaScript注入
        let wkUserScript = WKUserScript(source: jSStr, injectionTime: .atDocumentEnd, forMainFrameOnly: true)
        config.userContentController.addUserScript(wkUserScript)
        
        //共享进程池
        config.processPool = JJProcessPoolManager.shared.getProcessPool()
        
        return config
    }
    
    // MARK: - Action
    private func logWebViewLoadRequestFinished() {
        SJLogUtils.logI("==========webview==========:h5完全加载完毕", extra: nil, tag: "PageRouter")
        loadFinish = Date().timeIntervalSince1970
        let duration = loadFinish - loadStart
        loadSucceedBlock?(duration)
        
        #if DEBUG
        //self.openH5Log()
        #endif
    }
    
    // MARK: - vConsole
    private func openH5Log() {
        let js = """
        if (document.head) {
            var script = document.createElement('script');
            script.type = 'text/javascript';
            script.src = 'https://example.com/vconsole.min.js';
            script.onload = function() { new window.VConsole(); };
            document.head.appendChild(script);
        }
        """
        self.evaluateJavaScript(js) { _, error in
            guard let error else { return }
            SJLogUtils.logE("load vsoncole failed: \(error.localizedDescription)", extra: nil, tag: "PageRouter")
        }
    }
    
    // MARK: - js Methods
    
    // 解决页面内跳转（a标签等）还是取不到cookie的问题
//    public func getCookie() {
//        //取出cookie
//        let cookieStorage = HTTPCookieStorage.shared
//        //js函数
//        let JSFuncStr = """
//        function setCookie(name,value,expires)\
//        {\
//        var oDate=new Date();\
//        oDate.setDate(oDate.getDate()+expires);\
//        document.cookie=name+'='+value+';expires='+oDate+';path=/'\
//        };\
//        function getCookie(name)\
//        {\
//        var arr = document.cookie.match(new RegExp('(^| )'+name+'=([^;]*)(;|$)'));\
//        if(arr != null) return unescape(arr[2]); return null;\
//        };\
//        function delCookie(name)\
//        {\
//        var exp = new Date();\
//        exp.setTime(exp.getTime() - 1);\
//        var cval=getCookie(name);\
//        if(cval!=null) document.cookie= name + '='+cval+';expires='+exp.toGMTString();\
//        }"
//        """
//        //拼凑js字符串
//        var JSCookieStr = String(JSFuncStr)
//        cookieStorage.cookies?.forEach({ cookie in
//            let excuteJSStr = "setCookie('\(cookie.name)', '\(cookie.value)', 1);"
//            JSCookieStr.append(excuteJSStr)
//        })
//        //执行js
//        self.evaluateJavaScript(JSCookieStr) { result, error in
//        }
//    }
    
//    /// 监听onload加载完成回调，当已有onload时重写onload并保证原有函数逻辑
//    func setupJsLoadFinishedMethods() {
//        let jsMethodsStr = """
//        function wi_onloadCallBack() {\
//            window.webkit.messageHandlers.onload.postMessage(null);\
//        };\
//        if (window.onload) {\
//            var onloadRandom = 'onload'+ Math.random();\
//            window[onloadRandom] = window.onload;\
//            window.onload = function() {\
//                window[onloadRandom]();\
//                wi_onloadCallBack();\
//            };\
//        } else {\
//            window.onload = function() {\
//                wi_onloadCallBack();\
//            };\
//        }
//        """
//        self.evaluateJavaScript(jsMethodsStr) { result, error in
//        }
//    }
    
    
    #if os(iOS)
    // MARK: - 刷新控件
    public var hasRefreshHeader = false {
        didSet {
            if hasRefreshHeader == true {
                self.scrollView.mj_header = MJRefreshNormalHeader(refreshingBlock: { [weak self] in
                    self?.reload()
                    self?.endRefresh()
                })
            } else {
                self.scrollView.mj_header = nil
            }
        }
    }

    public func endRefresh() {
        if self.scrollView.mj_header?.isRefreshing ?? false {
            self.scrollView.mj_header?.endRefreshing()
        }
    }
    #endif
}

#if os(iOS)
extension JJWebView : UIScrollViewDelegate {
    
    // TODO: H5 @Liszt https://www.jianshu.com/p/c3003ebc4e48
    // 页面缩放 return nil 时禁用缩放
    public func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        return nil
    }
    
}

#endif

extension JJWebView : WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    
    //MARK: - webview 生命周期
    public func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        SJLogUtils.logI("==========webview==========:didStart", extra: nil, tag: "PageRouter")
        
        loadStart = Date().timeIntervalSince1970
    }
    
    public func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        SJLogUtils.logI("==========webview==========:didCommit", extra: nil, tag: "PageRouter")
        
    }
    
    public func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        SJLogUtils.logI("==========webview==========:didFinish", extra: nil, tag: "PageRouter")
        let title = (webView.title ?? webView.url?.host) ?? ""
        refreshTitleBlock?(title)

        if !webView.isLoading {
            logWebViewLoadRequestFinished()
            //过滤重试页面
//            guard let string = webView.url?.absoluteString,
//                  let retry = localRetryHtmlPath?.absoluteString,
//                  string != retry else { return }
//            webView.evaluateJavaScript("document.readyState") { [weak self] (result, error) in
//                if (result as? String ?? "") == "complete" {
//                    self?.logWebViewLoadRequestFinished()
//                } else {
//                    self?.setupJsLoadFinishedMethods()
//                }
//            }
        }

//        whiteScreenReload()
    }
    
    public func webViewDidClose(_ webView: WKWebView) {
        SJLogUtils.logI("==========webview==========:webViewDidClose", extra: nil, tag: "PageRouter")
        
    }
    
    public func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        SJLogUtils.logI("==========webview==========:didFailProvisional: \(error)", extra: nil, tag: "PageRouter")
        
        loadFinish = Date().timeIntervalSince1970
        let loadDuration = loadFinish - loadStart
        
        loadFailedBlock?(loadDuration)
    }
    
    public func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        SJLogUtils.logI("==========webview==========:didFail", extra: nil, tag: "PageRouter")
        
        loadFinish = Date().timeIntervalSince1970
        let loadDuration = loadFinish - loadStart
        
        loadFailedBlock?(loadDuration)
    }
    
    // 接收到服务器跳转请求即服务重定向时之后调用
    public func webView(_ webView: WKWebView, didReceiveServerRedirectForProvisionalNavigation navigation: WKNavigation!) {
        SJLogUtils.logI("==========webview==========:didReceiveRedirect", extra: nil, tag: "PageRouter")
    }
    
    // 根据WebView对于即将跳转的HTTP请求头信息和相关信息来决定是否跳转
    public func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void) {
        SJLogUtils.logI("==========webview==========:decidePolicyForAction", extra: nil, tag: "PageRouter")
        
        let urlStr = navigationAction.request.url?.absoluteString
        
        if let beforeLoadUrlBlock = beforeLoadUrlBlock,
           let url = urlStr,
           !url.isEmpty {
            
            if beforeLoadUrlBlock(url) {
                SJLogUtils.logI("==========webview==========:url：\(url)拦截器放行，即将跳转", extra: nil, tag: "PageRouter")
                decisionHandler(.allow)
            } else {
                SJLogUtils.logI("==========webview==========:url：\(url)被拦截了", extra: nil, tag: "PageRouter")
                decisionHandler(.cancel)
            }
        } else {
            // 未走拦截器
            SJLogUtils.logI("==========webview==========:url：\(String(describing: urlStr))VC未实现拦截器，即将跳转", extra: nil, tag: "PageRouter")
            decisionHandler(.allow)
        }
    }
    
    // 根据客户端受到的服务器响应头以及response相关信息来决定是否可以跳转
    public func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse, decisionHandler: @escaping @MainActor (WKNavigationResponsePolicy) -> Void) {
        SJLogUtils.logI("==========webview==========:decidePolicyForResponse", extra: nil, tag: "PageRouter")
        #if os(macOS)
        if let shouldLoad = beforeLoadUrlBlock {
            let allowed = navigationResponse.response.url.map { shouldLoad($0.absoluteString) } ?? false
            decisionHandler(allowed ? .allow : .cancel)
            return
        }
        #endif
        decisionHandler(.allow)
    }
    
    // 内存过大，进程被终止时调用
    public func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        SJLogUtils.logI("==========webview==========:didTerminate", extra: nil, tag: "PageRouter")
        
        // 打点
//        let url = self.url?.absoluteString  ?? ""
        let loadDuration = loadFinish - loadStart
        loadDidTerminate?(loadDuration)
//        WILogManager.sharedManager.webWhiteScreenEvent(url: url, loadTime: Int64(Date().timeIntervalSince1970) * 1000, errorMsg: "app 内存原因")
        webView.reload()
    }
    
    // MARK: - JS异步call native
    public func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        SJLogUtils.logI("==========webview==========:异步call name:\(message.name), body:\(message.body)", extra: nil, tag: "PageRouter")
        
        guard message.name == "call",
              let asyncString = message.body as? String,
              let asyncData = asyncString.data(using: .utf8),
              let asyncDic = JJWebUtils.getDictionaryFromJsonData(asyncData),
              let actionName = asyncDic["action"] as? String else {
            SJLogUtils.logI("==========webview==========:异步call return", extra: nil, tag: "PageRouter")
            return
        }
        
        if let jsSupport = jsSupport,
           let asyncCall = jsSupport.getJsCall(actionName, type: .asyncCall){
            weak var weakSelf = self
            asyncCall.onAsyncAction(webView: weakSelf, jsMap: asyncDic)
        }
    }
    
    /// 异步回调
    /// - Parameters:
    ///   - callbackId: 异步回调方法
    ///   - res: 回调内容
    ///   - errorMsg: 异步错误信息，为空时表示异步执行成功
    public func onResult(callbackId : String, data: Any, errorMsg: String? = nil) {
        
        if let param = getCallbackString(data: data, errorMsg: errorMsg) {
            let jsString = "window.whaleCallbacks['\(callbackId)'](`\(param)`);"
            SJLogUtils.logI("==========webview==========:异步call js:\(jsString)", extra: nil, tag: "PageRouter")
            // 执行JS
            self.evaluateJavaScript(jsString) { (result, error) in
                SJLogUtils.logI("==========webview==========:异步call result:\(result ?? ""), error: \(error?.localizedDescription ?? "")", extra: nil, tag: "PageRouter")
            }
        }
    }
    
    public func getCallbackString(data: Any, errorMsg: String? = nil) -> String? {
        var res : [String : Any]
        if let errorMsg = errorMsg {
            // 失败回调
            res = [
                "code": 1,
                "msg": errorMsg,
                "data": data
            ]
        } else {
            // 成功回调
            res = [
                "code": 0,
                "msg": "success",
                "data": data
            ]
        }
        
        if let resData = JJWebUtils.getJsonDataFromDictionary(res),
           let resJson = String(data:resData, encoding: .utf8) {
            let res = JJWebUtils.trim(resJson)
            return res
        }
        
        return nil
    }
    // MARK: - JS同步call native
    public func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping @MainActor (String?) -> Void) {
        SJLogUtils.logI("==========webview==========:同步call:\(prompt)", extra: nil, tag: "PageRouter")
        
        guard let syncData = prompt.data(using: .utf8),
              let syncDic = JJWebUtils.getDictionaryFromJsonData(syncData),
              let actionName = syncDic["action"] as? String else {
                  SJLogUtils.logI("==========webview==========:同步call return nil", extra: nil, tag: "PageRouter")
            completionHandler(nil)
            return
        }
        
        let semaphore = DispatchSemaphore(value: 0)
        if let jsSupport = jsSupport,
           let syncCall = jsSupport.getJsCall(actionName, type: .syncCall),
           let completedString = syncCall.onSyncAction(webView: self, jsMap: syncDic) {
            completionHandler(completedString)
            SJLogUtils.logI("==========webview==========:同步call returned:\(completedString)", extra: nil, tag: "PageRouter")
            return
        } else {
            semaphore.signal()
        }

        semaphore.wait()
        completionHandler(nil)
    }
    
    // 页面是弹出窗口 _blank 处理 (h5调用:window.open() 会回调此代理)
    public func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        SJLogUtils.logI("打开新窗口\(navigationAction.request)", extra: nil, tag: "PageRouter");
        /// 是不是在主窗口 显示的，如果不是 直接在当前的主窗口中加载
        if !(navigationAction.targetFrame?.isMainFrame ?? false) {
            webView.load(navigationAction.request)
        }
        
        return nil
    }
}
