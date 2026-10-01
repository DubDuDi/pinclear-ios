# Pinterest Clean Implementation Plan

Goal: create a standalone native iOS Pinterest client with isolated browsing and conservative maintained filtering.
Architecture: UIKit shell, WKWebView navigation policy, dedicated OAuth popup context, Foundation filter parser and WebKit rule store. No third-party runtime dependencies.
Spec: ../specs/2026-10-01-pinterest-design.md

Global constraints: iOS 17+, persistent isolated cookie store; HTTPS exact-host navigation; no OAuth interception, token extraction or user-agent spoofing; no external browsing; accessibility zoom remains available; cached rules survive update failure.

Review focus: deceptive domain suffixes and redirect escapes; provider popup POST/opener preservation; unsupported procedural selectors and exceptions; offline launch/filter failure; keyboard and notch/home indicator placement.

- [x] Task 1: Test then implement Core/NavigationPolicy.swift and Core/FilterParser.swift. Tests use Foundation executable assertions on adversarial hostnames, schemes, ports, OAuth entrypoints, supported cosmetics, exclusions and unsupported syntax. Run scripts/test-core.sh before and after implementations.
- [x] Task 2: Implement Resources/native.js and fixture tests for input sizing, mutation handling, precise promoted-card removal, and idempotence. Keep PIN/title content intact and do not scan generic text for ads. Run scripts/test-webkit.sh against the actual bundled script.
- [x] Task 3: Implement Web/FilterStore.swift with bounded HTTPS updates, validation-before-cache, bootstrapped baseline, compiled rule retention and update status. Add actual WKContentRuleList compilation test through a macOS harness.
- [x] Task 4: Implement UIKit app, root controller and Web/OAuthController.swift with native recovery, settings, ten-minute scoped auth, shared storage, WebKit popup configuration and redirect guards. Build simulator and device targets, preserving default user agent.
- [x] Task 5: Generate .xcodeproj and icon assets, run checks, inspect simulator, review and fix findings. Save README with build/run instructions and honest provider limitations, create clean Git baseline and copy completed project under /Users/kleja/PinterestClean. Export source ZIP and unsigned IPA in chat outputs.

Execution: inline under the user's autonomous-execution instruction; no additional approval gates. User instruction overrides skill review handoff pauses.

Verification: 39 Foundation checks; 16 real WebKit checks including actual online updater; simulator and unsigned device builds; live Pinterest login rendering. Account-dependent checks remain explicitly recorded in VALIDATION.md.
