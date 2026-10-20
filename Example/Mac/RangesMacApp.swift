import RangeSlider
import SwiftUI

/// The RangeSlider demo for the Mac: the same filters as on iPhone in a side panel, next to a table of the
/// matching products of the generated demo catalog. Click a thumb, then use the arrow keys.
@main
struct RangesMacApp: App {
    @State private var model = FilterModel()

    var body: some Scene {
        WindowGroup("Ranges") {
            MacFiltersView(model: model, scene: ScreenshotScene.current)
                .modifier(MacWindowSize(isScreenshot: ScreenshotScene.current != nil))
                .tint(.indigo)
        }
        .defaultSize(width: MacWindowSize.screenshotSize.width, height: MacWindowSize.screenshotSize.height)
        .windowResizability(ScreenshotScene.current == nil ? .contentMinSize : .contentSize)
    }
}

/// A fixed size for screenshots, so every capture has the same frame; a minimum size otherwise.
struct MacWindowSize: ViewModifier {
    static let screenshotSize = CGSize(width: 1180, height: 760)
    let isScreenshot: Bool

    func body(content: Content) -> some View {
        if isScreenshot {
            content
                .frame(width: Self.screenshotSize.width, height: Self.screenshotSize.height)
                .preferredColorScheme(.dark)
                .background(ScreenshotWindow())
        } else {
            content
                .frame(minWidth: 900, minHeight: 600)
        }
    }
}

struct MacFiltersView: View {
    @Bindable var model: FilterModel
    let scene: ScreenshotScene?

    var body: some View {
        let products = model.matchingProducts
        HStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    PriceFilter(model: model, histogramHeight: 90)
                    Divider()
                    TimeFilter(model: model)
                    Divider()
                    AgeFilter(model: model)
                    Divider()
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Click a thumb, then use ← and → (Option for bigger steps, Tab for the other thumb).", systemImage: "keyboard")
                        DemoDataNote()
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                .padding(24)
            }
            .frame(width: 420)
            .background(.background.secondary)

            Divider()

            Table(products) {
                TableColumn("Product") { product in
                    Label {
                        Text(product.name)
                    } icon: {
                        Image(systemName: product.symbol).foregroundStyle(.tint)
                    }
                }
                TableColumn("Category", value: \.category)
                    .width(min: 90, ideal: 110)
                TableColumn("Price") { product in
                    Text(product.price.formatted(.currency(code: "USD")))
                        .monospacedDigit()
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .width(min: 80, ideal: 90)
            }
        }
        .navigationTitle("Ranges")
        .navigationSubtitle("\(products.count) of \(DemoCatalog.products.count) demo products")
        .toolbar {
            ToolbarItem {
                Button {
                    model.reset()
                } label: {
                    Label("Reset Filters", systemImage: "arrow.counterclockwise")
                }
                .help("Reset every filter to its full range")
            }
        }
        .signalsScreenshotReady(scene)
    }
}
