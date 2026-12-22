import AppKit
import sijia_page_router

final class JJFlutterViewController: SJFlutterViewController {
    init?(pageId: String = UUID().uuidString, pageRouteRequest: SJPageRouteRequest) {
        guard let engine = JJFlutterEngineManager.makeEngine(initialRoute: pageId) else { return nil }
        super.init(pageId: pageId, pageRouteRequest: pageRouteRequest, engine: engine)
    }

    @available(*, unavailable)
    required init(coder: NSCoder) { fatalError("Use init(pageId:pageRouteRequest:)") }

    override func close(_ animated: Bool) {
        JJPageRouter.shared.close(pageId: getPageId(), animated: animated)
    }
}
