import SwiftUI

struct PermissionBannerView: View {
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
                SystemSettingsButton(title: "Input Monitoring",
                                     pane: "com.apple.preference.security?Privacy_ListenEvent")
                    .buttonStyle(.borderedProminent)

                SystemSettingsButton(title: "Accessibility",
                                     pane: "com.apple.preference.security?Privacy_Accessibility")
                    .buttonStyle(.bordered)
            }
        }
        .padding(.vertical, DesignTokens.Spacing.xs)
    }
}

struct EmptyStateView: View {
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

            SystemSettingsButton(title: "Open Displays Settings", pane: "com.apple.preference.displays")
                .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, DesignTokens.Spacing.lg)
    }
}
