# Proper Adblock Pipeline Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace PinterestClean's hand-maintained matcher path with a source-driven ABP/uBlock-compatible pipeline that compiles WebKit rules, runs a constrained procedural DOM backend, and reports unsupported coverage honestly.

**Architecture:** Download configured filter sources into a validated last-known-good cache, parse them into a typed intermediate representation with precedence and exceptions, compile the representable subset into multiple `WKContentRuleList` generations, and execute supported procedural cosmetic rules in an isolated page runtime. The existing login/navigation/data-store behavior remains unchanged.

**Tech Stack:** Swift 5/UIKit, WebKit `WKContentRuleList`, isolated-world `WKUserScript`, Foundation URLSession, existing executable Swift test harnesses, Python project generator.

**Spec:** `docs/superpowers/specs/2026-10-01-proper-adblock-pipeline-design.md`

## Global Constraints

- Do not add advertiser-name rules such as `Arabian Oud`.
- Do not intercept, rewrite, or inspect authenticated Pinterest response bodies.
- Do not copy a GPL implementation into the app without an explicit licensing decision.
- Do not claim full desktop uBlock Origin parity when WebKit cannot execute a rule type.
- Unsupported rules remain visible in diagnostics with their source and reason; they are never silently broadened into a different rule.
- Filtering must preserve Pinterest login/provider pages and existing navigation-policy boundaries.

## Review Focus

- Rule precedence: a host-specific exception must override a generic block only for the intended host; Task 2 tests this.
- WebKit capacity: a large source must split into valid bounded rule lists without dropping the generation; Task 4 tests this.
- Invalid selectors: one malformed selector must not poison valid rules in the same source; Task 4 tests this.
- First-party and virtualized cards: procedural rules must hide dynamically inserted promoted cards and restore reused organic nodes; Task 5 tests this.
- Update failure: checksum, HTTP, parse, or compile failure must preserve the previous active generation and expose the reason; Task 3 tests this.

### Task 1: Define the typed filter IR and source manifest

**Files:**
- Create: `PinterestClean/Core/FilterIR.swift`
- Create: `PinterestClean/Core/FilterSource.swift`
- Modify: `Tests/main.swift`
- Modify: `scripts/generate-project.py` (only if the generated project needs an explicit source/resource adjustment)

**Interfaces:**
- `enum FilterRuleKind { case network, cosmetic, procedural, unsupported }`
- `struct FilterSourceSpec: Codable, Equatable { let id: String; let url: URL; let enabled: Bool; let maxBytes: Int }`
- `struct FilterRuleID: Codable, Hashable { let sourceID: String; let line: Int; let normalized: String }`
- `struct FilterRule: Codable, Equatable { let id: FilterRuleID; let kind: FilterRuleKind; let hosts: [String]; let payload: FilterPayload; let reason: String? }`
- `enum FilterPayload: Codable, Equatable { case network(NetworkRule); case cosmetic(CosmeticRule); case procedural(ProceduralRule); case unsupported(String) }`
- `struct FilterGeneration: Codable, Equatable { let id: String; let sourceVersions: [String:String]; let rules: [FilterRule]; let created: Date }`

- [ ] **Step 1: Write failing IR tests** for Codable round-tripping, stable rule IDs, source manifest defaults, and unsupported-rule reason retention in `Tests/main.swift`.
- [ ] **Step 2: Run the focused core harness** with `scripts/test-core.sh`; expect failures for missing types.
- [ ] **Step 3: Implement the minimal IR and manifest types** with explicit Codable tags for enum cases and no dependency on WebKit.
- [ ] **Step 4: Re-run `scripts/test-core.sh`** and confirm the new IR assertions pass without changing existing navigation/filter assertions.
- [ ] **Step 5: Commit** with `feat: add filter pipeline IR`.

### Task 2: Replace the ad-hoc parser with typed ABP/uBO parsing and precedence

**Files:**
- Modify: `PinterestClean/Core/FilterParser.swift`
- Create: `PinterestClean/Core/FilterPrecedence.swift`
- Modify: `Tests/main.swift`
- Create: `Tests/fixtures/filter-parser/precedence.txt`
- Create: `Tests/fixtures/filter-parser/unsupported.txt`

**Interfaces:**
- `FilterParser.parse(sourceID: String, sourceText: String) -> ParsedFilterSource`
- `struct ParsedFilterSource { let rules: [FilterRule]; let sourceID: String; let lineCount: Int }`
- `FilterPrecedence.resolve(_ rules: [FilterRule], for host: String) -> [FilterRule]`
- `FilterParser` must emit `.unsupported(reason)` entries instead of silently dropping extended syntax.

