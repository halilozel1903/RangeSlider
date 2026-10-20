/// Tick marks under a ``RangeSlider``'s track.
public enum RangeSliderTicks: Sendable, Hashable {
    /// No tick marks.
    case none
    /// A tick at every step, thinned out to at most ``maximumCount`` ticks. A continuous slider shows none.
    case steps
    /// A tick every `interval`, starting at the lower bound.
    case every(Double)
    /// `count` evenly spaced ticks, including both bounds.
    case count(Int)
    /// Ticks at these values. Values outside the bounds are left out.
    case values([Double])

    /// The most ticks ever drawn, so a fine step or a tiny interval cannot flood the track.
    public static let maximumCount = 41

    /// The values that get a tick, in ascending order.
    public func tickValues(in bounds: ClosedRange<Double>, step: Double?) -> [Double] {
        let span = bounds.upperBound - bounds.lowerBound
        switch self {
        case .none:
            return []
        case .steps:
            guard let step, step > 0 else { return [] }
            let stepCount = Int((span / step + RangeSliderMath.tolerance).rounded(.down))
            // Every n-th step, so that there are at most maximumCount ticks.
            let skip = max(1, Int((Double(stepCount) / Double(Self.maximumCount - 1)).rounded(.up)))
            return Self.grid(from: bounds, interval: step * Double(skip))
        case let .every(requested):
            guard requested > 0, requested.isFinite else { return [] }
            let interval = span / requested > Double(Self.maximumCount - 1)
                ? span / Double(Self.maximumCount - 1)
                : requested
            return Self.grid(from: bounds, interval: interval)
        case let .count(requested):
            let count = min(requested, Self.maximumCount)
            guard count > 0 else { return [] }
            guard count > 1, span > 0 else { return [bounds.lowerBound] }
            return (0..<count).map { index in
                RangeSliderMath.tidy(bounds.lowerBound + span * Double(index) / Double(count - 1))
            }
        case let .values(requested):
            return Array(Set(requested.filter { $0.isFinite && bounds.contains($0) }).sorted().prefix(Self.maximumCount))
        }
    }

    private static func grid(from bounds: ClosedRange<Double>, interval: Double) -> [Double] {
        var values: [Double] = []
        var index = 0.0
        while values.count < maximumCount {
            let value = RangeSliderMath.tidy(bounds.lowerBound + index * interval)
            guard value <= bounds.upperBound + RangeSliderMath.tolerance else { break }
            values.append(min(value, bounds.upperBound))
            index += 1
        }
        return values
    }
}

/// Where a ``RangeSlider`` shows the two values as text.
public enum RangeSliderValueLabels: String, Sendable, Hashable, CaseIterable {
    /// No value labels.
    case hidden
    /// Above the thumbs (above the histogram, when there is one).
    case above
    /// Below the track (below the tick marks, when there are any).
    case below
}
