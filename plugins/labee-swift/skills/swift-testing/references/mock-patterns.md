# Mock patterns

## Purpose

This document defines patterns for creating and using mocks in tests. Proper mocking enables isolated unit tests that are fast, reliable, and maintainable.

---

## Critical rule

**All tests run on mocks, so a test run touches no real service or data.**

### Forbidden in tests

- `EKEventStore` direct instantiation
- Real singletons and file writes beyond what regula reports (it reports `.shared`, `UserDefaults.standard`, `NotificationCenter.default` and `FileManager.default`): hand the test a stand-in; a temporary directory is allowed
- Real network communication
- Database operations

---

## Mock structure

**Rules:**

- Include call tracking properties
- Include return value control properties
- Include error control properties
- Match the protocol interface exactly

**Standard pattern:**

```swift
final class MockReminderRepository: ReminderRepositoryProtocol {
  // MARK: - Call tracking

  private(set) var fetchAllCallCount = 0
  private(set) var createParameters: [String] = []
  private(set) var deleteParameters: [String] = []

  // MARK: - Return value control

  var remindersToReturn: [ReminderModel] = []
  var reminderToReturn: ReminderModel?

  // MARK: - Error control

  var shouldThrowError = false
  var errorToThrow: Error = TestError.generic

  // MARK: - Protocol implementation

  func fetchAll() async throws -> [ReminderModel] {
    fetchAllCallCount += 1

    if shouldThrowError {
      throw errorToThrow
    }

    return remindersToReturn
  }

  func create(
    title: String,
    notes: String?,
    dueDate: Date?,
    listID: String?
  ) async throws -> ReminderModel {
    createParameters.append(title)

    if shouldThrowError {
      throw errorToThrow
    }

    return reminderToReturn ?? ReminderModel(id: "mock-id", title: title)
  }

  func delete(_ reminderID: String) async throws {
    deleteParameters.append(reminderID)

    if shouldThrowError {
      throw errorToThrow
    }
  }
}
```

---

## Call tracking

**Rules:**

- Record every call, not whether a call happened: a Boolean cannot tell one call from two, so a duplicated call passes unnoticed
- When the tests check arguments, append them to a `private(set) var xxxParameters: [...]` array on each call; its `count` is the call count
- When no argument is checked, keep a `private(set) var xxxCallCount = 0` and increment it on each call
- Assert the exact count: `== 1`, `== 0` or `.isEmpty`, never `> 0`
- Do not add tracking that no test reads

**Example:**

```swift
final class MockFeedbackRepository: FeedbackRepositoryProtocol {
  private(set) var submitParameters: [(feedback: String, email: String?)] = []
  private(set) var discardDraftCallCount = 0

  func submit(feedback: String, email: String?) async throws {
    submitParameters.append((feedback, email))
  }

  func discardDraft() {
    discardDraftCallCount += 1
  }
}
```

**Usage in tests:**

```swift
@Test func submitFeedback_WithFeedback_CallsRepositoryOnce() async {
  // Act
  await viewModel.submitFeedback()

  // Assert
  #expect(mockRepository.submitParameters.count == 1)
  #expect(mockRepository.submitParameters.first?.feedback == "Test feedback")
  #expect(mockRepository.discardDraftCallCount == 0)
}
```

---

## Return value control

**Rules:**

- Add properties to configure return values
- Use optionals when the return value might not be set
- Provide sensible defaults

**Example:**

```swift
final class MockUserRepository: UserRepositoryProtocol {
  var userToReturn: User?
  var usersToReturn: [User] = []

  func fetchUser(id: String) async throws -> User? {
    return userToReturn
  }

  func fetchAllUsers() async throws -> [User] {
    return usersToReturn
  }
}
```

**Usage in tests:**

```swift
@Test func load_WithUsers_ReturnsUsers() async {
  // Arrange
  mockRepository.usersToReturn = [User(id: "1", name: "John")]

  // Act
  await viewModel.load()

  // Assert
  #expect(viewModel.users.count == 1)
}
```

---

## Error control

**Rules:**

- Add `shouldThrowError` boolean property
- Add `errorToThrow` property with a default value
- Check error condition at the start of methods

**Example:**

```swift
final class MockReminderRepository: ReminderRepositoryProtocol {
  var shouldThrowError = false
  var errorToThrow: Error = TestError.generic

  func fetchAll() async throws -> [ReminderModel] {
    if shouldThrowError {
      throw errorToThrow
    }
    return remindersToReturn
  }
}
```

**Usage in tests:**

