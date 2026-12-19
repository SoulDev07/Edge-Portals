import CoreGraphics
import Testing
@testable import EdgePortals

struct CrossingGeometryTests {
    let source = CGRect(x: 0, y: 0, width: 1000, height: 800)
    let destination = CGRect(x: 2000, y: 100, width: 2000, height: 1600)

    @Test(arguments: [
        (PortalEdge.left, CGPoint(x: 0, y: 200), CGVector(dx: -3, dy: 0), CGPoint(x: 3990, y: 500)),
        (.right, CGPoint(x: 1000, y: 200), CGVector(dx: 3, dy: 0), CGPoint(x: 2010, y: 500)),
        (.top, CGPoint(x: 250, y: 0), CGVector(dx: 0, dy: -3), CGPoint(x: 2500, y: 1690)),
        (.bottom, CGPoint(x: 250, y: 800), CGVector(dx: 0, dy: 3), CGPoint(x: 2500, y: 110)),
    ])
    func crossing(edge: PortalEdge, point: CGPoint, delta: CGVector, landing: CGPoint) {
        let pressure = CrossingGeometry.pressure(edge: edge, source: source, point: point, delta: delta, tolerance: 1.5)
        #expect(pressure.pinned && pressure.pushOut == 3)
        #expect(CrossingGeometry.landing(edge: edge, source: source, destination: destination,
                                         point: point, inset: 10) == landing)
    }

    @Test(arguments: PortalEdge.allCases)
    func notPinnedAwayFromTheEdge(edge: PortalEdge) {
        let pressure = CrossingGeometry.pressure(edge: edge, source: source, point: CGPoint(x: 500, y: 400),
                                                 delta: CGVector(dx: 3, dy: 3), tolerance: 1.5)
        #expect(!pressure.pinned)
    }

    @Test func outsideTheSpanIsNotPinned() {
        let right = CrossingGeometry.pressure(edge: .right, source: source, point: CGPoint(x: 1000, y: 900),
                                              delta: CGVector(dx: 3, dy: 0), tolerance: 1.5)
        let top = CrossingGeometry.pressure(edge: .top, source: source, point: CGPoint(x: 1100, y: 0),
                                            delta: CGVector(dx: 0, dy: -3), tolerance: 1.5)
        #expect(!right.pinned && !top.pinned)
    }

    @Test func landingStaysInsideASmallDestination() {
        let tiny = CGRect(x: 0, y: 0, width: 5, height: 5)
        let landings = PortalEdge.allCases.map {
            CrossingGeometry.landing(edge: $0, source: source, destination: tiny, point: .zero, inset: 100)
        }
        #expect(landings == [CGPoint(x: 1, y: 0), CGPoint(x: 4, y: 0), CGPoint(x: 0, y: 1), CGPoint(x: 0, y: 4)])
    }

    @Test func nearestDisplayPrefersTheContainingOne() {
        let all: [DisplayRect] = [(1, source), (2, destination)]
        #expect(CrossingGeometry.nearestDisplay(CGPoint(x: 2500, y: 500), in: all)?.id == 2)
        #expect(CrossingGeometry.nearestDisplay(CGPoint(x: 1100, y: 400), in: all)?.id == 1)
        #expect(CrossingGeometry.nearestDisplay(.zero, in: [])?.id == nil)
    }
}
