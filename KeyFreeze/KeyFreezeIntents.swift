//
//  KeyFreezeIntents.swift
//  KeyFreeze
//
//  Siri & Shortcuts App Intents for KeyFreeze.
//

import AppIntents

public struct LockKeyboardIntent: AppIntent {
    public static var openAppWhenRun: Bool = false
    public static var title: LocalizedStringResource = "Lock Keyboard"
    public static var description = IntentDescription("Locks keyboard input using KeyFreeze.")
    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let state = AppState.shared
        if state.isLocked {
            return .result(dialog: "Your keyboard is already locked.")
        }
        state.lock()
        if let error = state.lockError {
            return .result(dialog: IntentDialog(stringLiteral: error))
        }
        if state.isPreparingLock {
            return .result(dialog: "Locking your keyboard in 3 seconds.")
        }
        return .result(dialog: "Your keyboard is now locked.")
    }
}

public struct UnlockKeyboardIntent: AppIntent {
    public static var openAppWhenRun: Bool = false
    public static var title: LocalizedStringResource = "Unlock Keyboard"
    public static var description = IntentDescription("Unlocks keyboard input in KeyFreeze.")
    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let state = AppState.shared
        state.unlock()
        return .result(dialog: "Your keyboard is now unlocked.")
    }
}

public struct ToggleKeyboardLockIntent: AppIntent {
    public static var title: LocalizedStringResource = "Toggle Keyboard Lock"
    public static var description = IntentDescription("Toggles the keyboard lock state in KeyFreeze.")
    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let state = AppState.shared
        let wasLocked = state.isLocked
        state.toggleLock()
        if let error = state.lockError {
            return .result(dialog: IntentDialog(stringLiteral: error))
        }
        if state.isPreparingLock {
            return .result(dialog: "Locking your keyboard in 3 seconds.")
        }
        return .result(dialog: wasLocked ? "Your keyboard is now unlocked." : "Your keyboard is now locked.")
    }
}

public struct StartCleaningModeIntent: AppIntent {
    public static var title: LocalizedStringResource = "Start Cleaning Mode"
    public static var description = IntentDescription("Starts timed Cleaning Mode in KeyFreeze.")
    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let state = AppState.shared
        state.startCleaning()
        if let error = state.lockError {
            return .result(dialog: IntentDialog(stringLiteral: error))
        }
        if state.isPreparingLock {
            return .result(dialog: "Starting Cleaning Mode in 3 seconds.")
        }
        return .result(dialog: "Cleaning Mode is now active.")
    }
}

public struct StartScreenCleaningModeIntent: AppIntent {
    public static var title: LocalizedStringResource = "Start Screen Cleaning Mode"
    public static var description = IntentDescription("Locks keyboard and trackpad with a full-screen smudge view.")
    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let state = AppState.shared
        state.startScreenCleaning()
        if let error = state.lockError {
            return .result(dialog: IntentDialog(stringLiteral: error))
        }
        if state.isPreparingLock {
            return .result(dialog: "Starting Screen Cleaning Mode in 3 seconds.")
        }
        return .result(dialog: "Screen Cleaning Mode is now active.")
    }
}

struct KeyFreezeShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: LockKeyboardIntent(),
            phrases: [
                "Lock keyboard with \(.applicationName)",
                "Lock my keyboard with \(.applicationName)",
                "Freeze my keyboard with \(.applicationName)"
            ],
            shortTitle: "Lock Keyboard",
            systemImageName: "lock.fill"
        )
        AppShortcut(
            intent: UnlockKeyboardIntent(),
            phrases: [
                "Unlock keyboard with \(.applicationName)",
                "Unlock my keyboard with \(.applicationName)",
                "Unfreeze my keyboard with \(.applicationName)"
            ],
            shortTitle: "Unlock Keyboard",
            systemImageName: "lock.open.fill"
        )
        AppShortcut(
            intent: ToggleKeyboardLockIntent(),
            phrases: [
                "Toggle keyboard lock with \(.applicationName)",
                "Toggle my keyboard with \(.applicationName)"
            ],
            shortTitle: "Toggle Keyboard Lock",
            systemImageName: "lock.rotation"
        )
        AppShortcut(
            intent: StartCleaningModeIntent(),
            phrases: [
                "Start cleaning mode with \(.applicationName)",
                "Clean my keyboard with \(.applicationName)"
            ],
            shortTitle: "Start Cleaning Mode",
            systemImageName: "sparkles"
        )
        AppShortcut(
            intent: StartScreenCleaningModeIntent(),
            phrases: [
                "Start screen cleaning with \(.applicationName)",
                "Clean my screen with \(.applicationName)"
            ],
            shortTitle: "Screen Cleaning Mode",
            systemImageName: "display"
        )
    }
}

