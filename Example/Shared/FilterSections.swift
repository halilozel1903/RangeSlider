import RangeSlider
import SwiftUI

/// The price filter: the demo catalog's prices as a histogram behind a capsule slider.
struct PriceFilter: View {
    @Bindable var model: FilterModel
    var histogramHeight: CGFloat = 52

    var body: some View {
        let count = model.matchingProducts.count
        VStack(alignment: .leading, spacing: 10) {
            FilterHeader(
                title: "Price",
                systemImage: "tag",
                value: "\(DemoFormat.price(model.price.lowerBound)) – \(DemoFormat.price(model.price.upperBound))"
            )
            RangeSlider(value: $model.price, in: DemoCatalog.priceBounds, step: 5, minimumDistance: 20)
                .histogram(DemoCatalog.histogram)
                .valueFormat(DemoFormat.price)
                .ticks(.every(100), labeled: true)
                .thumbAccessibilityLabels(lower: Text("Minimum price"), upper: Text("Maximum price"))
                .rangeSliderStyle(capsuleStyle)
            Text("\(count) of \(DemoCatalog.products.count) demo products")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var capsuleStyle: RangeSliderStyle {
        var style = RangeSliderStyle.capsule
        style.histogramHeight = histogramHeight
        return style
    }
}

/// The delivery window: a time-of-day range in half hours, at least two hours long. Thumbs block each other.
struct TimeFilter: View {
    @Bindable var model: FilterModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            FilterHeader(
                title: "Delivery window",
                systemImage: "clock",
                value: "\(DemoFormat.timeOfDay(model.deliveryHours.lowerBound)) – \(DemoFormat.timeOfDay(model.deliveryHours.upperBound))"
            )
            RangeSlider(value: $model.deliveryHours, in: 6...23, step: 0.5, minimumDistance: 2)
                .collision(.block)
                .valueFormat(DemoFormat.timeOfDay)
                .ticks(.values([6, 10, 14, 18, 23]), labeled: true)
                .thumbAccessibilityLabels(lower: Text("Earliest delivery"), upper: Text("Latest delivery"))
            Text("Thumbs block each other and stay two hours apart.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}

/// The age range: whole years with value labels over a minimal slider.
struct AgeFilter: View {
    @Bindable var model: FilterModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            FilterHeader(
                title: "Age",
                systemImage: "person.2",
                value: "\(model.ages.lowerBound)–\(model.ages.upperBound) years"
            )
            RangeSlider(value: $model.ages, in: 18...80, minimumDistance: 1)
                .valueLabels(.above)
                .valueFormat(DemoFormat.age)
                .ticks(.every(10))
                .thumbAccessibilityLabels(lower: Text("Youngest age"), upper: Text("Oldest age"))
                .rangeSliderStyle(.minimal)
            Text("Thumbs push each other along.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}

struct FilterHeader: View {
    let title: String
    let systemImage: String
    let value: String

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Label(title, systemImage: systemImage)
                .font(.headline)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.medium))
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
    }
}

/// One row of a matching demo product.
struct ProductRow: View {
    let product: DemoProduct

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: product.symbol)
                .font(.body)
                .foregroundStyle(.tint)
                .frame(width: 34, height: 34)
                .background(Color.accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(product.name)
                    .font(.body)
                Text(product.category)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(product.price.formatted(.currency(code: "USD")))
                .font(.body.weight(.medium))
                .monospacedDigit()
        }
    }
}

/// The note that says the catalog is generated demo data.
struct DemoDataNote: View {
    var body: some View {
        Label("Demo catalog: generated products and prices, not real items.", systemImage: "info.circle")
            .font(.caption)
            .foregroundStyle(.secondary)
    }
}
