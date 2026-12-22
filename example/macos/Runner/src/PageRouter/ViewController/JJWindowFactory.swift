import AppKit
import sijia_page_router

@MainActor
enum JJWindowFactory {
    private static var nextWindowOrigin = NSPoint.zero

    static func install(_ controller: NSViewController, in window: NSWindow) {
        let frame = window.frame
        window.contentViewController = controller
        window.setFrame(frame, display: true)
    }

    static func makeWindow(for request: SJPageRouteRequest) -> NSWindow {
        let size = request.isFlutter() ? NSSize(width: 760, height: 560) : NSSize(width: 640, height: 480)
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = request.queryString(forKey: "title") ?? (request.isFlutter() ? "Flutter" : "Native")
        window.isReleasedWhenClosed = false
        window.tabbingMode = .disallowed
        window.animationBehavior = request.options.hasOpenAnimation ? .documentWindow : .none
        if request.options.pageBgClear {
            window.isOpaque = false
            window.backgroundColor = .clear
        }
        window.center()
        nextWindowOrigin = window.cascadeTopLeft(from: nextWindowOrigin)
        return window
    }
}
