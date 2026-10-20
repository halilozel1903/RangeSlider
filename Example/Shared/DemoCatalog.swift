import Foundation
import RangeSlider

/// A product of the generated demo catalog. Names, categories and prices are made up.
struct DemoProduct: Identifiable, Hashable, Sendable {
    let id: Int
    let name: String
    let category: String
    let symbol: String
    let price: Double
}

/// A generated demo catalog of 600 made-up products, with prices bunched around everyday items and a second bump of
/// pricier ones, so the price histogram has a shape worth filtering. It is the same on every launch.
enum DemoCatalog {
    static let priceBounds: ClosedRange<Double> = 0...400
    static let products: [DemoProduct] = makeProducts()
    static let histogram = RangeHistogram(values: products.map(\.price), binCount: 40, in: priceBounds)

    static func matching(_ price: ClosedRange<Double>) -> [DemoProduct] {
        products.filter { price.contains($0.price) }.sorted { $0.price < $1.price }
    }

    private static let categories: [(name: String, symbol: String, items: [String])] = [
        ("Home", "lamp.table", ["Lamp", "Vase", "Throw", "Clock", "Planter", "Mirror"]),
        ("Kitchen", "fork.knife", ["Mug Set", "Kettle", "Cutting Board", "Pan", "Teapot", "Knife Block"]),
        ("Outdoor", "leaf", ["Backpack", "Water Bottle", "Tent", "Lantern", "Hammock", "Camp Chair"]),
        ("Desk", "pencil.and.ruler", ["Notebook", "Desk Mat", "Pen Case", "Monitor Stand", "Organizer", "Desk Lamp"]),
    ]
    private static let adjectives = [
        "Canvas", "Classic", "Compact", "Everyday", "Studio", "Travel",
        "Bamboo", "Ceramic", "Linen", "Steel", "Walnut", "Wool",
    ]

    private static func makeProducts() -> [DemoProduct] {
        var random = DemoRandom(seed: 2026_10_18)
        return (0..<600).map { index in
            let category = categories[index % categories.count]
            let item = category.items.randomElement(using: &random) ?? "Item"
            let adjective = adjectives.randomElement(using: &random) ?? "Plain"
            // Most products are everyday prices; one in four is a pricier piece.
            let raw = index % 4 == 3
                ? random.normal(mean: 240, deviation: 45)
                : exp(random.normal(mean: log(55), deviation: 0.55))
            let price = min(max(raw, 4), 395).rounded(.down) + 0.99
            return DemoProduct(
                id: index,
                name: "\(adjective) \(item)",
                category: category.name,
                symbol: category.symbol,
                price: price
            )
        }
    }
}

/// Formats for the demo filters.
enum DemoFormat {
    static func price(_ value: Double) -> String {
        value.formatted(.currency(code: "USD").precision(.fractionLength(0)))
    }

    /// Hours since midnight (6.5) as a time of day ("6:30 AM"), in the user's locale.
    static func timeOfDay(_ hours: Double) -> String {
        let minutes = Int((hours * 60).rounded())
        var components = DateComponents()
        components.year = 2026
        components.month = 1
        components.day = 1
        components.hour = minutes / 60
        components.minute = minutes % 60
        guard let date = Calendar.current.date(from: components) else { return "\(minutes / 60):00" }
        return date.formatted(date: .omitted, time: .shortened)
    }

    static func age(_ value: Double) -> String {
        Int(value.rounded()).formatted()
    }
}
