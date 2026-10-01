import Foundation

// Binds completion to a navigation started for an eligible auth view. HTTP
// redirects keep the same navigation; only its final safe URL completes auth.
struct AuthReturnTracker<View: Hashable, Navigation: Hashable> {
    private var eligibleViews = Set<View>()
    private var pendingStarts: [View: Bool] = [:]
    private var eligibleNavigations: [Navigation: View] = [:]

    mutating func providerAttempt(in view: View, ancestors: [View] = [], startsNewFlow: Bool = true) {
        let branch = Set([view] + ancestors)
        if startsNewFlow {
            eligibleNavigations = eligibleNavigations.filter { !branch.contains($0.value) }
            for ancestor in ancestors where pendingStarts[ancestor] != nil { pendingStarts[ancestor] = false }
        }
        eligibleViews.formUnion(branch)
        // This view's just-approved provider request starts the attempt itself.
        pendingStarts[view] = true
    }
    mutating func willNavigate(in view: View, to _: URL) {
        pendingStarts[view] = eligibleViews.contains(view)
    }
    mutating func didStart(in view: View, navigation: Navigation) {
        if pendingStarts.removeValue(forKey: view) == true { eligibleNavigations[navigation] = view }
    }
    mutating func didFinish(in view: View, navigation: Navigation, url: URL?) -> URL? {
        guard eligibleNavigations.removeValue(forKey: navigation) == view,
              let url, NavigationPolicy.isPinterestContent(url) else { return nil }
        return url
    }
    mutating func failed(navigation: Navigation) { eligibleNavigations.removeValue(forKey: navigation) }
    mutating func remove(view: View) {
        eligibleViews.remove(view); pendingStarts.removeValue(forKey: view)
        eligibleNavigations = eligibleNavigations.filter { $0.value != view }
    }
}
