import Foundation

struct TextRule: Codable, Equatable {
    let container: String
    let label: String
    let pattern: String
    let pseudo: String?
    var hosts: [String]
}
struct CosmeticRule: Codable, Equatable { let selector: String; var hosts: [String] }
struct FilterSelection: Codable {
    var cosmeticRules: [CosmeticRule]
    var textRules: [TextRule]
    var selectors: [String] { cosmeticRules.map(\.selector) }
    init(selectors: [String] = [], textRules: [TextRule] = []) {
        cosmeticRules = selectors.map { CosmeticRule(selector: $0, hosts: NavigationPolicy.pinterestHosts) }
        self.textRules = textRules
    }
    mutating func add(_ selector: String, hosts: [String] = NavigationPolicy.pinterestHosts) {
        if let index = cosmeticRules.firstIndex(where: { $0.selector == selector }) {
            cosmeticRules[index].hosts = Array(Set(cosmeticRules[index].hosts + hosts)).sorted()
        } else { cosmeticRules.append(CosmeticRule(selector: selector, hosts: hosts)) }
    }
}

enum FilterParser {
    static func parse(_ source: String) -> FilterSelection {
        var result = FilterSelection()
        var exceptions: [String: Set<String>] = [:]
        for raw in source.split(whereSeparator: \.isNewline) {
            let line = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !line.hasPrefix("!"), line.count <= 1800 else { continue }
            let exception = line.contains("#@#")
            let separator = exception ? "#@#" : "##"
            guard let range = line.range(of: separator) else { continue }
            let scopes = String(line[..<range.lowerBound]).split(separator: ",").map(String.init)
            // Do not widen excluded-host rules into a global Pinterest rule.
            guard !scopes.contains(where: { $0.hasPrefix("~") }),
                  scopes.contains(where: { $0 == "pinterest.*" || NavigationPolicy.pinterestHosts.contains($0) }) else { continue }
            let hosts = NavigationPolicy.pinterestHosts.filter { host in
                scopes.contains { scope in scope == "pinterest.*" || host == scope || host.hasSuffix("." + scope) }
            }
            guard !hosts.isEmpty else { continue }
            let selector = String(line[range.upperBound...]).trimmingCharacters(in: .whitespaces)
            if exception { exceptions[selector, default: []].formUnion(hosts); continue }
            guard !selector.isEmpty, !selector.contains("+js("), !selector.contains(":style("),
                  !selector.contains("url("), !selector.contains("{"), !selector.contains("}"),
                  !selector.contains("&epik=") else { continue }
            if var rule = procedural(selector) {
                rule.hosts = hosts
                if result.textRules.count < 150, !result.textRules.contains(rule) { result.textRules.append(rule) }
            } else if standardCSS(selector), result.cosmeticRules.count < 150 {
                result.add(selector, hosts: hosts)
            }
        }
        for index in result.cosmeticRules.indices {
            if let excluded = exceptions[result.cosmeticRules[index].selector] {
                result.cosmeticRules[index].hosts.removeAll { excluded.contains($0) }
            }
        }
        result.cosmeticRules.removeAll { $0.hosts.isEmpty }
        for (selector, hosts) in exceptions {
            guard let exceptionRule = procedural(selector) else { continue }
            for index in result.textRules.indices {
                let rule = result.textRules[index]
                if rule.container == exceptionRule.container && rule.label == exceptionRule.label && rule.pattern == exceptionRule.pattern && rule.pseudo == exceptionRule.pseudo {
                    result.textRules[index].hosts.removeAll { hosts.contains($0) }
                }
            }
        }
        result.textRules.removeAll { $0.hosts.isEmpty }
        return result
    }
    private static func standardCSS(_ selector: String) -> Bool {
        let supported: Set<String> = ["has", "is", "not", "where", "nth-child", "nth-of-type", "last-child", "first-child", "last-of-type", "first-of-type", "only-child", "only-of-type", "empty", "checked", "disabled", "enabled", "root", "lang", "dir", "focus", "focus-within", "focus-visible", "hover", "active", "link", "visited", "any-link", "before", "after"]
        let regex = try! NSRegularExpression(pattern: ":([a-zA-Z-]+)")
        let ns = selector as NSString
        return regex.matches(in: selector, range: NSRange(location: 0, length: ns.length)).allSatisfy {
            supported.contains(ns.substring(with: $0.range(at: 1)).lowercased())
        }
    }
    private static func procedural(_ selector: String) -> TextRule? {
        guard let has = selector.range(of: ":has("), selector[..<has.lowerBound].contains("data-grid-item") else { return nil }
        let inner = String(selector[has.upperBound...])
        let marker: String
        let pseudo: String?
        if inner.contains(":contains(/") { marker = ":contains(/"; pseudo = nil }
        else if inner.contains(":matches-css(before, content:/") { marker = ":matches-css(before, content:/"; pseudo = "::before" }
        else { return nil }
        guard let start = inner.range(of: marker), inner.hasSuffix("/))") else { return nil }
        let label = String(inner[..<start.lowerBound])
        let pattern = String(inner[start.upperBound...].dropLast(3))
        // Only a finite list of literal phrases with optional whitespace. No executable
        // scriptlets, arbitrary regex operators, lookarounds or nested quantifiers.
        let literals = pattern.replacingOccurrences(of: "\\s*", with: " ")
        let permitted = CharacterSet.letters.union(.whitespaces).union(CharacterSet(charactersIn: "|"))
        guard pattern.count <= 500, !pattern.isEmpty,
              literals.unicodeScalars.allSatisfy({ permitted.contains($0) }),
              !label.contains(":contains"), !label.contains(":matches-css") else { return nil }
        return TextRule(container: String(selector[..<has.lowerBound]), label: label, pattern: pattern, pseudo: pseudo, hosts: NavigationPolicy.pinterestHosts)
    }
}
