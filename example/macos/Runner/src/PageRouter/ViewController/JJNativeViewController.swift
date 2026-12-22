import AppKit
import sijia_page_router

class JJNativeViewController: SJNativeViewController {
    convenience init(pageRouteRequest: SJPageRouteRequest) {
        self.init(pageId: UUID().uuidString, pageRouteRequest: pageRouteRequest)
    }

    override func close(_ animated: Bool) {
        JJPageRouter.shared.close(pageId: getPageId(), animated: animated)
    }
}