```swift
@Test func load_WhenRepositoryFails_SetsErrorMessage() async {
  // Arrange
  mockRepository.shouldThrowError = true
  mockRepository.errorToThrow = RepositoryError.unauthorized

  // Act
  await viewModel.load()

  // Assert
  #expect(viewModel.errorMessage != nil)
}
```

---

## Never mock UseCases

**Rules:**

- Mock Repositories, not UseCases
- Use real UseCases with mocked dependencies
- This ensures business logic is tested

**❌ Bad:**

A test that uses a mock UseCase does not test the business logic.

```swift
final class MockFetchRemindersUseCase: FetchRemindersUseCaseProtocol {
  var reminders: [ReminderModel] = []

  func execute() async throws -> [ReminderModel] {
    return reminders
  }
}

let viewModel = ReminderViewModel(useCase: MockFetchRemindersUseCase())
```

**✅ Good:**

The Repository is mocked, the UseCase is real and built on the mock Repository, and the ViewModel receives the real UseCase.

```swift
let mockRepository = MockReminderRepository()
mockRepository.remindersToReturn = [testReminder]

let useCase = FetchRemindersUseCase(repository: mockRepository)

let viewModel = ReminderViewModel(useCase: useCase)
```

**Why avoid UseCase mocks?**

1. Skips business logic testing
2. Repository mocks already provide test data control
3. More mocks means more maintenance
4. Tests become less reliable

---

## Test setup with mocks

**Example:**

```swift
struct AddReminderUseCaseTests {
  let mockRepository: MockReminderRepository
  let sut: AddReminderUseCase

  init() {
    mockRepository = MockReminderRepository()
    sut = AddReminderUseCase(repository: mockRepository)
  }

  @Test func execute_WithValidTitle_CallsRepository() async throws {
    // Arrange
    mockRepository.reminderToReturn = ReminderModel(id: "1", title: "Test")

    // Act
    _ = try await sut.execute(
      title: "Test",
      notes: nil,
      dueDate: nil,
      listID: nil
    )

    // Assert
    #expect(mockRepository.createParameters == ["Test"])
  }
}
```

---

## Reset helper

**Rules:**

- Add a `reset()` method for tests that need multiple arrangements
- Reset all tracking and configuration properties

**Example:**

```swift
final class MockReminderRepository: ReminderRepositoryProtocol {
  private(set) var fetchAllCallCount = 0
  private(set) var createParameters: [String] = []
  private(set) var deleteParameters: [String] = []
  var remindersToReturn: [ReminderModel] = []
  var reminderToReturn: ReminderModel?
  var shouldThrowError = false
  var errorToThrow: Error = TestError.generic

  func reset() {
    fetchAllCallCount = 0
    createParameters = []
    deleteParameters = []
    remindersToReturn = []
    reminderToReturn = nil
    shouldThrowError = false
    errorToThrow = TestError.generic
  }
}
```

---

## Test error enum

**Rules:**

- Create a simple error enum for tests
- Use descriptive case names

**Example:**

```swift
enum TestError: Error {
  case generic
  case networkError
  case unauthorized
  case notFound
  case validationFailed
}
```

---

## Repository mocks with external systems

**Example:**

```swift
final class MockEventKitRepository: EventKitRepositoryProtocol {
  private(set) var fetchRemindersCallCount = 0
  private(set) var requestAccessCallCount = 0

  var remindersToReturn: [ReminderModel] = []
  var isAuthorizedToReturn = true

  var shouldThrowError = false
  var errorToThrow: Error = TestError.generic

  var isAuthorized: Bool {
    return isAuthorizedToReturn
  }

  func fetchReminders() async throws -> [ReminderModel] {
    fetchRemindersCallCount += 1

    if shouldThrowError {
      throw errorToThrow
    }

    return remindersToReturn
  }

  func requestAccess() async -> Bool {
    requestAccessCallCount += 1
    return isAuthorizedToReturn
  }
}
```

---

## Pre-test checklist

Before running tests, verify:

- [ ] All dependencies are mocked
- [ ] No real singleton or file write that regula does not report is reached
- [ ] No network communication
- [ ] No database operations
- [ ] No system settings changes
- [ ] No production initializer gives a dependency a default value, so a test that leaves one out fails to compile rather than reaching the real one

---

## System dependency abstraction

Abstract system APIs (Timer, Task.sleep-based delay, Date, UUID, the app's or the keyboard's state, a notification centre, etc.) to make code testable without real delays or non-deterministic values. The production type takes each one as a required argument with no default; the real one is built in the composition and the test one in a test factory, so a test cannot reach the real API by leaving the argument out. An identity that only has to be distinct within the process is a generation counter or an `ObjectIdentifier` rather than a `UUID`, and needs no injection.

