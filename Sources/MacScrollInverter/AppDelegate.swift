import AppKit
import Foundation
import MacScrollInverterCore

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let settingsStore = SettingsStore()
    private var settings: ScrollSettings
    private let scrollEventTap: ScrollEventTap
    private let instanceGuard: SingleInstanceGuard?

    private var statusItem: NSStatusItem?
    private let menu = NSMenu()
    private var permissionPollTimer: Timer?

    private var lastObservedScroll: (source: ScrollSource, inverted: Bool)?

    // Menu items refreshed dynamically
    private let statusHeaderItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let lastScrollItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let permissionSeparator = NSMenuItem.separator()
    private let openAccessibilityItem = NSMenuItem(
        title: "Open Accessibility Settings…",
        action: #selector(openAccessibilitySettings),
        keyEquivalent: ""
    )
    private let retryPermissionItem = NSMenuItem(
        title: "Check Permission Again",
        action: #selector(retryPermissionCheck),
        keyEquivalent: ""
    )
    private let enabledItem = NSMenuItem(
        title: "Invert Mouse Scroll",
        action: #selector(toggleEnabled),
        keyEquivalent: ""
    )
    private let verticalItem = NSMenuItem(
        title: "Invert Vertical Scroll",
        action: #selector(toggleVertical),
        keyEquivalent: ""
    )
    private let horizontalItem = NSMenuItem(
        title: "Invert Horizontal Scroll",
        action: #selector(toggleHorizontal),
        keyEquivalent: ""
    )
    private let smoothMouseItem = NSMenuItem(
        title: "Include Smooth-Scroll Mice",
        action: #selector(toggleSmoothScrollMice),
        keyEquivalent: ""
    )
    private let launchAtLoginItem = NSMenuItem(
        title: "Launch at Login",
        action: #selector(toggleLaunchAtLogin),
        keyEquivalent: ""
    )
    private let quitItem = NSMenuItem(
        title: "Quit Mac Scroll Inverter",
        action: #selector(quitApp),
        keyEquivalent: "q"
    )

    init(instanceGuard: SingleInstanceGuard? = nil) {
        let loadedSettings = settingsStore.load()
        self.settings = loadedSettings
        self.scrollEventTap = ScrollEventTap(settings: loadedSettings)
        self.instanceGuard = instanceGuard
        super.init()

        self.scrollEventTap.onScrollObserved = { [weak self] source, inverted in
            self?.lastObservedScroll = (source: source, inverted: inverted)
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusItem()
        setupWorkspaceObservers()
        attemptStartEventTap(promptIfUntrusted: true)
        refreshUI()
    }

    func applicationWillTerminate(_ notification: Notification) {
        stopPermissionPolling()
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        scrollEventTap.stop()
        instanceGuard?.release()
    }

    // MARK: - Setup

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        self.statusItem = item

        menu.autoenablesItems = false
        menu.delegate = self

        statusHeaderItem.isEnabled = false
        lastScrollItem.isEnabled = false
        lastScrollItem.isHidden = true

        openAccessibilityItem.target = self
        retryPermissionItem.target = self
        enabledItem.target = self
        verticalItem.target = self
        horizontalItem.target = self
        smoothMouseItem.target = self
        smoothMouseItem.toolTip = "Also invert smooth-scrolling / high-resolution mice (such as Logitech Options+ mice). Trackpad scrolling is never inverted."
        launchAtLoginItem.target = self
        quitItem.target = self

        menu.addItem(statusHeaderItem)
        menu.addItem(lastScrollItem)
        menu.addItem(permissionSeparator)
        menu.addItem(openAccessibilityItem)
        menu.addItem(retryPermissionItem)
        menu.addItem(NSMenuItem.separator())
        menu.addItem(enabledItem)
        menu.addItem(verticalItem)
        menu.addItem(horizontalItem)
        menu.addItem(smoothMouseItem)
        menu.addItem(NSMenuItem.separator())
        menu.addItem(launchAtLoginItem)
        menu.addItem(NSMenuItem.separator())
        menu.addItem(quitItem)

        item.menu = menu
    }

    private func setupWorkspaceObservers() {
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(
            self,
            selector: #selector(handleWorkspaceWake),
            name: NSWorkspace.didWakeNotification,
            object: nil
        )
        center.addObserver(
            self,
            selector: #selector(handleWorkspaceWake),
            name: NSWorkspace.sessionDidBecomeActiveNotification,
            object: nil
        )
    }

    // MARK: - Event Tap & Permission Lifecycle

    private func attemptStartEventTap(promptIfUntrusted: Bool) {
        let trusted = promptIfUntrusted
            ? AccessibilityPermission.requestPromptIfNeeded()
            : AccessibilityPermission.isTrusted

        guard trusted else {
            scrollEventTap.stop()
            startPermissionPolling()
            refreshUI()
            return
        }

        if scrollEventTap.start() {
            stopPermissionPolling()
        } else {
            startPermissionPolling()
        }
        refreshUI()
    }

    private func startPermissionPolling() {
        guard permissionPollTimer == nil else { return }
        permissionPollTimer = Timer.scheduledTimer(
            withTimeInterval: 1.5,
            repeats: true
        ) { [weak self] _ in
            guard let self else { return }
            if AccessibilityPermission.isTrusted {
                self.attemptStartEventTap(promptIfUntrusted: false)
            }
        }
    }

    private func stopPermissionPolling() {
        permissionPollTimer?.invalidate()
        permissionPollTimer = nil
    }

    @objc private func handleWorkspaceWake() {
        if AccessibilityPermission.isTrusted {
            if scrollEventTap.isRunning {
                scrollEventTap.ensureEnabled()
            } else {
                _ = scrollEventTap.start()
            }
        } else {
            scrollEventTap.stop()
            startPermissionPolling()
        }
        refreshUI()
    }

    // MARK: - NSMenuDelegate

    func menuWillOpen(_ menu: NSMenu) {
        if AccessibilityPermission.isTrusted {
            if !scrollEventTap.isRunning {
                _ = scrollEventTap.start()
            } else {
                scrollEventTap.ensureEnabled()
            }
            stopPermissionPolling()
        } else {
            scrollEventTap.stop()
            startPermissionPolling()
        }
        refreshUI()
    }

    // MARK: - UI Refresh

    private func refreshUI() {
        let isTrusted = AccessibilityPermission.isTrusted
        let isActive = isTrusted && scrollEventTap.isRunning && settings.isEnabled

        updateStatusBarIcon(isTrusted: isTrusted, isActive: isActive)

        if !isTrusted {
            statusHeaderItem.title = "Accessibility Permission Required"
        } else if !scrollEventTap.isRunning {
            statusHeaderItem.title = "Event Tap Inactive — Click Check Permission"
        } else if settings.isEnabled {
            statusHeaderItem.title = "Active — Mouse Inverted, Trackpad Native"
        } else {
            statusHeaderItem.title = "Paused — All Scrolling Native"
        }

        if let last = lastObservedScroll {
            lastScrollItem.isHidden = false
            lastScrollItem.title = formatLastScroll(source: last.source, inverted: last.inverted)
        } else {
            lastScrollItem.isHidden = true
        }

        let needsPermissionUI = !isTrusted || !scrollEventTap.isRunning
        permissionSeparator.isHidden = !needsPermissionUI
        openAccessibilityItem.isHidden = !needsPermissionUI
        retryPermissionItem.isHidden = !needsPermissionUI

        enabledItem.state = settings.isEnabled ? .on : .off
        enabledItem.isEnabled = true

        verticalItem.state = settings.invertVertical ? .on : .off
        verticalItem.isEnabled = settings.isEnabled

        horizontalItem.state = settings.invertHorizontal ? .on : .off
        horizontalItem.isEnabled = settings.isEnabled

        smoothMouseItem.state = settings.includeSmoothScrollMice ? .on : .off
        smoothMouseItem.isEnabled = settings.isEnabled

        if LoginItemManager.isSupported {
            launchAtLoginItem.title = "Launch at Login"
            launchAtLoginItem.isEnabled = true
            launchAtLoginItem.state = LoginItemManager.isEnabled ? .on : .off
        } else {
            launchAtLoginItem.title = "Launch at Login (Requires .app Bundle)"
            launchAtLoginItem.isEnabled = false
            launchAtLoginItem.state = .off
        }
    }

    private func updateStatusBarIcon(isTrusted: Bool, isActive: Bool) {
        guard let button = statusItem?.button else { return }

        let primaryName: String
        let fallbackName: String
        let description: String

        if !isTrusted || !scrollEventTap.isRunning {
            primaryName = "exclamationmark.triangle"
            fallbackName = "exclamationmark.triangle"
            description = "Mac Scroll Inverter — Accessibility Permission Needed"
        } else if isActive {
            primaryName = "computermouse.fill"
            fallbackName = "arrow.up.arrow.down.circle.fill"
            description = "Mac Scroll Inverter — Active"
        } else {
            primaryName = "computermouse"
            fallbackName = "arrow.up.arrow.down.circle"
            description = "Mac Scroll Inverter — Paused"
        }

        let image = NSImage(systemSymbolName: primaryName, accessibilityDescription: description)
            ?? NSImage(systemSymbolName: fallbackName, accessibilityDescription: description)
        image?.isTemplate = true
        button.image = image
        button.toolTip = description
    }

    private func formatLastScroll(source: ScrollSource, inverted: Bool) -> String {
        let deviceLabel: String
        switch source {
        case .discreteMouse:
            deviceLabel = "Mouse wheel"
        case .smoothMouse:
            deviceLabel = "Smooth mouse"
        case .trackpadOrTouch:
            deviceLabel = "Trackpad"
        }
        let actionLabel = inverted ? "inverted" : "untouched"
        return "Last scroll: \(deviceLabel) (\(actionLabel))"
    }

    private func applySettings(_ newSettings: ScrollSettings) {
        settings = newSettings
        scrollEventTap.settings = newSettings
        settingsStore.save(newSettings)
        refreshUI()
    }

    // MARK: - Actions

    @objc private func openAccessibilitySettings() {
        AccessibilityPermission.openSystemSettings()
        startPermissionPolling()
    }

    @objc private func retryPermissionCheck() {
        attemptStartEventTap(promptIfUntrusted: true)
    }

    @objc private func toggleEnabled() {
        var updated = settings
        updated.isEnabled.toggle()
        applySettings(updated)
    }

    @objc private func toggleVertical() {
        var updated = settings
        updated.invertVertical.toggle()
        applySettings(updated)
    }

    @objc private func toggleHorizontal() {
        var updated = settings
        updated.invertHorizontal.toggle()
        applySettings(updated)
    }

    @objc private func toggleSmoothScrollMice() {
        var updated = settings
        updated.includeSmoothScrollMice.toggle()
        applySettings(updated)
    }

    @objc private func toggleLaunchAtLogin() {
        let desired = !LoginItemManager.isEnabled
        do {
            try LoginItemManager.setEnabled(desired)
        } catch {
            let alert = NSAlert()
            alert.alertStyle = .warning
            alert.messageText = "Could Not Update Launch at Login"
            alert.informativeText = error.localizedDescription
            alert.runModal()
        }
        refreshUI()
    }

    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }
}
