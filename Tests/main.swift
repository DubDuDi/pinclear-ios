import Foundation
var failures = 0
var checks = 0
func expect(_ condition: @autoclosure () -> Bool, _ message: String) { checks += 1; if !condition() { failures += 1; print("FAIL: \(message)") } }
func url(_ value: String) -> URL { URL(string: value)! }
expect(NavigationPolicy.isPinterest(url("https://www.pinterest.com/pin/123/")), "Pinterest pin allowed")
expect(NavigationPolicy.isPinterest(url("https://www.pinterest.co.uk/")), "regional Pinterest allowed")
for value in ["https://pinterest.com.evil.com/", "https://evilpinterest.com/", "https://www.pinterest.com@evil.com/", "http://pinterest.com/", "https://pinterest.com:8443/", "https://ads.pinterest.com/", "https://help.pinterest.com/", "https://pinterest.com./", "javascript:alert(1)", "file:///tmp/a", "https://pinterest.invalid/"] { expect(!NavigationPolicy.isPinterest(url(value)), "blocked \(value)") }
expect(NavigationPolicy.providerEntry(url("https://accounts.google.com/o/oauth2/v2/auth?state=a")) == .google, "Google authorization recognized")
expect(NavigationPolicy.providerEntry(url("https://www.facebook.com/v22.0/dialog/oauth?client_id=1")) == .facebook, "Facebook authorization recognized")
expect(NavigationPolicy.providerEntry(url("https://appleid.apple.com/auth/authorize?client_id=1")) == .apple, "Apple authorization recognized")
expect(NavigationPolicy.providerEntry(url("https://accounts.google.com/")) == nil, "Google homepage is not sign-in entry")
expect(!NavigationPolicy.isProviderPage(url("https://www.facebook.com/marketplace/"), provider: .facebook), "auth cannot browse Facebook")
expect(NavigationPolicy.isProviderPage(url("https://accounts.google.com/signin/v2/challenge/pwd"), provider: .google), "Google challenge allowed")
expect(!NavigationPolicy.isProviderPage(url("https://accounts.google.com.evil.com/signin/"), provider: .google), "provider suffix attack blocked")
expect(FilterParser.parse("pinterest.*##.ad:upward(1)").selectors.isEmpty, "unsupported operator rejected")
expect(FilterParser.parse("pinterest.*##.ad:matches-attr(foo)").selectors.isEmpty, "unknown extended selector rejected")
let scoped = FilterParser.parse("pinterest.com##.ad\npinterest.*##.other\npinterest.com#@#.other")
expect(scoped.cosmeticRules.first?.hosts == ["pinterest.com", "www.pinterest.com"], "specific filter retains host scope")
expect(scoped.cosmeticRules.last?.hosts.contains("www.pinterest.co.uk") == true && scoped.cosmeticRules.last?.hosts.contains("www.pinterest.com") == false, "exception removes only matching hosts")
expect(NavigationPolicy.isChallenge(url("https://www.google.com/recaptcha/api2/anchor?k=1")), "scoped reCAPTCHA frame allowed")
expect(!NavigationPolicy.isChallenge(url("https://www.google.com/search?q=test")), "challenge permission cannot browse Google")
expect(!NavigationPolicy.isChallenge(url("https://www.google.com.evil.com/recaptcha/api2/anchor")), "challenge suffix attack blocked")
expect(NavigationPolicy.providerTransition(url("https://appleid.apple.com/auth/authorize"), initiator: url("https://www.pinterest.com/login/"), isMainFrame: true, trustedBlank: false) == .apple, "Pinterest can initiate Apple")
expect(NavigationPolicy.providerTransition(url("https://appleid.apple.com/auth/authorize"), initiator: url("https://www.pinterest.com/login/"), isMainFrame: false, trustedBlank: false) == nil, "iframe cannot select provider")
expect(NavigationPolicy.providerTransition(url("https://appleid.apple.com/auth/authorize"), initiator: url("about:blank"), isMainFrame: true, trustedBlank: true) == .apple, "Pinterest-created blank preserves auth entry")
expect(NavigationPolicy.providerTransition(url("https://appleid.apple.com/auth/authorize"), initiator: url("about:blank"), isMainFrame: true, trustedBlank: false) == nil, "untrusted blank cannot initiate auth")
expect(NavigationPolicy.providerTransition(url("https://appleid.apple.com/auth/authorize"), initiator: url("https://evil.com/"), isMainFrame: true, trustedBlank: true) == nil, "outside initiator cannot select provider")
let sample = """
pinterest.*##[data-test-id="promoted-pin"]
pinterest.com##.keep
pinterest.com#@#.keep
example.com##.other
pinterest.com,~www.pinterest.com##.excluded
pinterest.*##+js(json-prune, resource_response.data.[-].ad_data)
pinterest.*##body:style(overflow:auto)
pinterest.*##div > div[data-grid-item="true"]:has([data-test-pin-id] span:contains(/Promoted\\s*by|広告/))
pinterest.*##div > div[data-grid-item="true"]:has([data-test-pin-id] div:matches-css(before, content:/Promoted\\s*by|広告/))
pinterest.com##.bad:contains(/(a+)+/)
pinterest.com##a[href*="&epik="]
"""
let parsed = FilterParser.parse(sample)
expect(parsed.selectors == ["[data-test-id=\"promoted-pin\"]"], "exceptions, unsafe href-only rules and unsupported syntax skipped")
expect(parsed.textRules.count == 2, "Pinterest procedural labels converted")
expect(parsed.textRules.first?.pattern == "Promoted\\s*by|広告", "bounded label pattern preserved")
expect(parsed.textRules.last?.pseudo == "::before", "pseudo-content label supported")
expect(FilterParser.parse("pinterest.*##.ad\npinterest.*##.ad").selectors.count == 1, "selectors deduplicated")
expect(FilterParser.parse("~pinterest.com##.x").selectors.isEmpty, "negative-only domains rejected")
if CommandLine.arguments.count > 1 {
 let live = try String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8)
 let result = FilterParser.parse(live)
 expect(result.textRules.count >= 2, "live maintained list yields procedural promoted-pin rules")
 print("Live filters: \(result.selectors.count) CSS, \(result.textRules.count) procedural")
 if CommandLine.arguments.count > 2 { try JSONEncoder().encode(result).write(to: URL(fileURLWithPath: CommandLine.arguments[2]), options: .atomic) }
}
print("\(checks - failures)/\(checks) checks passed")
exit(failures == 0 ? 0 : 1)
