# Architecture

## Purpose

This document defines the architecture pattern for Swift applications at Labee LLC. This standard uses a Layered MVVM architecture that provides clear separation of concerns, testability, and maintainability.

> **Note:** This architecture is inspired by Clean Architecture but is not a strict implementation. See [Industry comparison](comparison-with-industry.md) for details on the differences.

---

## Layer structure

```
┌─────────────────────────────────────┐
│     View                            │  SwiftUI Views
├─────────────────────────────────────┤
│     ViewModel                       │  UI state, @MainActor
├─────────────────────────────────────┤
│     UseCase                         │  Business logic (conditional)
├─────────────────────────────────────┤
│     Repository                      │  Data access + External systems
└─────────────────────────────────────┘
```

**Data flow:**

```
View → ViewModel → UseCase → Repository
             ↘ Repository (pure CRUD can skip UseCase)
```

---

## View layer

**Responsibilities:**

- Render UI using SwiftUI
- Handle user input
- Display ViewModel state
- Trigger ViewModel actions

**Prohibited:**

- Business logic
- Data transformation
- Direct Repository access

**Example:** the View holds an `@Observable` ViewModel with `@State`.

```swift
struct ReminderListView: View {
  @State private var viewModel: ReminderListViewModel

  init(viewModel: ReminderListViewModel) {
    _viewModel = State(initialValue: viewModel)
  }

  var body: some View {
    List(viewModel.reminders) { reminder in
      ReminderRow(reminder: reminder)
    }
    .onAppear { viewModel.load() }
  }
}
```

---

## ViewModel layer

**Responsibilities:**

- Manage UI state with `@Observable`
- Call UseCases to execute business logic
- Transform errors into user-friendly messages
- Handle presentation logic

**Prohibited:**

- Business rules (validation, transformation)
- Data persistence logic

**Example:**

```swift
@MainActor
@Observable
final class ReminderListViewModel {
  var reminders: [ReminderModel] = []
  var isLoading = false
  var errorMessage: String?

  private let fetchRemindersUseCase: FetchRemindersUseCaseProtocol

  init(fetchRemindersUseCase: FetchRemindersUseCaseProtocol) {
    self.fetchRemindersUseCase = fetchRemindersUseCase
  }

  func load() {
    Task {
      isLoading = true
      defer { isLoading = false }

      do {
        reminders = try await fetchRemindersUseCase.execute()
      } catch {
        errorMessage = error.localizedDescription
      }
    }
  }
}
```

---

## UseCase layer

**Responsibilities:**

- Implement business logic
- Validate business rules
- Coordinate multiple Repositories
- Manage transactions

**Prohibited:**

- UI logic
- Direct framework access (EventKit, UserDefaults)
- Presentation formatting

### UseCase usage criteria

**UseCase required (any of these):**

- Validation logic exists
- Data transformation required
- Multiple Repositories coordinated
- Reused across multiple ViewModels

**Repository direct allowed (all of these):**

- Pure CRUD operation
- No validation
- No data transformation
- Single Repository only
- Used only in that ViewModel

**Principle: When in doubt, create a UseCase.**

**Example:** `execute` validates the title and prepares the data (business logic), then delegates to the Repository.

```swift
protocol AddReminderUseCaseProtocol {
  func execute(
    title: String,
    notes: String?,
    dueDate: Date?,
    listID: String?
  ) async throws -> ReminderModel
}

final class AddReminderUseCase: AddReminderUseCaseProtocol {
  private let repository: ReminderRepositoryProtocol

  init(repository: ReminderRepositoryProtocol) {
    self.repository = repository
  }

  func execute(
    title: String,
    notes: String?,
    dueDate: Date?,
    listID: String?
  ) async throws -> ReminderModel {
    try ReminderValidator.validateTitle(title)

    let preparedTitle = ReminderValidator.prepareTitle(title)
    let preparedNotes = notes?.nilIfEmpty

    return try await repository.create(
      title: preparedTitle,
      notes: preparedNotes,
      dueDate: dueDate,
      listID: listID
    )
  }
}
```

---

## Repository layer

**Responsibilities:**

- Abstract data access
- Integrate with external systems (EventKit, APIs, UserDefaults)
- Implement caching strategies
- Transform data between layers
- Hide persistence and external system details

**Prohibited:**

- Business logic
- UI logic

**Example:** the Repository integrates with EventKit and returns `ReminderModel` values.

