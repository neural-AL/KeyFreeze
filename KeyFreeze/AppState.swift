//
//  AppState.swift
//  KeyFreeze
//
//  PHASE 2: the interface is now connected to the real KeyboardLockManager.
//

import SwiftUI
import AppKit
import ApplicationServices
import Combine
import ServiceManagement
import UserNotifications

@MainActor
final class AppState: ObservableObject {

    static let shared = AppState()

    enum PreLockMode {
        case manual
        case cleaning
        case screenCleaning
    }

    // Phase 2: real locking is connected.
    let isSimulation = false

    @Published private(set) var isLocked = false
    @Published private(set) var isCleaningMode = false
    @Published private(set) var isScreenCleaningMode = false
    @Published var shouldPromptKeyboardTest = false
    @Published private(set) var remainingSeconds = 0
    @Published private(set) var totalSeconds = 1
    @Published private(set) var autoUnlockRemainingSeconds = 0
    @Published private(set) var preLockCountdown = 0
    @Published private(set) var preLockMode: PreLockMode?
    @Published private(set) var holdUnlockProgress: Double = 0
    @Published private(set) var hasAccessibilityPermission = false
    @Published private(set) var isMonitoring = false
    @Published private(set) var lockError: String?
    @Published private(set) var shortcut: ShortcutConfig = ShortcutConfig.load()
    @Published private(set) var cleaningStats: CleaningStats = CleaningStats.load()
    @Published private(set) var launchAtLoginEnabled = false
    @Published private(set) var launchAtLoginError: String?

    var isPreparingLock: Bool {
        preLockCountdown > 0
    }

    private let keyboardManager = KeyboardLockManager()
    private let overlayController = OverlayWindowController()
    private var countdownTask: Task<Void, Never>?
    private var endDate = Date()
    private var autoUnlockTask: Task<Void, Never>?
    private var autoUnlockEndDate = Date()
    private var preLockTask: Task<Void, Never>?

    init() {
        // Default values for the Settings page.
        UserDefaults.standard.register(defaults: [
            "cleaningDuration": 60,
            "safetyAutoUnlockMinutes": 10,
            "preLockCountdownEnabled": true,
            "holdToUnlockSeconds": 1.5,
            "showCleaningOverlay": true,
            "showManualLockOverlay": false,
            "showKeyboardTester": true,
            "showPostCleaningTestPrompt": true,
            "screenCleaningColor": ScreenCleaningColor.white.rawValue,
            "dockBehavior": "dockAndMenuBar",
            "appTheme": AppTheme.system.rawValue,
            "appAccentColor": AppAccentColor.blue.rawValue,
            "playSoundWhenDone": true,
            "notifyWhenCleaningEnds": true,
            "cleaningReminderFrequency": CleaningReminderFrequency.off.rawValue,
            "animationsEnabled": true
        ])

        keyboardManager.updateShortcut(
            keyCode: CGKeyCode(shortcut.keyCode),
            modifiers: shortcut.cgEventFlags
        )
        keyboardManager.holdToUnlockDuration = UserDefaults.standard.double(forKey: "holdToUnlockSeconds")

        // Keep the interface in sync when the lock changes
        // (for example when the global shortcut is pressed anywhere on the Mac).
        keyboardManager.onLockChange = { [weak self] locked in
            self?.handleManagerLockChange(locked)
        }
        keyboardManager.onHoldProgress = { [weak self] progress in
            self?.holdUnlockProgress = progress
        }

        refreshPermission()
        refreshLaunchAtLogin()
    }

    func updateShortcut(_ newShortcut: ShortcutConfig) {
        shortcut = newShortcut
        newShortcut.save()
        keyboardManager.updateShortcut(
            keyCode: CGKeyCode(newShortcut.keyCode),
            modifiers: newShortcut.cgEventFlags
        )
    }

    func setRecordingShortcut(_ recording: Bool) {
        keyboardManager.isPausedForRecording = recording
    }