- [ ] **Step 1: Add failing fixtures** covering `||domain^`, `@@||domain^`, resource options, third-party options, `domain=` scopes, standard `##` selectors, `#@#` exceptions, `:has-text`, supported procedural forms, scriptlets, HTML filters, redirects, and `removeparam`.
- [ ] **Step 2: Add assertions** for parsed rule kind, host scope, source line, normalized ID, and explicit unsupported reasons.
- [ ] **Step 3: Run `scripts/test-core.sh`** and verify the new parser tests fail for the current array-based parser.
- [ ] **Step 4: Implement tokenization and option parsing** without evaluating downloaded code; preserve comments and line numbers only as diagnostics metadata.
- [ ] **Step 5: Implement precedence resolution** for host specificity, exceptions, `important`, resource constraints, and negative host scopes.
- [ ] **Step 6: Re-run `scripts/test-core.sh`** and verify all parser and existing auth/navigation tests pass.
- [ ] **Step 7: Commit** with `feat: parse typed adblock rules`.

### Task 3: Build the source manager and last-known-good generation cache

**Files:**
- Create: `PinterestClean/Web/FilterSourceManager.swift`
- Modify: `PinterestClean/Web/FilterStore.swift` (replace download/parse/cache orchestration while preserving the public status callback)
- Create: `PinterestClean/Resources/filter-sources.json`
- Modify: `Tests/WebKitMain.swift` or create `Tests/FilterSourceMain.swift` if the harness split is cleaner

**Interfaces:**
- `@MainActor final class FilterSourceManager`
- `func prepare() async -> FilterGeneration?`
- `func update(force: Bool) async -> FilterUpdateResult`
- `struct FilterUpdateResult { let generation: FilterGeneration?; let sourceReports: [FilterSourceReport] }`
- `struct FilterSourceReport: Codable { let sourceID: String; let status: String; let bytes: Int; let checksum: String?; let parsed: Int; let unsupported: Int; let error: String? }`

- [ ] **Step 1: Add failing cache tests** for fresh cache load, ETag/Last-Modified reuse, checksum mismatch rollback, oversized download rejection, non-200 response retention, and partial-source failure retention.
- [ ] **Step 2: Run the source-manager tests** and verify they fail because the current `FilterStore` has no generation/source-report model.
- [ ] **Step 3: Implement bounded HTTPS downloads** using the existing `FilterDownloadGuard` pattern, but persist per-source metadata and raw source hashes atomically.
- [ ] **Step 4: Implement parse/resolve aggregation** into one generation without replacing the active generation until every enabled source has passed validation.
- [ ] **Step 5: Implement rollback and diagnostics** so failures preserve the previous compiled generation and expose a source-level error.
- [ ] **Step 6: Run the focused source/cache tests** and confirm all failure-mode assertions pass.
- [ ] **Step 7: Commit** with `feat: add filter source generations`.

### Task 4: Compile and install multiple validated WebKit rule lists

**Files:**
- Create: `PinterestClean/Web/WebKitRuleCompiler.swift`
- Modify: `PinterestClean/Web/FilterStore.swift`
- Modify: `PinterestClean/PinterestController.swift`
- Modify: `Tests/WebKitMain.swift`

**Interfaces:**
- `struct CompiledRuleGeneration { let generationID: String; let lists: [CompiledRuleListSpec]; let report: CompileReport }`
- `struct CompiledRuleListSpec { let identifier: String; let encodedJSON: String; let ruleCount: Int }`
- `struct CompileReport: Codable { let compiled: Int; let skipped: Int; let invalid: Int; let listCount: Int; let skippedRules: [FilterRuleDiagnostic] }`
- `func compile(_ generation: FilterGeneration) async throws -> CompiledRuleGeneration`
- `func install(_ compiled: CompiledRuleGeneration, on controller: WKUserContentController) throws`

- [ ] **Step 1: Add failing compiler tests** for network blocks, exceptions, resource types, third-party rules, standard cosmetics, rule ordering, list splitting, and one-invalid-selector isolation.
- [ ] **Step 2: Run the WebKit harness** and verify the tests fail because compilation is currently embedded in `FilterStore.rulesJSON`.
- [ ] **Step 3: Implement rule translation** only for semantics representable by WebKit; emit a diagnostic for each unsupported option.
- [ ] **Step 4: Implement selector pre-validation and bisection** so invalid CSS cannot discard an entire group.
- [ ] **Step 5: Implement deterministic list splitting** below the configured safety ceiling and atomically install every compiled list before reload.
- [ ] **Step 6: Update `PinterestController.installProtection()`** to install the active generation's list set and preserve filtering-off behavior.
- [ ] **Step 7: Run the WebKit harness** and verify actual `WKContentRuleList` compilation plus all existing login/popup checks.
- [ ] **Step 8: Commit** with `feat: compile multiple webkit rule lists`.

