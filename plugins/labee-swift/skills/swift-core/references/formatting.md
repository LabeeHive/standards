# Formatting

## Purpose

Swift formatting standards for Labee projects. Most of them are enforced by `swift-format`, so this file covers only what the tool cannot decide for you.

---

## Run the formatter

```bash
xcrun swift-format lint --recursive .        # report
xcrun swift-format --recursive . --in-place  # fix
```

Each project's `.swift-format` is authoritative. Labee projects currently agree on 2-space indentation, a 100-character line length, and at most one consecutive blank line, which also match the tool's defaults — so do not restate those numbers in a review comment, run the tool.

`swift-format` decides indentation, line length, brace placement and spacing, trailing commas in multi-line literals, blank-line runs, whitespace, and comment style: `/* */` block comments and JavaDoc-style `/** */` documentation are both rejected in favour of `//` and `///`. Findings of that kind belong to the tool, not to a reviewer.

Measured on a deliberately malformed file, `swift-format` reported 15 findings across those categories. It reported nothing on a file whose only problems were the two below.

### SwiftLint (optional)

Not adopted across Labee projects yet — no project ships a `.swiftlint.yml` today. If the one you are working in has a config, run `swiftlint lint` alongside the formatter; if it does not, skip it rather than running with defaults.

Disable `identifier_name` when adding a config. Labee names by shape, not by length, and SwiftLint's default warns on identifiers shorter than 3 or longer than 40 characters and errors below 2 or above 60 (only `id` is excluded), which flags names `naming.md` allows. The naming rules are held by `naming.md` and regula's norms, which match the standard.

```yaml
# .swiftlint.yml
disabled_rules:
  - identifier_name  # conflicts with naming.md; see swift-core
```

### Out of scope

Safety and correctness — force unwraps, error handling, concurrency — are not formatting or naming concerns and are not defined here. Raise them as ordinary review comments, not as violations of this standard.

---

## Self usage

`swift-format` does not check this.

**Rules:**

- Omit `self` unless required
- Required cases: initializer disambiguation, closures capturing `self`

**✅ Good:**

```swift
final class ProjectNameService {
  var name: String
  var items: [Item] = []

  init(name: String) {
    self.name = name  // Required for disambiguation
  }

  func greet() {
    display(name)  // No self needed
  }

  func loadAsync() {
    Task {
      self.items = await fetchItems()  // Required in closure
    }
  }
}
```

**❌ Bad:**

```swift
final class ProjectNameService {
  var name: String

  func greet() {
    display(self.name)  // Unnecessary self
  }

  func process() {
    self.validate()   // Unnecessary self
    self.save()       // Unnecessary self
  }
}
```

---

## References

- [Google Swift Style Guide - Formatting](https://google.github.io/swift/#formatting)
- [Airbnb Swift Style Guide](https://github.com/airbnb/swift)
