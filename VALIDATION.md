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
is never hidden; its exact Woohoo sheet instead continues to Pinterest home
through native navigation, so presentation filtering
cannot hide a shared login container.

Focused WebKit regression: 35/35 checks passed. The suite includes the exact
`related-pins-name` structure, linked sponsored footer cards, the unfiltered
app-install sheet with its automatic Continue in browser action,
dynamic/virtualized card reuse, and masonry-gap collapse. A fresh Debug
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
The exact display name is `Pinterest`; the icon is a byte-identical copy of the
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
# Version 1.0.4 (6) — ad removal and masonry stabilization

Reflow now tracks each cell's latest Pinterest transform, groups offsets by
grid and column, and preserves virtualized list height rather than shrinking
it to the currently mounted cells. Changed card heights and image loads trigger
a rescan; unchanged transforms are not rewritten. The visible pin remains
anchored when an ad above the viewport is removed. Inner cosmetic matches hide
their containing grid cell, and disabling filtering restores generic ads and
the latest Pinterest positions.

Verification on 2 October 2026: Foundation policy/parser 82/82; real macOS
WebKit 54/54. The WebKit suite covers grid isolation, column isolation, stale
baseline replacement, repeated rescans, organic reuse, ad-height changes,
viewport anchoring, offscreen list extent, and filter-off restoration.
Physical-device scrolling remains to be checked.
# Version 1.0.4 (7) — startup, loading and rendering performance

The first WebView request starts before asynchronous filter preparation.
Cached/bundled cosmetics are available immediately, compiled rule lists use
content-addressed cache identities, and maintained-list parsing runs in a
utility task away from the main actor. Returning content sessions start at
Pinterest home. Online refresh waits for the initial page to settle.

The native shell has initial, slow-load/retry, navigation-progress and
renderer-restoring states. Native tint transitions use the display's maximum
supported frame-rate hint and the high-refresh iPhone opt-in, with Reduce
Motion honored. WebKit controls webpage rendering; physical 120 Hz delivery
has not been measured.

DOM mutations coalesce into frame-aligned scans after scroll idle. Color
conversion is cached and recurring per-scan logging/marker dumps are removed.
In the WebKit scroll regression, scans remained at 31 during continuous events,
advanced to 32 after idle, then stopped. All 61 WebKit checks and 82 core
policy/parser checks passed; simulator Debug and iPhone Release builds passed.

Two simulator runs survived 12 seconds. Controller-relative measurements:
first request 0.091/0.104 seconds, native appearance 0.219/0.244 seconds,
filter readiness 0.249/0.259 seconds, first commit 1.463/1.580 seconds,
first finish 5.092/5.026 seconds. These are current-run measurements, not a
before/after benchmark or a physical-device frame-rate result. Artifacts are
under `outputs/performance-1.0.4-7/`.

# Version 1.0.4 (9) — theme continuity and prepaint masonry

Each requested task is tracked separately below.

1. **Follow the current or last Pinterest theme.** The isolated presentation
   script now reports the composed page background independently from the top
   and bottom edge colours. The native controller saves only validated RGB
   palettes after a stable visible handoff. Scene creation, the root view,
   WebView, under-page surface, scroll view and safe-area fills restore that
   page colour before the first request.
2. **Show an actual Pinterest-style splash until fully ready.** The system
   launch storyboard and the app-owned continuation use the same centered
   Pinterest mark. The continuation is mark-only during normal loading; status,
   activity and retry controls appear only after 12 seconds. The WebView remains
   hidden until page completion, filters are prepared, visible images settle,
   app-conversion sheets are gone and layout reports stable for two frames.
3. **Remove launch container/theme gaps.** While content is hidden, both native
   safe areas are painted with the same saved page colour, without tint
   interpolation. The next live palette is buffered and applied atomically when
   the settled document is revealed.
4. **Remove masonry gaps before display.** Hidden grid cells are classified in
   the mutation fast lane and each list/column is packed before the next painted
   frame. The algorithm keeps the current virtualized scroll origin and list
   height, preserves the visible anchor, handles recycled cells and changed
   image heights, and disables transitions only on managed masonry wrappers.
5. **Prevent app-conversion and search-page promotional gaps.** Dedicated
   app-upsell structures are removed before readiness. The captured immersive
   search hero is removed by structure while ordinary suggested-search rows and
   the search field remain, with header spacing restored when filtering is off.

The independent product-owner review found a same-URL reload race in the first
implementation: filter generation did not identify the document, so an old
page could theoretically lend readiness to its replacement. Technical support
added an immutable isolated-world document identity and a navigation/commit
gate. Provisional navigation invalidates the old binding without evaluating
new configuration into the old page; only the newly committed document can
bind, finish and satisfy its own settled handshake. Deterministic tests cover
late old-page readiness before/after a generation change, overlapping
navigations and a replacement document finishing while still unsettled.

Final verification on 3 October 2026: Foundation 111/111; macOS WebKit 76/76;
native simulator fixture 33/33; final Debug simulator build succeeded. A fresh
logged-in live Pinterest feed reported 11 mounted cards, 3 hidden sponsored
cards, `gridGapCount: 0` and `ready: true`. The early capture and UX launch
recording show a uniform mark-only splash; simulator launch-transition dimming
affects the entire surface together and is not a container mismatch. In the
post-review 15-second launch, request/native/filter times were
0.084/0.203/0.227 seconds, page commit/finish were 2.446/10.071 seconds, and
filtered presentation readiness was 11.042 seconds. Evidence is in
`outputs/theme-ready-1.0.4-9/` and `outputs/ux-quality-check/`.

