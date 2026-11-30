//
//  OverlayWindowController.swift
//  KeyFreeze
//
//  Displays a non-blocking full-screen tint across all displays and a
//  centered HUD card with a clickable Unlock / Stop button.
//

import SwiftUI
import AppKit

enum ScreenCleaningColor: String, CaseIterable, Identifiable {
    case white
    case black

    var id: String { rawValue }

    var title: String {
        rawValue.capitalized
    }

    var nsColor: NSColor {
        self == .white ? .white : .black
    }
}

@MainActor
final class OverlayWindowController {

    private var backdropWindows: [NSWindow] = []
    private var hudPanel: NSPanel?
    private var isCursorHidden = false

    func show(appState: AppState) {
        if backdropWindows.isEmpty && hudPanel == nil {
            createWindows(appState: appState)
        }
    }

    func showScreenCleaning(appState: AppState, color: ScreenCleaningColor) {
        hide()
        createScreenCleaningWindows(appState: appState, color: color)
    }

    func hide() {
        for window in backdropWindows {
            window.orderOut(nil)
            window.close()
        }
        backdropWindows.removeAll()

        if let hudPanel {
            hudPanel.orderOut(nil)
            hudPanel.close()
            self.hudPanel = nil
        }

        if isCursorHidden {
            NSCursor.unhide()
            isCursorHidden = false
        }
    }

    private func createWindows(appState: AppState) {
        let screens = NSScreen.screens
        guard !screens.isEmpty else { return }

        // Full-screen click-through tint on every display so the mouse is never blocked.
        for screen in screens {
            let backdrop = NSWindow(
                contentRect: screen.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false,
                screen: screen
            )
            backdrop.isOpaque = false
            backdrop.backgroundColor = NSColor.black.withAlphaComponent(0.32)
            backdrop.level = .statusBar
            backdrop.ignoresMouseEvents = true
            backdrop.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
            backdrop.isReleasedWhenClosed = false
            backdrop.orderFrontRegardless()
            backdropWindows.append(backdrop)
        }

        // Centered interactive HUD card on the main screen with a clickable Unlock / Stop button.
        let targetScreen = NSScreen.main ?? screens[0]
        let cardSize = NSSize(width: 420, height: 300)
        let origin = NSPoint(
            x: targetScreen.frame.midX - cardSize.width / 2,
            y: targetScreen.frame.midY - cardSize.height / 2
        )

        let panel = NSPanel(
            contentRect: NSRect(origin: origin, size: cardSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
        panel.ignoresMouseEvents = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.isReleasedWhenClosed = false
        panel.contentView = NSHostingView(
            rootView: LockOverlayCardView()
                .environmentObject(appState)
        )
        panel.orderFrontRegardless()
        hudPanel = panel
    }

    private func createScreenCleaningWindows(appState: AppState, color: ScreenCleaningColor) {
        let screens = NSScreen.screens
        guard !screens.isEmpty else { return }

        for screen in screens {
            let backdrop = NSWindow(
                contentRect: screen.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false,
                screen: screen
            )
            backdrop.isOpaque = true
            backdrop.backgroundColor = color.nsColor
            backdrop.level = .statusBar
            backdrop.ignoresMouseEvents = true
            backdrop.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
            backdrop.isReleasedWhenClosed = false
            backdrop.orderFrontRegardless()
            backdropWindows.append(backdrop)
        }

        let targetScreen = NSScreen.main ?? screens[0]
        let pillSize = NSSize(width: 440, height: 110)
        let origin = NSPoint(
            x: targetScreen.frame.midX - pillSize.width / 2,
            y: targetScreen.frame.minY + 80
        )

        let panel = NSPanel(
            contentRect: NSRect(origin: origin, size: pillSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.isReleasedWhenClosed = false
        panel.contentView = NSHostingView(
            rootView: ScreenCleaningHUDView(color: color)
                .environmentObject(appState)
        )
        panel.orderFrontRegardless()
        hudPanel = panel

        if !isCursorHidden {
            NSCursor.hide()
            isCursorHidden = true
        }
    }
}

private struct ScreenCleaningHUDView: View {

    @EnvironmentObject private var appState: AppState
    let color: ScreenCleaningColor

    private var foreground: Color {
        color == .white ? .black : .white
    }

    private var pillBackground: Color {
        color == .white ? Color.black.opacity(0.08) : Color.white.opacity(0.12)
    }

    private func formatTime(_ seconds: Int) -> String {
        String(format: "%d:%02d", seconds / 60, seconds % 60)
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                Text("Screen Cleaning Mode • \(formatTime(appState.remainingSeconds))")
                    .font(.headline)
                    .monospacedDigit()
            }

            if appState.holdUnlockProgress > 0 {
                ProgressView(value: appState.holdUnlockProgress)
                    .tint(.green)
                    .frame(width: 220)
                Text("Keep holding \(appState.shortcut.compactDisplayString) to exit…")
                    .font(.caption)
            } else {
                let verb = UserDefaults.standard.double(forKey: "holdToUnlockSeconds") > 0 ? "Hold" : "Press"
                Text("Keyboard & trackpad locked • \(verb) \(appState.shortcut.compactDisplayString) to exit")
                    .font(.caption)
                    .opacity(0.75)
            }
        }
        .foregroundStyle(foreground)
        .padding(.horizontal, 22)
        .padding(.vertical, 14)
        .frame(width: 440)
        .background(pillBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

private struct LockOverlayCardView: View {

    @EnvironmentObject private var appState: AppState

    private var accentColor: Color {
        appState.isCleaningMode ? .orange : .red
    }

    private var iconName: String {
        appState.isCleaningMode ? "sparkles" : "lock.fill"
    }

    private var titleText: String {
        appState.isCleaningMode ? "Cleaning Mode Active" : "Keyboard Locked"
    }

    private func formatTime(_ seconds: Int) -> String {
        String(format: "%d:%02d", seconds / 60, seconds % 60)
    }

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(accentColor.opacity(0.18))
                    .frame(width: 64, height: 64)

                Image(systemName: iconName)
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(accentColor)
            }

            Text(titleText)
                .font(.system(size: 22, weight: .bold, design: .rounded))

            if appState.isCleaningMode {
                Text("Go ahead and wipe your keyboard — \(formatTime(appState.remainingSeconds)) remaining")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .monospacedDigit()
            } else if appState.autoUnlockRemainingSeconds > 0 {
                Text("Key presses are blocked. Auto-unlock in \(formatTime(appState.autoUnlockRemainingSeconds)).")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .monospacedDigit()
            } else {
                Text("Key presses are blocked.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Button {
                if appState.isCleaningMode {
                    appState.stopCleaning()
                } else {
                    appState.unlock()
                }
            } label: {
                Label(
                    appState.isCleaningMode ? "Stop Cleaning Mode" : "Unlock Keyboard",
                    systemImage: appState.isCleaningMode ? "stop.fill" : "lock.open.fill"
                )
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(appState.isCleaningMode ? .orange : .green)
            .controlSize(.large)

            if appState.holdUnlockProgress > 0 {
                VStack(spacing: 4) {
                    ProgressView(value: appState.holdUnlockProgress)
                        .tint(.green)
                    Text("Keep holding \(appState.shortcut.compactDisplayString) to unlock…")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else {
                let verb = UserDefaults.standard.double(forKey: "holdToUnlockSeconds") > 0 ? "hold" : "press"
                Text("Emergency unlock: \(verb) \(appState.shortcut.compactDisplayString)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(24)
        .frame(width: 420, height: 300)
        .background(.ultraThickMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.12))
        }
    }
}
