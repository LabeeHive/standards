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

**❌ Bad:**

```swift
final class reminderService { }   // lowerCamelCase
struct reminder_model { }   // snake_case
enum Wlvl { }               // Abbreviation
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

**❌ Bad:**

```swift
func FetchReminders() { }    // UpperCamelCase
func fetch_reminders() { }   // snake_case
var IsLoading = false        // UpperCamelCase
```

---

## Event handlers

**Rules:**

- Use `did` or `will` prefix
- Follow with action verb

**✅ Good:**

```swift
func didTapSaveButton() { }
func didSelectRow(at indexPath: IndexPath) { }
func willAppear() { }
func didFinishLoading() { }
```

**❌ Bad:**

```swift
func handleSaveButtonTap() { }   // handle prefix
func onRowSelected() { }         // on prefix
func saveButtonPressed() { }     // No did/will prefix
```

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

**❌ Bad:**

```swift
final class RemindersUseCase { }       // No verb
final class GetDataUseCase { }         // Too vague
final class ReminderManager { }        // Missing UseCase suffix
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

**❌ Bad:**

```swift
let bgColor: Color          // Abbreviation
let numberOfChars: Int      // Use characterCount instead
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
