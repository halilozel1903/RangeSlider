/// Bar heights drawn behind a ``RangeSlider``'s track, with the bars inside the selected range highlighted.
///
/// The bins split the slider's bounds into equal parts, from the lower bound to the upper bound. Build one from
/// your data, or pass counts you already have:
///
/// ```swift
/// let histogram = RangeHistogram(values: products.map(\.price), binCount: 40, in: 0...500)
/// let custom = RangeHistogram(counts: [2, 5, 9, 14, 9, 5, 2])
/// ```
public struct RangeHistogram: Sendable, Hashable {
    /// The count of each bin, from the lower bound to the upper bound. Negative counts are drawn as empty bins.
    public var counts: [Double]

    /// A histogram with these bin counts.
    public init(counts: [Double]) {
        self.counts = counts
    }

    /// A histogram with these bin counts.
    public init(counts: [Int]) {
        self.counts = counts.map(Double.init)
    }

    /// Counts `values` into `binCount` equal bins between the bounds. Values outside the bounds, and values that
    /// are not finite, are left out.
    public init<Values: Sequence>(values: Values, binCount: Int, in bounds: ClosedRange<Double>)
    where Values.Element == Double {
        var counts = [Double](repeating: 0, count: max(binCount, 0))
        for value in values {
            if let index = Self.binIndex(of: value, binCount: counts.count, in: bounds) {
                counts[index] += 1
            }
        }
        self.counts = counts
    }

    /// The number of bins.
    public var binCount: Int {
        counts.count
    }

    /// The largest count, or zero for an empty histogram.
    public var maximumCount: Double {
        counts.max().map { max($0, 0) } ?? 0
    }

    /// Each bin's count relative to the largest one, from 0 to 1.
    public var normalizedHeights: [Double] {
        let maximum = maximumCount
        guard maximum > 0 else { return counts.map { _ in 0 } }
        return counts.map { max($0, 0) / maximum }
    }

    /// The bin that holds `value`, or `nil` when the value is outside the bounds. The upper bound belongs to the
    /// last bin.
    public static func binIndex(of value: Double, binCount: Int, in bounds: ClosedRange<Double>) -> Int? {
        guard binCount > 0, value.isFinite, bounds.contains(value) else { return nil }
        let span = bounds.upperBound - bounds.lowerBound
        guard span > 0 else { return 0 }
        let index = Int(((value - bounds.lowerBound) / span) * Double(binCount))
        return min(max(index, 0), binCount - 1)
    }

    /// The values bin `index` covers.
    public func binRange(at index: Int, in bounds: ClosedRange<Double>) -> ClosedRange<Double> {
        let span = bounds.upperBound - bounds.lowerBound
        let width = binCount > 0 ? span / Double(binCount) : 0
        let lower = bounds.lowerBound + Double(index) * width
        return lower...(lower + width)
    }

    /// Whether bin `index` counts as inside `selection`: its middle is in the range.
    public func isBinSelected(_ index: Int, selection: ClosedRange<Double>, in bounds: ClosedRange<Double>) -> Bool {
        guard counts.indices.contains(index) else { return false }
        let bin = binRange(at: index, in: bounds)
        let middle = (bin.lowerBound + bin.upperBound) / 2
        return selection.lowerBound <= middle + RangeSliderMath.tolerance
            && middle <= selection.upperBound + RangeSliderMath.tolerance
    }

    /// The sum of the counts of the bins inside `selection` (see ``isBinSelected(_:selection:in:)``).
    public func count(in selection: ClosedRange<Double>, bounds: ClosedRange<Double>) -> Double {
        counts.indices.reduce(0) { total, index in
            isBinSelected(index, selection: selection, in: bounds) ? total + max(counts[index], 0) : total
        }
    }
}
