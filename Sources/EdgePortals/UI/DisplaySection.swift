import SwiftUI

struct DisplaySection: View {
    let display: DisplayInfo
    let otherDisplays: [DisplayInfo]
    private let store = PortalStore.shared

    var body: some View {
        Section {
            ForEach(PortalEdge.allCases) { edge in
                EdgeRowView(display: display, edge: edge, otherDisplays: otherDisplays)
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
                let activeCount = PortalEdge.allCases.filter { store.portal(from: display.displayID, edge: $0) != nil }.count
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
    private let store = PortalStore.shared

    private var currentTarget: CGDirectDisplayID? {
        store.portal(from: display.displayID, edge: edge)?.toDisplay
    }

    private var isActive: Bool {
        currentTarget != nil
    }

    private var status: String {
        guard let currentTarget else { return "Off — cursor stops at this edge" }
        guard let target = otherDisplays.first(where: { $0.displayID == currentTarget }) else {
            return "Target display is not connected"
        }
        let back = store.portal(from: currentTarget, edge: edge.opposite)?.toDisplay
        if back == display.displayID { return "Cursor crosses here" }
        return "One way — the \(edge.opposite.rawValue) edge of \(target.name) doesn't lead back"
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
                Text(status)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Picker("", selection: Binding(
                get: { currentTarget ?? 0 },
                set: { newValue in
                    store.setEdgeTarget(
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
