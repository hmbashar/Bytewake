# Distributing Bytewake

## Why not (only) the Mac App Store
Bytewake reads real traffic by running `/usr/bin/nettop` (needed because some Macs never update
the Wi-Fi receive counters). The Mac App Store requires App Sandbox, which blocks launching system
tools, so the current method cannot ship there unchanged. Options: (1) distribute outside the store
(Developer ID + notarization, recommended), or (2) build a sandboxed variant that uses only
interface counters / NetworkExtension, which may show wrong download numbers on affected Macs.

## Outside the store (recommended)
1. Join the Apple Developer Program (US$99/year).
2. Create a "Developer ID Application" certificate (Xcode > Settings > Accounts, or developer.apple.com).
3. Sign: `codesign --force --options runtime --sign "Developer ID Application: NAME (TEAMID)" build/Bytewake.app`
4. Zip it and notarize: `xcrun notarytool submit Bytewake.zip --apple-id ... --team-id ... --password <app-specific> --wait`
5. Staple: `xcrun stapler staple build/Bytewake.app`, then package as DMG and upload to a GitHub Release.

## Mac App Store (sandboxed variant)
1. Developer Program membership, App ID + "Mac App Store" certificates and a provisioning profile.
2. Xcode project (or SwiftPM + packaging) with entitlements: `com.apple.security.app-sandbox`, and
   `com.apple.security.network.client` if needed.
3. Replace the nettop source with a sandbox-safe one.
4. Create the app record in App Store Connect (name, bundle id, category, privacy policy URL,
   screenshots, description, age rating).
5. Archive in Xcode, upload via Xcode Organizer or Transporter, submit for review.
