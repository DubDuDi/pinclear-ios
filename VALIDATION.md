# Version 1.0.4 (5) — embedded feed harness and sponsored-card filtering

The embedded-app harness (`scripts/capture-app-feed.sh`) captures the actual
`WKWebView` document and writes `build/live-feed.html` plus structured
`build/live-feed.json`. It does not reuse Chrome cookies and refuses to report
a feed when the app is still on `/login`.

A fresh authenticated embedded-feed capture observed sponsored cards using
`data-grid-item="true"`, `data-test-id="pin"`, and a current
`data-test-id="related-pins-name"` block whose text concatenates the advertiser
label and `Sponsored`. The app's filter diagnostics reported two text matches
and two hidden cards in that capture. The captured cards included Arabian Oud
and Temu; no advertiser-specific rule was added.

The runtime also covers the older `pinrep-footer` linked shape, generic
promoted/accessibility markers, dynamic insertion, virtualized reuse, and
positioned masonry reflow after hidden cards. The Pinterest app-install prompt
(`Woohoo! You're ready to go.`) is hidden from the embedded page.

Focused WebKit regression: 35/35 checks passed. The suite includes the exact
`related-pins-name` structure, linked sponsored footer cards, the app-install
sheet, dynamic/virtualized card reuse, and masonry-gap collapse. A fresh Debug
simulator build/install/launch also succeeded.

The live-feed harness is the authoritative app-level evidence. Chrome DOM
inspection is useful for discovering a changed Pinterest layout, but it is not
treated as proof of what the embedded app received.

---

# Version 1.0.3 (4) — locked zoom and matching native chrome

Requested behavior: no browser zoom, Pinterest-coloured status/home safe areas,
and settings hidden behind a three-finger single tap.

PinterestWebView disables native pinch, keeps pageZoom at 1 and clamps browser
zoom to the document's normal fitted minimum. This preserves provider documents
without a mobile viewport: the fixture's 980px layout fits the 402px view rather
than being clipped. Pinterest's own viewport additionally fixes min/max scale
at 1 and disables user scaling; input sizes prevent focus zoom. Provider pages
receive only the native lock, preserving their scripts and supplied popup config.

The isolated presentation script samples top/bottom CSS backgrounds and opacity
groups independently. Native handling accepts only main-frame HTTPS Pinterest
origins and bounded RGB data. Safe-area views take those colours and status-bar
contrast follows the top colour. Scroll tint sampling is separately debounced;
route/theme/mutation/transition/resize changes refresh it. Home-indicator
foreground remains system-managed. Background images are not pixel-sampled.

Floating settings UI was removed. ThreeFingerSettingsAccess requires three
simultaneous touches and one tap, opening the existing native settings sheet.

Verification (CLI/test harnesses only, no Computer Use):
- Core/filter/colour/return regressions: 67/67 passed against the existing list.
- Mac WebKit: 23/23 passed including fixed viewport, separate edge colours,
  dynamic changes, grouped translucency and async sign-in callback preservation.
- iOS 27 native fixture: 25/25 passed including pinch unavailable/disabled,
  native fitted-scale lock, focus/programmatic zoom refusal, provider fitting,
  safe-area colours/status contrast, three-finger configuration/no floating
  button, and all prior callback/HTTP-redirect cases.
- Release simulator and unsigned iPhone builds succeeded.

Physical three-finger gesture delivery and OS-level accessibility Zoom were not
exercised by the CLI fixture. OS accessibility magnification is outside the app's
browser zoom controls. Real-account OAuth success remains account-dependent.

---

# Version 1.0.2 (3) — Google callback handoff

User symptom: Google remembered the account, then Pinterest stayed on its login
screen. Two concrete wrapper failures were identified: Google GIS iframe/popup
navigation was blocked, and closing the provider popup reloaded the opener,
interrupting the site's asynchronous session callback.

The credential-free WebKit regression reproduced lost callback and form state
under the old reload behavior; both pass when the opener is preserved. Root
and bounded auth views now share HTTPS/exact-host frame gates. Only Google
GIS iframe paths under Pinterest, and proven blank children they create, can
initiate their provider popup. No Google account/token values are read or
forwarded by native code. The website handles its original credential callback.

Completion is scoped to a view/ancestor branch and an eligible WKNavigation,
including HTTP redirects within that same navigation. Older content loads,
unrelated siblings, callback/resource documents, auth-bearing query/fragment
URLs and superseded attempts cannot auto-complete the session. Inherited
provider popups retain the original flow. Cancel/window.close preserve the
opener; Done explicitly opens Pinterest home. The preemptive Google warning
was removed so it does not interrupt an otherwise compatible web flow.

