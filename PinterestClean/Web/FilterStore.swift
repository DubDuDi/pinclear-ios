import Foundation
import WebKit
import CryptoKit

@MainActor final class FilterStore {
    static let source = URL(string: "https://filters.adtidy.org/extension/ublock/filters/2.txt")!
    static let baseline = [
        "[data-test-id=\"search-story-suggestions-container\"]:has([data-test-id=\"carousel-bubble-wrapper-slp_immersive_header\"])",
        "[data-test-id=\"promoted-pin\"]",
        "[data-test-id=\"promotedPin\"]",
        "[data-test-id=\"ad-pin\"]",
        "[data-test-id=\"pin\"]:has([data-test-id=\"promoted-label\"])",
        "[data-grid-item=\"true\"]:has([aria-label=\"Sponsored\"])",
        "[data-grid-item=\"true\"]:has([aria-label=\"Promoted\"])",
        "[data-grid-item=\"true\"]:has([data-test-id=\"promoted-label\"])",
        "[data-grid-item=\"true\"]:has([data-test-id=\"promoted-pin\"])",
        "[data-grid-item=\"true\"]:has([data-test-id=\"pinrep-footer\"] a[rel=\"\"])",
        "[data-grid-item=\"true\"]:has(a[href^=\"https://www.temu.com/\"])",
        "[data-grid-item=\"true\"]:has(a[href^=\"https://temu.com/\"])",
        "[data-grid-item=\"true\"]:has(a[href*=\"_x_ads_channel=pinterest\"])",
        "[data-grid-item=\"true\"]:has(a[href*=\"_x_vst_scene=adg\"])",
        "[data-grid-item=\"true\"]:has(a[href*=\"adg_ctx=\"])",
        "[data-grid-item=\"true\"]:has(a[href^=\"https://daellia.com/\"])",
        "[data-grid-item=\"true\"]:has(a[href^=\"https://taazur-aldarb.sa/\"])",
        "[data-grid-item=\"true\"]:has(a[href^=\"https://sa.arabianoud.com/\"])",
        "[data-grid-item=\"true\"]:has(a[href^=\"https://tanatel.com.sa/\"])",
        "[data-grid-item=\"true\"]:has(a[href^=\"https://archifol.io/\"])",
        "[data-grid-item=\"true\"]:has(a[href^=\"https://ad.doubleclick.net/ddm/trackclk/\"])"
    ]
    static let localTextRules = [TextRule(
        container: "[data-grid-item=\"true\"]",
        // Pinterest now emits promoted footer links with rel="nofollow" as
        // well as rel="". The nested label shape distinguishes the sponsored
        // marker from an ordinary pin whose title happens to be "Sponsored".
        label: "[data-test-id=\"pinrep-footer\"] a[rel] > div > div",
        pattern: "^\\s*Sponsored\\s*$",
        pseudo: nil,
        hosts: NavigationPolicy.pinterestHosts
    ), TextRule(
        container: "[data-grid-item=\"true\"]",
        // Live Pinterest cards put the advertiser and Sponsored marker inside
        // one rel="" footer link several wrapper levels deep.
        label: "[data-test-id=\"pinrep-footer\"] a[rel=\"\"]",
        pattern: "Sponsored",
        pseudo: nil,
        hosts: NavigationPolicy.pinterestHosts
    ), TextRule(
        container: "[data-grid-item=\"true\"]",
        // Current home-feed sponsored cards use related-pins-name instead of
        // the older pinrep-footer wrapper.
        label: "[data-test-id=\"related-pins-name\"]",
        pattern: "Sponsored",
        pseudo: nil,
        hosts: NavigationPolicy.pinterestHosts
    )]
    static func withLocalProtection(_ input: FilterSelection) -> FilterSelection {
        var result = input
        for selector in baseline { result.add(selector) }
        for rule in localTextRules where !result.textRules.contains(rule) { result.textRules.append(rule) }
        return result
    }
    private(set) var selection = FilterSelection(selectors: baseline, textRules: localTextRules)
    private(set) var networkRules: [NetworkRule] = []
    private(set) var list: WKContentRuleList?
    private(set) var status = "Built-in protection"
    private var updating = false
    private var activatedCacheDate: Date?
    private let cacheURL: URL
    private let session: URLSession
    var onChange: (() -> Void)?
    private lazy var nativeSource: String = {
        guard let url = Bundle.main.url(forResource: "native", withExtension: "js") else { return "" }
        return (try? String(contentsOf: url, encoding: .utf8)) ?? ""
    }()

