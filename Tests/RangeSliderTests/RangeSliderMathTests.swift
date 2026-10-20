import Testing
@testable import RangeSlider

@Suite("Single values")
struct SingleValueTests {
    let math = RangeSliderMath(bounds: 0...100, step: 5)

    @Test func clampsToTheBounds() {
        #expect(math.clamp(-10) == 0)
        #expect(math.clamp(150) == 100)
        #expect(math.clamp(42) == 42)
        #expect(math.clamp(.infinity) == 100)
        #expect(math.clamp(-.infinity) == 0)
    }

    @Test func snapsToTheNearestStep() {
        #expect(math.snap(12) == 10)
        #expect(math.snap(12.5) == 15)
        #expect(math.snap(13) == 15)
        #expect(math.snap(99) == 100)
        #expect(math.snap(-3) == 0)
    }

    @Test func stepsStartAtTheLowerBound() {
        let offset = RangeSliderMath(bounds: 3...23, step: 5)
        #expect(offset.snap(7) == 8)
        #expect(offset.snap(10) == 8)
        #expect(offset.snap(11) == 13)
    }

    @Test func theUpperBoundIsReachableOffTheGrid() {
        // Steps of 10 from 0 end at 20; 25 is still allowed.
        let uneven = RangeSliderMath(bounds: 0...25, step: 10)
        #expect(uneven.snap(21) == 20)
        #expect(uneven.snap(23) == 25)
        #expect(uneven.snap(25) == 25)
        #expect(uneven.snap(14) == 10)
    }

    @Test func continuousSlidersOnlyClamp() {
        let continuous = RangeSliderMath(bounds: 0...1)
        #expect(continuous.step == nil)
        #expect(continuous.snap(0.123) == 0.123)
        #expect(continuous.snap(1.5) == 1)
    }

    @Test func nonPositiveStepsMeanContinuous() {
        #expect(RangeSliderMath(bounds: 0...10, step: 0).step == nil)
        #expect(RangeSliderMath(bounds: 0...10, step: -2).step == nil)
    }

    @Test func decimalStepsHaveNoFloatingPointNoise() {
        let tenths = RangeSliderMath(bounds: 0...1, step: 0.1)
        #expect(tenths.snap(0.29) == 0.3)
        #expect(tenths.snap(0.71) == 0.7)
    }

    @Test func fractionsAndValues() {
        let math = RangeSliderMath(bounds: 50...150)
        #expect(math.fraction(of: 50) == 0)
        #expect(math.fraction(of: 100) == 0.5)
        #expect(math.fraction(of: 200) == 1)
        #expect(math.value(atFraction: 0.25) == 75)
        #expect(math.value(atFraction: -1) == 50)
        #expect(math.value(atFraction: 2) == 150)
    }

    @Test func emptyBoundsDoNotDivideByZero() {
        let math = RangeSliderMath(bounds: 7...7, step: 1, minimumDistance: 3)
        #expect(math.fraction(of: 7) == 0)
        #expect(math.minimumDistance == 0)
        #expect(math.normalized(0...100) == 7...7)
    }

    @Test func increments() {
        #expect(math.smallIncrement == 5)
        #expect(math.largeIncrement == 10)
        let continuous = RangeSliderMath(bounds: 0...200)
        #expect(continuous.smallIncrement == 2)
        #expect(continuous.largeIncrement == 20)
        // A tenth of the span is less than one step: one step.
        let coarse = RangeSliderMath(bounds: 0...100, step: 25)
        #expect(coarse.largeIncrement == 25)
    }
}

@Suite("Minimum distance")
struct MinimumDistanceTests {
    @Test func roundsUpToWholeSteps() {
        #expect(RangeSliderMath(bounds: 0...100, step: 5, minimumDistance: 12).minimumDistance == 15)
        #expect(RangeSliderMath(bounds: 0...100, step: 5, minimumDistance: 10).minimumDistance == 10)
        #expect(RangeSliderMath(bounds: 0...1, step: 0.1, minimumDistance: 0.3).minimumDistance == 0.3)
    }

    @Test func isCappedAtTheSpan() {
        #expect(RangeSliderMath(bounds: 0...10, minimumDistance: 50).minimumDistance == 10)
    }

    @Test func negativeMeansZero() {
        #expect(RangeSliderMath(bounds: 0...10, minimumDistance: -4).minimumDistance == 0)
    }
}

@Suite("Normalizing ranges")
struct NormalizeTests {
    let math = RangeSliderMath(bounds: 0...500, step: 10, minimumDistance: 50)

    @Test func keepsAnAllowedRange() {
        #expect(math.normalized(100...300) == 100...300)
    }

    @Test func snapsAndClampsBothValues() {
        #expect(math.normalized(-20...604) == 0...500)
        #expect(math.normalized(104...296) == 100...300)
    }

    @Test func movesTheUpperValueUpFirst() {
        #expect(math.normalized(100...120) == 100...150)
    }

    @Test func movesTheLowerValueDownAtTheUpperBound() {
        #expect(math.normalized(480...490) == 450...500)
        #expect(math.normalized(500...500) == 450...500)
    }
}

@Suite("Moving thumbs")
struct MoveTests {
    let math = RangeSliderMath(bounds: 0...500, step: 10, minimumDistance: 50)

    @Test func movesFreelyWhenThereIsRoom() {
        #expect(math.moving(.lower, to: 42, in: 100...300) == 40...300)
        #expect(math.moving(.upper, to: 417, in: 100...300) == 100...420)
    }

