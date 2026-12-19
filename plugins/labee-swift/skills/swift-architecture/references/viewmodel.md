# ViewModel conventions

## Purpose

This document defines conventions for ViewModels in SwiftUI applications. ViewModels manage UI state and coordinate with UseCases to execute business logic.

> **Note:** This document targets macOS 14+ / iOS 17+. Use `@Observable` for new code. Legacy `ObservableObject` patterns are provided for reference.

---

## Basic pattern

**Rules:**

- Use `@Observable` macro (recommended) or conform to `ObservableObject` (legacy)
- Inject dependencies through the initializer
- Keep UI-bound properties minimal

### @Observable pattern (Recommended)

```swift
@MainActor
@Observable
final class ProjectNameViewModel {
  // MARK: - Properties

  var items: [Item] = []
  var isLoading = false
  var errorMessage: String?

  // MARK: Dependencies

  private let fetchItemsUseCase: FetchItemsUseCaseProtocol
  private let deleteItemUseCase: DeleteItemUseCaseProtocol

  // MARK: - Initialization

  init(
    fetchItemsUseCase: FetchItemsUseCaseProtocol,
    deleteItemUseCase: DeleteItemUseCaseProtocol
  ) {
    self.fetchItemsUseCase = fetchItemsUseCase
    self.deleteItemUseCase = deleteItemUseCase
  }

  // MARK: - Public methods

  func load() {
    Task {
      await fetchItems()
    }
  }

  func delete(_ item: Item) {
    Task {
      await deleteItem(item)
    }
  }

  // MARK: - Private methods

  private func fetchItems() async {
    isLoading = true
    defer { isLoading = false }

    do {
      items = try await fetchItemsUseCase.execute()
    } catch {
      errorMessage = error.localizedDescription
    }
  }

  private func deleteItem(_ item: Item) async {
    do {
      try await deleteItemUseCase.execute(item)
      items.removeAll { $0.id == item.id }
    } catch {
      errorMessage = error.localizedDescription
    }
  }
}
```

**Key points for @Observable:**

- `let` properties such as injected dependencies are never observed by `@Observable`, so `@ObservationIgnored` is unnecessary on them (harmless if present)
- No `@Published` needed - all properties are automatically observed
- Use `@State` in View to own the ViewModel
- Performance: Only accessed properties trigger view updates

### ObservableObject pattern (Legacy)

```swift
@MainActor
final class ProjectNameViewModel: ObservableObject {
  // MARK: Published properties

  @Published var items: [Item] = []
  @Published var isLoading = false
  @Published var errorMessage: String?

  // MARK: Dependencies

  private let fetchItemsUseCase: FetchItemsUseCaseProtocol
  private let deleteItemUseCase: DeleteItemUseCaseProtocol

  // MARK: - Initialization

  init(
    fetchItemsUseCase: FetchItemsUseCaseProtocol,
    deleteItemUseCase: DeleteItemUseCaseProtocol
  ) {
    self.fetchItemsUseCase = fetchItemsUseCase
    self.deleteItemUseCase = deleteItemUseCase
  }

}
```

**When to use ObservableObject:**

- Targeting macOS 13 / iOS 16 or earlier
- Gradual migration from existing codebase

---

## Dependency injection

**Rules:**

