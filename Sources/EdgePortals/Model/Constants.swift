import Defaults

enum AppInfo {
    static let version = "1.1.0"
}

extension Defaults.Keys {
    static let hasLaunched = Key<Bool>("edgePortals.hasLaunched", default: false)
    static let engineEnabled = Key<Bool>("edgePortals.engineEnabled", default: false)
    static let triggerThreshold = Key<Double>("edgePortals.triggerThreshold", default: 10.0)
    static let edgeTolerance = Key<Double>("edgePortals.edgeTolerance", default: 1.5)
    static let landingInset = Key<Double>("edgePortals.landingInset", default: 2.0)
    static let momentumCarry = Key<Double>("edgePortals.momentumCarry", default: 150.0)
    static let warpCooldown = Key<Double>("edgePortals.warpCooldown", default: 0.12)
    static let cornerDeadZonesEnabled = Key<Bool>("edgePortals.cornerDeadZonesEnabled", default: false)
    static let cornerDeadZoneSize = Key<Double>("edgePortals.cornerDeadZoneSize", default: 20.0)
    static let portalConfig = Key<[Portal]>("edgePortals.config.v1", default: [])
    static let presets = Key<[PortalPreset]>("edgePortals.presets", default: [])
}
