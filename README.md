# 🔒 KeyFreeze

## 📦 Install via npm
```bash
npm install @neural-AL/keyfreeze
```

## ✨ Overview
KeyFreeze is a **macOS utility** that lets you **lock the keyboard** and activate a **cleaning mode**. When engaged, all physical‑keyboard input is disabled, so you can safely clean your Mac without triggering shortcuts or accidental typing. The UI is built with modern **SwiftUI** and follows Apple’s latest design guidelines.

---

## 🚀 Features
- **Keyboard lock** – Instantly block all keyboard input.
- **Cleaning guide** – Visual step‑by‑step guide while the keyboard is locked.
- **History tracking** – Record each cleaning session with timestamps.
- **Custom shortcuts** – Configure a hot‑key to toggle the lock.
- **Theming** – Light/Dark mode with a configurable color palette.
- **Siri & Shortcuts** – AppIntents expose lock/unlock, toggle, and cleaning modes to Siri and the Shortcuts app.
- **CLI via npm** – A pre‑compiled binary packaged as an npm module (`keyfreeze`) so the functionality can be used from the terminal or scripts.

---

## 🏗️ Architecture
| Layer | Description |
|------|-------------|
| **App State** | Central `AppState` (`ObservableObject`) holds lock status, session history, and user preferences. |
| **Views** | SwiftUI views (`ContentView`, `DashboardView`, `CleaningGuideView`, `SettingsView`, …) driven by shared state. |
| **Keyboard Manager** | `KeyboardLockManager` talks to the low‑level **IOKit** to enable/disable key events. |
| **Intents** | `KeyFreezeIntents` expose Siri shortcuts for lock, unlock, toggle, and cleaning modes. |
| **Configuration** | `ShortcutConfig` & `ThemeConfig` store user‑customizable shortcuts & theme colors. |
| **Overlay** | `OverlayWindowController` presents a modal overlay when the keyboard is locked, preventing input to other apps. |

---

## 🛠️ Getting Started
### Prerequisites
- Xcode 15 or later (Apple Silicon recommended)
- macOS 14 (Ventura) or newer

### Build & Run
```bash
# Open the Xcode workspace
open KeyFreeze.xcodeproj
```
1. Select the **KeyFreeze** scheme.
2. Press **⌘ R** or click the **Run** button.

### Running Tests
```bash
# From Xcode → Product → Test (⌘ U)
# Or via the command line
xcodebuild test -scheme KeyFreeze -destination "platform=macOS"
```

---

## 📦 npm Package (CLI Wrapper)
### Installation
```bash
npm i -g keyfreeze   # installs the `keyfreeze` command globally
```
> The package bundles pre‑compiled macOS binaries for both Intel (`x86_64`) and Apple Silicon (`arm64`).

### Usage
```bash
keyfreeze lock          # lock the keyboard
keyfreeze unlock        # unlock the keyboard
keyfreeze toggle        # toggle lock state
keyfreeze clean         # start timed cleaning mode
keyfreeze screen        # start screen‑cleaning mode (overlay)
```
The CLI invokes the same Swift implementation used by the GUI, so behavior is identical.

#### Building the npm binary yourself (optional)
1. Add a **Command‑Line Tool** target that forwards arguments to `AppState`.
2. Build for `x86_64` and `arm64` (`xcodebuild -scheme KeyFreezeCLI …`).
3. Place the binaries in `bin/keyfreeze-macOS-x86_64` and `bin/keyfreeze-macOS-arm64`.
4. Publish with the `package.json` wrapper.

---

## 🎙️ Siri & Shortcuts Integration
`KeyFreezeIntents.swift` defines several `AppIntent` structs:
- `LockKeyboardIntent`
- `UnlockKeyboardIntent`
- `ToggleKeyboardLockIntent`
- `StartCleaningModeIntent`
- `StartScreenCleaningModeIntent`
These appear in the **Shortcuts** app and can be invoked via Siri, e.g.:
- **“Hey Siri, lock keyboard with KeyFreeze.”**
- **“Hey Siri, start cleaning mode.”**

---

## 📚 Documentation & APIs
KeyFreeze leverages the latest Apple frameworks. Refer to Apple’s developer docs for up‑to‑date information on:
- **SwiftUI** – state handling and view lifecycle.
- **IOKit** – low‑level keyboard event control (`KeyboardLockManager`).
- **SiriKit Intents** – integration with the Shortcuts app.
- **Liquid Glass** – macOS design system used for the overlay styling.
- **FoundationModels** – optional on‑device ML extensions for predictive cleaning suggestions.

---

## 🤝 Contributing
1. Fork the repository.
2. Create a feature branch (`git checkout -b feature/your‑feature`).
3. Ensure all tests pass (`xcodebuild test`).
4. Submit a pull request.

---

## 📄 License
KeyFreeze is released under the **MIT License**.

---

*Generated on 2026‑11‑30.*