```swift
protocol ReminderRepositoryProtocol {
  func fetchAll() async throws -> [ReminderModel]
  func create(
    title: String,
    notes: String?,
    dueDate: Date?,
    listID: String?
  ) async throws -> ReminderModel
  func update(_ reminder: ReminderModel) async throws -> ReminderModel
  func delete(_ reminderID: String) async throws
  var isAuthorized: Bool { get }
}

final class ReminderRepository: ReminderRepositoryProtocol {
  private let eventStore: EKEventStore

  var isAuthorized: Bool {
    EKEventStore.authorizationStatus(for: .reminder) == .fullAccess
  }

  init(eventStore: EKEventStore) {
    self.eventStore = eventStore
  }

  func fetchAll() async throws -> [ReminderModel] {
    let predicate = eventStore.predicateForReminders(in: nil)
    let reminders = try await eventStore.reminders(matching: predicate)
    return reminders.map { ReminderModel(from: $0) }
  }

  func create(
    title: String,
    notes: String?,
    dueDate: Date?,
    listID: String?
  ) async throws -> ReminderModel {
    let reminder = EKReminder(eventStore: eventStore)
    reminder.title = title
    reminder.notes = notes
    try eventStore.save(reminder, commit: true)
    return ReminderModel(from: reminder)
  }

  func update(_ reminder: ReminderModel) async throws -> ReminderModel {
    reminder
  }

  func delete(_ reminderID: String) async throws {}
}
```

---

## Dependency injection

**Rules:**

