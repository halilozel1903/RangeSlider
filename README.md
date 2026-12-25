<p align="center">
  <img src="docs/banner.svg" alt="RangeSlider: two-thumb range sliders for SwiftUI on iPhone, Mac and Apple Watch" width="100%">
</p>

<p align="center">
  <a href="https://github.com/halilozel1903/RangeSlider/actions/workflows/ci.yml"><img src="https://github.com/halilozel1903/RangeSlider/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <img src="https://img.shields.io/badge/Swift-6.2%2B-F05138?logo=swift&logoColor=white" alt="Swift 6.2 or newer">
  <img src="https://img.shields.io/badge/iOS-17%2B-000000?logo=apple" alt="iOS 17+">
  <img src="https://img.shields.io/badge/macOS-14%2B-000000?logo=apple" alt="macOS 14+">
  <img src="https://img.shields.io/badge/watchOS-10%2B-000000?logo=apple" alt="watchOS 10+">
  <img src="https://img.shields.io/badge/SPM-compatible-brightgreen" alt="Swift Package Manager">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT License"></a>
</p>

**RangeSlider** is a SwiftUI range slider with two thumbs for **iPhone, Mac and Apple Watch**. Bind it to a `ClosedRange`, give it bounds, a step and a minimum distance, and choose whether the thumbs **push or block** each other. Add a **histogram** behind the track (the bars inside the selection light up), **value labels** that merge when the thumbs get close, and **tick marks**. Choose from three styles: `.default`, `.capsule` and `.minimal`. Every step change plays a **haptic** on iPhone and Apple Watch. On the Mac the thumbs work with the **keyboard**, and on Apple Watch the **Digital Crown** moves the active thumb. VoiceOver sees **two adjustable elements**. The package has no dependencies.

```swift
import RangeSlider

@State private var price = 40.0...180.0

RangeSlider(value: $price, in: 0...400, step: 5, minimumDistance: 20)
    .histogram(RangeHistogram(values: products.map(\.price), binCount: 40, in: 0...400))
    .valueFormat(.currency(code: "USD").precision(.fractionLength(0)))
    .ticks(.every(100), labeled: true)
    .rangeSliderStyle(.capsule)
```

## Screenshots

CI captures these from the example app. The iPhone and Mac scenes filter a **generated demo product catalog**: 600 made-up products with invented names and prices. The Apple Watch scene shows a histogram of a **generated demo workout**. Neither is real-world data, and the app labels both as demo data on screen.

| iPhone: filters | iPhone: histogram |
| :---: | :---: |
| <img src="docs/screenshots/iphone-filters.png" alt="iPhone: a filter sheet with a price slider over a histogram of the demo catalog, a delivery window slider with time-of-day ticks and an age slider with value labels" width="250"> | <img src="docs/screenshots/iphone-histogram.png" alt="iPhone: the price filter with a tall histogram of the demo catalog, the bars inside the selected price range highlighted, and the matching demo products below" width="250"> |

| Mac: window | Apple Watch: Digital Crown |
| :---: | :---: |
| <img src="docs/screenshots/mac-window.png" alt="Mac: a window with the price, delivery window and age filters in a side panel and a table of the matching demo products" width="520"> | <img src="docs/screenshots/watch-crown.png" alt="Apple Watch: a heart-rate target zone of 128 to 152 BPM over a histogram of a demo workout, with the Digital Crown on the upper thumb" width="200"> |

## Features

