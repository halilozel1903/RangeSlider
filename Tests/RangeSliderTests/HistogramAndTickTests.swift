import CoreGraphics
import Testing
@testable import RangeSlider

@Suite("Histogram")
struct HistogramTests {
    @Test func countsValuesIntoEqualBins() {
        let values: [Double] = [0, 5, 9.9, 10, 25, 39, 40]
        let histogram = RangeHistogram(values: values, binCount: 4, in: 0...40)
        let expected: [Double] = [3, 1, 1, 2]
        #expect(histogram.counts == expected)
        #expect(histogram.binCount == 4)
    }

    @Test func leavesOutValuesOutsideTheBounds() {
        let values: [Double] = [-1, 5, 41, .nan, .infinity]
        let histogram = RangeHistogram(values: values, binCount: 4, in: 0...40)
        let expected: [Double] = [1, 0, 0, 0]
        #expect(histogram.counts == expected)
    }

    @Test func binIndexes() {
        #expect(RangeHistogram.binIndex(of: 0, binCount: 10, in: 0...100) == 0)
        #expect(RangeHistogram.binIndex(of: 99.9, binCount: 10, in: 0...100) == 9)
        #expect(RangeHistogram.binIndex(of: 100, binCount: 10, in: 0...100) == 9)
        #expect(RangeHistogram.binIndex(of: 101, binCount: 10, in: 0...100) == nil)
        #expect(RangeHistogram.binIndex(of: 5, binCount: 0, in: 0...100) == nil)
        #expect(RangeHistogram.binIndex(of: 5, binCount: 3, in: 5...5) == 0)
    }

    @Test func normalizesHeightsToTheTallestBin() {
        let histogram = RangeHistogram(counts: [2, 8, 4, 0] as [Double])
        let expected: [Double] = [0.25, 1, 0.5, 0]
        #expect(histogram.normalizedHeights == expected)
        #expect(histogram.maximumCount == 8)
    }

    @Test func anEmptyHistogramIsFlat() {
        let histogram = RangeHistogram(counts: [0, 0, 0] as [Double])
        let expected: [Double] = [0, 0, 0]
        #expect(histogram.normalizedHeights == expected)
        #expect(RangeHistogram(counts: [Double]()).maximumCount == 0)
    }

    @Test func binRanges() {
        let histogram = RangeHistogram(counts: [1, 1, 1, 1] as [Double])
        #expect(histogram.binRange(at: 0, in: 0...40) == 0...10)
        #expect(histogram.binRange(at: 3, in: 0...40) == 30...40)
    }

    @Test func aBinIsSelectedWhenItsMiddleIsInTheRange() {
        let histogram = RangeHistogram(counts: [1, 2, 3, 4] as [Double])
        // Bins: 0-10 (middle 5), 10-20 (15), 20-30 (25), 30-40 (35).
        #expect(!histogram.isBinSelected(0, selection: 12...28, in: 0...40))
        #expect(histogram.isBinSelected(1, selection: 12...28, in: 0...40))
        #expect(histogram.isBinSelected(2, selection: 12...28, in: 0...40))
        #expect(!histogram.isBinSelected(3, selection: 12...28, in: 0...40))
        #expect(histogram.isBinSelected(0, selection: 5...5, in: 0...40))
        #expect(!histogram.isBinSelected(9, selection: 0...40, in: 0...40))
    }

    @Test func countsTheSelection() {
        let histogram = RangeHistogram(counts: [1, 2, 3, 4] as [Double])
        #expect(histogram.count(in: 12...28, bounds: 0...40) == 5)
        #expect(histogram.count(in: 0...40, bounds: 0...40) == 10)
    }

    @Test func intCounts() {
        let histogram = RangeHistogram(counts: [1, 2, 3] as [Int])
        let expected: [Double] = [1, 2, 3]
        #expect(histogram.counts == expected)
    }
}

@Suite("Tick marks")
struct TickTests {
    @Test func noTicks() {
        #expect(RangeSliderTicks.none.tickValues(in: 0...100, step: 10).isEmpty)
    }

