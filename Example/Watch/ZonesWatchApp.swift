import RangeSlider
import SwiftUI

/// The RangeSlider demo for Apple Watch: pick a heart-rate target zone. The Digital Crown moves the active thumb;
/// touch the other thumb to move that one with the crown instead.
@main
struct ZonesWatchApp: App {
    var body: some Scene {
        WindowGroup {
            ZonePickerView(scene: ScreenshotScene.current)
        }
    }
}

struct ZonePickerView: View {
    let scene: ScreenshotScene?

    @State private var range = 128...152

    var body: some View {
        VStack(spacing: 6) {
            VStack(spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text("\(range.lowerBound)–\(range.upperBound)")
                        .font(.system(size: 30, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                    Text("BPM")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                Text(HeartRateZone.describe(range))
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.red)
            }

            RangeSlider(value: $range, in: DemoWorkout.bounds, minimumDistance: 5)
                .histogram(DemoWorkout.histogram)
                .thumbAccessibilityLabels(lower: Text("Lowest heart rate"), upper: Text("Highest heart rate"))
                .crownFocusOnAppear()
                .rangeSliderStyle(watchStyle)
                .tint(.red)

            Text("Demo workout · Crown adjusts")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 4)
        .navigationTitle("Target Zone")
        .containerBackground(Color.red.gradient.opacity(0.25), for: .navigation)
        .wrappedInNavigation()
        .signalsScreenshotReady(scene)
    }

    private var watchStyle: RangeSliderStyle {
        var style = RangeSliderStyle.capsule
        style.trackHeight = 24
        style.thumbDiameter = 19
        style.histogramHeight = 40
        style.histogramSpacing = 4
        style.barSpacing = 1.5
        return style
    }
}

private extension View {
    func wrappedInNavigation() -> some View {
        NavigationStack { self }
    }
}

/// Heart-rate zones as a share of a demo maximum heart rate of 190 BPM.
enum HeartRateZone {
    static let maximumHeartRate = 190.0

    private static let zones: [(upper: Double, name: String)] = [
        (0.6, "Zone 1 · Recovery"),
        (0.7, "Zone 2 · Endurance"),
        (0.8, "Zone 3 · Tempo"),
        (0.9, "Zone 4 · Threshold"),
        (2.0, "Zone 5 · Maximum"),
    ]

    /// The zone of the middle of the range.
    static func describe(_ range: ClosedRange<Int>) -> String {
        let middle = Double(range.lowerBound + range.upperBound) / 2 / maximumHeartRate
        return zones.first { middle < $0.upper }?.name ?? "Zone 5 · Maximum"
    }
}

/// A generated 45-minute demo workout, one heart-rate sample every 5 seconds: a warm-up, a steady block with
/// intervals and a cool-down. It is the same on every launch.
enum DemoWorkout {
    static let bounds = 90...190
    static let histogram = RangeHistogram(
        values: samples,
        binCount: 25,
        in: Double(bounds.lowerBound)...Double(bounds.upperBound)
    )

    static let samples: [Double] = {
        var random = DemoRandom(seed: 190)
        return (0..<540).map { index in
            let minute = Double(index) / 12
            let base: Double
            switch minute {
            case ..<8: base = 100 + minute * 5.5
            case ..<38:
                // Steady around 145 BPM with a 2-minute interval every 8 minutes.
                base = Int(minute - 8) % 8 >= 6 ? 168 : 145
            default: base = 145 - (minute - 38) * 6
            }
            return min(max(random.normal(mean: base, deviation: 4), 92), 188)
        }
    }()
}
