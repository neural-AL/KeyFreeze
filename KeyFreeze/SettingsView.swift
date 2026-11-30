//
//  SettingsView.swift
//  KeyFreeze
//
//  The Settings page.
//

import SwiftUI
import AppKit

struct SettingsView: View {

    @EnvironmentObject private var appState: AppState

    @AppStorage("cleaningDuration") private var cleaningDuration = 60
    @AppStorage("safetyAutoUnlockMinutes") private var safetyAutoUnlockMinutes = 10
    @AppStorage("preLockCountdownEnabled") private var preLockCountdownEnabled = true
    @AppStorage("holdToUnlockSeconds") private var holdToUnlockSeconds = 1.5
    @AppStorage("showCleaningOverlay") private var showCleaningOverlay = true
    @AppStorage("showManualLockOverlay") private var showManualLockOverlay = false
    @AppStorage("screenCleaningColor") private var screenCleaningColor = ScreenCleaningColor.white.rawValue
    @AppStorage("showKeyboardTester") private var showKeyboardTester = true
    @AppStorage("showPostCleaningTestPrompt") private var showPostCleaningTestPrompt = true
    @AppStorage("dockBehavior") private var dockBehavior = "dockAndMenuBar"
    @AppStorage("appTheme") private var appThemeRaw = AppTheme.system.rawValue
    @AppStorage("appAccentColor") private var appAccentRaw = AppAccentColor.blue.rawValue
    @AppStorage("playSoundWhenDone") private var playSoundWhenDone = true
    @AppStorage("notifyWhenCleaningEnds") private var notifyWhenCleaningEnds = true
    @AppStorage("cleaningReminderFrequency") private var cleaningReminderFrequency = CleaningReminderFrequency.off.rawValue
    @AppStorage("animationsEnabled") private var animationsEnabled = true

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }

    var body: some View {
        Form {
            Section("Cleaning Mode") {
                Picker("Duration", selection: $cleaningDuration) {
                    Text("30 seconds").tag(30)
                    Text("1 minute").tag(60)
                    Text("2 minutes").tag(120)
                    Text("5 minutes").tag(300)
                }

                Toggle("Play a sound when finished", isOn: $playSoundWhenDone)

                Toggle("Notify when cleaning ends", isOn: $notifyWhenCleaningEnds)
                    .onChange(of: notifyWhenCleaningEnds) { _, enabled in
                        if enabled {
                            appState.requestNotificationPermissionIfNeeded()
                        }
                    }

                Picker("Cleaning reminder", selection: $cleaningReminderFrequency) {
                    ForEach(CleaningReminderFrequency.allCases) { freq in
                        Text(freq.title).tag(freq.rawValue)
                    }
                }
                .onChange(of: cleaningReminderFrequency) { _, newValue in
                    let freq = CleaningReminderFrequency(rawValue: newValue) ?? .off
                    appState.updateCleaningReminder(freq)
                }

                Button("Reset Cleaning History", role: .destructive) {
                    appState.resetCleaningHistory()
                }
                .disabled(appState.cleaningStats.totalCleanings == 0)
            }

            Section("Safety Auto-Unlock") {
                Toggle("Pre-lock countdown (3-2-1)", isOn: $preLockCountdownEnabled)

                Picker("Hold shortcut to unlock", selection: $holdToUnlockSeconds) {
                    Text("Off (instant)").tag(0.0)
                    Text("1.5 seconds").tag(1.5)
                    Text("2 seconds").tag(2.0)
                    Text("3 seconds").tag(3.0)
                }
                .onChange(of: holdToUnlockSeconds) { _, newValue in
                    appState.updateHoldToUnlockDuration(newValue)
                }

                Picker("Auto-unlock manual lock after", selection: $safetyAutoUnlockMinutes) {
                    Text("Off").tag(0)
                    Text("5 minutes").tag(5)
                    Text("10 minutes").tag(10)
                    Text("30 minutes").tag(30)
                }

                Text("Automatically unlocks a manual lock after the selected time. Cleaning Mode uses its own timer.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Appearance") {
                Picker("Theme", selection: $appThemeRaw) {
                    ForEach(AppTheme.allCases) { theme in
                        Text(theme.title).tag(theme.rawValue)
                    }
                }
                .onChange(of: appThemeRaw) { _, _ in
                    appState.applyTheme()
                }

                LabeledContent("Accent color") {
                    HStack(spacing: 8) {
                        ForEach(AppAccentColor.allCases) { accent in
                            Button {
                                appAccentRaw = accent.rawValue
                            } label: {
                                Circle()
                                    .fill(accent.color)
                                    .frame(width: 20, height: 20)
                                    .overlay {
                                        if appAccentRaw == accent.rawValue {
                                            Circle()
                                                .strokeBorder(Color.primary, lineWidth: 2)
                                                .padding(-3)
                                        }
                                    }
                            }
                            .buttonStyle(.plain)
                            .help(accent.title)
                        }
                    }
                }

                Toggle("Enable animations", isOn: $animationsEnabled)
            }

            Section("Lock Screen Overlay") {
                Toggle("Show full-screen overlay in Cleaning Mode", isOn: $showCleaningOverlay)
                    .onChange(of: showCleaningOverlay) { _, _ in
                        appState.updateOverlayVisibility()
                    }

                Toggle("Show full-screen overlay for manual locks", isOn: $showManualLockOverlay)
                    .onChange(of: showManualLockOverlay) { _, _ in
                        appState.updateOverlayVisibility()
                    }

                Picker("Screen cleaning background", selection: $screenCleaningColor) {
                    ForEach(ScreenCleaningColor.allCases) { color in
                        Text(color.title).tag(color.rawValue)
                    }
                }

                Text("Displays a non-blocking HUD with a clickable Unlock button and shortcut reminder.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Keyboard Shortcut") {
                ShortcutRecorderRow()

                Text("Press a modifier key (⌘, ⌥, ⌃, or ⇧) together with another key. Press Esc to cancel.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Permissions") {
                // Permission card showing status and actions
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: appState.hasAccessibilityPermission ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(appState.hasAccessibilityPermission ? Color.green : Color.orange)
                        Text(appState.hasAccessibilityPermission ? "Accessibility Granted" : "Accessibility Required")
                            .font(.headline)
                    }
                    HStack(spacing: 12) {
                        Button("Grant Access") {
                            appState.requestAccessibilityPermission()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(appState.hasAccessibilityPermission ? .gray : .blue)
                        
                        Button("Open Settings") {
                            appState.openAccessibilitySettings()
                        }
                        .buttonStyle(.bordered)
                    }
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(appState.hasAccessibilityPermission ? Color.green.opacity(0.2) : Color.orange.opacity(0.1))
                )
                .animation(.easeInOut, value: appState.hasAccessibilityPermission)
            }

            Section("Keyboard Tester") {
                Toggle("Show Keyboard Tester", isOn: $showKeyboardTester)

                Toggle("Offer \"Test your keys?\" after cleaning", isOn: $showPostCleaningTestPrompt)
                    .disabled(!showKeyboardTester)
            }

            Section("Siri & Shortcuts") {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Voice commands")
                        .font(.subheadline.weight(.medium))
                    Text("• \"Hey Siri, lock my keyboard with KeyFreeze\"")
                    Text("• \"Hey Siri, unlock my keyboard with KeyFreeze\"")
                    Text("• \"Hey Siri, clean my keyboard with KeyFreeze\"")
                    Text("• \"Hey Siri, clean my screen with KeyFreeze\"")
                }
                .font(.caption)
                .foregroundStyle(.secondary)

                Button("Open Shortcuts App") {
                    NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Shortcuts.app"))
                }
            }

            Section("Startup & Dock") {
                Toggle("Launch at login", isOn: Binding(
                    get: { appState.launchAtLoginEnabled },
                    set: { appState.setLaunchAtLogin($0) }
                ))

                if let error = appState.launchAtLoginError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }

                Picker("Dock behavior", selection: $dockBehavior) {
                    Text("Show in Dock & Menu Bar").tag("dockAndMenuBar")
                    Text("Menu Bar Only").tag("menuBarOnly")
                }
                .onChange(of: dockBehavior) { _, _ in
                    appState.applyDockBehavior()
                }

                Text("In Menu Bar Only mode, you can still open KeyFreeze from the menu bar icon.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("About") {
                LabeledContent("Version", value: appVersion)
                LabeledContent("Mode", value: appState.isSimulation ? "Interface preview" : "Live")
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Settings")
    }
}

private struct ShortcutRecorderRow: View {

    @EnvironmentObject private var appState: AppState
    @State private var isRecording = false
    @State private var eventMonitor: Any?

    var body: some View {
        LabeledContent("Lock / Unlock") {
            HStack(spacing: 8) {
                Button {
                    toggleRecording()
                } label: {
                    Text(isRecording ? "Press keys…" : appState.shortcut.displayString)
                        .fontWeight(.medium)
                        .frame(minWidth: 90)
                }
                .buttonStyle(.bordered)
                .tint(isRecording ? .orange : nil)

                if appState.shortcut != .defaultShortcut {
                    Button("Reset") {
                        stopRecording()
                        appState.updateShortcut(.defaultShortcut)
                    }
                    .buttonStyle(.borderless)
                    .font(.caption)
                }
            }
        }
        .onDisappear {
            stopRecording()
        }
    }

    private func toggleRecording() {
        if isRecording {
            stopRecording()
        } else {
            startRecording()
        }
    }

    private func startRecording() {
        isRecording = true
        appState.setRecordingShortcut(true)

        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            // Escape without modifiers cancels recording.
            let modifiers = event.modifierFlags.intersection(ShortcutConfig.relevantModifierFlags)
            if event.keyCode == 53 && modifiers.isEmpty {
                stopRecording()
                return nil
            }

            guard !modifiers.isEmpty else {
                NSSound.beep()
                return nil
            }

            let newShortcut = ShortcutConfig(keyCode: event.keyCode, modifiers: modifiers)
            appState.updateShortcut(newShortcut)
            stopRecording()
            return nil
        }
    }

    private func stopRecording() {
        isRecording = false
        appState.setRecordingShortcut(false)
        if let eventMonitor {
            NSEvent.removeMonitor(eventMonitor)
            self.eventMonitor = nil
        }
    }
}
