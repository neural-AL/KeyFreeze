//
//  DashboardView.swift
//  KeyFreeze
//
//  The main screen: status, lock/unlock, cleaning mode, countdown,
//  shortcut info and Accessibility permission status.
//

import SwiftUI
import AppKit

struct DashboardView: View {

    @EnvironmentObject private var appState: AppState
    @AppStorage("cleaningDuration") private var cleaningDuration = 60
    @AppStorage("animationsEnabled") private var animationsEnabled = true
    @AppStorage("showKeyboardTester") private var showKeyboardTester = true
    @AppStorage("showPostCleaningTestPrompt") private var showPostCleaningTestPrompt = true
    var onOpenTester: () -> Void = {}

    // MARK: - Derived values

    private var statusColor: Color {
        if appState.isPreparingLock { return Color.yellow }
        if appState.isCleaningMode { return Color.orange }
        return appState.isLocked ? Color.red : Color.green
    }

    private var statusIcon: String {
        if appState.isPreparingLock { return "timer" }
        if appState.isCleaningMode { return "sparkles" }
        return appState.isLocked ? "lock.fill" : "lock.open.fill"
    }

    private var statusTitle: String {
        if appState.isPreparingLock { return "Locking in \(appState.preLockCountdown)…" }
        if appState.isCleaningMode { return "Cleaning Mode Active" }
        return appState.isLocked ? "Keyboard Locked" : "Keyboard Unlocked"
    }

    private var statusSubtitle: String {
        if appState.isPreparingLock { return "Move your hands away from the keyboard." }
        if appState.isCleaningMode { return "Go ahead and wipe your keyboard. It unlocks when the timer ends." }
        if appState.isLocked {
            if appState.autoUnlockRemainingSeconds > 0 {
                return "Key presses are blocked. Safety auto-unlock in \(timeText(appState.autoUnlockRemainingSeconds))."
            }
            return "Key presses are blocked."
        }
        return "Your keyboard is working normally."
    }

    private var badgeText: String {
        if appState.isPreparingLock { return "STARTING" }
        if appState.isCleaningMode { return "CLEANING" }
        return appState.isLocked ? "LOCKED" : "UNLOCKED"
    }

    private var durationText: String {
        if cleaningDuration >= 60 && cleaningDuration % 60 == 0 {
            return "\(cleaningDuration / 60) min"
        }
        return "\(cleaningDuration) sec"
    }

    private var screenAnimation: Animation? {
        animationsEnabled ? .spring(response: 0.45, dampingFraction: 0.82) : nil
    }

    private func timeText(_ seconds: Int) -> String {
        String(format: "%d:%02d", seconds / 60, seconds % 60)
    }

    // MARK: - Body

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {

                if appState.isSimulation {
                    previewBanner
                }

                if let error = appState.lockError {
                    errorBanner(error)
                }

                if appState.shouldPromptKeyboardTest && !appState.isLocked && showKeyboardTester && showPostCleaningTestPrompt {
                    postCleaningTestBanner
                }

                statusCard

                if appState.isCleaningMode {
                    countdownCard
                        .transition(.scale(scale: 0.95).combined(with: .opacity))
                }

                controlsCard

                cleaningHistoryCard

                HStack(alignment: .top, spacing: 20) {
                    shortcutCard
                    permissionCard
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .padding(28)
            .frame(maxWidth: 780)
            .frame(maxWidth: .infinity)
            .animation(screenAnimation, value: appState.isCleaningMode)
            .animation(screenAnimation, value: appState.isLocked)
            .animation(screenAnimation, value: appState.isPreparingLock)
        }
        .background {
            ZStack {
                Color(nsColor: .windowBackgroundColor)
                LinearGradient(
                    colors: [statusColor.opacity(0.14), Color.clear],
                    startPoint: .top,
                    endPoint: .center
                )
            }
            .ignoresSafeArea()
            .animation(animationsEnabled ? .easeInOut(duration: 0.5) : nil, value: appState.isLocked)
            .animation(animationsEnabled ? .easeInOut(duration: 0.5) : nil, value: appState.isCleaningMode)
        }
        .navigationTitle("Dashboard")
    }

