# Graph Report - PinterestClean  (2026-10-01)

## Corpus Check
- 31 files · ~15,413 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 5 file(s) not represented in the graph (top: (none) 2, .pbxproj 1, .xcscheme 1)

## Summary
- 365 nodes · 655 edges · 19 communities (15 shown, 4 thin omitted)
- Extraction: 95% EXTRACTED · 5% INFERRED · 0% AMBIGUOUS · INFERRED: 32 edges (avg confidence: 0.83)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `3a1d97d5`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- PinterestController
- .webView
- FilterStore
- AuthExitReason
- Harness
- NavigationPolicy
- PinterestWebView
- Pinterest Clean iOS design
- test-auth-simulator.py
- pintereset
- native.js
- AuthReturnTracker
- 2026-10-01-pinterest-plan.md
- NOTICE.md
- ThreeFingerSettingsAccess
- test-core.sh
- test-webkit.sh
- VALIDATION.md
- AuthFixtureController

## God Nodes (most connected - your core abstractions)
1. `PinterestController` - 32 edges
2. `OAuthController` - 26 edges
3. `AuthFixtureController` - 20 edges
4. `NavigationPolicy` - 19 edges
5. `FilterStore` - 18 edges
6. `Harness` - 15 edges
7. `FilterSelection` - 14 edges
8. `AuthProvider` - 13 edges
9. `PinterestWebView` - 13 edges
10. `PageChromeController` - 12 edges

## Surprising Connections (you probably didn't know these)
- `Harness` --references--> `ChromePalette`  [EXTRACTED]
  Tests/WebKitMain.swift → PinterestClean/Core/ChromePalette.swift
- `AuthFixtureController` --references--> `AuthProvider`  [EXTRACTED]
  Tests/AuthSimulatorHarness.swift → PinterestClean/Core/NavigationPolicy.swift
- `AuthFixtureController` --references--> `ThreeFingerSettingsAccess`  [EXTRACTED]
  Tests/AuthSimulatorHarness.swift → PinterestClean/Web/ThreeFingerSettingsAccess.swift
- `PinterestController` --calls--> `FilterStore`  [INFERRED]
  PinterestClean/PinterestController.swift → PinterestClean/Web/FilterStore.swift
- `AuthFixtureController` --references--> `PageChromeController`  [EXTRACTED]
  Tests/AuthSimulatorHarness.swift → PinterestClean/Web/PageChromeController.swift

## Import Cycles
- None detected.

## Communities (19 total, 4 thin omitted)

### Community 0 - "PinterestController"
Cohesion: 0.06
Nodes (29): PinterestController, .editingInteractionConfiguration, .filtersEnabled, .preferredStatusBarStyle, Bool, Error, String, UIContextMenuConfiguration (+21 more)

### Community 1 - ".webView"
Cohesion: 0.13
Nodes (18): OAuthController, Bool, Error, NSCoder, ObjectIdentifier, UIContextMenuConfiguration, URL, Void (+10 more)

### Community 2 - "FilterStore"
Cohesion: 0.09
Nodes (29): Codable, Date, Equatable, Error, HTTPURLResponse, Int64, CosmeticRule, FilterParser (+21 more)

### Community 3 - "AuthExitReason"
Cohesion: 0.06
Nodes (31): AppDelegate, Any, Bool, UIApplication, UIScene, UISceneConfiguration, UISceneSession, SceneDelegate (+23 more)

### Community 4 - "Harness"
Cohesion: 0.08
Nodes (23): Cocoa, NSObject, NSWindow, AuthFixtureHandler, WKURLSchemeTask, FixtureHandler, Harness, Main (+15 more)

### Community 5 - "NavigationPolicy"
Cohesion: 0.28
Nodes (9): AuthProvider, apple, facebook, google, NavigationPolicy, .pinterestHosts, Bool, URL (+1 more)

### Community 6 - "PinterestWebView"
Cohesion: 0.22
Nodes (7): CGFloat, CGRect, PinterestWebView, .pageZoom, NSCoder, WKWebViewConfiguration, WKWebView

### Community 7 - "Pinterest Clean iOS design"
Cohesion: 0.25
Nodes (7): Acceptance, Architecture, Authentication constraint, Filtering, Isolation, Native presentation, Pinterest Clean iOS design

### Community 8 - "test-auth-simulator.py"
Cohesion: 0.10
Nodes (19): argparse, BaseHTTPRequestHandler, hashlib, http_server, json, pathlib, plistlib, re (+11 more)

### Community 9 - "pintereset"
Cohesion: 0.25
Nodes (7): Ad filtering, App behavior, Authentication boundaries, pintereset, Run, Source map, Validation

### Community 10 - "native.js"
Cohesion: 0.38
Nodes (9): backgroundAt(), closeGroup(), edgeColour(), over(), reportChrome(), rgba(), schedule(), scheduleChrome() (+1 more)

### Community 11 - "AuthReturnTracker"
Cohesion: 0.17
Nodes (10): Foundation, Navigation, AuthReturnTracker, Bool, URL, expect(), Bool, String (+2 more)

### Community 14 - "ThreeFingerSettingsAccess"
Cohesion: 0.24
Nodes (8): CGPoint, Bool, UIView, Void, ThreeFingerSettingsAccess, UIGestureRecognizer, UIGestureRecognizerDelegate, UITapGestureRecognizer

### Community 17 - "VALIDATION.md"
Cohesion: 0.33
Nodes (5): Delivery validation — 1 October 2026, Version 1.0.1 (2) — iOS 27 startup fix, Version 1.0.2 (3) — Google callback handoff, Version 1.0.3 (4) — locked zoom and matching native chrome, Version 1.0.4 (5) — observed Sponsored-footer cards

### Community 18 - "AuthFixtureController"
Cohesion: 0.07
Nodes (29): CheckedContinuation, Double, Never, ChromeColor, .usesLightContent, ChromePalette, Any, Bool (+21 more)

## Knowledge Gaps
- **37 isolated node(s):** `.usesLightContent`, `google`, `facebook`, `apple`, `.pinterestHosts` (+32 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 156 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **4 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `PinterestController` connect `PinterestController` to `.webView`, `FilterStore`, `AuthExitReason`, `Harness`, `ThreeFingerSettingsAccess`, `AuthFixtureController`?**
  _High betweenness centrality (0.197) - this node is a cross-community bridge._
- **Why does `AuthFixtureController` connect `AuthFixtureController` to `AuthExitReason`, `Harness`, `NavigationPolicy`, `PinterestWebView`, `ThreeFingerSettingsAccess`?**
  _High betweenness centrality (0.103) - this node is a cross-community bridge._
- **Why does `OAuthController` connect `.webView` to `PinterestController`, `AuthExitReason`, `Harness`, `NavigationPolicy`, `AuthFixtureController`?**
  _High betweenness centrality (0.100) - this node is a cross-community bridge._
- **Are the 2 inferred relationships involving `PinterestController` (e.g. with `FilterStore` and `.scene()`) actually correct?**
  _`PinterestController` has 2 INFERRED edges - model-reasoned connections that need verification._
- **Are the 2 inferred relationships involving `OAuthController` (e.g. with `.finishAuth()` and `.installProtection()`) actually correct?**
  _`OAuthController` has 2 INFERRED edges - model-reasoned connections that need verification._
- **Are the 2 inferred relationships involving `FilterStore` (e.g. with `PinterestController` and `.run()`) actually correct?**
  _`FilterStore` has 2 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.usesLightContent`, `google`, `facebook` to the rest of the system?**
  _37 weakly-connected nodes found - possible documentation gaps or missing edges._