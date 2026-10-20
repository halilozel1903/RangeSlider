import SwiftUI

/// A slider with two thumbs that selects a range of values.
///
/// ```swift
/// @State private var price = 40.0...180.0
///
/// RangeSlider(value: $price, in: 0...500, step: 5, minimumDistance: 20)
///     .histogram(RangeHistogram(values: prices, binCount: 40, in: 0...500))
///     .valueLabels(.above)
///     .valueFormat(.currency(code: "USD").precision(.fractionLength(0)))
///     .ticks(.count(6), labeled: true)
///     .rangeSliderStyle(.capsule)
/// ```
///
/// - Drag either thumb, or touch the track to move the nearer thumb there. Thumbs push or block each other
///   (``collision(_:)``) and stay at least `minimumDistance` apart.
/// - On iPhone and Apple Watch every step change plays a selection haptic (``hapticFeedback(_:)``).
/// - On the Mac each thumb takes keyboard focus: the arrow keys move it by a step, Option-arrow and Page Up or Page
///   Down by a tenth of the span, Home and End to the bounds, and Tab moves from the lower thumb to the upper one.
/// - On Apple Watch the Digital Crown moves the active thumb; touch a thumb to make it the active one.
/// - VoiceOver sees two adjustable elements, one per thumb (``thumbAccessibilityLabels(lower:upper:)``).
public struct RangeSlider: View {
    @Binding private var value: ClosedRange<Double>
    private let math: RangeSliderMath
    private let onEditingChanged: (Bool) -> Void
    private var options = Options()

    struct Options {
        var collision: ThumbCollision = .push
        var histogram: RangeHistogram?
        var ticks: RangeSliderTicks = .none
        var tickLabels = false
        var valueLabels: RangeSliderValueLabels = .hidden
        var format: ((Double) -> String)?
        var haptics = true
        var lowerAccessibilityLabel: Text?
        var upperAccessibilityLabel: Text?
        var crownFocusOnAppear = false
    }

    private struct DragState {
        var thumb: RangeThumb
        /// Where the touch landed relative to the thumb's center, so grabbing a thumb off-center does not make it
        /// jump.
        var offset: CGFloat
    }

    @Environment(\.rangeSliderStyle) private var style
    @Environment(\.isEnabled) private var isEnabled
    @ScaledMetric(relativeTo: .caption) private var labelRowHeight: CGFloat = 22

    @State private var drag: DragState?
    @State private var activeThumb: RangeThumb = .upper
    @State private var hapticTrigger = 0
    @State private var lowerLabelWidth: CGFloat = 0
    @State private var upperLabelWidth: CGFloat = 0
    @State private var mergedLabelWidth: CGFloat = 0
    #if os(macOS)
    @FocusState private var focusedThumb: RangeThumb?
    #endif
    #if os(watchOS)
    @FocusState private var isCrownFocused: Bool
    @State private var crownValue: Double = 0
    #endif

    /// A range slider over `Double` values.
    ///
    /// - Parameters:
    ///   - value: The selected range. Values outside the bounds, off a step or closer than `minimumDistance` are
    ///     shown as the nearest allowed range, and the first change writes an allowed range back.
    ///   - bounds: The values the slider can take.
    ///   - step: The distance between allowed values, or `nil` for a continuous slider.
    ///   - minimumDistance: The smallest allowed distance between the two values.
    ///   - onEditingChanged: Called with `true` when a drag starts and `false` when it ends.
    public init(
        value: Binding<ClosedRange<Double>>,
        in bounds: ClosedRange<Double> = 0...1,
        step: Double? = nil,
        minimumDistance: Double = 0,
        onEditingChanged: @escaping (Bool) -> Void = { _ in }
    ) {
        _value = value
        math = RangeSliderMath(bounds: bounds, step: step, minimumDistance: minimumDistance)
        self.onEditingChanged = onEditingChanged
    }

    /// A range slider over whole numbers, such as ages or beats per minute.
    public init(
        value: Binding<ClosedRange<Int>>,
        in bounds: ClosedRange<Int>,
        step: Int = 1,
        minimumDistance: Int = 0,
        onEditingChanged: @escaping (Bool) -> Void = { _ in }
    ) {
        let doubles = Binding<ClosedRange<Double>>(
            get: {
                Double(value.wrappedValue.lowerBound)...Double(value.wrappedValue.upperBound)
            },
            set: { newValue in
                value.wrappedValue = Int(newValue.lowerBound.rounded())...Int(newValue.upperBound.rounded())
            }
        )
        self.init(
            value: doubles,
            in: Double(bounds.lowerBound)...Double(bounds.upperBound),
            step: Double(max(step, 1)),
            minimumDistance: Double(minimumDistance),
            onEditingChanged: onEditingChanged
        )
    }

