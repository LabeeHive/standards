# File structure

## Purpose

This document defines the standard structure for Swift source files. Consistent file organization improves navigation, maintainability, and code review efficiency.

---

## Import statements

**Rules:**

- Group imports by category
- Order: Standard library → Apple frameworks → Third-party → Local modules
- Separate groups with blank lines

**✅ Good:**

```swift
import Foundation
import SwiftUI

import EventKit
import UserNotifications

@testable import ProjectName
```

**❌ Bad:**

```swift
import EventKit
import Foundation
@testable import ProjectName
import SwiftUI
```

---

## MARK comments

**Rules:**

- Use `// MARK: -` for major sections (includes separator line)
- Use `// MARK:` for subsections (no separator line)
- Keep section names concise and consistent

**✅ Good:**

```swift
// MARK: - Properties

@Published var items: [Item] = []

// MARK: - Initialization

init() { }

// MARK: - Public methods

func load() { }

// MARK: - Private methods

private func process() { }
```

---

## Extensions

**Rules:**

- Use extensions to group protocol conformances
- One protocol conformance per extension when it adds significant functionality

**✅ Good:**

```swift
final class ProjectNameViewController: UIViewController {
  // Main implementation
}

// MARK: - UITableViewDataSource

extension ProjectNameViewController: UITableViewDataSource {
  func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
    items.count
  }

  func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
    // Implementation
  }
}

// MARK: - UITableViewDelegate

extension ProjectNameViewController: UITableViewDelegate {
  func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
    // Implementation
  }
}
```

---

## Directory structure

**Recommended structure:**

```
ProjectName/
├── App/
│   ├── ProjectNameApp.swift
│   └── AppDelegate.swift
├── Views/
│   ├── ContentView.swift
│   └── SettingsView.swift
├── ViewModels/
│   ├── ContentViewModel.swift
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

## References

- [Google Swift Style Guide - File Structure](https://google.github.io/swift/#file-structure)
- [Apple Swift API Design Guidelines](https://www.swift.org/documentation/api-design-guidelines/)
