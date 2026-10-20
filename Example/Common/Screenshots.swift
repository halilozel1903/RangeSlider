import Foundation
import SwiftUI

/// Scenes used by CI to capture the README screenshots. Launch with `-screenshot <scene>`; normal launches are
/// unaffected.
///
/// RangeSlider is a UI library, so the scenes show its sliders over the example app's bundled demo data: a generated
/// demo product catalog (iPhone and Mac) and a generated demo workout (Apple Watch). Both are labeled as demo data on
/// screen. Every scene starts from fixed slider values, so the captures are the same on every run.
enum ScreenshotScene: String {
    /// iPhone: the filter sheet with the price, time of day and age sliders.
    case filters
    /// iPhone: the price filter with a large histogram of the demo catalog and the matching products.
    case histogram
    /// Mac: the window with the filters next to the matching products.
    case window
    /// Apple Watch: the heart-rate zone picker, with the Digital Crown on the upper thumb.
    case crown

    /// The scene this launch asked for. A `mac-`, `iphone-` or `watch-` prefix is accepted too.
    static var current: ScreenshotScene? {
        guard var name = argument(after: "-screenshot") else { return nil }
        for prefix in ["mac-", "iphone-", "watch-"] where name.hasPrefix(prefix) {
            name.removeFirst(prefix.count)
        }
        return ScreenshotScene(rawValue: name)
    }

    /// Where the ready marker goes: `-screenshot-marker <path>` (the Mac script passes one), or
    /// `tmp/screenshot-ready` in the app's container (what the iPhone and Apple Watch script watches).
    static var markerURL: URL {
        if let path = argument(after: "-screenshot-marker") {
            return URL(fileURLWithPath: path)
        }
        return URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("screenshot-ready")
    }

    /// Mac only: `-render-screenshot <file>` asks the app to draw its window into a PNG itself once ready, the
    /// fallback when `screencapture` cannot capture the window.
    static var renderPath: String? {
        argument(after: "-render-screenshot")
    }

    private static func argument(after flag: String) -> String? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: flag), arguments.indices.contains(index + 1) else {
            return nil
        }
        return arguments[index + 1]
    }
}

extension View {
    /// Tells the screenshot scripts that the scene is on screen by writing the ready marker once `isReady` is true
    /// and the first frames have settled. Nothing animates in a screenshot scene, so the frame is final by then.
    func signalsScreenshotReady(_ scene: ScreenshotScene?, when isReady: Bool = true) -> some View {
        task(id: isReady) {
            guard let scene, isReady else { return }
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            do {
                try scene.rawValue.write(to: ScreenshotScene.markerURL, atomically: true, encoding: .utf8)
                print("Screenshot scene \(scene.rawValue) is ready")
            } catch {
                print("Could not write the screenshot marker: \(error)")
                return
            }
            #if os(macOS)
            await MainActor.run {
                ScreenshotWindowCoordinator.shared.sceneIsReady()
            }
            #endif
        }
    }
}
