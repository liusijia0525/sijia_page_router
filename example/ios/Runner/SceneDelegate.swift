//
//  SceneDelegate.swift
//  HuiLiu
//
//  Created by Sijia on 2024/4/8.
//

import UIKit
import sijia_base_kit
import sijia_page_router

class SceneDelegate: UIResponder {
    private nonisolated static let TAG = "PageRouter"
    private nonisolated static let TAG1 = "SceneDelegate"

    // Main Window
    var window: UIWindow?
    
    // 显示页面
    func showRootVC(in scene: UIScene) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let hostWindow = UIWindow(windowScene: windowScene)
        window = hostWindow
        (UIApplication.shared.delegate as? AppDelegate)?.window = hostWindow
        let rootRouteRequest = SJPageRouteRequest(url: "sijia://flutter/main")
        let rootVC = JJFlutterViewController(pageRouteRequest: rootRouteRequest)
        let navigation = JJNavigationController(rootViewController: rootVC)
        navigation.setNavigationBarHidden(true, animated: false)
        hostWindow.rootViewController = navigation
        hostWindow.makeKeyAndVisible()
    }
}
    
extension SceneDelegate: UIWindowSceneDelegate {

    // 启动
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        
        // 显示页面
        showRootVC(in: scene)
    }
    
    func sceneDidDisconnect(_ scene: UIScene) {
        // Called as the scene is being released by the system.
        // This occurs shortly after the scene enters the background, or when its session is discarded.
        // Release any resources associated with this scene that can be re-created the next time the scene connects.
        // The scene may re-connect later, as its session was not necessarily discarded (see `application:didDiscardSceneSessions` instead).
    }
    
    func sceneDidBecomeActive(_ scene: UIScene) {
        // Called when the scene has moved from an inactive state to an active state.
        // Use this method to restart any tasks that were paused (or not yet started) when the scene was inactive.
    }
    
    func sceneWillResignActive(_ scene: UIScene) {
        // Called when the scene will move from an active state to an inactive state.
        // This may occur due to temporary interruptions (ex. an incoming phone call).
    }
    
    func sceneWillEnterForeground(_ scene: UIScene) {
        SJPlatformInfoUtils.shared().appEnterForeground()
    }
    
    func sceneDidEnterBackground(_ scene: UIScene) {
        SJPlatformInfoUtils.shared().appEnterBackground()
    }
    
    // 启动
    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        SJLogUtils.logI("scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>)", extra: URLContexts.first?.url.absoluteString, tag: SceneDelegate.TAG, tag1: SceneDelegate.TAG1, tag2: "", tag3: "")
    }
    
    //
    func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
        SJLogUtils.logI("scene(_ scene: UIScene, continue userActivity: NSUserActivity)", extra: userActivity.description, tag: SceneDelegate.TAG, tag1: SceneDelegate.TAG1, tag2: "", tag3: "")
    }
    
    //
    func scene(_ scene: UIScene, didUpdate userActivity: NSUserActivity) {
        SJLogUtils.logI("scene(_ scene: UIScene, didUpdate userActivity: NSUserActivity)", extra: "", tag: SceneDelegate.TAG, tag1: SceneDelegate.TAG1, tag2: "", tag3: "")
    }
}
