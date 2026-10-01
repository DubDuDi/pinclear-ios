import Foundation

struct FilterSourceSpec: Codable, Equatable {
    let id: String
    let url: URL
    let enabled: Bool
    let maxBytes: Int
}
