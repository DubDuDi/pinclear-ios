import Foundation

/// Filter generations identify a configuration, not a document. A reload of
/// the same URL needs a new committed, document-owned identity before any
/// presentation callback can unlock it.
struct DocumentReadinessGate {
    private(set) var navigation = 0
    private(set) var contentGeneration = 0
    private(set) var documentID: String?
    private var committed = false
    private var finished = false
    private var ready = false

    var canUpdateActiveDocument: Bool { committed && documentID != nil }
    var canReveal: Bool { canUpdateActiveDocument && finished && ready }

    mutating func beginNavigation() -> Int {
        navigation += 1
        documentID = nil
        committed = false
        finished = false
        ready = false
        return navigation
    }
    mutating func requireContentGeneration(_ generation: Int) {
        guard generation != contentGeneration else { return }
        contentGeneration = generation
        ready = false
    }
    @discardableResult mutating func commit(_ navigation: Int) -> Bool {
        guard navigation == self.navigation else { return false }
        committed = true
        return true
    }
    @discardableResult mutating func bind(documentID: String, navigation: Int) -> Bool {
        guard committed, navigation == self.navigation, !documentID.isEmpty,
              self.documentID == nil || self.documentID == documentID else { return false }
        if self.documentID == nil {
            self.documentID = documentID
            ready = false
        }
        return true
    }
    func accepts(documentID: String, generation: Int) -> Bool {
        committed && self.documentID == documentID && generation == contentGeneration
    }
    @discardableResult mutating func receive(ready: Bool, documentID: String, generation: Int) -> Bool {
        guard accepts(documentID: documentID, generation: generation) else { return false }
        self.ready = ready
        return true
    }
    mutating func finish(_ navigation: Int) {
        guard committed, navigation == self.navigation else { return }
        finished = true
    }
}
