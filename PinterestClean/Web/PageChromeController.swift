import UIKit
import WebKit

@MainActor final class PageChromeController: NSObject, WKScriptMessageHandler {
    let topArea = UIView()
    let bottomArea = UIView()
    private(set) var statusBarStyle: UIStatusBarStyle = .default
    private var palette: ChromePalette?
    private var pendingPalette: ChromePalette?
    private weak var hostView: UIView?
    private weak var webView: WKWebView?
    private var contentVisible = true
    private var persistenceTask: Task<Void, Never>?
    var onAppearanceChange: (() -> Void)?
    var onThemeChange: ((ChromePalette) -> Void)?
    var onContentReady: (() -> Void)?
    private var readinessGate = DocumentReadinessGate()
    var minimumContentGeneration: Int {
        get { readinessGate.contentGeneration }
        set { readinessGate.requireContentGeneration(newValue) }
    }
    var canUpdateActiveDocument: Bool { readinessGate.canUpdateActiveDocument }
    func beginDocumentNavigation() -> Int { readinessGate.beginNavigation() }
    func commitDocumentNavigation(_ navigation: Int) -> Bool { readinessGate.commit(navigation) }
    func bindDocument(_ documentID: String, navigation: Int) -> Bool {
        readinessGate.bind(documentID: documentID, navigation: navigation)
    }
    func finishDocumentNavigation(_ navigation: Int) {
        readinessGate.finish(navigation)
        if readinessGate.canReveal { onContentReady?() }
    }

    init(in view: UIView) {
        super.init()
        hostView = view
        palette = PinterestThemeStore.load()
        for area in [topArea, bottomArea] {
            area.isUserInteractionEnabled = false
            area.backgroundColor = .systemBackground
            area.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(area)
        }
        NSLayoutConstraint.activate([
            topArea.topAnchor.constraint(equalTo: view.topAnchor),
            topArea.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            topArea.leadingAnchor.constraint(equalTo: view.leadingAnchor), topArea.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bottomArea.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            bottomArea.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            bottomArea.leadingAnchor.constraint(equalTo: view.leadingAnchor), bottomArea.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
        // Der untere Streifen wird nicht mehr eingefärbt: der WebView reicht bis zum
        // Bildschirmrand, Pins sollen auch unter dem Home-Indikator erscheinen.
        bottomArea.isHidden = true
        // Oben läuft der WebView bis zum Rand; hinter der Dynamic Island liegt der Blur-Scrim
        // (StatusBarScrim) statt einer deckenden Fläche, damit Pins dort durchscheinen.
        topArea.isHidden = true
        if let palette { paint(palette) }
    }
    func attach(to webView: WKWebView) {
        self.webView = webView
        if let palette { paint(palette) }
        webView.configuration.userContentController.add(self, contentWorld: .world(name: "PinterestCleanPresentation"), name: "pageChrome")
    }
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        let origin = message.frameInfo.securityOrigin
        guard message.frameInfo.isMainFrame, origin.protocol == "https",
              origin.port == 0 || origin.port == 443, NavigationPolicy.isPinterestHost(origin.host),
              let palette = ChromePalette(message.body),
              let body = message.body as? [String: Any],
              let documentID = body["documentID"] as? String, let generation = body["generation"] as? Int,
              readinessGate.accepts(documentID: documentID, generation: generation),
              !isStale(message) else { return }
        apply(palette)
        readinessGate.receive(ready: body["ready"] as? Bool == true, documentID: documentID, generation: generation)
        if readinessGate.canReveal { onContentReady?() }
    }
    func apply(_ next: ChromePalette) {
        guard contentVisible else { pendingPalette = next; return }
        guard next != palette else { return }
        palette = next
        paint(next)
        schedulePersistence(for: next)
    }
    func setContentVisible(_ visible: Bool) {
        guard visible != contentVisible else { return }
        contentVisible = visible
        persistenceTask?.cancel()
        if visible {
            if let pendingPalette {
                palette = pendingPalette
                self.pendingPalette = nil
            }
            if let palette {
                paint(palette)
                schedulePersistence(for: palette)
            }
        } else {
            pendingPalette = nil
            if let palette { paint(palette) }
        }
    }
    func persistCurrentTheme() {
        persistenceTask?.cancel()
        guard let palette else { return }
        PinterestThemeStore.save(palette)
    }
    private func schedulePersistence(for next: ChromePalette) {
        persistenceTask?.cancel()
        persistenceTask = Task { @MainActor [weak self] in
            do { try await Task.sleep(nanoseconds: 400_000_000) }
            catch { return }
            guard let self, self.contentVisible, self.palette == next else { return }
            PinterestThemeStore.save(next)
        }
    }
    private func paint(_ next: ChromePalette) {
        let top = next.page
        let bottom = contentVisible ? next.bottom : next.page
        let previousStatusBarStyle = statusBarStyle
        statusBarStyle = next.page.usesLightContent ? .lightContent : .darkContent
        func colour(_ value: ChromeColor) -> UIColor {
            UIColor(red: value.red, green: value.green, blue: value.blue, alpha: 1)
        }
        UIView.performWithoutAnimation {
            topArea.layer.removeAnimation(forKey: "pageChromeTint")
            bottomArea.layer.removeAnimation(forKey: "pageChromeTint")
            topArea.backgroundColor = colour(top)
            bottomArea.backgroundColor = colour(bottom)
            let background = colour(next.page)
            hostView?.backgroundColor = background
            hostView?.window?.backgroundColor = background
            hostView?.overrideUserInterfaceStyle = next.page.usesLightContent ? .dark : .light
            hostView?.window?.overrideUserInterfaceStyle = next.page.usesLightContent ? .dark : .light
            webView?.backgroundColor = background
            webView?.scrollView.backgroundColor = background
            webView?.underPageBackgroundColor = background
            onThemeChange?(next)
            if previousStatusBarStyle != statusBarStyle { onAppearanceChange?() }
        }
    }
    private func isStale(_ message: WKScriptMessage) -> Bool {
        guard let current = webView?.url, let frame = message.frameInfo.request.url else { return false }
        if frame.scheme != current.scheme || frame.host != current.host { return true }
        if let body = message.body as? [String: Any], let reported = body["url"] as? String,
           let document = URL(string: reported) {
            return document.scheme != current.scheme || document.host != current.host ||
                   document.path != current.path || document.query != current.query
        }
        // A same-document route can change the frame URL without a new page.
        // During a hard navigation, a message from the prior frame is stale.
        return webView?.isLoading == true && (frame.path != current.path || frame.query != current.query)
    }
}
