# regula configuration

## Purpose

Labee's Swift rules that a tool can check are checked by regula and swift-format, so the skills do not restate them. Every Labee Swift project places a `regula.toml` at its root with the norms below enabled. Read what a norm checks, and its good and bad code, with `regula explain <norm>`; list them with `regula norms`.

Several norms are off by default or default to another style than Labee's. The settings that turn them on and choose Labee's style are the baseline here. `include`, `exclude`, `lua` (a project's own norms), and per-path overrides such as the `no-print` `exclude` list belong to the project.

---

## Baseline

```toml
[norms.nonisolated-extension]
enabled = true

[norms.protocol-suffix]
enabled = true

[norms.localization-key-shape]
enabled = true

[norms.one-type-per-file]
enabled = true
count_private = false
exempt_files = ["main", "Package", "Previews"]
skip_extension_files = true

[norms.extension-file]
enabled = true

[norms.extensions-at-end]
enabled = true

[norms.bool-name-prefix]
accept_verb_forms = false

[norms.member-order]
enabled = true
enforced_style = "sections"

[norms.redundant-type-annotation]
enforced_style = "inferred"

[norms.final-class]
enabled = true

[norms.tests-no-xctest]
enabled = true

[norms.test-name-shape]
enabled = true
enforced_style = "segments"

[norms.aaa-markers]
enabled = true

[norms.preview-present]
enabled = true

[norms.file-name-matches-type]
exempt_files = ["main", "Package", "Previews"]

[norms.mark-format]
severity = "error"

[norms.unhandled-throwing-task]
severity = "warning"

[norms.no-print]
severity = "warning"
calls = ["print", "debugPrint", "dump"]

[norms.no-silent-try]
enabled = true

[norms.no-periodic-timer]
enabled = true

[norms.suppression-reason]
enabled = true
```

The Lua norms shared by every Labee Swift project, `comment-allowed-only` first, live in the `regula/norms/` directory of LabeeHive/standards. A project lists the ones it uses under `lua`, from its checkout of that repository; `regula/README.md` there names each norm and its options.

Norms that are on by default and need no entry (for example `constant-naming`, `acronym-case`, `event-handler-prefix`, `suite-is-struct`, `test-name-no-test-prefix`, `tests-no-shared-state`, `observable-main-actor`) still apply.

## Style choices that differ from regula's defaults

| Norm | Labee's setting | regula's default |
|------|-----------------|------------------|
| `member-order` | `sections` (nested types, static properties, properties, initialization, public methods, private methods) | `kinds` |
| `test-name-shape` | `segments` (`method_Condition_Expected`, a Labee choice rather than a Swift standard) | `lower_camel` |
| `bool-name-prefix` | `accept_verb_forms = false` | `true` |
| `redundant-type-annotation` | `inferred` | `infer_locals_only` |
