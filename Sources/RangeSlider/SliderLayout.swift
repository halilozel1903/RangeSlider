import CoreGraphics

/// Converts between values' fractions and horizontal positions on the track. The thumbs' centers stay half a thumb
/// away from both edges, so a thumb at either bound is fully visible.
struct TrackGeometry: Equatable {
    var width: CGFloat
    var thumbDiameter: CGFloat

    /// The horizontal room the thumb centers travel.
    var usableWidth: CGFloat {
        max(width - thumbDiameter, 0)
    }

    /// The position of the first thumb center.
    var inset: CGFloat {
        min(thumbDiameter / 2, width / 2)
    }

    func x(forFraction fraction: Double) -> CGFloat {
        inset + usableWidth * CGFloat(min(max(fraction, 0), 1))
    }

    func fraction(forX x: CGFloat) -> Double {
        guard usableWidth > 0 else { return 0 }
        return Double(min(max((x - inset) / usableWidth, 0), 1))
    }
}

/// Where the value labels go: over their thumbs, or as one merged label when the two would overlap.
enum ValueLabelLayout: Equatable {
    case separate(lower: CGFloat, upper: CGFloat)
    case merged(CGFloat)

    /// - Parameters:
    ///   - lowerX: The lower thumb's center.
    ///   - upperX: The upper thumb's center.
    ///   - lowerWidth: The width of the lower value's label.
    ///   - upperWidth: The width of the upper value's label.
    ///   - mergedWidth: The width of the merged label ("10 – 20").
    ///   - containerWidth: The width of the row; labels never cross its edges.
    ///   - spacing: The smallest gap between two separate labels.
    static func resolve(
        lowerX: CGFloat,
        upperX: CGFloat,
        lowerWidth: CGFloat,
        upperWidth: CGFloat,
        mergedWidth: CGFloat,
        containerWidth: CGFloat,
        spacing: CGFloat = 6
    ) -> ValueLabelLayout {
        let lower = center(lowerX, width: lowerWidth, in: containerWidth)
        let upper = center(upperX, width: upperWidth, in: containerWidth)
        if lower + lowerWidth / 2 + spacing > upper - upperWidth / 2 {
            return .merged(center((lowerX + upperX) / 2, width: mergedWidth, in: containerWidth))
        }
        return .separate(lower: lower, upper: upper)
    }

    /// `x`, moved just enough that a label of `width` centered on it stays inside `0...containerWidth`.
    static func center(_ x: CGFloat, width: CGFloat, in containerWidth: CGFloat) -> CGFloat {
        guard width < containerWidth else { return containerWidth / 2 }
        return min(max(x, width / 2), containerWidth - width / 2)
    }
}
