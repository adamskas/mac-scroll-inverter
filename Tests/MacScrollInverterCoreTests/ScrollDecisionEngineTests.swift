import XCTest
@testable import MacScrollInverterCore

final class ScrollDecisionEngineTests: XCTestCase {
    func testDiscreteMouseVerticalScrollIsInvertedByDefault() {
        let sample = ScrollEventSample(
            isContinuous: false,
            hasGesturePhase: false,
            hasMomentumPhase: false,
            vertical: ScrollAxisDelta(lineDelta: 3, pointDelta: 30, fixedPointDelta: 3.0),
            horizontal: ScrollAxisDelta()
        )

        let decision = ScrollDecisionEngine.evaluate(sample, settings: ScrollSettings())

        XCTAssertEqual(decision.source, .discreteMouse)
        XCTAssertTrue(decision.didModifyEvent)
        XCTAssertTrue(decision.shouldInvertVertical)
        XCTAssertFalse(decision.shouldInvertHorizontal)
        XCTAssertEqual(decision.vertical, ScrollAxisDelta(lineDelta: -3, pointDelta: -30, fixedPointDelta: -3.0))
        XCTAssertEqual(decision.horizontal, ScrollAxisDelta())
    }

    func testTrackpadActiveGestureIsNeverInverted() {
        let sample = ScrollEventSample(
            isContinuous: true,
            hasGesturePhase: true,
            hasMomentumPhase: false,
            vertical: ScrollAxisDelta(lineDelta: 2, pointDelta: 24, fixedPointDelta: 2.5),
            horizontal: ScrollAxisDelta(lineDelta: -1, pointDelta: -12, fixedPointDelta: -1.25)
        )
        let settings = ScrollSettings(
            isEnabled: true,
            invertVertical: true,
            invertHorizontal: true,
            includeSmoothScrollMice: true
        )

        let decision = ScrollDecisionEngine.evaluate(sample, settings: settings)

        XCTAssertEqual(decision.source, .trackpadOrTouch)
        XCTAssertFalse(decision.didModifyEvent)
        XCTAssertFalse(decision.shouldInvertVertical)
        XCTAssertFalse(decision.shouldInvertHorizontal)
        XCTAssertEqual(decision.vertical, sample.vertical)
        XCTAssertEqual(decision.horizontal, sample.horizontal)
    }

    func testTrackpadMomentumGlideIsNeverInverted() {
        let sample = ScrollEventSample(
            isContinuous: true,
            hasGesturePhase: false,
            hasMomentumPhase: true,
            vertical: ScrollAxisDelta(lineDelta: 1, pointDelta: 15, fixedPointDelta: 1.5),
            horizontal: ScrollAxisDelta()
        )

        let decision = ScrollDecisionEngine.evaluate(sample, settings: ScrollSettings())

        XCTAssertEqual(decision.source, .trackpadOrTouch)
        XCTAssertFalse(decision.didModifyEvent)
        XCTAssertEqual(decision.vertical, sample.vertical)
    }

    func testSmoothScrollMouseRespectsIncludeSmoothScrollMiceSetting() {
        let sample = ScrollEventSample(
            isContinuous: true,
            hasGesturePhase: false,
            hasMomentumPhase: false,
            vertical: ScrollAxisDelta(lineDelta: 1, pointDelta: 16, fixedPointDelta: 1.6),
            horizontal: ScrollAxisDelta()
        )

        let enabledDecision = ScrollDecisionEngine.evaluate(
            sample,
            settings: ScrollSettings(includeSmoothScrollMice: true)
        )
        XCTAssertEqual(enabledDecision.source, .smoothMouse)
        XCTAssertTrue(enabledDecision.shouldInvertVertical)
        XCTAssertEqual(
            enabledDecision.vertical,
            ScrollAxisDelta(lineDelta: -1, pointDelta: -16, fixedPointDelta: -1.6)
        )

        let disabledDecision = ScrollDecisionEngine.evaluate(
            sample,
            settings: ScrollSettings(includeSmoothScrollMice: false)
        )
        XCTAssertEqual(disabledDecision.source, .smoothMouse)
        XCTAssertFalse(disabledDecision.didModifyEvent)
        XCTAssertEqual(disabledDecision.vertical, sample.vertical)
    }

    func testHorizontalScrollOnlyInvertedWhenEnabled() {
        let sample = ScrollEventSample(
            isContinuous: false,
            hasGesturePhase: false,
            hasMomentumPhase: false,
            vertical: ScrollAxisDelta(),
            horizontal: ScrollAxisDelta(lineDelta: 2, pointDelta: 20, fixedPointDelta: 2.0)
        )

        let defaultDecision = ScrollDecisionEngine.evaluate(sample, settings: ScrollSettings())
        XCTAssertFalse(defaultDecision.didModifyEvent)
        XCTAssertEqual(defaultDecision.horizontal, sample.horizontal)

        let horizontalEnabledDecision = ScrollDecisionEngine.evaluate(
            sample,
            settings: ScrollSettings(invertHorizontal: true)
        )
        XCTAssertTrue(horizontalEnabledDecision.didModifyEvent)
        XCTAssertFalse(horizontalEnabledDecision.shouldInvertVertical)
        XCTAssertTrue(horizontalEnabledDecision.shouldInvertHorizontal)
        XCTAssertEqual(
            horizontalEnabledDecision.horizontal,
            ScrollAxisDelta(lineDelta: -2, pointDelta: -20, fixedPointDelta: -2.0)
        )
    }

    func testMasterDisableLeavesMouseScrollUntouched() {
        let sample = ScrollEventSample(
            isContinuous: false,
            hasGesturePhase: false,
            hasMomentumPhase: false,
            vertical: ScrollAxisDelta(lineDelta: -4, pointDelta: -40, fixedPointDelta: -4.0),
            horizontal: ScrollAxisDelta(lineDelta: 1, pointDelta: 10, fixedPointDelta: 1.0)
        )

        let decision = ScrollDecisionEngine.evaluate(
            sample,
            settings: ScrollSettings(isEnabled: false, invertVertical: true, invertHorizontal: true)
        )

        XCTAssertEqual(decision.source, .discreteMouse)
        XCTAssertFalse(decision.didModifyEvent)
        XCTAssertEqual(decision.vertical, sample.vertical)
        XCTAssertEqual(decision.horizontal, sample.horizontal)
    }

    func testZeroDeltaEventDoesNotModify() {
        let sample = ScrollEventSample(
            isContinuous: false,
            hasGesturePhase: false,
            hasMomentumPhase: false,
            vertical: ScrollAxisDelta(),
            horizontal: ScrollAxisDelta()
        )

        let decision = ScrollDecisionEngine.evaluate(
            sample,
            settings: ScrollSettings(isEnabled: true, invertVertical: true, invertHorizontal: true)
        )

        XCTAssertFalse(decision.didModifyEvent)
        XCTAssertEqual(decision.vertical.fixedPointDelta, 0)
    }

    func testSafeNegationHandlesInt64MinWithoutOverflow() {
        let delta = ScrollAxisDelta(lineDelta: Int64.min, pointDelta: Int64.min, fixedPointDelta: 0)
        let negated = delta.negated
        XCTAssertEqual(negated.lineDelta, Int64.max)
        XCTAssertEqual(negated.pointDelta, Int64.max)
        XCTAssertEqual(negated.fixedPointDelta, 0)
    }
}
