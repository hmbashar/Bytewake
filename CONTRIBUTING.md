# Contributing to Bytewake

Thanks for helping! Bug reports, ideas and pull requests are welcome.

## Setup
Needs macOS 13+ and Xcode Command Line Tools (Swift 5.9+). No full Xcode required.

```bash
git clone https://github.com/hmbashar/Bytewake.git && cd Bytewake
./scripts/build-app.sh && open build/Bytewake.app
```

## Project layout
- `Sources/Bytewake/Net` — traffic sources (`NettopCounters`), usage stores, budget
- `Sources/Bytewake/Views` — SwiftUI popover, report, apps, settings
- `Sources/Bytewake/Support` — formatting, theme, settings, secure file helpers
- `docs/PLAN.md` — roadmap · `docs/SECURITY.md` — security notes

## Pull requests
1. Open an issue first for bigger changes.
2. Keep changes focused; match the existing style.
3. Build with `swift build` and try the app before submitting; say what you tested.
4. Do not add network access, telemetry or new subprocesses without discussion (see `docs/SECURITY.md`).

## Ideas that need help
Cellular tracking, a separate hotspot/metered-data cap, widgets (needs full Xcode), localization,
unit tests, Developer ID signing and notarization, Homebrew cask.

By contributing you agree your work is released under the MIT License.
