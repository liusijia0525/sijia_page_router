import AppKit
import sijia_base_kit

@MainActor
final class SceneDelegate {
    func showRootVC(in window: NSWindow) {
        guard !JJPageRouter.shared.install(in: window) else { return }
        let controller = NSViewController()
        let label = NSTextField(labelWithString: "Flutter 引擎启动失败")
        label.alignment = .center
        let windowFrame = window.frame
        controller.view = label
        window.contentViewController = controller
        window.setFrame(windowFrame, display: true)
    }

    func openURLContexts(_ urls: [URL]) {
        SJLogUtils.logI("openURLContexts", extra: urls.first?.absoluteString, tag: "SceneDelegate")
    }
}