    public var body: some View {
        let range = math.normalized(value)
        let tickValues = options.ticks.tickValues(in: math.bounds, step: math.step)
        GeometryReader { proxy in
            let geometry = TrackGeometry(width: proxy.size.width, thumbDiameter: edgeDiameter)
            VStack(spacing: 0) {
                if options.valueLabels == .above {
                    valueLabelRow(range, geometry: geometry)
                        .padding(.bottom, 4)
                }
                interactiveArea(range, geometry: geometry)
                if !tickValues.isEmpty {
                    tickRow(tickValues, range: range, geometry: geometry)
                }
                if options.valueLabels == .below {
                    valueLabelRow(range, geometry: geometry)
                        .padding(.top, 4)
                }
            }
        }
        .frame(height: totalHeight(hasTicks: !tickValues.isEmpty))
        .opacity(isEnabled ? 1 : 0.5)
        .accessibilityElement(children: .contain)
        #if os(iOS) || os(watchOS)
        .sensoryFeedback(.selection, trigger: hapticTrigger)
        #endif
        #if os(watchOS)
        .focusable(isEnabled)
        .focused($isCrownFocused)
        .focusEffectDisabled()
        .digitalCrownRotation(
            $crownValue,
            from: math.bounds.lowerBound,
            through: math.span > 0 ? math.bounds.upperBound : math.bounds.lowerBound + 1,
            by: math.step,
            sensitivity: .medium,
            isContinuous: false,
            isHapticFeedbackEnabled: options.haptics
        )
        .onChange(of: crownValue) { _, newValue in
            crownMoved(to: newValue)
        }
        .onChange(of: activeThumb) { _, _ in
            syncCrown()
        }
        .onChange(of: value) { _, _ in
            syncCrown()
        }
        .onAppear {
            syncCrown()
        }
        .task {
            // Focus only sticks once the view is in the window, so wait a moment.
            guard options.crownFocusOnAppear else { return }
            try? await Task.sleep(for: .milliseconds(300))
            isCrownFocused = true
        }
        #endif
    }

    // MARK: - Layout

    /// The diameter that sets how far the thumb centers stay from the edges. A pill that wraps the thumbs needs
    /// room for its own rounded ends.
    private var edgeDiameter: CGFloat {
        style.selectionWrapsThumbs ? max(style.trackHeight, style.thumbDiameter) : style.thumbDiameter
    }

    private var tickMarkHeight: CGFloat { 6 }

    private func totalHeight(hasTicks: Bool) -> CGFloat {
        var height = style.rowHeight
        if options.histogram != nil {
            height += style.histogramHeight + style.histogramSpacing
        }
        if hasTicks {
            height += 2 + tickMarkHeight
            if options.tickLabels {
                height += 2 + labelRowHeight
            }
        }
        if options.valueLabels != .hidden {
            height += labelRowHeight + 4
        }
        return height
    }

    private func format(_ value: Double) -> String {
        (options.format ?? Self.defaultFormat)(value)
    }

