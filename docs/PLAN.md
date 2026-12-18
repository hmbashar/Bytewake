# Bytewake — Plan

Free, open-source macOS menu bar network speed meter and data-usage tracker (a DU Meter alternative).

## Research summary
- Existing Mac options: iStat Menus, Bandwidth+, NetSpeedMonitor, TG Pro (paid); Stats, MenuMeters (free but generic system monitors with plain UI, weak usage reports).
- Gap: a free, beautiful, focused tool with live speed + daily/monthly usage reports.

## Technical approach
- Swift 6 + SwiftUI `MenuBarExtra` (macOS 13+), built with SwiftPM (no Xcode needed), packaged to `.app` by script.
- Counters: `sysctl(NET_RT_IFLIST2)` → 64-bit per-interface byte counters (no 32-bit wrap). Only physical interfaces (`en*`, `pdp_ip*`) so VPN tunnels are not double-counted.
- Speed = delta bytes / delta time, sampled every 1 s, light smoothing.
- Persistence: JSON store in `~/Library/Application Support/Bytewake`, bytes bucketed per hour; survives reboot (counter reset detection).
- No network access, no telemetry, no root needed.

## Design
Dark glass popover, aurora gradients (cyan→violet download, amber→rose upload), monospaced-digit big readout, live area chart, ring gauge for monthly budget.

## Phases
1. ✅ **Live speed** — menu bar ↓/↑ readout, popover with live chart, peak and session totals, .app packaging.
2. ✅ **Usage tracking** — persistent hourly buckets; today / week / month totals.
3. ✅ **Reports** — daily bars for the month, month picker, per-day detail, CSV export.
4. ✅ **Monthly budget** — data cap with ring gauge, threshold notifications.
5. ✅ **Per-interface view** — Wi-Fi / Ethernet / Cellular split, interface picker.
6. ✅ **Polish** — settings (units bits/bytes, menu bar style, launch at login), app icon, dmg release script, GitHub release.
7. ✅ **Per-app usage** (via `nettop`). Widgets: not done (needs full Xcode).
