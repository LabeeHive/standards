# Industry comparison

## Purpose

This document compares Labee LLC's Swift coding standards with industry-wide best practices from:

- [Apple Swift API Design Guidelines](https://www.swift.org/documentation/api-design-guidelines/)
- [Google Swift Style Guide](https://google.github.io/swift/)
- [Kodeco Swift Style Guide](https://github.com/kodecocodes/swift-style-guide)
- [Airbnb Swift Style Guide](https://github.com/airbnb/swift)
- [Uncle Bob's Clean Architecture](https://blog.cleancoder.com/uncle-bob/2012/08/13/the-clean-architecture.html)

---

## Comparison Summary

| Category | Labee LLC | Industry Standard | Assessment |
|----------|-----------|-------------------|------------|
| Architecture | 4-layer (View→ViewModel→UseCase→Repository) | 3-layer or 4-layer | Aligned |
| Protocol naming | "Protocol" suffix | `-able/-ible` (capability) or noun | Labee-specific |
| Test naming | `[Method]_[Condition]_[Expected]` | No standard form (Swift Testing requires no particular name; Swift API Design Guidelines suggest lowerCamelCase) | Labee's choice |
| @Observable | Recommended (macOS 14+) | Recommended (iOS 17+ / macOS 14+) | Aligned |
| @Environment | Recommended | Recommended over @EnvironmentObject | Aligned |
| Mock pattern | Mock Repository, not UseCase | Common practice | Good decision |

---

## Architecture Comparison

### Uncle Bob's Original Clean Architecture (4 Layers)

```
┌─────────────────────────────────────┐
│     Frameworks & Drivers            │  ← DB, Web, UI, External
├─────────────────────────────────────┤
│     Interface Adapters              │  ← Controllers, Presenters, Gateways
├─────────────────────────────────────┤
│     Use Cases                       │  ← Application Business Rules
├─────────────────────────────────────┤
│     Entities                        │  ← Enterprise Business Rules
└─────────────────────────────────────┘
```

**Key Principles:**

- **Dependency Rule**: Source code dependencies only point inward
- **Entities**: Contain enterprise-wide critical business rules
- **Use Cases**: Application-specific business rules
- **Interface Adapters**: Convert data between use cases and external systems
- **Frameworks/Drivers**: External concerns (DB, Web, UI)

---

### iOS Common Clean Architecture (3 Layers)

```
┌─────────────────────────────────────┐
│     Presentation Layer              │  ← View + ViewModel
├─────────────────────────────────────┤
│     Domain Layer                    │  ← Entity + UseCase + Repository Protocol
├─────────────────────────────────────┤
│     Data Layer                      │  ← Repository Impl + Service/DataSource
└─────────────────────────────────────┘
```

**Key Characteristics:**

- Domain Layer has NO dependencies on other layers
- Repository Protocol defined in Domain, implemented in Data
- Entity contains business rules, not just data

---

### Labee LLC's Architecture (4 Layers)

```
┌─────────────────────────────────────┐
│     View                            │  ← SwiftUI Views
├─────────────────────────────────────┤
│     ViewModel                       │  ← UI State, @MainActor, @Observable
├─────────────────────────────────────┤
│     UseCase                         │  ← Business Logic (conditional)
├─────────────────────────────────────┤
│     Repository                      │  ← Data Access + External Systems
└─────────────────────────────────────┘
```

**UseCase is conditional:**

- Required if: validation, data transformation, multi-Repository coordination, reusable
- ViewModel can call Repository directly for pure CRUD operations

---

### Key Differences

| Aspect | Uncle Bob | iOS Common | Labee LLC |
|--------|-----------|------------|----------|
| Layers | 4 | 3 | 4 |
| Entity Layer | Yes (business rules) | Yes (Domain) | No (Models are DTOs) |
| Dependency Direction | Inward only | Inward only | Top to bottom |
| Repository Position | Interface Adapters | Domain (protocol) + Data (impl) | Separate layer (includes external systems) |
| ViewModel/Presenter | Interface Adapters | Presentation | Separate layer |
| UseCase | Required | Required | Conditional (can skip for pure CRUD) |

---

### This is NOT "Clean Architecture" - It's "Layered MVVM"

**Why it's different:**

1. **No Entity Layer**
   - Labee LLC's `ReminderModel` is a DTO (Data Transfer Object)
   - It wraps `EKReminder` but contains no business rules
   - Uncle Bob's Entity contains critical business rules

   Labee LLC's Model (DTO) is just data, with no business methods:

   ```swift
   struct ReminderModel: Identifiable {
       let id: String
       let title: String
   }
   ```

   Uncle Bob's Entity would have business rules:

   ```swift
   struct Reminder {
       func isOverdue() -> Bool { ... }
       func canBeCompleted() -> Bool { ... }
       func priorityScore() -> Int { ... }
   }
   ```

2. **Dependency Direction**
   - Uncle Bob: Dependencies point inward (outer layers depend on inner)
   - Labee LLC: Dependencies flow top-to-bottom (View→ViewModel→UseCase→Repository)
   - This is a subtle but important difference

3. **Repository Contains Framework Dependencies**

   The Repository imports the EventKit framework and uses `EKCalendar` directly:

   ```swift
   import EventKit

   final class ReminderRepository: ReminderRepositoryProtocol {
       private let calendar: EKCalendar
   }
   ```

   - In strict Clean Architecture, Repository would not import frameworks
   - Repository Protocol would be in Domain layer, implementation in Data layer

4. **Conditional UseCase**
   - Labee LLC allows ViewModel to call Repository directly for pure CRUD
   - Uncle Bob's Clean Architecture requires UseCase for all business operations
   - This pragmatic approach reduces boilerplate while preserving testability

---

### Architecture Naming

**Accurate names for this pattern:**

- **Layered MVVM**
- **MVVM + UseCase Pattern**

**This is a practical adaptation that:**

- Provides clear separation of concerns
- Enables testability through DI
- Works well with SwiftUI/Combine

---

## Naming Conventions

### Protocol Naming

**Labee LLC:**

```swift
protocol FeedbackRepositoryProtocol { }
protocol ReminderRepositoryProtocol { }
```

**Industry (Apple):**

Capability protocols are named with -able/-ible/-ing:

```swift
protocol Equatable { }
protocol ProgressReporting { }
```

Conceptual protocols are named with a noun:

```swift
protocol Collection { }
```

**Analysis:**

- Labee LLC uses "Protocol" suffix for all protocols
- Apple recommends different approaches based on protocol purpose
- "Protocol" suffix is common in enterprise codebases for clarity
- Both approaches are valid; Labee LLC's is more consistent

---

## Formatting

### Self Usage

**Labee LLC:** Omit unless required (disambiguation, closures)

**Industry (Airbnb, Google):** Omit unless required

**Analysis:** Aligned with industry standards.

---

## Architecture Strengths

1. **Pragmatic architecture** - Works well in practice with clear separation of concerns
2. **Mock pattern** - Repository mocking, not UseCase
3. **Localization-first** - `String(localized:)` everywhere
4. **Repository layer abstraction** - External systems isolated behind protocols
5. **Conditional UseCase** - Reduces boilerplate for pure CRUD operations
6. **Anti-patterns documentation** - Explicit "don't do this" guidance
7. **Swift Testing adoption** - Modern testing framework with parameterized tests

---

## References

- [Apple Swift API Design Guidelines](https://www.swift.org/documentation/api-design-guidelines/)
- [Google Swift Style Guide](https://google.github.io/swift/)
- [Kodeco Swift Style Guide](https://github.com/kodecocodes/swift-style-guide)
- [Airbnb Swift Style Guide](https://github.com/airbnb/swift)
- [Uncle Bob's Clean Architecture](https://blog.cleancoder.com/uncle-bob/2012/08/13/the-clean-architecture.html)
- [iOS Clean Architecture MVVM](https://github.com/kudoleh/iOS-Clean-Architecture-MVVM)
- [SwiftLee - Swift Testing](https://www.avanderlee.com/swift-testing/modern-unit-test/)
- [Swift with Majid - Swift Testing Lifecycle](https://swiftwithmajid.com/2024/10/29/introducing-swift-testing-lifecycle/)
- [SwiftUI and @MainActor](https://fatbobman.com/en/posts/swiftui-views-and-mainactor/)
