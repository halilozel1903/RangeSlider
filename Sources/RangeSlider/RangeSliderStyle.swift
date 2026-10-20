import SwiftUI

/// The look of a ``RangeSlider``: the track, the thumbs and the histogram bars.
///
/// Pick one of the built-in styles, or change any of their properties:
///
/// ```swift
/// RangeSlider(value: $price, in: 0...500)
///     .rangeSliderStyle(.capsule)
///
/// var chunky = RangeSliderStyle.default
/// chunky.trackHeight = 8
/// RangeSlider(value: $price, in: 0...500)
///     .rangeSliderStyle(chunky)
/// ```
///
/// The selected part of the track, the highlighted bars and the focused thumb's ring use the view's tint.
public struct RangeSliderStyle: Sendable, Hashable {
    /// How the thumbs are drawn.
    public enum Thumb: String, Sendable, Hashable, CaseIterable {
        /// White discs with a soft shadow, like the system slider.
        case raised
        /// White discs inside the tinted selection, without a shadow.
        case inset
        /// Small tinted dots with a ring in the background color.
        case dot
    }

    /// The height of the track.
    public var trackHeight: CGFloat
    /// The diameter of a thumb.
    public var thumbDiameter: CGFloat
    /// How the thumbs are drawn.
    public var thumb: Thumb
    /// Whether the tinted selection reaches around the thumbs (a pill holding both thumbs) instead of running
    /// between their centers.
    public var selectionWrapsThumbs: Bool
    /// The height of the histogram, when there is one.
    public var histogramHeight: CGFloat
    /// The gap between two histogram bars.
    public var barSpacing: CGFloat
    /// The corner radius of the histogram bars.
    public var barCornerRadius: CGFloat
    /// The gap between the histogram and the track.
    public var histogramSpacing: CGFloat

    public init(
        trackHeight: CGFloat = 4,
        thumbDiameter: CGFloat = 28,
        thumb: Thumb = .raised,
        selectionWrapsThumbs: Bool = false,
        histogramHeight: CGFloat = 48,
        barSpacing: CGFloat = 2,
        barCornerRadius: CGFloat = 2,
        histogramSpacing: CGFloat = 2
    ) {
        self.trackHeight = trackHeight
        self.thumbDiameter = thumbDiameter
        self.thumb = thumb
        self.selectionWrapsThumbs = selectionWrapsThumbs
        self.histogramHeight = histogramHeight
        self.barSpacing = barSpacing
        self.barCornerRadius = barCornerRadius
        self.histogramSpacing = histogramSpacing
    }

    /// A thin track with raised white thumbs, like the system slider.
    public static let `default` = RangeSliderStyle()

    /// A thick tinted pill that holds two white thumbs.
    public static let capsule = RangeSliderStyle(
        trackHeight: 30,
        thumbDiameter: 24,
        thumb: .inset,
        selectionWrapsThumbs: true,
        histogramHeight: 52,
        barSpacing: 2,
        barCornerRadius: 3,
        histogramSpacing: 6
    )

    /// A hairline track with small tinted dots.
    public static let minimal = RangeSliderStyle(
        trackHeight: 2,
        thumbDiameter: 16,
        thumb: .dot,
        selectionWrapsThumbs: false,
        histogramHeight: 40,
        barSpacing: 1,
        barCornerRadius: 1,
        histogramSpacing: 4
    )

    /// The height of the track row: the taller of the track and the thumbs, plus room for the focus ring.
    var rowHeight: CGFloat {
        max(trackHeight, thumbDiameter) + 8
    }
}

private struct RangeSliderStyleKey: EnvironmentKey {
    static let defaultValue = RangeSliderStyle.default
}

extension EnvironmentValues {
    /// The style of the ``RangeSlider``s in this view.
    public var rangeSliderStyle: RangeSliderStyle {
        get { self[RangeSliderStyleKey.self] }
        set { self[RangeSliderStyleKey.self] = newValue }
    }
}

extension View {
    /// Sets the style of the ``RangeSlider``s in this view.
    public func rangeSliderStyle(_ style: RangeSliderStyle) -> some View {
        environment(\.rangeSliderStyle, style)
    }
}
