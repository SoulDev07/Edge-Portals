import AppKit
import Defaults
import Observation
import QuartzCore

/// Coordinates permissions, the event tap and the displays, and moves the cursor through portals.
@MainActor
@Observable
final class PortalEngine {
    static let shared = PortalEngine()

    private(set) var enabled = false
    private(set) var needsPermission = false
    private(set) var activeDisplays: [DisplayInfo] = []

    @ObservationIgnored private lazy var tap = EventTap { [unowned self] in handle($0) }
    @ObservationIgnored private var displayRects: [DisplayRect] = []
    @ObservationIgnored private var overshoot: [String: CGFloat] = [:]
    @ObservationIgnored private var lastWarpTime: TimeInterval = 0
    @ObservationIgnored private var refreshTask: Task<Void, Never>?
    @ObservationIgnored private var permissionTimer: Timer?

    private init() {}

    func start() {
        PortalStore.shared.identityProvider = { [weak self] id in
            self?.activeDisplays.first(where: { $0.displayID == id })?.name
        }
        refreshDisplays()
        _ = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            // Debounce: displays often report several changes in quick succession.
            MainActor.assumeIsolated {
                self?.refreshTask?.cancel()
                self?.refreshTask = Task { @MainActor [weak self] in
                    try? await Task.sleep(for: .milliseconds(500))
                    guard !Task.isCancelled else { return }
                    self?.refreshDisplays()
                }
            }
        }
        if Defaults[.engineEnabled] {
            setEnabled(true)
        }
    }

    func setEnabled(_ on: Bool) {
        Defaults[.engineEnabled] = on
        enabled = on

        guard on else {
            needsPermission = false
            permissionTimer?.invalidate()
            permissionTimer = nil
            stopTap()
            return
        }
        guard Permissions.granted else {
            needsPermission = true
            Permissions.promptForMissing()
            monitorPermissions(every: 10)
            return
        }
        needsPermission = !tap.start()
        monitorPermissions(every: needsPermission ? 2 : 10)
    }

    /// Checks every 10 s, or every 2 s while the tap cannot be created despite having permission.
    private func monitorPermissions(every interval: TimeInterval) {
        guard permissionTimer?.timeInterval != interval else { return }
        permissionTimer?.invalidate()
        let timer = Timer(timeInterval: interval, repeats: true) { _ in
            MainActor.assumeIsolated { PortalEngine.shared.checkPermissions() }
        }
        RunLoop.main.add(timer, forMode: .common)
        permissionTimer = timer
    }

    private func checkPermissions() {
        guard Permissions.granted else {
            if tap.isRunning {
                stopTap()
                needsPermission = true
            }
            return
        }
        guard enabled, !tap.isRunning else { return }
        needsPermission = !tap.start()
        monitorPermissions(every: needsPermission ? 2 : 10)
    }

    private func stopTap() {
        tap.stop()
        overshoot.removeAll()
        lastWarpTime = 0
    }

    private func refreshDisplays() {
        let displays = Displays.active()
        activeDisplays = displays.map(\.info)
        displayRects = displays.map { ($0.info.displayID, $0.rect) }
        if !displays.isEmpty {
            PortalStore.shared.remapPortals(identities: activeDisplays.map { ($0.displayID, $0.name) })
        }
    }

    private func handle(_ event: CGEvent) {
        guard enabled else { return }

        let delta = CGVector(dx: event.getDoubleValueField(.mouseEventDeltaX),
                             dy: event.getDoubleValueField(.mouseEventDeltaY))
        guard delta != .zero else { return }

        let now = CACurrentMediaTime()
        guard now - lastWarpTime >= Defaults[.warpCooldown] else { return }

        let point = event.location
        guard let source = CrossingGeometry.nearestDisplay(point, in: displayRects) else { return }

        for portal in PortalStore.shared.portals where portal.fromDisplay == source.id {
            guard let destination = displayRects.first(where: { $0.id == portal.toDisplay }) else { continue }
            let pressure = CrossingGeometry.pressure(edge: portal.fromEdge, source: source.rect, point: point,
                                                     delta: delta, tolerance: Defaults[.edgeTolerance])
            if pressure.pinned && pressure.pushOut > 0 {
                overshoot[portal.id, default: 0] += pressure.pushOut
            } else if pressure.pushOut < 0 || !pressure.pinned {
                overshoot[portal.id] = 0
            } else {
                overshoot[portal.id, default: 0] -= 0.5
            }

            let carry = overshoot[portal.id, default: 0]
            guard carry >= Defaults[.triggerThreshold] else { continue }
            overshoot.removeAll()
            lastWarpTime = now
            let inset = Defaults[.landingInset] + min(carry, Defaults[.momentumCarry])
            warp(to: CrossingGeometry.landing(edge: portal.fromEdge, source: source.rect,
                                              destination: destination.rect, point: point, inset: inset))
            break
        }
    }

    private func warp(to target: CGPoint) {
        CGAssociateMouseAndMouseCursorPosition(1)
        CGWarpMouseCursorPosition(target)
        if let move = CGEvent(mouseEventSource: nil, mouseType: .mouseMoved,
                              mouseCursorPosition: target, mouseButton: .left) {
            move.post(tap: .cgSessionEventTap)
        }
    }
}
