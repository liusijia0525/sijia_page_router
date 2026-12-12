//
//  JJPageRouter.swift
//  App4iOS
//
//  Created by Sijia on 2024/3/16.
//

import UIKit
import sijia_base_kit
import sijia_page_router

// 路由拦截器
protocol JJRouteInterceptor: AnyObject {
    // 是否拦截
    func intercept(_ pageRouteRequest: SJPageRouteRequest) -> Bool;
}

// 路由
@MainActor
@objc class JJPageRouter: NSObject {
    private nonisolated static let TAG = "PageRouter"
    private nonisolated static let TAG1 = "JJPageRouter"

    // 单例
    @objc public static let shared = JJPageRouter()
    
    // 拦截器（弱引）
    private var interceptors: NSHashTable<AnyObject> = NSHashTable.weakObjects()

    // 初始化
    override init() {
        super.init()
        // 拦截器: H5白名单
        self.interceptors.add(JJWebWhiteList.shared)
    }
    
    // MARK: - Open page
    
    @objc public static func open(_ pageRouteRequest: SJPageRouteRequest) {
        if pageRouteRequest.fromPageId == nil {
            if let vc = topViewController() {
                if let page = vc as? SJPage {
                    pageRouteRequest.fromPageId = page.getPageId()
                }
            }
        }
        shared.open(pageRouteRequest)
    }
    
    @objc public static func open(url: String) {
        open(SJPageRouteRequest.init(url: url))
    }
    
    @objc public static func open(url: String, body: Dictionary<AnyHashable, Any>?) {
        open(SJPageRouteRequest.init(url: url, body: body))
    }
    
    @objc public static func open(url: String, body: Dictionary<AnyHashable, Any>?, fromPageId: String?, fromFuncId: String?) {
        let pageRouteRequest = SJPageRouteRequest.init(url: url, body: body)
        pageRouteRequest.fromPageId = fromPageId
        pageRouteRequest.fromFuncId = fromFuncId
        open(pageRouteRequest)
    }
    
    // MARK: - Create VC
    
    private func createVC(pageRouteRequest: SJPageRouteRequest) -> UIViewController? {
        if pageRouteRequest.isWeb() {
            // url
            var urlString : String
            if pageRouteRequest.url.hasPrefix("http") {
                urlString = pageRouteRequest.url
            } else {
                guard let url = pageRouteRequest.queryString(forKey: "url") else { return nil }
                urlString = url
            }
            //
            if let url = URL(string: urlString) {
                let controller = JJWebViewController(pageRouteRequest: pageRouteRequest)
                controller.url = url
                return controller
            }
        } else if pageRouteRequest.isFlutter() {
            return JJFlutterViewController(pageRouteRequest: pageRouteRequest)
        } else {
            return JJPageFactory.createNativeViewController(pageRouteRequest: pageRouteRequest)
        }
        return nil
    }
    
    // MARK: - Open VC
    
    private func openVC(_ vc: UIViewController, pageRouteRequest: SJPageRouteRequest) {
        // BG
        if pageRouteRequest.options.pageBgClear {
            vc.view.backgroundColor = .clear
            
            // Flutter
            if let flutterVC = vc as? SJFlutterViewController {
                flutterVC.isViewOpaque = false
                flutterVC.modalPresentationStyle = .overFullScreen
            }
        } else if !pageRouteRequest.options.pageBgColor.isEmpty {
            if let color = SJColor.color(with: pageRouteRequest.options.pageBgColor) {
                vc.view.backgroundColor = color
            } else {
                vc.view.backgroundColor = .white
            }
        } else {
            vc.view.backgroundColor = .white
        }
        
        // Bottom bar
        if pageRouteRequest.options.hideBottomBar {
            vc.hidesBottomBarWhenPushed = true
        }
        
        // Open style
        if pageRouteRequest.options.openStyle == .present || pageRouteRequest.options.openStyle == .presentFullScreen ||
            pageRouteRequest.options.openStyle == .dialog {
            //
            let newNavigation = JJNavigationController(rootViewController: vc)
            newNavigation.keepsNavigationBarHidden = true
            newNavigation.setNavigationBarHidden(true, animated: false)
            if pageRouteRequest.options.openStyle == .presentFullScreen {
                newNavigation.modalPresentationStyle = .overFullScreen
            } else if pageRouteRequest.options.openStyle == .dialog {
                newNavigation.modalPresentationStyle = .formSheet
            }
            
            //
            if let currentNavigation = JJPageRouter.topViewController()?.navigationController {
                currentNavigation.present(newNavigation, animated: pageRouteRequest.options.hasOpenAnimation, completion: nil)
            }
            return
        }
        
        // Push
        JJPageRouter.pushVC(vc, animated: pageRouteRequest.options.hasOpenAnimation)
    }
}

