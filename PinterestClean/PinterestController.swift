import UIKit
import WebKit

@MainActor final class PinterestController: UIViewController, WKNavigationDelegate, WKUIDelegate, UIAdaptivePresentationControllerDelegate, WKScriptMessageHandler {
    private let filters = FilterStore()
    private let store = WKWebsiteDataStore(forIdentifier: UUID(uuidString: "2B3A1AA9-4F39-4C3B-9DD9-A76D2377F28E")!)
    private var webView: WKWebView!
    private var auth: OAuthController?
    private var authNavigation: UINavigationController?
    private let spinner = UIActivityIndicatorView(style: .large)
    private let recovery = UIStackView()
    private let errorLabel = UILabel()
    private var chrome: PageChromeController!
    private var settingsAccess: ThreeFingerSettingsAccess?
    private var settingsAnchor = CGPoint.zero
    private var liveFeedDumpAttempts = 0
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
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        spinner.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(spinner)
        NSLayoutConstraint.activate([spinner.centerXAnchor.constraint(equalTo: view.centerXAnchor), spinner.centerYAnchor.constraint(equalTo: view.centerYAnchor)])
        spinner.startAnimating()
        Task { [weak self] in
            guard let self else { return }
            await filters.prepare()
            buildWebView()
            filters.onChange = { [weak self] in self?.installProtection() }
            webView.load(URLRequest(url: URL(string: "https://www.pinterest.com/login/")!))
            await filters.update()
        }
    }
    private func buildWebView() {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = store
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        webView = PinterestWebView(frame: .zero, configuration: config)
        config.userContentController.add(self, name: "filterDebug")
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsLinkPreview = false
        webView.isOpaque = false
        webView.backgroundColor = .systemBackground
        webView.underPageBackgroundColor = .systemBackground
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.keyboardDismissMode = .interactive
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.translatesAutoresizingMaskIntoConstraints = false
        view.insertSubview(webView, at: 0)
        // System-bar backgrounds are edge-to-edge; web controls remain reachable.
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            webView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
        chrome = PageChromeController(in: view)
        chrome.onAppearanceChange = { [weak self] in self?.setNeedsStatusBarAppearanceUpdate() }
        chrome.attach(to: webView)
        installProtection()
        configureRecovery()
        settingsAccess = ThreeFingerSettingsAccess(in: view) { [weak self] point in
            self?.settingsAnchor = point
            self?.showSettings()
        }
    }
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == "filterDebug" else { return }
        print("[PinterestClean filter-debug] \(message.body)")
    }
    private func installProtection() {
        guard webView != nil else { return }
        let controller = webView.configuration.userContentController
        controller.removeAllContentRuleLists()
        controller.removeAllUserScripts()
        if filtersEnabled, let list = filters.list { controller.add(list) }
        let script = filters.userScript(enabled: filtersEnabled)
        controller.addUserScript(script)
        // Update the active document in the same isolated world without reloading
        // an in-progress pin, form, or authentication opener.
        webView.evaluateJavaScript(script.source, in: nil, in: .world(name: "PinterestCleanPresentation")) { _ in }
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
        var config = UIButton.Configuration.filled()
        config.title = "Try again"
        config.baseBackgroundColor = UIColor(red: 0.78, green: 0.09, blue: 0.18, alpha: 1)
        config.cornerStyle = .capsule
        retry.configuration = config
        retry.addTarget(self, action: #selector(reload), for: .touchUpInside)
        [icon, errorLabel, retry].forEach(recovery.addArrangedSubview)
        view.addSubview(recovery)
        NSLayoutConstraint.activate([recovery.centerYAnchor.constraint(equalTo: view.centerYAnchor), recovery.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32), recovery.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32)])
        recovery.isHidden = true
    }
    @objc private func reload() {
        recovery.isHidden = true
        webView.isHidden = false
        if webView.url == nil { webView.load(URLRequest(url: URL(string: "https://www.pinterest.com/login/")!)) }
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
        alert.addAction(UIAlertAction(title: "Reload Pinterest", style: .default) { [weak self] _ in self?.reload() })
        if webView.canGoBack { alert.addAction(UIAlertAction(title: "Back", style: .default) { [weak self] _ in self?.webView.goBack() }) }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.popoverPresentationController?.sourceView = view
        let anchor = settingsAnchor == .zero ? CGPoint(x: view.bounds.midX, y: view.bounds.midY) : settingsAnchor
        alert.popoverPresentationController?.sourceRect = CGRect(x: anchor.x, y: anchor.y, width: 1, height: 1)
        present(alert, animated: true)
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
    }
    func webView(_ webView: WKWebView, decidePolicyFor response: WKNavigationResponse, decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        guard response.canShowMIMEType, let url = response.response.url, NavigationPolicy.allowsPinterestFrame(url, isMainFrame: response.isForMainFrame, topLevelURL: webView.url) else { decisionHandler(.cancel); return }
        decisionHandler(.allow)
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
        if webView.url == nil { spinner.startAnimating() }
        recovery.isHidden = true
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        spinner.stopAnimating(); recovery.isHidden = true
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
          return JSON.stringify({url: location.href, title: document.title, cardCount: cards.length, cards, debug: window.__pinterestCleanFilterDebug || null, html: document.documentElement.outerHTML});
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
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { webView.reload() }
    private func showLoadError(_ error: Error) {
        spinner.stopAnimating()
        let nsError = error as NSError
        guard nsError.code != NSURLErrorCancelled, !(nsError.domain == "WebKitErrorDomain" && nsError.code == 102) else { return }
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
