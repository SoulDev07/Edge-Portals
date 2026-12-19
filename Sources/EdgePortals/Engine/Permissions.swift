import ApplicationServices

@MainActor
enum Permissions {
    /// Both Input Monitoring and Accessibility are required.
    static var granted: Bool { CGPreflightListenEventAccess() && AXIsProcessTrusted() }

    /// Shows the system prompt for the first permission still missing.
    static func promptForMissing() {
        if !CGPreflightListenEventAccess() {
            _ = CGRequestListenEventAccess()
        } else {
            _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
        }
    }
}
