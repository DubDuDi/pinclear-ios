# pintereset

A standalone iPhone client with a native UIKit shell around Pinterest, isolated
persistent web storage, generic ad filtering, and Pinterest-only browsing.
Requires iOS 17 or later. No package installation or API credentials are needed
to build the client. This is an independent project.

## Run

Open `PinterestClean.xcodeproj` in Xcode, choose the shared **PinterestClean**
scheme and an iPhone simulator, then Run. For an actual iPhone, select your
Apple development team under Signing & Capabilities and choose your device.
The included unsigned IPA needs signing before it can be installed.

The app opens Pinterest's login page. Pinterest controls login and subsequent
routing. Its website remains the source of pins, search, boards, saves, profile,
and account behavior. The app adds no address field or general browser tabs.

## App behavior

- Persistent data store with its own UUID, isolated from Safari and unrelated
  app web views. The client never extracts or exports account tokens.
- Full-width Pinterest content with independently matched native top/bottom
  backgrounds. Page-edge colours update with route, theme, scrolling and
  transitions, including translucent header groups. Status text contrast follows
  the top colour; the system controls the home-indicator foreground. The notch,
  home indicator and system safe areas remain clear of interactive content.
- Native back swipe, loading and retry states, inline media,
  platform file uploads, password autofill, and interactive keyboard dismissal.
- Normal browser scrolling without edge bounce, including sign-in sheets.
  Pull-to-refresh is disabled; use **Reload Pinterest** in the three-finger
  settings menu to refresh.
- Browser zoom is disabled: Pinterest uses a fixed 1x viewport, inputs retain
  minimum 16px sizing, and native pinch/page/focus scaling is locked. Provider
  pages keep their normal fitted width while further zoom remains disabled.
- The floating settings control is hidden. A three-finger single tap anywhere
  in the Pinterest view opens native settings: filter on/off, online refresh,
  ad-filter diagnostics, reload and Back. Diagnostics report only rule and
  match counts for the current page; they never expose page text, cookies or
  account data. Disabling filters does not disable navigation isolation.
- HTTPS navigation checks reject deceptive suffixes, userinfo, nonstandard
  ports, unlisted hosts, custom schemes, nonrenderable downloads and external
  pin links. Response redirects are checked too. Link previews and web context
  menus are suppressed so they cannot launch a general browser.
- Only specific reCAPTCHA, hCaptcha and Turnstile challenge iframe paths are
  excepted from the frame navigation lock. These exceptions never permit
  top-level navigation. Images, scripts and other subresources remain governed
  by WebKit and conservative content-blocker rules, rather than a network-wide
  Pinterest-only firewall.

## Ad filtering

The app ships an attributed snapshot of Pinterest cosmetic rules from AdGuard
Base (1 October 2026), plus a small explicit promoted-pin baseline. It checks
for updates on launch, once per day after a successfully activated update, and
when requested in settings. Downloads are HTTPS-only, restricted to the filter
service, limited to 10 MB and time-limited. Updates compile before activation
and atomic cache replacement. Failure keeps the last working protection.

The parser retains each cosmetic rule's Pinterest host scope and applies
exceptions only on their applicable hosts. It translates a bounded subset of
promoted-label procedural rules, including CSS pseudo-content, into local DOM
matching. Generic Pinterest sponsored-card structures are covered through
`data-test-id="related-pins-name"`, `data-test-id="pinrep-footer"`, linked
footer markers, accessibility markers, and promoted-card attributes. No
advertiser name is used as a rule. No downloaded JavaScript runs. Unsupported
extended-filter syntax, scriptlets, excluded-host rules and API-response
modifications are omitted.
Invalid CSS candidates are isolated during fallback validation. Network rules
block five known third-party advertising domains only on Pinterest pages and
are bypassed for the Pinterest login path. Provider sheets have no blockers or
injected presentation scripts.

Cosmetic rules rescan debounced DOM changes and restore virtualized cells when
an ad is reused as an organic pin. The runtime also reflows Pinterest's
positioned masonry columns after hidden sponsored cards and restores original
positions when cards become organic again. The Pinterest app-install prompt
(`Woohoo! You're ready to go.` / Open app / Continue in browser) is removed
from the embedded page. Updates reach the current document in an isolated
script world without reloading it. Pinterest can change its markup; complete
ad removal on every future layout is not guaranteed.

See `NOTICE.md` and `LICENSE` for filter attribution and GPL-3.0 distribution.

## Authentication boundaries

Pinterest email/password uses its original secure website flow, unmodified
user agent and isolated persistent cookies. A separate ten-minute sign-in sheet
handles recognized provider authorization paths. Actual WebKit popup configs
are retained, including nested windows, so opener relationships survive. Provider
pages have no ad rules or app scripts. Closing a provider popup preserves the opener and its asynchronous JavaScript
callback instead of reloading the Pinterest login page. Google GIS iframes are
allowed only under a Pinterest top-level page, including their required popup
initiation. A completed first-party content page can return to the main view;
resource/callback documents and OAuth-bearing URLs are never treated as completed
content. Cancel preserves the original page; Done explicitly opens Pinterest home.

**Google OAuth cannot be guaranteed in this client.** Google disallows embedded
user agents such as WKWebView and can return `disallowed_useragent`. Without
Pinterest-owned OAuth/native integration and callback authority, an external
ASWebAuthenticationSession is not a documented way to transfer Pinterest's
Safari cookies into WKWebView. This app does not spoof its user agent or claim
such a transfer works. Compatible Google web flows run without a preemptive
warning that could interrupt the popup. Pinterest email/password remains an
alternative if Google rejects the embedded browser.

