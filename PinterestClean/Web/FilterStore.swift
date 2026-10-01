import Foundation
import WebKit

@MainActor final class FilterStore {
    static let source = URL(string: "https://filters.adtidy.org/extension/ublock/filters/2.txt")!
    static let baseline = ["[data-test-id=\"promoted-pin\"]", "[data-test-id=\"promotedPin\"]", "[data-test-id=\"ad-pin\"]", "[data-test-id=\"pin\"]:has([data-test-id=\"promoted-label\"])"]
    static let localTextRules = [TextRule(
        container: "[data-grid-item=\"true\"]",
        label: "[data-test-id=\"pinrep-footer\"] a[rel=\"\"] div",
        pattern: "^\\s*Sponsored\\s*$",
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
    private(set) var list: WKContentRuleList?
    private(set) var status = "Built-in protection"
    private var updating = false
    private var activatedCacheDate: Date?
    private let cacheURL: URL
    private let session: URLSession
    var onChange: (() -> Void)?

    init(cacheDirectory: URL? = nil) {
        let directory = cacheDirectory ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("PinterestClean", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        cacheURL = directory.appendingPathComponent("validated-filters.json")
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 25
        config.timeoutIntervalForResource = 45
        config.httpMaximumConnectionsPerHost = 1
        session = URLSession(configuration: config, delegate: FilterDownloadGuard(), delegateQueue: nil)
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
    private func validate(_ candidate: FilterSelection) async throws -> (FilterSelection, WKContentRuleList) {
        do { return (candidate, try await compile(candidate)) }
        catch {
            // A malformed imported CSS selector must not poison all valid rules.
            var clean = FilterSelection(textRules: candidate.textRules)
            for rule in candidate.cosmeticRules {
                var single = FilterSelection()
                single.cosmeticRules = [rule]
                if (try? await compile(single)) != nil { clean.cosmeticRules.append(rule) }
            }
            guard !clean.cosmeticRules.isEmpty || !clean.textRules.isEmpty else { throw FilterError.noRules }
            return (clean, try await compile(clean))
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
            let source = try String(contentsOf: temporary, encoding: .utf8)
            var candidate = FilterParser.parse(source)
            guard !candidate.selectors.isEmpty || !candidate.textRules.isEmpty else { throw FilterError.noRules }
            candidate = Self.withLocalProtection(candidate)
            // Validation precedes cache replacement and live activation.
            let validated = try await validate(candidate)
            candidate = validated.0
            let compiled = validated.1
            let cache = Cache(selection: candidate, updated: Date())
            try JSONEncoder().encode(cache).write(to: cacheURL, options: .atomic)
            selection = candidate
            list = compiled
            activatedCacheDate = cache.updated
            status = "Updated \(Date().formatted(date: .abbreviated, time: .shortened)) · \(candidate.selectors.count + candidate.textRules.count) pin rules"
        } catch {
            status = "Update unavailable · previous protection retained"
        }
    }
    func compile(_ candidate: FilterSelection) async throws -> WKContentRuleList {
        try await withCheckedThrowingContinuation { continuation in
            WKContentRuleListStore.default().compileContentRuleList(forIdentifier: "PinterestClean", encodedContentRuleList: Self.rulesJSON(candidate)) { list, error in
                if let list { continuation.resume(returning: list) }
                else { continuation.resume(throwing: error ?? FilterError.invalidResponse) }
            }
        }
    }
    nonisolated static func rulesJSON(_ candidate: FilterSelection) -> String {
        let domains = NavigationPolicy.pinterestHosts
        var rules: [[String: Any]] = candidate.cosmeticRules.map {
            ["trigger": ["url-filter": ".*", "if-domain": $0.hosts], "action": ["type": "css-display-none", "selector": $0.selector]]
        }
        for domain in ["doubleclick.net", "googlesyndication.com", "adnxs.com", "adsrvr.org", "amazon-adsystem.com"] {
            rules.append(["trigger": ["url-filter": "^https://([a-z0-9-]+\\.)*" + domain.replacingOccurrences(of: ".", with: "\\.") + "[:/]", "load-type": ["third-party"], "if-domain": domains], "action": ["type": "block"]])
        }
        // Login resources are untouched; cosmetic rules are only pin-specific.
        rules.append(["trigger": ["url-filter": "^https://", "if-top-url": NavigationPolicy.roots.flatMap { root in ["^https://" + root.replacingOccurrences(of: ".", with: "\\.") + "/login", "^https://www\\." + root.replacingOccurrences(of: ".", with: "\\.") + "/login"] }], "action": ["type": "ignore-previous-rules"]])
        return String(data: try! JSONSerialization.data(withJSONObject: rules, options: [.sortedKeys]), encoding: .utf8)!
    }
    func userScript(enabled: Bool) -> WKUserScript {
        let config: [String: Any] = ["hosts": NavigationPolicy.pinterestHosts, "chromeHandler": "pageChrome", "cosmeticRules": enabled ? (try? JSONSerialization.jsonObject(with: JSONEncoder().encode(selection.cosmeticRules))) ?? [] : [], "textRules": enabled ? (try? JSONSerialization.jsonObject(with: JSONEncoder().encode(selection.textRules))) ?? [] : []]
        let data = try! JSONSerialization.data(withJSONObject: config, options: [.sortedKeys])
        let prefix = "window.__pinterestCleanConfig = " + String(data: data, encoding: .utf8)! + ";\n"
        let source = (try? String(contentsOf: Bundle.main.url(forResource: "native", withExtension: "js")!, encoding: .utf8)) ?? ""
        return WKUserScript(source: prefix + source, injectionTime: .atDocumentStart, forMainFrameOnly: true, in: .world(name: "PinterestCleanPresentation"))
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
