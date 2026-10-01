# Graph Report - PinterestClean  (2026-10-01)

## Corpus Check
- 27 files · ~13,369 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 5 file(s) not represented in the graph (top: (none) 2, .pbxproj 1, .xcscheme 1)

## Summary
- 302 nodes · 542 edges · 19 communities (14 shown, 5 thin omitted)
- Extraction: 96% EXTRACTED · 4% INFERRED · 0% AMBIGUOUS · INFERRED: 23 edges (avg confidence: 0.82)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `b20d5751`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- PinterestController
- OAuthController
- FilterStore
- .application
- Harness
- NavigationPolicy
- FilterSelection
- Pinterest Clean iOS design
- test-auth-simulator.py
- pintereset
- native.js
- AuthReturnTracker
- 2026-10-01-pinterest-plan.md
- NOTICE.md
- AuthExitReason
- test-core.sh
- test-webkit.sh
- VALIDATION.md
- AuthFixtureController

## God Nodes (most connected - your core abstractions)
1. `PinterestController` - 26 edges
2. `OAuthController` - 26 edges
3. `NavigationPolicy` - 18 edges
4. `FilterStore` - 17 edges
5. `AuthFixtureController` - 17 edges
6. `FilterSelection` - 13 edges
7. `AuthProvider` - 13 edges
8. `Harness` - 12 edges
9. `AuthReturnTracker` - 10 edges
10. `AuthExitReason` - 10 edges

## Surprising Connections (you probably didn't know these)
- `AuthFixtureController` --references--> `AuthProvider`  [EXTRACTED]
  Tests/AuthSimulatorHarness.swift → PinterestClean/Core/NavigationPolicy.swift
- `PinterestController` --calls--> `FilterStore`  [INFERRED]
  PinterestClean/PinterestController.swift → PinterestClean/Web/FilterStore.swift
- `Cache` --references--> `FilterSelection`  [EXTRACTED]
  PinterestClean/Web/FilterStore.swift → PinterestClean/Core/FilterParser.swift
- `OAuthController` --references--> `AuthProvider`  [EXTRACTED]
  PinterestClean/Web/OAuthController.swift → PinterestClean/Core/NavigationPolicy.swift
- `PinterestController` --references--> `OAuthController`  [EXTRACTED]
  PinterestClean/PinterestController.swift → PinterestClean/Web/OAuthController.swift

## Import Cycles
- None detected.

## Communities (19 total, 5 thin omitted)

### Community 0 - "PinterestController"
Cohesion: 0.09
Nodes (22): PinterestController, .filtersEnabled, Bool, Error, String, UIContextMenuConfiguration, URLRequest, Void (+14 more)

### Community 1 - "OAuthController"
Cohesion: 0.13
Nodes (18): NSCoder, OAuthController, Bool, Error, ObjectIdentifier, UIContextMenuConfiguration, URL, Void (+10 more)

### Community 2 - "FilterStore"
Cohesion: 0.10
Nodes (22): Date, Error, HTTPURLResponse, Int64, Cache, FilterDownloadGuard, FilterError, invalidResponse (+14 more)

### Community 3 - ".application"
Cohesion: 0.08
Nodes (23): Any, AppDelegate, Bool, UIApplication, UIScene, UISceneConfiguration, UISceneSession, SceneDelegate (+15 more)

### Community 4 - "Harness"
Cohesion: 0.10
Nodes (19): Cocoa, NSObject, NSWindow, AuthFixtureHandler, FixtureHandler, Harness, Main, Bool (+11 more)

### Community 5 - "NavigationPolicy"
Cohesion: 0.28
Nodes (9): AuthProvider, apple, facebook, google, NavigationPolicy, .pinterestHosts, Bool, URL (+1 more)

### Community 6 - "FilterSelection"
Cohesion: 0.33
Nodes (9): Codable, Equatable, CosmeticRule, FilterParser, FilterSelection, .selectors, Bool, String (+1 more)

### Community 7 - "Pinterest Clean iOS design"
Cohesion: 0.25
Nodes (7): Acceptance, Architecture, Authentication constraint, Filtering, Isolation, Native presentation, Pinterest Clean iOS design

### Community 8 - "test-auth-simulator.py"
Cohesion: 0.10
Nodes (19): argparse, BaseHTTPRequestHandler, hashlib, http_server, json, pathlib, plistlib, re (+11 more)

### Community 9 - "pintereset"
Cohesion: 0.25
Nodes (7): Ad filtering, App behavior, Authentication boundaries, pintereset, Run, Source map, Validation

### Community 11 - "AuthReturnTracker"
Cohesion: 0.36
Nodes (5): Navigation, AuthReturnTracker, Bool, URL, View

### Community 14 - "AuthExitReason"
Cohesion: 0.14
Nodes (13): Foundation, AuthExitReason, cancelled, done, returnedToPinterest, windowClosed, resumeAuthenticationOpener(), URL (+5 more)

### Community 17 - "VALIDATION.md"
Cohesion: 0.50
Nodes (3): Delivery validation — 1 October 2026, Version 1.0.1 (2) — iOS 27 startup fix, Version 1.0.2 (3) — Google callback handoff

### Community 18 - "AuthFixtureController"
Cohesion: 0.11
Nodes (18): CheckedContinuation, Never, AuthFixtureController, Bool, ObjectIdentifier, String, URL, Void (+10 more)

## Knowledge Gaps
- **31 isolated node(s):** `google`, `facebook`, `apple`, `.pinterestHosts`, `.filtersEnabled` (+26 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 128 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **5 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `PinterestController` connect `PinterestController` to `OAuthController`, `FilterStore`, `.application`, `Harness`, `AuthExitReason`, `AuthFixtureController`?**
  _High betweenness centrality (0.182) - this node is a cross-community bridge._
- **Why does `FilterStore` connect `FilterStore` to `PinterestController`?**
  _High betweenness centrality (0.123) - this node is a cross-community bridge._
- **Why does `OAuthController` connect `OAuthController` to `PinterestController`, `.application`, `Harness`, `NavigationPolicy`, `AuthExitReason`, `AuthFixtureController`?**
  _High betweenness centrality (0.121) - this node is a cross-community bridge._
- **Are the 2 inferred relationships involving `PinterestController` (e.g. with `FilterStore` and `.scene()`) actually correct?**
  _`PinterestController` has 2 INFERRED edges - model-reasoned connections that need verification._
- **Are the 2 inferred relationships involving `OAuthController` (e.g. with `.finishAuth()` and `.installProtection()`) actually correct?**
  _`OAuthController` has 2 INFERRED edges - model-reasoned connections that need verification._
- **Are the 2 inferred relationships involving `FilterStore` (e.g. with `PinterestController` and `.run()`) actually correct?**
  _`FilterStore` has 2 INFERRED edges - model-reasoned connections that need verification._
- **What connects `google`, `facebook`, `apple` to the rest of the system?**
  _31 weakly-connected nodes found - possible documentation gaps or missing edges._