    nonisolated static func defaultFormat(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...2)))
    }

    private func x(of value: Double, in geometry: TrackGeometry) -> CGFloat {
        geometry.x(forFraction: math.fraction(of: value))
    }

    // MARK: - Track, histogram and thumbs

    private func interactiveArea(_ range: ClosedRange<Double>, geometry: TrackGeometry) -> some View {
        VStack(spacing: style.histogramSpacing) {
            if let histogram = options.histogram {
                HistogramView(
                    heights: histogram.normalizedHeights,
                    lowerFraction: math.fraction(of: range.lowerBound),
                    upperFraction: math.fraction(of: range.upperBound),
                    style: style
                )
                .frame(width: geometry.usableWidth, height: style.histogramHeight)
                .frame(maxWidth: .infinity)
                .accessibilityHidden(true)
            }
            trackRow(range, geometry: geometry)
        }
        .frame(width: geometry.width)
        .contentShape(Rectangle())
        .gesture(dragGesture(geometry: geometry))
    }

    private func trackRow(_ range: ClosedRange<Double>, geometry: TrackGeometry) -> some View {
        let lowerX = x(of: range.lowerBound, in: geometry)
        let upperX = x(of: range.upperBound, in: geometry)
        let middle = style.rowHeight / 2
        let trackStart: CGFloat
        let trackEnd: CGFloat
        let selectionStart: CGFloat
        let selectionEnd: CGFloat
        if style.selectionWrapsThumbs {
            trackStart = 0
            trackEnd = geometry.width
            selectionStart = lowerX - edgeDiameter / 2
            selectionEnd = upperX + edgeDiameter / 2
        } else {
            trackStart = geometry.inset - style.trackHeight / 2
            trackEnd = geometry.width - geometry.inset + style.trackHeight / 2
            selectionStart = lowerX
            selectionEnd = upperX
        }

        return ZStack(alignment: .topLeading) {
            Capsule()
                .fill(Color.secondary.opacity(style.thumb == .dot ? 0.35 : 0.25))
                .frame(width: max(trackEnd - trackStart, 0), height: style.trackHeight)
                .position(x: (trackStart + trackEnd) / 2, y: middle)
            Capsule()
                .fill(.tint)
                .frame(width: max(selectionEnd - selectionStart, 0), height: style.trackHeight)
                .position(x: (selectionStart + selectionEnd) / 2, y: middle)
            ForEach(RangeThumb.allCases, id: \.self) { thumb in
                thumbView(thumb, range: range)
                    .position(x: thumb == .lower ? lowerX : upperX, y: middle)
                    .zIndex(thumb == activeThumb ? 1 : 0)
            }
        }
        .frame(width: geometry.width, height: style.rowHeight)
    }

    private func isHighlighted(_ thumb: RangeThumb) -> Bool {
        #if os(macOS)
        return focusedThumb == thumb
        #elseif os(watchOS)
        return isCrownFocused && activeThumb == thumb
        #else
        return false
        #endif
    }

    private func thumbView(_ thumb: RangeThumb, range: ClosedRange<Double>) -> some View {
        let diameter = style.thumbDiameter
        let highlighted = isHighlighted(thumb)
        let label = thumb == .lower
            ? options.lowerAccessibilityLabel ?? Text("Minimum")
            : options.upperAccessibilityLabel ?? Text("Maximum")
        return ThumbShape(kind: style.thumb, isHighlighted: highlighted)
            .frame(width: diameter, height: diameter)
            .scaleEffect(drag?.thumb == thumb ? 1.08 : 1)
            .animation(.snappy(duration: 0.15), value: drag?.thumb == thumb)
            .contentShape(Circle())
            .accessibilityElement()
            .accessibilityLabel(label)
            .accessibilityValue(Text(format(math.value(of: thumb, in: range))))
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment:
                    nudge(thumb, by: 1, increment: math.largeIncrement)
                case .decrement:
                    nudge(thumb, by: -1, increment: math.largeIncrement)
                @unknown default:
                    break
                }
            }
            #if os(macOS)
            .focusable(isEnabled)
            .focused($focusedThumb, equals: thumb)
            .focusEffectDisabled()
            .onKeyPress(keys: [.leftArrow, .rightArrow, .upArrow, .downArrow, .pageUp, .pageDown, .home, .end, .tab]) { press in
                handleKey(press, thumb: thumb)
            }
            #endif
    }

    // MARK: - Labels and ticks

    private func valueLabelRow(_ range: ClosedRange<Double>, geometry: TrackGeometry) -> some View {
        let lowerText = format(range.lowerBound)
        let upperText = format(range.upperBound)
        let mergedText = lowerText == upperText ? lowerText : "\(lowerText) – \(upperText)"
        let layout = ValueLabelLayout.resolve(
            lowerX: x(of: range.lowerBound, in: geometry),
            upperX: x(of: range.upperBound, in: geometry),
            lowerWidth: lowerLabelWidth,
            upperWidth: upperLabelWidth,
            mergedWidth: mergedLabelWidth,
            containerWidth: geometry.width
        )
        let middle = labelRowHeight / 2
        return ZStack(alignment: .topLeading) {
            // Invisible copies measure the labels, so the layout knows their widths in both arrangements.
            ValueLabel(text: lowerText)
                .hidden()
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { lowerLabelWidth = $0 }
            ValueLabel(text: upperText)
                .hidden()
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { upperLabelWidth = $0 }
            ValueLabel(text: mergedText)
                .hidden()
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { mergedLabelWidth = $0 }
            switch layout {
            case let .separate(lower, upper):
                ValueLabel(text: lowerText)
                    .position(x: lower, y: middle)
                ValueLabel(text: upperText)
                    .position(x: upper, y: middle)
            case let .merged(center):
                ValueLabel(text: mergedText)
                    .position(x: center, y: middle)
            }
        }
        .frame(width: geometry.width, height: labelRowHeight)
        .accessibilityHidden(true)
    }

    private func tickRow(_ ticks: [Double], range: ClosedRange<Double>, geometry: TrackGeometry) -> some View {
        let labelMiddle = 2 + tickMarkHeight + 2 + labelRowHeight / 2
        return ZStack(alignment: .topLeading) {
            ForEach(ticks, id: \.self) { tick in
                let tickX = x(of: tick, in: geometry)
                let inside = range.lowerBound - RangeSliderMath.tolerance <= tick
                    && tick <= range.upperBound + RangeSliderMath.tolerance
                Capsule()
                    .fill(inside ? AnyShapeStyle(.tint) : AnyShapeStyle(Color.secondary.opacity(0.5)))
                    .frame(width: 1.5, height: tickMarkHeight)
                    .position(x: tickX, y: 2 + tickMarkHeight / 2)
                if options.tickLabels {
                    tickLabel(tick, x: tickX, geometry: geometry, middle: labelMiddle)
                }
            }
        }
        .frame(
            width: geometry.width,
            height: 2 + tickMarkHeight + (options.tickLabels ? 2 + labelRowHeight : 0),
            alignment: .topLeading
        )
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func tickLabel(_ tick: Double, x tickX: CGFloat, geometry: TrackGeometry, middle: CGFloat) -> some View {
        let text = Text(format(tick))
            .font(.caption2)
            .monospacedDigit()
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .fixedSize()
        // The end labels hug the edges so they are never cut off.
        if tick <= math.bounds.lowerBound + RangeSliderMath.tolerance {
            text
                .frame(width: geometry.width, alignment: .leading)
                .position(x: geometry.width / 2, y: middle)
        } else if tick >= math.bounds.upperBound - RangeSliderMath.tolerance {
            text
                .frame(width: geometry.width, alignment: .trailing)
                .position(x: geometry.width / 2, y: middle)
        } else {
            text
                .position(x: tickX, y: middle)
        }
    }

    // MARK: - Interaction

    private func dragGesture(geometry: TrackGeometry) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { gesture in
                dragChanged(gesture, geometry: geometry)
            }
            .onEnded { _ in
                guard drag != nil else { return }
                drag = nil
                onEditingChanged(false)
            }
    }

    private func dragChanged(_ gesture: DragGesture.Value, geometry: TrackGeometry) {
        if drag == nil {
            let range = math.normalized(value)
            let lowerX = x(of: range.lowerBound, in: geometry)
            let upperX = x(of: range.upperBound, in: geometry)
            let thumb = RangeSliderMath.nearestThumb(
                to: Double(gesture.startLocation.x),
                lowerPosition: Double(lowerX),
                upperPosition: Double(upperX),
                thumbsAtUpperEnd: range.upperBound >= math.bounds.upperBound
            )
            let thumbX = thumb == .lower ? lowerX : upperX
            let grabbed = abs(gesture.startLocation.x - thumbX) <= style.thumbDiameter / 2 + 4
            drag = DragState(thumb: thumb, offset: grabbed ? gesture.startLocation.x - thumbX : 0)
            select(thumb)
            onEditingChanged(true)
        }
        guard let drag else { return }
        let fraction = geometry.fraction(forX: gesture.location.x - drag.offset)
        move(drag.thumb, to: math.value(atFraction: fraction))
    }

    /// Makes `thumb` the one the keyboard (Mac) or the Digital Crown (Apple Watch) moves.
    private func select(_ thumb: RangeThumb) {
        activeThumb = thumb
        #if os(macOS)
        focusedThumb = thumb
        #endif
        #if os(watchOS)
        isCrownFocused = true
        #endif
    }

    private func move(_ thumb: RangeThumb, to target: Double, haptic: Bool = true) {
        let old = math.normalized(value)
        let new = math.moving(thumb, to: target, in: old, collision: options.collision)
        if new != value {
            value = new
        }
        if haptic, options.haptics, math.feedbackPosition(of: new) != math.feedbackPosition(of: old) {
            hapticTrigger &+= 1
        }
    }

    private func nudge(_ thumb: RangeThumb, by count: Int, increment: Double? = nil) {
        let old = math.normalized(value)
        let new = math.nudging(thumb, by: count, increment: increment, in: old, collision: options.collision)
        activeThumb = thumb
        if new != value {
            value = new
        }
    }

    #if os(macOS)
    private func handleKey(_ press: KeyPress, thumb: RangeThumb) -> KeyPress.Result {
        let large = press.modifiers.contains(.option)
        let increment = large ? math.largeIncrement : math.smallIncrement
        switch press.key {
        case .leftArrow, .downArrow:
            nudge(thumb, by: -1, increment: increment)
        case .rightArrow, .upArrow:
            nudge(thumb, by: 1, increment: increment)
        case .pageDown:
            nudge(thumb, by: -1, increment: math.largeIncrement)
        case .pageUp:
            nudge(thumb, by: 1, increment: math.largeIncrement)
        case .home:
            move(thumb, to: math.bounds.lowerBound, haptic: false)
        case .end:
            move(thumb, to: math.bounds.upperBound, haptic: false)
        case .tab:
            // Tab goes from the lower thumb to the upper one, Shift-Tab back; otherwise focus leaves the slider.
            let backwards = press.modifiers.contains(.shift)
            if thumb == .lower, !backwards {
                select(.upper)
            } else if thumb == .upper, backwards {
                select(.lower)
            } else {
                return .ignored
            }
        default:
            return .ignored
        }
        return .handled
    }
    #endif

    #if os(watchOS)
    private func syncCrown() {
        let current = math.value(of: activeThumb, in: math.normalized(value))
        if abs(crownValue - current) > RangeSliderMath.tolerance {
            crownValue = current
        }
    }

    private func crownMoved(to newValue: Double) {
        let current = math.value(of: activeThumb, in: math.normalized(value))
        guard abs(newValue - current) > RangeSliderMath.tolerance else { return }
        // The crown has its own detent haptics, so no extra selection haptic here.
        move(activeThumb, to: newValue, haptic: false)
        // A blocked thumb stays where it is; put the crown back on it.
        syncCrown()
    }
    #endif
}

