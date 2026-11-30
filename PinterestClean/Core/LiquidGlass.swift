import UIKit

/// Zentrale Stelle für Liquid Glass.
///
/// Ab iOS 26 werden echte Glas-Materialien (`UIGlassEffect`, `UIButton.Configuration.glass()`)
/// verwendet. Auf iOS 17–25 (Deployment Target) fällt alles auf Blur-Material bzw.
/// normale Button-Konfigurationen zurück, damit die App weiterhin läuft.
enum LiquidGlass {
    /// Pinterest-Rot, wie es bisher schon für den "Try again"-Button genutzt wurde.
    static let accent = UIColor(red: 0.78, green: 0.09, blue: 0.18, alpha: 1)

    static var isAvailable: Bool {
        if #available(iOS 26.0, *) { return true }
        return false
    }

    // MARK: - Flächen (Panels, Karten, Kapseln)

    enum Shape {
        case capsule
        case rounded(CGFloat)
    }

    /// Liefert eine Glas-Fläche. Inhalte gehören in `contentView`.
    /// - Wichtig: Bei echtem Glas keine `cornerRadius`/`clipsToBounds` setzen,
    ///   das würde den Glas-Effekt zerstören. Die Form läuft über `cornerConfiguration`.
    static func makeSurface(shape: Shape, interactive: Bool = false, tint: UIColor? = nil) -> UIVisualEffectView {
        if #available(iOS 26.0, *) {
            let glass = UIGlassEffect(style: .regular)
            glass.isInteractive = interactive
            if let tint { glass.tintColor = tint }
            let view = UIVisualEffectView(effect: glass)
            switch shape {
            case .capsule: view.cornerConfiguration = .capsule()
            case .rounded(let radius): view.cornerConfiguration = .uniformCorners(radius: .fixed(radius))
            }
            return view
        } else {
            let view = UIVisualEffectView(effect: UIBlurEffect(style: .systemThinMaterial))
            view.clipsToBounds = true
            switch shape {
            case .capsule:
                // Sehr großer Radius ergibt bei clipsToBounds eine Kapselform.
                view.layer.cornerRadius = 999
            case .rounded(let radius):
                view.layer.cornerRadius = radius
            }
            view.layer.cornerCurve = .continuous
            return view
        }
    }

    // MARK: - Buttons

    /// Wendet Liquid Glass auf einen Button an.
    /// - Parameters:
    ///   - prominent: `true` für Hauptaktionen (eingefärbtes Glas), sonst klares Standard-Glas.
    ///   - tint: Optionale Einfärbung (z. B. `LiquidGlass.accent`).
    static func style(_ button: UIButton, title: String, systemImage: String? = nil,
                      prominent: Bool = false, tint: UIColor? = nil) {
        var config: UIButton.Configuration
        if #available(iOS 26.0, *) {
            config = prominent ? .prominentGlass() : .glass()
        } else {
            config = prominent ? .filled() : .tinted()
            config.cornerStyle = .capsule
        }
        config.title = title
        if let systemImage { config.image = UIImage(systemName: systemImage); config.imagePadding = 6 }
        config.buttonSize = .large
        config.contentInsets = NSDirectionalEdgeInsets(top: 10, leading: 20, bottom: 10, trailing: 20)
        if let tint {
            config.baseBackgroundColor = tint
            if !prominent { config.baseForegroundColor = tint }
        }
        if prominent { config.baseForegroundColor = .white }
        button.configuration = config
        button.configurationUpdateHandler = nil
    }
}
