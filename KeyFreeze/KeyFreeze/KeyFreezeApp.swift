//
//  KeyFreezeApp.swift
//  KeyFreeze
//
//  Created by LIKHITH ADITHYA on 28/11/26.
//

import SwiftUI
import AppKit
import UserNotifications
import AppIntents

@main
struct KeyFreezeApp: App {

    @NSApplicationDelegateAdaptor(KeyFreezeAppDelegate.self) private var appDelegate
    @ObservedObject private var appState = AppState.shared
    @Environment(\.openWindow) private var openWindow

    private var menuBarIcon: String {
        if appState.isPreparingLock { return "timer" }
        if appState.isCleaningMode { return "sparkles" }
        return appState.isLocked ? "lock.fill" : "lock.open.fill"
    }

    private var menuBarStatusText: String {
        if appState.isPreparingLock {
            return "Locking in \(appState.preLockCountdown)s…"
        }
        if appState.isCleaningMode {
            return "Cleaning Mode (\(appState.remainingSeconds)s)"
        }
        return appState.isLocked ? "Keyboard Locked" : "Keyboard Unlocked"
    }

    var body: some Scene {
        WindowGroup("KeyFreeze", id: "main") {
            ContentView()
                .environmentObject(appState)
                .onOpenURL { url in
                    appState.handleURL(url)
                }
        }
        .defaultSize(width: 900, height: 660)
        .commands {
            // Adds a "Keyboard" menu to the Mac menu bar.
            CommandMenu("Keyboard") {
                Button("\(appState.isLocked ? "Unlock Keyboard" : "Lock Keyboard") (\(appState.shortcut.compactDisplayString))") {
                    appState.toggleLock()
                }
                .disabled(appState.isCleaningMode)

                Button("Start Cleaning Mode") {
                    appState.startCleaning()
                }
                .disabled(appState.isLocked)

                Button("Start Screen Cleaning Mode") {
                    appState.startScreenCleaning()
                }
                .disabled(appState.isLocked)
            }
        }

        MenuBarExtra("KeyFreeze", systemImage: menuBarIcon) {
            Text(menuBarStatusText)

            Divider()

            if appState.isPreparingLock {
                Button("Cancel Lock") {
                    appState.cancelPreLockCountdown()
                }
            } else {
                Button(appState.isLocked ? "Unlock Keyboard" : "Lock Keyboard") {
                    appState.toggleLock()
                }
                .disabled(appState.isCleaningMode)

                if appState.isCleaningMode {
                    Button("Stop Cleaning Mode") {
                        appState.stopCleaning()
                    }
                } else {
                    Button("Start Cleaning Mode") {
                        appState.startCleaning()
                    }
                    .disabled(appState.isLocked)

                    Button("Start Screen Cleaning Mode") {
                        appState.startScreenCleaning()
                    }
                    .disabled(appState.isLocked)
                }
            }

            Divider()

            Button("Open KeyFreeze") {
                openWindow(id: "main")
                NSApp.activate(ignoringOtherApps: true)
            }

            Button("Quit KeyFreeze") {
                NSApplication.shared.terminate(nil)
            }
        }
    }
}

final class KeyFreezeAppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        UNUserNotificationCenter.current().delegate = self
        KeyFreezeShortcuts.updateAppShortcutParameters()
        let mode = UserDefaults.standard.string(forKey: "dockBehavior") ?? "dockAndMenuBar"
        let policy: NSApplication.ActivationPolicy = (mode == "menuBarOnly") ? .accessory : .regular
        NSApp.setActivationPolicy(policy)

        let themeRaw = UserDefaults.standard.string(forKey: "appTheme") ?? AppTheme.system.rawValue
        NSApp.appearance = (AppTheme(rawValue: themeRaw) ?? .system).nsAppearance
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
// v20261130221025
