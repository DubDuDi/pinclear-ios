# PinClear

A standalone iPhone client displayed as **Pinterest**, with a native UIKit shell
around Pinterest, isolated
persistent web storage, generic ad filtering, and Pinterest-only browsing.
Requires iOS 17 or later. No package installation or API credentials are needed
to build the client. This is an independent project.

## Run

Open `PinterestClean.xcodeproj` in Xcode, choose the shared **PinterestClean**
scheme and an iPhone simulator, then Run. For an actual iPhone, select your
Apple development team under Signing & Capabilities and choose your device.
The included unsigned IPA needs signing before it can be installed.

First use opens Pinterest's login page. After a content page has loaded,
subsequent launches start at Pinterest home. Pinterest controls login and subsequent
routing. Its website remains the source of pins, search, boards, saves, profile,
and account behavior. The app adds no address field or general browser tabs.

## App behavior

- **Liquid Glass (iOS 26+):** native buttons (Try again, Cancel) and the
  download panel use `UIGlassEffect` / `UIButton.Configuration.glass()` via
  `Core/LiquidGlass.swift`, with blur/filled fallbacks on iOS 17–25.
  Pinterest's fixed bottom navigation is restyled as a floating glass capsule
  with CSS backdrop blur (web content cannot use native glass). System sheets,
  action sheets and bar buttons adopt glass automatically when built with the
  iOS 26+ SDK.

- The WebView and its initial cosmetic protection load immediately. Compiled
  rules are reused by content hash; online-list parsing runs at utility
  priority off the main actor after the initial page has settled.
- Initial loading is an actual Pinterest-style mark-only splash. It uses the
  last stable Pinterest page colour across the window, safe areas, WebView and
  overlay, then stays in place until filtering, image settlement and masonry
  packing report a stable presentation. Slow connections add a status and
  **Try again** after 12 seconds. Full-page navigations and reloads re-enter
  the same splash until the new committed document has finished and its own
  images, filtering, and masonry presentation are ready. In-page transitions
  keep the current Pinterest surface.
- The app-owned splash uses the supplied Pinterest 14.38 Lottie data: a
  103×102-point red/white mark pulsing from 100% to 60% and back over its
  original 25-frame, 24 fps timeline. Reduce Motion keeps the final static
  mark. The system launch storyboard uses the matching static first frame.
- Native transitions opt into the display's supported refresh rate, up to
  120 Hz on ProMotion devices, and respect Reduce Motion. WebKit and iOS still
  control webpage rendering and actual refresh rate; the app does not force
  an idle display loop.
- Page scans are coalesced and frame-aligned, deferred during active scrolling,
  and resumed after 160 ms of scroll idle. Returning a virtualized feed to its
  top performs a lightweight frame-coalesced masonry repack immediately; it
  does not wait for the full idle scan. Page colors use a bounded cache.
  Diagnostics remain available without per-scan logging.

- Persistent data store with its own UUID, isolated from Safari and unrelated
  app web views. The client never extracts or exports account tokens.
- Full-width Pinterest content with a native status area locked to the stable
  Pinterest page/app theme. Scrolling never resamples or retints the status
  bar; its text contrast follows the page theme. The web view extends to the
  bottom screen edge, so pins also render behind the home indicator (no
  separate bottom bar). Pinterest receives the inset via
  `env(safe-area-inset-bottom)`. The system controls the home-indicator
  foreground.
- Native back swipe, loading and retry states, inline media,
  platform file uploads, password autofill, and interactive keyboard dismissal.
- Image download actions from Pinterest's `i.pinimg.com` host and first-party
  image blobs open the native share sheet for saving or sharing the image.
  Download responses must be supported image types, and redirects remain
  restricted to the image download allow-list.
- Long-press a Pinterest image for **Download image** and, when the image links
  to a Pinterest pin, **Share pin**. A native progress panel shows the active
  download and provides **Cancel**. Only one image downloads at a time, and
  temporary files are removed after sharing, cancellation, or failure.
- Normal browser scrolling without edge bounce, including sign-in sheets.
  Pull-to-refresh is disabled; use **Reload Pinterest** in the three-finger
  settings menu to refresh.
- Browser zoom is disabled: Pinterest uses a fixed 1x viewport, inputs retain
  minimum 16px sizing, and native pinch/page/focus scaling is locked. Provider
  pages keep their normal fitted width while further zoom remains disabled.
  Native smart-zoom double taps are disabled while text selection and ordinary
  single taps remain available, preventing rapid tap bursts from zooming.
- The search landing page's immersive promotional/suggested-search hero and
  its carousel dots are filtered using their captured structural marker.
  The search field and ordinary suggested searches remain; header spacing is
  adjusted when needed and restored when ad filtering is disabled.
