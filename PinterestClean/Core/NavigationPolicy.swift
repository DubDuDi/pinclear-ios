import Foundation

enum AuthProvider: String { case google, facebook, apple }

enum NavigationPolicy {
    // Explicit country domains; never use substring matching for trust decisions.
    static let roots = ["pinterest.com", "pinterest.co.uk", "pinterest.ca", "pinterest.de", "pinterest.fr", "pinterest.it", "pinterest.es", "pinterest.pt", "pinterest.ch", "pinterest.at", "pinterest.be", "pinterest.nl", "pinterest.dk", "pinterest.se", "pinterest.no", "pinterest.fi", "pinterest.ie", "pinterest.com.au", "pinterest.nz", "pinterest.jp", "pinterest.co.kr", "pinterest.com.mx", "pinterest.com.br", "pinterest.cl", "pinterest.ph", "pinterest.co.in", "pinterest.co.za"]
    static var pinterestHosts: [String] { roots.flatMap { [$0, "www." + $0] } }
    static func secureHost(_ url: URL) -> String? {
        guard url.scheme?.lowercased() == "https", url.user == nil, url.password == nil,
              url.port == nil || url.port == 443, let host = url.host?.lowercased(),
              !host.hasSuffix(".") else { return nil }
        return host
    }
    static func isPinterest(_ url: URL) -> Bool {
        guard let host = secureHost(url) else { return false }
        return pinterestHosts.contains(host)
    }
    static func providerEntry(_ url: URL) -> AuthProvider? {
        guard let host = secureHost(url) else { return nil }
        let path = url.path.lowercased()
        if host == "accounts.google.com", path.hasPrefix("/o/oauth2/") { return .google }
        if ["facebook.com", "www.facebook.com", "m.facebook.com"].contains(host),
           path == "/dialog/oauth" || path.range(of: "^/v[0-9]+\\.[0-9]+/dialog/oauth$", options: .regularExpression) != nil { return .facebook }
        if host == "appleid.apple.com", path == "/auth/authorize" { return .apple }
        return nil
    }
    static func providerTransition(_ url: URL, initiator: URL?, isMainFrame: Bool, trustedBlank: Bool) -> AuthProvider? {
        guard isMainFrame, let initiator,
              isPinterest(initiator) || (trustedBlank && initiator.absoluteString == "about:blank") else { return nil }
        return providerEntry(url)
    }
    static func isProviderPage(_ url: URL, provider: AuthProvider) -> Bool {
        guard let host = secureHost(url) else { return false }
        switch provider {
        case .google: return host == "accounts.google.com"
        case .apple: return host == "appleid.apple.com" && ["/auth/", "/appleauth/", "/signin"].contains(where: url.path.hasPrefix)
        case .facebook:
            guard ["facebook.com", "www.facebook.com", "m.facebook.com"].contains(host) else { return false }
            let path = url.path.lowercased()
            return providerEntry(url) == .facebook || ["/login", "/checkpoint", "/two_step_verification", "/device", "/dialog/", "/oauth/", "/privacy/consent", "/recover"].contains(where: { path == $0 || path.hasPrefix($0 + "/") || ($0.hasSuffix("/") && path.hasPrefix($0)) }) || path == "/login.php"
        }
    }
    static func isChallenge(_ url: URL) -> Bool {
        guard let host = secureHost(url) else { return false }
        let path = url.path
        if ["www.google.com", "www.recaptcha.net", "recaptcha.google.com"].contains(host) {
            return path.hasPrefix("/recaptcha/api2/") || path.hasPrefix("/recaptcha/enterprise/")
        }
        if host == "newassets.hcaptcha.com" { return path.hasPrefix("/captcha/") }
        if host == "challenges.cloudflare.com" {
            return path.hasPrefix("/cdn-cgi/challenge-platform/") || path.hasPrefix("/turnstile/")
        }
        return false
    }
    static func isLogin(_ url: URL) -> Bool {
        ["/login", "/signup", "/oauth", "/social", "/auth", "/_ngjs"].contains(where: url.path.lowercased().hasPrefix)
    }
}
