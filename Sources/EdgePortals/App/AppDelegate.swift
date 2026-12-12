import AppKit
import Defaults

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    // Opens the SwiftUI `Settings` scene. Menu-bar-only apps are never the
    // active app, so the window only becomes visible if we foreground the
    // app *before* triggering the AppKit action (selectors were renamed
    // showSettingsWindow: on macOS 13; we also keep the legacy name for
    // AppKit-hosted preferences).
    static func openSettings() {
        let app: NSApplication = NSApp
        app.activate(ignoringOtherApps: true)
        if app.responds(to: Selector(("showSettingsWindow:"))) {
            app.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
        } else if app.responds(to: Selector(("showPreferencesWindow:"))) {
            app.sendAction(Selector(("showPreferencesWindow:")), to: nil, from: nil)
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            Self.openSettings()
        }
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        PortalStore.shared.flush()
    }
}