- **Two thumbs, one binding**: `RangeSlider(value:in:step:minimumDistance:onEditingChanged:)` for `ClosedRange<Double>`, plus an `Int` version for ages, beats per minute and other whole numbers.
- **Steps and minimum distance**: values snap to `lowerBound + n × step`, and both bounds are always reachable. The minimum distance rounds up to whole steps.
- **Push or block**: with `.collision(.push)` (the default), a thumb pushes the other one along. With `.collision(.block)`, the moving thumb stops at the other one.
- **Histograms**: `RangeHistogram(values:binCount:in:)` counts your data into bins, or pass `counts:` directly. The bars inside the selection use the tint color, cut exactly at the thumbs.
- **Value labels and ticks**: `.valueLabels(.above)` or `.below`. The two labels merge into "20 – 30" when they would overlap, and they never leave the slider's frame. `.ticks(.steps / .every(_:) / .count(_:) / .values(_:), labeled:)` draws tick marks, tinted inside the selection.
- **Styles**: `.default` (thin track, raised white thumbs), `.capsule` (a tinted pill holding both thumbs) and `.minimal` (a hairline with tinted dots). Every property is public, so you can tune any of them.
- **Touch and drag**: grab a thumb anywhere on it without a jump, or touch the track or histogram to move the nearer thumb there.
- **Haptics**: a selection haptic for every step change on iPhone and Apple Watch. Turn it off with `.hapticFeedback(false)`.
- **Mac keyboard**: click a thumb to focus it. The arrow keys move it by one step, Option-arrow or Page Up and Page Down by a tenth of the span, and Home and End to the bounds. Tab goes to the upper thumb and Shift-Tab back.
- **Digital Crown**: on Apple Watch the crown moves the active thumb with detents on every step. Touch a thumb to make it the active one, and use `.crownFocusOnAppear()` to give the slider the crown right away.
- **Accessibility**: each thumb is its own adjustable element with a label ("Minimum price") and a value in your format. Swipe up or down to move it by a tenth of the span.
- **Tested math**: the step, clamp, push and block, histogram, tick and label layout rules are plain value types (`RangeSliderMath`, `RangeHistogram`, `RangeSliderTicks`). Swift Testing tests cover them on macOS, iOS and watchOS.

## API

| API | What it does |
| --- | --- |
| `RangeSlider(value:in:step:minimumDistance:onEditingChanged:)` | The slider, for `ClosedRange<Double>` (bounds default to `0...1`, `step` `nil` is continuous) or `ClosedRange<Int>` |
| `.collision(_:)` | `.push` (default) or `.block` |
| `.histogram(_:)` | A `RangeHistogram` above the track, or `nil` |
| `.ticks(_:labeled:)` | `.none`, `.steps`, `.every(_:)`, `.count(_:)`, `.values(_:)`, with or without labels |
| `.valueLabels(_:)` | `.hidden` (default), `.above` or `.below` |
| `.valueFormat(_:)` | A closure `(Double) -> String` or a `FormatStyle`, used by labels, ticks and VoiceOver |
| `.hapticFeedback(_:)` | Step haptics on iPhone and Apple Watch, and crown detents; on by default |
| `.thumbAccessibilityLabels(lower:upper:)` | What VoiceOver calls the thumbs ("Minimum" and "Maximum" by default) |
| `.crownFocusOnAppear(_:)` | watchOS: the slider takes the Digital Crown when it appears |
| `.rangeSliderStyle(_:)` | `RangeSliderStyle.default`, `.capsule`, `.minimal` or your own, for every slider in a view |
| `RangeHistogram` | `init(values:binCount:in:)`, `init(counts:)`, `normalizedHeights`, `binIndex(of:binCount:in:)`, `isBinSelected(_:selection:in:)`, `count(in:bounds:)` |
| `RangeSliderMath` | `snap(_:)`, `clamp(_:)`, `normalized(_:)`, `moving(_:to:in:collision:)`, `nudging(_:by:increment:in:collision:)`, `fraction(of:)`, `value(atFraction:)` |

## Installation

In Xcode choose **File › Add Package Dependencies…** and enter:

```
https://github.com/halilozel1903/RangeSlider
```

Or add it to `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/halilozel1903/RangeSlider", from: "1.1.0")
],
targets: [
    .target(name: "MyApp", dependencies: [
        .product(name: "RangeSlider", package: "RangeSlider"),
    ])
]
```

## Usage

### A basic range

```swift
@State private var range = 0.25...0.75

RangeSlider(value: $range)                         // 0...1, continuous
```

### Steps, minimum distance and collisions

