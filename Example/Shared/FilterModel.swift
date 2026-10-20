import Foundation
import Observation

/// The state of the demo filters, shared by the iPhone and Mac apps.
@MainActor
@Observable
final class FilterModel {
    var price: ClosedRange<Double> = 40...180
    var deliveryHours: ClosedRange<Double> = 9...17.5
    var ages: ClosedRange<Int> = 25...45

    var matchingProducts: [DemoProduct] {
        DemoCatalog.matching(price)
    }

    func reset() {
        price = DemoCatalog.priceBounds
        deliveryHours = 6...23
        ages = 18...80
    }
}
