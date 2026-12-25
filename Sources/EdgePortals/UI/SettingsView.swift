import Defaults
import SwiftUI

struct SettingsView: View {
    private let engine = PortalEngine.shared
    private let store = PortalStore.shared
    @State private var launchAtLogin = LoginItem.isEnabled

    var body: some View {
        Form {
            Section {
                headerRow
            }
            .listRowBackground(Color.clear)

            if engine.needsPermission {
                Section("Permissions") {
                    PermissionBannerView()
                }
            }

            if engine.activeDisplays.count < 2 {
                Section {
                    EmptyStateView()
                }
                .listRowBackground(Color.clear)
            } else {
                ForEach(engine.activeDisplays) { display in
                    DisplaySection(
                        display: display,
                        otherDisplays: engine.activeDisplays.filter { $0.displayID != display.displayID }
                    )
                }
            }

            Section("General") {
                Toggle("Start at Login", isOn: Binding(
                    get: { launchAtLogin },
                    set: { launchAtLogin = LoginItem.set($0) }
                ))

                Defaults.Toggle(key: .cornerDeadZonesEnabled) {
                    Text("Corner dead zones")
                    Text("Portals stay off near screen corners, so they don't clash with Hot Corners.")
                }

                HStack(spacing: 12) {
                    Button("Reset to Defaults", role: .destructive) {
                        store.clearAll()
                    }
                    .buttonStyle(.borderless)

                    Spacer()

                    Menu("Presets") {
                        Button("Save Current as Preset…") {
                            store.savePreset(name: "Preset \(store.presets.count + 1)")
                        }

                        Divider()

                        PresetList()
                    }
                    .menuStyle(.borderlessButton)

                    Text("v\(AppInfo.version)")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }

            TuningSection()
        }
        .formStyle(.grouped)
        .frame(minWidth: 480, idealWidth: 580, maxWidth: .infinity,
               minHeight: 520, idealHeight: 680, maxHeight: .infinity)
        .scrollContentBackground(.hidden)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var headerRow: some View {
        HStack(spacing: DesignTokens.Spacing.md) {
            Image(systemName: "rectangle.split.2x1")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(Color.accentColor)
                .frame(width: 34, height: 34)
                .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: DesignTokens.Radius.md))

            VStack(alignment: .leading, spacing: 2) {
                Text("Edge Portals")
                    .font(.title3.weight(.semibold))
                Text("Choose which screen edges let your cursor cross to another display.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()

            Toggle("Enabled", isOn: Binding(get: { engine.enabled }, set: { engine.setEnabled($0) }))
                .toggleStyle(.switch)
                .controlSize(.regular)
        }
        .padding(.vertical, DesignTokens.Spacing.xs)
    }
}