    @Test func pushesTheOtherThumb() {
        #expect(math.moving(.lower, to: 333, in: 100...300, collision: .push) == 330...380)
        #expect(math.moving(.upper, to: 120, in: 100...300, collision: .push) == 70...120)
    }

    @Test func pushingStopsAtTheBounds() {
        #expect(math.moving(.lower, to: 500, in: 100...300, collision: .push) == 450...500)
        #expect(math.moving(.upper, to: 0, in: 100...300, collision: .push) == 0...50)
    }

    @Test func blockingStopsTheMovingThumb() {
        #expect(math.moving(.lower, to: 333, in: 100...300, collision: .block) == 250...300)
        #expect(math.moving(.upper, to: 120, in: 100...300, collision: .block) == 100...150)
    }

    @Test func blockingNeverMovesTheOtherThumb() {
        let start: ClosedRange<Double> = 200...260
        for target in stride(from: 0.0, through: 500, by: 10) {
            #expect(math.moving(.lower, to: target, in: start, collision: .block).upperBound == 260)
            #expect(math.moving(.upper, to: target, in: start, collision: .block).lowerBound == 200)
        }
    }

    @Test func everyResultIsAllowed() {
        let start: ClosedRange<Double> = 120...380
        for collision in ThumbCollision.allCases {
            for thumb in RangeThumb.allCases {
                for target in stride(from: -50.0, through: 550, by: 7) {
                    let result = math.moving(thumb, to: target, in: start, collision: collision)
                    #expect(result.upperBound - result.lowerBound >= 50)
                    #expect(math.bounds.contains(result.lowerBound))
                    #expect(math.bounds.contains(result.upperBound))
                    #expect(math.normalized(result) == result)
                }
            }
        }
    }

    @Test func thumbsCanMeetWithoutAMinimumDistance() {
        let math = RangeSliderMath(bounds: 0...10, step: 1)
        #expect(math.moving(.lower, to: 8, in: 2...6, collision: .block) == 6...6)
        #expect(math.moving(.lower, to: 8, in: 2...6, collision: .push) == 8...8)
    }

    @Test func nudgesBySteps() {
        #expect(math.nudging(.lower, by: 1, in: 100...300) == 110...300)
        #expect(math.nudging(.upper, by: -3, in: 100...300) == 100...270)
        #expect(math.nudging(.upper, by: 2, increment: 50, in: 100...300) == 100...400)
        #expect(math.nudging(.upper, by: -20, in: 100...300, collision: .block) == 100...150)
    }

    @Test func readsAThumbsValue() {
        #expect(math.value(of: .lower, in: 100...300) == 100)
        #expect(math.value(of: .upper, in: 100...300) == 300)
    }
}

@Suite("Haptic positions")
struct FeedbackTests {
    @Test func changesOnEveryStep() {
        let math = RangeSliderMath(bounds: 0...100, step: 10)
        let first = math.feedbackPosition(of: 20...60)
        let expected: [Int] = [2, 6]
        #expect(first == expected)
        #expect(math.feedbackPosition(of: 30...60) != first)
        #expect(math.feedbackPosition(of: 20...60) == first)
    }

    @Test func theUpperBoundOffTheGridIsItsOwnPosition() {
        let math = RangeSliderMath(bounds: 0...25, step: 10)
        #expect(math.feedbackPosition(of: 0...20) != math.feedbackPosition(of: 0...25))
        let exact = RangeSliderMath(bounds: 0...100, step: 10)
        let expected: [Int] = [0, 10]
        #expect(exact.feedbackPosition(of: 0...100) == expected)
    }

    @Test func continuousSlidersTickAtTheBounds() {
        let math = RangeSliderMath(bounds: 0...1)
        #expect(math.feedbackPosition(of: 0.2...0.4) == math.feedbackPosition(of: 0.3...0.5))
        #expect(math.feedbackPosition(of: 0...0.4) != math.feedbackPosition(of: 0.1...0.4))
        #expect(math.feedbackPosition(of: 0.2...1) != math.feedbackPosition(of: 0.2...0.9))
    }
}

@Suite("Picking a thumb")
struct NearestThumbTests {
    @Test func theNearerThumbWins() {
        #expect(RangeSliderMath.nearestThumb(to: 10, lowerPosition: 20, upperPosition: 80) == .lower)
        #expect(RangeSliderMath.nearestThumb(to: 49, lowerPosition: 20, upperPosition: 80) == .lower)
        #expect(RangeSliderMath.nearestThumb(to: 51, lowerPosition: 20, upperPosition: 80) == .upper)
        #expect(RangeSliderMath.nearestThumb(to: 95, lowerPosition: 20, upperPosition: 80) == .upper)
    }

    @Test func stackedThumbsSplitBySide() {
        #expect(RangeSliderMath.nearestThumb(to: 40, lowerPosition: 50, upperPosition: 50) == .lower)
        #expect(RangeSliderMath.nearestThumb(to: 60, lowerPosition: 50, upperPosition: 50) == .upper)
        #expect(RangeSliderMath.nearestThumb(to: 50, lowerPosition: 50, upperPosition: 50) == .upper)
        #expect(RangeSliderMath.nearestThumb(to: 50, lowerPosition: 50, upperPosition: 50, thumbsAtUpperEnd: true) == .lower)
    }

    @Test func otherThumb() {
        #expect(RangeThumb.lower.other == .upper)
        #expect(RangeThumb.upper.other == .lower)
    }
}
