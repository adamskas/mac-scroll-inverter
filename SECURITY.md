# Security Policy

## Supported Versions

Security updates are provided for the latest release and the `main` branch (`1.x`).

## Reporting a Vulnerability

If you discover a security vulnerability in **Mac Scroll Inverter**, please report it privately rather than opening a public issue:

- **GitHub Private Vulnerability Reporting** (on the repository's **Security** tab once the repository is public)
- **Email:** [code@skasu.dev](mailto:code@skasu.dev)

Please include steps to reproduce, the macOS version, and how the app was built or installed.

## Security Architecture

Mac Scroll Inverter requires macOS **Accessibility** permission to modify system-wide mouse wheel scroll events, so the app is intentionally minimal and hardened:

- **Zero external dependencies:** Uses only Apple system frameworks (`Foundation`, `AppKit`, `CoreGraphics`, `ApplicationServices`, `ServiceManagement`).
- **100% local & offline (zero network access):** Collects no analytics or telemetry and makes no outbound or inbound network requests (no tracking, no update checks, no listening sockets).
- **Minimal event scope:** The `CGEvent` tap subscribes exclusively to `CGEventType.scrollWheel` and does not observe keyboard, mouse button, pointer movement, or window content events.
- **Hardened Runtime (`--options runtime`):** `scripts/build-app.sh` signs the `.app` bundle with macOS Hardened Runtime and strict signature verification to block `DYLD_INSERT_LIBRARIES` injection and unauthorized library loading.
- **Single-instance enforcement:** Prevents duplicate instances from attaching overlapping event taps.
- **Standalone `.app` bundle only:** Always build and run the `.app` bundle rather than granting Accessibility permission to your Terminal app.
