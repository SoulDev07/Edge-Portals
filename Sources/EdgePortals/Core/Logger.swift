import Foundation
import os.log

enum Log {
    private static let subsystem = "com.edgeportals.app"

    static let engine = os.Logger(subsystem: subsystem, category: "Engine")
    static let store = os.Logger(subsystem: subsystem, category: "Store")
    static let ui = os.Logger(subsystem: subsystem, category: "UI")
    static let system = os.Logger(subsystem: subsystem, category: "System")

    static func info(_ message: String, category: os.Logger = Log.engine) {
        category.info("\(message)")
    }

    static func warning(_ message: String, category: os.Logger = Log.engine) {
        category.warning("\(message)")
    }

    static func error(_ message: String, category: os.Logger = Log.engine) {
        category.error("\(message)")
    }
}
