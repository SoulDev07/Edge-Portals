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

    var identityProvider: ((CGDirectDisplayID) -> String?)?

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

        let fromIdentity = identityProvider?(display) ?? "Display \(display)"
        let toIdentity = identityProvider?(target) ?? "Display \(target)"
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
        portals = preset.portals
    }

    func remapPortals(identities: [(id: CGDirectDisplayID, name: String)]) {
        let idByName = Dictionary(grouping: identities) { $0.name }
            .compactMapValues { $0.first?.id }
        let liveIDs = Set(identities.map(\.id))
        portals = portals.map { portal -> Portal in
            var p = portal
            if !liveIDs.contains(p.fromDisplay), let newID = idByName[p.fromIdentity] {
                p = Portal(fromDisplay: newID, fromEdge: p.fromEdge, toDisplay: p.toDisplay,
                           fromIdentity: p.fromIdentity, toIdentity: p.toIdentity)
            }
            if !liveIDs.contains(p.toDisplay), let newID = idByName[p.toIdentity] {
                p = Portal(fromDisplay: p.fromDisplay, fromEdge: p.fromEdge, toDisplay: newID,
                           fromIdentity: p.fromIdentity, toIdentity: p.toIdentity)
            }
            return p
        }
    }
}
