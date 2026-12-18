import AppKit
import FlutterMacOS
import sijia_base_kit
import sijia_invoke
import sijia_page_router

@main
class AppDelegate: FlutterAppDelegate {
    private enum Termination {
        case idle, closing, ready
    }

    private let sceneDelegate = SceneDelegate()
    private var termination = Termination.idle

    override func applicationDidFinishLaunching(_ notification: Notification) {
        setupFlutterPlugin()
        if let window = mainFlutterWindow {
            sceneDelegate.showRootVC(in: window)
        }
        super.applicationDidFinishLaunching(notification)
    }

    override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        termination == .idle
    }

    override func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if termination == .ready { return .terminateNow }
        guard termination == .idle else { return .terminateCancel }
        termination = .closing
        // 此示例由 AppKit 管理多窗口退出，先完成各窗口的销毁回调和 ACK。
        DispatchQueue.main.async {
            JJPageRouter.shared.closeWindowsForTermination()
            SJPageManager.shared().notifyWhenEnginesReleased {
                MainActor.assumeIsolated {
                    guard let delegate = sender.delegate as? AppDelegate else { return }
                    delegate.termination = .ready
                    sender.terminate(nil)
                }
            }
        }
        return .terminateCancel
    }

    override func application(_ application: NSApplication, open urls: [URL]) {
        sceneDelegate.openURLContexts(urls)
        super.application(application, open: urls)
    }

    // MARK: Flutter

    @MainActor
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
            SJDeviceInfo.deviceInfo()
        }
        bridge.getPlatformInfo = {
            var info = SJPlatformInfoBridge.shared().getDeviceInfo()
            info["isDebug"] = SJPlatformInfo.isDebug()
            info["sessionId"] = SJDeviceInfo.sessionId
            info["deviceId"] = SJDeviceInfo.deviceId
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

    @MainActor
    private func setupPageRoute() {
        SJPageRouteBridge.shared().delegate = JJPageRouter.shared
        SJPageManager.shared().printDebugLog = true
    }

    @MainActor
    private func setupMethodChannel() {
        SJMethodChannelRegistrar.shared().add(SJMethodChannelTestHandler())
        SJMethodChannelRegistrar.shared().add(RouteTestChannel.shared)
    }

    private func setupInvokeChannel() {
        SJInvokeChannelRegistrar.shared().add(SJInvokeChannelTestHandler())
    }
}
