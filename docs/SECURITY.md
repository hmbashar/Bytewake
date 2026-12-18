# Security notes

- No network access, no telemetry, no accounts. Data never leaves the Mac.
- Storage: `~/Library/Application Support/Bytewake` is `0700`; JSON files are `0600`, written atomically.
  Reads refuse symlinks/non-regular files and files over 20 MB; corrupt files are ignored.
- The only subprocess is `/usr/bin/nettop`, run by absolute path, only if it is root-owned and not
  group/world-writable, with fixed arguments, a minimal fixed environment, a 5 s kill timeout, and no
  lingering child (one-shot per poll). Nothing from the network or user input reaches a command line.
- Hardened runtime enabled (ad-hoc signed). Developer ID signing and notarization: see `APP_STORE.md`.
- SIGTERM/SIGINT flush data before exit.
- Process names shown in the Apps tab come from the local OS and are rendered as plain text.
