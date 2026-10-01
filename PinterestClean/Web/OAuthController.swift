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
    var onFinish: ((AuthExitReason) -> Void)?
    private var returnTracker = AuthReturnTracker<ObjectIdentifier, ObjectIdentifier>()

    init(configuration: WKWebViewConfiguration, provider: AuthProvider?) {
        // Keep WebKit's supplied configuration and opener; strip only app rules.
        configuration.userContentController = WKUserContentController()
        webView = PinterestWebView(frame: .zero, configuration: configuration)
        super.init(nibName: nil, bundle: nil)
        if let provider { providers[ObjectIdentifier(webView)] = provider; returnTracker.providerAttempt(in: ObjectIdentifier(webView)) }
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
            UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak self] _ in self?.finish(.done) }),
            UIBarButtonItem(customView: activity)
        ]
        attach(webView)
        timer = Timer.scheduledTimer(withTimeInterval: 600, repeats: false) { [weak self] _ in Task { @MainActor in self?.finish() } }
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
    func finish(_ reason: AuthExitReason = .cancelled) {
        guard !finished else { return }
        finished = true
        timer?.invalidate()
        ([webView] + popupViews).forEach { $0.stopLoading() }
        onFinish?(reason)
    }
    private func markProviderAttempt(in target: WKWebView, startsNewFlow: Bool = true) {
        var ancestors: [ObjectIdentifier] = []
        var parent = openers[ObjectIdentifier(target)]
        while let current = parent {
            ancestors.append(ObjectIdentifier(current))
            parent = openers[ObjectIdentifier(current)]
        }
        returnTracker.providerAttempt(in: ObjectIdentifier(target), ancestors: ancestors, startsNewFlow: startsNewFlow)
    }
    private func allowed(_ url: URL, in target: WKWebView) -> Bool {
        NavigationPolicy.isPinterest(url) || (providers[ObjectIdentifier(target)].map { NavigationPolicy.isProviderPage(url, provider: $0) } ?? false)
    }
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard !finished, Date() < expiry, let url = action.request.url else { decisionHandler(.cancel); return }
        let key = ObjectIdentifier(webView)
        if action.targetFrame?.isMainFrame == true { returnTracker.willNavigate(in: key, to: url) }
        if action.targetFrame == nil {
            let transition = NavigationPolicy.providerTransition(url, initiator: action.sourceFrame.request.url,
                isMainFrame: action.sourceFrame.isMainFrame, trustedBlank: pinterestCreatedBlanks.contains(key), topLevelURL: webView.url)
            let blank = url.absoluteString == "about:blank" && pinterestCreatedBlanks.contains(key)
            decisionHandler(transition != nil || blank || allowed(url, in: webView) ? .allow : .cancel)
            return
        }
        if url.absoluteString == "about:blank", pinterestCreatedBlanks.contains(key) { decisionHandler(.allow); return }
        if NavigationPolicy.isPinterest(url) { decisionHandler(.allow); return }
        if action.targetFrame?.isMainFrame == true, let found = NavigationPolicy.providerTransition(url, initiator: action.sourceFrame.request.url,
            isMainFrame: action.sourceFrame.isMainFrame, trustedBlank: pinterestCreatedBlanks.contains(key), topLevelURL: webView.url) {
            // Provider context belongs to this view, never to its opener/siblings.
            let startsNewFlow = providers[key] != found || NavigationPolicy.isAuthInitiator(action.sourceFrame.request.url, sourceIsMainFrame: action.sourceFrame.isMainFrame, topLevelURL: webView.url)
            providers[key] = found
            markProviderAttempt(in: webView, startsNewFlow: startsNewFlow)
        }
        let permitted = NavigationPolicy.allowsAuthFrame(url, isMainFrame: action.targetFrame?.isMainFrame ?? true, topLevelURL: webView.url, provider: providers[key], trustedBlank: pinterestCreatedBlanks.contains(key))
        decisionHandler(permitted ? .allow : .cancel)
    }
    func webView(_ webView: WKWebView, decidePolicyFor response: WKNavigationResponse, decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        guard !finished, Date() < expiry, response.canShowMIMEType, let url = response.response.url,
              NavigationPolicy.allowsAuthFrame(url, isMainFrame: response.isForMainFrame, topLevelURL: webView.url, provider: providers[ObjectIdentifier(webView)], trustedBlank: pinterestCreatedBlanks.contains(ObjectIdentifier(webView))) else { decisionHandler(.cancel); return }
        decisionHandler(.allow)
    }
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        if let navigation { returnTracker.didStart(in: ObjectIdentifier(webView), navigation: ObjectIdentifier(navigation)) }
        if webView === activeView { activity.startAnimating() }
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        if webView === activeView { activity.stopAnimating() }
        // A callback/resource document must keep running. Transfer only a fully
        // loaded first-party content page after a provider attempt.
        if let navigation, let url = returnTracker.didFinish(in: ObjectIdentifier(webView), navigation: ObjectIdentifier(navigation), url: webView.url) {
            finish(.returnedToPinterest(url))
        }
    }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { if let navigation { returnTracker.failed(navigation: ObjectIdentifier(navigation)) }; showError(error, in: webView) }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { if let navigation { returnTracker.failed(navigation: ObjectIdentifier(navigation)) }; showError(error, in: webView) }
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
        guard closing !== webView else { finish(.windowClosed); return }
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
            openers.removeValue(forKey: key); providers.removeValue(forKey: key); pinterestCreatedBlanks.remove(key); returnTracker.remove(view: key)
        }
        popupViews.removeAll { removed.contains(ObjectIdentifier($0)) }
        if activeWasRemoved { reveal(parent ?? popupViews.last ?? webView) }
    }
    func webView(_ opener: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        guard !finished, Date() < expiry, popupViews.count < 3, let url = action.request.url,
              let source = action.sourceFrame.request.url,
              allowed(source, in: opener) || NavigationPolicy.isAuthInitiator(source, sourceIsMainFrame: action.sourceFrame.isMainFrame, topLevelURL: opener.url) || (source.absoluteString == "about:blank" && pinterestCreatedBlanks.contains(ObjectIdentifier(opener))) else { return nil }
        let transition = NavigationPolicy.providerTransition(url, initiator: source, isMainFrame: action.sourceFrame.isMainFrame,
            trustedBlank: pinterestCreatedBlanks.contains(ObjectIdentifier(opener)), topLevelURL: opener.url)
        let childProvider = transition ?? providers[ObjectIdentifier(opener)]
        guard NavigationPolicy.isPinterest(url) || url.absoluteString == "about:blank" || (childProvider.map { NavigationPolicy.isProviderPage(url, provider: $0) } ?? false) else { return nil }
        configuration.userContentController = WKUserContentController()
        let child = PinterestWebView(frame: .zero, configuration: configuration)
        configure(child)
        let key = ObjectIdentifier(child)
        openers[key] = opener
        if let childProvider { providers[key] = childProvider; markProviderAttempt(in: child, startsNewFlow: transition != nil) }
        if NavigationPolicy.canOpenAuthBlank(initiator: source, sourceIsMainFrame: action.sourceFrame.isMainFrame, topLevelURL: opener.url) || (action.sourceFrame.isMainFrame && pinterestCreatedBlanks.contains(ObjectIdentifier(opener))) { pinterestCreatedBlanks.insert(key) }
        popupViews.append(child)
        attach(child)
        reveal(child)
        return child
    }
}