- All dependencies are injected through initializers
- Use protocol types for dependencies
- Take every dependency as a required argument, with no default value: a default lets a test that leaves the argument out reach the real implementation without noticing
- Build the production implementations in one composition (the app's entry or a `Live` namespace beside the type) and hand them in from there
- Keep test defaults in a test factory, not in the production initializer
- A type that only ever builds itself through its own `shared` is its own composition and builds the real values there
- An identity that only has to be distinct within the process is a generation counter or an `ObjectIdentifier`, not a fresh `UUID` (an `ObjectIdentifier` only while its object is alive for every comparison: a released object's identifier can be reused, so a result that can arrive after release is matched by a generation counter); a `UUID` that must be unique across processes or persists comes from an injected generator

### Injection patterns by layer

Different layers use different injection patterns:

```
┌────────────────────────────────────────────────────────────────┐
│  View layer                                                    │
│  ├─ @State + @Observable    → Owning state                     │
│  ├─ @Environment            → Shared state (@Observable)       │
│  └─ let property            → Receiving only                   │
├────────────────────────────────────────────────────────────────┤
│  ViewModel / UseCase / Repository / Service                    │
│  └─ Initializer Injection (Protocol) → All dependencies        │
├────────────────────────────────────────────────────────────────┤
│  System API abstraction                                        │
│  ├─ Protocol abstraction    → Timer, complex APIs              │
│  └─ Closure injection       → Date, UUID, simple values        │
└────────────────────────────────────────────────────────────────┘
```

### View layer injection

**For owned state (View creates the instance, only when it has no dependencies):**

```swift
struct ContentView: View {
  @State private var viewModel = ContentViewModel()
}
```

**For owned state with dependencies (the composition builds it, the View keeps it):**

```swift
struct ReminderListView: View {
  @State private var viewModel: ReminderListViewModel

  init(viewModel: ReminderListViewModel) {
    _viewModel = State(initialValue: viewModel)
  }
}
```

**For shared state (injected from parent):**

```swift
struct ChildView: View {
  @Environment(AppState.self) private var appState
}
```

**For receiving without ownership (a plain property, no wrapper):**

```swift
struct ItemRow: View {
  let item: Item
}
```

### Non-View layer injection

**Initializer injection with protocol types:**

```swift
@MainActor
final class SettingsViewModel: ObservableObject {
  private let feedbackRepository: FeedbackRepositoryProtocol

  init(feedbackRepository: FeedbackRepositoryProtocol) {
    self.feedbackRepository = feedbackRepository
  }
}
```

**System API abstraction (see [Mock patterns](../../swift-testing/references/mock-patterns.md)):**

```swift
final class CacheManager {
  private let dateGenerator: () -> Date

  init(dateGenerator: @escaping () -> Date) {
    self.dateGenerator = dateGenerator
  }
}
```

**Composition (production implementations built in one place):**

```swift
@MainActor
enum AppComposition {
  static func makeSettingsViewModel() -> SettingsViewModel {
    SettingsViewModel(feedbackRepository: FeedbackRepository.shared)
  }

  static func makeCacheManager() -> CacheManager {
    CacheManager(dateGenerator: Date.init)
  }
}
```

**Test factory (test defaults kept beside the tests):**

```swift
@MainActor
enum CacheManagerTestFactory {
  static func make(now: Date = Date(timeIntervalSince1970: 0)) -> CacheManager {
    CacheManager(dateGenerator: { now })
  }
}
```

**❌ Bad: a production default reaches the real system from a test that leaves it out (`CacheManager()` compiles and reads the real clock):**

```swift
final class CacheManager {
  init(dateGenerator: @escaping () -> Date = Date.init) {}
}

let cache = CacheManager()
```

---

## Isolation

- Make isolation true in the types rather than asserting it: do not silence the compiler with `MainActor.assumeIsolated`, `nonisolated(unsafe)` or `@preconcurrency` (regula's `no-unchecked-sendable` covers `@unchecked Sendable`); an exception that cannot be avoided carries its reason in the commit that introduces it
- A callback that arrives on a dispatch queue or from C hops with `Task { @MainActor in }`, and the main-actor object that receives it ignores a hop that lands after it stopped, by checking it still holds the event source
- Split by what a type holds: a decision that takes only inputs and returns outputs is a value type with no injected protocols (a Policy); a type that composes injected `...UseCaseProtocol` dependencies is a UseCase; a type that owns mutable state is a `@MainActor final class` coordinator
- In a module whose default isolation is `MainActor` (`SWIFT_DEFAULT_ACTOR_ISOLATION`), a value type that touches no UI declares `nonisolated` on the type itself, not on its members, and repeats it on an extension in another file; a UseCase whose dependencies are all such types is `nonisolated` together with its `...UseCaseProtocol`, and the protocol is `Sendable` when every conformer, test doubles included, is
- A Policy or UseCase that reads a main-actor class stays on the main actor rather than being forced `nonisolated`

---

## Data flow

```
User action
    │
    ▼
View ─────────────► ViewModel
                        │
                        ▼
                UseCase (if needed)
                        │
                        ▼
                    Repository
                        │
                        ▼
                External system (EventKit, API, etc.)
                        │
                        ▼
                    Repository
                        │
                        ▼
                UseCase (if needed)
                        │
                        ▼
ViewModel ◄───────── Result
    │
    ▼
View update
```

---

## Directory structure

```
ProjectName/
├── App/
│   ├── ProjectNameApp.swift
│   └── AppDelegate.swift
├── Views/
│   ├── ReminderListView.swift
│   └── SettingsView.swift
├── ViewModels/
│   ├── ReminderListViewModel.swift
│   └── SettingsViewModel.swift
├── UseCases/
│   ├── FetchRemindersUseCase.swift
│   └── AddReminderUseCase.swift
├── Repositories/
│   ├── ReminderRepository.swift
│   └── ReminderRepositoryProtocol.swift
├── Models/
│   ├── ReminderModel.swift
│   └── ReminderList.swift
└── Utilities/
    ├── Extensions/
    └── Helpers/
```

---

## Anti-patterns

### Direct Repository access from View

**❌ Bad:**

```swift
Button("Submit") {
  FeedbackRepository.shared.submit(feedback: text)
}
```

**✅ Good:**

```swift
Button("Submit") {
  viewModel.submitFeedback()
}
```

---

### Business rules in ViewModel

**❌ Bad:** the ViewModel holds the business rule.

```swift
@MainActor
final class ReminderViewModel: ObservableObject {
  func validate() -> Bool {
    return title.count >= 3 && title.count <= 100
  }
}
```

**✅ Good:**

```swift
final class AddReminderUseCase {
  func execute(title: String) throws {
    try ReminderValidator.validateTitle(title)
  }
}
```

---

### UI logic in Repository

**❌ Bad:**

```swift
final class ReminderRepository {
  func fetchAndFormat() -> String {
    let reminders = fetchReminders()
    return reminders.map { "• \($0.title)" }.joined(separator: "\n")
  }
}
```

**✅ Good:** the Repository returns raw data, and the ViewModel handles formatting.

```swift
final class ReminderRepository {
  func fetchReminders() -> [ReminderModel] { }
}

@MainActor
final class ReminderViewModel {
  var formattedList: String {
    reminders.map { "• \($0.title)" }.joined(separator: "\n")
  }
}
```

---

## References

- [Industry comparison](comparison-with-industry.md)
- [Uncle Bob's Clean Architecture](https://blog.cleancoder.com/uncle-bob/2012/08/13/the-clean-architecture.html)
- [iOS Clean Architecture MVVM](https://github.com/kudoleh/iOS-Clean-Architecture-MVVM)
