# Graph Report - PinterestClean  (2026-10-01)

## Corpus Check
- 23 files · ~10,365 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 5 file(s) not represented in the graph (top: (none) 2, .pbxproj 1, .xcscheme 1)

## Summary
- 224 nodes · 382 edges · 17 communities (11 shown, 6 thin omitted)
- Extraction: 95% EXTRACTED · 5% INFERRED · 0% AMBIGUOUS · INFERRED: 20 edges (avg confidence: 0.81)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `f7f37782`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- PinterestController
- OAuthController
- .urlSession
- .application
- Harness
- NavigationPolicy
- FilterStore
- Pinterest Clean iOS design
- generate-project.py
- pintereset
- native.js
- FilterError
- 2026-10-01-pinterest-plan.md
- NOTICE.md
- test-core.sh
- test-webkit.sh
- VALIDATION.md

## God Nodes (most connected - your core abstractions)
1. `PinterestController` - 26 edges
2. `OAuthController` - 25 edges
3. `FilterStore` - 17 edges
4. `FilterSelection` - 13 edges
5. `NavigationPolicy` - 12 edges
6. `AuthProvider` - 11 edges
7. `Harness` - 10 edges
8. `CosmeticRule` - 8 edges
9. `TextRule` - 7 edges
10. `pintereset` - 7 edges

## Surprising Connections (you probably didn't know these)
- `PinterestController` --calls--> `FilterStore`  [INFERRED]
  PinterestClean/PinterestController.swift → PinterestClean/Web/FilterStore.swift
- `OAuthController` --references--> `AuthProvider`  [EXTRACTED]
  PinterestClean/Web/OAuthController.swift → PinterestClean/Core/NavigationPolicy.swift
- `PinterestController` --references--> `OAuthController`  [EXTRACTED]
  PinterestClean/PinterestController.swift → PinterestClean/Web/OAuthController.swift
- `Cache` --references--> `FilterSelection`  [EXTRACTED]
  PinterestClean/Web/FilterStore.swift → PinterestClean/Core/FilterParser.swift

## Import Cycles
- None detected.

## Communities (17 total, 6 thin omitted)

### Community 0 - "PinterestController"
Cohesion: 0.08
Nodes (24): PinterestController, .filtersEnabled, Bool, Error, String, UIContextMenuConfiguration, URLRequest, Void (+16 more)

### Community 1 - "OAuthController"
Cohesion: 0.12
Nodes (18): NSCoder, ObjectIdentifier, OAuthController, Bool, Error, UIContextMenuConfiguration, URL, Void (+10 more)

### Community 2 - ".urlSession"
Cohesion: 0.10
Nodes (16): Foundation, HTTPURLResponse, Int64, FilterDownloadGuard, URL, URLRequest, Void, Sendable (+8 more)

### Community 3 - ".application"
Cohesion: 0.10
Nodes (16): Any, AppDelegate, Bool, UIScene, UISceneSession, SceneDelegate, UIScene, UISceneSession (+8 more)

### Community 4 - "Harness"
Cohesion: 0.13
Nodes (14): Cocoa, NSObject, NSWindow, FixtureHandler, Harness, Main, Bool, String (+6 more)

### Community 5 - "NavigationPolicy"
Cohesion: 0.30
Nodes (9): AuthProvider, apple, facebook, google, NavigationPolicy, .pinterestHosts, Bool, URL (+1 more)

### Community 6 - "FilterStore"
Cohesion: 0.17
Nodes (16): Codable, Date, Equatable, CosmeticRule, FilterParser, FilterSelection, .selectors, Bool (+8 more)

### Community 7 - "Pinterest Clean iOS design"
Cohesion: 0.25
Nodes (7): Acceptance, Architecture, Authentication constraint, Filtering, Isolation, Native presentation, Pinterest Clean iOS design

### Community 8 - "generate-project.py"
Cohesion: 0.16
Nodes (12): argparse, hashlib, json, pathlib, re, add(), configurations(), ident() (+4 more)

### Community 9 - "pintereset"
Cohesion: 0.25
Nodes (7): Ad filtering, App behavior, Authentication boundaries, pintereset, Run, Source map, Validation

### Community 11 - "FilterError"
Cohesion: 0.50
Nodes (4): Error, FilterError, invalidResponse, noRules

## Knowledge Gaps
- **25 isolated node(s):** `google`, `facebook`, `apple`, `.pinterestHosts`, `.filtersEnabled` (+20 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 99 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **6 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `PinterestController` connect `PinterestController` to `OAuthController`, `.application`, `Harness`, `FilterStore`?**
  _High betweenness centrality (0.262) - this node is a cross-community bridge._
- **Why does `FilterStore` connect `FilterStore` to `PinterestController`, `.urlSession`, `FilterError`?**
  _High betweenness centrality (0.184) - this node is a cross-community bridge._
- **Why does `OAuthController` connect `OAuthController` to `PinterestController`, `.application`, `Harness`, `NavigationPolicy`?**
  _High betweenness centrality (0.166) - this node is a cross-community bridge._
- **Are the 2 inferred relationships involving `PinterestController` (e.g. with `FilterStore` and `.scene()`) actually correct?**
  _`PinterestController` has 2 INFERRED edges - model-reasoned connections that need verification._
- **Are the 2 inferred relationships involving `OAuthController` (e.g. with `.finishAuth()` and `.installProtection()`) actually correct?**
  _`OAuthController` has 2 INFERRED edges - model-reasoned connections that need verification._
- **Are the 2 inferred relationships involving `FilterStore` (e.g. with `PinterestController` and `.run()`) actually correct?**
  _`FilterStore` has 2 INFERRED edges - model-reasoned connections that need verification._
- **What connects `google`, `facebook`, `apple` to the rest of the system?**
  _25 weakly-connected nodes found - possible documentation gaps or missing edges._