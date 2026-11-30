import AppKit
import Darwin

guard let instanceGuard = SingleInstanceGuard.acquire() else {
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate(instanceGuard: instanceGuard)
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
