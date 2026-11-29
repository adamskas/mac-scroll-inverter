<img src="assets/icon.svg" width="64" height="64" alt="">

# Mac Scroll Inverter

A lightweight, native macOS menu bar utility that reverses scroll direction **only for external mice**, leaving your MacBook trackpad (and Magic Trackpad) completely untouched.

## Why?

macOS links **Natural scrolling** globally across both trackpad and mouse. Keep **Natural scrolling** enabled in macOS System Settings for your MacBook trackpad, and let **Mac Scroll Inverter** flip only your mouse wheel back to traditional scrolling.

## Features

- **Mouse-only scroll inversion**: Uses a CoreGraphics `CGEvent` tap to inspect scroll events and invert only mouse wheel events—trackpad scrolling, momentum inertia, and two-finger gestures stay 100% native.
- **Discrete & smooth-scroll mouse support**: Works out of the box with standard notched mice (`isContinuous == 0`) as well as smooth-scrolling/high-resolution mice (such as Logitech MX mice with no touch/momentum phase), with a toggle to restrict strictly to discrete wheel clicks if preferred.
- **Per-axis toggles**: Independently toggle vertical (default on) and horizontal (default off) mouse scroll inversion.
- **Menu bar app**: Runs quietly in the macOS menu bar with no Dock icon and shows the last detected scroll source (`Mouse wheel (inverted)` vs `Trackpad (untouched)`).
- **Sleep/wake resilient**: Automatically re-enables the event tap after MacBook sleep/wake or macOS tap timeouts.
- **Launch at Login**: Native `SMAppService` support (macOS 13+) when built as a `.app` bundle.

## Requirements

- macOS 12 Monterey or later (macOS 13+ for Launch at Login)
- Xcode Command Line Tools (`xcode-select --install`)

## Build & Run on Your MacBook

### Option 1: Build and install as a macOS `.app` bundle (Recommended)

```bash
./scripts/build-app.sh --install --open
```

This compiles a release binary, packages `MacScrollInverter.app`, ad-hoc signs it, installs it to `/Applications/MacScrollInverter.app`, and launches it in your menu bar.

Other useful build flags:
- `./scripts/build-app.sh` — build to `dist/MacScrollInverter.app` without installing
- `./scripts/build-app.sh --universal` — build a universal (`arm64` + `x86_64`) app bundle

### Option 2: Run directly via Swift Package Manager

```bash
swift run MacScrollInverter
```

### Run Unit Tests

```bash
swift test
```

## First-Time Setup (Accessibility Permission)

macOS requires **Accessibility** permission for any app that modifies system-wide mouse scroll events:

1. Keep **System Settings → Trackpad → Scroll & Zoom → Natural scrolling** turned **ON** (so your trackpad works naturally).
2. Launch **Mac Scroll Inverter**—it will appear in your menu bar and prompt for Accessibility permission.
3. Click the menu bar icon → **Open Accessibility Settings…** (or open **System Settings → Privacy & Security → Accessibility**).
4. Enable **Mac Scroll Inverter** (if running via `swift run`, enable your Terminal app instead).
5. The app detects the permission automatically within ~1.5 seconds and starts inverting mouse scroll right away—no restart needed.

> **Note about Apple Magic Mouse**: Because the Magic Mouse uses a touch surface that emits the same gesture/momentum phases as a trackpad, it is classified as a touch device and left untouched.

## Project Structure

- [`Package.swift`](Package.swift) — Swift Package Manager manifest
- [`Sources/MacScrollInverterCore/`](Sources/MacScrollInverterCore/) — Pure Swift scroll classification and delta inversion engine
- [`Sources/MacScrollInverter/`](Sources/MacScrollInverter/) — Native macOS menu bar app (`AppKit`, `CoreGraphics`, `ServiceManagement`)
- [`Tests/MacScrollInverterCoreTests/`](Tests/MacScrollInverterCoreTests/) — Unit tests for scroll source classification and axis inversion
- [`scripts/build-app.sh`](scripts/build-app.sh) — Release `.app` bundle builder and installer
