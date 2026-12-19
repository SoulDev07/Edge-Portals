import Foundation
import Defaults
import Testing
@testable import EdgePortals

/// Uses the test process's own defaults domain, never the app's.
@MainActor
@Suite(.serialized)
struct PortalStoreTests {
    let store = PortalStore.shared

    init() { store.clearAll() }

    @Test func settingAnEdgeAddsTheReturnRoute() {
        store.setEdgeTarget(from: 1, edge: .right, to: 2)
        #expect(store.portal(from: 1, edge: .right)?.toDisplay == 2)
        #expect(store.portal(from: 2, edge: .left)?.toDisplay == 1)

        store.setEdgeTarget(from: 1, edge: .right, to: nil)
        #expect(store.portals.isEmpty)
    }

    @Test func targetingTheSameDisplayIsIgnored() {
        store.setEdgeTarget(from: 1, edge: .top, to: 1)
        #expect(store.portals.isEmpty)
    }

    @Test func remapsRoutesWhenDisplayIDsChange() {
        store.setEdgeTarget(from: 1, edge: .right, to: 2)
        store.remapPortals(identities: [(1, "Display 1"), (7, "Display 2")])
        #expect(store.portal(from: 1, edge: .right)?.toDisplay == 7)
        #expect(store.portal(from: 7, edge: .left)?.toDisplay == 1)
    }

    @Test func presetsRestoreRoutes() throws {
        store.setEdgeTarget(from: 1, edge: .bottom, to: 2)
        store.savePreset(name: "Desk")
        store.clearAll()
        store.loadPreset(try #require(store.presets.last))
        #expect(store.portals.count == 2)
        #expect(Defaults[.presets].last?.name == "Desk")
    }

    @Test func changesAreSaved() async throws {
        store.setEdgeTarget(from: 1, edge: .left, to: 2)
        try await Task.sleep(for: .seconds(1))
        #expect(Defaults[.portalConfig] == store.portals)
    }

    @Test func readsTheStoredSettingsFormat() {
        let route = #"{"fromDisplay":1,"fromEdge":"top","fromIdentity":"A","toDisplay":2,"toIdentity":"B"}"#
        UserDefaults.standard.set([route], forKey: "edgePortals.config.v1")
        #expect(Defaults[.portalConfig].first?.fromEdge == .top)
        let preset = #"{"createdAt":0,"id":"AA302477-6DB9-45C7-9D36-2621EE323CD2","name":"P","portals":[\#(route)]}"#
        UserDefaults.standard.set([preset], forKey: "edgePortals.presets")
        #expect(Defaults[.presets].first?.portals.count == 1)
    }
}

struct EdgeTextTests {
    @Test func labelsAndSymbols() {
        #expect(PortalEdge.allCases.map(\.label) == ["Left Edge", "Right Edge", "Top Edge", "Bottom Edge"])
        #expect(PortalEdge.allCases.map(\.shortLabel) == ["Left", "Right", "Top", "Bottom"])
        #expect(PortalEdge.allCases.map(\.symbolName) == ["arrow.left.to.line", "arrow.right.to.line",
                                                          "arrow.up.to.line", "arrow.down.to.line"])
    }
}