### Task 5: Add the constrained procedural page runtime

**Files:**
- Create: `PinterestClean/Web/PageFilterRuntime.swift`
- Modify: `PinterestClean/Resources/native.js`
- Modify: `PinterestClean/Web/FilterStore.swift` (serialize procedural rules and diagnostics)
- Modify: `Tests/WebKitMain.swift`
- Create: `Tests/fixtures/filter-parser/procedural.html`

**Interfaces:**
- `struct ProceduralRule: Codable, Equatable { let id: FilterRuleID; let container: String; let matcher: ProceduralMatcher; let hosts: [String] }`
- `enum ProceduralMatcher: Codable, Equatable { case hasText(String); case matchesCSS(property: String, pattern: String); case descendantText(selector: String, pattern: String) }`
- JavaScript globals: `window.__pinterestCleanFilterRuntime.install(config)` and `window.__pinterestCleanFilterRuntime.snapshot()`.

- [ ] **Step 1: Add failing WebKit fixtures** for generic promoted-card text, nested label markers, dynamic insertion, virtualized node reuse, host exceptions, and organic lookalikes without advertiser names.
- [ ] **Step 2: Run the WebKit harness** and verify procedural cases fail against the current hard-coded `native.js` matcher shape.
- [ ] **Step 3: Implement the isolated-world runtime** with safe regex construction, selector error isolation, mutation batching, stale-hidden restoration, and host/exception checks.
- [ ] **Step 4: Implement rule-match diagnostics** containing only rule IDs and counts, not page text, URLs, cookies, or account data.
- [ ] **Step 5: Run the WebKit harness** and verify dynamic/virtualized cases and organic preservation.
- [ ] **Step 6: Commit** with `feat: add procedural adblock runtime`.

### Task 6: Add diagnostics UI and source-generation controls

**Files:**
- Modify: `PinterestClean/PinterestController.swift`
- Modify: `PinterestClean/Web/FilterStore.swift`
- Modify: `README.md`
- Modify: `Tests/WebKitMain.swift`

**Interfaces:**
- `FilterDiagnosticsSnapshot` includes source reports, generation ID, compile report, unsupported-rule counts, current host, and matched rule IDs/counts.
- Existing settings actions `Update online filters`, `Ad filter diagnostics`, and reload remain available.

- [ ] **Step 1: Add failing UI-state/serialization assertions** for update status, unsupported counts, active generation, and matched rule IDs.
- [ ] **Step 2: Implement diagnostics snapshot serialization** and preserve the existing three-finger settings access path.
- [ ] **Step 3: Add source-generation reload behavior** that does not reload during login/provider flows.
- [ ] **Step 4: Document the supported syntax, explicit unsupported syntax, source list licenses, and no-advertiser-specific-rule policy in `README.md`.
- [ ] **Step 5: Run the focused WebKit harness** and confirm diagnostics are populated from a real fixture generation.
- [ ] **Step 6: Commit** with `feat: expose adblock diagnostics`.

### Task 7: Full integration, graph refresh, and delivery verification

**Files:**
- Modify: `scripts/generate-project.py` only if new source/resource discovery needs adjustment
- Regenerate: `PinterestClean.xcodeproj/project.pbxproj` and shared scheme if required
- Modify: `VALIDATION.md`
- Modify: `graphify-out/` through `graphify update .`

- [ ] **Step 1: Run the complete core and WebKit suites** with the maintained source fixture and record rule counts/reports.
- [ ] **Step 2: Build Debug for the booted iPhone simulator** with `xcodebuild` and install the generated app.
- [ ] **Step 3: Launch the app and verify the active generation is reported in diagnostics.**
- [ ] **Step 4: Run a live Pinterest smoke test** covering login, feed load, infinite scroll, and a representative promoted-card layout; record what was observed and what remains unverified.
- [ ] **Step 5: Run `graphify update .`, `git diff --check`, and inspect the final diff for unrelated changes.**
- [ ] **Step 6: Update `VALIDATION.md` with evidence and limitations.**
- [ ] **Step 7: Commit the integrated implementation** with `feat: ship source-driven adblock pipeline`.

## Plan Self-Review

- Every spec section maps to at least one task: source/cache (Task 3), typed IR/parser (Tasks 1–2), compiler (Task 4), procedural runtime (Task 5), diagnostics (Task 6), testing and delivery (Task 7).
- No task permits advertiser-specific rules.
- Interfaces are defined before consumers use them.
- Existing authentication and navigation behavior is preserved by explicit global constraints and Task 4/6 regression checks.
- Unsupported syntax is represented and reported rather than silently discarded.
