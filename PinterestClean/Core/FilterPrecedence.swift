import Foundation

enum FilterPrecedence {
    static func resolve(_ rules: [FilterRule], for host: String) -> [FilterRule] {
        let scoped = rules.filter { $0.hosts.contains(host) }
        var result: [FilterRule] = []
        for rule in scoped {
            if rule.isException {
                result.removeAll { candidate in
                    candidate.kind == rule.kind && candidate.payload == rule.payload && !candidate.important
                }
            } else {
                result.append(rule)
            }
        }
        return result
    }
}
