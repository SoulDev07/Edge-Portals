import Foundation
import CoreGraphics
import AppKit
import ServiceManagement
import os.log
import Observation

@MainActor
@Observable
final class SettingsViewModel {

    let engine: PortalEngine
    let store: PortalStore

    var launchAtLogin: Bool {
        didSet {
            guard launchAtLogin != oldValue else { return }
            do {
                if launchAtLogin {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                Log.ui.error("Launch at login update failed: \(error.localizedDescription, privacy: .public)")
                launchAtLogin = oldValue
            }
        }
    }

    init(engine: PortalEngine = .shared, store: PortalStore = .shared) {
        self.engine = engine
        self.store = store
        self.launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    var displays: [DisplayInfo] { engine.activeDisplays }

    var isEnabled: Bool {
        get { engine.enabled }
        set { engine.setEnabled(newValue) }
    }

    var needsPermission: Bool { engine.needsPermission }

    func setEdgeTarget(from display: CGDirectDisplayID, edge: PortalEdge, to target: CGDirectDisplayID?) {
        store.setEdgeTarget(from: display, edge: edge, to: target)
    }

    func portalTarget(from display: CGDirectDisplayID, edge: PortalEdge) -> CGDirectDisplayID? {
        store.portal(from: display, edge: edge)?.toDisplay
    }

    func otherDisplays(excluding displayID: CGDirectDisplayID) -> [DisplayInfo] {
        displays.filter { $0.displayID != displayID }
    }

    func resetToDefaults() {
        store.clearAll()
    }

    func savePreset(name: String) {
        store.savePreset(name: name)
    }

    func loadPreset(_ preset: PortalPreset) {
        store.loadPreset(preset)
    }
}
