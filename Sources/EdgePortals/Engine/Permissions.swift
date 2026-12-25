import ApplicationServices

@MainActor
enum Permissions {
    static var granted: Bool { CGPreflightListenEventAccess() && AXIsProcessTrusted() }

    static func promptForMissing() {
        if !CGPreflightListenEventAccess() {
            _ = CGRequestListenEventAccess()
        } else {
            _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
        }
    }
}
