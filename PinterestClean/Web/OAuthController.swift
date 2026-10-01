import UIKit
import WebKit

@MainActor final class OAuthController: UIViewController, WKNavigationDelegate, WKUIDelegate {
    let webView: WKWebView
    private let expiry = Date().addingTimeInterval(600)
    private var timer: Timer?
    private var finished = false
    private var popupViews: [WKWebView] = []
    private var openers: [ObjectIdentifier: WKWebView] = [:]
    private var providers: [ObjectIdentifier: AuthProvider] = [:]
    private var pinterestCreatedBlanks = Set<ObjectIdentifier>()
    private weak var activeView: WKWebView?
    private let activity = UIActivityIndicatorView(style: .medium)
    var onFinish: (() -> Void)?

    init(configuration: WKWebViewConfiguration, provider: AuthProvider?) {
        // Keep WebKit's supplied configuration and opener; strip only app rules.
        configuration.userContentController = WKUserContentController()
        webView = WKWebView(frame: .zero, configuration: configuration)
        super.init(nibName: nil, bundle: nil)
        if let provider { providers[ObjectIdentifier(webView)] = provider }
        pinterestCreatedBlanks.insert(ObjectIdentifier(webView))
        configure(webView)
        activeView = webView
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) is unavailable") }
    private func configure(_ view: WKWebView) {
        view.navigationDelegate = self
        view.uiDelegate = self
        view.allowsLinkPreview = false
        view.allowsBackForwardNavigationGestures = true
        view.scrollView.keyboardDismissMode = .interactive
    }
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        title = "Sign in to Pinterest"
        navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .cancel, primaryAction: UIAction { [weak self] _ in self?.finish() })
        navigationItem.rightBarButtonItems = [
            UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak self] _ in self?.finish() }),
            UIBarButtonItem(customView: activity)
        ]
        attach(webView)
        timer = Timer.scheduledTimer(withTimeInterval: 600, repeats: false) { [weak self] _ in Task { @MainActor in self?.finish() } }
        if providers[ObjectIdentifier(webView)] == .google { DispatchQueue.main.async { [weak self] in self?.explainGoogle() } }
    }
    private func attach(_ child: WKWebView) {
        child.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(child)
        NSLayoutConstraint.activate([
            child.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            child.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            child.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            child.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
    }
    private func reveal(_ target: WKWebView) {
        ([webView] + popupViews).forEach { $0.isHidden = $0 !== target }
        activeView = target
    }
    func load(_ request: URLRequest) { webView.load(request) }
    func finish() {
        guard !finished else { return }
        finished = true
        timer?.invalidate()
        ([webView] + popupViews).forEach { $0.stopLoading() }
        onFinish?()
    }
    private func explainGoogle() {
        guard !finished, presentedViewController == nil else { return }
        let alert = UIAlertController(title: "Google sign-in restriction", message: "Google may reject sign-in inside embedded apps. This client cannot transfer a Safari Pinterest session. Use Pinterest’s email and password sign-in if Google refuses this request.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Use email sign-in", style: .default) { [weak self] _ in self?.finish() })
        alert.addAction(UIAlertAction(title: "Try this sign-in", style: .cancel))
        present(alert, animated: true)
    }
    private func allowed(_ url: URL, in target: WKWebView) -> Bool {
        NavigationPolicy.isPinterest(url) || (providers[ObjectIdentifier(target)].map { NavigationPolicy.isProviderPage(url, provider: $0) } ?? false)
    }
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard !finished, Date() < expiry, let url = action.request.url else { decisionHandler(.cancel); return }
        let key = ObjectIdentifier(webView)
        if action.targetFrame == nil {
            let transition = NavigationPolicy.providerTransition(url, initiator: action.sourceFrame.request.url,
                isMainFrame: action.sourceFrame.isMainFrame, trustedBlank: pinterestCreatedBlanks.contains(key))
            let blank = url.absoluteString == "about:blank" && pinterestCreatedBlanks.contains(key)
            decisionHandler(transition != nil || blank || allowed(url, in: webView) ? .allow : .cancel)
            return
        }
        if url.absoluteString == "about:blank", pinterestCreatedBlanks.contains(key) { decisionHandler(.allow); return }
        if NavigationPolicy.isPinterest(url) { decisionHandler(.allow); return }
        if let found = NavigationPolicy.providerTransition(url, initiator: action.sourceFrame.request.url,
            isMainFrame: action.targetFrame?.isMainFrame == true && action.sourceFrame.isMainFrame, trustedBlank: pinterestCreatedBlanks.contains(key)) {
            // Provider context belongs to this view, never to its opener/siblings.
            providers[key] = found
            if found == .google { DispatchQueue.main.async { [weak self] in self?.explainGoogle() } }
        }
        if action.targetFrame?.isMainFrame == false, NavigationPolicy.isChallenge(url) { decisionHandler(.allow); return }
        decisionHandler(allowed(url, in: webView) ? .allow : .cancel)
    }
    func webView(_ webView: WKWebView, decidePolicyFor response: WKNavigationResponse, decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        guard !finished, Date() < expiry, response.canShowMIMEType, let url = response.response.url,
              allowed(url, in: webView) || (!response.isForMainFrame && NavigationPolicy.isChallenge(url)) || (url.absoluteString == "about:blank" && pinterestCreatedBlanks.contains(ObjectIdentifier(webView))) else { decisionHandler(.cancel); return }
        decisionHandler(.allow)
    }
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) { if webView === activeView { activity.startAnimating() } }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        if webView === activeView { activity.stopAnimating() }
        // Callback owns completion through window.close, or the user chooses Done.
    }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { showError(error, in: webView) }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { showError(error, in: webView) }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { webView.reload() }
    private func showError(_ error: Error, in failedView: WKWebView) {
        if failedView === activeView { activity.stopAnimating() }
        let ns = error as NSError
        guard ns.code != NSURLErrorCancelled, !(ns.domain == "WebKitErrorDomain" && ns.code == 102), presentedViewController == nil else { return }
        let alert = UIAlertController(title: "Sign-in could not load", message: error.localizedDescription, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Retry", style: .default) { [weak failedView] _ in failedView?.reload() })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { [weak self] _ in self?.finish() })
        present(alert, animated: true)
    }
    func webView(_ webView: WKWebView, contextMenuConfigurationForElement elementInfo: WKContextMenuElementInfo, completionHandler: @escaping (UIContextMenuConfiguration?) -> Void) { completionHandler(nil) }
    func webViewDidClose(_ closing: WKWebView) {
        guard closing !== webView else { finish(); return }
        var removed: Set<ObjectIdentifier> = [ObjectIdentifier(closing)]
        var changed = true
        while changed {
            changed = false
            for popup in popupViews where !removed.contains(ObjectIdentifier(popup)) {
                if let opener = openers[ObjectIdentifier(popup)], removed.contains(ObjectIdentifier(opener)) {
                    removed.insert(ObjectIdentifier(popup)); changed = true
                }
            }
        }
        let parent = openers[ObjectIdentifier(closing)]
        let activeWasRemoved = activeView.map { removed.contains(ObjectIdentifier($0)) } ?? false
        for popup in popupViews where removed.contains(ObjectIdentifier(popup)) {
            popup.stopLoading(); popup.removeFromSuperview()
            let key = ObjectIdentifier(popup)
            openers.removeValue(forKey: key); providers.removeValue(forKey: key); pinterestCreatedBlanks.remove(key)
        }
        popupViews.removeAll { removed.contains(ObjectIdentifier($0)) }
        if activeWasRemoved { reveal(parent ?? popupViews.last ?? webView) }
    }
    func webView(_ opener: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        guard !finished, Date() < expiry, popupViews.count < 3, let url = action.request.url,
              let source = action.sourceFrame.request.url,
              allowed(source, in: opener) || (source.absoluteString == "about:blank" && pinterestCreatedBlanks.contains(ObjectIdentifier(opener))) else { return nil }
        let childProvider = NavigationPolicy.providerTransition(url, initiator: source, isMainFrame: action.sourceFrame.isMainFrame,
            trustedBlank: pinterestCreatedBlanks.contains(ObjectIdentifier(opener))) ?? providers[ObjectIdentifier(opener)]
        guard NavigationPolicy.isPinterest(url) || url.absoluteString == "about:blank" || (childProvider.map { NavigationPolicy.isProviderPage(url, provider: $0) } ?? false) else { return nil }
        configuration.userContentController = WKUserContentController()
        let child = WKWebView(frame: .zero, configuration: configuration)
        configure(child)
        let key = ObjectIdentifier(child)
        openers[key] = opener
        if let childProvider { providers[key] = childProvider }
        if action.sourceFrame.isMainFrame && (NavigationPolicy.isPinterest(source) || pinterestCreatedBlanks.contains(ObjectIdentifier(opener))) { pinterestCreatedBlanks.insert(key) }
        popupViews.append(child)
        attach(child)
        reveal(child)
        if childProvider == .google { DispatchQueue.main.async { [weak self] in self?.explainGoogle() } }
        return child
    }
}
