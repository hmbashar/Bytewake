import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        // Save data on SIGTERM/SIGINT (e.g. `kill`) instead of losing the last 30 s.
        for sig in [SIGTERM, SIGINT] {
            signal(sig, SIG_IGN)
            let src = DispatchSource.makeSignalSource(signal: sig, queue: .main)
            src.setEventHandler { NSApp.terminate(nil) }
            src.resume()
            signalSources.append(src)
        }
    }

    private var signalSources: [DispatchSourceSignal] = []

    func applicationWillTerminate(_ notification: Notification) {
        NettopCounters.shared.stop()
    }
}

@main
struct BytewakeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @StateObject private var monitor: SpeedMonitor
    @StateObject private var usage: UsageStore
    @StateObject private var budget: BudgetStore
    @StateObject private var settings = AppSettings()
    @StateObject private var apps = AppUsageStore()

    init() {
        let store = UsageStore()
        _usage = StateObject(wrappedValue: store)
        _budget = StateObject(wrappedValue: BudgetStore(usage: store))
        _monitor = StateObject(wrappedValue: SpeedMonitor(usage: store))
    }

    var body: some Scene {
        MenuBarExtra {
            PopoverView(monitor: monitor, usage: usage, budget: budget, settings: settings, apps: apps)
        } label: {
            Text(settings.menuBarText(down: monitor.down, up: monitor.up))
                .monospacedDigit()
        }
        .menuBarExtraStyle(.window)
    }
}