The final unsigned iPhone Release build succeeded for arm64 and was packaged as
`PinterestClean-unsigned.ipa`, version 1.0.4 build 9. ZIP integrity passed; the
payload contains the compiled `LaunchScreen.storyboardc`, has no `_CodeSignature`
or embedded provisioning profile, and contains no macOS resource-fork metadata.
SHA-256: `57d29281926fdfc9722e75575bcecd2452c9ba984da12e324cc8c91528717783`.
It still requires valid signing/provisioning before physical-device installation.

# Version 1.0.4 (10) — immediate top repack and stable status theme

Returning from a virtualized mid-feed window to the top now schedules one
lightweight masonry reflow on the next frame. It reuses the existing measured
cells and does not invoke the deferred full rule scan, removing the visible
pause before the leading columns repack. Continuous scrolling still avoids
full DOM scans, and scroll-position anchoring remains intact away from the top.

Scroll events no longer request page-edge colour sampling. The native status
area and status-bar foreground now follow the validated Pinterest page/app
theme only, so feed imagery and headers moving beneath it cannot retint it.
The bottom safe-area colour remains independently derived from Pinterest's
footer when content is visible.

Regression verification on 3 October 2026: the new WebKit test failed before
the implementation because the retained virtualized origin remained at 41 px
after returning to the top, then passed with a 0 px packed origin before the
next sampled paint. The scroll-listener regression confirms it cannot schedule
native chrome resampling. Native theme tests failed 3 status-theme assertions
before the change and passed all 33 checks afterward. The complete WebKit suite
passes 78/78.

Foundation checks pass 111/111. The Debug simulator build succeeded and
survived the 15-second launch check; request/native/filter readiness occurred at
0.088/0.219/0.246 seconds, commit/finish at 1.312/4.973 seconds, and settled
presentation at 5.865 seconds. The fresh logged-in feed contained 10 mounted
cards with 3 sponsored cards hidden, `gridGapCount: 0`, and `ready: true`.

The final unsigned arm64 Release IPA is version 1.0.4 build 10. ZIP integrity,
compiled launch storyboard, source-matching `native.js`, absence of signing and
provisioning files, and absence of macOS resource-fork metadata were verified.
SHA-256: `20d233c8e10a92c175dfa9a200f9f425c2752a28eff7396684218e52cb08a6a7`.

# Version 1.0.4 (11) — post-masonry image visibility

The reproducible failure occurred when masonry moved an offscreen card into the
visible viewport after Pinterest had already processed that scroll event. The
card became visible, but Pinterest's lazy loader did not assign or request its
image until a later user scroll. A deterministic WebKit fixture reproduced this
ordering: the card packed from 900 px to 0 px while its image remained unloaded.

Masonry now emits one frame-coalesced post-layout visibility notification after
it changes card transforms or restores/hides a recycled cell. Pinterest retains
ownership of lazy source assignment; the notification simply lets its own
visibility observers reevaluate the final geometry. Any already-visible lazy
image is promoted to eager loading, and decoded loaded images are requested for
presentation. Synthetic visibility events are excluded from PinterestClean's
own scroll work, preventing scan or repack loops.

The WebKit regression failed before the change and passes afterward without a
second user scroll. The full WebKit suite passes 80/80. A DEBUG simulator
visibility harness now performs repeated down/up traversal, records video and a
final screenshot, and captures card/image layout, load, hidden, and resource
state. Its final 53-sample logged-in run reported zero images or organic cards
still blank, stuck, or wrongly hidden after the five-second hold.

The unsigned arm64 Release IPA is version 1.0.4 build 11. ZIP integrity,
source-matching `native.js`, launch storyboard inclusion, and absence of signing,
provisioning, and macOS metadata were verified. SHA-256:
`2ba3ada565450c4b192c6540df1e39a6cddcc55269bc55da07c8e5bb4ff214ae`.

# Version 1.0.4 (12) — mapped advertisers and supplied splash

Captured sponsored-card destinations are now hard-targeted before paint:
`www.temu.com`, `daellia.com`, `taazur-aldarb.sa`, `sa.arabianoud.com`,
`tanatel.com.sa`, `archifol.io`, and `ad.doubleclick.net/ddm/trackclk`.
Temu campaign parameters `_x_ads_channel=pinterest`, `_x_vst_scene=adg`, and
`adg_ctx` are also permanent high-confidence signatures. Ordinary external
links remain visible in the regression fixture.

The advertiser fixture failed all eight mapped-card assertions before these
rules and passes afterward. The full real-WebKit suite passes 89/89. In a fresh
logged-in feed, 23 cosmetic and 5 text rules hid three sponsored cards; two
were independently matched by the mapped Arabian Oud and Taazur destination
rules, while the generic Sponsored structure caught the third Etsy card.
`gridGapCount` remained zero and presentation readiness remained true. The
post-change visibility traversal reported zero blank, stuck, unrendered, or
wrongly hidden organic images.

The supplied Pinterest 14.38 `launch_screen_animation.json` is bundled exactly.
A strict parser reads its 375×812 canvas, 103×102 mark, 24 fps / 25-frame
timeline, and 100%→60%→100% scale keyframes. The app-owned splash renders those
keyframes natively with their cubic timing curves and repeats until Pinterest
is ready; Reduce Motion retains the static final mark. The system launch screen
uses the same 103×102 first-frame artwork. Core validation passes 116/116 and a
simulator recording confirms the continuous pulse across launch handoff.

The unsigned arm64 Release IPA is version 1.0.4 build 12. ZIP integrity,
source-matching `native.js`, the exact 3,648-byte supplied animation JSON,
compiled launch storyboard, display name `Pinterest`, and absence of signing or
provisioning files were verified. SHA-256:
`bbbe12dc07e952048c84baed6905f99b6f9bd4fe7d2fb8d34ab2acd65c5293bd`.
