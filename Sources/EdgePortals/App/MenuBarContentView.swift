import SwiftUI

struct MenuBarContentView: View {
    private let engine = PortalEngine.shared
    private let store = PortalStore.shared

    @Environment(\.openSettings) private var openSettingsAction

    var body: some View {
        Button(engine.enabled ? "Disable Edge Portals" : "Enable Edge Portals") {
            engine.setEnabled(!engine.enabled)
        }

        Button("Settings…") {
            // \.openSettings is SwiftUI's public API for surfacing the
            // Settings scene; the private showSettingsWindow: selector is
            // unreliable on current macOS. Activating first ensures the
            // window can become key on a menu-bar-only (LSUIElement) app.
            NSApp.activate(ignoringOtherApps: true)
            openSettingsAction()
        }

        Menu("Presets") {
            if store.presets.isEmpty {
                Text("No presets saved")
                    .disabled(true)
            } else {
                ForEach(store.presets) { preset in
                    Button(preset.name) {
                        store.loadPreset(preset)
                    }
                }
            }
        }

        Divider()

        Text("\(store.portals.count) portal\(store.portals.count == 1 ? "" : "s")")
            .disabled(true)

        Divider()

        Button("About Edge Portals") {
            NSApp.activate(ignoringOtherApps: true)
            NSApp.orderFrontStandardAboutPanel(nil)
        }

        Divider()

        Button("Quit Edge Portals") {
            NSApp.terminate(nil)
        }
    }
}
