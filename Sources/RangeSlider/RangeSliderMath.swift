/// The value, step and clamp rules of a ``RangeSlider``, with no SwiftUI involved.
///
/// The slider runs every change through this type, and you can use it too, for example to validate a range that
/// comes from a URL or to show what a drag would do:
///
/// ```swift
/// let math = RangeSliderMath(bounds: 0...500, step: 10, minimumDistance: 50)
/// math.normalized(480...490)                       // 450...500
/// math.moving(.lower, to: 333, in: 100...300)      // 330...380, the upper thumb was pushed
/// math.moving(.lower, to: 333, in: 100...300, collision: .block)  // 250...300
/// ```
///
/// Values snap to `bounds.lowerBound + n × step`. Both bounds are always reachable, even when the span is not a
/// multiple of the step.
public struct RangeSliderMath: Sendable, Hashable {
    /// The values the slider can take.
    public let bounds: ClosedRange<Double>
    /// The distance between allowed values, or `nil` for a continuous slider.
    public let step: Double?
    /// The smallest allowed distance between the two values, rounded up to a whole number of steps and capped at
    /// the span of the bounds.
    public let minimumDistance: Double

    /// Tolerance for comparing values, to absorb floating-point noise from step arithmetic.
    static let tolerance = 1e-9

    /// - Parameters:
    ///   - bounds: The values the slider can take.
    ///   - step: The distance between allowed values. `nil`, zero or a negative step means continuous.
    ///   - minimumDistance: The smallest allowed distance between the lower and the upper value. Negative values
    ///     count as zero.
    public init(bounds: ClosedRange<Double>, step: Double? = nil, minimumDistance: Double = 0) {
        self.bounds = bounds
        let step = step.flatMap { $0 > 0 && $0.isFinite ? $0 : nil }
        self.step = step
        let span = bounds.upperBound - bounds.lowerBound
        var distance = max(0, minimumDistance.isFinite ? minimumDistance : 0)
        if let step, distance > 0 {
            distance = (distance / step - Self.tolerance).rounded(.up) * step
        }
        self.minimumDistance = Self.tidy(min(distance, span))
    }

    /// The distance between the bounds.
    public var span: Double {
        bounds.upperBound - bounds.lowerBound
    }

    // MARK: - Single values

    /// The value limited to the bounds.
    public func clamp(_ value: Double) -> Double {
        guard value.isFinite else {
            return value == .infinity ? bounds.upperBound : bounds.lowerBound
        }
        return min(max(value, bounds.lowerBound), bounds.upperBound)
    }

    /// The allowed value nearest to `value`: limited to the bounds and on a step.
    public func snap(_ value: Double) -> Double {
        let clamped = clamp(value)
        guard let step else { return clamped }
        let index = ((clamped - bounds.lowerBound) / step).rounded()
        var snapped = Self.tidy(bounds.lowerBound + index * step)
        if snapped > bounds.upperBound + Self.tolerance {
            // Rounded past the upper bound: take the last step inside the bounds.
            snapped = Self.tidy(bounds.lowerBound + (index - 1) * step)
        }
        snapped = min(snapped, bounds.upperBound)
        // The upper bound is allowed even off the grid, so it wins when it is nearer.
        return bounds.upperBound - clamped < abs(clamped - snapped) ? bounds.upperBound : snapped
    }

    /// Where `value` sits between the bounds, from 0 at the lower bound to 1 at the upper bound.
    public func fraction(of value: Double) -> Double {
        guard span > 0 else { return 0 }
        return (clamp(value) - bounds.lowerBound) / span
    }

    /// The value at `fraction` of the way between the bounds, limited to the bounds but not snapped to a step.
    public func value(atFraction fraction: Double) -> Double {
        guard fraction.isFinite else { return bounds.lowerBound }
        return clamp(bounds.lowerBound + min(max(fraction, 0), 1) * span)
    }

    /// The change of one arrow key press or one Digital Crown detent: the step, or a hundredth of the span on a
    /// continuous slider.
    public var smallIncrement: Double {
        step ?? span / 100
    }

    /// The change of one VoiceOver swipe or one Page Up or Page Down press: a tenth of the span, rounded to a
    /// whole number of steps (at least one step).
    public var largeIncrement: Double {
        let tenth = span / 10
        guard let step else { return tenth }
        return max(1, (tenth / step).rounded()) * step
    }

    // MARK: - Ranges

    /// The allowed range nearest to `range`: both values limited to the bounds and on a step, in order, and at
    /// least ``minimumDistance`` apart. When they are too close, the upper value moves up, and the lower value
    /// moves down only when the upper one reaches the upper bound.
    public func normalized(_ range: ClosedRange<Double>) -> ClosedRange<Double> {
        var lower = snap(range.lowerBound)
        var upper = snap(range.upperBound)
        if upper - lower < minimumDistance - Self.tolerance {
            upper = min(Self.tidy(lower + minimumDistance), bounds.upperBound)
            if upper - lower < minimumDistance - Self.tolerance {
                lower = max(Self.tidy(upper - minimumDistance), bounds.lowerBound)
            }
        }
        return lower...upper
    }

