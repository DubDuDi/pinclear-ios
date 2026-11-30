import UIKit

/// Native Liquid-Glass-Leiste am unteren Rand.
///
/// Die Einträge werden von `native.js` aus Pinterests eigener Leiste gelesen (Label, Pfad,
/// Auswahl) und hier als schwebende Glas-Kapsel dargestellt. Ein Tap wird an den
/// Controller gemeldet, der ihn per JavaScript auf das Original-Element weiterreicht.
/// Ab iOS 26 ist die Kapsel ein echtes `UIGlassEffect`, davor ein Blur-Material.
@MainActor final class NativeBottomBar: UIView {
    struct Item: Equatable {
        let label: String
        let href: String
        let selected: Bool
        var imageURL: String = ""
    }

    private struct SymbolRule {
        let keys: [String]
        let symbol: String
    }

    static let barHeight: CGFloat = 64
    static let compactHeight: CGFloat = 46
    private static let compactButtonWidth: CGFloat = 52

    var onSelect: ((Int) -> Void)?

    /// Kompakte Darstellung (beim Runterscrollen): nur Symbole, flacher und schmaler.
    private(set) var isCompact = false
    private var heightConstraint: NSLayoutConstraint!
    private var compactWidthConstraint: NSLayoutConstraint!
    private var transitionToken = 0

    private let surface: UIVisualEffectView = LiquidGlass.makeSurface(shape: .capsule, interactive: true)
    private let stack = UIStackView()
    private var items: [Item] = []
    private var buttons: [UIButton] = []
    private var avatars: [String: UIImage] = [:]
    private var avatarLoads: Set<String> = []

    private static let symbolRules: [SymbolRule] = [
        SymbolRule(keys: ["notification", "benachricht", "neuigkeit", "updates", "alert"], symbol: "bell"),
        SymbolRule(keys: ["message", "inbox", "nachricht", "chat"], symbol: "bubble.left"),
        SymbolRule(keys: ["create", "erstellen", "pin-builder", "pin-creation", "builder", "créer", "crear"], symbol: "plus.circle"),
        SymbolRule(keys: ["search", "suche", "explor", "entdecken", "recherche", "buscar", "cerca"], symbol: "magnifyingglass"),
        SymbolRule(keys: ["home", "startseite", "accueil", "inicio"], symbol: "house"),
        SymbolRule(keys: ["saved", "profile", "profil", "account", "gespeichert", "pinnwand", "boards", "/me"], symbol: "person.crop.circle")
    ]