Pinterest currently documents Facebook login as discontinued. Its Apple login
instructions refer to iOS availability, but do not establish that Apple login is
available on the mobile website or supported by this third-party client. The
host/path bridge preserves compatible web flows if Pinterest provides them;
it does not add missing provider buttons or claim provider support.

Primary references:
- https://help.pinterest.com/en/article/log-in-and-out-of-pinterest
- https://developers.google.com/identity/protocols/oauth2/native-app
- https://developer.apple.com/documentation/authenticationservices/aswebauthenticationsession
- https://developer.apple.com/documentation/webkit/wkuidelegate
- https://webkit.org/blog/3476/content-blockers-first-look/
- https://webkit.org/blog/10882/app-bound-domains/

## Validation

### Embedded live-feed harness

The app has a CLI-only harness that inspects the embedded `WKWebView`, not
Chrome. It builds and installs the app, launches it with a debug dump flag,
waits for a real non-login feed, and writes the app's actual DOM to:

```sh
scripts/capture-app-feed.sh build/live-feed.json
```

Outputs:

- `build/live-feed.json`: URL, card count, card text/attributes, hidden state,
  footer links, and filter diagnostics.
- `build/live-feed.html`: the full `document.documentElement.outerHTML` captured
  inside the embedded app.

The harness never imports Chrome cookies. Pinterest must be logged in inside
the app's isolated WebKit data store. If the app is still on `/login`, the
harness fails instead of presenting a stale or guessed feed dump.

The deterministic harness also covers the exact classes of cards observed in
the live app: `related-pins-name` sponsored labels, linked sponsored footers,
generic promoted markers, dynamic insertion, virtualized reuse, and masonry
reflow.

### Maintained-list and simulator harness

```sh
scripts/test-adblock.sh
scripts/test-adblock.sh --live
```

This downloads the maintained filter source, records its SHA-256/size, runs
the core parser checks, runs the real macOS WebKit fixture suite, builds and
launches the simulator app, and optionally verifies that the public
`adblock-tester.com` page is reachable. The live page probe is a reachability
check; the embedded-app DOM dump above is the authoritative app-level check.

Credential-free iOS callback regression (uses a separate fixture app/storage):

```sh
python3 scripts/test-auth-simulator.py <booted-simulator-udid>
```

The fixture models Google's cross-origin identity iframe, a child popup using
WebKit's supplied configuration, postMessage forwarding and asynchronous
Pinterest completion, late navigation ordering, and a loopback HTTP redirect.
It uses synthetic local URLs and no real accounts.


Startup regression (CLI-only, boot the device first):

```sh
python3 scripts/test-launch.py <simulator-udid> build/Simulator/Build/Products/Debug-iphonesimulator/PinterestClean.app --duration 20
```

The app adopts UIKit's scene lifecycle through AppDelegate, SceneDelegate and
its scene manifest. This is required for apps built with the iOS 27 SDK.
Version 1.0.1 (2) fixes the legacy-lifecycle startup trap, displays `pintereset`
and uses the user's supplied Pinterest icon.


Run Foundation policy/parser tests:

```sh
scripts/test-core.sh
```

For live-list parser and real macOS WebKit DOM/compiler tests:

```sh
curl --fail --location https://filters.adtidy.org/extension/ublock/filters/2.txt -o build/adguard-base.txt
scripts/test-core.sh "$PWD/build/adguard-base.txt"
scripts/test-webkit.sh "$PWD/build/adguard-base.txt"
```

The WebKit harness uses an isolated nonpersistent fixture view and tests actual
rule compilation, 16px inputs, locked zoom, viewport-fit, text and pseudo-label
ads, organic content preservation, dynamic DOM changes, attribute-only cell reuse
and live config updates. It requires macOS WebKit rendering-process access.

Build unsigned targets:

```sh
xcodebuild -project PinterestClean.xcodeproj -scheme PinterestClean -sdk iphonesimulator -derivedDataPath build/Simulator CODE_SIGNING_ALLOWED=NO build
xcodebuild -project PinterestClean.xcodeproj -scheme PinterestClean -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' -derivedDataPath build/Device CODE_SIGNING_ALLOWED=NO build
```

`VALIDATION.md` records the actual delivery checks and remaining account/device
verification. No real account credentials are part of this repository.

## Source map

`Core/NavigationPolicy.swift`: trust boundaries and auth/challenge entrypoints.
`Core/FilterParser.swift`: scoped filter conversion without executing source code.
`Web/FilterStore.swift`: downloads, validation, last-known-good persistence and scripts.
`Web/OAuthController.swift`: bounded sign-in popup stack and provider navigation.
`Web/AuthResume.swift`: safe opener preservation and explicit first-party return.
`Core/AuthReturnTracker.swift`: navigation/view-scoped completion across redirects and attempts.
`Web/PinterestWebView.swift`: native fitted-scale zoom lock for all web views.
`Web/PageChromeController.swift` and `Core/ChromePalette.swift`: trusted page colours and native safe areas.
`Web/ThreeFingerSettingsAccess.swift`: hidden settings gesture.
`AppDelegate.swift` and `SceneDelegate.swift`: process/scene lifecycle and scene-owned window.
`PinterestController.swift`: native root, navigation delegates, settings and recovery.
`Resources/native.js`: isolated viewport, control sizing and cosmetic DOM matching.
`scripts/capture-app-feed.sh`: builds the app and dumps the embedded live DOM.
`scripts/test-adblock.sh`: maintained-list, WebKit, build and simulator harness.

The project file can be regenerated with `scripts/generate-project.py`.
The app uses the user-supplied Pinterest bitmap icon stored in the asset catalog.
