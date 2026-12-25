import Foundation
import CoreGraphics
import Defaults
import Observation

@MainActor
@Observable
final class PortalStore {
    static let shared = PortalStore()

    private(set) var portals = Defaults[.portalConfig] {
        didSet { Defaults[.portalConfig] = portals }
    }
    private(set) var presets = Defaults[.presets] {
        didSet { Defaults[.presets] = presets }
    }

    private var displays: [DisplayInfo] = []

    private init() {}

    func portal(from display: CGDirectDisplayID, edge: PortalEdge) -> Portal? {
        portals.first { $0.fromDisplay == display && $0.fromEdge == edge }
    }

    func setEdgeTarget(from display: CGDirectDisplayID, edge: PortalEdge, to target: CGDirectDisplayID?) {
        let oldTarget = portals.first { $0.fromDisplay == display && $0.fromEdge == edge }?.toDisplay
        portals.removeAll { $0.fromDisplay == display && $0.fromEdge == edge }

        if let oldTarget {
            portals.removeAll {
                $0.fromDisplay == oldTarget &&
                $0.fromEdge == edge.opposite &&
                $0.toDisplay == display
            }
        }

        guard let target, target != display else { return }

        let fromIdentity = identity(of: display)
        let toIdentity = identity(of: target)
        portals.append(Portal(fromDisplay: display, fromEdge: edge, toDisplay: target,
                              fromIdentity: fromIdentity, toIdentity: toIdentity))

        if !portals.contains(where: { $0.fromDisplay == target && $0.fromEdge == edge.opposite }) {
            portals.append(Portal(fromDisplay: target, fromEdge: edge.opposite, toDisplay: display,
                                  fromIdentity: toIdentity, toIdentity: fromIdentity))
        }
    }

    func clearAll() {
        portals.removeAll()
    }

    func savePreset(name: String) {
        presets.append(PortalPreset(name: name, portals: portals))
    }

    func loadPreset(_ preset: PortalPreset) {
        portals = remapped(preset.portals)
    }

    func updateDisplays(_ connected: [DisplayInfo]) {
        displays = connected
        portals = remapped(portals)
        presets = presets.map { preset in
            var updated = preset
            updated.portals = remapped(preset.portals)
            return updated
        }
    }

    private func identity(of display: CGDirectDisplayID) -> String {
        displays.first { $0.displayID == display }?.uuid ?? "Display \(display)"
    }

    private func remapped(_ routes: [Portal]) -> [Portal] {
        routes.map { portal in
            let from = resolve(portal.fromDisplay, portal.fromIdentity)
            let to = resolve(portal.toDisplay, portal.toIdentity)
            return Portal(fromDisplay: from.id, fromEdge: portal.fromEdge, toDisplay: to.id,
                          fromIdentity: from.identity, toIdentity: to.identity)
        }
    }

    /// Routes saved by older versions hold a display name, which is upgraded to its UUID here.
    private func resolve(_ id: CGDirectDisplayID,
                         _ identity: String) -> (id: CGDirectDisplayID, identity: String) {
        if let match = displays.first(where: { $0.uuid == identity }) {
            return (match.displayID, identity)
        }
        if let match = displays.first(where: { $0.displayID == id && $0.name == identity })
            ?? displays.first(where: { $0.name == identity }) {
            return (match.displayID, match.uuid)
        }
        let isTaken = displays.contains { $0.displayID == id }
        return (isTaken ? kCGNullDirectDisplay : id, identity)
    }
}
