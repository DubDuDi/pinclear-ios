import Foundation

enum AuthProvider: String { case google, facebook, apple }

enum NavigationPolicy {
    // Explicit country domains; never use substring matching for trust decisions.
    static let roots = ["pinterest.com", "pinterest.co.uk", "pinterest.ca", "pinterest.de", "pinterest.fr", "pinterest.it", "pinterest.es", "pinterest.pt", "pinterest.ch", "pinterest.at", "pinterest.be", "pinterest.nl", "pinterest.dk", "pinterest.se", "pinterest.no", "pinterest.fi", "pinterest.ie", "pinterest.com.au", "pinterest.nz", "pinterest.jp", "pinterest.co.kr", "pinterest.com.mx", "pinterest.com.br", "pinterest.cl", "pinterest.ph", "pinterest.co.in", "pinterest.co.za"]
    // Pinterest leitet Besucher je nach Land auf Subdomains um (z. B. https://de.pinterest.com/).
    // Ohne diese Hosts wurde die Weiterleitung beim erneuten Start blockiert und der Splash blieb ewig stehen.
    static let localeSubdomains = ["ar", "at", "au", "be", "br", "ca", "ch", "cl", "co", "cz", "de", "dk", "es", "fi", "fr", "gr", "hu", "id", "ie", "il", "in", "it", "jp", "kr", "mx", "nl", "no", "nz", "ph", "pl", "pt", "ro", "ru", "se", "sk", "th", "tr", "tw", "uk", "vn", "za"]
    static let pinterestHosts: [String] = makePinterestHosts()
    private static func makePinterestHosts() -> [String] {
        var hosts: [String] = []
        for root in roots {
            hosts.append(root)
            hosts.append("www." + root)
        }
        for code in localeSubdomains {
            hosts.append(code + ".pinterest.com")
        }
        return hosts
    }
    private static let pinterestHostSet = Set(pinterestHosts)
    /// Exakte Prüfung ohne Substring-Matching: bekannte Hosts oder eine unbekannte
    /// zweibuchstabige Länder-Subdomain direkt unter pinterest.com.
    static func isPinterestHost(_ host: String) -> Bool {
        let host = host.lowercased()
        if pinterestHostSet.contains(host) { return true }
        let labels: [Substring] = host.split(separator: ".", omittingEmptySubsequences: false)
        guard labels.count == 3 else { return false }
        guard labels[1] == "pinterest", labels[2] == "com" else { return false }
        let code: String = String(labels[0])
        guard code.utf8.count == 2 else { return false }
        for byte in code.utf8 {
            if byte < 97 || byte > 122 { return false }
        }
        return true
    }
    static func secureHost(_ url: URL) -> String? {
        guard url.scheme?.lowercased() == "https", url.user == nil, url.password == nil,
              url.port == nil || url.port == 443, let host = url.host?.lowercased(),
              !host.hasSuffix(".") else { return nil }
        return host
    }
    static func isPinterest(_ url: URL) -> Bool {
        guard let host = secureHost(url) else { return false }
        return isPinterestHost(host)
    }
    static func isImageDownloadURL(_ url: URL) -> Bool {
        if secureHost(url) == "i.pinimg.com" { return true }
        if url.scheme == "blob", let origin = URL(string: String(url.absoluteString.dropFirst(5))) {
            return isPinterest(origin)
        }
        return false
    }
    static func isImageDownloadResponse(_ url: URL, mimeType: String?) -> Bool {
        isImageDownloadURL(url) && ["image/jpeg", "image/png", "image/gif", "image/webp", "image/heic", "image/heif", "image/avif"].contains(mimeType?.lowercased() ?? "")
    }
    static func providerEntry(_ url: URL) -> AuthProvider? {
        guard let host = secureHost(url) else { return nil }
        let path = url.path.lowercased()
        if host == "accounts.google.com", path.hasPrefix("/o/oauth2/") || ["/gsi/select", "/gsi/iframe/select"].contains(path) { return .google }
        if ["facebook.com", "www.facebook.com", "m.facebook.com"].contains(host),
           path == "/dialog/oauth" || path.range(of: "^/v[0-9]+\\.[0-9]+/dialog/oauth$", options: .regularExpression) != nil { return .facebook }
        if host == "appleid.apple.com", path == "/auth/authorize" { return .apple }
        return nil
    }
    static func providerTransition(_ url: URL, initiator: URL?, isMainFrame: Bool, trustedBlank: Bool, topLevelURL: URL? = nil) -> AuthProvider? {
        guard let initiator else { return nil }
        let trustedMain = isMainFrame && (isPinterest(initiator) || (trustedBlank && initiator.absoluteString == "about:blank"))
        let approvedBlankOwner = trustedBlank && (topLevelURL == nil || topLevelURL?.absoluteString == "about:blank")
        let trustedGIS = !isMainFrame && isGoogleIdentityFrame(initiator) && ((topLevelURL.map(isPinterest) ?? false) || approvedBlankOwner)
        guard trustedMain || trustedGIS else { return nil }
        return providerEntry(url)
    }
    static func isGoogleIdentityFrame(_ url: URL) -> Bool {
        secureHost(url) == "accounts.google.com" && url.path.hasPrefix("/gsi/")
    }
    static func isAuthInitiator(_ url: URL?, sourceIsMainFrame: Bool, topLevelURL: URL?) -> Bool {
        guard let url else { return false }
        if sourceIsMainFrame { return isPinterest(url) }
        return isGoogleIdentityFrame(url) && (topLevelURL.map(isPinterest) ?? false)
    }
    static func canOpenAuthBlank(initiator: URL?, sourceIsMainFrame: Bool, topLevelURL: URL?) -> Bool {
        isAuthInitiator(initiator, sourceIsMainFrame: sourceIsMainFrame, topLevelURL: topLevelURL)
    }
    static func allowsPinterestFrame(_ url: URL, isMainFrame: Bool, topLevelURL: URL?) -> Bool {
        if isPinterest(url) { return true }
        return !isMainFrame && (topLevelURL.map(isPinterest) ?? false) && (isChallenge(url) || isGoogleIdentityFrame(url))
    }
    static func allowsAuthFrame(_ url: URL, isMainFrame: Bool, topLevelURL: URL?, provider: AuthProvider?, trustedBlank: Bool) -> Bool {
        if isPinterest(url) { return true }
        if url.absoluteString == "about:blank" { return trustedBlank }
        if provider.map({ isProviderPage(url, provider: $0) }) == true { return true }
        return !isMainFrame && (isChallenge(url) || (isGoogleIdentityFrame(url) && topLevelURL.map(isPinterest) == true))
    }
    static func isPinterestContent(_ url: URL) -> Bool {
        guard isPinterest(url), let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return false }
        let authParameters: Set<String> = ["code", "state", "credential", "id_token", "access_token", "error", "error_description"]
        guard !(components.queryItems ?? []).contains(where: { authParameters.contains($0.name.lowercased()) }),
              components.fragment == nil || components.fragment?.isEmpty == true else { return false }
        let path = url.path.lowercased()
        return path == "/" || path == "/search" || path.hasPrefix("/homefeed/") || path.hasPrefix("/pin/") || path.hasPrefix("/search/")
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
