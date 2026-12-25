import SwiftUI

@main
struct EdgePortalsApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    init() {
        PortalEngine.shared.start()
    }

    var body: some Scene {
        MenuBarExtra {
            MenuBarContentView()
        } label: {
            MenuBarLabel()
        }
        .menuBarExtraStyle(.menu)

        Settings {
            SettingsView()
        }
        .windowResizability(.contentSize)
    }
}

private struct MenuBarLabel: View {
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        Image(systemName: "rectangle.split.2x1")
            .accessibilityLabel("Edge Portals")
            .onReceive(NotificationCenter.default.publisher(for: AppDelegate.reopened)) { _ in
                NSApp.activate(ignoringOtherApps: true)
                openSettings()
            }
    }
}