```swift
@State private var hours = 9.0...17.5

RangeSlider(value: $hours, in: 6...23, step: 0.5, minimumDistance: 2)
    .collision(.block)                             // thumbs stop at each other, two hours apart
    .ticks(.values([6, 10, 14, 18, 23]), labeled: true)
    .valueFormat { hours in
        let minutes = Int(hours * 60)
        return "\(minutes / 60):" + (minutes % 60 == 0 ? "00" : "30")
    }
```

### Whole numbers and value labels

```swift
@State private var ages = 25...45

RangeSlider(value: $ages, in: 18...80, minimumDistance: 1)
    .valueLabels(.above)
    .ticks(.every(10))
    .rangeSliderStyle(.minimal)
```

### Histograms

```swift
let histogram = RangeHistogram(values: listings.map(\.price), binCount: 40, in: 0...400)

RangeSlider(value: $price, in: 0...400, step: 5)
    .histogram(histogram)
    .rangeSliderStyle(.capsule)

Text("\(Int(histogram.count(in: price, bounds: 0...400))) results")
```

Values outside the bounds are left out of the histogram. The upper bound belongs to the last bin.

### Styles

```swift
VStack {
    RangeSlider(value: $a, in: 0...100)            // .default
    RangeSlider(value: $b, in: 0...100)
        .rangeSliderStyle(.capsule)
    RangeSlider(value: $c, in: 0...100)
        .rangeSliderStyle(.minimal)
}
.tint(.indigo)

var tall = RangeSliderStyle.capsule
tall.histogramHeight = 120
tall.thumbDiameter = 26
RangeSlider(value: $price, in: 0...400).histogram(histogram).rangeSliderStyle(tall)
```

### Apple Watch

```swift
@State private var zone = 128...152

RangeSlider(value: $zone, in: 90...190, minimumDistance: 5)
    .histogram(workoutHistogram)
    .crownFocusOnAppear()                          // the crown moves the active thumb right away
    .rangeSliderStyle(.capsule)
    .tint(.red)
```

The active thumb gets a tinted center while the slider holds the crown. Touch the other thumb to switch.

### The math on its own

```swift
let math = RangeSliderMath(bounds: 0...500, step: 10, minimumDistance: 50)
math.normalized(480...490)                         // 450...500
math.moving(.lower, to: 333, in: 100...300)        // 330...380, the upper thumb was pushed
math.moving(.lower, to: 333, in: 100...300, collision: .block)   // 250...300
```

Use it to clean up a range that comes from a URL or from storage before showing it.

## Example app

The `Example` folder contains three small apps built on RangeSlider. All of their data is generated demo data:

- **iPhone (Ranges)**: a filter sheet for a demo product catalog with price (histogram, capsule style), delivery window (time of day, blocking thumbs, labeled ticks) and age (whole numbers, value labels, minimal style), plus a *Prices* tab with a tall histogram and the matching demo products.
- **Mac (Ranges)**: the same filters in a side panel next to a table of the matching demo products. Try the keyboard.
- **Apple Watch (Zones)**: a heart-rate target zone picker over a histogram of a generated demo workout, with the Digital Crown on the active thumb.

The project uses [XcodeGen](https://github.com/yonaskolb/XcodeGen) so no project file has to live in the repo:

```bash
brew install xcodegen
cd Example && xcodegen generate
open RangeSliderDemo.xcodeproj
```

Run `RangesPhone` on an iPhone simulator, `RangesMac` on the Mac and `RangesWatch` on an Apple Watch simulator. Launch with `-screenshot filters|histogram` (iPhone), `-screenshot window` (Mac) or `-screenshot crown` (Apple Watch) to open the scenes CI captures.

## Requirements

- Xcode 26 or later (Swift 6.2 or newer); built and tested with Xcode 27 and Swift 6.4
- iOS 17+, macOS 14+, watchOS 10+

## Contributing

Issues and pull requests are welcome. Please run the tests before opening a PR:

```bash
swift test
bash scripts/test.sh iOS
bash scripts/test.sh watchOS
```

## License

RangeSlider is available under the MIT license. See [LICENSE](LICENSE).
