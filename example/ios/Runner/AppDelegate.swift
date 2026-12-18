import UIKit
import Flutter
import sijia_base_kit
import sijia_invoke
import sijia_page_router

@main
@objc class AppDelegate: FlutterAppDelegate {
    private nonisolated static let TAG = "PageRouter"
    private nonisolated static let TAG1 = "AppDelegate"
    
    override func application(_ application: UIApplication,
                              didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        // 添加系统监听
        addNotificationObserver()
        // 初始化
        setupFlutterPlugin()
        // 启动完成
        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    override func application(_ application: UIApplication,
                              configurationForConnecting connectingSceneSession: UISceneSession,
                              options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        configuration.sceneClass = UIWindowScene.self
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    // MARK: Flutter
    
    private func setupFlutterPlugin() {
        setupPlatformInfo()
        setupLogUtils()
        setupPageRoute()
        setupMethodChannel()
        setupInvokeChannel()
    }

    @MainActor
    private func setupPlatformInfo() {
        let bridge = SJPlatformInfoBridge.shared()
        bridge.getDeviceInfo = {
            [
                "deviceBrand": "Apple",
                "deviceModel": SJDeviceModel.modelName,
                "systemName": UIDevice.current.systemName,
                "systemVersion": UIDevice.current.systemVersion,
                "idfv": SJDeviceInfo.idfv() ?? "",
            ]
        }
        bridge.getPlatformInfo = {
            var info = SJPlatformInfoBridge.shared().getDeviceInfo()
            info["isDebug"] = SJPlatformInfo.isDebug()
            info["sessionId"] = SJDeviceInfo.sessionId()
            info["deviceId"] = SJDeviceInfo.deviceId()
            info["appId"] = SJPlatformInfo.appId()
            info["appName"] = SJPlatformInfo.appName()
            info["appVersionName"] = SJPlatformInfo.appVersionName()
            info["appVersionCode"] = SJPlatformInfo.appVersionCode()
            info["flutterVersion"] = SJPlatformInfo.flutterVersion()
            info["channel"] = SJPlatformInfo.channel()
            info["serverEnv"] = SJPlatformInfo.serverEnv()
            info["appBuildUser"] = SJPlatformInfo.appBuildUser()
            info["appBuildTime"] = SJPlatformInfo.appBuildTime()
            info["appBuildBranch"] = SJPlatformInfo.appBuildBranch()
            return info
        }
    }

    private func setupLogUtils() {
        let bridge = SJLogBridge.shared()
        bridge.log = { @Sendable log in
            let level: SJAppLogLevel
            switch log.level {
            case .debug: level = .debug
            case .info: level = .info
            case .error: level = .error
            @unknown default: level = .info
            }
            SJLog.log(log.msg, extra: log.extra, level: level, tag: log.tag, tag1: log.tag1, tag2: log.tag2, tag3: log.tag3)
        }
        bridge.ut = { @Sendable event, extra, config in
            SJLog.log(event, dict: ["extra": extra, "config": config], level: .info, tag: "UserTrack")
        }
    }

    private func setupPageRoute() {
        SJPageRouteBridge.shared().delegate = JJPageRouter.shared
        SJPageManager.shared().printDebugLog = true
        JJFlutterEngineManager.setupSharedEngine()
    }
    
    private func setupMethodChannel() {
        SJMethodChannelRegistrar.shared().add(SJMethodChannelTestHandler())
        SJMethodChannelRegistrar.shared().add(RouteTestChannel.shared)
    }

    private func setupInvokeChannel() {
        SJInvokeChannelRegistrar.shared().add(SJInvokeChannelTestHandler())
    }

    
    // MARK: 通知监听
    
    private func addNotificationObserver() {
        // 系统通知监听
        NotificationCenter.default.addObserver(self, selector: #selector(appDidFinishLaunchingNotification(notification:)), name: UIApplication.didFinishLaunchingNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(appWillTerminateNotification(notification:)), name: UIApplication.willTerminateNotification, object: nil)
        
        NotificationCenter.default.addObserver(self, selector: #selector(appDidEnterBackgroundNotification(notification:)), name: UIApplication.didEnterBackgroundNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(appWillEnterForegroundNotification(notification:)), name: UIApplication.willEnterForegroundNotification, object: nil)
        
        NotificationCenter.default.addObserver(self, selector: #selector(appDidBecomeActiveNotification(notification:)), name: UIApplication.didBecomeActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(appWillResignActiveNotification(notification:)), name: UIApplication.willResignActiveNotification, object: nil)
        
        NotificationCenter.default.addObserver(self, selector: #selector(onUserDidTakeScreenshotNotification(notification:)), name: UIApplication.userDidTakeScreenshotNotification, object: nil)
        
    }
    
    // MARK: 通知事件
    
    @objc private func appDidFinishLaunchingNotification(notification: NSNotification) {
        SJLogUtils.logI("appDidFinishLaunchingNotification", extra: nil, tag: AppDelegate.TAG, tag1: AppDelegate.TAG1, tag2: "", tag3: "")
    }
    
    @objc private func appWillTerminateNotification(notification: NSNotification) {
        SJLogUtils.logI("appWillTerminateNotification", extra: nil, tag: AppDelegate.TAG, tag1: AppDelegate.TAG1, tag2: "", tag3: "")
    }
    
    @objc private func appDidEnterBackgroundNotification(notification: NSNotification) {
        SJLogUtils.logI("appDidEnterBackgroundNotification", extra: nil, tag: AppDelegate.TAG, tag1: AppDelegate.TAG1, tag2: "", tag3: "")
    }
    
    @objc private func appWillEnterForegroundNotification(notification: NSNotification) {
        SJLogUtils.logI("appWillEnterForegroundNotification", extra: nil, tag: AppDelegate.TAG, tag1: AppDelegate.TAG1, tag2: "", tag3: "")
    }
    
    @objc private func appDidBecomeActiveNotification(notification: NSNotification) {
        SJLogUtils.logI("appDidBecomeActiveNotification", extra: nil, tag: AppDelegate.TAG, tag1: AppDelegate.TAG1, tag2: "", tag3: "")
    }
    
    @objc private func appWillResignActiveNotification(notification: NSNotification) {
        SJLogUtils.logI("appWillResignActiveNotification", extra: nil, tag: AppDelegate.TAG, tag1: AppDelegate.TAG1, tag2: "", tag3: "")
    }
    
    // MARK: 用户截屏事件监听
    
    @objc private func onUserDidTakeScreenshotNotification(notification: NSNotification) {
        SJLogUtils.logI("onUserDidTakeScreenshotNotification", extra: nil, tag: AppDelegate.TAG, tag1: AppDelegate.TAG1, tag2: "", tag3: "")
    }
    
}