    /// The range after moving one thumb to `value`.
    ///
    /// The value is snapped first. When the thumb would come closer to the other one than ``minimumDistance``,
    /// `collision` decides: ``ThumbCollision/push`` moves the other thumb along (as far as the bounds allow),
    /// ``ThumbCollision/block`` stops the moving thumb.
    public func moving(
        _ thumb: RangeThumb,
        to value: Double,
        in range: ClosedRange<Double>,
        collision: ThumbCollision = .push
    ) -> ClosedRange<Double> {
        let current = normalized(range)
        var lower = current.lowerBound
        var upper = current.upperBound
        let target = snap(value)

        switch (thumb, collision) {
        case (.lower, .block):
            lower = max(min(target, Self.tidy(upper - minimumDistance)), bounds.lowerBound)
        case (.lower, .push):
            lower = min(target, Self.tidy(bounds.upperBound - minimumDistance))
            upper = min(max(upper, Self.tidy(lower + minimumDistance)), bounds.upperBound)
        case (.upper, .block):
            upper = min(max(target, Self.tidy(lower + minimumDistance)), bounds.upperBound)
        case (.upper, .push):
            upper = max(target, Self.tidy(bounds.lowerBound + minimumDistance))
            lower = max(min(lower, Self.tidy(upper - minimumDistance)), bounds.lowerBound)
        }
        return lower...upper
    }

    /// The range after moving one thumb by `count` increments (negative counts move it down). The increment is
    /// ``smallIncrement`` unless you pass one.
    public func nudging(
        _ thumb: RangeThumb,
        by count: Int,
        increment: Double? = nil,
        in range: ClosedRange<Double>,
        collision: ThumbCollision = .push
    ) -> ClosedRange<Double> {
        let current = normalized(range)
        let start = thumb == .lower ? current.lowerBound : current.upperBound
        let target = start + Double(count) * (increment ?? smallIncrement)
        return moving(thumb, to: target, in: current, collision: collision)
    }

    /// The value of one thumb of `range`.
    public func value(of thumb: RangeThumb, in range: ClosedRange<Double>) -> Double {
        thumb == .lower ? range.lowerBound : range.upperBound
    }

    // MARK: - Feedback

    /// A position that changes whenever a haptic tick is due: the step index of each value on a stepped slider;
    /// on a continuous slider, whether each value sits on a bound.
    public func feedbackPosition(of range: ClosedRange<Double>) -> [Int] {
        [feedbackIndex(of: range.lowerBound), feedbackIndex(of: range.upperBound)]
    }

    private func feedbackIndex(of value: Double) -> Int {
        if let step {
            if abs(value - bounds.upperBound) <= Self.tolerance {
                // The upper bound is a position of its own when the span is not a whole number of steps.
                let steps = span / step
                let whole = steps.rounded()
                return Int(abs(steps - whole) < 1e-6 ? whole : steps.rounded(.up))
            }
            return Int(((value - bounds.lowerBound) / step).rounded())
        }
        if abs(value - bounds.lowerBound) <= Self.tolerance { return 0 }
        if abs(value - bounds.upperBound) <= Self.tolerance { return 2 }
        return 1
    }

    // MARK: - Thumb picking

    /// The thumb a touch at `position` should grab, with both thumbs at `lowerPosition` and `upperPosition` (in the
    /// same units: points or fractions). The nearer thumb wins. When the thumbs sit on top of each other, a touch
    /// before them takes the lower thumb and one after them the upper thumb; a touch right on them takes the
    /// thumb that has room to move: the lower one when they are at the upper end of the track.
    public static func nearestThumb(
        to position: Double,
        lowerPosition: Double,
        upperPosition: Double,
        thumbsAtUpperEnd: Bool = false
    ) -> RangeThumb {
        let toLower = abs(position - lowerPosition)
        let toUpper = abs(position - upperPosition)
        if abs(toLower - toUpper) > tolerance {
            return toLower < toUpper ? .lower : .upper
        }
        if position < lowerPosition - tolerance { return .lower }
        if position > upperPosition + tolerance { return .upper }
        return thumbsAtUpperEnd ? .lower : .upper
    }

    // MARK: - Helpers

    /// Removes floating-point noise such as 0.30000000000000004 from step arithmetic.
    static func tidy(_ value: Double) -> Double {
        guard value.isFinite, abs(value) < 1e6 else { return value }
        return (value * 1e9).rounded() / 1e9
    }
}
