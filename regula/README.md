# Regula Custom Norms

Shared custom Lua norms for Labee Swift and SwiftUI projects, targeting `regula` v0.3.0+.

---

## Norms

| Norm | Options | Default | Purpose |
|------|---------|---------|---------|
| `comment-allowed-only` | `allowed = "strings"` | MARK / AAA / tool directives / `NOTE: ` | Keeps only `MARK` sections, `Arrange`/`Act`/`Assert` markers, tool directives, and `// NOTE: ` lines that state a limit from outside the code as comments, with an unsafe autofix to remove other comments. |
| `domain-terminology-guard` | `forbidden = "strings"`, `replacement = "string"` | unset (inactive until configured) | Flags configured legacy domain terms in declaration names and comments. |
| `no-hardcoded-info-plist-secrets` | `plist = "string"`, `keys = "strings"`, `key_pattern = "string"` | `"Info.plist"`, `["APIKey", "ClientToken", "AppID", "Secret"]`, unset | Flags non-empty hardcoded secret values in XML/OpenStep plists that are not `$(...)` or `${...}` build-setting references. |
| `no-literal-accessibility-identifier` | `namespace = "string"` | unset | Flags string literals passed to `.accessibilityIdentifier(...)` and nudges toward centralized identifier constants. |
| `no-literal-appstorage-key` | none | — | Flags string literal keys in `@AppStorage("...")` and `@AppStorage(wrappedValue: ..., "...")`. |
| `no-mock-bool-called-flag` | `prefixes = "strings"` | `["Mock", "Spy", "Stub", "Fake"]` | Flags stored `var *Called: Bool` flags inside test-double types. |
| `no-production-store-in-preview` | `types = "strings"` | unset (inactive until configured) | Flags constructing configured production store or monitor types inside `#Preview { ... }` blocks. |
| `plain-button-hit-area` | `styles = "strings"` | `["plain", "borderless", "PlainButtonStyle", "BorderlessButtonStyle"]` | Flags SwiftUI `Button` views styled with a plain button style that lack `.contentShape(...)` or a non-clear `.background(...)` on the button or its root label view (including same-file helper properties, functions, and subviews). |
| `release-pbxproj-no-code-coverage` | `pbxproj = "string"` | unset (inactive until configured) | Checks `Release` `XCBuildConfiguration` entries via `regula.read_plist` and requires `ENABLE_CODE_COVERAGE = NO` and `CLANG_COVERAGE_MAPPING = NO`. |

---

## Usage

Reference the norms you need from a consuming project's `regula.toml` (for example via a git submodule or synced directory) and configure project-specific options per norm:

```toml
lua = [
  "standards/regula/norms/comment-allowed-only.lua",
  "standards/regula/norms/plain-button-hit-area.lua",
  "standards/regula/norms/no-literal-appstorage-key.lua",
  "standards/regula/norms/no-production-store-in-preview.lua",
]

[norms.no-production-store-in-preview]
types = ["AppStore", "LiveMonitor"]
```

Norms with project-specific inputs (`domain-terminology-guard`, `no-production-store-in-preview`, and `release-pbxproj-no-code-coverage`) carry no dummy defaults and stay inactive until configured.

For resource-level norms (`no-hardcoded-info-plist-secrets` and `release-pbxproj-no-code-coverage`), narrow `include` to a single anchor Swift file so findings are reported once per project instead of once per Swift file:

```toml
[norms.no-hardcoded-info-plist-secrets]
include = ["Sources/App.swift"]
plist = "App/Info.plist"
keys = ["APIKey", "ClientToken"]

[norms.release-pbxproj-no-code-coverage]
include = ["Sources/App.swift"]
pbxproj = "MyApp.xcodeproj/project.pbxproj"
```

---

## Verification

Run the built-in example tests:

```bash
regula test --config regula/regula.toml
```

Run end-to-end checks for option-driven norms against the sample fixtures:

```bash
regula check --config regula/fixtures/configured.toml regula/fixtures/Sample.swift
```
