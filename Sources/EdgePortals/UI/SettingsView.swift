import SwiftUI
import CoreGraphics

struct SettingsView: View {
    @State private var viewModel = SettingsViewModel()

    var body: some View {
        Form {
            Section {
                headerRow
            }
            .listRowBackground(Color.clear)

            if viewModel.needsPermission {
                Section("Permissions") {
                    PermissionBannerView()
                }
            }

            if viewModel.displays.count < 2 {
                Section {
                    EmptyStateView()
                }
                .listRowBackground(Color.clear)
            } else {
                ForEach(viewModel.displays, id: \.displayID) { display in
                    DisplaySection(
                        display: display,
                        otherDisplays: viewModel.otherDisplays(excluding: display.displayID),
                        viewModel: viewModel
                    )
                }
            }

            Section("General") {
                Toggle("Start at Login", isOn: $viewModel.launchAtLogin)

                HStack(spacing: 12) {
                    Button("Reset to Defaults", role: .destructive) {
                        viewModel.resetToDefaults()
                    }
                    .buttonStyle(.borderless)

                    Spacer()

                    Menu("Presets") {
                        Button("Save Current as Preset…") {
                            let name = "Preset \(PortalStore.shared.presets.count + 1)"
                            viewModel.savePreset(name: name)
                        }

                        Divider()

                        ForEach(PortalStore.shared.presets) { preset in
                            Button(preset.name) {
                                viewModel.loadPreset(preset)
                            }
                        }

                        if PortalStore.shared.presets.isEmpty {
                            Text("No presets saved")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .menuStyle(.borderlessButton)

                    Text("v\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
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

            Toggle("Enabled", isOn: $viewModel.isEnabled)
                .toggleStyle(.switch)
                .controlSize(.regular)
        }
        .padding(.vertical, DesignTokens.Spacing.xs)
    }
}

private struct PermissionBannerView: View {
    var body: some View {
        HStack(spacing: DesignTokens.Spacing.md) {
            Image(systemName: "lock.shield.fill")
                .font(.title3)
                .foregroundStyle(.yellow)

            VStack(alignment: .leading, spacing: 2) {
                Text("Permission Needed")
                    .font(.subheadline.weight(.semibold))
                Text("Grant both Input Monitoring and Accessibility in System Settings → Privacy & Security.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: DesignTokens.Spacing.md)

            VStack(spacing: DesignTokens.Spacing.xs) {
                Button("Input Monitoring") {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent") {
                        NSWorkspace.shared.open(url)
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

                Button("Accessibility") {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                        NSWorkspace.shared.open(url)
                    }
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(.vertical, DesignTokens.Spacing.xs)
    }
}

private struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            Image(systemName: "display.2")
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(.secondary)
            Text("Connect at least two displays")
                .font(.headline)
            Text("Edge Portals needs multiple displays to create crossing routes.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button("Open Displays Settings") {
                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.displays") {
                    NSWorkspace.shared.open(url)
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, DesignTokens.Spacing.lg)
    }
}

private struct DisplaySection: View {
    let display: DisplayInfo
    let otherDisplays: [DisplayInfo]
    @Bindable var viewModel: SettingsViewModel

    private let edges: [PortalEdge] = [.left, .right, .top, .bottom]

    var body: some View {
        Section {
            ForEach(edges, id: \.rawValue) { edge in
                EdgeRowView(
                    display: display,
                    edge: edge,
                    otherDisplays: otherDisplays,
                    viewModel: viewModel
                )
            }
        } header: {
            HStack(spacing: DesignTokens.Spacing.sm) {
                Image(systemName: display.isBuiltIn ? "laptopcomputer" : "desktopcomputer")
                    .foregroundStyle(Color.accentColor)
                VStack(alignment: .leading, spacing: 0) {
                    Text(display.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(display.subtitle)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                let activeCount = edges.filter { viewModel.portalTarget(from: display.displayID, edge: $0) != nil }.count
                if activeCount > 0 {
                    Badge(text: "\(activeCount) active")
                }
            }
            .textCase(nil)
        }
    }
}

private struct EdgeRowView: View {
    let display: DisplayInfo
    let edge: PortalEdge
    let otherDisplays: [DisplayInfo]
    @Bindable var viewModel: SettingsViewModel

    private var currentTarget: CGDirectDisplayID? {
        viewModel.portalTarget(from: display.displayID, edge: edge)
    }

    private var isActive: Bool {
        currentTarget != nil
    }

    var body: some View {
        HStack(spacing: DesignTokens.Spacing.md) {
            Image(systemName: edge.symbolName)
                .symbolRenderingMode(.hierarchical)
                .font(.body.weight(.medium))
                .frame(width: 22)
                .foregroundStyle(isActive ? Color.accentColor : Color.secondary)

            VStack(alignment: .leading, spacing: 1) {
                Text(edge.label)
                    .font(.body)
                Text(isActive ? "Cursor crosses here" : "Off — cursor stops at this edge")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Picker("", selection: Binding(
                get: { currentTarget ?? 0 },
                set: { newValue in
                    viewModel.setEdgeTarget(
                        from: display.displayID,
                        edge: edge,
                        to: newValue == 0 ? nil : newValue
                    )
                }
            )) {
                Text("Off").tag(CGDirectDisplayID(0))
                ForEach(otherDisplays) { target in
                    Text("\(edge.shortLabel) → \(target.name)")
                        .tag(target.displayID)
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .fixedSize()
            .accessibilityLabel("\(edge.label) target")
        }
        .padding(.vertical, DesignTokens.Spacing.xs)
    }
}
