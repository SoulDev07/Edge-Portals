import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    static let reopened = Notification.Name("edgePortals.reopened")

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            NotificationCenter.default.post(name: Self.reopened, object: nil)
        }
        return true
    }
}
