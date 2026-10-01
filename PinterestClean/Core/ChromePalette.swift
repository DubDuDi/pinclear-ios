import Foundation

struct ChromeColor: Equatable {
    let red: Double
    let green: Double
    let blue: Double
    init?(_ components: [Double]) {
        guard components.count == 3, components.allSatisfy({ $0.isFinite && (0...255).contains($0) }) else { return nil }
        red = components[0] / 255; green = components[1] / 255; blue = components[2] / 255
    }
    var usesLightContent: Bool {
        func linear(_ value: Double) -> Double { value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue) < 0.179
    }
}
struct ChromePalette: Equatable {
    let top: ChromeColor
    let bottom: ChromeColor
    init?(_ body: Any) {
        guard let dictionary = body as? [String: Any],
              let top = dictionary["top"] as? [Double], let bottom = dictionary["bottom"] as? [Double],
              let topColor = ChromeColor(top), let bottomColor = ChromeColor(bottom) else { return nil }
        self.top = topColor; self.bottom = bottomColor
    }
}
