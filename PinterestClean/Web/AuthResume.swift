import Foundation
import WebKit

enum AuthExitReason {
    case windowClosed
    case cancelled
    case done
    case returnedToPinterest(URL)
}

@MainActor func resumeAuthenticationOpener(_ opener: WKWebView, reason: AuthExitReason) {
    switch reason {
    case .windowClosed, .cancelled:
        // Google GIS can deliver to an iframe, which then asynchronously tells
        // Pinterest to establish its session. Never replace that live document.
        break
    case .done:
        opener.load(URLRequest(url: URL(string: "https://www.pinterest.com/")!))
    case .returnedToPinterest(let url):
        guard NavigationPolicy.isPinterestContent(url) else { return }
        opener.load(URLRequest(url: url))
    }
}
