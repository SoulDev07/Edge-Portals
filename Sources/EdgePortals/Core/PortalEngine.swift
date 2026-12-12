import AppKit
import Defaults
import CoreGraphics
import QuartzCore
import Observation

@MainActor
@Observable
final class PortalEngine {
    static let shared = PortalEngine()

    private(set) var enabled = false
    private(set) var needsPermission = false
    private(set) var activeDisplays: [DisplayInfo] = []

    private var edgeTolerance: CGFloat {
        CGFloat(Defaults[.edgeTolerance])
    }

    private var landingInset: CGFloat {
        CGFloat(Defaults[.landingInset])
    }

    private var warpCooldown: TimeInterval {
        Defaults[.warpCooldown]
    }

    private var triggerThreshold: CGFloat {
        CGFloat(Defaults[.triggerThreshold])
    }

    private var momentumCarry: CGFloat {
        CGFloat(Defaults[.momentumCarry])
    }

    private var eventTap: CFMachPort?
    private var tapSource: CFRunLoopSource?
    private let overshootLock = NSLock()
    private var overshoot: [String: CGFloat] = [:]
    private var lastWarpTime: TimeInterval = 0
    private var screensChangedObserver: NSObjectProtocol?
    private var refreshTask: Task<Void, Never>?
    private var permissionTimer: Timer?
    private var retryTimer: Timer?

    private let displayLock = NSLock()
    private var cachedRects: [(id: CGDirectDisplayID, rect: CGRect)] = []

    private init() {}

    deinit {
        MainActor.assumeIsolated {
            self.permissionTimer?.invalidate()
            self.retryTimer?.invalidate()
            if let observer = self.screensChangedObserver {
                NotificationCenter.default.removeObserver(observer)
            }
            self.destroyTap()
        }
    }