// MARK: - App & Scene & Window

extension JJPageRouter {
    
    @objc static func appDelegate() -> AppDelegate? {
        return UIApplication.shared.delegate as? AppDelegate
    }
    
    @objc static func sceneDelegate() -> UIWindowSceneDelegate? {
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
            return windowScene.delegate as? UIWindowSceneDelegate
        }
        return nil
    }
    
    @objc static func sceneWindow() -> UIWindow? {
        if let sceneDelegate = JJPageRouter.sceneDelegate(),
           let window = sceneDelegate.window ?? nil {
            return window
        }
        return JJPageRouter.appDelegate()?.window
    }
    
    @objc static func keyWindow() -> UIWindow? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.count == 1 ? scenes.first : scenes.first { $0.activationState == .foregroundActive }
        return scene?.windows.first(where: \.isKeyWindow) ?? scene?.windows.first ?? appDelegate()?.window
    }
    
    @objc static func rootViewController() -> UIViewController? {
        if let window = JJPageRouter.sceneWindow() {
            return window.rootViewController
        }
        return nil
    }
    
    @objc static func topViewController() -> UIViewController? {
        if let rootVC = JJPageRouter.rootViewController() {
            var vc = JJPageRouter.findTopViewController(vc: rootVC)
            while let presented = vc.presentedViewController {
                vc = JJPageRouter.findTopViewController(vc: presented)
            }
            return vc;
        }
        return nil
    }
    
    @objc static func findTopViewController(vc: UIViewController) -> UIViewController {
        if let tabBarVC = vc as? UITabBarController, let selectedVC = tabBarVC.selectedViewController {
            return findTopViewController(vc: selectedVC)
        } else if let navigation = vc as? UINavigationController, let topVC = navigation.topViewController {
            return topVC
        } else {
            return vc
        }
    }
    
    @objc static func findViewController(pageId: String) -> UIViewController? {
        if let page = SJPageManager.shared().page(for: pageId) {
            return page as? UIViewController
        }
        return nil
    }
    
    @objc static func findViewController(pageURL: String) -> UIViewController? {
        let urlHead = SJPageRouteRequest(url: pageURL).urlHeadPart
        guard !urlHead.isEmpty else { return nil }
        let list = SJPageManager.shared().getAllPages().reversed()
        for vc in list {
            if let page = vc as? SJPage {
                if page.getRouteRequest().urlHeadPart == urlHead {
                    return vc
                }
            }
        }
        return nil
    }
    
    static func findViewController<T: UIViewController>(type: T.Type, root: UIViewController?) -> T? {
        let rootVC = root ?? JJPageRouter.rootViewController()
        if let tabBar = rootVC as? UITabBarController {
            guard let selected = tabBar.selectedViewController else { return nil }
            return findViewController(type: type, root: selected)
        } else if let navi = rootVC as? UINavigationController {
            for vc in navi.viewControllers {
                if let result = vc as? T {
                    return result
                }
            }
            if let vc = navi.presentingViewController {
                return findViewController(type: type, root: vc)
            }
        } else if let vc = rootVC {
            if let result = vc as? T {
                return result
            }
        }
        return nil
    }
    
    @objc static func pushVC(_ vc: UIViewController, animated: Bool) {
        if let topVC = JJPageRouter.topViewController() {
            if let navi = topVC as? UINavigationController {
                navi.pushViewController(vc, animated: animated)
            } else if let navi = topVC.navigationController {
                navi.pushViewController(vc, animated: animated)
            }
        }
    }
    
    @objc static func backToRootViewController() {
        if let rootVC = JJPageRouter.rootViewController() {
            if let tabBar = rootVC as? UITabBarController {
                if let navi = tabBar.selectedViewController as? UINavigationController {
                    navi.dismiss(animated: false, completion: nil)
                    navi.popToRootViewController(animated: false)
                }
            } else if let navi = rootVC as? UINavigationController {
                navi.dismiss(animated: false, completion: nil)
                navi.popToRootViewController(animated: false)
            }
        }
    }
}

