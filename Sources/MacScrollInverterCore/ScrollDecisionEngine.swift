import Foundation

public enum ScrollSource: Equatable, Sendable {
    /// Traditional notched / line-based scroll wheel mouse (`isContinuous == false`).
    case discreteMouse

    /// Smooth-scrolling or high-resolution mouse (`isContinuous == true`, no touch/momentum phase).
    case smoothMouse

    /// MacBook trackpad, Magic Trackpad, or touch-surface scrolling with gesture/momentum phases.
    case trackpadOrTouch
}

public struct ScrollAxisDelta: Equatable, Sendable {
    public var lineDelta: Int64
    public var pointDelta: Int64
    public var fixedPointDelta: Double

    public init(lineDelta: Int64 = 0, pointDelta: Int64 = 0, fixedPointDelta: Double = 0) {
        self.lineDelta = lineDelta
        self.pointDelta = pointDelta
        self.fixedPointDelta = fixedPointDelta
    }

    public var isZero: Bool {
        lineDelta == 0 && pointDelta == 0 && fixedPointDelta == 0
    }

    public var negated: ScrollAxisDelta {
        ScrollAxisDelta(
            lineDelta: Self.safeNegate(lineDelta),
            pointDelta: Self.safeNegate(pointDelta),
            fixedPointDelta: fixedPointDelta == 0 ? 0 : -fixedPointDelta
        )
    }

    private static func safeNegate(_ value: Int64) -> Int64 {
        value == Int64.min ? Int64.max : -value
    }
}

public struct ScrollEventSample: Equatable, Sendable {
    public var isContinuous: Bool
    public var hasGesturePhase: Bool
    public var hasMomentumPhase: Bool
    public var vertical: ScrollAxisDelta
    public var horizontal: ScrollAxisDelta

    public init(
        isContinuous: Bool,
        hasGesturePhase: Bool,
        hasMomentumPhase: Bool,
        vertical: ScrollAxisDelta = ScrollAxisDelta(),
        horizontal: ScrollAxisDelta = ScrollAxisDelta()
    ) {
        self.isContinuous = isContinuous
        self.hasGesturePhase = hasGesturePhase
        self.hasMomentumPhase = hasMomentumPhase
        self.vertical = vertical
        self.horizontal = horizontal
    }
}

public struct ScrollDecision: Equatable, Sendable {
    public let source: ScrollSource
    public let shouldInvertVertical: Bool
    public let shouldInvertHorizontal: Bool
    public let vertical: ScrollAxisDelta
    public let horizontal: ScrollAxisDelta

    public var didModifyEvent: Bool {
        shouldInvertVertical || shouldInvertHorizontal
    }

    public init(
        source: ScrollSource,
        shouldInvertVertical: Bool,
        shouldInvertHorizontal: Bool,
        vertical: ScrollAxisDelta,
        horizontal: ScrollAxisDelta
    ) {
        self.source = source
        self.shouldInvertVertical = shouldInvertVertical
        self.shouldInvertHorizontal = shouldInvertHorizontal
        self.vertical = vertical
        self.horizontal = horizontal
    }
}

public enum ScrollDecisionEngine {
    public static func classifySource(
        isContinuous: Bool,
        hasGesturePhase: Bool,
        hasMomentumPhase: Bool
    ) -> ScrollSource {
        if !isContinuous {
            return .discreteMouse
        }
        if !hasGesturePhase && !hasMomentumPhase {
            return .smoothMouse
        }
        return .trackpadOrTouch
    }

    public static func evaluate(
        _ sample: ScrollEventSample,
        settings: ScrollSettings
    ) -> ScrollDecision {
        let source = classifySource(
            isContinuous: sample.isContinuous,
            hasGesturePhase: sample.hasGesturePhase,
            hasMomentumPhase: sample.hasMomentumPhase
        )

        let isTargetMouse: Bool
        switch source {
        case .discreteMouse:
            isTargetMouse = true
        case .smoothMouse:
            isTargetMouse = settings.includeSmoothScrollMice
        case .trackpadOrTouch:
            isTargetMouse = false
        }

        let shouldInvertVertical = settings.isEnabled
            && isTargetMouse
            && settings.invertVertical
            && !sample.vertical.isZero

        let shouldInvertHorizontal = settings.isEnabled
            && isTargetMouse
            && settings.invertHorizontal
            && !sample.horizontal.isZero

        return ScrollDecision(
            source: source,
            shouldInvertVertical: shouldInvertVertical,
            shouldInvertHorizontal: shouldInvertHorizontal,
            vertical: shouldInvertVertical ? sample.vertical.negated : sample.vertical,
            horizontal: shouldInvertHorizontal ? sample.horizontal.negated : sample.horizontal
        )
    }
}
