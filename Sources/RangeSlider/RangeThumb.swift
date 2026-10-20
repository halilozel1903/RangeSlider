/// One of the two thumbs of a ``RangeSlider``.
public enum RangeThumb: String, Sendable, Hashable, CaseIterable {
    /// The thumb of the range's lower bound, on the leading side.
    case lower
    /// The thumb of the range's upper bound, on the trailing side.
    case upper

    /// The other thumb.
    public var other: RangeThumb {
        self == .lower ? .upper : .lower
    }
}

/// What happens when a thumb runs into the other one (or into the minimum distance in front of it).
public enum ThumbCollision: String, Sendable, Hashable, CaseIterable {
    /// The moving thumb pushes the other one along, until the other one reaches the end of the track.
    case push
    /// The moving thumb stops at the other one; the other one never moves.
    case block
}
