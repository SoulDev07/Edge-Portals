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
            NSApp.activate(ignoringOtherApps: true)
            openSettingsAction()
        }

        Menu("Presets") {
            PresetList()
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
