import SwiftUI
import Defaults

@main
struct EdgePortalsApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    init() {
        PortalEngine.shared.start()
        _ = PortalStore.shared

        if !Defaults[.hasLaunched] {
            autoConfigure()
            Defaults[.hasLaunched] = true
        }

    }

    var body: some Scene {
        MenuBarExtra("Edge Portals", systemImage: "rectangle.split.2x1") {
            MenuBarContentView()
        }
        .menuBarExtraStyle(.menu)

        Settings {
            SettingsView()
        }
        .windowResizability(.contentSize)
    }

    private func autoConfigure() {
        let displays = PortalEngine.shared.activeDisplays
        guard displays.count >= 2 else { return }
        let primary = displays.first { $0.isBuiltIn } ?? displays[0]
        let others = displays.filter { $0.displayID != primary.displayID }
        guard let external = others.first else { return }
        PortalStore.shared.setEdgeTarget(from: primary.displayID, edge: .right, to: external.displayID)
        Log.info("Auto-configured: \(primary.name) right edge → \(external.name)", category: Log.engine)
    }
}
