import UIKit
import WebKit

@MainActor final class PinterestController: UIViewController, WKNavigationDelegate, WKUIDelegate, UIAdaptivePresentationControllerDelegate, WKScriptMessageHandler, WKDownloadDelegate, UIGestureRecognizerDelegate {
    private let startupTime = ProcessInfo.processInfo.systemUptime
    private let filters = FilterStore()
    private let store = WKWebsiteDataStore(forIdentifier: UUID(uuidString: "2B3A1AA9-4F39-4C3B-9DD9-A76D2377F28E")!)
    private var webView: WKWebView!
    private var auth: OAuthController?
    private var authNavigation: UINavigationController?
    private let spinner = UIActivityIndicatorView(style: .large)
    private let loadingOverlay = UIView()
    private let bottomBar = NativeBottomBar()
    private let statusScrim = StatusBarScrim()
    private var scrollObservation: NSKeyValueObservation?
    private var lastScrollY: CGFloat = 0
    private var scrollTravel: CGFloat = 0
    private var appliedTopInset: CGFloat = 0
    private var lastTopShift = -1
    private let splashMark = UIImageView(image: UIImage(named: "PinterestMark"))
    private lazy var splashAnimationSpec: LaunchAnimationSpec? = {
        guard let url = Bundle.main.url(forResource: "launch_screen_animation", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? LaunchAnimationSpec(data: data)
    }()
    private let loadingLabel = UILabel()
    private let loadingRetry = UIButton(type: .system)
    private let navigationProgress = UIProgressView(progressViewStyle: .bar)
    private var progressObservation: NSKeyValueObservation?
    private var slowLoadTask: Task<Void, Never>?
    private var progressFinishTask: Task<Void, Never>?
    private var loadGeneration = 0
    private var pageHasContent = false
    private var pageFinished = false
    private var presentationReady = false
    private var presentationGeneration = 0
    private var presentationNavigation: WKNavigation?
    private var presentationNavigationEpoch = 0
    private var presentationScript: WKUserScript?
    private var recoveringRenderer = false
    private var filtersPrepared = false
    private var filterRefreshStarted = false
    #if DEBUG
    private var launchMetrics: [String: Double] = [:]
    #endif
    private let recovery = UIStackView()
    private let errorLabel = UILabel()
    private var chrome: PageChromeController!
    private var settingsAccess: ThreeFingerSettingsAccess?
    private var settingsAnchor = CGPoint.zero
    private var liveFeedDumpAttempts = 0
    #if DEBUG
    private var imageVisibilityProbeStarted = false
    #endif
    private var imageDownloads: [ObjectIdentifier: URL] = [:]
    private var activeImageDownload: WKDownload?
    private var startingImageDownload = false
    private var downloadPanel: UIView?
    private var readinessWatchdog: Task<Void, Never>?
    private let downloadProgress = UIProgressView(progressViewStyle: .default)
    private struct FilterDebugSnapshot: Decodable {
        let enabled: Bool
        let host: String
        let cosmeticRules: Int
        let textRules: Int
        let cosmeticMatches: Int
        let textMatches: Int
        let hiddenMatches: Int

        var message: String {
            let state = enabled ? "On" : "Off"
            return """
            Filtering: \(state)
            Host: \(host)

            Configured rules
            • Cosmetic: \(cosmeticRules)
            • Text matchers: \(textRules)

            Current document
            • Cosmetic matches: \(cosmeticMatches)
            • Text matches: \(textMatches)
            • Hidden elements: \(hiddenMatches)
            """
        }
    }
    override var preferredStatusBarStyle: UIStatusBarStyle { chrome?.statusBarStyle ?? .default }
    override var editingInteractionConfiguration: UIEditingInteractionConfiguration { .none }
    private var filtersEnabled: Bool {
        get { UserDefaults.standard.object(forKey: "filtersEnabled") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "filtersEnabled") }
    }
    private var initialPinterestURL: URL {
        #if DEBUG
        if let index = CommandLine.arguments.firstIndex(of: "-PinterestStartURL"),
           CommandLine.arguments.indices.contains(index + 1),
           let url = URL(string: CommandLine.arguments[index + 1]), NavigationPolicy.isPinterestContent(url) {
            return url
        }
        #endif
        return URL(string: UserDefaults.standard.bool(forKey: "hasLoadedPinterestContent") ? "https://ru.pinterest.com/" : "https://ru.pinterest.com/login/")!
    }
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        if let palette = PinterestThemeStore.load() { applyPageTheme(palette) }
        buildWebView()
        configureLoading()
        beginPageLoading()
        filters.onChange = { [weak self] in self?.installProtection() }
        webView.load(URLRequest(url: initialPinterestURL))
        recordLaunchMetric("webRequestSeconds")
        Task { [weak self] in
            guard let self else { return }
            await filters.prepare()
            filtersPrepared = true
            presentationReady = false
            installProtection()
            recordLaunchMetric("filtersPreparedSeconds")
            refreshFiltersAfterPageReady()
        }
    }
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        recordLaunchMetric("nativeVisibleSeconds")
    }
    private func recordLaunchMetric(_ key: String) {
        #if DEBUG
        guard CommandLine.arguments.contains("-PinterestLaunchMetrics"), launchMetrics[key] == nil else { return }
        launchMetrics[key] = ProcessInfo.processInfo.systemUptime - startupTime
        let file = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("PinterestClean/launch-metrics.json")
        if let data = try? JSONSerialization.data(withJSONObject: launchMetrics, options: [.sortedKeys]) {
            try? data.write(to: file, options: .atomic)
        }
        #endif
    }
    private func refreshFiltersAfterPageReady() {
        guard filtersPrepared, pageFinished, pageHasContent, !filterRefreshStarted else { return }
        filterRefreshStarted = true
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            guard let self else { return }
            guard !webView.isLoading else { filterRefreshStarted = false; return }
            await filters.update()
        }
    }
    private func configureLoading() {
        loadingOverlay.backgroundColor = view.backgroundColor
        loadingOverlay.translatesAutoresizingMaskIntoConstraints = false
        loadingLabel.text = "Opening Pinterest…"
        loadingLabel.font = .preferredFont(forTextStyle: .body)
        loadingLabel.adjustsFontForContentSizeCategory = true
        loadingLabel.textColor = .secondaryLabel
        loadingLabel.textAlignment = .center
        loadingLabel.numberOfLines = 0
        loadingLabel.isHidden = true
        LiquidGlass.style(loadingRetry, title: "Try again")
        loadingRetry.addTarget(self, action: #selector(reload), for: .touchUpInside)
        loadingRetry.isHidden = true
        let stack = UIStackView(arrangedSubviews: [spinner, loadingLabel, loadingRetry])
        stack.axis = .vertical
        stack.spacing = 16
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        splashMark.contentMode = .scaleAspectFit
        splashMark.translatesAutoresizingMaskIntoConstraints = false
        splashMark.accessibilityLabel = "Pinterest"
        loadingOverlay.addSubview(splashMark)
        loadingOverlay.addSubview(stack)
        view.addSubview(loadingOverlay)
        navigationProgress.translatesAutoresizingMaskIntoConstraints = false
        navigationProgress.tintColor = UIColor(red: 0.9, green: 0, blue: 0.14, alpha: 1)
        navigationProgress.accessibilityLabel = "Pinterest loading progress"
        view.addSubview(navigationProgress)
        NSLayoutConstraint.activate([
            loadingOverlay.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            loadingOverlay.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            loadingOverlay.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            loadingOverlay.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            stack.centerXAnchor.constraint(equalTo: loadingOverlay.centerXAnchor),
            splashMark.centerXAnchor.constraint(equalTo: loadingOverlay.centerXAnchor),
            splashMark.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor),
            splashMark.widthAnchor.constraint(equalToConstant: splashAnimationSpec?.markWidth ?? 103),
            splashMark.heightAnchor.constraint(equalToConstant: splashAnimationSpec?.markHeight ?? 102),
            stack.topAnchor.constraint(equalTo: splashMark.bottomAnchor, constant: 24),
            stack.widthAnchor.constraint(lessThanOrEqualTo: loadingOverlay.widthAnchor, constant: -64),
            navigationProgress.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            navigationProgress.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            navigationProgress.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            navigationProgress.heightAnchor.constraint(equalToConstant: 2)
        ])
        progressObservation = webView.observe(\.estimatedProgress, options: [.new]) { [weak self] webView, _ in
            Task { @MainActor [weak self] in
                guard let self, !self.navigationProgress.isHidden else { return }
                let progress = max(self.navigationProgress.progress, Float(webView.estimatedProgress))
                self.navigationProgress.setProgress(progress, animated: !UIAccessibility.isReduceMotionEnabled)
            }
        }
        startSplashAnimation()
    }
    private func startSplashAnimation() {
        splashMark.layer.removeAnimation(forKey: "pinterest.launch.scale")
        splashMark.layer.transform = CATransform3DIdentity
        guard !UIAccessibility.isReduceMotionEnabled, let spec = splashAnimationSpec else { return }
        let animation = CAKeyframeAnimation(keyPath: "transform.scale")
        animation.values = spec.scaleValues + [spec.scaleValues.last ?? 1]
        animation.keyTimes = (spec.scaleKeyTimes + [1]).map(NSNumber.init(value:))
        animation.duration = spec.duration
        animation.repeatCount = .infinity
        animation.calculationMode = .linear
        animation.timingFunctions = spec.timingCurves.map {
            CAMediaTimingFunction(controlPoints: $0.x1, $0.y1, $0.x2, $0.y2)
        } + [CAMediaTimingFunction(name: .linear)]
        splashMark.layer.add(animation, forKey: "pinterest.launch.scale")
    }
    private func beginPageLoading(message: String = "Opening Pinterest…") {
        loadGeneration += 1
        progressFinishTask?.cancel()
        slowLoadTask?.cancel()
        recovery.isHidden = true
        loadingLabel.text = message
        loadingLabel.isHidden = true
        loadingRetry.isHidden = true
        loadingOverlay.isHidden = pageHasContent
        if pageHasContent {
            navigationProgress.isHidden = false
            navigationProgress.setProgress(0.05, animated: false)
        } else {
            navigationProgress.isHidden = true
            spinner.stopAnimating()
            startSplashAnimation()
        }
        slowLoadTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 12_000_000_000)
            guard !Task.isCancelled, let self, !self.pageHasContent else { return }
            self.loadingLabel.text = "Pinterest is taking longer than usual."
            self.loadingLabel.isHidden = false
            self.loadingRetry.isHidden = false
            self.spinner.startAnimating()
        }
    }
    private func finishPageLoading() {
        slowLoadTask?.cancel()
        spinner.stopAnimating()
        splashMark.layer.removeAnimation(forKey: "pinterest.launch.scale")
        splashMark.layer.transform = CATransform3DIdentity
        loadingLabel.isHidden = true
        loadingOverlay.isHidden = true
        navigationProgress.setProgress(1, animated: !UIAccessibility.isReduceMotionEnabled)
        let generation = loadGeneration
        progressFinishTask?.cancel()
        progressFinishTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 180_000_000)
            guard !Task.isCancelled, let self, self.loadGeneration == generation else { return }
            self.navigationProgress.isHidden = true
        }
    }
    private func applyPageTheme(_ palette: ChromePalette) {
        let page = palette.page
        let background = UIColor(red: page.red, green: page.green, blue: page.blue, alpha: 1)
        UIView.performWithoutAnimation {
            view.backgroundColor = background
            view.overrideUserInterfaceStyle = page.usesLightContent ? .dark : .light
            view.window?.backgroundColor = background
            view.window?.overrideUserInterfaceStyle = view.overrideUserInterfaceStyle
            loadingOverlay.backgroundColor = background
            loadingLabel.textColor = page.usesLightContent ? UIColor(white: 1, alpha: 0.7) : UIColor(white: 0, alpha: 0.65)
            spinner.color = loadingLabel.textColor
            webView?.backgroundColor = background
            webView?.underPageBackgroundColor = background
            webView?.scrollView.backgroundColor = background
        }
    }
    private func revealContentIfReady() {
        guard pageFinished, presentationReady, filtersPrepared, !pageHasContent else { return }
        UIView.performWithoutAnimation {
            chrome.setContentVisible(true)
            pageHasContent = true
            recoveringRenderer = false
            finishPageLoading()
            recovery.isHidden = true
        }
        recordLaunchMetric("firstPresentationReadySeconds")
        refreshFiltersAfterPageReady()
        #if DEBUG
        if CommandLine.arguments.contains("-PinterestVisibilityProbe") { runImageVisibilityProbe() }
        #endif
    }
    func persistCurrentTheme() { chrome?.persistCurrentTheme() }
    private func buildWebView() {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = store
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        webView = PinterestWebView(frame: .zero, configuration: config)
        config.userContentController.add(self, name: "filterDebug")
        config.userContentController.add(self, contentWorld: .world(name: "PinterestCleanPresentation"), name: "continueInBrowser")
        config.userContentController.add(self, contentWorld: .world(name: "PinterestCleanPresentation"), name: "bottomBar")
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsLinkPreview = false
        webView.isOpaque = false
        webView.backgroundColor = view.backgroundColor
        webView.underPageBackgroundColor = view.backgroundColor
        webView.scrollView.backgroundColor = view.backgroundColor
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.keyboardDismissMode = .interactive
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.translatesAutoresizingMaskIntoConstraints = false
        view.insertSubview(webView, at: 0)
        // Der WebView läuft oben UND unten bis zum Bildschirmrand: Pins sind hinter der Dynamic Island
        // (dort liegt ein Blur-Scrim) und hinter dem Home-Indikator sichtbar. Oben wird die Safe Area
        // als scrollView.contentInset gesetzt (siehe applyTopInset): WebKit legt fixierte Header damit
        // unterhalb der Dynamic Island, ohne dass JS irgendetwas verschieben muss. Unten meldet WebKit
        // die Safe Area per env(safe-area-inset-bottom) an die Seite (viewport-fit=cover, siehe native.js).
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: view.topAnchor),
            webView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
        chrome = PageChromeController(in: view)
        setUpStatusScrim()
        setUpBottomBar()
        observeScrolling()
        applyTopInset()
        chrome.onAppearanceChange = { [weak self] in self?.setNeedsStatusBarAppearanceUpdate() }
        chrome.onThemeChange = { [weak self] palette in self?.applyPageTheme(palette) }
        chrome.onContentReady = { [weak self] in
            self?.presentationReady = true
            self?.revealContentIfReady()
        }
        chrome.setContentVisible(false)
        chrome.attach(to: webView)
        installProtection()
        configureRecovery()
        settingsAccess = ThreeFingerSettingsAccess(in: view) { [weak self] point in
            self?.settingsAnchor = point
            self?.showSettings()
        }
        let imagePress = UILongPressGestureRecognizer(target: self, action: #selector(showImageActions(_:)))
        imagePress.minimumPressDuration = 0.55
        imagePress.cancelsTouchesInView = false
        imagePress.delegate = self
        webView.addGestureRecognizer(imagePress)
    }
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool { true }
    @objc private func showImageActions(_ recognizer: UILongPressGestureRecognizer) {
        guard recognizer.state == .began, presentedViewController == nil,
              webView.url.map(NavigationPolicy.isPinterest) == true,
              webView.bounds.width > 0, webView.bounds.height > 0 else { return }
        let point = recognizer.location(in: webView)
        let x = point.x / webView.bounds.width
        let y = point.y / webView.bounds.height
        let script = """
        (() => {
          const hit = document.elementFromPoint(\(x) * innerWidth, \(y) * innerHeight);
          const card = hit?.closest('[data-test-id="pin"], [data-test-id="pinWrapper"]');
          const image = hit?.closest('img') || card?.querySelector('img');
          if (!image) return null;
          const link = image.closest('a[href]') || card?.querySelector('a[href]');
          return { image: image.currentSrc || image.src, pin: link?.href || '' };
        })()
        """
        webView.evaluateJavaScript(script, in: nil, in: .world(name: "PinterestCleanPresentation")) { [weak self] result in
            guard let self, self.presentedViewController == nil,
                  case .success(let value) = result, let info = value as? [String: String],
                  let address = info["image"], let image = URL(string: address),
                  NavigationPolicy.isImageDownloadURL(image) else { return }
            let actions = UIAlertController(title: "Image", message: nil, preferredStyle: .actionSheet)
            actions.addAction(UIAlertAction(title: "Download image", style: .default) { [weak self] _ in self?.startImageDownload(image) })
            if let address = info["pin"], let pin = URL(string: address), NavigationPolicy.isPinterestContent(pin) {
                actions.addAction(UIAlertAction(title: "Share pin", style: .default) { [weak self] _ in
                    self?.presentShareItems([pin], anchor: point)
                })
            }
            actions.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            actions.popoverPresentationController?.sourceView = self.webView
            actions.popoverPresentationController?.sourceRect = CGRect(origin: point, size: CGSize(width: 1, height: 1))
            self.present(actions, animated: true)
        }
    }
    private func startImageDownload(_ url: URL) {
        guard activeImageDownload == nil, !startingImageDownload else {
            showImageDownloadError("An image is already downloading. You can cancel it before starting another.")
            return
        }
        startingImageDownload = true
        webView.startDownload(using: URLRequest(url: url)) { [weak self] download in
            guard let self else { download.cancel { _ in }; return }
            self.startingImageDownload = false
            self.trackImageDownload(download)
        }
    }
    private func trackImageDownload(_ download: WKDownload) {
        guard activeImageDownload == nil else { download.cancel { _ in }; return }
        activeImageDownload = download
        download.delegate = self
        let panel = LiquidGlass.makeSurface(shape: .rounded(24), interactive: false)
        panel.translatesAutoresizingMaskIntoConstraints = false
        let title = UILabel()
        title.text = "Downloading image…"
        title.font = .preferredFont(forTextStyle: .subheadline)
        title.adjustsFontForContentSizeCategory = true
        downloadProgress.observedProgress = download.progress
        downloadProgress.accessibilityLabel = "Image download progress"
        let text = UIStackView(arrangedSubviews: [title, downloadProgress])
        text.axis = .vertical
        text.spacing = 8
        let cancel = UIButton(type: .system)
        LiquidGlass.style(cancel, title: "Cancel")
        cancel.addTarget(self, action: #selector(cancelImageDownload), for: .touchUpInside)
        let stack = UIStackView(arrangedSubviews: [text, cancel])
        stack.spacing = 16
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        panel.contentView.addSubview(stack)
        view.addSubview(panel)
        NSLayoutConstraint.activate([
            panel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            panel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            panel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            stack.topAnchor.constraint(equalTo: panel.contentView.topAnchor, constant: 12),
            stack.bottomAnchor.constraint(equalTo: panel.contentView.bottomAnchor, constant: -12),
            stack.leadingAnchor.constraint(equalTo: panel.contentView.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: panel.contentView.trailingAnchor, constant: -16)
        ])
        downloadPanel = panel
        UIAccessibility.post(notification: .announcement, argument: "Downloading image")
    }
    @objc private func cancelImageDownload() {
        guard let download = activeImageDownload else { return }
        download.cancel { [weak self] _ in
            self?.finishImageDownload(download)
            if let file = self?.imageDownloads.removeValue(forKey: ObjectIdentifier(download)) {
                try? FileManager.default.removeItem(at: file.deletingLastPathComponent())
            }
        }
    }
    private func finishImageDownload(_ download: WKDownload) {
        guard activeImageDownload === download else { return }
        activeImageDownload = nil
        downloadProgress.observedProgress = nil
        downloadPanel?.removeFromSuperview()
        downloadPanel = nil
    }
    private func presentShareItems(_ items: [Any], anchor: CGPoint? = nil, completion: UIActivityViewController.CompletionWithItemsHandler? = nil) {
        let share = UIActivityViewController(activityItems: items, applicationActivities: nil)
        share.popoverPresentationController?.sourceView = view
        let point = anchor ?? CGPoint(x: view.bounds.midX, y: view.bounds.midY)
        share.popoverPresentationController?.sourceRect = CGRect(origin: point, size: CGSize(width: 1, height: 1))
        share.completionWithItemsHandler = completion
        if presentedViewController == nil { present(share, animated: true) }
        else { presentedViewController?.dismiss(animated: true) { [weak self] in self?.present(share, animated: true) } }
    }
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        if message.name == "continueInBrowser" {
            let origin = message.frameInfo.securityOrigin
            guard message.frameInfo.isMainFrame,
                  origin.protocol == "https", origin.port == 0 || origin.port == 443,
                  NavigationPolicy.isPinterestHost(origin.host),
                  (message.body as? String) == "continueInBrowser" else { return }
            webView.load(URLRequest(url: URL(string: "https://ru.pinterest.com/")!))
            return
        }
        if message.name == "bottomBar" {
            let origin = message.frameInfo.securityOrigin
            guard message.frameInfo.isMainFrame,
                  origin.protocol == "https", origin.port == 0 || origin.port == 443,
                  NavigationPolicy.isPinterestHost(origin.host) else { return }
            handleBottomBar(message.body)
            return
        }
        guard message.name == "filterDebug" else { return }
        print("[PinterestClean filter-debug] \(message.body)")
    }
    private func setUpStatusScrim() {
        statusScrim.translatesAutoresizingMaskIntoConstraints = false
        // Direkt über dem WebView, aber unter Bottom Bar, Overlays und Einstellungen.
        view.insertSubview(statusScrim, aboveSubview: webView)
        NSLayoutConstraint.activate([
            statusScrim.topAnchor.constraint(equalTo: view.topAnchor),
            statusScrim.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            statusScrim.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            statusScrim.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor)
        ])
    }
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        applyTopInset()
    }
    override func viewSafeAreaInsetsDidChange() {
        super.viewSafeAreaInsetsDidChange()
        applyTopInset()
    }
    /// Setzt die obere Safe Area als Content-Inset des WebViews (Dynamic Island / Statusleiste).
    private func applyTopInset() {
        guard webView != nil else { return }
        let inset = view.safeAreaInsets.top
        guard abs(inset - appliedTopInset) > 0.5 else { return }
        let scroll = webView.scrollView
        let wasAtTop = scroll.contentOffset.y <= -appliedTopInset + 1
        appliedTopInset = inset
        scroll.contentInset.top = inset
        scroll.verticalScrollIndicatorInsets.top = inset
        if wasAtTop { scroll.contentOffset.y = -inset }
        pushSafeTopToPage()
    }
    /// Meldet die obere Safe Area als CSS-Variable `--pc-safe-top` an die Seite, damit fixierte und
    /// klebende Kopfzeilen (Pinnwand-Titel, Kategorien) beim Scrollen unter der Dynamic Island bleiben.
    /// Der Layout-Ursprung der Seite liegt in Ruhe unter der Dynamic Island und wandert beim Scrollen
    /// (die ersten Punkte) nach oben. Fixierte/klebende Kopfzeilen brauchen deshalb genau diesen Versatz,
    /// damit sie immer direkt unter der Dynamic Island liegen: 0 in Ruhe, bis zur Safe Area beim Scrollen.
    private func pushTopShift(force: Bool = false) {
        guard webView != nil else { return }
        let offset = webView.scrollView.contentOffset.y
        let shift = Int(min(max(offset + appliedTopInset, 0), appliedTopInset).rounded())
        // Zwischenwerte höchstens im 2-pt-Takt an die Seite schicken (Enden immer).
        let atEnd = shift == 0 || shift == Int(appliedTopInset.rounded())
        guard force || (shift != lastTopShift && (atEnd || abs(shift - lastTopShift) >= 2)) else { return }
        lastTopShift = shift
        webView.evaluateJavaScript("if (document.documentElement) document.documentElement.style.setProperty('--pc-top-shift','\(shift)px');") { _, _ in }
    }
    private func pushSafeTopToPage() {
        guard webView != nil else { return }
        let value = Int(max(appliedTopInset, view.safeAreaInsets.top).rounded())
        let bottom = Int(view.safeAreaInsets.bottom.rounded())
        webView.evaluateJavaScript("if (document.documentElement) { document.documentElement.style.setProperty('--pc-safe-top','\(value)px'); document.documentElement.style.setProperty('--pc-safe-bottom','\(bottom)px'); }") { _, _ in }
        pushTopShift(force: true)
    }
    /// Beobachtet das Scrollen des WebViews, um die Bottom Bar zu verkleinern/zu vergrößern.
    private func observeScrolling() {
        scrollObservation = webView.scrollView.observe(\.contentOffset, options: [.new]) { [weak self] _, _ in
            MainActor.assumeIsolated { self?.handleScroll() }
        }
    }
    private func handleScroll() {
        guard webView != nil else { return }
        let scroll = webView.scrollView
        pushTopShift()
        let y = scroll.contentOffset.y
        let delta = y - lastScrollY
        lastScrollY = y
        let top = -scroll.contentInset.top
        let bottomLimit = scroll.contentSize.height - scroll.bounds.height + scroll.contentInset.bottom
        // Ganz oben immer groß.
        if y <= top + 8 {
            scrollTravel = 0
            bottomBar.setCompact(false)
            return
        }
        // Nur echte Nutzer-Scrolls zählen (kein Programmatic-Scroll, kein Rubber-Banding unten).
        guard scroll.isTracking || scroll.isDragging || scroll.isDecelerating else { return }
        if y >= bottomLimit - 4 || abs(delta) < 0.5 { return }
        if (delta > 0) != (scrollTravel > 0) { scrollTravel = 0 }
        scrollTravel += delta
        if scrollTravel > 28 {
            bottomBar.setCompact(true)
        } else if scrollTravel < -18 {
            bottomBar.setCompact(false)
        }
    }
    private func setUpBottomBar() {
        view.addSubview(bottomBar)
        let bottomFollowsSafeArea = bottomBar.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -2)
        bottomFollowsSafeArea.priority = UILayoutPriority(999)
        let preferredWidth = bottomBar.widthAnchor.constraint(equalTo: view.widthAnchor, constant: -32)
        preferredWidth.priority = UILayoutPriority(750)
        NSLayoutConstraint.activate([
            bottomBar.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            bottomBar.widthAnchor.constraint(lessThanOrEqualToConstant: 460),
            bottomBar.bottomAnchor.constraint(lessThanOrEqualTo: view.bottomAnchor, constant: -8),
            bottomFollowsSafeArea,
            preferredWidth
        ])
        bottomBar.onSelect = { [weak self] index in self?.tapWebBar(index) }
    }
    private func handleBottomBar(_ body: Any) {
        var parsed: [NativeBottomBar.Item] = []
        if let dictionary = body as? [String: Any], let raw = dictionary["items"] as? [[String: Any]] {
            for entry in raw.prefix(6) {
                let rawLabel: String = (entry["label"] as? String) ?? ""
                let rawHref: String = (entry["href"] as? String) ?? ""
                let selected: Bool = (entry["selected"] as? Bool) ?? false
                let rawImage: String = (entry["image"] as? String) ?? ""
                parsed.append(NativeBottomBar.Item(label: String(rawLabel.prefix(28)), href: String(rawHref.prefix(120)), selected: selected, imageURL: String(rawImage.prefix(300))))
            }
        }
        bottomBar.update(parsed)
    }
    private func tapWebBar(_ index: Int) {
        let source = "window.__pinterestCleanTapBar ? window.__pinterestCleanTapBar(\(index)) : false;"
        webView.evaluateJavaScript(source, in: nil, in: .world(name: "PinterestCleanPresentation")) { _ in }
    }
    private func installProtection(updateActiveDocument: Bool = true) {
        guard webView != nil else { return }
        presentationGeneration += 1
        chrome.minimumContentGeneration = presentationGeneration
        if !pageHasContent { presentationReady = false }
        let controller = webView.configuration.userContentController
        controller.removeAllContentRuleLists()
        controller.removeAllUserScripts()
        if filtersEnabled, let list = filters.list { controller.add(list) }
        let script = filters.userScript(enabled: filtersEnabled, nativeGeneration: presentationGeneration)
        presentationScript = script
        controller.addUserScript(script)
        // While provisional, the active document is still the previous page.
        // Stage the next-document script without tagging that old page with
        // the new generation. Stable-document filter updates remain live.
        if updateActiveDocument, chrome.canUpdateActiveDocument { updateActivePresentation() }
    }
    private func updateActivePresentation() {
        guard chrome.canUpdateActiveDocument, let script = presentationScript else { return }
        let source = script.source + "\nwindow.__pinterestCleanReportChrome?.();"
        webView.evaluateJavaScript(source, in: nil, in: .world(name: "PinterestCleanPresentation")) { _ in }
    }
    private func bindCommittedPresentation(navigationEpoch: Int) {
        guard let script = presentationScript else { return }
        // didCommit makes this the new document. Reading an identity generated
        // inside its isolated world distinguishes even same-URL reloads; live
        // configuration evaluation never changes that identity.
        let source = script.source + "\nwindow.__pinterestCleanDocumentID;"
        webView.evaluateJavaScript(source, in: nil, in: .world(name: "PinterestCleanPresentation")) { [weak self] result in
            guard let self, case .success(let value) = result, let documentID = value as? String,
                  chrome.bindDocument(documentID, navigation: navigationEpoch) else { return }
            // Configuration may have changed while binding was in flight.
            // Apply the latest one, then replay this document's palette so an
            // early readiness callback is neither borrowed nor lost.
            updateActivePresentation()
        }
    }
    private func configureRecovery() {
        recovery.axis = .vertical
        recovery.spacing = 16
        recovery.alignment = .center
        recovery.translatesAutoresizingMaskIntoConstraints = false
        let icon = UIImageView(image: UIImage(systemName: "wifi.exclamationmark"))
        icon.tintColor = .secondaryLabel
        icon.contentMode = .scaleAspectFit
        icon.heightAnchor.constraint(equalToConstant: 36).isActive = true
        errorLabel.font = .preferredFont(forTextStyle: .body)
        errorLabel.adjustsFontForContentSizeCategory = true
        errorLabel.textAlignment = .center
        errorLabel.numberOfLines = 0
        let retry = UIButton(type: .system)
        LiquidGlass.style(retry, title: "Try again", prominent: true, tint: LiquidGlass.accent)
        retry.addTarget(self, action: #selector(reload), for: .touchUpInside)
        [icon, errorLabel, retry].forEach(recovery.addArrangedSubview)
        view.addSubview(recovery)
        NSLayoutConstraint.activate([recovery.centerYAnchor.constraint(equalTo: view.centerYAnchor), recovery.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32), recovery.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32)])
        recovery.isHidden = true
    }
    @objc private func reload() {
        recovery.isHidden = true
        pageHasContent = false
        pageFinished = false
        presentationReady = false
        chrome.setContentVisible(false)
        beginPageLoading()
        webView.isHidden = false
        if webView.url == nil { webView.load(URLRequest(url: initialPinterestURL)) }
        else { webView.reload() }
    }
    @objc private func showSettings() {
        guard presentedViewController == nil else { return }
        view.endEditing(true)
        let alert = UIAlertController(title: "pintereset", message: filters.status, preferredStyle: .actionSheet)
        alert.addAction(UIAlertAction(title: filtersEnabled ? "Turn ad filtering off" : "Turn ad filtering on", style: .default) { [weak self] _ in
            guard let self else { return }; filtersEnabled.toggle(); installProtection(); reload()
        })
        alert.addAction(UIAlertAction(title: "Update online filters", style: .default) { [weak self] _ in
            Task { [weak self] in
                guard let self else { return }; await filters.update(force: true); reload()
            }
        })
        alert.addAction(UIAlertAction(title: "Ad filter diagnostics", style: .default) { [weak self] _ in self?.showFilterDiagnostics() })
        alert.addAction(UIAlertAction(title: "Copy overlay debug info", style: .default) { [weak self] _ in self?.copyOverlayDebugInfo() })
        alert.addAction(UIAlertAction(title: "Reload Pinterest", style: .default) { [weak self] _ in self?.reload() })
        if webView.canGoBack { alert.addAction(UIAlertAction(title: "Back", style: .default) { [weak self] _ in self?.webView.goBack() }) }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.popoverPresentationController?.sourceView = view
        let anchor = settingsAnchor == .zero ? CGPoint(x: view.bounds.midX, y: view.bounds.midY) : settingsAnchor
        alert.popoverPresentationController?.sourceRect = CGRect(x: anchor.x, y: anchor.y, width: 1, height: 1)
        present(alert, animated: true)
    }
    /// Kopiert eine Liste der fixierten/klebenden Elemente der aktuellen Seite (Popups, Toasts, Kopfzeilen)
    /// in die Zwischenablage, damit Layout-Probleme gezielt behoben werden können.
    private func copyOverlayDebugInfo() {
        webView.evaluateJavaScript("window.__pinterestCleanDump ? window.__pinterestCleanDump() : 'no dump available'", in: nil, in: .world(name: "PinterestCleanPresentation")) { [weak self] result in
            guard let self else { return }
            var text = "no result"
            if case .success(let value) = result, let string = value as? String { text = string }
            UIPasteboard.general.string = text
            let alert = UIAlertController(title: "Copied", message: "Overlay debug info is in the clipboard.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
        }
    }
    private func showFilterDiagnostics() {
        webView.evaluateJavaScript("JSON.stringify(window.__pinterestCleanFilterDebug || null)", in: nil, in: .world(name: "PinterestCleanPresentation")) { [weak self] result in
            guard let self else { return }
            let message: String
            if case .success(let value) = result,
               let json = value as? String,
               let data = json.data(using: .utf8),
               let snapshot = try? JSONDecoder().decode(FilterDebugSnapshot.self, from: data) {
                message = snapshot.message
            } else {
                message = "No diagnostics are available for this page yet. Reload Pinterest and try again."
            }
            let alert = UIAlertController(title: "Ad filter diagnostics", message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            DispatchQueue.main.async { [weak self] in self?.present(alert, animated: true) }
        }
    }
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url else { decisionHandler(.cancel); return }
        if NavigationPolicy.isImageDownloadURL(url),
           action.sourceFrame.isMainFrame,
           action.sourceFrame.request.url.map(NavigationPolicy.isPinterest) == true,
           action.shouldPerformDownload || action.navigationType == .linkActivated {
            decisionHandler(.download); return
        }
        if NavigationPolicy.allowsPinterestFrame(url, isMainFrame: action.targetFrame?.isMainFrame ?? true, topLevelURL: webView.url) {
            decisionHandler(.allow); return
        }
        let mainFrame = action.targetFrame?.isMainFrame ?? true
        if mainFrame, let provider = NavigationPolicy.providerEntry(url),
           NavigationPolicy.isAuthInitiator(action.sourceFrame.request.url, sourceIsMainFrame: action.sourceFrame.isMainFrame, topLevelURL: webView.url) {
            // Popup actions continue to WKUIDelegate, preserving WebKit's configuration.
            if action.targetFrame == nil { decisionHandler(.allow); return }
            decisionHandler(.cancel)
            beginAuth(configuration: authConfiguration(), request: action.request, provider: provider, isPopup: false)
            return
        }
        if url.absoluteString == "about:blank", action.targetFrame == nil,
           NavigationPolicy.canOpenAuthBlank(initiator: action.sourceFrame.request.url, sourceIsMainFrame: action.sourceFrame.isMainFrame, topLevelURL: webView.url) { decisionHandler(.allow); return }
        decisionHandler(.cancel)
        if mainFrame, action.navigationType == .linkActivated { showBlockedLink() }
        else if action.targetFrame?.isMainFrame == true, !pageHasContent {
            // Eine Weiterleitung beim Start wurde blockiert: nicht endlos laden, sondern Fehler mit Retry zeigen.
            finishPageLoading()
            errorLabel.text = "Pinterest redirected to a page this app can’t open.\n\n" + (url.host ?? "unknown host")
            recovery.isHidden = false
            webView.isHidden = true
        }
    }
    func webView(_ webView: WKWebView, decidePolicyFor response: WKNavigationResponse, decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        if response.isForMainFrame, let url = response.response.url,
           webView.url.map(NavigationPolicy.isPinterest) == true,
           NavigationPolicy.isImageDownloadResponse(url, mimeType: response.response.mimeType) {
            decisionHandler(.download); return
        }
        guard response.canShowMIMEType, let url = response.response.url, NavigationPolicy.allowsPinterestFrame(url, isMainFrame: response.isForMainFrame, topLevelURL: webView.url) else { decisionHandler(.cancel); return }
        decisionHandler(.allow)
    }
    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
        trackImageDownload(download)
    }
    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
        trackImageDownload(download)
    }
    func download(_ download: WKDownload, decideDestinationUsing response: URLResponse, suggestedFilename: String, completionHandler: @escaping (URL?) -> Void) {
        guard let url = response.url,
              NavigationPolicy.isImageDownloadResponse(url, mimeType: response.mimeType) else {
            completionHandler(nil)
            finishImageDownload(download)
            showImageDownloadError("Pinterest returned an unsupported image download.")
            return
        }
        do {
            let directory = FileManager.default.temporaryDirectory.appendingPathComponent("PinterestImage-" + UUID().uuidString, isDirectory: true)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let filename = (suggestedFilename as NSString).lastPathComponent
            let destination = directory.appendingPathComponent(filename.isEmpty ? "Pinterest-image" : filename)
            imageDownloads[ObjectIdentifier(download)] = destination
            completionHandler(destination)
        } catch {
            completionHandler(nil)
            finishImageDownload(download)
            showImageDownloadError(error.localizedDescription)
        }
    }
    func download(_ download: WKDownload, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, decisionHandler: @escaping (WKDownload.RedirectPolicy) -> Void) {
        decisionHandler(request.url.map(NavigationPolicy.isImageDownloadURL) == true ? .allow : .cancel)
    }
    func downloadDidFinish(_ download: WKDownload) {
        finishImageDownload(download)
        guard let file = imageDownloads.removeValue(forKey: ObjectIdentifier(download)) else { return }
        guard UIImage(contentsOfFile: file.path) != nil else {
            try? FileManager.default.removeItem(at: file.deletingLastPathComponent())
            showImageDownloadError("The downloaded file could not be opened as an image.")
            return
        }
        presentShareItems([file]) { [weak self] _, _, _, error in
            try? FileManager.default.removeItem(at: file.deletingLastPathComponent())
            if let error { self?.showImageDownloadError(error.localizedDescription) }
        }
    }
    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        finishImageDownload(download)
        if let file = imageDownloads.removeValue(forKey: ObjectIdentifier(download)) {
            try? FileManager.default.removeItem(at: file.deletingLastPathComponent())
        }
        if (error as NSError).code != NSURLErrorCancelled { showImageDownloadError(error.localizedDescription) }
    }
    private func showImageDownloadError(_ message: String) {
        guard presentedViewController == nil else { return }
        let alert = UIAlertController(title: "Image couldn’t download", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    func webView(_ webView: WKWebView, contextMenuConfigurationForElement elementInfo: WKContextMenuElementInfo, completionHandler: @escaping (UIContextMenuConfiguration?) -> Void) { completionHandler(nil) }
    private func showBlockedLink() {
        guard presentedViewController == nil else { return }
        let alert = UIAlertController(title: "Pinterest only", message: "Links to other websites stay closed in this app.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    private func authConfiguration() -> WKWebViewConfiguration {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = store
        return config
    }
    @discardableResult private func beginAuth(configuration: WKWebViewConfiguration, request: URLRequest, provider: AuthProvider?, isPopup: Bool) -> WKWebView? {
        guard auth == nil, presentedViewController == nil else { return nil }
        let controller = OAuthController(configuration: configuration, provider: provider)
        auth = controller
        let navigation = UINavigationController(rootViewController: controller)
        authNavigation = navigation
        navigation.modalPresentationStyle = .pageSheet
        navigation.presentationController?.delegate = self
        controller.onFinish = { [weak self] reason in self?.finishAuth(reason) }
        present(navigation, animated: true)
        navigation.presentationController?.delegate = self
        if !isPopup { controller.load(request) }
        return controller.webView
    }
    private func finishAuth(_ reason: AuthExitReason) {
        guard auth != nil else { return }
        auth?.webView.stopLoading()
        authNavigation?.dismiss(animated: true)
        auth = nil
        authNavigation = nil
        resumeAuthenticationOpener(webView, reason: reason)
    }
    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) { auth?.finish() }
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        guard action.targetFrame == nil, let url = action.request.url,
              NavigationPolicy.isAuthInitiator(action.sourceFrame.request.url, sourceIsMainFrame: action.sourceFrame.isMainFrame, topLevelURL: webView.url) else { return nil }
        if NavigationPolicy.isPinterest(url) {
            // Ordinary pin target=_blank uses the existing Pinterest surface.
            if !NavigationPolicy.isLogin(url) { webView.load(action.request); return nil }
            return beginAuth(configuration: configuration, request: action.request, provider: nil, isPopup: true)
        }
        if let provider = NavigationPolicy.providerEntry(url) {
            return beginAuth(configuration: configuration, request: action.request, provider: provider, isPopup: true)
        }
        if url.absoluteString == "about:blank" { return beginAuth(configuration: configuration, request: action.request, provider: nil, isPopup: true) }
        showBlockedLink()
        return nil
    }
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        presentationNavigation = navigation
        presentationNavigationEpoch = chrome.beginDocumentNavigation()
        pageFinished = false
        presentationReady = false
        pageHasContent = false
        chrome.setContentVisible(false)
        installProtection(updateActiveDocument: false)
        beginPageLoading(message: recoveringRenderer ? "Restoring Pinterest…" : "Opening Pinterest…")
    }
    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        guard navigation === presentationNavigation, chrome.commitDocumentNavigation(presentationNavigationEpoch) else { return }
        bindCommittedPresentation(navigationEpoch: presentationNavigationEpoch)
        (webView as? PinterestWebView)?.lockZoom()
        pushSafeTopToPage()
        recordLaunchMetric("firstCommitSeconds")
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard navigation === presentationNavigation else { return }
        (webView as? PinterestWebView)?.lockZoom()
        pushSafeTopToPage()
        pageFinished = true
        chrome.finishDocumentNavigation(presentationNavigationEpoch)
        if webView.url.map(NavigationPolicy.isPinterestContent) == true {
            UserDefaults.standard.set(true, forKey: "hasLoadedPinterestContent")
        }
        recordLaunchMetric("firstFinishSeconds")
        loadingLabel.text = "Preparing Pinterest…"
        revealContentIfReady()
        // Sicherheitsnetz: Ist die Seite fertig geladen, meldet das Seitenskript aber nie "ready",
        // zeigen wir den Inhalt nach 8 s trotzdem an, statt ewig den Splash zu halten.
        let generation = loadGeneration
        readinessWatchdog?.cancel()
        readinessWatchdog = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 8_000_000_000)
            guard !Task.isCancelled, let self, self.loadGeneration == generation,
                  self.pageFinished, !self.pageHasContent, self.filtersPrepared else { return }
            self.presentationReady = true
            self.revealContentIfReady()
        }
        if CommandLine.arguments.contains("-PinterestFeedDump") { scheduleLiveFeedDump() }
    }
    private func scheduleLiveFeedDump() {
        guard liveFeedDumpAttempts < 12 else { return }
        liveFeedDumpAttempts += 1
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            self?.dumpLiveFeed()
        }
    }
    #if DEBUG
    private func runImageVisibilityProbe() {
        guard !imageVisibilityProbeStarted else { return }
        imageVisibilityProbeStarted = true
        let script = """
        const sleep = milliseconds => new Promise(resolve => setTimeout(resolve, milliseconds));
        const frames = count => new Promise(resolve => {
          const next = remaining => remaining > 0 ? requestAnimationFrame(() => next(remaining - 1)) : resolve();
          next(count);
        });
        const visible = rect => rect.width > 0 && rect.height > 0 && rect.bottom > 0 && rect.top < innerHeight && rect.right > 0 && rect.left < innerWidth;
        const near = rect => rect.width > 0 && rect.height > 0 && rect.bottom > -innerHeight && rect.top < innerHeight * 2;
        const adMarker = card => {
          const values = [card.getAttribute('aria-label'), card.getAttribute('data-test-id'), card.getAttribute('data-testid'), card.getAttribute('data-ad'), card.getAttribute('data-promoted')].filter(Boolean).join(' ');
          if (/sponsored|promoted|advertis|إعلان|広告/i.test(values)) return true;
          if (card.querySelector('[data-test-id*="promoted" i], [data-testid*="promoted" i], [data-ad], [data-promoted]')) return true;
          const footer = card.querySelector('[data-test-id="pinrep-footer"], [data-test-id="related-pins-name"]');
          return !!footer && /sponsored|promoted|إعلان|広告/i.test(footer.textContent || '');
        };
        const sample = label => {
          const cards = [...document.querySelectorAll('[data-grid-item="true"]')];
          let visibleBlankImages = 0;
          let visibleUnrenderedImages = 0;
          let blankMediaCards = 0;
          let hiddenOrganicCards = 0;
          const observations = [];
          cards.forEach((card, cardIndex) => {
            const rect = card.getBoundingClientRect();
            if (!near(rect)) return;
            const style = getComputedStyle(card);
            const hidden = card.getAttribute('data-pinterest-clean-hidden') === 'true' || style.display === 'none' || style.visibility === 'hidden' || Number(style.opacity) === 0;
            const organic = !adMarker(card);
            const cardVisible = visible(rect);
            if (hidden && organic) hiddenOrganicCards++;
            const identity = card.getAttribute('data-item-index') || card.getAttribute('data-index') || card.getAttribute('data-test-pin-id') || card.querySelector('[data-test-pin-id]')?.getAttribute('data-test-pin-id') || `mounted-${cardIndex}`;
            const state = [];
            let renderedMedia = false;
            let mediaInViewportRange = false;
            card.querySelectorAll('img').forEach((image, imageIndex) => {
              const imageRect = image.getBoundingClientRect();
              const imageStyle = getComputedStyle(image);
              const imageVisible = visible(imageRect) && imageStyle.display !== 'none' && imageStyle.visibility !== 'hidden' && Number(imageStyle.opacity) > 0;
              if (imageRect.bottom >= 0 && imageRect.top <= innerHeight) mediaInViewportRange = true;
              const blank = imageVisible && (!image.complete || image.naturalWidth <= 0 || !(image.currentSrc || image.src));
              const unrendered = cardVisible && organic && !hidden && !!(image.currentSrc || image.src)
                && (!image.complete || image.naturalWidth <= 0 || imageRect.width <= 0 || imageRect.height <= 0);
              if (imageVisible && image.complete && image.naturalWidth > 0) renderedMedia = true;
              if (blank || unrendered) visibleBlankImages++;
              if (unrendered) visibleUnrenderedImages++;
              state.push({
                visible: imageVisible,
                blank,
                unrendered,
                complete: image.complete,
                naturalWidth: image.naturalWidth,
                hasSource: !!(image.currentSrc || image.src),
                hasSrcAttribute: image.hasAttribute('src'),
                hasSrcset: image.hasAttribute('srcset'),
                loading: image.loading || '',
                fetchPriority: image.fetchPriority || '',
                cssVisibility: typeof image.checkVisibility === 'function' ? image.checkVisibility({ checkOpacity: true, checkVisibilityCSS: true }) : imageStyle.visibility !== 'hidden',
                resourceEntries: (performance.getEntriesByName(image.currentSrc || image.src || '').length),
                top: Math.round(imageRect.top),
                bottom: Math.round(imageRect.bottom)
              });
            });
            if (cardVisible && organic && !hidden && card.querySelector('img') && mediaInViewportRange && !renderedMedia && rect.height > 100
              && !card.querySelector('video, canvas')) blankMediaCards++;
            observations.push({
              identity,
              hidden,
              organic,
              managed: card.getAttribute('data-pinterest-clean-masonry') === 'true',
              transform: card.style.transform,
              top: Math.round(rect.top),
              bottom: Math.round(rect.bottom),
              images: state
            });
          });
          return { label, scrollY: Math.round(document.scrollingElement?.scrollTop || scrollY), visibleBlankImages, visibleUnrenderedImages, blankMediaCards, hiddenOrganicCards, observations };
        };
        const root = document.scrollingElement;
        const step = Math.max(1, Math.floor(innerHeight * 0.8));
        const samples = [];
        let capturedFiveSecondHold = false;
        const down = [0];
        for (let index = 0; index < 16; index++) {
          const maximum = Math.max(0, root.scrollHeight - innerHeight);
          const target = Math.min(maximum, (down[down.length - 1] || 0) + step);
          if (target <= down[down.length - 1] && index > 0) {
            await sleep(450);
            if (root.scrollHeight - innerHeight <= target) break;
            continue;
          }
          down.push(target);
          root.scrollTo({ top: target, behavior: 'instant' });
          await frames(1);
          samples.push(sample(`down-${index}`));
          await sleep(140);
          await frames(2);
          samples.push(sample(`down-${index}-settled`));
          if (!capturedFiveSecondHold && samples[samples.length - 1].blankMediaCards > 0) {
            capturedFiveSecondHold = true;
            await sleep(5000);
            await frames(2);
            samples.push(sample(`down-${index}-hold-5s`));
          }
        }
        for (let index = down.length - 2; index >= 0; index--) {
          root.scrollTo({ top: down[index], behavior: 'instant' });
          await frames(1);
          samples.push(sample(`up-${index}`));
          await sleep(140);
          await frames(2);
          samples.push(sample(`up-${index}-settled`));
          if (!capturedFiveSecondHold && samples[samples.length - 1].blankMediaCards > 0) {
            capturedFiveSecondHold = true;
            await sleep(5000);
            await frames(2);
            samples.push(sample(`up-${index}-hold-5s`));
          }
        }
        root.scrollTo({ top: 0, behavior: 'instant' });
        await frames(2);
        const fiveSecondSamples = samples.filter(value => value.label.includes('hold-5s'));
        const stuckImages = fiveSecondSamples.reduce((sum, value) => sum + value.visibleUnrenderedImages, 0);
        return {
          url: location.href,
          viewport: { width: innerWidth, height: innerHeight },
          samples,
          summary: {
            visibleBlankImages: samples.reduce((sum, value) => sum + value.visibleBlankImages, 0),
            visibleUnrenderedImages: samples.reduce((sum, value) => sum + value.visibleUnrenderedImages, 0),
            blankMediaCards: samples.reduce((sum, value) => sum + value.blankMediaCards, 0),
            hiddenOrganicCards: samples.reduce((sum, value) => sum + value.hiddenOrganicCards, 0),
            stuckImages,
            fiveSecondBlankCards: fiveSecondSamples.reduce((sum, value) => sum + value.blankMediaCards, 0)
          }
        };
        """
        Task { [weak self] in
            guard let self,
                  let value = try? await webView.callAsyncJavaScript(script, arguments: [:], in: nil, contentWorld: .world(name: "PinterestCleanPresentation")),
                  JSONSerialization.isValidJSONObject(value),
                  let data = try? JSONSerialization.data(withJSONObject: value, options: [.sortedKeys]) else { return }
            let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("PinterestClean", isDirectory: true)
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try? data.write(to: directory.appendingPathComponent("image-visibility.json"), options: .atomic)
        }
    }
    #endif
    private func dumpLiveFeed() {
        let script = """
        (() => {
          const attrs = node => Object.fromEntries([...node.attributes].map(a => [a.name, a.value]));
          const cards = [...document.querySelectorAll('[data-grid-item=\\\"true\\\"]')].slice(0, 80).map(card => ({
            text: (card.textContent || '').replace(/\\s+/g, ' ').trim().slice(0, 500),
            attrs: attrs(card),
            hidden: getComputedStyle(card).display === 'none' || card.getAttribute('data-pinterest-clean-hidden') === 'true',
            footerText: card.querySelector('[data-test-id=\\\"pinrep-footer\\\"]')?.textContent?.replace(/\\s+/g, ' ').trim().slice(0, 300) || null,
            footerLinks: [...card.querySelectorAll('[data-test-id=\\\"pinrep-footer\\\"] a')].map(a => ({rel: a.getAttribute('rel'), href: a.getAttribute('href'), text: (a.textContent || '').replace(/\\s+/g, ' ').trim().slice(0, 200)}))
          }));
          const snapshot = document.documentElement.cloneNode(true);
          snapshot.querySelectorAll('script,input[type=hidden]').forEach(node => node.remove());
          snapshot.querySelectorAll('*').forEach(node => {
            for (const attribute of [...node.attributes]) {
              if (/^on/i.test(attribute.name) || /nonce|token|credential|password/i.test(attribute.name) || attribute.name === 'value') node.removeAttribute(attribute.name);
            }
            if (node.tagName === 'TEXTAREA') node.textContent = '';
          });
          const heroes = [...document.querySelectorAll('[data-test-id="carousel-bubble-wrapper-slp_immersive_header"]')];
          const suggestions = [...document.querySelectorAll('[data-test-id="search-story-suggestions-container"]')].filter(node => !node.querySelector('[data-test-id="carousel-bubble-wrapper-slp_immersive_header"]'));
          const visibleSuggestions = suggestions.filter(node => node.getClientRects().length);
          const searchInput = document.querySelector('[data-test-id="search-input"]');
          const searchHeader = searchInput?.closest('[data-test-id="header"]');
          const searchPresentation = {heroCount: heroes.length, visibleHeroes: heroes.filter(node => node.getClientRects().length).length, visibleSuggestionRows: visibleSuggestions.length, searchInputVisible: !!searchInput?.getClientRects().length, headerOverlap: searchHeader && visibleSuggestions.length ? Math.max(0, searchHeader.getBoundingClientRect().bottom - visibleSuggestions[0].getBoundingClientRect().top) : 0};
          return JSON.stringify({url: location.href, title: document.title, cardCount: cards.length, cards, debug: window.__pinterestCleanFilterDebug || null, searchPresentation, html: snapshot.outerHTML});
        })()
        """
        webView.evaluateJavaScript(script, in: nil, in: .world(name: "PinterestCleanPresentation")) { [weak self] result in
            guard let self, case .success(let value) = result, let json = value as? String, let data = json.data(using: .utf8) else { return }
            let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("PinterestClean", isDirectory: true)
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let destination = directory.appendingPathComponent("live-feed.json")
            try? data.write(to: destination, options: .atomic)
            if let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any], let html = object["html"] as? String {
                try? Data(html.utf8).write(to: directory.appendingPathComponent("live-feed.html"), options: .atomic)
            }
            if let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               (object["cardCount"] as? Int ?? 0) == 0 {
                self.scheduleLiveFeedDump()
            }
        }
    }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { showLoadError(error) }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { showLoadError(error) }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        pageHasContent = false
        pageFinished = false
        presentationReady = false
        chrome.setContentVisible(false)
        recoveringRenderer = true
        beginPageLoading(message: "Restoring Pinterest…")
        webView.reload()
    }
    private func showLoadError(_ error: Error) {
        let nsError = error as NSError
        guard nsError.code != NSURLErrorCancelled, !(nsError.domain == "WebKitErrorDomain" && nsError.code == 102) else {
            if pageHasContent && !webView.isLoading { finishPageLoading() }
            return
        }
        finishPageLoading()
        pageHasContent = false
        errorLabel.text = "Pinterest couldn’t load.\n\n" + error.localizedDescription
        recovery.isHidden = false
        webView.isHidden = true
    }
    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        guard presentedViewController == nil else { completionHandler(); return }
        let alert = UIAlertController(title: "Pinterest", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
        present(alert, animated: true)
    }
    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        guard presentedViewController == nil else { completionHandler(false); return }
        let alert = UIAlertController(title: "Pinterest", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in completionHandler(false) })
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
        present(alert, animated: true)
    }
}
