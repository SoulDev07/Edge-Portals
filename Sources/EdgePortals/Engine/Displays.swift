import AppKit

@MainActor
enum Displays {
    static func active() -> [(info: DisplayInfo, rect: CGRect)] {
        var ids = [CGDirectDisplayID](repeating: kCGNullDirectDisplay, count: 16)
        var count = UInt32(16)
        CGGetActiveDisplayList(16, &ids, &count)

        let screenNumber = NSDeviceDescriptionKey("NSScreenNumber")
        let names = Dictionary(uniqueKeysWithValues: NSScreen.screens.compactMap { screen in
            (screen.deviceDescription[screenNumber] as? NSNumber).map { ($0.uint32Value, screen.localizedName) }
        })

        return ids.prefix(Int(count)).map { id in
            let bounds = CGDisplayBounds(id)
            let name = names[id] ?? "Display \(id)"
            let uuid = CGDisplayCreateUUIDFromDisplayID(id)
                .flatMap { CFUUIDCreateString(nil, $0.takeRetainedValue()) as String? }
            let info = DisplayInfo(displayID: id, uuid: uuid ?? name, name: name,
                                   pixelSize: bounds.size, isBuiltIn: CGDisplayIsBuiltin(id) != 0)
            return (info, bounds)
        }
    }
}
