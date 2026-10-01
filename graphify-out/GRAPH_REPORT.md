# Graph Report - PinterestClean  (2026-10-01)

## Corpus Check
- 22 files · ~33,015 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 5 file(s) not represented in the graph (top: (none) 2, .pbxproj 1, .xcscheme 1)

## Summary
- 210 nodes · 366 edges · 18 communities (10 shown, 8 thin omitted)
- Extraction: 95% EXTRACTED · 5% INFERRED · 0% AMBIGUOUS · INFERRED: 20 edges (avg confidence: 0.81)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- PinterestController
- OAuthController
- FilterStore
- AppDelegate
- Harness
- NavigationPolicy
- FilterSelection
- Pinterest Clean iOS design
- generate-project.py
- Pinterest Clean
- native.js
- AppKit
- 2026-10-01-pinterest-plan.md
- NOTICE.md
- .load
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
10. `Pinterest Clean` - 7 edges

## Surprising Connections (you probably didn't know these)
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

## Communities (18 total, 8 thin omitted)

### Community 0 - "PinterestController"
Cohesion: 0.09
Nodes (21): PinterestController, .filtersEnabled, Bool, Error, String, UIContextMenuConfiguration, URLRequest, Void (+13 more)

### Community 1 - "OAuthController"
Cohesion: 0.11
Nodes (20): NSCoder, ObjectIdentifier, OAuthController, Bool, Error, UIContextMenuConfiguration, URL, Void (+12 more)

### Community 2 - "FilterStore"
Cohesion: 0.10
Nodes (22): Date, Error, HTTPURLResponse, Int64, Cache, FilterDownloadGuard, FilterError, invalidResponse (+14 more)

### Community 3 - "AppDelegate"
Cohesion: 0.11
Nodes (14): Any, Foundation, AppDelegate, Bool, expect(), Bool, String, url() (+6 more)

### Community 4 - "Harness"
Cohesion: 0.13
Nodes (14): Cocoa, NSObject, NSWindow, FixtureHandler, Harness, Main, Bool, String (+6 more)

### Community 5 - "NavigationPolicy"
Cohesion: 0.28
Nodes (9): AuthProvider, apple, facebook, google, NavigationPolicy, .pinterestHosts, Bool, URL (+1 more)

### Community 6 - "FilterSelection"
Cohesion: 0.33
Nodes (9): Codable, Equatable, CosmeticRule, FilterParser, FilterSelection, .selectors, Bool, String (+1 more)

### Community 7 - "Pinterest Clean iOS design"
Cohesion: 0.25
Nodes (7): Acceptance, Architecture, Authentication constraint, Filtering, Isolation, Native presentation, Pinterest Clean iOS design

### Community 8 - "generate-project.py"
Cohesion: 0.36
Nodes (7): hashlib, json, pathlib, add(), configurations(), ident(), quote()

### Community 9 - "Pinterest Clean"
Cohesion: 0.25
Nodes (7): Ad filtering, App behavior, Authentication boundaries, Pinterest Clean, Run, Source map, Validation

## Knowledge Gaps
- **26 isolated node(s):** `google`, `facebook`, `apple`, `.pinterestHosts`, `.filtersEnabled` (+21 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 91 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **8 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `PinterestController` connect `PinterestController` to `OAuthController`, `FilterStore`, `AppDelegate`, `Harness`?**
  _High betweenness centrality (0.268) - this node is a cross-community bridge._
- **Why does `FilterStore` connect `FilterStore` to `PinterestController`, `AppDelegate`?**
  _High betweenness centrality (0.197) - this node is a cross-community bridge._
- **Why does `OAuthController` connect `OAuthController` to `PinterestController`, `AppDelegate`, `Harness`, `NavigationPolicy`, `.load`?**
  _High betweenness centrality (0.169) - this node is a cross-community bridge._
- **Are the 2 inferred relationships involving `PinterestController` (e.g. with `.application()` and `FilterStore`) actually correct?**
  _`PinterestController` has 2 INFERRED edges - model-reasoned connections that need verification._
- **Are the 2 inferred relationships involving `OAuthController` (e.g. with `.finishAuth()` and `.installProtection()`) actually correct?**
  _`OAuthController` has 2 INFERRED edges - model-reasoned connections that need verification._
- **Are the 2 inferred relationships involving `FilterStore` (e.g. with `PinterestController` and `.run()`) actually correct?**
  _`FilterStore` has 2 INFERRED edges - model-reasoned connections that need verification._
- **What connects `google`, `facebook`, `apple` to the rest of the system?**
  _26 weakly-connected nodes found - possible documentation gaps or missing edges._