    func updateHoldToUnlockDuration(_ seconds: Double) {
        keyboardManager.holdToUnlockDuration = seconds
    }

    /// Countdown progress from 1.0 (full) down to 0.0 (finished).
    var progress: Double {
        totalSeconds > 0 ? Double(remainingSeconds) / Double(totalSeconds) : 0
    }

    // MARK: - Lock / Unlock

    private func canStartLock() -> Bool {
        refreshPermission()

        guard keyboardManager.isMonitoring else {
            lockError = hasAccessibilityPermission
                ? "The keyboard monitor could not start. macOS may also need Input Monitoring permission for KeyFreeze."
                : "Accessibility permission is required before the keyboard can be locked."
            return false
        }

        lockError = nil
        return true
    }

    func lock() {
        guard !isLocked, !isPreparingLock else { return }
        guard canStartLock() else { return }
        shouldPromptKeyboardTest = false

        if UserDefaults.standard.bool(forKey: "preLockCountdownEnabled") {
            startPreLockCountdown(for: .manual)
        } else {
            engageManualLock()
        }
    }

    private func engageManualLock() {
        guard canStartLock() else { return }
        keyboardManager.blockPointerEvents = false
        keyboardManager.lock()
    }

    func unlock() {
        lockError = nil
        cancelPreLockCountdown()
        cancelAutoUnlockTimer()
        keyboardManager.blockPointerEvents = false
        keyboardManager.unlock()
    }

    func toggleLock() {
        if isPreparingLock {
            cancelPreLockCountdown()
            return
        }
        // Ignore the shortcut while cleaning mode controls the lock.
        guard !isCleaningMode else { return }
        if isLocked {
            unlock()
        } else {
            lock()
        }
    }

    func cancelPreLockCountdown() {
        preLockTask?.cancel()
        preLockTask = nil
        preLockCountdown = 0
        preLockMode = nil
    }

    private func startPreLockCountdown(for mode: PreLockMode) {
        cancelPreLockCountdown()
        preLockMode = mode
        preLockCountdown = 3

        preLockTask = Task { [weak self] in
            for remaining in stride(from: 2, through: 0, by: -1) {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled, let self else { return }

                if remaining > 0 {
                    self.preLockCountdown = remaining
                } else {
                    self.preLockCountdown = 0
                    let target = self.preLockMode
                    self.preLockMode = nil
                    self.preLockTask = nil
                    switch target {
                    case .manual:
                        self.engageManualLock()
                    case .cleaning:
                        self.engageCleaningMode(screenCleaning: false)
                    case .screenCleaning:
                        self.engageCleaningMode(screenCleaning: true)
                    case nil:
                        break
                    }
                    return
                }
            }
        }
    }

    /// Called by the keyboard manager whenever the lock changes.
    private func handleManagerLockChange(_ locked: Bool) {
        isLocked = locked

        if locked {
            if !isCleaningMode {
                startAutoUnlockTimerIfNeeded()
            }
        } else {
            cancelAutoUnlockTimer()
            // Emergency exit: shortcut during cleaning mode ends cleaning mode.
            if isCleaningMode {
                finishCleaning(playSound: false)
            }
        }

        updateOverlayVisibility()
    }

    func updateOverlayVisibility() {
        guard isLocked else {
            overlayController.hide()
            return
        }

        if isScreenCleaningMode {
            let raw = UserDefaults.standard.string(forKey: "screenCleaningColor") ?? ScreenCleaningColor.white.rawValue
            let color = ScreenCleaningColor(rawValue: raw) ?? .white
            overlayController.showScreenCleaning(appState: self, color: color)
            return
        }

        let shouldShow = isCleaningMode
            ? UserDefaults.standard.bool(forKey: "showCleaningOverlay")
            : UserDefaults.standard.bool(forKey: "showManualLockOverlay")

        if shouldShow {
            overlayController.show(appState: self)
        } else {
            overlayController.hide()
        }
    }

