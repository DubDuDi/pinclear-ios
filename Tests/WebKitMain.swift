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
        <!doctype html><html><head><meta name="viewport" content="width=device-width,maximum-scale=1,user-scalable=no"><style>input{font-size:12px}.pseudo::before{content:var(--label,'Promoted by Acme')}</style></head><body><main id="page-root">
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
        <div data-grid-item="true" id="temu-domain-ad"><a href="https://www.temu.com/sa/product">Temu placement</a></div>
        <div data-grid-item="true" id="temu-parameter-ad"><a href="https://merchant.example/item?_x_ads_channel=pinterest&amp;_x_vst_scene=adg&amp;adg_ctx=fixture">Shopping placement</a></div>
        <div data-grid-item="true" id="daellia-ad"><a href="https://daellia.com/products/fixture">Daellia placement</a></div>
        <div data-grid-item="true" id="taazur-ad"><a href="https://taazur-aldarb.sa/fixture">Taazur placement</a></div>
        <div data-grid-item="true" id="arabianoud-ad"><a href="https://sa.arabianoud.com/en/fixture">Arabian Oud placement</a></div>
        <div data-grid-item="true" id="tanatel-ad"><a href="https://tanatel.com.sa/fixture">Tanatel placement</a></div>
        <div data-grid-item="true" id="archifolio-ad"><a href="https://archifol.io/fixture">Archifolio placement</a></div>
        <div data-grid-item="true" id="doubleclick-ad"><a href="https://ad.doubleclick.net/ddm/trackclk/fixture">Tracked placement</a></div>
        <div data-grid-item="true" id="ordinary-external"><a href="https://example.org/article">Ordinary external pin</a></div>
        <div data-grid-item="true" id="cosmetic-ad-cell"><div id="cosmetic-only-label">Paid placement</div></div>
        <div role="list" id="masonry-list" style="height:2000px;position:relative">
        <div data-grid-item="true" role="listitem" id="masonry-ad" aria-label="Sponsored" style="position:absolute;transform:translateX(0px) translateY(100px);height:40px"><div data-test-id="pin"></div></div>
        <div data-grid-item="true" role="listitem" id="masonry-after" style="position:absolute;transform:translateX(0px) translateY(141px);height:30px"><div data-test-id="pin"></div></div>
        <div data-grid-item="true" role="listitem" id="masonry-other-column" style="position:absolute;transform:translateX(200px) translateY(141px);height:30px">Organic</div>
        <div data-grid-item="true" role="listitem" id="lazy-masonry-ad" aria-label="Sponsored" style="position:absolute;transform:translateX(300px) translateY(100px);height:40px"><div data-test-id="pin"></div></div>
        <div data-grid-item="true" role="listitem" id="lazy-masonry-card" style="position:absolute;transform:translateX(300px) translateY(900px);height:120px"><img id="lazy-masonry-image" alt="fixture" data-src="data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='16' height='16'%3E%3Crect width='16' height='16' fill='green'/%3E%3C/svg%3E" style="width:100%;height:100%"></div></div>
        <div role="list" id="second-masonry-list" style="height:2000px;position:relative"><div data-grid-item="true" role="listitem" id="second-masonry-card" style="position:absolute;transform:translateX(0px) translateY(141px);height:30px">Organic</div></div>
        <div id="ready-sheet" style="position:fixed;inset:0;z-index:300;background:Canvas"><div>Woohoo! You're ready to go.</div><div data-test-id="app-install-button"><button>Open app</button></div><div data-test-id="skip-app-install-button"><button>Continue in browser</button></div></div>
        <div role="dialog" id="app-conversion-dialog"><div data-test-id="mobile-modal-mask-overlay" id="app-conversion-backdrop" style="position:fixed;inset:0;background:rgba(0,0,0,0.5)"></div><div data-test-id="mobile-signup-mask"><div data-test-id="appUpsell-iframe"><div data-test-id="appUpsell-continue"><button onclick="document.body.dataset.appConversionDismissed='true'">Continue browsing</button></div><h3>Pinterest is better on the app</h3><button>Open app</button></div></div></div>
        <div role="dialog" id="login-dialog"><div data-test-id="mobile-modal-mask-overlay" id="login-backdrop">Login backdrop</div><div data-test-id="mobile-signup-mask" id="login-mask"><h3>Log in to Pinterest</h3><button>Continue with Google</button></div></div>
        <p id="ordinary-app-text">An article explaining why Pinterest is better on the app.</p>
        <div data-layout-shift-boundary-id="PageContainer" style="position:relative"><div data-test-id="header" id="search-header" style="position:absolute;top:0;height:64px"><input data-test-id="search-input" id="search-field" placeholder="Search"></div><div data-test-id="default-tab" id="search-page"><div data-test-id="search-story-suggestions-container" id="search-hero"><div data-test-id="carousel-bubble-wrapper-slp_immersive_header"><a href="/editorialsponsorships/fixture">Featured sponsored topic</a></div><div data-test-id="carousel-bubble-wrapper-slp_immersive_header-dots">Carousel dots</div></div><div data-test-id="search-story-suggestions-container" id="ordinary-search-suggestion"><a href="/search/pins/?q=organic">Ideas for you</a></div></div></div>
        <div data-grid-item="true" id="sponsored-title"><div data-test-id="pin" data-test-pin-id="fixture-organic"><h2>Sponsored</h2><div data-test-id="pinrep-footer"><a rel="nofollow"><div>Sponsored</div></a><a><div>Ordinary artist</div></a></div></div></div>
        <p id="ordinary">An article about Promoted by text</p></main><script>window.addEventListener('scroll',()=>{const image=document.querySelector('#lazy-masonry-image');if(image&&!image.getAttribute('src')){const rect=image.getBoundingClientRect();if(rect.bottom>0&&rect.top<innerHeight)image.src=image.dataset.src;}});</script></body></html>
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
    var requestedBrowserContinuation = false
    var readyMessages = 0
    func check(_ condition: Bool, _ message: String) {
        checks += 1
        print("\(condition ? "PASS" : "FAIL"): \(message)")
        if !condition { failures += 1 }
    }
    func presentationValue(_ script: String) async -> Any? {
        await withCheckedContinuation { continuation in
            webView.evaluateJavaScript(script, in: nil, in: .world(name: "PinterestCleanPresentation")) { result in
                continuation.resume(returning: try? result.get())
            }
        }
    }
    func run() async {
        do {
            let root = URL(fileURLWithPath: CommandLine.arguments[1])
            let source = try String(contentsOf: URL(fileURLWithPath: CommandLine.arguments[2]), encoding: .utf8)
            var selection = FilterStore.withLocalProtection(FilterParser.parse(source))
            selection.add("#cosmetic-only-label")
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
            check(cacheReader.selection.textRules.contains(FilterStore.localTextRules[0]), "cached cosmetic protection is ready before asynchronous preparation")
            await cacheReader.prepare()
            check(cacheReader.selection.textRules.contains(FilterStore.localTextRules[0]), "fresh cached rules receive local Sponsored matcher")
            list = try await store.compile(selection)
            check(list != nil, "actual WebKit compiles maintained Pinterest rules")
            let cachedList = try await store.compile(selection)
            check(cachedList.identifier == list?.identifier, "unchanged rule content reuses its compiled cache identity")
            var differentSelection = selection
            differentSelection.add("#a-different-fixture-rule")
            let differentList = try await store.compile(differentSelection)
            check(differentList.identifier != cachedList.identifier, "changed rules cannot reuse an unrelated compiled cache entry")
            let config = WKWebViewConfiguration()
            config.websiteDataStore = .nonPersistent()
            config.preferences.javaScriptCanOpenWindowsAutomatically = true
            config.setURLSchemeHandler(FixtureHandler(), forURLScheme: "pinterest-fixture")
            let data = try JSONEncoder().encode(selection.textRules)
            let textRules = try JSONSerialization.jsonObject(with: data)
            let payload: [String: Any] = ["hosts": NavigationPolicy.pinterestHosts, "cosmeticRules": try JSONSerialization.jsonObject(with: JSONEncoder().encode(selection.cosmeticRules)), "textRules": textRules, "chromeHandler": "pageChrome", "continueHandler": "continueInBrowser", "filteringEnabled": true]
            let json = String(data: try JSONSerialization.data(withJSONObject: payload), encoding: .utf8)!
            let script = try String(contentsOf: root.appendingPathComponent("PinterestClean/Resources/native.js"), encoding: .utf8)
            check(!script.contains("lastScrollAt = performance.now(); scheduleChrome();"), "scroll listener cannot schedule native chrome resampling")
            config.userContentController.add(self, contentWorld: .world(name: "PinterestCleanPresentation"), name: "pageChrome")
            config.userContentController.add(self, contentWorld: .world(name: "PinterestCleanPresentation"), name: "continueInBrowser")
            config.userContentController.addUserScript(WKUserScript(source: "window.__pinterestCleanConfig = \(json);\n" + script, injectionTime: .atDocumentStart, forMainFrameOnly: true, in: .world(name: "PinterestCleanPresentation")))
            webView = WKWebView(frame: NSRect(x: 0, y: 0, width: 390, height: 844), configuration: config)
            webView.navigationDelegate = self
            webView.uiDelegate = self
            window = NSWindow(contentRect: webView.frame, styleMask: [.titled], backing: .buffered, defer: false)
            window.title = "PinterestClean WebKit regression"
            window.contentView = webView
            window.orderFrontRegardless()
            webView.load(URLRequest(url: URL(string: "pinterest-fixture://www.pinterest.com/")!))
        } catch { print("FAIL: \(error)"); exit(1) }
    }
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        if message.name == "continueInBrowser" { requestedBrowserContinuation = true }
        else {
            chromePalette = ChromePalette(message.body)
            if let body = message.body as? [String: Any], body["ready"] as? Bool == true { readyMessages += 1 }
        }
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
                let initialDocumentID = await presentationValue("window.__pinterestCleanDocumentID") as? String
                check(initialDocumentID?.isEmpty == false, "presentation identity is generated by the document's isolated world")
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
                    ("getComputedStyle(document.querySelector('#temu-domain-ad')).display === 'none'", "captured Temu destination card hidden before paint"),
                    ("getComputedStyle(document.querySelector('#temu-parameter-ad')).display === 'none'", "captured Temu campaign-parameter card hidden before paint"),
                    ("getComputedStyle(document.querySelector('#daellia-ad')).display === 'none'", "captured Daellia destination card hidden before paint"),
                    ("getComputedStyle(document.querySelector('#taazur-ad')).display === 'none'", "captured Taazur destination card hidden before paint"),
                    ("getComputedStyle(document.querySelector('#arabianoud-ad')).display === 'none'", "captured Arabian Oud destination card hidden before paint"),
                    ("getComputedStyle(document.querySelector('#tanatel-ad')).display === 'none'", "captured Tanatel destination card hidden before paint"),
                    ("getComputedStyle(document.querySelector('#archifolio-ad')).display === 'none'", "captured Archifolio destination card hidden before paint"),
                    ("getComputedStyle(document.querySelector('#doubleclick-ad')).display === 'none'", "captured DoubleClick destination card hidden before paint"),
                    ("getComputedStyle(document.querySelector('#ordinary-external')).display !== 'none'", "ordinary external destination card retained"),
                    ("getComputedStyle(document.querySelector('#cosmetic-ad-cell')).display === 'none'", "inner cosmetic ad match removes the whole grid cell"),
                    ("document.querySelector('#masonry-after').style.transform.includes('translateY(0px)')", "masonry removes leading and reserved ad slots"),
                    ("getComputedStyle(document.querySelector('#masonry-after')).transitionProperty === 'none' && getComputedStyle(document.querySelector('#masonry-after')).animationName === 'none'", "masonry wrapper corrections cannot animate"),
                    ("document.querySelector('#masonry-list').style.height === '2000px'", "virtualized masonry retains its offscreen scroll extent"),
                    ("document.querySelector('#second-masonry-card').style.transform.includes('translateY(141px)')", "separate masonry grids do not share ad offsets"),
                    ("document.querySelector('#masonry-other-column').style.transform.includes('translateY(0px)')", "columns pack independently at grid start"),
                    ("document.querySelector('#lazy-masonry-card').style.transform.includes('translateY(0px)')", "masonry can move an offscreen lazy-image card into view"),
                    ("getComputedStyle(document.querySelector('#ready-sheet')).display !== 'none'", "Pinterest app-install sheet cannot hide page content"),
                    ("document.querySelector('#app-conversion-dialog').getClientRects().length === 0", "observed app-conversion dialog hidden"),
                    ("document.querySelector('#app-conversion-backdrop').getClientRects().length === 0", "app-conversion backdrop effectively hidden"),
                    ("document.body.dataset.appConversionDismissed === 'true'", "app-conversion close control activated"),
                    ("document.documentElement.getClientRects().length > 0 && document.body.getClientRects().length > 0 && document.querySelector('#page-root').getClientRects().length > 0 && document.querySelector('#organic').getClientRects().length > 0", "app-conversion filtering preserves page root and organic feed"),
                    ("document.querySelector('#ordinary-app-text').getClientRects().length > 0", "ordinary app-conversion wording retained"),
                    ("document.querySelector('#search-hero').getClientRects().length === 0", "search immersive hero and dots are removed"),
                    ("document.querySelector('#search-field').getClientRects().length > 0 && document.querySelector('#ordinary-search-suggestion').getClientRects().length > 0", "search field and ordinary suggested searches remain visible"),
                    ("document.querySelector('#ordinary-search-suggestion').getBoundingClientRect().top >= document.querySelector('#search-header').getBoundingClientRect().bottom", "search header does not overlap the first suggestion after hero removal"),
                    ("document.querySelector('#login-dialog').getClientRects().length > 0 && document.querySelector('#login-mask').getClientRects().length > 0 && document.querySelector('#login-backdrop').getClientRects().length > 0", "shared mobile-signup mask and login backdrop retained"),
                    ("getComputedStyle(document.querySelector('#sponsored-title')).display !== 'none'", "ordinary Sponsored title retained"),
                    ("getComputedStyle(document.querySelector('#ordinary')).display !== 'none'", "ordinary article text retained")
                ] { check((try await webView.evaluateJavaScript(expression) as? Bool) == true, name) }
                check(requestedBrowserContinuation, "Woohoo sheet requests native browser continuation")
                check(readyMessages == 0, "app-install interstitial cannot signal usable initial content")
                _ = try await webView.evaluateJavaScript("document.querySelector('#ready-sheet').remove(); true;")
                try await Task.sleep(nanoseconds: 400_000_000)
                check(readyMessages > 0, "ready handshake follows useful content and settled layout")
                try await Task.sleep(nanoseconds: 250_000_000)
                check((try await webView.evaluateJavaScript("document.querySelector('#lazy-masonry-image').complete && document.querySelector('#lazy-masonry-image').naturalWidth > 0") as? Bool) == true, "a card moved into view loads its image without another user scroll")
                let instantPacking = try await webView.callAsyncJavaScript("return await new Promise(resolve=>{document.querySelector('#masonry-after').style.transform='translateX(0px) translateY(700px)';requestAnimationFrame(()=>resolve(document.querySelector('#masonry-after').style.transform.includes('translateY(0px)')));});", arguments: [:], in: nil, contentWorld: .page) as? Bool
                check(instantPacking == true, "reserved slots are packed before the next painted frame")
                let hiddenAdGone = try await webView.callAsyncJavaScript("return await new Promise(resolve=>{document.querySelector('#masonry-ad').remove();document.querySelector('#masonry-after').style.transform='translateX(0px) translateY(500px)';requestAnimationFrame(()=>resolve(document.querySelector('#masonry-after').style.transform.includes('translateY(0px)')));});", arguments: [:], in: nil, contentWorld: .page) as? Bool
                check(hiddenAdGone == true, "leading ghost slot disappears even when the ad node is unmounted")
                _ = try await webView.evaluateJavaScript("const restored=document.createElement('div');restored.id='masonry-ad';restored.setAttribute('data-grid-item','true');restored.setAttribute('role','listitem');restored.setAttribute('aria-label','Sponsored');restored.style.cssText='position:absolute;transform:translateX(0px) translateY(100px);height:40px';document.querySelector('#masonry-list').prepend(restored); true;")
                try await Task.sleep(nanoseconds: 300_000_000)
                _ = try await webView.evaluateJavaScript("const searchHero=document.querySelector('#search-hero').cloneNode(true); searchHero.id='dynamic-search-hero'; searchHero.removeAttribute('data-pinterest-clean-hidden'); document.querySelector('#search-page').appendChild(searchHero); true;")
                try await Task.sleep(nanoseconds: 400_000_000)
                check((try await webView.evaluateJavaScript("document.querySelector('#dynamic-search-hero').getClientRects().length === 0") as? Bool) == true, "dynamically inserted search hero is removed" )
                _ = try await webView.evaluateJavaScript("document.querySelector('#masonry-after').style.transform='translateX(0px) translateY(241px)'; true;")
                try await Task.sleep(nanoseconds: 400_000_000)
                check((try await webView.evaluateJavaScript("document.querySelector('#masonry-after').style.transform.includes('translateY(0px)')") as? Bool) == true, "Pinterest reserved-space repositioning is packed before display")
                _ = try await webView.evaluateJavaScript("document.querySelector('#masonry-after').setAttribute('title','rescan'); true;")
                try await Task.sleep(nanoseconds: 400_000_000)
                check((try await webView.evaluateJavaScript("document.querySelector('#masonry-after').style.transform.includes('translateY(0px)')") as? Bool) == true, "repeated scans do not accumulate masonry shifts")
                _ = try await webView.evaluateJavaScript("document.querySelector('#masonry-ad').removeAttribute('aria-label'); true;")
                try await Task.sleep(nanoseconds: 400_000_000)
                check((try await webView.evaluateJavaScript("document.querySelector('#masonry-after').style.transform.includes('translateY(41px)') && getComputedStyle(document.querySelector('#masonry-ad')).display !== 'none'") as? Bool) == true, "reused organic cell returns without restoring empty reserved slots")
                _ = try await webView.evaluateJavaScript("window.scrollTo(0,document.querySelector('#masonry-list').offsetTop+30); document.body.dataset.anchorTop=String(document.querySelector('#masonry-after').getBoundingClientRect().top); document.querySelector('#masonry-ad').style.height='80px'; document.querySelector('#masonry-ad').setAttribute('aria-label','Sponsored'); true;")
                try await Task.sleep(nanoseconds: 400_000_000)
                check((try await webView.evaluateJavaScript("document.querySelector('#masonry-after').style.transform.includes('translateY(41px)')") as? Bool) == true, "changed ad height cannot reopen packed slots while scrolling")
                check((try await webView.evaluateJavaScript("document.querySelector('#masonry-other-column').style.transform.includes('translateY(0px)')") as? Bool) == true, "scrolling cannot undo another column's packed origin")
                check((try await webView.evaluateJavaScript("Math.abs(document.querySelector('#masonry-after').getBoundingClientRect().top-Number(document.body.dataset.anchorTop))<1") as? Bool) == true, "ad removal above the viewport preserves the visible pin anchor")
                let repackedAtTop = try await webView.callAsyncJavaScript("return await new Promise(resolve=>{window.scrollTo(0,0);requestAnimationFrame(()=>requestAnimationFrame(()=>resolve(document.querySelector('#masonry-after').style.transform.includes('translateY(0px)'))));});", arguments: [:], in: nil, contentWorld: .page) as? Bool
                check(repackedAtTop == true, "returning to the grid top repacks the retained virtualized origin before paint")
                _ = try await webView.evaluateJavaScript("document.querySelector('#masonry-ad').removeAttribute('aria-label'); document.querySelector('#masonry-ad').style.height='40px'; window.scrollTo(0,0); true;")
                try await Task.sleep(nanoseconds: 400_000_000)
                _ = try await webView.evaluateJavaScript("const conversion=document.querySelector('#app-conversion-dialog').cloneNode(true); conversion.id='dynamic-app-conversion'; conversion.removeAttribute('data-pinterest-clean-hidden'); conversion.style.removeProperty('display'); conversion.querySelector('#app-conversion-backdrop').id='dynamic-app-backdrop'; document.querySelector('#page-root').appendChild(conversion); true;")
                try await Task.sleep(nanoseconds: 400_000_000)
                check((try await webView.evaluateJavaScript("document.querySelector('#dynamic-app-conversion').getClientRects().length === 0 && document.querySelector('#dynamic-app-backdrop').getClientRects().length === 0") as? Bool) == true, "dynamically inserted app-conversion sheet and backdrop hidden")
                check((try await webView.evaluateJavaScript("document.querySelector('#page-root').getClientRects().length > 0 && document.querySelector('#organic').getClientRects().length > 0 && document.querySelector('#login-mask').getClientRects().length > 0") as? Bool) == true, "dynamic app-conversion filtering preserves feed and login")
                let debugMatches = await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
                    webView.evaluateJavaScript("window.__pinterestCleanFilterDebug?.enabled === true && window.__pinterestCleanFilterDebug.cosmeticMatches >= 1 && window.__pinterestCleanFilterDebug.textMatches >= 3 && window.__pinterestCleanFilterDebug.hiddenMatches >= 4", in: nil, in: .world(name: "PinterestCleanPresentation")) { result in
                        continuation.resume(returning: (try? result.get() as? Bool) == true)
                    }
                }
                check(debugMatches, "filter debugger reports live cosmetic and text-rule matches")
                check(chromePalette?.top == ChromeColor([10,20,30]), "top edge colour reported to native chrome")
                check(chromePalette?.bottom == ChromeColor([40,50,60]), "bottom edge colour reported independently")
                _ = try await webView.evaluateJavaScript("document.body.style.background='rgb(18,18,18)'; true;")
                try await Task.sleep(nanoseconds: 300_000_000)
                check(chromePalette?.page == ChromeColor([18,18,18]), "page theme is derived independently of header and footer colors")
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
                await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                    webView.evaluateJavaScript("document.querySelector('#masonry-ad').setAttribute('aria-label','Sponsored'); window.__pinterestCleanUpdate({hosts:['www.pinterest.com'],cosmeticRules:[],textRules:[],filteringEnabled:false}); true;", in: nil, in: .world(name: "PinterestCleanPresentation")) { _ in continuation.resume() }
                }
                try await Task.sleep(nanoseconds: 400_000_000)
                check((try await webView.evaluateJavaScript("getComputedStyle(document.querySelector('#masonry-ad')).display !== 'none' && document.querySelector('#masonry-after').style.transform.includes('translateY(241px)')") as? Bool) == true, "turning off ad filtering restores generic ads and masonry positions")
                check((await presentationValue("window.__pinterestCleanDocumentID") as? String) == initialDocumentID, "live filter reinjection cannot retag a document as a new navigation")
                check((try await webView.evaluateJavaScript("document.querySelector('#search-hero').getClientRects().length > 0 && document.querySelector('#search-page').style.paddingTop === ''") as? Bool) == true, "turning off filtering restores search hero and original header spacing")
                try await Task.sleep(nanoseconds: 700_000_000)
                let beforeScroll = (await presentationValue("window.__pinterestCleanPerformance.scanCount") as? Int) ?? -1
                _ = try await webView.evaluateJavaScript("window.__perfScrollTimer=setInterval(()=>{document.dispatchEvent(new Event('scroll'));document.querySelector('#ordinary').setAttribute('data-performance-check',String(Date.now()));},20); true;")
                try await Task.sleep(nanoseconds: 180_000_000)
                let duringScroll = (await presentationValue("window.__pinterestCleanPerformance.scanCount") as? Int) ?? -2
                check(beforeScroll >= 0 && duringScroll == beforeScroll, "full DOM scans defer during continuous scroll events")
                _ = try await webView.evaluateJavaScript("clearInterval(window.__perfScrollTimer); true;")
                try await Task.sleep(nanoseconds: 400_000_000)
                let afterScroll = (await presentationValue("window.__pinterestCleanPerformance.scanCount") as? Int) ?? -3
                print("WEBKIT_SCROLL_SCAN_COUNTS: before=\(beforeScroll) during=\(duringScroll) after=\(afterScroll)")
                check(afterScroll > duringScroll && afterScroll - duringScroll <= 2, "pending mutations coalesce into a bounded idle scan")
                try await Task.sleep(nanoseconds: 300_000_000)
                let settledScans = (await presentationValue("window.__pinterestCleanPerformance.scanCount") as? Int) ?? -4
                check(settledScans == afterScroll, "idle page does not keep rescanning itself")
                check((await presentationValue("!('genericMarkerSamples' in window.__pinterestCleanFilterDebug)") as? Bool) == true, "diagnostics remain count-only without per-card marker dumps")
                if let metrics = await presentationValue("JSON.stringify(window.__pinterestCleanPerformance)") as? String { print("WEBKIT_SCAN_METRICS: " + metrics) }
                _ = try await webView.evaluateJavaScript("document.querySelector('#field').value='draft@example.invalid'; window.addEventListener('message', event => { if(event.data==='fixture-login-complete') setTimeout(() => document.body.dataset.authCompleted='true',400); }); window.open('/oauth-callback'); true;")
                try await Task.sleep(nanoseconds: 1_200_000_000)
                check((try await webView.evaluateJavaScript("document.body.dataset.authCompleted === 'true'") as? Bool) == true, "popup close preserves async Pinterest callback")
                check((try await webView.evaluateJavaScript("document.querySelector('#field').value === 'draft@example.invalid'") as? Bool) == true, "popup close preserves opener form state")
                webView.reload()
                var reloadedDocumentID: String?
                for _ in 0..<40 {
                    try await Task.sleep(nanoseconds: 50_000_000)
                    reloadedDocumentID = await presentationValue("window.__pinterestCleanDocumentID") as? String
                    if reloadedDocumentID != nil && reloadedDocumentID != initialDocumentID { break }
                }
                check(reloadedDocumentID?.isEmpty == false && reloadedDocumentID != initialDocumentID, "same-URL reload owns a new presentation identity")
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