### Timer abstraction

**Protocol definition:**

```swift
protocol TimerProviderProtocol {
  func scheduledTimer(
    withTimeInterval interval: TimeInterval,
    repeats: Bool,
    block: @escaping () -> Void
  ) -> TimerTokenProtocol
}

protocol TimerTokenProtocol {
  func invalidate()
}
```

**Default implementation:**

```swift
final class DefaultTimerProvider: TimerProviderProtocol {
  func scheduledTimer(
    withTimeInterval interval: TimeInterval,
    repeats: Bool,
    block: @escaping () -> Void
  ) -> TimerTokenProtocol {
    let timer = Timer.scheduledTimer(
      withTimeInterval: interval,
      repeats: repeats
    ) { _ in block() }
    return DefaultTimerToken(timer: timer)
  }
}
```

**Mock implementation:**

```swift
final class MockTimerProvider: TimerProviderProtocol {
  var scheduledTimerCallCount = 0
  private(set) var storedHandler: (() -> Void)?

  func scheduledTimer(
    withTimeInterval interval: TimeInterval,
    repeats: Bool,
    block: @escaping () -> Void
  ) -> TimerTokenProtocol {
    scheduledTimerCallCount += 1
    storedHandler = block
    return MockTimerToken(provider: self)
  }

  func fireSynchronously() {
    storedHandler?()
  }
}
```

**Usage in production:**

```swift
final class MouseTracker {
  private let timerProvider: TimerProviderProtocol
  private let didTick: () -> Void
  private var timerToken: TimerTokenProtocol?

  init(timerProvider: TimerProviderProtocol, didTick: @escaping () -> Void) {
    self.timerProvider = timerProvider
    self.didTick = didTick
  }

  func start() {
    timerToken = timerProvider.scheduledTimer(withTimeInterval: 0.1, repeats: false) {
      [didTick] in didTick()
    }
  }
}
```

**Usage in tests:**

```swift
@Test func start_WhenTimerFires_CallsHandler() {
  // Arrange
  let mockTimer = MockTimerProvider()
  var tickCount = 0
  let tracker = MouseTracker(timerProvider: mockTimer) { tickCount += 1 }

  // Act
  tracker.start()
  mockTimer.fireSynchronously()

  // Assert
  #expect(tickCount == 1)
}
```

### Task.sleep-based debounce abstraction (DebounceScheduler abstraction)

Debounce/delay logic implemented as `Task { try? await Task.sleep(nanoseconds:) }` has the same testability problem as `Timer`: the test must wait for the real delay. Injecting a "shortened" duration does not fix this — real waiting still happens, so timing skews under parallel test execution (CPU contention) make the test flaky.

**Determinism requires two things, not just the mock:** the owning type must be `@MainActor`-isolated (so `Task { [weak self] in ... }`, which captures a `@MainActor`-isolated `self`, is inferred `@MainActor` too, and cancelling a previous debounce task always happens on the same serial executor as the task body), **and** the mock must not resolve the delay until the test explicitly says so. A mock that returns immediately is not enough on its own: when a call site cancels a pending task and starts a replacement (the exact "rapid calls" scenario debounce exists for), resolving too early can race the replacement task before it has even reached its `sleep` call. Hold the delay as a suspended continuation and let the test resolve it once every expected call has actually started waiting.

**Protocol definition:**

```swift
protocol DebounceSchedulerProtocol: Sendable {
  func sleep(nanoseconds: UInt64) async throws
}
```

**Default implementation:**

```swift
struct SystemDebounceScheduler: DebounceSchedulerProtocol {
  func sleep(nanoseconds: UInt64) async throws {
    try await Task.sleep(nanoseconds: nanoseconds)
  }
}
```

**Mock implementation:**

A cancelled Task in a cancel-and-replace debounce still runs its body up to the cancellation check — it does reach `sleep(nanoseconds:)` and must still be counted. And a Task can be cancelled at any point relative to this mock's internal bookkeeping, including *before* its continuation is even registered. Get either of these wrong and a count-gated wait like `fireAll(afterSleepCallCount:)` can hang forever waiting for a call that will never be counted.