    @Test func everyStep() {
        let expected: [Double] = [0, 25, 50, 75, 100]
        #expect(RangeSliderTicks.steps.tickValues(in: 0...100, step: 25) == expected)
        #expect(RangeSliderTicks.steps.tickValues(in: 0...100, step: nil).isEmpty)
    }

    @Test func fineStepsAreThinnedOut() {
        let ticks = RangeSliderTicks.steps.tickValues(in: 0...1000, step: 1)
        #expect(ticks.count <= RangeSliderTicks.maximumCount)
        #expect(ticks.first == 0)
        #expect(ticks.count > 20)
    }

    @Test func everyInterval() {
        let expected: [Double] = [0, 30, 60, 90]
        #expect(RangeSliderTicks.every(30).tickValues(in: 0...100, step: nil) == expected)
        let offset: [Double] = [6, 12, 18, 24]
        #expect(RangeSliderTicks.every(6).tickValues(in: 6...24, step: nil) == offset)
        #expect(RangeSliderTicks.every(0).tickValues(in: 0...100, step: nil).isEmpty)
    }

    @Test func tinyIntervalsAreCapped() {
        let ticks = RangeSliderTicks.every(0.001).tickValues(in: 0...100, step: nil)
        #expect(ticks.count == RangeSliderTicks.maximumCount)
        #expect(ticks.last == 100)
    }

    @Test func evenlySpacedCount() {
        let expected: [Double] = [0, 0.25, 0.5, 0.75, 1]
        #expect(RangeSliderTicks.count(5).tickValues(in: 0...1, step: nil) == expected)
        let single: [Double] = [3]
        #expect(RangeSliderTicks.count(1).tickValues(in: 3...9, step: nil) == single)
        #expect(RangeSliderTicks.count(0).tickValues(in: 3...9, step: nil).isEmpty)
    }

    @Test func explicitValues() {
        let expected: [Double] = [10, 20, 50]
        #expect(RangeSliderTicks.values([50, 10, -5, 20, 10, 200]).tickValues(in: 0...100, step: nil) == expected)
    }
}

@Suite("Layout")
struct LayoutTests {
    @Test func thumbCentersStayInsideTheTrack() {
        let geometry = TrackGeometry(width: 228, thumbDiameter: 28)
        #expect(geometry.usableWidth == 200)
        #expect(geometry.x(forFraction: 0) == 14)
        #expect(geometry.x(forFraction: 1) == 214)
        #expect(geometry.x(forFraction: 0.5) == 114)
        #expect(geometry.x(forFraction: 2) == 214)
    }

    @Test func positionsBecomeFractions() {
        let geometry = TrackGeometry(width: 228, thumbDiameter: 28)
        #expect(geometry.fraction(forX: 14) == 0)
        #expect(geometry.fraction(forX: 114) == 0.5)
        #expect(geometry.fraction(forX: -40) == 0)
        #expect(geometry.fraction(forX: 400) == 1)
        #expect(TrackGeometry(width: 20, thumbDiameter: 28).fraction(forX: 10) == 0)
    }

    @Test func labelsStaySeparateWithRoom() {
        let layout = ValueLabelLayout.resolve(
            lowerX: 50, upperX: 250, lowerWidth: 40, upperWidth: 40, mergedWidth: 90, containerWidth: 300
        )
        #expect(layout == .separate(lower: 50, upper: 250))
    }

    @Test func labelsMergeWhenTheyWouldOverlap() {
        let layout = ValueLabelLayout.resolve(
            lowerX: 140, upperX: 170, lowerWidth: 40, upperWidth: 40, mergedWidth: 90, containerWidth: 300
        )
        #expect(layout == .merged(155))
    }

    @Test func labelsStayInsideTheRow() {
        let layout = ValueLabelLayout.resolve(
            lowerX: 5, upperX: 298, lowerWidth: 40, upperWidth: 40, mergedWidth: 90, containerWidth: 300
        )
        #expect(layout == .separate(lower: 20, upper: 280))
        #expect(ValueLabelLayout.center(290, width: 90, in: 300) == 255)
        #expect(ValueLabelLayout.center(10, width: 400, in: 300) == 150)
    }
}
