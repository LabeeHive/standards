# Naming conventions

## Purpose

This document defines naming conventions for Swift code. Consistent naming improves code readability, maintainability, and team collaboration.

---

## Types

### Classes, structs, and enums

**Rules:**

- Use `UpperCamelCase` for all type names
- Use nouns or noun phrases
- Spell words out, keeping only abbreviations a reader already knows

**✅ Good:**

```swift
final class ReminderService { }
struct ReminderModel { }
enum WindowLevel { }
enum AuthenticationError { }
```

**❌ Bad:** `reminderService` is lowerCamelCase, `reminder_model` is snake_case, and `Wlvl` is an abbreviation.

```swift
final class reminderService { }
struct reminder_model { }
enum Wlvl { }
```

---

## Functions and variables

**Rules:**

- Use `lowerCamelCase` for all function and variable names
- Use verb phrases for functions
- Use nouns for variables

**✅ Good:**

```swift
func fetchReminders() async throws -> [ReminderModel] { }
func validateTitle(_ title: String) throws { }

var isLoading = false
let maxRetryCount = 3
private var cachedItems: [Item] = []
```

**❌ Bad:** `FetchReminders` and `IsLoading` are UpperCamelCase, and `fetch_reminders` is snake_case.

```swift
func FetchReminders() { }
func fetch_reminders() { }
var IsLoading = false
```

---

## Event handlers

Name an event handler `did…` or `will…` followed by the action, such as `didTapSaveButton`; regula's `event-handler-prefix` reports `handle…` and `on…`.

---

## UseCases

**Rules:**

- Start with a verb (describing the action)
- End with `UseCase` suffix
- Be specific and descriptive

**✅ Good:**

```swift
final class FetchRemindersUseCase { }
final class ToggleReminderCompletionUseCase { }
final class SaveSelectedListUseCase { }
final class ValidateReminderTitleUseCase { }
```

**❌ Bad:** `RemindersUseCase` has no verb, `GetDataUseCase` is too vague, and `ReminderManager` is missing the `UseCase` suffix.

```swift
final class RemindersUseCase { }
final class GetDataUseCase { }
final class ReminderManager { }
```

---

## Constants

**Rules:**

- Put constants on the type they belong to, as static properties
- Use descriptive names

**✅ Good:**

```swift
struct APIConstants {
  static let baseURL = "https://api.example.com"
  static let timeoutInterval: TimeInterval = 30
}

final class ProjectNameService {
  static let shared = ProjectNameService()
  private let maxRetryCount = 3
}
```

---

## Abbreviations

**Rules:**

- Spell words out, keeping only abbreviations a reader already knows

**✅ Good:**

```swift
let userID: String
let imageURL: URL
let httpResponse: HTTPURLResponse
let backgroundColor: Color
```

**❌ Bad:** `bgColor` is an abbreviation, and `numberOfChars` should be `characterCount`.

```swift
let bgColor: Color
let numberOfChars: Int
```

---

## Localization keys

**Rules:**

- Use `String(localized:defaultValue:)` initializer

**✅ Good:**

```swift
String(localized: "settings.general.title", defaultValue: "General")
String(localized: "reminder.detail.notes", defaultValue: "Notes")
String(localized: "error.network.message", defaultValue: "Connection failed")
```

---

## References

- [Apple Swift API Design Guidelines](https://www.swift.org/documentation/api-design-guidelines/)
- [Google Swift Style Guide - Naming](https://google.github.io/swift/#naming)
