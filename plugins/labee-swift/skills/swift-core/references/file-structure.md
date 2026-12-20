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

## Extensions

**Rules:**

- Use extensions to group protocol conformances
- One protocol conformance per extension when it adds significant functionality

**✅ Good:**

```swift
final class ProjectNameViewController: UIViewController {
  var items: [Item] = []
}

// MARK: - UITableViewDataSource

extension ProjectNameViewController: UITableViewDataSource {
  func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
    items.count
  }

  func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
    UITableViewCell()
  }
}

// MARK: - UITableViewDelegate

extension ProjectNameViewController: UITableViewDelegate {
  func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {}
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
