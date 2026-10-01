# PinterestClean Proper Adblock Pipeline

## Goal

Replace the current hand-maintained matcher path with a real, source-driven
Adblock Plus/uBlock-compatible pipeline. The system must remove ads and
trackers according to maintained filter lists and supported rule semantics,
not by adding advertiser names or one-off selectors for individual cards.

The Arabian Oud report is a regression signal only. It must be covered by the
general pipeline or by a legitimate upstream/site rule, never by an
advertiser-specific exception in app code.

## Non-goals

- Do not add advertiser-name rules such as `Arabian Oud`.
- Do not intercept, rewrite, or inspect authenticated Pinterest response bodies.
- Do not copy a GPL implementation into the app without an explicit licensing
  decision.
- Do not claim full desktop uBlock Origin parity when WebKit cannot execute a
  rule type.

## Platform boundary

`WKContentRuleList` is the fast declarative backend, but it cannot implement
all uBlock behavior. In particular, arbitrary scriptlets, HTML filtering,
response-body rewriting, redirects, `removeparam`, and many procedural
cosmetic operators are outside its public API.

PinterestClean therefore uses two explicit execution planes:

1. A WebKit content-rule plane for network rules and standard CSS hiding.
2. A constrained page-runtime plane for supported procedural cosmetic rules
   applied to the live DOM and its mutations.

Unsupported rules remain visible in diagnostics with their source and reason;
they are never silently broadened into a different rule.

## Architecture

### 1. Source and cache manager

`FilterSourceManager` owns a versioned manifest of enabled sources:

- uBlock Origin filters;
- EasyList;
- EasyPrivacy;
- Peter Lowe's Ad and tracking server list;
- AdGuard Base or another explicitly selected regional list;
- a project-owned generic Pinterest compatibility list only when the rule is
  general and source-documented.

Each source has a URL, checksum/version metadata, ETag/Last-Modified state,
maximum size, and update timestamp. Downloads are HTTPS-only, bounded, and
validated before replacing the last-known-good cache. A failed update leaves
the active compiled generation unchanged.

### 2. Typed filter intermediate representation

`FilterParser` becomes a real parser for the supported ABP/uBO grammar. It
produces typed records for:

- network block rules;
- network exceptions;
- resource types and third-party constraints;
- include/exclude host scopes;
- standard cosmetic selectors;
- procedural cosmetic operators supported by the page runtime;
- unsupported rules with a reason code and source line.

Rule identity includes source, line, normalized text, and precedence metadata.
Exceptions are resolved after parsing using host scope and rule specificity,
not by deleting matching strings from arrays.

### 3. WebKit compiler

`WebKitRuleCompiler` converts the intermediate representation into one or more
bounded `WKContentRuleList` payloads. It must:

- preserve block-before-exception ordering;
- emit `if-domain`, `unless-domain`, resource-type, and third-party
  constraints only when semantics are preserved;
- validate every CSS selector individually before grouping;
- split output before WebKit's per-list rule limit;
- bisect and report compiler failures;
- produce a manifest containing counts, hashes, skipped rules, and list
  generations.

The controller installs all compiled generations atomically, then reloads only
when a complete validated generation is ready.

### 4. Page filtering runtime

`PageFilterRuntime` receives only the compiled procedural rules for the current
host. It runs in the isolated content world and:

- supports a deliberately documented subset such as `:has-text`, supported
  `:matches-css`, and safe ancestor/card operators;
- applies rules at document start and after mutation batches;
- handles virtualized Pinterest grids without leaving stale hidden state;
- applies exceptions and host scoping before mutating the DOM;
- records matched rule IDs and counts without collecting page text, URLs,
  cookies, or account data.

The runtime is not a general scriptlet VM. Unsupported scriptlets and HTML
filters stay unsupported and are reported.

### 5. Diagnostics

The settings diagnostics surface reports:

- active source versions and update timestamps;
- parsed, compiled, unsupported, invalid, and exception counts;
- installed WebKit list generations and rule counts;
- current host and matched rule IDs/counts;
- the reason a rule was skipped.

This makes an ad that survives observable as a rule-coverage or page-runtime
gap rather than an unexplained visual failure.

## Testing strategy

Tests must cover the pipeline end to end:

- parser conformance fixtures for network, exception, cosmetic, procedural,
  and unsupported syntax;
- precedence tests for generic rules, host rules, exceptions, and
  third-party constraints;
- WebKit compiler tests against actual `WKContentRuleList` compilation;
- selector-bisection tests proving one invalid selector does not discard a
  valid group;
- live WebKit fixtures with standard ads, first-party promoted cards,
  infinite-scroll insertion, virtualized reuse, and organic lookalikes;
- update/cache tests for ETag, checksum, rollback, and partial-source failure;
- diagnostics tests proving skipped rules include source and reason;
- full app build and simulator smoke test after installing a new generation.

Acceptance requires that no test or production rule names a specific
advertiser. The Arabian Oud reproduction is represented by its generic filter
syntax and DOM structure only.

## External prior art used

- `wBlock` demonstrates multi-list WebKit compilation plus a separate scripts
  plane for unsupported behavior.
- `ublock-webkit-filters` demonstrates safe conversion and explicit skipped-rule
  reporting.
- `abp2blocklist` demonstrates reuse of a mature filter parser and a dedicated
  WebKit compiler.
- `SafariAdBlock` demonstrates source download, selector validation, rule
  bisection, and real WKWebView smoke tests.

The implementation must make an explicit license decision before reusing code
from GPL-licensed projects.
