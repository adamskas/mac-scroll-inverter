import AppKit
import CoreGraphics
import Foundation
import MacScrollInverterCore

final class ScrollEventTap {
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?

    var settings: ScrollSettings
    var onScrollObserved: ((ScrollSource, Bool) -> Void)?

    var isRunning: Bool {
        eventTap != nil
    }

    init(settings: ScrollSettings) {
        self.settings = settings
    }

    deinit {
        stop()
    }

    @discardableResult
    func start() -> Bool {
        if let existingTap = eventTap {
            CGEvent.tapEnable(tap: existingTap, enable: true)
            return true
        }

        let eventMask = CGEventMask(1) << CGEventType.scrollWheel.rawValue
        let userInfo = Unmanaged.passUnretained(self).toOpaque()

        // Prefer HID-level tap so every app receives the inverted mouse scroll event;
        // fall back to session-level tap if HID tap creation is unavailable.
        let createdTap = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: eventMask,
            callback: scrollEventTapCallback,
            userInfo: userInfo
        ) ?? CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: eventMask,
            callback: scrollEventTapCallback,
            userInfo: userInfo
        )

        guard let tap = createdTap else {
            return false
        }

        guard let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0) else {
            CFMachPortInvalidate(tap)
            return false
        }

        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)

        eventTap = tap
        runLoopSource = source
        return true
    }

    func ensureEnabled() {
        guard let tap = eventTap else { return }
        if !CGEvent.tapIsEnabled(tap: tap) {
            CGEvent.tapEnable(tap: tap, enable: true)
        }
    }

    func stop() {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
        }
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        eventTap = nil
        runLoopSource = nil
    }

    fileprivate func handleEvent(
        type: CGEventType,
        event: CGEvent
    ) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap = eventTap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
            return Unmanaged.passUnretained(event)
        }

        guard type == .scrollWheel else {
            return Unmanaged.passUnretained(event)
        }

        let isContinuous = event.getIntegerValueField(.scrollWheelEventIsContinuous) != 0

        let hasGesturePhase: Bool
        let hasMomentumPhase: Bool
        if isContinuous {
            if let nsEvent = NSEvent(cgEvent: event) {
                hasGesturePhase = !nsEvent.phase.isEmpty
                hasMomentumPhase = !nsEvent.momentumPhase.isEmpty
            } else {
                // If gesture phases cannot be inspected on a continuous event,
                // leave it untouched so trackpad scrolling is never accidentally inverted.
                hasGesturePhase = true
                hasMomentumPhase = false
            }
        } else {
            hasGesturePhase = false
            hasMomentumPhase = false
        }

        // Read all delta fields before mutating any of them.
        let vertical = ScrollAxisDelta(
            lineDelta: event.getIntegerValueField(.scrollWheelEventDeltaAxis1),
            pointDelta: event.getIntegerValueField(.scrollWheelEventPointDeltaAxis1),
            fixedPointDelta: event.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1)
        )
        let horizontal = ScrollAxisDelta(
            lineDelta: event.getIntegerValueField(.scrollWheelEventDeltaAxis2),
            pointDelta: event.getIntegerValueField(.scrollWheelEventPointDeltaAxis2),
            fixedPointDelta: event.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis2)
        )

        let sample = ScrollEventSample(
            isContinuous: isContinuous,
            hasGesturePhase: hasGesturePhase,
            hasMomentumPhase: hasMomentumPhase,
            vertical: vertical,
            horizontal: horizontal
        )

        let decision = ScrollDecisionEngine.evaluate(sample, settings: settings)

        if !vertical.isZero || !horizontal.isZero {
            onScrollObserved?(decision.source, decision.didModifyEvent)
        }

        // Write DeltaAxis FIRST because CoreGraphics may recalculate fixed-point
        // and point deltas when the integer line delta field is updated.
        if decision.shouldInvertVertical {
            event.setIntegerValueField(.scrollWheelEventDeltaAxis1, value: decision.vertical.lineDelta)
            event.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1, value: decision.vertical.fixedPointDelta)
            event.setIntegerValueField(.scrollWheelEventPointDeltaAxis1, value: decision.vertical.pointDelta)
        }

        if decision.shouldInvertHorizontal {
            event.setIntegerValueField(.scrollWheelEventDeltaAxis2, value: decision.horizontal.lineDelta)
            event.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis2, value: decision.horizontal.fixedPointDelta)
            event.setIntegerValueField(.scrollWheelEventPointDeltaAxis2, value: decision.horizontal.pointDelta)
        }

        return Unmanaged.passUnretained(event)
    }
}

private func scrollEventTapCallback(
    proxy: CGEventTapProxy,
    type: CGEventType,
    event: CGEvent,
    userInfo: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    guard let userInfo else {
        return Unmanaged.passUnretained(event)
    }
    let tap = Unmanaged<ScrollEventTap>.fromOpaque(userInfo).takeUnretainedValue()
    return tap.handleEvent(type: type, event: event)
}