    func start() {
        PortalStore.shared.identityProvider = { [weak self] id in
            self?.activeDisplays.first(where: { $0.displayID == id })?.name
        }
        refreshDisplays()
        screensChangedObserver = NotificationCenter.default.addObserver(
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

        if on {
            enabled = true

            if !CGPreflightListenEventAccess() {
                setNeedsPermission(true)
                promptForInputMonitoring()
                startPermissionMonitor()
                return
            }
            if !AXIsProcessTrusted() {
                setNeedsPermission(true)
                promptForAccessibility()
                startPermissionMonitor()
                return
            }
            if createTap() {
                setNeedsPermission(false)
            } else {
                setNeedsPermission(true)
                schedulePermissionRetry()
            }
            startPermissionMonitor()
        } else {
            enabled = false
            setNeedsPermission(false)
            permissionTimer?.invalidate()
            permissionTimer = nil
            retryTimer?.invalidate()
            retryTimer = nil
            destroyTap()
        }
    }

    private func setNeedsPermission(_ value: Bool) {
        if needsPermission != value { needsPermission = value }
    }

    private func createTap() -> Bool {
        guard eventTap == nil else { return true }
        let mask = CGEventMask(
            (1 << CGEventType.mouseMoved.rawValue)
                | (1 << CGEventType.leftMouseDragged.rawValue)
                | (1 << CGEventType.rightMouseDragged.rawValue)
                | (1 << CGEventType.otherMouseDragged.rawValue)
        )
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .tailAppendEventTap,
            options: .listenOnly,
            eventsOfInterest: mask,
            callback: { proxy, type, event, _ in
                tapCallback(proxy: proxy, type: type, event: event)
            },
            userInfo: nil
        ) else { return false }

        let source = CFMachPortCreateRunLoopSource(nil, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        eventTap = tap
        tapSource = source
        return true
    }

    private func destroyTap() {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
            eventTap = nil
        }
        if let source = tapSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
            tapSource = nil
        }
        overshootLock.withLock { overshoot.removeAll() }
        lastWarpTime = 0
    }

    private func schedulePermissionRetry() {
        retryTimer?.invalidate()
        retryTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] t in
            nonisolated(unsafe) let timer = t
            MainActor.assumeIsolated {
                guard let self, self.enabled else {
                    timer.invalidate()
                    return
                }
                guard self.eventTap == nil else {
                    timer.invalidate()
                    self.retryTimer = nil
                    return
                }
                guard CGPreflightListenEventAccess() && AXIsProcessTrusted() else { return }
                if self.createTap() {
                    self.setNeedsPermission(false)
                    timer.invalidate()
                    self.retryTimer = nil
                }
            }
        }
        RunLoop.main.add(retryTimer!, forMode: .common)
    }

    private func promptForAccessibility() {
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    private func promptForInputMonitoring() {
        _ = CGRequestListenEventAccess()
    }

    private func refreshDisplays() {
        var ids = [CGDirectDisplayID](repeating: kCGNullDirectDisplay, count: 16)
        var count = UInt32(16)
        CGGetActiveDisplayList(16, &ids, &count)

        let cgIDs = (0..<Int(count)).map { ids[$0] }
        let byScreenNumber = Dictionary(
            uniqueKeysWithValues: NSScreen.screens.compactMap { screen -> (CGDirectDisplayID, NSScreen)? in
                guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else { return nil }
                return (number.uint32Value, screen)
            }
        )

        var infos: [DisplayInfo] = []
        var rects: [(id: CGDirectDisplayID, rect: CGRect)] = []
        for id in cgIDs {
            let bounds = CGDisplayBounds(id)
            let name = byScreenNumber[id]?.localizedName ?? "Display \(id)"
            let builtIn = CGDisplayIsBuiltin(id) != 0
            infos.append(DisplayInfo(
                displayID: id,
                name: name,
                pixelSize: CGSize(width: bounds.width, height: bounds.height),
                isBuiltIn: builtIn
            ))
            rects.append((id, bounds))
        }
        activeDisplays = infos
        displayLock.withLock { cachedRects = rects }
        if !infos.isEmpty {
            PortalStore.shared.remapPortals(identities: infos.map { ($0.displayID, $0.name) })
        }
    }

    private var allRects: [(id: CGDirectDisplayID, rect: CGRect)] {
        displayLock.withLock { cachedRects }
    }

    func handle(event: CGEvent) {
        guard enabled else { return }

        let type = event.type
        switch type {
        case .mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged: break
        default: return
        }

        let dx = event.getDoubleValueField(.mouseEventDeltaX)
        let dy = event.getDoubleValueField(.mouseEventDeltaY)
        guard dx != 0 || dy != 0 else { return }

        let now = CACurrentMediaTime()
        guard now - lastWarpTime >= warpCooldown else { return }

        let point = event.location
        let rects = allRects
        guard !rects.isEmpty else { return }

        guard let src = nearestDisplay(point, in: rects) else { return }

        let threshold = triggerThreshold
        let candidates = PortalStore.shared.portals.filter { $0.fromDisplay == src.id }
        guard !candidates.isEmpty else { return }

        for portal in candidates {
            guard let dst = rects.first(where: { $0.id == portal.toDisplay }) else { continue }
            let value = evaluate(portal: portal, source: src.rect, point: point, dx: dx, dy: dy)

            let tripped = overshootLock.withLock {
                if value.pinned && value.pushOut > 0 {
                    overshoot[portal.id, default: 0] += value.pushOut
                } else if value.pushOut < 0 || !value.pinned {
                    overshoot[portal.id] = 0
                } else {
                    overshoot[portal.id, default: 0] -= 0.5
                }

                if overshoot[portal.id, default: 0] >= threshold {
                    let carry = overshoot[portal.id, default: 0]
                    overshoot.removeAll()
                    lastWarpTime = now
                    return (true, carry)
                }
                return (false, CGFloat(0))
            }

            if tripped.0 {
                warp(portal: portal, srcRect: src.rect, dstRect: dst.rect, point: point, carry: tripped.1)
                break
            }
        }
    }

    private struct Evaluation {
        var pinned: Bool
        var pushOut: CGFloat
    }

    private func evaluate(portal: Portal, source src: CGRect, point p: CGPoint, dx: CGFloat, dy: CGFloat) -> Evaluation {
        let push: CGFloat
        let pinDistance: CGFloat
        switch portal.fromEdge {
        case .right:  push = dx;                 pinDistance = abs(p.x - src.maxX)
        case .left:   push = -dx;               pinDistance = abs(p.x - src.minX)
        case .top:    push = -dy;               pinDistance = abs(p.y - src.minY)
        case .bottom: push = dy;                pinDistance = abs(p.y - src.maxY)
        }
        let inSpan: Bool
        switch portal.fromEdge {
        case .left, .right: inSpan = src.minY <= p.y && p.y <= src.maxY
        case .top, .bottom: inSpan = src.minX <= p.x && p.x <= src.maxX
        }
        return Evaluation(pinned: pinDistance <= edgeTolerance && inSpan, pushOut: push)
    }

    private func warp(portal: Portal, srcRect: CGRect, dstRect: CGRect, point p: CGPoint, carry: CGFloat) {
        let height = max(srcRect.height, 1)
        let width = max(srcRect.width, 1)
        let carryInset = min(carry, momentumCarry)
        let target: CGPoint
        switch portal.fromEdge {
        case .right:
            let rel = min(max((p.y - srcRect.minY) / height, 0), 1)
            let x = min(dstRect.minX + landingInset + carryInset, dstRect.maxX - 1)
            target = CGPoint(x: x, y: dstRect.minY + rel * dstRect.height)
        case .left:
            let rel = min(max((p.y - srcRect.minY) / height, 0), 1)
            let x = max(dstRect.maxX - landingInset - carryInset, dstRect.minX + 1)
            target = CGPoint(x: x, y: dstRect.minY + rel * dstRect.height)
        case .top:
            let rel = min(max((p.x - srcRect.minX) / width, 0), 1)
            let y = max(dstRect.maxY - landingInset - carryInset, dstRect.minY + 1)
            target = CGPoint(x: dstRect.minX + rel * dstRect.width, y: y)
        case .bottom:
            let rel = min(max((p.x - srcRect.minX) / width, 0), 1)
            let y = min(dstRect.minY + landingInset + carryInset, dstRect.maxY - 1)
            target = CGPoint(x: dstRect.minX + rel * dstRect.width, y: y)
        }

        CGAssociateMouseAndMouseCursorPosition(1)
        CGWarpMouseCursorPosition(target)
        if let move = CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: target, mouseButton: .left) {
            move.post(tap: .cgSessionEventTap)
        }
    }

    private func nearestDisplay(_ p: CGPoint, in all: [(id: CGDirectDisplayID, rect: CGRect)]) -> (id: CGDirectDisplayID, rect: CGRect)? {
        if let hit = all.first(where: {
            $0.rect.minX <= p.x && p.x < $0.rect.maxX
                && $0.rect.minY <= p.y && p.y < $0.rect.maxY
        }) { return hit }
        return all.min { distance(p, to: $0.rect) < distance(p, to: $1.rect) }
    }

    private func distance(_ p: CGPoint, to r: CGRect) -> CGFloat {
        let dx = max(r.minX - p.x, 0, p.x - r.maxX)
        let dy = max(r.minY - p.y, 0, p.y - r.maxY)
        return max(dx, dy)
    }

    private func startPermissionMonitor() {
        permissionTimer?.invalidate()
        permissionTimer = Timer.scheduledTimer(withTimeInterval: 10.0, repeats: true) { [weak self] t in
            nonisolated(unsafe) let timer = t
            MainActor.assumeIsolated {
                guard let self else {
                    timer.invalidate()
                    return
                }
                self.checkAccessibilityPermission()
            }
        }
        RunLoop.main.add(permissionTimer!, forMode: .common)
    }

    private func checkAccessibilityPermission() {
        let hasInputMonitoring = CGPreflightListenEventAccess()
        let hasAccessibility = AXIsProcessTrusted()

        guard hasInputMonitoring && hasAccessibility else {
            if eventTap != nil {
                destroyTap()
                setNeedsPermission(true)
            }
            return
        }

        if enabled && eventTap == nil {
            if createTap() {
                if needsPermission {
                    setNeedsPermission(false)
                }
            } else {
                setNeedsPermission(true)
                schedulePermissionRetry()
            }
        } else if !enabled, eventTap == nil, needsPermission {
            setNeedsPermission(false)
        }
    }
}

private func tapCallback(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
    nonisolated(unsafe) let unsafeEvent = event
    let unsafeType = type
    MainActor.assumeIsolated {
        switch unsafeType {
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            PortalEngine.shared.reenableTap()
        default:
            PortalEngine.shared.handle(event: unsafeEvent)
        }
    }
    // Listen-only tap: the return value is ignored, so don't retain (that would leak every event).
    return Unmanaged.passUnretained(event)
}

extension PortalEngine {
    func reenableTap() {
        guard let tap = eventTap else { return }
        CGEvent.tapEnable(tap: tap, enable: true)
    }
}
