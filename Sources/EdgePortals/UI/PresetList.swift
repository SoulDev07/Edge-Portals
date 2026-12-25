import SwiftUI

struct PresetList: View {
    private let store = PortalStore.shared

    var body: some View {
        if store.presets.isEmpty {
            Text("No presets saved")
                .foregroundStyle(.secondary)
                .disabled(true)
        } else {
            ForEach(store.presets) { preset in
                Button(preset.name) {
                    store.loadPreset(preset)
                }
            }
        }
    }
}
