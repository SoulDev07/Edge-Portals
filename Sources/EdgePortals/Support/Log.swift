import os

enum Log {
    static let engine = Logger(subsystem: "com.edgeportals.app", category: "Engine")
    static let ui = Logger(subsystem: "com.edgeportals.app", category: "UI")
}