    // MARK: - Cards

    private var previewBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "wrench.and.screwdriver.fill")
                .foregroundStyle(Color.orange)
            Text("Interface preview: locking is simulated. Your keyboard is not actually disabled yet.")
                .font(.callout)
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(Color.red)
            Text(message)
                .font(.callout)
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Color.red.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var postCleaningTestBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "keyboard.badge.ellipsis")
                .foregroundStyle(Color.accentColor)
            Text("Cleaning complete — Test your keys?")
                .font(.callout)
            Spacer(minLength: 0)
            Button("Open Tester") {
                appState.shouldPromptKeyboardTest = false
                onOpenTester()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)

            Button {
                appState.shouldPromptKeyboardTest = false
            } label: {
                Image(systemName: "xmark")
            }
            .buttonStyle(.borderless)
            .help("Dismiss")
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08))
        }
    }

    private var statusCard: some View {
        VStack(spacing: 14) {
            ZStack {
                PulsingRing(color: statusColor, active: appState.isLocked && animationsEnabled)
                    .frame(width: 130, height: 130)

                Circle()
                    .fill(statusColor.opacity(0.15))
                    .frame(width: 130, height: 130)

                Image(systemName: statusIcon)
                    .font(.system(size: 54, weight: .semibold))
                    .foregroundStyle(statusColor)
                    .contentTransition(.symbolEffect(.replace))
            }
            .frame(height: 160)

            Text(statusTitle)
                .font(.system(size: 28, weight: .bold, design: .rounded))

            Text(statusSubtitle)
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            HStack(spacing: 6) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 8, height: 8)
                Text(badgeText)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(statusColor)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(statusColor.opacity(0.15), in: Capsule())

            if appState.isLocked && appState.holdUnlockProgress > 0 {
                VStack(spacing: 4) {
                    ProgressView(value: appState.holdUnlockProgress)
                        .tint(.green)
                        .frame(maxWidth: 220)
                    Text("Keep holding \(appState.shortcut.compactDisplayString) to unlock…")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .card()
    }

    private var countdownCard: some View {
        VStack(spacing: 14) {
            Text("Cleaning in progress")
                .font(.headline)

            CountdownRing(
                progress: appState.progress,
                timeText: timeText(appState.remainingSeconds)
            )
            .frame(width: 170, height: 170)

            Text("The keyboard unlocks automatically when the timer reaches zero.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .card()
    }

    private var controlsCard: some View {
        VStack(spacing: 14) {
            if appState.isPreparingLock {
                Button {
                    appState.cancelPreLockCountdown()
                } label: {
                    Label("Cancel Lock (\(appState.preLockCountdown)s)", systemImage: "xmark.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            } else {
                HStack(spacing: 14) {
                    Button {
                        appState.lock()
                    } label: {
                        Label("Lock Keyboard", systemImage: "lock.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color.red)
                    .disabled(appState.isLocked)

                    Button {
                        appState.unlock()
                    } label: {
                        Label("Unlock Keyboard", systemImage: "lock.open.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color.green)
                    .disabled(!appState.isLocked || appState.isCleaningMode)
                }
                .controlSize(.large)

                Divider()

                if appState.isCleaningMode {
                    Button {
                        appState.stopCleaning()
                    } label: {
                        Label("Stop Cleaning Mode", systemImage: "stop.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                } else {
                    HStack(spacing: 14) {
                        Button {
                            appState.startCleaning()
                        } label: {
                            Label("Start Cleaning Mode (\(durationText))", systemImage: "sparkles")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Color.orange)
                        .controlSize(.large)
                        .disabled(appState.isLocked)

                        Button {
                            appState.startScreenCleaning()
                        } label: {
                            Label("Screen Cleaning", systemImage: "display")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                        .disabled(appState.isLocked)
                    }
                }
            }
        }
        .card()
    }

    private var shortcutCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Keyboard Shortcut", systemImage: "command")
                .font(.headline)

            HStack(spacing: 8) {
                ForEach(Array(appState.shortcut.displayTokens.enumerated()), id: \.offset) { _, token in
                    KeyCap(token)
                }
            }

            Text("Locks or unlocks the keyboard from any app. It also works while the keyboard is locked, so it is your emergency unlock.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .card(fillHeight: true)
    }

    private var permissionCard: some View {
        let granted = appState.hasAccessibilityPermission

        return VStack(alignment: .leading, spacing: 12) {
            Label("Accessibility", systemImage: "hand.raised.fill")
                .font(.headline)

            HStack(spacing: 8) {
                Image(systemName: granted ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                    .foregroundStyle(granted ? Color.green : Color.orange)
                Text(granted ? "Permission granted" : "Permission needed")
                    .fontWeight(.medium)
            }

            Text(granted
                 ? "KeyFreeze is allowed to monitor and lock the keyboard."
                 : "Real keyboard locking needs Accessibility access. You can grant it now.")
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                Circle()
                    .fill(appState.isMonitoring ? Color.green : Color.secondary)
                    .frame(width: 8, height: 8)
                Text(appState.isMonitoring ? "Keyboard monitor: active" : "Keyboard monitor: off")
                    .font(.caption)
            }

            if !granted {
                HStack(spacing: 8) {
                    Button("Grant Access") {
                        appState.requestAccessibilityPermission()
                    }
                    .buttonStyle(.borderedProminent)

                    Button("Open Settings") {
                        appState.openAccessibilitySettings()
                    }

                    Button {
                        appState.refreshPermission()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .help("Check again")
                }
                .controlSize(.small)
            }
        }
        .card(fillHeight: true)
    }

    private var cleaningHistoryCard: some View {
        let stats = appState.cleaningStats
        let lastCleanedText: String = {
            guard let date = stats.lastCleanedDate else { return "Never" }
            let formatter = RelativeDateTimeFormatter()
            formatter.unitsStyle = .abbreviated
            return formatter.localizedString(for: date, relativeTo: Date())
        }()

        return HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Label("Cleaning History", systemImage: "chart.bar.fill")
                    .font(.headline)
                Text("Last cleaned: \(lastCleanedText)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            HStack(spacing: 24) {
                VStack(spacing: 2) {
                    Text("\(stats.totalCleanings)")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .monospacedDigit()
                    Text("Total")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                VStack(spacing: 2) {
                    Text("\(stats.currentStreak)w")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(stats.currentStreak > 0 ? Color.orange : Color.primary)
                    Text("Streak")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .card()
    }
}

// MARK: - Reusable pieces

extension View {
    /// Rounded "card" look used on the dashboard.
    func card(fillHeight: Bool = false) -> some View {
        let maxHeight: CGFloat? = fillHeight ? CGFloat.infinity : nil

        return self
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: maxHeight, alignment: .topLeading)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08))
            }
    }
}

/// A ring that expands and fades repeatedly while `active` is true.
struct PulsingRing: View {

    let color: Color
    let active: Bool

    @State private var animate = false

    var body: some View {
        Circle()
            .stroke(color.opacity(0.5), lineWidth: 3)
            .scaleEffect(animate ? 1.3 : 1.0)
            .opacity(active ? (animate ? 0 : 0.8) : 0)
            .animation(
                active ? .easeOut(duration: 1.6).repeatForever(autoreverses: false) : .default,
                value: animate
            )
            .onAppear {
                animate = active
            }
            .onChange(of: active) { _, newValue in
                animate = newValue
            }
    }
}

/// Circular countdown. `progress` goes from 1.0 down to 0.0.
struct CountdownRing: View {

    let progress: Double
    let timeText: String

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.secondary.opacity(0.2), lineWidth: 12)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(Color.orange, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.3), value: progress)

            VStack(spacing: 2) {
                Text(timeText)
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .animation(.default, value: timeText)

                Text("remaining")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

/// A small keyboard-key look for the shortcut display.
struct KeyCap: View {

    let label: String

    init(_ label: String) {
        self.label = label
    }

    var body: some View {
        Text(label)
            .font(.system(size: 20, weight: .semibold, design: .rounded))
            .frame(width: 46, height: 46)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
            )
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.15))
            }
            .shadow(color: Color.black.opacity(0.15), radius: 2, y: 2)
    }
}
