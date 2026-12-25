import CoreGraphics
import Foundation

struct CrossingSettings {
    var triggerThreshold: CGFloat
    var edgeTolerance: CGFloat
    var landingInset: CGFloat
    var momentumCarry: CGFloat
    var warpCooldown: TimeInterval
    var cornerDeadZone: CGFloat
}

struct CursorMove {
    let point: CGPoint
    let delta: CGVector
    let time: TimeInterval
}

struct CrossingTracker {
    private var overshoot: [String: CGFloat] = [:]
    private var lastWarpTime: TimeInterval = -.infinity

    mutating func reset() {
        overshoot.removeAll()
        lastWarpTime = -.infinity
    }

    mutating func process(_ move: CursorMove, portals: [Portal], displays: [DisplayRect],
                          settings: CrossingSettings) -> CGPoint? {
        guard move.delta != .zero, move.time - lastWarpTime >= settings.warpCooldown,
              let source = CrossingGeometry.nearestDisplay(move.point, in: displays) else { return nil }

        for portal in portals where portal.fromDisplay == source.id {
            guard let destination = displays.first(where: { $0.id == portal.toDisplay }) else { continue }
            let pressure = CrossingGeometry.pressure(edge: portal.fromEdge, source: source.rect, point: move.point,
                                                     delta: move.delta, tolerance: settings.edgeTolerance)
            let pinned = pressure.pinned
                && !CrossingGeometry.isNearCorner(move.point, edge: portal.fromEdge, source: source.rect,
                                                  deadZone: settings.cornerDeadZone)
            if pinned && pressure.pushOut > 0 {
                overshoot[portal.id, default: 0] += pressure.pushOut
            } else if pressure.pushOut < 0 || !pinned {
                overshoot[portal.id] = 0
            } else {
                overshoot[portal.id, default: 0] -= 0.5
            }

            let carry = overshoot[portal.id, default: 0]
            guard carry >= settings.triggerThreshold else { continue }
            overshoot.removeAll()
            lastWarpTime = move.time
            return CrossingGeometry.landing(edge: portal.fromEdge, source: source.rect,
                                            destination: destination.rect, point: move.point,
                                            inset: settings.landingInset + min(carry, settings.momentumCarry))
        }
        return nil
    }
}
