import Foundation
import CoreGraphics
import Defaults

enum PortalEdge: String, Codable, CaseIterable, Identifiable, Sendable {
    case left, right, top, bottom

    var id: String { rawValue }

    var shortLabel: String { rawValue.capitalized }
    var label: String { "\(shortLabel) Edge" }

    var symbolName: String {
        switch self {
        case .left: return "arrow.left.to.line"
        case .right: return "arrow.right.to.line"
        case .top: return "arrow.up.to.line"
        case .bottom: return "arrow.down.to.line"
        }
    }

    var opposite: PortalEdge {
        switch self {
        case .left: return .right
        case .right: return .left
        case .top: return .bottom
        case .bottom: return .top
        }
    }
}

struct Portal: Codable, Hashable, Identifiable, Sendable {
    let fromDisplay: CGDirectDisplayID
    let fromEdge: PortalEdge
    let toDisplay: CGDirectDisplayID
    let fromIdentity: String
    let toIdentity: String

    var id: String { "\(fromDisplay)-\(fromEdge.rawValue)-\(toDisplay)" }
}

struct DisplayInfo: Identifiable, Hashable, Sendable {
    let displayID: CGDirectDisplayID
    let uuid: String
    let name: String
    let pixelSize: CGSize
    let isBuiltIn: Bool

    var id: CGDirectDisplayID { displayID }

    var sizeLabel: String {
        "\(Int(pixelSize.width))×\(Int(pixelSize.height))"
    }

    var subtitle: String {
        isBuiltIn ? "\(sizeLabel) · Built-in" : sizeLabel
    }
}

struct PortalPreset: Codable, Identifiable, Sendable {
    let id: UUID
    var name: String
    var portals: [Portal]
    let createdAt: Date

    init(name: String, portals: [Portal]) {
        self.id = UUID()
        self.name = name
        self.portals = portals
        self.createdAt = Date()
    }
}

extension Portal: Defaults.Serializable {}
extension PortalPreset: Defaults.Serializable {}
