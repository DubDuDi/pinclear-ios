# Graph Report - PinterestClean  (2026-10-03)

## Corpus Check
- 59 files · ~7,162,718 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 15 file(s) not represented in the graph (top: .ipa 5, .log 4, (none) 2)

## Summary
- 578 nodes · 1123 edges · 34 communities (25 shown, 9 thin omitted)
- Extraction: 95% EXTRACTED · 5% INFERRED · 0% AMBIGUOUS · INFERRED: 61 edges (avg confidence: 0.83)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `1b53a58f`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- .webView
- .webView
- FilterStore
- UIKit
- Harness
- NavigationPolicy
- FilterPayload
- Pinterest Clean iOS design
- test-auth-simulator.py
- pintereset
- native.js
- Foundation
- 2026-10-01-pinterest-plan.md
- NOTICE.md
- PageChromeController
- test-core.sh
- test-webkit.sh
- VALIDATION.md
- PinterestWebView
- PinterestClean Proper Adblock Pipeline
- .webView
- capture-app-feed.sh
- test-adblock.sh
- PinterestController
- ThreeFingerSettingsAccess
- .webView
- AuthFixtureController
- .download
- NSObject
- .revealContentIfReady
- FilterDebugSnapshot
- Bool
- .presentShareItems

## God Nodes (most connected - your core abstractions)
1. `PinterestController` - 75 edges
2. `PageChromeController` - 30 edges
3. `OAuthController` - 26 edges
4. `NavigationPolicy` - 23 edges
5. `FilterStore` - 21 edges
6. `AuthFixtureController` - 20 edges
7. `PinterestWebView` - 19 edges
8. `FilterPayload` - 17 edges
9. `Harness` - 16 edges
10. `FilterSelection` - 14 edges

## Surprising Connections (you probably didn't know these)
- `Task 2: Replace the ad-hoc parser with typed ABP/uBO parsing and precedence` --references--> `FilterParser`  [INFERRED]
  docs/superpowers/plans/2026-10-01-proper-adblock-pipeline.md → PinterestClean/Core/FilterParser.swift
- `2. Typed filter intermediate representation` --references--> `FilterParser`  [INFERRED]
  docs/superpowers/specs/2026-10-01-proper-adblock-pipeline-design.md → PinterestClean/Core/FilterParser.swift
- `Task 3: Build the source manager and last-known-good generation cache` --references--> `FilterStore`  [INFERRED]
  docs/superpowers/plans/2026-10-01-proper-adblock-pipeline.md → PinterestClean/Web/FilterStore.swift
- `Task 3: Build the source manager and last-known-good generation cache` --references--> `FilterDownloadGuard`  [INFERRED]
  docs/superpowers/plans/2026-10-01-proper-adblock-pipeline.md → PinterestClean/Web/FilterStore.swift
- `Harness` --references--> `ChromePalette`  [EXTRACTED]
  Tests/WebKitMain.swift → PinterestClean/Core/ChromePalette.swift

## Import Cycles
- None detected.

## Communities (34 total, 9 thin omitted)

### Community 0 - ".webView"
Cohesion: 0.14
Nodes (12): UIContextMenuConfiguration, URLRequest, WKContextMenuElementInfo, WKNavigation, WKNavigationAction, WKNavigationActionPolicy, WKNavigationResponse, WKNavigationResponsePolicy (+4 more)

### Community 1 - ".webView"
Cohesion: 0.08
Nodes (28): AuthExitReason, cancelled, done, returnedToPinterest, windowClosed, resumeAuthenticationOpener(), URL, WKWebView (+20 more)

### Community 2 - "FilterStore"
Cohesion: 0.07
Nodes (35): CryptoKit, Global Constraints, Plan Self-Review, Proper Adblock Pipeline Implementation Plan, Review Focus, Task 1: Define the typed filter IR and source manifest, Task 2: Replace the ad-hoc parser with typed ABP/uBO parsing and precedence, Task 3: Build the source manager and last-known-good generation cache (+27 more)

### Community 3 - "UIKit"
Cohesion: 0.07
Nodes (23): AppDelegate, Any, Bool, UIApplication, UIScene, UISceneConfiguration, UISceneSession, SceneDelegate (+15 more)

### Community 4 - "Harness"
Cohesion: 0.16
Nodes (10): Cocoa, NSWindow, Harness, Main, WKContentRuleList, WKScriptMessage, WKUserContentController, WKWebView (+2 more)

### Community 5 - "NavigationPolicy"
Cohesion: 0.21
Nodes (11): AuthProvider, apple, facebook, google, NavigationPolicy, .pinterestHosts, Bool, URL (+3 more)

### Community 6 - "FilterPayload"
Cohesion: 0.08
Nodes (42): Codable, CodingKey, Decoder, Encoder, Equatable, Hashable, CodingKeys, kind (+34 more)

### Community 7 - "Pinterest Clean iOS design"
Cohesion: 0.25
Nodes (7): Acceptance, Architecture, Authentication constraint, Filtering, Isolation, Native presentation, Pinterest Clean iOS design

### Community 8 - "test-auth-simulator.py"
Cohesion: 0.09
Nodes (21): argparse, BaseHTTPRequestHandler, hashlib, http_server, json, pathlib, plistlib, re (+13 more)

### Community 9 - "pintereset"
Cohesion: 0.20
Nodes (9): Ad filtering, App behavior, Authentication boundaries, Embedded live-feed harness, Maintained-list and simulator harness, pintereset, Run, Source map (+1 more)