    override init(frame: CGRect) {
        super.init(frame: frame)
        configure()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is unavailable") }

    private func configure() {
        isHidden = true
        alpha = 0
        translatesAutoresizingMaskIntoConstraints = false
        heightConstraint = heightAnchor.constraint(equalToConstant: NativeBottomBar.barHeight)
        // Nur im Compact-Modus aktiv; Priorität über der bevorzugten Breite des Controllers (750),
        // unter dessen harter Obergrenze.
        compactWidthConstraint = widthAnchor.constraint(equalToConstant: 240)
        compactWidthConstraint.priority = UILayoutPriority(800)
        heightConstraint.isActive = true
        if !LiquidGlass.isAvailable {
            layer.shadowColor = UIColor.black.cgColor
            layer.shadowOpacity = 0.16
            layer.shadowRadius = 14
            layer.shadowOffset = CGSize(width: 0, height: 6)
        }
        surface.translatesAutoresizingMaskIntoConstraints = false
        addSubview(surface)
        stack.axis = .horizontal
        stack.distribution = .fillEqually
        stack.alignment = .fill
        stack.spacing = 2
        stack.translatesAutoresizingMaskIntoConstraints = false
        surface.contentView.addSubview(stack)
        NSLayoutConstraint.activate([
            surface.topAnchor.constraint(equalTo: topAnchor),
            surface.bottomAnchor.constraint(equalTo: bottomAnchor),
            surface.leadingAnchor.constraint(equalTo: leadingAnchor),
            surface.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.topAnchor.constraint(equalTo: surface.contentView.topAnchor, constant: 6),
            stack.bottomAnchor.constraint(equalTo: surface.contentView.bottomAnchor, constant: -6),
            stack.leadingAnchor.constraint(equalTo: surface.contentView.leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: surface.contentView.trailingAnchor, constant: -8)
        ])
    }

    // MARK: - Aktualisierung

    func update(_ newItems: [Item]) {
        if newItems.count < 3 {
            setVisible(false)
            return
        }
        if sameStructure(newItems, items) && buttons.count == newItems.count {
            items = newItems
        } else {
            items = newItems
            rebuildButtons()
        }
        compactWidthConstraint.constant = CGFloat(newItems.count) * NativeBottomBar.compactButtonWidth + 16
        refreshAppearance()
        setVisible(true)
        loadAvatars()
    }

    /// Wechselt zwischen großer (Symbol + Beschriftung) und kompakter Leiste (nur Symbole).
    ///
    /// Zweiphasig, damit nichts "verschmiert": Erst blendet der Inhalt aus, dann ändern sich
    /// Größe und Beschriftungen unsichtbar mit einer Feder-Animation der Glas-Kapsel, danach blendet
    /// der Inhalt wieder ein. So sieht man nie Buttons, die während der Breitenänderung umsortiert werden.
    func setCompact(_ compact: Bool, animated: Bool = true) {
        guard compact != isCompact else { return }
        isCompact = compact
        transitionToken &+= 1
        let token = transitionToken
        let applyState = { [self] in
            heightConstraint.constant = compact ? NativeBottomBar.compactHeight : NativeBottomBar.barHeight
            compactWidthConstraint.isActive = compact
            refreshAppearance()
        }
        guard animated, !UIAccessibility.isReduceMotionEnabled, window != nil else {
            applyState()
            stack.alpha = 1
            superview?.layoutIfNeeded()
            return
        }
        UIView.animate(withDuration: 0.09, delay: 0, options: [.curveEaseIn, .beginFromCurrentState, .allowUserInteraction]) {
            self.stack.alpha = 0
        } completion: { [weak self] _ in
            guard let self, token == self.transitionToken else { return }
            applyState()
            UIView.animate(withDuration: 0.34, delay: 0, usingSpringWithDamping: 0.88, initialSpringVelocity: 0,
                           options: [.allowUserInteraction, .beginFromCurrentState]) {
                self.superview?.layoutIfNeeded()
            }
            UIView.animate(withDuration: 0.16, delay: 0.18, options: [.curveEaseOut, .allowUserInteraction]) {
                self.stack.alpha = 1
            }
        }
    }

    private func sameStructure(_ lhs: [Item], _ rhs: [Item]) -> Bool {
        if lhs.count != rhs.count { return false }
        for index in 0..<lhs.count {
            if lhs[index].label != rhs[index].label || lhs[index].href != rhs[index].href { return false }
        }
        return true
    }

    private func rebuildButtons() {
        for button in buttons {
            stack.removeArrangedSubview(button)
            button.removeFromSuperview()
        }
        buttons = []
        for index in 0..<items.count {
            let button = UIButton(type: .system)
            button.tag = index
            button.addTarget(self, action: #selector(tapped(_:)), for: .touchUpInside)
            stack.addArrangedSubview(button)
            buttons.append(button)
        }
    }

    private func refreshAppearance() {
        let count = items.count
        let compact = isCompact
        for index in 0..<buttons.count {
            let item = items[index]
            let button = buttons[index]
            let symbol = NativeBottomBar.symbolName(for: item, index: index, count: count)
            var configuration = UIButton.Configuration.plain()
            if let avatar = avatars[item.imageURL], !item.imageURL.isEmpty {
                let ring: UIColor? = item.selected ? LiquidGlass.accent : nil
                configuration.image = NativeBottomBar.circularAvatar(avatar, diameter: compact ? 22 : 26, ring: ring).withRenderingMode(.alwaysOriginal)
            } else if item.selected, let filled = UIImage(systemName: symbol + ".fill") {
                configuration.image = filled
            } else {
                configuration.image = UIImage(systemName: symbol)
            }
            configuration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: compact ? 18 : 20, weight: .semibold)
            configuration.imagePlacement = .top
            configuration.imagePadding = compact ? 0 : 3
            configuration.title = (item.label.isEmpty || compact) ? nil : item.label
            configuration.titleLineBreakMode = .byTruncatingTail
            configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
                var outgoing = incoming
                outgoing.font = UIFont.systemFont(ofSize: 10, weight: .semibold)
                return outgoing
            }
            configuration.baseForegroundColor = item.selected ? LiquidGlass.accent : UIColor.secondaryLabel
            configuration.contentInsets = compact
                ? NSDirectionalEdgeInsets(top: 4, leading: 2, bottom: 4, trailing: 2)
                : NSDirectionalEdgeInsets(top: 6, leading: 2, bottom: 6, trailing: 2)
            configuration.background.backgroundColor = item.selected ? UIColor.label.withAlphaComponent(0.10) : UIColor.clear
            configuration.background.cornerRadius = compact ? 17 : 26
            button.configuration = configuration
            button.accessibilityLabel = item.label.isEmpty ? nil : item.label
            if item.selected {
                button.accessibilityTraits.insert(.selected)
            } else {
                button.accessibilityTraits.remove(.selected)
            }
        }
    }

