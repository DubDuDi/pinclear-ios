import Foundation

enum FilterRuleKind: String, Codable { case network, cosmetic, procedural, unsupported }

struct NetworkRule: Codable, Equatable {
    let pattern: String
    let options: [String]
    let hosts: [String]

    init(pattern: String, options: [String], hosts: [String] = NavigationPolicy.pinterestHosts) {
        self.pattern = pattern; self.options = options; self.hosts = hosts
    }
}

struct ProceduralRule: Codable, Equatable {
    let container: String
    let label: String
    let pattern: String
    let pseudo: String?
}

struct FilterRuleID: Codable, Hashable, Equatable {
    let sourceID: String
    let line: Int
    let normalized: String
}

enum FilterPayload: Codable, Equatable {
    case network(NetworkRule)
    case cosmetic(CosmeticRule)
    case procedural(ProceduralRule)
    case unsupported(String)

    private enum CodingKeys: String, CodingKey { case kind, value }
    private enum Kind: String, Codable { case network, cosmetic, procedural, unsupported }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let kind = try container.decode(Kind.self, forKey: .kind)
        switch kind {
        case .network: self = .network(try container.decode(NetworkRule.self, forKey: .value))
        case .cosmetic: self = .cosmetic(try container.decode(CosmeticRule.self, forKey: .value))
        case .procedural: self = .procedural(try container.decode(ProceduralRule.self, forKey: .value))
        case .unsupported: self = .unsupported(try container.decode(String.self, forKey: .value))
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .network(let value):
            try container.encode(Kind.network, forKey: .kind); try container.encode(value, forKey: .value)
        case .cosmetic(let value):
            try container.encode(Kind.cosmetic, forKey: .kind); try container.encode(value, forKey: .value)
        case .procedural(let value):
            try container.encode(Kind.procedural, forKey: .kind); try container.encode(value, forKey: .value)
        case .unsupported(let value):
            try container.encode(Kind.unsupported, forKey: .kind); try container.encode(value, forKey: .value)
        }
    }
}

struct FilterRule: Codable, Equatable {
    let id: FilterRuleID
    let kind: FilterRuleKind
    let hosts: [String]
    let payload: FilterPayload
    let reason: String?
    let isException: Bool
    let important: Bool

    init(id: FilterRuleID, kind: FilterRuleKind, hosts: [String], payload: FilterPayload, reason: String? = nil, isException: Bool = false, important: Bool = false) {
        self.id = id; self.kind = kind; self.hosts = hosts; self.payload = payload; self.reason = reason; self.isException = isException; self.important = important
    }
}

struct FilterGeneration: Codable, Equatable {
    let id: String
    let sourceVersions: [String: String]
    let rules: [FilterRule]
    let created: Date
}
