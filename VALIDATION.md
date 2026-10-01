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