// MARK: - Options

extension RangeSlider {
    /// What happens when a thumb runs into the other one: ``ThumbCollision/push`` (the default) moves the other
    /// thumb along, ``ThumbCollision/block`` stops the moving thumb.
    public func collision(_ collision: ThumbCollision) -> RangeSlider {
        var copy = self
        copy.options.collision = collision
        return copy
    }

    /// Draws a histogram above the track, with the bars inside the selected range in the tint color. The bins split
    /// the slider's bounds into equal parts. Pass `nil` for no histogram.
    public func histogram(_ histogram: RangeHistogram?) -> RangeSlider {
        var copy = self
        copy.options.histogram = histogram
        return copy
    }

    /// Draws tick marks under the track. The ticks inside the selected range use the tint color.
    /// - Parameters:
    ///   - ticks: Which values get a tick.
    ///   - labeled: Whether to write each tick's value under it, in the `valueFormat(_:)`.
    public func ticks(_ ticks: RangeSliderTicks, labeled: Bool = false) -> RangeSlider {
        var copy = self
        copy.options.ticks = ticks
        copy.options.tickLabels = labeled
        return copy
    }

    /// Shows the two values as text above or below the slider. When the labels would overlap, they merge into one
    /// ("20 – 30").
    public func valueLabels(_ placement: RangeSliderValueLabels = .above) -> RangeSlider {
        var copy = self
        copy.options.valueLabels = placement
        return copy
    }