### Community 10 - "native.js"
Cohesion: 0.17
Nodes (28): applyGridLayout(), backgroundAt(), closeGroup(), blockAppConversions(), checkReadinessRoute(), continueInBrowser(), edgeColour(), gridScrollOwner() (+20 more)

### Community 11 - "Foundation"
Cohesion: 0.09
Nodes (17): Foundation, Navigation, AuthReturnTracker, Bool, URL, FilterPrecedence, String, FilterSourceSpec (+9 more)

### Community 14 - "PageChromeController"
Cohesion: 0.07
Nodes (29): ChromeColor, .components, .usesLightContent, ChromePalette, PinterestThemeStore, Any, Bool, Double (+21 more)

### Community 17 - "VALIDATION.md"
Cohesion: 0.18
Nodes (10): Delivery validation — 1 October 2026, Version 1.0.1 (2) — iOS 27 startup fix, Version 1.0.2 (3) — Google callback handoff, Version 1.0.3 (4) — locked zoom and matching native chrome, Version 1.0.4 (10) — immediate top repack and stable status theme, Version 1.0.4 (11) — post-masonry image visibility, Version 1.0.4 (5) — embedded feed harness and sponsored-card filtering, Version 1.0.4 (6) — ad removal and masonry stabilization (+2 more)

### Community 18 - "PinterestWebView"
Cohesion: 0.12
Nodes (15): CGFloat, CGRect, PinterestWebView, .pageZoom, Bool, CGPoint, NSCoder, NSKeyValueObservation (+7 more)

### Community 19 - "PinterestClean Proper Adblock Pipeline"
Cohesion: 0.15
Nodes (12): 1. Source and cache manager, 2. Typed filter intermediate representation, 3. WebKit compiler, 4. Page filtering runtime, 5. Diagnostics, Architecture, External prior art used, Goal (+4 more)

### Community 20 - ".webView"
Cohesion: 0.15
Nodes (10): Bool, String, URL, WKNavigation, WKNavigationAction, WKNavigationActionPolicy, WKNavigationResponse, WKNavigationResponsePolicy (+2 more)

### Community 23 - "PinterestController"
Cohesion: 0.11
Nodes (17): PinterestController, .editingInteractionConfiguration, .filtersEnabled, .initialPinterestURL, .preferredStatusBarStyle, Double, Never, NSKeyValueObservation (+9 more)

### Community 24 - "ThreeFingerSettingsAccess"
Cohesion: 0.24
Nodes (8): Bool, CGPoint, UIGestureRecognizer, UITapGestureRecognizer, UIView, Void, ThreeFingerSettingsAccess, UIGestureRecognizerDelegate

### Community 25 - ".webView"
Cohesion: 0.22
Nodes (7): Any, Bool, String, WKNavigation, WKNavigationAction, WKWebViewConfiguration, WKWindowFeatures

### Community 26 - "AuthFixtureController"
Cohesion: 0.25
Nodes (8): CheckedContinuation, AuthFixtureController, Never, ObjectIdentifier, Void, WKWebView, UIViewController, WKUIDelegate

### Community 27 - ".download"
Cohesion: 0.21
Nodes (7): Data, HTTPURLResponse, String, URL, Void, URLResponse, WKDownload

### Community 28 - "NSObject"
Cohesion: 0.25
Nodes (6): NSObject, AuthFixtureHandler, WKURLSchemeTask, FixtureHandler, WKURLSchemeTask, WKURLSchemeHandler

### Community 30 - "FilterDebugSnapshot"
Cohesion: 0.33
Nodes (4): Decodable, FilterDebugSnapshot, .message, Int

### Community 34 - ".presentShareItems"
Cohesion: 0.50
Nodes (3): Any, CGPoint, UIActivityViewController

## Knowledge Gaps
- **79 isolated node(s):** `.usesLightContent`, `.canUpdateActiveDocument`, `.canReveal`, `network`, `cosmetic` (+74 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 234 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **9 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `PinterestController` connect `PinterestController` to `.webView`, `Bool`, `.webView`, `UIKit`, `.presentShareItems`, `NavigationPolicy`, `FilterStore`, `Harness`, `PageChromeController`, `ThreeFingerSettingsAccess`, `AuthFixtureController`, `.download`, `.revealContentIfReady`, `FilterDebugSnapshot`, `.viewDidLoad`?**
  _High betweenness centrality (0.233) - this node is a cross-community bridge._
- **Why does `PageChromeController` connect `PageChromeController` to `UIKit`, `Harness`, `PinterestController`, `AuthFixtureController`, `NSObject`?**
  _High betweenness centrality (0.090) - this node is a cross-community bridge._
- **Why does `FilterStore` connect `FilterStore` to `FilterPayload`, `PinterestController`?**
  _High betweenness centrality (0.089) - this node is a cross-community bridge._
- **Are the 2 inferred relationships involving `PinterestController` (e.g. with `FilterStore` and `.scene()`) actually correct?**
  _`PinterestController` has 2 INFERRED edges - model-reasoned connections that need verification._
- **Are the 2 inferred relationships involving `OAuthController` (e.g. with `.finishAuth()` and `.installProtection()`) actually correct?**
  _`OAuthController` has 2 INFERRED edges - model-reasoned connections that need verification._
- **Are the 3 inferred relationships involving `FilterStore` (e.g. with `Task 3: Build the source manager and last-known-good generation cache` and `PinterestController`) actually correct?**
  _`FilterStore` has 3 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.usesLightContent`, `.canUpdateActiveDocument`, `.canReveal` to the rest of the system?**
  _79 weakly-connected nodes found - possible documentation gaps or missing edges._