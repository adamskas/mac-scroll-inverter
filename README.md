<img src="assets/icon.svg" width="64" height="64" alt="">

# Mac Scroll Inverter

A free, open-source, lightweight native macOS menu bar utility that reverses scroll direction **only for external mice**, leaving your MacBook trackpad (and Magic Trackpad) completely untouched. Runs 100% locally with zero analytics, zero telemetry, and zero network requests.

## Why?

macOS links **Natural scrolling** globally across both trackpad and mouse. Keep **Natural scrolling** enabled in macOS System Settings for your MacBook trackpad, and let **Mac Scroll Inverter** flip only your mouse wheel back to traditional scrolling.

## Features

- **Mouse-only scroll inversion**: Uses a CoreGraphics `CGEvent` tap to inspect scroll events and invert only mouse wheel events—trackpad scrolling, momentum inertia, and two-finger gestures stay 100% native.
- **Discrete & smooth-scroll mouse support**: Works out of the box with standard notched mice (`isContinuous == 0`) as well as smooth-scrolling/high-resolution mice (such as Logitech MX mice with no touch/momentum phase), with a toggle to restrict strictly to discrete wheel clicks if preferred.
- **Per-axis toggles**: Independently toggle vertical (default on) and horizontal (default off) mouse scroll inversion.
- **Menu bar app**: Runs quietly in the macOS menu bar with no Dock icon and shows the last detected scroll source (`Mouse wheel (inverted)` vs `Trackpad (untouched)`).
- **Sleep/wake resilient**: Automatically re-enables the event tap after MacBook sleep/wake or macOS tap timeouts.
- **Launch at Login**: Native `SMAppService` support (macOS 13+) when built as a `.app` bundle.

## Privacy & Security

- **Free & open-source**: Released under the [Apache License 2.0](LICENSE)—free to use, audit, modify, and build yourself.
- **100% local & offline**: Collects no analytics or telemetry and makes no outbound or inbound network requests (no tracking, no external APIs, no background update checks).
- **Zero third-party dependencies**: Built exclusively with Apple's native macOS frameworks (`AppKit`, `CoreGraphics`, `ApplicationServices`, `ServiceManagement`).
- **Scroll-wheel events only**: The Accessibility `CGEvent` tap subscribes exclusively to `CGEventType.scrollWheel`—never keystrokes, clicks, pointer positions, or screen content.

See [`SECURITY.md`](SECURITY.md) for the security architecture and vulnerability reporting policy.

## Requirements

- macOS 12 Monterey or later (macOS 13+ for Launch at Login)
- Xcode Command Line Tools (`xcode-select --install`)

## Build & Run on Your MacBook

### Build and install as a macOS `.app` bundle

```bash
./scripts/build-app.sh --install --open
```

This compiles a release binary, packages `MacScrollInverter.app`, signs it with Hardened Runtime (ad-hoc by default), installs it to `/Applications/MacScrollInverter.app`, and launches it in your menu bar.

Other useful build flags:
- `./scripts/build-app.sh` — build to `dist/MacScrollInverter.app` without installing
- `./scripts/build-app.sh --universal` — build a universal (`arm64` + `x86_64`) app bundle
- `./scripts/build-app.sh --sign-identity "Developer ID Application: ..."` — sign with a specific Apple signing identity

### Run Unit Tests

```bash
swift test
```

## First-Time Setup (Accessibility Permission)

macOS requires **Accessibility** permission for any app that modifies system-wide mouse scroll events:

1. Keep **System Settings → Trackpad → Scroll & Zoom → Natural scrolling** turned **ON** (so your trackpad works naturally).
2. Launch **Mac Scroll Inverter**—it will appear in your menu bar and prompt for Accessibility permission.
3. Click the menu bar icon → **Open Accessibility Settings…** (or open **System Settings → Privacy & Security → Accessibility**).
4. Enable **Mac Scroll Inverter**.
5. The app detects the permission automatically within ~1.5 seconds and starts inverting mouse scroll right away—no restart needed.

> **Note about Apple Magic Mouse**: Because the Magic Mouse uses a touch surface that emits the same gesture/momentum phases as a trackpad, it is classified as a touch device and left untouched.

## Project Structure

- [`Package.swift`](Package.swift) — Swift Package Manager manifest
- [`Sources/MacScrollInverterCore/`](Sources/MacScrollInverterCore/) — Pure Swift scroll classification and delta inversion engine
- [`Sources/MacScrollInverter/`](Sources/MacScrollInverter/) — Native macOS menu bar app (`AppKit`, `CoreGraphics`, `ServiceManagement`)
- [`Tests/MacScrollInverterCoreTests/`](Tests/MacScrollInverterCoreTests/) — Unit tests for scroll source classification and axis inversion
- [`scripts/build-app.sh`](scripts/build-app.sh) — Release `.app` bundle builder and installer
- [`SECURITY.md`](SECURITY.md) — Security architecture and vulnerability reporting policy
- [`LICENSE`](LICENSE) — Apache License 2.0

## License

Released under the [Apache License 2.0](LICENSE).