    /// How values are written in the value labels, the tick labels and for VoiceOver.
    public func valueFormat(_ format: @escaping (Double) -> String) -> RangeSlider {
        var copy = self
        copy.options.format = format
        return copy
    }

    /// How values are written in the value labels, the tick labels and for VoiceOver, as a format style such as
    /// `.currency(code: "EUR")` or `.percent`.
    public func valueFormat<Style: FormatStyle>(_ style: Style) -> RangeSlider
    where Style.FormatInput == Double, Style.FormatOutput == String {
        valueFormat { style.format($0) }
    }

    /// Turns the selection haptic on step changes (iPhone and Apple Watch) and the Digital Crown's detents on or
    /// off. On by default.
    public func hapticFeedback(_ enabled: Bool) -> RangeSlider {
        var copy = self
        copy.options.haptics = enabled
        return copy
    }

    /// What VoiceOver calls the two thumbs. "Minimum" and "Maximum" by default.
    public func thumbAccessibilityLabels(lower: Text, upper: Text) -> RangeSlider {
        var copy = self
        copy.options.lowerAccessibilityLabel = lower
        copy.options.upperAccessibilityLabel = upper
        return copy
    }

    #if os(watchOS)
    /// Gives the slider the Digital Crown as soon as it appears, so turning the crown moves the active thumb
    /// without a touch first. Use it for the one slider of a screen.
    public func crownFocusOnAppear(_ enabled: Bool = true) -> RangeSlider {
        var copy = self
        copy.options.crownFocusOnAppear = enabled
        return copy
    }
    #endif
}

