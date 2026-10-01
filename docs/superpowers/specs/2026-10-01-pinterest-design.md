# Pinterest Clean iOS design

User intent: a dedicated, edge-to-edge iPhone Pinterest client under /Users/kleja, using Pinterest's web experience with a native shell, ad removal, persistent authentication and no outside browsing.

## Architecture
UIKit + WKWebView, iOS 17+, no external runtime dependencies. A persistent dedicated WKWebsiteDataStore UUID isolates cookies/cache from other app views. Full-screen root with safe-area-aware content and native loading, recovery, settings and authentication sheet. Preserve native WebKit user agent, password autofill, keyboard, photo uploads, video playback and back gestures. Do not intercept fetch/XHR or mutate Pinterest response data.

## Isolation
Only HTTPS Pinterest hosts on an explicit regional-domain registry can navigate the main view. Validate scheme, userinfo, port, exact domain boundaries and every redirect. Block external pin links, downloads, custom schemes, new-window escapes and untrusted subframe navigation. Resource/CDN loading remains available. OAuth is a separate sheet sharing the data store and WebKit-created popup configuration. Only explicit provider authorization entrypoints open it; provider hosts are allowed only inside a ten-minute sign-in session. Preserve popup opener and return-to-Pinterest. No app-bound-domain switch, since that would restrict provider redirects. No URL-entry surface or automatic external-browser launch.

## Authentication constraint
Pinterest-owned email/password authentication is preserved. Provider scripts receive no ad filters or visual injection in the auth sheet. Google prohibits embedded user agents: arbitrary third-party Pinterest Google OAuth cannot be guaranteed without Pinterest-owned native integration/callback access. Never spoof the user agent, harvest tokens, claim ASWebAuthenticationSession cookies can migrate into WKWebView, or silently launch Safari. Explain the limitation when this provider is selected. Apple/Facebook sign-in remains dependent on provider policy and must be tested on-device.

## Native presentation
No browser chrome. Background extends under system bars; document content respects device safe areas. Use viewport-fit=cover, 16px minimum input sizing to prevent focus zoom, no global disabling of accessibility pinch zoom, native scrolling, keyboard handling, pull-to-refresh, back swipe, full-screen media, light/dark appearance. Add a subtle native floating settings button rather than an address bar. Avoid broad typography/layout replacement.

## Filtering
Bundle a small conservative baseline for promoted pin test IDs and third-party advertising domains. Fetch the maintained AdGuard Base list over HTTPS, parse only Pinterest-scoped standard cosmetic rules and a strictly supported subset of scoped procedural text rules. Do not execute downloaded code. Bound download size/rule count; compile WebKit rules before activation; store a validated last-known-good cache. Update at most daily and on demand. Unsupported syntax is skipped, never treated as CSS. Filtering does not block first-party Pinterest APIs, login endpoints, CDN images, or provider hosts. Cosmetic exceptions override imported selectors. Network rules use third-party classification and exclude authentication top URLs. Online filtering is best-effort as Pinterest DOM changes.

## Acceptance
Real Swift policy/parser regression tests; JavaScript DOM fixture tests; actual WebKit content-rule compilation; iPhone simulator build and interaction checks; unsigned device build. Authentication with a real account requires the user's account and remains clearly unverified if unavailable. No App Store or device installation without requested scope/signing access.
