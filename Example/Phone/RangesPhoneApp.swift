import RangeSlider
import SwiftUI

/// The RangeSlider demo for iPhone: a filter sheet for a generated demo catalog, and a price screen with a large
/// histogram and the matching demo products.
@main
struct RangesPhoneApp: App {
    @State private var model = FilterModel()

    var body: some Scene {
        WindowGroup {
            PhoneRootView(model: model, scene: ScreenshotScene.current)
                .tint(.indigo)
        }
    }
}

enum PhoneTab: Hashable {
    case filters
    case prices
}

struct PhoneRootView: View {
    let model: FilterModel
    let scene: ScreenshotScene?

    @State private var tab: PhoneTab

    init(model: FilterModel, scene: ScreenshotScene?) {
        self.model = model
        self.scene = scene
        _tab = State(initialValue: scene == .histogram ? .prices : .filters)
    }

    var body: some View {
        TabView(selection: $tab) {
            FiltersScreen(model: model) { tab = .prices }
                .tabItem { Label("Filters", systemImage: "slider.horizontal.3") }
                .tag(PhoneTab.filters)
            PricesScreen(model: model)
                .tabItem { Label("Prices", systemImage: "chart.bar") }
                .tag(PhoneTab.prices)
        }
        .preferredColorScheme(scene == .histogram ? .dark : (scene == nil ? nil : .light))
        .signalsScreenshotReady(scene)
    }
}

/// Inline titles with a visible bar: iOS 26 can drop a large title while a scroll view settles under it.
private struct InlineNavigation: ViewModifier {
    let title: String

    func body(content: Content) -> some View {
        content
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.visible, for: .navigationBar)
    }
}

extension View {
    func inlineNavigation(_ title: String) -> some View {
        modifier(InlineNavigation(title: title))
    }
}

/// A rounded card on the grouped background.
struct FilterCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

// MARK: - Filters

struct FiltersScreen: View {
    @Bindable var model: FilterModel
    let showResults: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    FilterCard { PriceFilter(model: model) }
                    FilterCard { TimeFilter(model: model) }
                    FilterCard { AgeFilter(model: model) }
                    DemoDataNote()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 4)
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .safeAreaInset(edge: .bottom) {
                Button(action: showResults) {
                    Text("Show \(model.matchingProducts.count) Products")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
            }
            .inlineNavigation("Filters")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Reset") { model.reset() }
                }
            }
        }
    }
}

// MARK: - Prices

struct PricesScreen: View {
    @Bindable var model: FilterModel

    var body: some View {
        let products = model.matchingProducts
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        PriceFilter(model: model, histogramHeight: 140)
                        DemoDataNote()
                    }
                    .padding(.vertical, 6)
                }
                Section("\(products.count) matching demo products") {
                    ForEach(products.prefix(40)) { product in
                        ProductRow(product: product)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .inlineNavigation("Prices")
        }
    }
}
