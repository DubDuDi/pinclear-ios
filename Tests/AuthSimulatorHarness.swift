import UIKit
import WebKit

// A separate, credential-free fixture app. It never opens Google or Pinterest.
@main final class AuthFixtureAppDelegate: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication, configurationForConnecting session: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        UISceneConfiguration(name: "AuthFixture", sessionRole: session.role)
    }
}
final class AuthFixtureSceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: scene)
        window.rootViewController = AuthFixtureController()
        self.window = window
        window.makeKeyAndVisible()
    }
}
final class AuthFixtureHandler: NSObject, WKURLSchemeHandler {
    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        let url = task.request.url!
        let html: String
        if url.path == "/slow-resource" {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                let data = Data("<svg xmlns='http://www.w3.org/2000/svg' width='1' height='1'/>".utf8)
                task.didReceive(URLResponse(url: url, mimeType: "image/svg+xml", expectedContentLength: data.count, textEncodingName: "utf-8"))
                task.didReceive(data); task.didFinish()
            }
            return
        }
        if url.path.hasPrefix("/gsi/") {
            html = """
            <script>
            addEventListener('message', e => {
              if(e.data === 'begin') { const popup=window.open('about:blank'); setTimeout(() => popup.location='pinterest-fixture://accounts.google.com/o/oauth2/v2/auth',50); }
              if(e.data === 'fixture-result') parent.postMessage('fixture-result','*');
            });
            parent.postMessage('gis-ready','*');
            </script>
            """
        } else if url.path.hasPrefix("/o/oauth2/") {
            html = "<script>opener.postMessage('fixture-result','*'); window.close();</script>"
        } else {
            html = """
            <html><body><input id="field" value="draft@example.invalid"><img src="pinterest-fixture://www.pinterest.com/slow-resource"><iframe src="pinterest-fixture://accounts.google.com/gsi/button"></iframe>
            <script>
            addEventListener('message', e => {
              if(e.data === 'gis-ready') { document.body.dataset.frameReady='true'; document.querySelector('iframe').contentWindow.postMessage('begin','*'); }
              if(e.data === 'fixture-result') setTimeout(() => document.body.dataset.authCompleted='true',400);
            });
            </script></body></html>
            """
        }
        let data = Data(html.utf8)
        task.didReceive(URLResponse(url: url, mimeType: "text/html", expectedContentLength: data.count, textEncodingName: "utf-8"))
        task.didReceive(data); task.didFinish()
    }
    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}
}
@MainActor final class AuthFixtureController: UIViewController, WKNavigationDelegate, WKUIDelegate {
    private var mainView: WKWebView!
    private var popup: WKWebView?
    private var started = false
    private var checks = 0
    private var failures = 0
    private var popupClosed = false
    private var providerSelected = false
    private var actionGates = 0
    private var responseGates = 0
    private var trustedBlanks = Set<ObjectIdentifier>()
    private var providers: [ObjectIdentifier: AuthProvider] = [:]
    private var returns = AuthReturnTracker<ObjectIdentifier, ObjectIdentifier>()
    private var oldFinishIgnored = false
    private var redirectView: WKWebView?
    private var redirectContinuation: CheckedContinuation<Void, Never>?
    private var redirectStarts = 0
    private var sawHTTPRedirect = false
    override func viewDidLoad() {
        super.viewDidLoad()
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.preferences.javaScriptCanOpenWindowsAutomatically = true
        config.setURLSchemeHandler(AuthFixtureHandler(), forURLScheme: "pinterest-fixture")
        mainView = WKWebView(frame: view.bounds, configuration: config)
        mainView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        mainView.navigationDelegate = self
        mainView.uiDelegate = self
        view.addSubview(mainView)
        mainView.load(URLRequest(url: URL(string: "pinterest-fixture://www.pinterest.com/pin/fixture/")!))
        Timer.scheduledTimer(withTimeInterval: 25, repeats: false) { _ in
            print("FAIL: simulator auth fixture timed out"); exit(1)
        }
    }
    private func check(_ condition: Bool, _ name: String) {
        checks += 1; if !condition { failures += 1 }
        print("\(condition ? "PASS" : "FAIL"): \(name)")
    }
    private func httpsFixtureURL(_ url: URL?) -> URL? {
        guard let url else { return nil }
        if url.absoluteString == "about:blank" { return url }
        if url.host == "127.0.0.1" {
            return URL(string: url.path == "/provider" ? "https://accounts.google.com/o/oauth2/v2/auth" : "https://www.pinterest.com/")
        }
        guard var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        components.scheme = "https"
        return components.url
    }
    func webView(_ webView: WKWebView, createWebViewWith config: WKWebViewConfiguration, for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        check(!action.sourceFrame.isMainFrame, "Google widget popup originates in an iframe")
        check(mainView.isLoading, "popup opens while older content navigation is loading")
        let permitted = NavigationPolicy.canOpenAuthBlank(initiator: httpsFixtureURL(action.sourceFrame.request.url), sourceIsMainFrame: action.sourceFrame.isMainFrame, topLevelURL: httpsFixtureURL(mainView.url))
        check(permitted && action.request.url?.absoluteString == "about:blank", "production blank-first GIS popup gate accepts trusted iframe")
        guard permitted else { return nil }
        let child = WKWebView(frame: CGRect(x: -500, y: 0, width: 390, height: 600), configuration: config)
        child.uiDelegate = self
        child.navigationDelegate = self
        trustedBlanks.insert(ObjectIdentifier(child))
        popup = child
        view.addSubview(child)
        return child
    }
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = httpsFixtureURL(action.request.url) else { decisionHandler(.cancel); return }
        actionGates += 1
        let key = ObjectIdentifier(webView)
        if action.targetFrame?.isMainFrame == true { returns.willNavigate(in: key, to: url) }
        if webView === mainView {
            let frame = NavigationPolicy.allowsPinterestFrame(url, isMainFrame: action.targetFrame?.isMainFrame ?? true, topLevelURL: httpsFixtureURL(mainView.url))
            let blank = action.targetFrame == nil && url.absoluteString == "about:blank" && NavigationPolicy.canOpenAuthBlank(initiator: httpsFixtureURL(action.sourceFrame.request.url), sourceIsMainFrame: action.sourceFrame.isMainFrame, topLevelURL: httpsFixtureURL(mainView.url))
            decisionHandler(frame || blank ? .allow : .cancel)
        } else {
            print("FIXTURE_NAV: target=\(url.absoluteString) source=\(action.sourceFrame.request.url?.absoluteString ?? "nil") sourceMain=\(action.sourceFrame.isMainFrame) top=\(webView.url?.absoluteString ?? "nil") trustedBlank=\(trustedBlanks.contains(key))")
            if action.targetFrame?.isMainFrame == true,
               let found = NavigationPolicy.providerTransition(url, initiator: httpsFixtureURL(action.sourceFrame.request.url), isMainFrame: action.sourceFrame.isMainFrame, trustedBlank: trustedBlanks.contains(key), topLevelURL: httpsFixtureURL(webView.url)) {
                providers[key] = found
                providerSelected = found == .google
                returns.providerAttempt(in: key, ancestors: [ObjectIdentifier(mainView)])
            }
            let permitted = NavigationPolicy.allowsAuthFrame(url, isMainFrame: action.targetFrame?.isMainFrame ?? true, topLevelURL: httpsFixtureURL(webView.url), provider: providers[key], trustedBlank: trustedBlanks.contains(key))
            decisionHandler(permitted ? .allow : .cancel)
        }
    }
    func webView(_ webView: WKWebView, decidePolicyFor response: WKNavigationResponse, decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        guard let url = httpsFixtureURL(response.response.url) else { decisionHandler(.cancel); return }
        responseGates += 1
        let key = ObjectIdentifier(webView)
        let permitted = webView === mainView
            ? NavigationPolicy.allowsPinterestFrame(url, isMainFrame: response.isForMainFrame, topLevelURL: httpsFixtureURL(mainView.url))
            : NavigationPolicy.allowsAuthFrame(url, isMainFrame: response.isForMainFrame, topLevelURL: httpsFixtureURL(webView.url), provider: providers[key], trustedBlank: trustedBlanks.contains(key))
        decisionHandler(permitted && response.canShowMIMEType ? .allow : .cancel)
    }
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        if webView === redirectView { redirectStarts += 1 }
        if let navigation { returns.didStart(in: ObjectIdentifier(webView), navigation: ObjectIdentifier(navigation)) }
    }
    func webView(_ webView: WKWebView, didReceiveServerRedirectForProvisionalNavigation navigation: WKNavigation!) {
        if webView === redirectView { sawHTTPRedirect = true }
    }
    private func runHTTPRedirectFixture() async {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        let redirect = WKWebView(frame: CGRect(x: -500, y: 0, width: 390, height: 600), configuration: config)
        redirect.navigationDelegate = self
        redirectView = redirect
        view.addSubview(redirect)
        let key = ObjectIdentifier(redirect)
        providers[key] = .google
        returns.providerAttempt(in: key)
        let data = try! Data(contentsOf: Bundle.main.url(forResource: "redirect-fixture", withExtension: "plist")!)
        let options = try! PropertyListSerialization.propertyList(from: data, format: nil) as! [String: String]
        await withCheckedContinuation { continuation in
            redirectContinuation = continuation
            redirect.load(URLRequest(url: URL(string: options["baseURL"]! + "/provider")!))
        }
    }
    func webViewDidClose(_ webView: WKWebView) {
        popupClosed = true
        webView.stopLoading()
        let key = ObjectIdentifier(webView)
        trustedBlanks.remove(key); providers.removeValue(forKey: key); returns.remove(view: key)
        resumeAuthenticationOpener(mainView, reason: .windowClosed)
        popup?.removeFromSuperview(); popup = nil
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        if webView === redirectView, let navigation {
            let completed = returns.didFinish(in: ObjectIdentifier(webView), navigation: ObjectIdentifier(navigation), url: httpsFixtureURL(webView.url))
            check(redirectStarts == 1, "HTTP redirect uses one provisional navigation")
            check(sawHTTPRedirect, "WebKit observes actual HTTP server redirect")
            check(completed?.absoluteString == "https://www.pinterest.com/", "same provider navigation completes on safe Pinterest content")
            redirectContinuation?.resume(); redirectContinuation = nil
            return
        }
        if let navigation, webView === mainView {
            oldFinishIgnored = providerSelected && returns.didFinish(in: ObjectIdentifier(webView), navigation: ObjectIdentifier(navigation), url: httpsFixtureURL(webView.url)) == nil
        }
        guard webView === mainView, !started else { return }
        started = true
        Task { @MainActor in
            do {
                try await Task.sleep(nanoseconds: 250_000_000)
                check((try await mainView.evaluateJavaScript("document.body.dataset.frameReady==='true'") as? Bool) == true, "identity iframe loaded")
                try await Task.sleep(nanoseconds: 250_000_000)
                check(popupClosed, "provider popup closes")
                check((try await mainView.evaluateJavaScript("document.body.dataset.authCompleted==='true'") as? Bool) == true, "iframe forwards callback and async Pinterest completion survives")
                check((try await mainView.evaluateJavaScript("document.querySelector('#field').value==='draft@example.invalid'") as? Bool) == true, "opener is preserved without reload")
                check(providerSelected, "blank popup transitions into the scoped Google provider")
                check(actionGates >= 4, "production action gates exercised on main, iframe and popup")
                check(responseGates >= 3, "production response gates exercised on main, iframe and provider")
                check(oldFinishIgnored, "late content finish cannot complete newer sign-in")
                await runHTTPRedirectFixture()
                print("AUTH_SIM_RESULT: \(checks - failures)/\(checks) checks passed")
                exit(failures == 0 ? 0 : 1)
            } catch { print("FAIL: \(error)"); exit(1) }
        }
    }
}