    private func startAutoUnlockTimerIfNeeded() {
        cancelAutoUnlockTimer()
        let minutes = UserDefaults.standard.integer(forKey: "safetyAutoUnlockMinutes")
        guard minutes > 0 else { return }

        let duration = minutes * 60
        autoUnlockRemainingSeconds = duration
        autoUnlockEndDate = Date().addingTimeInterval(TimeInterval(duration))

        autoUnlockTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(250))
                guard !Task.isCancelled, let self else { return }

                let secondsLeft = Int(ceil(self.autoUnlockEndDate.timeIntervalSinceNow))
                if secondsLeft <= 0 {
                    self.unlock()
                    return
                }
                if secondsLeft != self.autoUnlockRemainingSeconds {
                    self.autoUnlockRemainingSeconds = secondsLeft
                }
            }
        }
    }

    private func cancelAutoUnlockTimer() {
        autoUnlockTask?.cancel()
        autoUnlockTask = nil
        autoUnlockRemainingSeconds = 0
    }

    // MARK: - Cleaning Mode

    func startCleaning() {
        guard !isCleaningMode, !isPreparingLock else { return }
        guard canStartLock() else { return }
        shouldPromptKeyboardTest = false

        if UserDefaults.standard.bool(forKey: "notifyWhenCleaningEnds") {
            requestNotificationPermissionIfNeeded()
        }

        if UserDefaults.standard.bool(forKey: "preLockCountdownEnabled") {
            startPreLockCountdown(for: .cleaning)
        } else {
            engageCleaningMode(screenCleaning: false)
        }
    }

    func startScreenCleaning() {
        guard !isCleaningMode, !isPreparingLock else { return }
        guard canStartLock() else { return }
        shouldPromptKeyboardTest = false

        if UserDefaults.standard.bool(forKey: "notifyWhenCleaningEnds") {
            requestNotificationPermissionIfNeeded()
        }

        if UserDefaults.standard.bool(forKey: "preLockCountdownEnabled") {
            startPreLockCountdown(for: .screenCleaning)
        } else {
            engageCleaningMode(screenCleaning: true)
        }
    }

    private func engageCleaningMode(screenCleaning: Bool) {
        guard !isCleaningMode else { return }
        guard canStartLock() else { return }

        // Cleaning mode uses its own countdown instead of the manual safety timer.
        isCleaningMode = true
        isScreenCleaningMode = screenCleaning
        keyboardManager.blockPointerEvents = screenCleaning
        cancelAutoUnlockTimer()

        keyboardManager.lock()
        guard isLocked else {
            isCleaningMode = false
            isScreenCleaningMode = false
            keyboardManager.blockPointerEvents = false
            return
        }

        let duration = max(UserDefaults.standard.integer(forKey: "cleaningDuration"), 5)

        totalSeconds = duration
        remainingSeconds = duration
        endDate = Date().addingTimeInterval(TimeInterval(duration))

        countdownTask?.cancel()
        countdownTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(250))
                guard !Task.isCancelled, let self else { return }

                let secondsLeft = Int(ceil(self.endDate.timeIntervalSinceNow))

                if secondsLeft <= 0 {
                    self.finishCleaning(playSound: true)
                    return
                }
                if secondsLeft != self.remainingSeconds {
                    self.remainingSeconds = secondsLeft
                }
            }
        }
    }

    func stopCleaning() {
        finishCleaning(playSound: false)
    }

    private func finishCleaning(playSound: Bool) {
        countdownTask?.cancel()
        countdownTask = nil

        let wasScreenCleaning = isScreenCleaningMode
        isCleaningMode = false
        isScreenCleaningMode = false
        remainingSeconds = 0
        unlock()

        if playSound {
            cleaningStats.recordCompletedCleaning()
            cleaningStats.save()

            if !wasScreenCleaning &&
               UserDefaults.standard.bool(forKey: "showKeyboardTester") &&
               UserDefaults.standard.bool(forKey: "showPostCleaningTestPrompt") {
                shouldPromptKeyboardTest = true
            }
        }

        if playSound && UserDefaults.standard.bool(forKey: "playSoundWhenDone") {
            NSSound(named: "Glass")?.play()
        }

        if playSound && UserDefaults.standard.bool(forKey: "notifyWhenCleaningEnds") {
            sendCleaningCompleteNotification()
        }
    }

    func resetCleaningHistory() {
        cleaningStats = CleaningStats()
        cleaningStats.save()
    }

    func updateCleaningReminder(_ frequency: CleaningReminderFrequency) {
        let center = UNUserNotificationCenter.current()
        let identifier = "KeyFreeze.cleaningReminder"
        center.removePendingNotificationRequests(withIdentifiers: [identifier])

        guard frequency != .off else { return }
        requestNotificationPermissionIfNeeded()

        let content = UNMutableNotificationContent()
        content.title = "Time to Clean Your Keyboard"
        content.body = "Start Cleaning Mode in KeyFreeze to lock your keys while you wipe."
        content.sound = .default

        var dateComponents = DateComponents()
        dateComponents.hour = 10
        dateComponents.minute = 0
        if frequency == .weekly {
            dateComponents.weekday = 1 // Sunday
        } else {
            dateComponents.day = 1 // 1st of each month
        }

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        center.add(request)
    }

    func requestNotificationPermissionIfNeeded() {
        let center = UNUserNotificationCenter.current()
        Task {
            let settings = await center.notificationSettings()
            if settings.authorizationStatus == .notDetermined {
                _ = try? await center.requestAuthorization(options: [.alert, .sound])
            }
        }
    }

    private func sendCleaningCompleteNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Cleaning Complete"
        content.body = "Your keyboard is unlocked and ready to use."
        if UserDefaults.standard.bool(forKey: "playSoundWhenDone") {
            content.sound = .default
        }

        let request = UNNotificationRequest(
            identifier: "KeyFreeze.cleaningComplete.\(UUID().uuidString)",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }

    // MARK: - Accessibility permission and keyboard monitor

    func refreshPermission() {
        hasAccessibilityPermission = AXIsProcessTrusted()

        if hasAccessibilityPermission {
            if !keyboardManager.isMonitoring {
                keyboardManager.start()
            }
        } else if keyboardManager.isMonitoring {
            keyboardManager.stop()
        }

        isMonitoring = keyboardManager.isMonitoring
    }

    /// Shows the macOS permission dialog (this also adds KeyFreeze to the list).
    func requestAccessibilityPermission() {
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        hasAccessibilityPermission = AXIsProcessTrustedWithOptions(options)
        refreshPermission()
    }

    func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: - Launch at Login & Dock Behavior

    func refreshLaunchAtLogin() {
        launchAtLoginEnabled = SMAppService.mainApp.status == .enabled
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        launchAtLoginError = nil
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            launchAtLoginError = error.localizedDescription
        }
        refreshLaunchAtLogin()
    }

    func applyDockBehavior() {
        let mode = UserDefaults.standard.string(forKey: "dockBehavior") ?? "dockAndMenuBar"
        let policy: NSApplication.ActivationPolicy = (mode == "menuBarOnly") ? .accessory : .regular
        NSApp?.setActivationPolicy(policy)
        if policy == .regular {
            NSApp?.activate(ignoringOtherApps: false)
        }
    }

    func applyTheme() {
        let raw = UserDefaults.standard.string(forKey: "appTheme") ?? AppTheme.system.rawValue
        let theme = AppTheme(rawValue: raw) ?? .system
        NSApp?.appearance = theme.nsAppearance
    }

    // MARK: - URL Scheme Handling (keyfreeze://lock, unlock, toggle, clean)

    func handleURL(_ url: URL) {
        guard url.scheme?.lowercased() == "keyfreeze" else { return }
        switch url.host?.lowercased() {
        case "lock":
            lock()
        case "unlock":
            unlock()
        case "toggle":
            toggleLock()
        case "clean", "cleaning":
            startCleaning()
        default:
            break
        }
    }
}
