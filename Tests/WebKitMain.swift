import Cocoa
import WebKit

@MainActor final class FixtureHandler: NSObject, WKURLSchemeHandler {
    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        if task.request.url?.path == "/oauth-callback" {
            let data = Data("<script>window.opener.postMessage('fixture-login-complete', '*'); window.close();</script>".utf8)
            task.didReceive(URLResponse(url: task.request.url!, mimeType: "text/html", expectedContentLength: data.count, textEncodingName: "utf-8"))
            task.didReceive(data); task.didFinish(); return
        }
        let html = """
        <!doctype html><html><head><meta name="viewport" content="width=device-width,maximum-scale=1,user-scalable=no"><style>input{font-size:12px}.pseudo::before{content:var(--label,'Promoted by Acme')}</style></head><body>
        <header id="chrome-top" style="position:fixed;top:0;left:0;width:100%;height:20px;background:rgb(10,20,30);z-index:100"></header><footer id="chrome-bottom" style="position:fixed;bottom:0;left:0;width:100%;height:20px;background:rgb(40,50,60);z-index:100"></footer><input id="field" type="email"><div data-test-id="promoted-pin" id="baseline">Sponsored</div>
        <div><div style="position:relative"><div data-grid-item="true" id="ad"><div data-test-pin-id="1"><span>Promoted by Acme</span></div></div>
        <div data-grid-item="true" id="organic"><div data-test-pin-id="2"><span>Quiet garden</span></div></div>
        <div data-grid-item="true" id="pseudo"><div data-test-pin-id="3"><a rel="nofollow"><div class="label" style="color:black"><div class="pseudo"></div></div></a></div></div></div></div>
        <div data-grid-item="true" id="sponsored"><div data-test-id="pin" data-test-pin-id="fixture-ad"><div data-test-id="pinrep-footer"><a rel=""><div>Fixture merchant</div><div><div>Sponsored</div></div></a></div></div></div>
        <div data-grid-item="true" id="nofollow-sponsored"><div data-test-id="pin" data-test-pin-id="nofollow-sponsored-ad"><div data-test-id="pinrep-footer"><a rel="nofollow"><div>Merchant</div><div><div>Sponsored</div></div></a></div></div></div>
        <div data-grid-item="true" id="aria-sponsored"><div data-test-id="pin" aria-label="Sponsored"><div>Merchant creative</div></div></div>
        <div data-grid-item="true" id="marker-sponsored"><div data-test-id="pin"><span data-testid="promoted-content">Merchant creative</span></div></div>
        <div data-grid-item="true" id="live-shape"><div data-test-id="pin"><div data-test-id="pinrep-footer"><a href="https://merchant.example/" rel=""><div><div><div>Merchant</div><div>Sponsored</div></div></div></a></div></div></div>
        <div data-grid-item="true" id="related-sponsored"><div data-test-id="pin"><div data-test-id="related-pins-name"><div>Merchant</div><div>Sponsored</div></div></div></div>
        <div data-grid-item="true" role="listitem" id="masonry-ad" aria-label="Sponsored" style="transform:translateX(0px) translateY(100px);height:40px"><div data-test-id="pin"></div></div>
        <div data-grid-item="true" role="listitem" id="masonry-after" style="transform:translateX(0px) translateY(141px);height:30px"><div data-test-id="pin"></div></div>
        <div id="ready-sheet"><h3>Woohoo! You're ready to go.</h3><div data-test-id="app-install-button"><button>Open app</button></div><div data-test-id="skip-app-install-button"><button>Continue in browser</button></div></div>
        <div data-grid-item="true" id="sponsored-title"><div data-test-id="pin" data-test-pin-id="fixture-organic"><h2>Sponsored</h2><div data-test-id="pinrep-footer"><a rel="nofollow"><div>Sponsored</div></a><a><div>Ordinary artist</div></a></div></div></div>
        <p id="ordinary">An article about Promoted by text</p></body></html>
        """
        let data = Data(html.utf8)
        task.didReceive(URLResponse(url: task.request.url!, mimeType: "text/html", expectedContentLength: data.count, textEncodingName: "utf-8"))
        task.didReceive(data)
        task.didFinish()
    }
    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}
}
@MainActor final class Harness: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    var window: NSWindow!
    var webView: WKWebView!
    var failures = 0
    var checks = 0
    var list: WKContentRuleList?
    var popup: WKWebView?
    var startedChecks = false
    var chromePalette: ChromePalette?
    func check(_ condition: Bool, _ message: String) {
        checks += 1
        print("\(condition ? "PASS" : "FAIL"): \(message)")
        if !condition { failures += 1 }
    }
    func run() async {
        do {
            let root = URL(fileURLWithPath: CommandLine.arguments[1])
            let source = try String(contentsOf: URL(fileURLWithPath: CommandLine.arguments[2]), encoding: .utf8)
            let selection = FilterStore.withLocalProtection(FilterParser.parse(source))
            let store = FilterStore(cacheDirectory: root.appendingPathComponent("build/FilterTestCache"))
            await store.prepare()
            await store.update(force: true)
            check(store.status.hasPrefix("Updated"), "online updater downloads and activates filters")
            check(store.selection.textRules.count >= 2, "online updater retains promoted label rules")
            check(store.selection.textRules.contains(FilterStore.localTextRules[0]), "online update retains local Sponsored matcher")
            let cachePath = root.appendingPathComponent("build/FilterTestCache/validated-filters.json")
            var oldCache = try JSONDecoder().decode(FilterStore.Cache.self, from: Data(contentsOf: cachePath)).selection
            oldCache.textRules.removeAll { FilterStore.localTextRules.contains($0) }
            try JSONEncoder().encode(FilterStore.Cache(selection: oldCache, updated: Date())).write(to: cachePath, options: .atomic)
            let cacheReader = FilterStore(cacheDirectory: root.appendingPathComponent("build/FilterTestCache"))
            await cacheReader.prepare()
            check(cacheReader.selection.textRules.contains(FilterStore.localTextRules[0]), "fresh cached rules receive local Sponsored matcher")
            list = try await store.compile(selection)
            check(list != nil, "actual WebKit compiles maintained Pinterest rules")
            let config = WKWebViewConfiguration()
            config.websiteDataStore = .nonPersistent()
            config.preferences.javaScriptCanOpenWindowsAutomatically = true
            config.setURLSchemeHandler(FixtureHandler(), forURLScheme: "pinterest-fixture")
            let data = try JSONEncoder().encode(selection.textRules)
            let textRules = try JSONSerialization.jsonObject(with: data)
            let payload: [String: Any] = ["hosts": NavigationPolicy.pinterestHosts, "cosmeticRules": try JSONSerialization.jsonObject(with: JSONEncoder().encode(selection.cosmeticRules)), "textRules": textRules, "chromeHandler": "pageChrome", "filteringEnabled": true]
            let json = String(data: try JSONSerialization.data(withJSONObject: payload), encoding: .utf8)!
            let script = try String(contentsOf: root.appendingPathComponent("PinterestClean/Resources/native.js"), encoding: .utf8)
            config.userContentController.add(self, contentWorld: .world(name: "PinterestCleanPresentation"), name: "pageChrome")
            config.userContentController.addUserScript(WKUserScript(source: "window.__pinterestCleanConfig = \(json);\n" + script, injectionTime: .atDocumentStart, forMainFrameOnly: true, in: .world(name: "PinterestCleanPresentation")))
            webView = WKWebView(frame: NSRect(x: 0, y: 0, width: 390, height: 844), configuration: config)
            webView.navigationDelegate = self
            webView.uiDelegate = self
            window = NSWindow(contentRect: webView.frame, styleMask: [.titled], backing: .buffered, defer: false)
            window.contentView = webView
            webView.load(URLRequest(url: URL(string: "pinterest-fixture://www.pinterest.com/")!))
        } catch { print("FAIL: \(error)"); exit(1) }
    }
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        chromePalette = ChromePalette(message.body)
    }
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        let child = WKWebView(frame: .zero, configuration: configuration)
        child.uiDelegate = self
        popup = child
        return child
    }
    func webViewDidClose(_ webView: WKWebView) {
        resumeAuthenticationOpener(self.webView, reason: .windowClosed)
        popup = nil
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard webView === self.webView, !startedChecks else { return }
        startedChecks = true
        Task { @MainActor in
            do {
                try await Task.sleep(nanoseconds: 400_000_000)
                for (expression, name) in [
                    ("parseFloat(getComputedStyle(document.querySelector('#field')).fontSize) >= 16", "input minimum 16px"),
                    ("document.querySelector('meta[name=viewport]').content.includes('user-scalable=no') && document.querySelector('meta[name=viewport]').content.includes('maximum-scale=1') && document.querySelector('meta[name=viewport]').content.includes('minimum-scale=1')", "browser viewport locked to 1x"),
                    ("document.querySelector('meta[name=viewport]').content.includes('viewport-fit=cover')", "edge viewport"),
                    ("getComputedStyle(document.querySelector('#baseline')).display === 'none'", "baseline ad hidden"),
                    ("getComputedStyle(document.querySelector('#ad')).display === 'none'", "maintained promoted label hidden"),
                    ("getComputedStyle(document.querySelector('#pseudo')).display === 'none'", "maintained CSS pseudo-label hidden"),
                    ("getComputedStyle(document.querySelector('#organic')).display !== 'none'", "organic pin retained"),
                    ("getComputedStyle(document.querySelector('#sponsored')).display === 'none'", "observed sponsored profile-footer card hidden"),
                    ("getComputedStyle(document.querySelector('#nofollow-sponsored')).display === 'none'", "nofollow sponsored card hidden"),
                    ("getComputedStyle(document.querySelector('#aria-sponsored')).display === 'none'", "aria sponsored card hidden"),
                    ("getComputedStyle(document.querySelector('#marker-sponsored')).display === 'none'", "generic promoted marker card hidden"),
                    ("getComputedStyle(document.querySelector('#live-shape')).display === 'none'", "live sponsored footer shape hidden"),
                    ("getComputedStyle(document.querySelector('#related-sponsored')).display === 'none'", "related sponsored label hidden"),
                    ("document.querySelector('#masonry-after').style.transform.includes('translateY(100px)')", "masonry reflows after hidden card"),
                    ("getComputedStyle(document.querySelector('#ready-sheet')).display === 'none'", "Pinterest app-install sheet hidden"),
                    ("getComputedStyle(document.querySelector('#sponsored-title')).display !== 'none'", "ordinary Sponsored title retained"),
                    ("getComputedStyle(document.querySelector('#ordinary')).display !== 'none'", "ordinary article text retained")
                ] { check((try await webView.evaluateJavaScript(expression) as? Bool) == true, name) }
                let debugMatches = await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
                    webView.evaluateJavaScript("window.__pinterestCleanFilterDebug?.enabled === true && window.__pinterestCleanFilterDebug.cosmeticMatches >= 1 && window.__pinterestCleanFilterDebug.textMatches >= 3 && window.__pinterestCleanFilterDebug.hiddenMatches >= 4", in: nil, in: .world(name: "PinterestCleanPresentation")) { result in
                        continuation.resume(returning: (try? result.get() as? Bool) == true)
                    }
                }
                check(debugMatches, "filter debugger reports live cosmetic and text-rule matches")
                check(chromePalette?.top == ChromeColor([10,20,30]), "top edge colour reported to native chrome")
                check(chromePalette?.bottom == ChromeColor([40,50,60]), "bottom edge colour reported independently")
                _ = try await webView.evaluateJavaScript("document.querySelector('#chrome-top').style.background='rgb(70,80,90)'; document.querySelector('#chrome-bottom').style.background='rgb(100,110,120)'; true;")
                try await Task.sleep(nanoseconds: 300_000_000)
                check(chromePalette?.top == ChromeColor([70,80,90]) && chromePalette?.bottom == ChromeColor([100,110,120]), "native tint follows theme changes")
                _ = try await webView.evaluateJavaScript("document.body.style.background='white'; const header=document.querySelector('#chrome-top'); header.style.background='transparent'; header.style.opacity='0.5'; header.innerHTML='<div style=\"background:black;width:100%;height:100%\"></div>'; true;")
                try await Task.sleep(nanoseconds: 300_000_000)
                check(chromePalette?.top == ChromeColor([128,128,128]), "translucent ancestor composites child as a group")
                check(chromePalette?.top.usesLightContent == false, "translucent header selects correct status contrast")
                _ = try await webView.evaluateJavaScript("document.querySelector('#ad span').textContent='Organic pin reused'; let card=document.createElement('div'); card.id='later'; card.setAttribute('data-test-id','promoted-pin'); document.body.appendChild(card); true;")
                try await Task.sleep(nanoseconds: 400_000_000)
                check((try await webView.evaluateJavaScript("getComputedStyle(document.querySelector('#ad')).display !== 'none'") as? Bool) == true, "virtualized former ad restored")
                check((try await webView.evaluateJavaScript("getComputedStyle(document.querySelector('#later')).display === 'none'") as? Bool) == true, "dynamic ad hidden")
                _ = try await webView.evaluateJavaScript("document.querySelector('#pseudo .pseudo').style.setProperty('--label', '\"Organic label\"'); true;")
                try await Task.sleep(nanoseconds: 300_000_000)
                check((try await webView.evaluateJavaScript("getComputedStyle(document.querySelector('#pseudo')).display !== 'none'") as? Bool) == true, "attribute-only former ad restored")
                await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                    webView.evaluateJavaScript("window.__pinterestCleanUpdate({hosts: ['www.pinterest.com'], cosmeticRules: [], textRules: []}); true;", in: nil, in: .world(name: "PinterestCleanPresentation")) { result in
                        if case .success = result { self.check(true, "isolated-world update call succeeds") }
                        else { self.check(false, "isolated-world update call succeeds") }
                        continuation.resume()
                    }
                }
                try await Task.sleep(nanoseconds: 300_000_000)
                check((try await webView.evaluateJavaScript("getComputedStyle(document.querySelector('#later')).display !== 'none'") as? Bool) == true, "live rules update without page reload")
                _ = try await webView.evaluateJavaScript("document.querySelector('#field').value='draft@example.invalid'; window.addEventListener('message', event => { if(event.data==='fixture-login-complete') setTimeout(() => document.body.dataset.authCompleted='true',400); }); window.open('/oauth-callback'); true;")
                try await Task.sleep(nanoseconds: 1_200_000_000)
                check((try await webView.evaluateJavaScript("document.body.dataset.authCompleted === 'true'") as? Bool) == true, "popup close preserves async Pinterest callback")
                check((try await webView.evaluateJavaScript("document.querySelector('#field').value === 'draft@example.invalid'") as? Bool) == true, "popup close preserves opener form state")
                print("\(checks - failures)/\(checks) WebKit checks passed")
                exit(failures == 0 ? 0 : 1)
            } catch { print("FAIL: \(error)"); exit(1) }
        }
    }
}
@main struct Main {
    @MainActor static func main() {
        let application = NSApplication.shared
        application.setActivationPolicy(.accessory)
        let harness = Harness()
        Task { await harness.run() }
        // Fail rather than hang if a WebKit subprocess cannot load.
        Timer.scheduledTimer(withTimeInterval: 45, repeats: false) { _ in print("FAIL: WebKit harness timed out"); exit(1) }
        application.run()
        _ = harness
    }
}