- The floating settings control is hidden. A three-finger single tap anywhere
  in the Pinterest view opens native settings: filter on/off, online refresh,
  ad-filter diagnostics, reload and Back. Diagnostics report only rule and
  match counts for the current page; they never expose page text, cookies or
  account data. Disabling filters does not disable navigation isolation.
- HTTPS navigation checks reject deceptive suffixes, userinfo, nonstandard
  ports, unlisted hosts, custom schemes, unsupported downloads and external
  pin links. Response redirects are checked too. Link previews and general web
  context menus are suppressed; the app supplies its own image action sheet.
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
downloaded JavaScript runs. Unsupported
extended-filter syntax, scriptlets, excluded-host rules and API-response
modifications are omitted.

Permanent high-confidence prepaint rules also cover captured campaign links
for Temu, Daellia, Taazur, Arabian Oud, Tanatel, Archifolio, and DoubleClick
click tracking. Temu's stable Pinterest campaign parameters are covered as
well. These intentionally advertiser-specific rules hide the whole grid cell;
the generic structural and localized-label rules remain the fallback.
Invalid CSS candidates are isolated during fallback validation. Network rules
block five known third-party advertising domains only on Pinterest pages and
are bypassed for the Pinterest login path. Provider sheets have no blockers or
injected presentation scripts.

Cosmetic rules rescan debounced DOM changes and restore virtualized cells when
an ad is reused as an organic pin. The runtime also reflows Pinterest's
positioned masonry columns after hidden sponsored cards and restores original
positions when cards become organic again. Reflow is isolated per grid and
column, follows Pinterest's updated cell positions and image sizes, preserves
the visible scroll anchor, and retains the virtualized list's offscreen height.
Affected cells are classified and packed synchronously from the mutation fast
lane before the next frame, while managed wrapper transitions are disabled, so
reserved ad space is never revealed and then visibly animated closed.
Updates reach the current document
in an isolated script world without reloading it. Pinterest can change its
markup; complete
ad removal on every future layout is not guaranteed.

When Pinterest shows its exact `Woohoo! You're ready to go.` app-install
sheet, the client requests a native navigation to Pinterest home. It does not
hide the sheet or interact with similarly named controls elsewhere.

Mobile app-conversion dialogs such as **Pinterest is better on the app** are
blocked using their dedicated `appUpsell-iframe` marker. The containing dialog
and its backdrop are hidden immediately, and its own `appUpsell-continue`
close button is activated with bounded retries to release Pinterest's modal
state. Generic mobile sign-in masks and ordinary pin text stay visible.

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

The DEBUG image-visibility harness performs a repeated down/up traversal of the
logged-in simulator feed, records synchronized video and a final screenshot,
and captures privacy-safe card/image geometry and load state. It fails when an
organic card remains hidden or an onscreen image remains unrendered for five
seconds:

```sh
python3 scripts/test-image-visibility.py <simulator-udid> <Debug-app-path>
```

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

Add `--startup-metrics` with a Debug build to record controller-relative times
for the first request, native visibility, filter readiness, page completion and
the first filtered/stable presentation. The harness checks that the first
request does not wait for filter preparation and that content cannot reveal
before completion and presentation readiness.

The app adopts UIKit's scene lifecycle through AppDelegate, SceneDelegate and
its scene manifest. This is required for apps built with the iOS 27 SDK.
Version 1.0.1 (2) fixes the legacy-lifecycle startup trap, displays `Pinterest`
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
`Core/LaunchAnimationSpec.swift`: strict parser for the supplied Pinterest splash timeline and scale keyframes.
`Web/PinterestWebView.swift`: native fitted-scale zoom lock for all web views.
`Web/PageChromeController.swift` and `Core/ChromePalette.swift`: trusted page colours and native safe areas.
`Web/ThreeFingerSettingsAccess.swift`: hidden settings gesture.
`AppDelegate.swift` and `SceneDelegate.swift`: process/scene lifecycle and scene-owned window.
`PinterestController.swift`: native root, navigation delegates, settings and recovery.
`Resources/native.js`: isolated viewport, control sizing and cosmetic DOM matching.
`Resources/launch_screen_animation.json`: supplied Pinterest 14.38 launch animation data.
`scripts/capture-app-feed.sh`: builds the app and dumps the embedded live DOM.
`scripts/test-adblock.sh`: maintained-list, WebKit, build and simulator harness.

The project file can be regenerated with `scripts/generate-project.py`.
The app uses the user-supplied Pinterest bitmap icon stored in the asset catalog.