// MARK: - Pieces

private struct ValueLabel: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .monospacedDigit()
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(Color.secondary.opacity(0.16), in: Capsule())
    }
}

private struct ThumbShape: View {
    let kind: RangeSliderStyle.Thumb
    let isHighlighted: Bool

    var body: some View {
        switch kind {
        case .raised:
            Circle()
                .fill(Color.white)
                .shadow(color: .black.opacity(0.22), radius: 3, y: 1.5)
                .overlay(Circle().strokeBorder(Color.black.opacity(0.06), lineWidth: 0.5))
                .overlay {
                    if isHighlighted {
                        Circle().strokeBorder(.tint, lineWidth: 2.5).padding(-4)
                    }
                }
        case .inset:
            Circle()
                .fill(Color.white)
                .shadow(color: .black.opacity(0.15), radius: 1, y: 0.5)
                .overlay {
                    // The pill around the thumb is already tinted, so focus shows as a tinted center instead.
                    if isHighlighted {
                        Circle().fill(.tint).padding(7)
                    }
                }
        case .dot:
            Circle()
                .fill(.tint)
                .overlay(Circle().strokeBorder(.background, lineWidth: 2))
                .overlay {
                    if isHighlighted {
                        Circle().strokeBorder(.tint, lineWidth: 2).padding(-4)
                    }
                }
        }
    }
}

/// The bars of a histogram, bottom-aligned, in one path.
struct HistogramBars: Shape {
    let heights: [Double]
    let spacing: CGFloat
    let cornerRadius: CGFloat

    nonisolated func path(in rect: CGRect) -> Path {
        var path = Path()
        guard !heights.isEmpty, rect.width > 0 else { return path }
        let slot = rect.width / CGFloat(heights.count)
        let barWidth = max(slot - spacing, 1)
        for (index, height) in heights.enumerated() where height > 0 {
            // Even a tiny count gets a visible sliver.
            let barHeight = max(CGFloat(min(height, 1)) * rect.height, 2)
            let bar = CGRect(
                x: rect.minX + CGFloat(index) * slot + (slot - barWidth) / 2,
                y: rect.maxY - barHeight,
                width: barWidth,
                height: barHeight
            )
            let radius = min(cornerRadius, barWidth / 2, barHeight / 2)
            path.addRoundedRect(in: bar, cornerSize: CGSize(width: radius, height: radius))
        }
        return path
    }
}

private struct HistogramView: View {
    let heights: [Double]
    let lowerFraction: Double
    let upperFraction: Double
    let style: RangeSliderStyle

    var body: some View {
        GeometryReader { proxy in
            let bars = HistogramBars(heights: heights, spacing: style.barSpacing, cornerRadius: style.barCornerRadius)
            let width = proxy.size.width
            ZStack(alignment: .topLeading) {
                bars.fill(Color.secondary.opacity(0.28))
                bars.fill(.tint)
                    .mask(alignment: .topLeading) {
                        Rectangle()
                            .frame(width: max(CGFloat(upperFraction - lowerFraction) * width, 0), height: proxy.size.height)
                            .offset(x: CGFloat(lowerFraction) * width)
                    }
            }
        }
    }
}