Evidence:
- Core navigation/return/filter tests: 62/62 passed against the existing list.
- Mac WebKit checks: 18/18 passed, including async callback/form preservation.
- Separate iOS 27 fixture: 14/14 passed. It uses the shared production action/
  response gates and return tracker, a blank-first Google-style cross-origin
  iframe popup, delayed postMessage completion, a late content-load finish,
  and a real HTTP 302 on loopback. No real Google/Pinterest account is used.
- Optimized simulator and unsigned iPhone builds succeeded.
- iOS 27 Release app launch-survival check passed.

The fixture's HTTP transport exception is limited to its separate test app;
the production app's transport policy and persistent store identifier are
unchanged. The real Google/Pinterest account flow still requires the user's
retry with 1.0.2; fixture success is not a claim of server-authorized login.
Google can independently reject embedded OAuth depending on the actual flow.

---

# Version 1.0.1 (2) — iOS 27 startup fix

The previous version reproduced an immediate iOS 27 crash with
`EXC_BREAKPOINT (SIGTRAP)`. Its top frame was
`___UIApplicationEvaluateRuntimeIssueForNoSceneLifecycleAdoption_block_invoke`.
Simulator logs stated that UIScene lifecycle was required for apps built with
this SDK. The user's pasted report confirmed the same failure.

Fix: AppDelegate supplies the scene configuration; SceneDelegate owns the
UIWindow initialized with its UIWindowScene; Info.plist declares that scene and
delegate. Single-scene behavior and the existing persistent WebKit store remain.
The exact display name is `pintereset`; the icon is a byte-identical copy of the
user's opaque 1024px Pinterest PNG. Both compiled simulator/device bundles have
that name, AppIcon and the resolved SceneDelegate class.

CLI-only simulator regression, without Computer Use:
- Baseline iOS 27 launch-survival test: failed because the process exited.
- Fixed Debug app on iOS 27: survived 20 seconds and rendered Pinterest login.
- Fixed Debug app on iOS 26.4: survived 12 seconds and rendered Pinterest login.
- Fixed Release app on iOS 27: initial and repeat launch-survival checks passed.
- Policy/filter parser regression: 39/39 checks passed against the existing list.
- Debug/Release simulator and unsigned Release iPhone builds succeeded.
- App version increased to 1.0.1 (2). The replacement IPA still requires signing.

No real-account authentication, physical-device installation or OAuth changes
were part of this fix. The evidence below records the original filtering checks.

---

# Delivery validation — 1 October 2026

Environment: Xcode 27.0 (27A266a), iOS 17 minimum, iPhone 17 Pro simulator on iOS 26.4.

- Foundation navigation/filter parser: 39/39 checks passed against the live list.
  Includes trusted-host boundaries, schemes, ports, provider entrypoints, iframe
  transitions, blank-window provenance, challenge paths, unsupported filter
  syntax, scoped exceptions, procedural labels and current-list parsing.
- Real macOS WebKit harness: 16/16 checks passed. The app's actual URLSession
  updater downloaded and activated the online filters. WebKit compiled current
  CSS/network rules. DOM fixtures verified minimum input sizing, pinch-zoom
  retention, viewport-fit, label/pseudo-label ad hiding, organic preservation,
  dynamic insertion, text/attribute reuse restoration and live isolated-world
  updates without reloading the page.
- Debug iphonesimulator build: succeeded.
- Release iphoneos build with code signing disabled: succeeded.
- Simulator app installed, launched and rendered the live Pinterest welcome
  and login pages. The final delivery screenshot shows the live login page.
- Source review covered redirect/iframe guards, popup configuration/opener
  retention, nested provider contexts, sibling closing, failing-view retries,
  cache freshness recovery, transfer bounds and update activation.
- Build logs contain only Xcode's benign AppIntents metadata-extraction notice
  because this app has no AppIntents.framework dependency.

Not verified with a real account: successful Pinterest email/password session,
relaunch persistence of a server-authorized account, provider OAuth completion,
Apple web-login availability, authenticated feed/search/board ad coverage,
physical-device keyboard focus/rotation, media capture/upload and accessibility
interaction. The simulator UI app was unavailable to the desktop automation
surface; rendering was verified through simctl screenshots and real WebKit
fixtures. No credentials were entered and no account state was imported.

Known constraint: Google prohibits embedded OAuth user agents. Pinterest's
third-party Google login cannot be guaranteed without Pinterest cooperation.
No user-agent spoofing, token interception or unsupported Safari-cookie transfer
was introduced. Facebook login is discontinued by Pinterest; Apple web-login
support remains dependent on the site/provider.

Cosmetic filtering is best-effort as upstream selectors and Pinterest DOM change.
The unsigned IPA cannot install on an iPhone until it is signed. No physical-device
install, App Store submission or remote Git publication was performed.
