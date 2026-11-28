# Testing

## Purpose

This document defines testing conventions using Swift Testing framework. Following these conventions ensures consistent, maintainable, and reliable tests.

---

## Basic structure

**Rules:**

- Use `@Test` macro for test methods
- Use `init()` for setup

**Standard structure:**

```swift
import Testing

@testable import ProjectName

struct ReminderUseCaseTests {
  // Setup via init
  let mockRepository: MockReminderRepository
  let sut: AddReminderUseCase

  init() {
    mockRepository = MockReminderRepository()
    sut = AddReminderUseCase(repository: mockRepository)
  }

  @Test func execute_WithValidTitle_CreatesReminder() async throws {
    // Arrange
    mockRepository.reminderToReturn = ReminderModel(id: "1", title: "Test")

    // Act
    let result = try await sut.execute(
      title: "Test",
      notes: nil,
      dueDate: nil,
      listID: nil
    )

    // Assert
    #expect(result.title == "Test")
    #expect(mockRepository.createParameters.count == 1)
  }
}
```

---

## Assertions

### #expect

Use `#expect` for all assertions:

```swift
#expect(result == expected)
#expect(items.isEmpty)
#expect(mockRepository.createParameters.count == 1)
#expect(count > 0)
```

### #expect(throws:)

Use for testing thrown errors:

```swift
await #expect(throws: ValidationError.self) {
  try await sut.execute(title: "")
}

// With specific error
await #expect(throws: ValidationError.emptyTitle) {
  try await sut.execute(title: "")
}
```

### #require

Use to unwrap optionals. Test fails if `nil`:

```swift
let item = try #require(items.first)
#expect(item.title == "Test")

let user = try #require(result.user)
#expect(user.name == "John")
```

---

## AAA pattern

**Rules:**

- Separate sections with blank lines
- Keep each section focused

**Example:**

```swift
@Test func execute_WithValidTitle_CreatesReminder() async throws {
  // Arrange
  let expectedTitle = "Test Reminder"
  mockRepository.reminderToReturn = ReminderModel(id: "1", title: expectedTitle)

  // Act
  let result = try await sut.execute(
    title: expectedTitle,
    notes: nil,
    dueDate: nil,
    listID: nil
  )

  // Assert
  #expect(result.title == expectedTitle)
  #expect(mockRepository.createParameters.count == 1)
}
```

---

## Single assertion principle

**Rules:**

- Each test verifies one behavior
- Multiple `#expect` calls are acceptable if they verify the same behavior
- Split tests if verifying different behaviors

**✅ Good:**

```swift
@Test func addReminder_WithValidTitle_CallsRepository() async throws {
  // Act
  _ = try await sut.execute(title: "Test", notes: nil, dueDate: nil, listID: nil)

  // Assert
  #expect(mockRepository.createParameters.count == 1)
}

@Test func addReminder_WithValidTitle_ReturnsCreatedReminder() async throws {
  // Arrange
  mockRepository.reminderToReturn = ReminderModel(id: "1", title: "Test")

  // Act
  let result = try await sut.execute(title: "Test", notes: nil, dueDate: nil, listID: nil)

  // Assert
  #expect(result.id == "1")
  #expect(result.title == "Test")
}
```

**❌ Bad:**

```swift
@Test func addReminder_WithValidTitle_WorksCorrectly() async throws {
  // Testing too many behaviors in one test
  // Act
  let result = try await sut.execute(title: "Test", notes: nil, dueDate: nil, listID: nil)

  // Assert
  #expect(mockRepository.createParameters.count == 1)
  #expect(result != nil)
  #expect(result.title == "Test")
  #expect(mockValidator.validateCallCount == 1)
  #expect(logger.logCallCount == 1)
}
```

---

## Test organization with @Suite

**Rules:**

- A type that contains `@Test` functions is a suite; `@Suite` is not required to group tests
- Add `@Suite("…")` only to give the suite a display name, or traits such as `.serialized`
- Nest suite types for hierarchical organization

**Example:**

```swift
@Suite("Reminder UseCase Tests")
struct ReminderUseCaseTests {

  @Suite("Creation")
  struct Creation {
    @Test func create_WithValidTitle_Succeeds() {
      // Act & Assert
      // …
    }

    @Test func create_WithEmptyTitle_Fails() {
      // Act & Assert
      // …
    }
  }

  @Suite("Validation")
  struct Validation {
    @Test func validateTitle_WhenTooLong_Fails() {
      // Act & Assert
      // …
    }
  }

  @Suite("Deletion")
  struct Deletion {
    @Test func delete_WithExistingReminder_Succeeds() {
      // Act & Assert
      // …
    }
  }
}
```

---

## Parameterized tests

**Rules:**

- Use `arguments` parameter for testing multiple inputs
- Reduces test duplication
- Each argument creates a separate test case

**Example:**

```swift
@Test(arguments: ["", " ", "   ", "\t", "\n"])
func validateTitle_WithWhitespaceOnly_ThrowsError(input: String) async {
  // Act & Assert
  await #expect(throws: ValidationError.self) {
    try await sut.execute(title: input, notes: nil, dueDate: nil, listID: nil)
  }
}

@Test(arguments: [0, -1, -100])
func setQuantity_WithInvalidValue_ThrowsError(quantity: Int) async {
  // Act & Assert
  await #expect(throws: ValidationError.invalidQuantity) {
    try await sut.setQuantity(quantity)
  }
}
```

---

## Serial execution

**Rules:**

- Tests run in parallel by default
- Use `.serialized` when tests must run sequentially
- Required for tests that share state or resources

**Example:**

```swift
@Suite(.serialized)
struct DatabaseTests {
  @Test func createRecord_WithValidRecord_InsertsData() {
    // Act & Assert
    // …
  }

  @Test func deleteRecord_WithExistingRecord_RemovesData() {
    // Act & Assert
    // …
  }
  // Tests run sequentially
}
```

---

## XCTest comparison

| XCTest | Swift Testing |
|--------|---------------|
| `import XCTest` | `import Testing` |
| `class FooTests: XCTestCase` | `struct FooTests` |
| `func testFoo()` | `@Test func foo()` |
| `XCTAssertEqual(a, b)` | `#expect(a == b)` |
| `XCTAssertTrue(condition)` | `#expect(condition)` |
| `XCTAssertNil(value)` | `#expect(value == nil)` |
| `XCTAssertThrowsError` | `#expect(throws:)` |
| `XCTUnwrap(optional)` | `try #require(optional)` |
| `setUp()` | `init()` |
| `tearDown()` | `deinit` (use `class` instead of `struct`) |

---

## Coverage goals

**Targets:**

- Unit tests: 80%+ coverage
- Integration tests: Main use cases
- UI tests: Critical user paths

**Exclusions:**

- SwiftUI View layer
- Auto-generated code
- Debug-only code

---

## References

- [Mock patterns](mock-patterns.md)
- [Apple Swift Testing Documentation](https://developer.apple.com/documentation/testing)
- [SwiftLee - Swift Testing](https://www.avanderlee.com/swift-testing/modern-unit-test/)
- [Swift with Majid - Swift Testing](https://swiftwithmajid.com/2024/10/22/introducing-swift-testing-basics/)