    private func setVisible(_ visible: Bool) {
        if visible {
            isHidden = false
            UIView.animate(withDuration: 0.2) { [weak self] in
                guard let self else { return }
                self.alpha = 1
            }
        } else {
            UIView.animate(withDuration: 0.15, animations: { [weak self] in
                guard let self else { return }
                self.alpha = 0
            }, completion: { [weak self] _ in
                guard let self, self.alpha == 0 else { return }
                self.isHidden = true
            })
        }
    }

    @objc private func tapped(_ sender: UIButton) {
        let index = sender.tag
        guard index >= 0, index < items.count else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        onSelect?(index)
    }

    // MARK: - Profilbild

    private func loadAvatars() {
        for item in items where !item.imageURL.isEmpty {
            let key = item.imageURL
            if avatars[key] != nil || avatarLoads.contains(key) { continue }
            guard let url = URL(string: key), let host = NavigationPolicy.secureHost(url),
                  host == "pinimg.com" || host.hasSuffix(".pinimg.com") else { continue }
            avatarLoads.insert(key)
            Task { [weak self] in
                let image = await NativeBottomBar.fetchAvatar(url)
                guard let self else { return }
                self.avatarLoads.remove(key)
                guard let image else { return }
                self.avatars[key] = image
                self.refreshAppearance()
            }
        }
    }

    private nonisolated static func fetchAvatar(_ url: URL) async -> UIImage? {
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        let session = URLSession(configuration: .ephemeral)
        defer { session.finishTasksAndInvalidate() }
        guard let (data, response) = try? await session.data(for: request),
              let http = response as? HTTPURLResponse, http.statusCode == 200,
              data.count < 2_000_000 else { return nil }
        return UIImage(data: data)
    }

    private static func circularAvatar(_ image: UIImage, diameter: CGFloat, ring: UIColor?) -> UIImage {
        let size = CGSize(width: diameter, height: diameter)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            let bounds = CGRect(origin: .zero, size: size)
            let photoRect = bounds.insetBy(dx: 2, dy: 2)
            let scale = max(photoRect.width / image.size.width, photoRect.height / image.size.height)
            let width = image.size.width * scale
            let height = image.size.height * scale
            let fillRect = CGRect(x: photoRect.midX - width / 2, y: photoRect.midY - height / 2, width: width, height: height)
            let cg = context.cgContext
            cg.saveGState()
            UIBezierPath(ovalIn: photoRect).addClip()
            image.draw(in: fillRect)
            cg.restoreGState()
            if let ring {
                ring.setStroke()
                let path = UIBezierPath(ovalIn: bounds.insetBy(dx: 1, dy: 1))
                path.lineWidth = 2
                path.stroke()
            }
        }
    }

    // MARK: - Symbole

    private static func symbolName(for item: Item, index: Int, count: Int) -> String {
        let path = item.href.lowercased()
        if path == "/" || (path.isEmpty && index == 0) { return "house" }
        let haystack = (item.label + " " + path).lowercased()
        for rule in symbolRules {
            for key in rule.keys where haystack.contains(key) {
                return rule.symbol
            }
        }
        if count == 5 {
            let fallback: [String] = ["house", "magnifyingglass", "plus.circle", "bell", "person.crop.circle"]
            return fallback[index]
        }
        if count == 3 {
            let fallback: [String] = ["house", "magnifyingglass", "person.crop.circle"]
            return fallback[index]
        }
        if count == 4 {
            let fallback: [String] = ["house", "magnifyingglass", "bell", "person.crop.circle"]
            return fallback[index]
        }
        return index == 0 ? "house" : "circle"
    }
}
