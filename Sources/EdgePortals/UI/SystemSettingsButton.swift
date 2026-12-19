import SwiftUI

/// A button that opens a System Settings pane.
struct SystemSettingsButton: View {
    let title: String
    let pane: String

    var body: some View {
        Button(title) {
            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:\(pane)")!)
        }
        .controlSize(.small)
    }
}
