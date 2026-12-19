import CoreGraphics
import Foundation

/// A listen-only tap for mouse moves and drags, delivered on the main run loop.
@MainActor
final class EventTap {
    private var port: CFMachPort?
    private var source: CFRunLoopSource?
    private let handler: (CGEvent) -> Void

    var isRunning: Bool { port != nil }

    init(handler: @escaping (CGEvent) -> Void) {
        self.handler = handler
    }

    /// Returns false if the system refuses to create the tap. The owner must outlive the tap.
    func start() -> Bool {
        guard port == nil else { return true }
        let types: [CGEventType] = [.mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged]
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .tailAppendEventTap,
            options: .listenOnly,
            eventsOfInterest: types.reduce(0) { $0 | CGEventMask(1 << $1.rawValue) },
            callback: tapCallback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else { return false }

        let runLoopSource = CFMachPortCreateRunLoopSource(nil, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        port = tap
        source = runLoopSource
        return true
    }

    func stop() {
        if let port {
            CGEvent.tapEnable(tap: port, enable: false)
        }
        if let source {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        port = nil
        source = nil
    }

    fileprivate func receive(_ type: CGEventType, _ event: CGEvent) {
        switch type {
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            if let port { CGEvent.tapEnable(tap: port, enable: true) }
        default:
            handler(event)
        }
    }
}

private func tapCallback(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent,
                         userInfo: UnsafeMutableRawPointer?) -> Unmanaged<CGEvent>? {
    nonisolated(unsafe) let unsafeEvent = event
    nonisolated(unsafe) let unsafeInfo = userInfo
    MainActor.assumeIsolated {
        guard let unsafeInfo else { return }
        Unmanaged<EventTap>.fromOpaque(unsafeInfo).takeUnretainedValue().receive(type, unsafeEvent)
    }
    // Listen-only tap: the return value is ignored, so don't retain (that would leak every event).
    return Unmanaged.passUnretained(event)
}
