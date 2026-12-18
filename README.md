# Bytewake

Free, open-source macOS menu bar network speed meter and data-usage tracker — a DU Meter alternative. Live download/upload speed, daily and monthly data usage reports, data cap alerts and per-app usage, with a premium dark design. Native SwiftUI, no telemetry.

Designed and developed by Md Abul Bashar — [github.com/hmbashar/Bytewake](https://github.com/hmbashar/Bytewake). Open source under the [MIT License](LICENSE).

## Features
- Live ↓/↑ speed in the menu bar (Down + Up, Down only, Compact; bytes or bits)
- Popover with live charts, peak speeds and session totals
- Persistent usage: today, 7 days, this month
- Monthly report: daily bars, hourly detail, month picker, CSV export
- Monthly data cap with ring gauge and 80% / 100% notifications
- Wi-Fi / Ethernet connections with include/exclude toggles
- Top apps by data usage (Today / 7 days / Month)
- Units: bytes or bits, fixed K/M/G or auto, 1000 or 1024 base
- Launch at login, custom icon, DMG packaging

## Build
Needs only Xcode Command Line Tools (Swift 5.9+), macOS 13+.

```bash
./scripts/build-app.sh && open build/Bytewake.app   # run
./scripts/make-dmg.sh                               # build/Bytewake.dmg
```

## How it measures traffic
Some Macs never update the Wi-Fi receive counters, so Bytewake reads macOS NetworkStatistics through
`/usr/bin/nettop` (one stream each for Wi-Fi and wired), sums per-process deltas, and ignores
security-software network filters (names starting with `com.eset`) that re-send already-counted traffic.
Data is stored locally in `~/Library/Application Support/Bytewake`. No network access, no telemetry.

## Limits
- Not Mac App Store compatible as-is (App Sandbox blocks `nettop`); see `docs/APP_STORE.md`.
- Cellular is not tracked separately. Widgets need full Xcode and are not built.
- Build is ad-hoc signed; other Macs show a Gatekeeper warning until Developer ID signing.

## Contributing
Contributions are welcome — see [CONTRIBUTING.md](CONTRIBUTING.md). Roadmap: `docs/PLAN.md`.

## License
[MIT](LICENSE) © 2026 Md Abul Bashar
