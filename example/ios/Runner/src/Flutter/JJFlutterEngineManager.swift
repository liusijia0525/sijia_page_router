import Flutter
import Foundation
import sijia_page_router

@MainActor
final class JJFlutterEngineManager {
    // 打开 Product → Scheme → Edit Scheme… → Run → Arguments → Environment Variables
    static let useSharedEngine = ProcessInfo.processInfo.environment["SJ_ROUTER_ENGINE_MODE"] == "SharedEngine"

    private static let sharedEngine: FlutterEngine? = {
        guard useSharedEngine else { return nil }
        guard let engine = SJFlutterEngineManager.shared().sharedEngine() else {
            preconditionFailure("The shared Flutter engine failed to start")
        }
        GeneratedPluginRegistrant.register(with: engine)
        return engine
    }()

    private init() {}

    static func makeEngine(initialRoute: String = "/") -> FlutterEngine {
        if let engine = sharedEngine { return engine }
        let engine = SJFlutterEngineManager.shared().makeEngine(initialRoute: initialRoute)
        GeneratedPluginRegistrant.register(with: engine)
        return engine
    }

    static func setupSharedEngine() {
        _ = sharedEngine
    }
}
