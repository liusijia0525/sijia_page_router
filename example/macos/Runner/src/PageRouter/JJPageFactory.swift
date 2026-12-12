import AppKit
import sijia_page_router

@MainActor
enum JJPageFactory {
    static func createNativeViewController(pageRouteRequest: SJPageRouteRequest) -> JJNativeViewController? {
        switch pageRouteRequest.urlHeadPart {
        case "sijia://native/main":
            JJPageRouter.shared.backToRoot()
            return nil
        case "sijia://native/test", "sijia://native/pages/Test01":
            return RouteTestNativeViewController(pageRouteRequest: pageRouteRequest)
        default:
            return nil
        }
    }
}
