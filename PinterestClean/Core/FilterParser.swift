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
    struct ParsedFilterSource {
        let rules: [FilterRule]
        let sourceID: String
        let lineCount: Int
    }

    static func parse(sourceID: String, sourceText: String) -> ParsedFilterSource {
        var rules: [FilterRule] = []
        let lines = sourceText.components(separatedBy: .newlines)
        for (offset, raw) in lines.enumerated() {
            let lineNumber = offset + 1
            let line = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !line.isEmpty, !line.hasPrefix("!") else { continue }
            let normalized = line.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            let id = FilterRuleID(sourceID: sourceID, line: lineNumber, normalized: normalized)
            let exception = line.hasPrefix("@@")
            let body = exception ? String(line.dropFirst(2)) : line
            if body.contains("##") || body.contains("#@#") {
                let separator = body.contains("#@#") ? "#@#" : "##"
                guard let range = body.range(of: separator) else { continue }
                let hosts = parseHosts(String(body[..<range.lowerBound]))
                guard !hosts.isEmpty else { continue }
                let selector = String(body[range.upperBound...])
                let isException = separator == "#@#"
                if selector.contains("+js(") {
                    rules.append(FilterRule(id: id, kind: .unsupported, hosts: hosts, payload: .unsupported("scriptlet"), reason: "unsupported scriptlet", isException: isException))
                } else if selector.contains("^ ") || selector.contains(":remove") || selector.contains(":style(") {
                    rules.append(FilterRule(id: id, kind: .unsupported, hosts: hosts, payload: .unsupported("unsupported cosmetic operator"), reason: "unsupported cosmetic operator", isException: isException))
                } else if let procedural = parseProcedural(selector) {
                    rules.append(FilterRule(id: id, kind: .procedural, hosts: hosts, payload: .procedural(procedural), isException: isException))
                } else if standardCSS(selector) {
                    rules.append(FilterRule(id: id, kind: .cosmetic, hosts: hosts, payload: .cosmetic(CosmeticRule(selector: selector, hosts: hosts)), isException: isException))
                } else {
                    rules.append(FilterRule(id: id, kind: .unsupported, hosts: hosts, payload: .unsupported("unsupported selector"), reason: "unsupported selector", isException: isException))
                }
                continue
            }
            guard body.hasPrefix("||") || body.hasPrefix("|") || body.contains("$") else {
                rules.append(FilterRule(id: id, kind: .unsupported, hosts: [], payload: .unsupported("unrecognized filter syntax"), reason: "unrecognized filter syntax")); continue
            }
            let pieces = body.split(separator: "$", maxSplits: 1, omittingEmptySubsequences: false)
            let pattern = String(pieces[0])
            let options = pieces.count == 2 ? pieces[1].split(separator: ",").map(String.init) : []
            let hosts = options.first(where: { $0.hasPrefix("domain=") }).map { parseHosts(String($0.dropFirst(7))) } ?? NavigationPolicy.pinterestHosts
            let important = options.contains("important")
            rules.append(FilterRule(id: id, kind: .network, hosts: hosts, payload: .network(NetworkRule(pattern: pattern, options: options, hosts: hosts)), isException: exception, important: important))
        }
        return ParsedFilterSource(rules: rules, sourceID: sourceID, lineCount: lines.count)
    }

    private static func parseHosts(_ raw: String) -> [String] {
        raw.split(separator: ",").flatMap { scope -> [String] in
            let value = String(scope)
            guard !value.hasPrefix("~") else { return [] }
            if value == "pinterest.*" { return NavigationPolicy.pinterestHosts }
            return NavigationPolicy.pinterestHosts.filter { $0 == value || $0.hasSuffix("." + value) }
        }
    }

    private static func parseProcedural(_ selector: String) -> ProceduralRule? {
        guard let range = selector.range(of: ":has-text("), selector.hasSuffix(")") else { return nil }
        let container = String(selector[..<range.lowerBound])
        let expression = String(selector[range.upperBound...].dropLast())
        let pattern = expression.hasPrefix("/") && expression.dropFirst().contains("/") ? String(expression.dropFirst()) : NSRegularExpression.escapedPattern(for: expression)
        guard !container.isEmpty, !pattern.isEmpty else { return nil }
        return ProceduralRule(container: container, label: ":scope", pattern: pattern, pseudo: nil)
    }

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
        if let hasText = selector.range(of: ":has-text("), selector.hasSuffix(")") {
            let container = String(selector[..<hasText.lowerBound])
            let expression = String(selector[hasText.upperBound...].dropLast())
            guard !container.isEmpty, !expression.isEmpty, expression.count <= 500 else { return nil }
            let pattern = expression.hasPrefix("/") && expression.dropFirst().contains("/") ? String(expression.dropFirst()) : NSRegularExpression.escapedPattern(for: expression)
            let permitted = CharacterSet.letters.union(.whitespaces).union(.punctuationCharacters).union(.decimalDigits)
            guard pattern.unicodeScalars.allSatisfy({ permitted.contains($0) || $0 == "\\" || $0 == "*" || $0 == "." || $0 == "|" || $0 == "(" || $0 == ")" || $0 == "?" || $0 == "+" || $0 == "[" || $0 == "]" || $0 == "^" || $0 == "$" }) else { return nil }
            return TextRule(container: container, label: ":scope", pattern: pattern, pseudo: nil, hosts: NavigationPolicy.pinterestHosts)
        }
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