The mock therefore works in this order in `sleep(nanoseconds:)`: it counts the call first and unconditionally, because even an already-cancelled Task runs its body this far and the threshold waiters must see it. It resumes the ready waiters outside the lock, because a continuation's resume can synchronously re-enter the class on another thread. When `onCancel` finds no registered continuation, the registration has not happened yet, so it leaves the ID in `cancelledIDs` for the registration to find; the registration then resolves the continuation immediately with `CancellationError`. `fireAll(afterSleepCallCount:)` waits on a continuation registered under the same lock as the counter: a `Task.yield()` poll loop has no forward-progress guarantee on the cooperative thread pool and can hang.

The state lives in a `Mutex` from the Synchronization module (macOS 15, iOS 18 and later), so the mock is `Sendable` for real rather than `@unchecked Sendable`, which regula's `no-unchecked-sendable` reports. A project below those versions keeps the same state in an actor instead.

```swift
import Synchronization

final class MockDebounceScheduler: DebounceSchedulerProtocol, Sendable {
  private struct CountWaiter {
    let threshold: Int
    let continuation: CheckedContinuation<Void, Never>
  }

  private struct State {
    var nextID = 0
    var pendingContinuations: [Int: CheckedContinuation<Void, Error>] = [:]
    var cancelledIDs: Set<Int> = []
    var countWaiters: [CountWaiter] = []
    var sleepCallCount = 0
    var lastNanoseconds: UInt64?
  }

  private let state = Mutex(State())

  var sleepCallCount: Int { state.withLock { $0.sleepCallCount } }
  var lastNanoseconds: UInt64? { state.withLock { $0.lastNanoseconds } }

  func sleep(nanoseconds: UInt64) async throws {
    let (id, readyWaiters) = state.withLock { state in
      state.sleepCallCount += 1
      state.lastNanoseconds = nanoseconds
      let id = state.nextID
      state.nextID += 1
      let count = state.sleepCallCount
      let ready = state.countWaiters.filter { count >= $0.threshold }
      state.countWaiters.removeAll { count >= $0.threshold }
      return (id, ready)
    }
    for waiter in readyWaiters { waiter.continuation.resume() }

    try await withTaskCancellationHandler {
      try await withCheckedThrowingContinuation { continuation in
        let cancelledEarly = state.withLock { state in
          if state.cancelledIDs.remove(id) != nil { return true }
          state.pendingContinuations[id] = continuation
          return false
        }
        if cancelledEarly { continuation.resume(throwing: CancellationError()) }
      }
    } onCancel: {
      let pending = state.withLock { state in
        let pending = state.pendingContinuations.removeValue(forKey: id)
        if pending == nil { state.cancelledIDs.insert(id) }
        return pending
      }
      pending?.resume(throwing: CancellationError())
    }
  }

  func fireAll() {
    let continuations = state.withLock { state in
      let continuations = state.pendingContinuations
      state.pendingContinuations.removeAll()
      return continuations
    }
    for continuation in continuations.values {
      continuation.resume()
    }
  }

  func fireAll(afterSleepCallCount count: Int) async {
    await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
      let reached = state.withLock { state in
        if state.sleepCallCount >= count { return true }
        state.countWaiters.append(CountWaiter(threshold: count, continuation: continuation))
        return false
      }
      if reached { continuation.resume() }
    }
    fireAll()
  }
}
```

**Usage in production:**

`awaitPendingColorUpdate()` is test-only: it waits for the current debounce cycle to finish without exposing the underlying Task itself.

```swift
@MainActor
final class FloatingReminderViewModel {
  private let debounceScheduler: DebounceSchedulerProtocol
  private var colorUpdateTask: Task<Void, Never>?
  private(set) var committedColor: Color?

  init(debounceScheduler: DebounceSchedulerProtocol) {
    self.debounceScheduler = debounceScheduler
  }

  func updateListColor(_ color: Color) {
    colorUpdateTask?.cancel()
    let scheduler = debounceScheduler
    colorUpdateTask = Task { [weak self] in
      try? await scheduler.sleep(nanoseconds: 300_000_000)
      guard !Task.isCancelled else { return }
      self?.committedColor = color
    }
  }

  func awaitPendingColorUpdate() async {
    await colorUpdateTask?.value
  }
}
```

**Usage in tests:**

The test waits until both the cancelled first task and the active second task have reached `sleep`, then resolves both at once. No real sleep happens, so the result is deterministic.

```swift
@MainActor
@Test func updateListColor_DebouncesRapidCalls_OnlyCommitsLastColor() async {
  // Arrange
  let mockScheduler = MockDebounceScheduler()
  let viewModel = FloatingReminderViewModel(debounceScheduler: mockScheduler)

  // Act
  viewModel.updateListColor(.red)
  viewModel.updateListColor(.blue)

  await mockScheduler.fireAll(afterSleepCallCount: 2)
  await viewModel.awaitPendingColorUpdate()

  // Assert
  #expect(viewModel.committedColor == .blue)
}
```