// MARK: - <SJPageRouteBridgeDelegate>

extension JJPageRouter: @preconcurrency SJPageRouteBridgeDelegate {
    
    // 打开页面
    func open(_ pageRouteRequest: SJPageRouteRequest) {
        SJLogUtils.logI("open", extra: String(describing: pageRouteRequest.toMap()), tag: JJPageRouter.TAG, tag1: JJPageRouter.TAG1, tag2: "", tag3: "")
        
        // 拦截器
        for obj in interceptors.allObjects {
            if let interceptor = obj as? JJRouteInterceptor {
                if interceptor.intercept(pageRouteRequest) {
                    return
                }
            }
        }
        
        // 打开页面
        if let vc = createVC(pageRouteRequest: pageRouteRequest) {
            openVC(vc, pageRouteRequest: pageRouteRequest)
        }
    }
    
    // 关闭指定页面
    func close(forPageURL pageURL: String, animated: Bool) {
        SJLogUtils.logI("closeForPageURL", extra: pageURL, tag: JJPageRouter.TAG, tag1: JJPageRouter.TAG1, tag2: "", tag3: "")
        if JJPageRouter.rootViewController() != nil,
           let vc = JJPageRouter.findViewController(pageURL: pageURL),
           let navi = vc.navigationController {
            remove([vc], from: navi, animated: animated)
        }
    }
    
    // 关闭多个页面
    func close(forPageList pageList: [String], animated: Bool) {
        SJLogUtils.logI("closeForPageList", extra: String(describing: pageList), tag: JJPageRouter.TAG, tag1: JJPageRouter.TAG1, tag2: "", tag3: "")
        var map: [UINavigationController:[UIViewController]] = [:]
        if JJPageRouter.rootViewController() != nil {
            for pageURL in pageList {
                if let vc = JJPageRouter.findViewController(pageURL: pageURL) {
                    if let navi = vc.navigationController {
                        if map[navi] == nil {
                            map[navi] = []
                        }
                        map[navi]?.append(vc)
                    }
                }
            }
        }
        for (navi,list) in map {
            remove(list, from: navi, animated: animated)
        }
    }

    private func remove(_ pages: [UIViewController], from navigation: UINavigationController, animated: Bool) {
        let root = navigation.presentingViewController == nil ? navigation.viewControllers.first : nil
        let stack = navigation.viewControllers.filter { controller in
            controller === root || !pages.contains { $0 === controller }
        }
        if !stack.isEmpty {
            navigation.setViewControllers(stack, animated: animated)
        } else if navigation.presentingViewController != nil {
            navigation.dismiss(animated: animated)
        }
    }
    
    // 返回到某个页面
    func back(toPageURL pageURL: String, animated: Bool) {
        let urlHead = SJPageRouteRequest(url: pageURL).urlHeadPart
        guard Self.findViewController(pageURL: urlHead) != nil else { return }
        // find & pop
        if let topVC = JJPageRouter.topViewController(),
           let rootVC = JJPageRouter.rootViewController() {
            if let navi = topVC.navigationController {
                for vc in navi.viewControllers {
                    if let page = vc as? SJPage {
                        if page.getRouteRequest().urlHeadPart == urlHead {
                            navi.popToViewController(vc, animated: animated)
                            return
                        }
                    }
                }
                
                guard navi.presentingViewController != nil else { return }

                // 关闭当前
                navi.popToRootViewController(animated: false)
                navi.dismiss(animated: false) {
                    // 结束递归
                    if let naviVC = rootVC as? UINavigationController {
                        if navi == naviVC {
                            return
                        }
                    } else if let tabBarVC = rootVC as? UITabBarController {
                        if topVC == tabBarVC.selectedViewController {
                            return
                        } else if navi == tabBarVC.selectedViewController {
                            return
                        }
                    }
                    
                    // 递归
                    DispatchQueue.main.async {
                        self.back(toPageURL: pageURL, animated: animated)
                    }
                }
            }
        }
    }
    
    // 查找页面，返回PageId，为空则不存在
    func find(forPageURL pageURL: String) -> String? {
        if pageURL.isEmpty {
            return nil
        }
        if let vc = JJPageRouter.findViewController(pageURL: pageURL) {
            if let page = vc as? SJPage {
                return page.getPageId()
            }
        }
        return nil
    }
    
}
