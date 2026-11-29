import Foundation
import ServiceManagement

enum LoginItemManager {
    static var isRunningFromAppBundle: Bool {
        Bundle.main.bundleURL.pathExtension.lowercased() == "app"
    }

    static var isSupported: Bool {
        if #available(macOS 13.0, *) {
            return isRunningFromAppBundle
        }
        return false
    }

    static var isEnabled: Bool {
        guard isSupported else { return false }
        if #available(macOS 13.0, *) {
            return SMAppService.mainApp.status == .enabled
        }
        return false
    }

    static func setEnabled(_ enabled: Bool) throws {
        guard #available(macOS 13.0, *), isRunningFromAppBundle else {
            return
        }
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }
}