**Rules:**

- Isolate the owning type (and its tests) with `@MainActor` so cancellation and task execution share the same serial executor
- Gate a mocked delay on the expected `sleep` call count — `fireAll(afterSleepCallCount:)` rather than a bare `fireAll()` — whenever a call site cancels and replaces a pending task, so the delay resolves only once every call has been recorded
- Wait for a call-count gate with a continuation-based waiter. A `Task.yield()` poll loop (`while condition { await Task.yield() }`) has no forward-progress guarantee and can hang indefinitely
- Count a `sleep` call *before* touching its cancellation state — a cancelled Task's body still runs far enough to call `sleep`, and it must still be counted, or a count-gated wait can hang forever
- Mutate the call counter, the continuation registry, and the waiter list under one lock, and only resume continuations after releasing it — resuming while holding the lock risks reentrancy, and mutating outside the lock risks a registration racing a resolve
- Handle cancellation with `withTaskCancellationHandler`, and account for the race where cancellation fires before the continuation is registered (mirror this with a "cancelled IDs" set, the same technique `TestClock` from `pointfreeco/swift-clocks` uses)
- Check `Task.isCancelled` (or `try Task.checkCancellation()`) immediately after the delay resolves — cancellation correctness must not depend on timing
- Replace the delay mechanism itself rather than shortening a *real* duration, so tests stop waiting on real time altogether
- Expose a dedicated `awaitPendingXxx()` test-support method instead of making the debounce `Task` itself `private(set)` — this keeps the property genuinely private and gives tests only "wait until settled" semantics

**Timer vs. DebounceScheduler abstraction:**

| Situation | Use |
|-----------|-----|
| Callback-based, repeating, or `Timer.scheduledTimer`-driven code | Timer abstraction (`TimerProviderProtocol`) |
| Swift Concurrency delay (`Task.sleep`), one-shot debounce cancelled via `Task.cancel()` | DebounceScheduler abstraction (`DebounceSchedulerProtocol`) |

### Date abstraction (Closure injection)

For simple cases, use closure injection instead of protocols:

**Production code:**

```swift
final class CacheManager {
  private let dateGenerator: () -> Date

  init(dateGenerator: @escaping () -> Date) {
    self.dateGenerator = dateGenerator
  }

  func isExpired(cachedAt: Date, ttl: TimeInterval) -> Bool {
    let now = dateGenerator()
    return now.timeIntervalSince(cachedAt) > ttl
  }
}
```

**Test code:**

```swift
@Test func isExpired_AfterTTL_ReturnsTrue() {
  // Arrange
  let fixedDate = Date(timeIntervalSince1970: 1000)
  let cache = CacheManager(dateGenerator: { fixedDate })
  let cachedAt = Date(timeIntervalSince1970: 0)

  // Act
  let result = cache.isExpired(cachedAt: cachedAt, ttl: 500)

  // Assert
  #expect(result == true)
}
```

### UUID abstraction

**Production code:**

```swift
final class ItemFactory {
  private let uuidGenerator: () -> UUID

  init(uuidGenerator: @escaping () -> UUID) {
    self.uuidGenerator = uuidGenerator
  }

  func createItem(name: String) -> Item {
    Item(id: uuidGenerator().uuidString, name: name)
  }
}
```

**Test code:**

```swift
@Test func createItem_WithFixedUUID_UsesGeneratedUUID() {
  // Arrange
  let fixedUUID = UUID(uuidString: "12345678-1234-1234-1234-123456789ABC")!
  let factory = ItemFactory(uuidGenerator: { fixedUUID })

  // Act
  let item = factory.createItem(name: "Test")

  // Assert
  #expect(item.id == "12345678-1234-1234-1234-123456789ABC")
}
```

### When to use which pattern

| Pattern | Use case |
|---------|----------|
| Protocol abstraction | Timer, complex APIs with multiple methods |
| Closure injection | Date, UUID, simple single-value generators |
| DebounceScheduler abstraction | Task.sleep-based debounce/delay in async code |

---

## References

- [Testing](testing.md)
- [Architecture](../../swift-architecture/references/architecture.md)
- [Swift by Sundell - Time Traveling in Tests](https://www.swiftbysundell.com/articles/time-traveling-in-swift-unit-tests/)
- [Point-Free swift-dependencies](https://github.com/pointfreeco/swift-dependencies)
