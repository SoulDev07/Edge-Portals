import AppKit
import Defaults
import Observation
import QuartzCore

@MainActor
@Observable
final class PortalEngine {
    static let shared = PortalEngine()

    private(set) var enabled = false
    private(set) var needsPermission = false
    private(set) var activeDisplays: [DisplayInfo] = []

    @ObservationIgnored private lazy var tap = EventTap { [unowned self] in handle($0) }
    @ObservationIgnored private var displayRects: [DisplayRect] = []
    @ObservationIgnored private var tracker = CrossingTracker()
    @ObservationIgnored private var refreshTask: Task<Void, Never>?
    @ObservationIgnored private var permissionTimer: Timer?

    private init() {}

    func start() {
        refreshDisplays()
        _ = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { _ in
            MainActor.assumeIsolated {
                self.refreshTask?.cancel()
                self.refreshTask = Task {
                    try? await Task.sleep(for: .milliseconds(500))
                    guard !Task.isCancelled else { return }
                    self.refreshDisplays()
                }
            }
        }
        if Defaults[.engineEnabled], !enabled {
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
        tracker.reset()
    }

    private func refreshDisplays() {
        let displays = Displays.active()
        activeDisplays = displays.map(\.info)
        displayRects = displays.map { ($0.info.displayID, $0.rect) }
        PortalStore.shared.updateDisplays(activeDisplays)
        configureFirstLaunch()
    }

    private func configureFirstLaunch() {
        guard !Defaults[.hasLaunched] else { return }
        if PortalStore.shared.portals.isEmpty {
            guard activeDisplays.count >= 2 else { return }
            let primary = activeDisplays.first { $0.isBuiltIn } ?? activeDisplays[0]
            guard let external = activeDisplays.first(where: { $0.displayID != primary.displayID }) else { return }
            PortalStore.shared.setEdgeTarget(from: primary.displayID, edge: .right, to: external.displayID)
            Log.engine.info("Auto-configured: \(primary.name) right edge → \(external.name)")
            setEnabled(true)
        }
        Defaults[.hasLaunched] = true
    }

    private func handle(_ event: CGEvent) {
        guard enabled else { return }

        let move = CursorMove(point: event.location,
                              delta: CGVector(dx: event.getDoubleValueField(.mouseEventDeltaX),
                                              dy: event.getDoubleValueField(.mouseEventDeltaY)),
                              time: CACurrentMediaTime())
        guard let target = tracker.process(move, portals: PortalStore.shared.portals,
                                           displays: displayRects, settings: currentSettings) else { return }
        warp(to: target, continuing: event)
    }

    private var currentSettings: CrossingSettings {
        CrossingSettings(triggerThreshold: Defaults[.triggerThreshold],
                         edgeTolerance: Defaults[.edgeTolerance],
                         landingInset: Defaults[.landingInset],
                         momentumCarry: Defaults[.momentumCarry],
                         warpCooldown: Defaults[.warpCooldown],
                         cornerDeadZone: Defaults[.cornerDeadZonesEnabled] ? Defaults[.cornerDeadZoneSize] : 0)
    }

    private func warp(to target: CGPoint, continuing event: CGEvent) {
        CGAssociateMouseAndMouseCursorPosition(1)
        CGWarpMouseCursorPosition(target)
        let button: CGMouseButton = switch event.type {
        case .rightMouseDragged: .right
        case .otherMouseDragged: .center
        default: .left
        }
        guard let move = CGEvent(mouseEventSource: nil, mouseType: event.type,
                                 mouseCursorPosition: target, mouseButton: button) else { return }
        move.setIntegerValueField(.mouseEventButtonNumber,
                                  value: event.getIntegerValueField(.mouseEventButtonNumber))
        move.flags = event.flags
        move.post(tap: .cgSessionEventTap)
    }
}