    init(cacheDirectory: URL? = nil) {
        let directory = cacheDirectory ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("PinterestClean", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        cacheURL = directory.appendingPathComponent("validated-filters.json")
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 25
        config.timeoutIntervalForResource = 45
        config.httpMaximumConnectionsPerHost = 1
        session = URLSession(configuration: config, delegate: FilterDownloadGuard(), delegateQueue: nil)
        // Cosmetic protection is available immediately, before asynchronous
        // WebKit compilation, so the first page request need not wait for it.
        if let seedURL = Bundle.main.url(forResource: "seed-filters", withExtension: "json"),
           let data = try? Data(contentsOf: seedURL),
           let seed = try? JSONDecoder().decode(FilterSelection.self, from: data) {
            selection = Self.withLocalProtection(seed)
        }
        if let data = try? Data(contentsOf: cacheURL),
           let cache = try? JSONDecoder().decode(Cache.self, from: data) {
            selection = Self.withLocalProtection(cache.selection)
        }
    }
    struct Cache: Codable { let selection: FilterSelection; let updated: Date }
    func prepare() async {
        var bundled = Self.withLocalProtection(FilterSelection())
        if let seedURL = Bundle.main.url(forResource: "seed-filters", withExtension: "json"),
           let data = try? Data(contentsOf: seedURL),
           let seed = try? JSONDecoder().decode(FilterSelection.self, from: data) {
            bundled = Self.withLocalProtection(seed)
        }
        if let data = try? Data(contentsOf: cacheURL), let cache = try? JSONDecoder().decode(Cache.self, from: data) {
            do {
                let protected = Self.withLocalProtection(cache.selection)
                list = try await compile(protected)
                selection = protected
                activatedCacheDate = cache.updated
                status = "Saved filters · \(cache.updated.formatted(date: .abbreviated, time: .omitted))"
                return
            } catch { activatedCacheDate = nil }
        }
        do {
            let valid = try await validate(bundled)
            selection = valid.0; list = valid.1
            status = "Bundled filters · 1 Oct 2026"
        } catch {
            selection = Self.withLocalProtection(FilterSelection())
            list = try? await compile(selection)
            status = list == nil ? "Cosmetic protection only" : "Built-in protection"
        }
    }
    private func validate(_ candidate: FilterSelection, networkRules: [NetworkRule] = []) async throws -> (FilterSelection, WKContentRuleList) {
        do { return (candidate, try await compile(candidate, networkRules: networkRules)) }
        catch {
            // A malformed imported CSS selector must not poison all valid rules.
            var clean = FilterSelection(textRules: candidate.textRules)
            for rule in candidate.cosmeticRules {
                var single = FilterSelection()
                single.cosmeticRules = [rule]
                if (try? await compile(single, networkRules: networkRules)) != nil { clean.cosmeticRules.append(rule) }
            }
            guard !clean.cosmeticRules.isEmpty || !clean.textRules.isEmpty else { throw FilterError.noRules }
            return (clean, try await compile(clean, networkRules: networkRules))
        }
    }
    func update(force: Bool = false) async {
        guard !updating else { return }
        if !force, let date = activatedCacheDate, Date().timeIntervalSince(date) < 86400 { return }
        updating = true
        defer { updating = false; onChange?() }
        do {
            let (temporary, response) = try await session.download(from: Self.source)
            defer { try? FileManager.default.removeItem(at: temporary) }
            guard let http = response as? HTTPURLResponse, http.statusCode == 200,
                  response.url?.scheme == "https", response.url?.host == Self.source.host else { throw FilterError.invalidResponse }
            let size = (try FileManager.default.attributesOfItem(atPath: temporary.path)[.size] as? NSNumber)?.intValue ?? Int.max
            guard size <= 10_000_000, size > 100 else { throw FilterError.invalidResponse }
            let parsed = try await Task.detached(priority: .utility) {
                let source = try String(contentsOf: temporary, encoding: .utf8)
                let candidate = FilterParser.parse(source)
                let typed = FilterParser.parse(sourceID: "adguard-base", sourceText: source)
                let network = typed.rules.compactMap { rule -> NetworkRule? in
                    guard !rule.isException, case .network(let value) = rule.payload else { return nil }
                    return value
                }.prefix(300).map { $0 }
                return (candidate, network)
            }.value
            var candidate = parsed.0
            let parsedNetworkRules = parsed.1
            guard !candidate.selectors.isEmpty || !candidate.textRules.isEmpty else { throw FilterError.noRules }
            candidate = Self.withLocalProtection(candidate)
            // Validation precedes cache replacement and live activation.
            let validated = try await validate(candidate, networkRules: parsedNetworkRules)
            candidate = validated.0
            let compiled = validated.1
            let cache = Cache(selection: candidate, updated: Date())
            try JSONEncoder().encode(cache).write(to: cacheURL, options: .atomic)
            selection = candidate
            networkRules = parsedNetworkRules
            list = compiled
            activatedCacheDate = cache.updated
            status = "Updated \(Date().formatted(date: .abbreviated, time: .shortened)) · \(candidate.selectors.count + candidate.textRules.count) pin rules"
        } catch {
            status = "Update unavailable · previous protection retained"
        }
    }
    func compile(_ candidate: FilterSelection, networkRules: [NetworkRule] = []) async throws -> WKContentRuleList {
        let json = Self.rulesJSON(candidate, networkRules: networkRules)
        let digest = SHA256.hash(data: Data(json.utf8)).map { String(format: "%02x", $0) }.joined()
        let identifier = "PinterestClean-" + digest
        let cached: WKContentRuleList? = await withCheckedContinuation { continuation in
            WKContentRuleListStore.default().lookUpContentRuleList(forIdentifier: identifier) { list, _ in continuation.resume(returning: list) }
        }
        if let cached { return cached }
        return try await withCheckedThrowingContinuation { continuation in
            WKContentRuleListStore.default().compileContentRuleList(forIdentifier: identifier, encodedContentRuleList: json) { list, error in
                if let list { continuation.resume(returning: list) }
                else { continuation.resume(throwing: error ?? FilterError.invalidResponse) }
            }
        }
    }
    nonisolated static func rulesJSON(_ candidate: FilterSelection, networkRules: [NetworkRule] = []) -> String {
        let domains = NavigationPolicy.pinterestHosts
        var rules: [[String: Any]] = candidate.cosmeticRules.map {
            ["trigger": ["url-filter": ".*", "if-domain": $0.hosts], "action": ["type": "css-display-none", "selector": $0.selector]]
        }
        for domain in ["doubleclick.net", "googlesyndication.com", "adnxs.com", "adsrvr.org", "amazon-adsystem.com"] {
            rules.append(["trigger": ["url-filter": "^https://([a-z0-9-]+\\.)*" + domain.replacingOccurrences(of: ".", with: "\\.") + "[:/]", "load-type": ["third-party"], "if-domain": domains], "action": ["type": "block"]])
        }
        for rule in networkRules where !rule.options.contains("important") {
            guard rule.pattern.hasPrefix("||") else { continue }
            let raw = String(rule.pattern.dropFirst(2)).replacingOccurrences(of: "^", with: "")
            guard !raw.contains("|"), raw.unicodeScalars.allSatisfy({ $0.isASCII }) else { continue }
            let escaped = raw.replacingOccurrences(of: ".", with: "\\.").replacingOccurrences(of: "*", with: ".*")
            var trigger: [String: Any] = ["url-filter": "^https://([a-z0-9-]+\\.)*" + escaped]
            if rule.options.contains("third-party") { trigger["load-type"] = ["third-party"] }
            if !rule.hosts.isEmpty { trigger["if-domain"] = rule.hosts }
            rules.append(["trigger": trigger, "action": ["type": "block"]])
        }
        // Login resources are untouched; cosmetic rules are only pin-specific.
        var loginTopURLs: [String] = []
        for root in NavigationPolicy.roots {
            let escapedRoot: String = root.replacingOccurrences(of: ".", with: "\\.")
            loginTopURLs.append("^https://" + escapedRoot + "/login")
            loginTopURLs.append("^https://www\\." + escapedRoot + "/login")
        }
        loginTopURLs.append("^https://[a-z][a-z]\\.pinterest\\.com/login")
        let loginTrigger: [String: Any] = ["url-filter": "^https://", "if-top-url": loginTopURLs]
        let loginAction: [String: Any] = ["type": "ignore-previous-rules"]
        rules.append(["trigger": loginTrigger, "action": loginAction])
        return String(data: try! JSONSerialization.data(withJSONObject: rules, options: [.sortedKeys]), encoding: .utf8)!
    }
    func userScript(enabled: Bool, nativeGeneration: Int = 0) -> WKUserScript {
        let config: [String: Any] = ["hosts": NavigationPolicy.pinterestHosts, "chromeHandler": "pageChrome", "continueHandler": "continueInBrowser", "nativeGeneration": nativeGeneration, "filteringEnabled": enabled, "cosmeticRules": enabled ? (try? JSONSerialization.jsonObject(with: JSONEncoder().encode(selection.cosmeticRules))) ?? [] : [], "textRules": enabled ? (try? JSONSerialization.jsonObject(with: JSONEncoder().encode(selection.textRules))) ?? [] : []]
        let data = try! JSONSerialization.data(withJSONObject: config, options: [.sortedKeys])
        let prefix = "window.__pinterestCleanConfig = " + String(data: data, encoding: .utf8)! + ";\n"
        return WKUserScript(source: prefix + nativeSource, injectionTime: .atDocumentStart, forMainFrameOnly: true, in: .world(name: "PinterestCleanPresentation"))
    }
    enum FilterError: Error { case invalidResponse, noRules }
}

// Abort oversized transfers as they arrive, and reject redirects away from the
// configured HTTPS filter service. Cookies and account state are never sent.
private final class FilterDownloadGuard: NSObject, URLSessionDownloadDelegate, @unchecked Sendable {
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        if totalBytesWritten > 10_000_000 || totalBytesExpectedToWrite > 10_000_000 { downloadTask.cancel() }
    }
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {}
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        let allowed = request.url?.scheme == "https" && request.url?.host == "filters.adtidy.org"
        completionHandler(allowed ? request : nil)
    }
}
