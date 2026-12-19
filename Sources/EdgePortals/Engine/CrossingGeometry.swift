import CoreGraphics

typealias DisplayRect = (id: CGDirectDisplayID, rect: CGRect)

/// Pure edge-crossing math in global display coordinates (top-left origin).
enum CrossingGeometry {
    /// Whether the cursor is pinned to `edge`, and how far this move pushes past it.
    static func pressure(edge: PortalEdge, source: CGRect, point: CGPoint,
                         delta: CGVector, tolerance: CGFloat) -> (pinned: Bool, pushOut: CGFloat) {
        let src = Axes(source, edge)
        let (along, across) = src.split(point)
        let pinned = abs(along - (src.isFar ? src.along.max : src.along.min)) <= tolerance
            && src.across.min <= across && across <= src.across.max
        return (pinned, (src.isHorizontal ? delta.dx : delta.dy) * (src.isFar ? 1 : -1))
    }

    /// Where the cursor lands: same relative position, `inset` points in from the opposite side.
    static func landing(edge: PortalEdge, source: CGRect, destination: CGRect,
                        point: CGPoint, inset: CGFloat) -> CGPoint {
        let src = Axes(source, edge)
        let dst = Axes(destination, edge)
        let relative = min(max((src.split(point).across - src.across.min) / max(src.across.length, 1), 0), 1)
        let along = src.isFar
            ? min(dst.along.min + inset, dst.along.max - 1)
            : max(dst.along.max - inset, dst.along.min + 1)
        let across = dst.across.min + relative * dst.across.length
        return src.isHorizontal ? CGPoint(x: along, y: across) : CGPoint(x: across, y: along)
    }

    /// The display containing `p`, or the closest one.
    static func nearestDisplay(_ p: CGPoint, in all: [DisplayRect]) -> DisplayRect? {
        if let hit = all.first(where: {
            $0.rect.minX <= p.x && p.x < $0.rect.maxX
                && $0.rect.minY <= p.y && p.y < $0.rect.maxY
        }) { return hit }
        return all.min { distance(p, to: $0.rect) < distance(p, to: $1.rect) }
    }

    private static func distance(_ p: CGPoint, to r: CGRect) -> CGFloat {
        let dx = max(r.minX - p.x, 0, p.x - r.maxX)
        let dy = max(r.minY - p.y, 0, p.y - r.maxY)
        return max(dx, dy)
    }

    private typealias Span = (min: CGFloat, max: CGFloat, length: CGFloat)

    /// A rectangle seen from an edge: `along` points through the edge, `across` runs beside it.
    private struct Axes {
        let isHorizontal: Bool
        /// True for the right and bottom edges, which sit at the larger coordinate.
        let isFar: Bool
        let along: Span
        let across: Span

        init(_ rect: CGRect, _ edge: PortalEdge) {
            isHorizontal = edge == .left || edge == .right
            isFar = edge == .right || edge == .bottom
            let x: Span = (rect.minX, rect.maxX, rect.width)
            let y: Span = (rect.minY, rect.maxY, rect.height)
            along = isHorizontal ? x : y
            across = isHorizontal ? y : x
        }

        func split(_ point: CGPoint) -> (along: CGFloat, across: CGFloat) {
            isHorizontal ? (point.x, point.y) : (point.y, point.x)
        }
    }
}