- Inject all dependencies through the initializer
- Use protocol types for dependencies
- Take every dependency as a required argument, with no default value, and build the production implementations in the composition (see [architecture](architecture.md#dependency-injection))
- This enables testing with mocks, and a test that leaves a dependency out fails to compile instead of reaching the real one

**✅ Good:**

```swift
@MainActor
final class ReminderViewModel: ObservableObject {
  private let fetchUseCase: FetchRemindersUseCaseProtocol
  private let addUseCase: AddReminderUseCaseProtocol

  init(
    fetchUseCase: FetchRemindersUseCaseProtocol,
    addUseCase: AddReminderUseCaseProtocol
  ) {
    self.fetchUseCase = fetchUseCase
    self.addUseCase = addUseCase
  }
}
```

**❌ Bad:** the hard-coded `FetchRemindersUseCase()` cannot be replaced in tests, and the direct `ReminderService.shared` access skips the UseCase layer.

```swift
@MainActor
final class ReminderViewModel: ObservableObject {
  private let useCase = FetchRemindersUseCase()
  private let service = ReminderService.shared
}
```

---

## Property observation

### With @Observable (Recommended)

**Rules:**

- All properties are automatically observed
- Use `@ObservationIgnored` for `var` properties that should not trigger updates

**✅ Good:** the UI-bound properties are observed automatically, the internal state is marked `@ObservationIgnored`, and a `let` dependency is never observed.

```swift
@MainActor
@Observable
final class ProjectNameViewModel {
  var visibleItems: [Item] = []
  var isLoading = false
  var errorMessage: String?

  @ObservationIgnored
  private var allItems: [Item] = []

  @ObservationIgnored
  private var cache: [String: Data] = [:]

  private let useCase: SomeUseCaseProtocol
}
```

### With ObservableObject (Legacy)

**Rules:**

- Use `@Published` only for properties that drive UI updates
- Keep `@Published` for state the View observes; internal state and caches are plain properties
- Keep the number of `@Published` properties minimal

**✅ Good:** the UI-bound properties are `@Published`, and the internal state is not.

```swift
@MainActor
final class ProjectNameViewModel: ObservableObject {
  @Published var visibleItems: [Item] = []
  @Published var isLoading = false
  @Published var errorMessage: String?

  private var allItems: [Item] = []
  private var cache: [String: Data] = [:]
}
```

**❌ Bad:** `cache` and `lastFetchDate` are internal tracking that does not need UI updates, yet they are `@Published`.

```swift
@MainActor
final class ProjectNameViewModel: ObservableObject {
  @Published var items: [Item] = []
  @Published private var cache: [String: Data] = [:]
  @Published private var lastFetchDate: Date?
}
```

---

## Delegate to UseCases

**Rules:**

- ViewModels should not contain business logic
- Delegate business rules to UseCases
- ViewModels only handle presentation logic

**✅ Good:** the UseCase handles validation and creation.

```swift
@MainActor
final class AddReminderViewModel: ObservableObject {
  @Published var title = ""
  @Published var errorMessage: String?

  private let addReminderUseCase: AddReminderUseCaseProtocol

  func save() async {
    do {
      try await addReminderUseCase.execute(title: title)
    } catch {
      errorMessage = error.localizedDescription
    }
  }
}
```

**❌ Bad:** the ViewModel holds the validation logic and accesses the repository directly.

```swift
@MainActor
final class AddReminderViewModel: ObservableObject {
  @Published var title = ""

  func save() async {
    guard !title.isEmpty else { return }
    guard title.count <= 100 else { return }
    let trimmed = title.trimmingCharacters(in: .whitespaces)

    try? await repository.create(title: trimmed)
  }
}
```

---

## Anti-patterns

### Massive ViewModels

**Problem:** ViewModels exceeding 500-1000 lines become difficult to maintain.

**Solution:** Split responsibilities into multiple ViewModels or extract logic to UseCases.

**❌ Bad:** one ViewModel of 1000+ lines handles list, detail, editing, and settings.

```swift
@MainActor
final class MassiveViewModel: ObservableObject {
  func loadItems() async {}
  func loadDetail() async {}
  func saveEdit() async {}
  func updateSettings() async {}
}
```

**✅ Good:**

```swift
@MainActor
final class ItemListViewModel: ObservableObject { }

@MainActor
final class ItemDetailViewModel: ObservableObject { }

@MainActor
final class ItemEditorViewModel: ObservableObject { }
```

---

### Business rules in ViewModel

**Problem:** Mixing business rules with presentation logic makes testing difficult.

**❌ Bad:** the ViewModel holds a business rule, a 10% discount for orders over $100.

```swift
@MainActor
final class OrderViewModel: ObservableObject {
  func calculateTotal() -> Decimal {
    let subtotal = items.reduce(0) { $0 + $1.price }
    if subtotal > 100 {
      return subtotal * 0.9
    }
    return subtotal
  }
}
```

**✅ Good:** the rule lives in a UseCase, and the ViewModel only calls it.

```swift
final class CalculateOrderTotalUseCase {
  func execute(items: [OrderItem]) -> Decimal {
    let subtotal = items.reduce(0) { $0 + $1.price }
    if subtotal > 100 {
      return subtotal * 0.9
    }
    return subtotal
  }
}

@MainActor
final class OrderViewModel: ObservableObject {
  private let calculateTotalUseCase: CalculateOrderTotalUseCaseProtocol

  var total: Decimal {
    calculateTotalUseCase.execute(items: items)
  }
}
```

---

## References

- [Architecture](architecture.md)
- [SwiftUI conventions](../../swift-ui/references/swiftui.md)
- [Testing](../../swift-testing/references/testing.md)
- [Apple Observation Framework](https://developer.apple.com/documentation/observation)
- [Migrating to @Observable](https://developer.apple.com/documentation/swiftui/migrating-from-the-observable-object-protocol-to-the-observable-macro)
- [SwiftLee - @Observable Macro](https://www.avanderlee.com/swiftui/observable-macro-performance-increase-observableobject/)
