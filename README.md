# 🔒 KeyFreeze

## 📦 Install via npm
```bash
npm install -g @com_44/keyfreeze
```
On macOS, this downloads the latest `KeyFreeze.zip` from the public GitHub Releases, installs `KeyFreeze.app` in `/Applications`, and opens it. The installer does not overwrite an existing app and reports an error if your account cannot write to `/Applications`.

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
- **npm installer** – Installs the latest released `KeyFreeze.app` in `/Applications`.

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

## 📦 npm Package (macOS App Installer)
### Installation
```bash
npm install -g @com_44/keyfreeze
```
The package installs the GUI app from the latest public GitHub release into `/Applications` and opens it automatically. It is macOS-only and requires write permission to `/Applications`; an existing `KeyFreeze.app` is left untouched.

Maintainers: automated npm releases require a repository Actions secret named `NPM` with publish access to `@com_44/keyfreeze`.

---

## 🎙️ Siri & Shortcuts Integration
Control KeyFreeze hands-free—**no shortcut setup required**.

1. Enable Siri on your Mac in **System Settings**.
2. Say either command using your Siri wake phrase:

   - **“Hey Siri, lock keyboard with KeyFreeze.”**
   - **“Hey Siri, unlock keyboard with KeyFreeze.”**

Keep Siri's voice activation available so you can unlock your keyboard without
typing. You can also find KeyFreeze actions in the **Shortcuts** app and add
them to your own shortcuts.

**More commands:** “Toggle keyboard lock with KeyFreeze,” “Start cleaning mode
with KeyFreeze,” and “Start screen cleaning with KeyFreeze.”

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


