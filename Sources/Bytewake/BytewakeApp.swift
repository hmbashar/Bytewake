import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
    }
}

@main
struct BytewakeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @StateObject private var monitor = SpeedMonitor()

    var body: some Scene {
        MenuBarExtra {
            PopoverView(monitor: monitor)
        } label: {
            let d = Format.speed(monitor.down), u = Format.speed(monitor.up)
            Text("↓ \(d.0) \(d.1)  ↑ \(u.0) \(u.1)")
                .monospacedDigit()
        }
        .menuBarExtraStyle(.window)
    }
}
