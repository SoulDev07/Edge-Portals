import CoreGraphics
import Testing
@testable import EdgePortals

struct CrossingTrackerTests {
    private let displays: [DisplayRect] = [
        (1, CGRect(x: 0, y: 0, width: 1000, height: 800)),
        (2, CGRect(x: 2000, y: 0, width: 1000, height: 800))
    ]
    private let portals = [Portal(fromDisplay: 1, fromEdge: .right, toDisplay: 2,
                                  fromIdentity: "A", toIdentity: "B")]
    private let settings = CrossingSettings(triggerThreshold: 10, edgeTolerance: 1.5, landingInset: 2,
                                            momentumCarry: 0, warpCooldown: 0.12, cornerDeadZone: 0)

    private func push(_ tracker: inout CrossingTracker, by dx: CGFloat, at time: Double = 1,
                      y: CGFloat = 400, deadZone: CGFloat = 0) -> CGPoint? {
        var settings = settings
        settings.cornerDeadZone = deadZone
        let move = CursorMove(point: CGPoint(x: 999.5, y: y), delta: CGVector(dx: dx, dy: 0), time: time)
        return tracker.process(move, portals: portals, displays: displays, settings: settings)
    }

    @Test func firesOnceThePushAddsUp() {
        var tracker = CrossingTracker()
        #expect(push(&tracker, by: 6) == nil)
        #expect(push(&tracker, by: 6) == CGPoint(x: 2002, y: 400))
    }

    @Test func pullingBackStartsOver() {
        var tracker = CrossingTracker()
        #expect(push(&tracker, by: 6) == nil)
        #expect(push(&tracker, by: -1) == nil)
        #expect(push(&tracker, by: 6) == nil)
    }

    @Test func waitsForTheCooldown() {
        var tracker = CrossingTracker()
        #expect(push(&tracker, by: 20, at: 1) != nil)
        #expect(push(&tracker, by: 20, at: 1.05) == nil)
        #expect(push(&tracker, by: 20, at: 1.2) != nil)
    }

    @Test(arguments: [CGFloat(5), 795])
    func deadZonesBlockBothCorners(y: CGFloat) {
        var tracker = CrossingTracker()
        #expect(push(&tracker, by: 20, y: y, deadZone: 20) == nil)
        #expect(push(&tracker, by: 20, y: y) != nil)
    }

    @Test func deadZonesLeaveTheMiddleOpen() {
        var tracker = CrossingTracker()
        #expect(push(&tracker, by: 20, deadZone: 10_000) != nil)
    }
}
