import FlutterMacOS
import Foundation
import sijia_page_router

@MainActor
final class JJFlutterEngineManager {
    private init() {}

    static func makeEngine(initialRoute: String = "/") -> FlutterEngine? {
        guard let engine = SJFlutterEngineManager.shared().makeEngine(initialRoute: initialRoute) else { return nil }
        RegisterGeneratedPlugins(registry: engine)
        return engine
    }

}
