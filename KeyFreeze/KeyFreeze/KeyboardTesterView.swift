//
//  KeyboardTesterView.swift
//  KeyFreeze
//
//  Interactive on-screen keyboard tester using local NSEvent monitoring
//  (requires no Accessibility permission).
//

import SwiftUI
import AppKit

private struct TesterKey: Identifiable {
    let code: UInt16
    let label: String
    var width: CGFloat = 1.0

    var id: UInt16 { code }
}

struct KeyboardTesterView: View {

    @EnvironmentObject private var appState: AppState
    @State private var pressedKeys: Set<UInt16> = []
    @State private var testedKeys: Set<UInt16> = []
    @State private var eventMonitor: Any?

    private let rows: [[TesterKey]] = [
        [
            TesterKey(code: 53, label: "esc", width: 1.2),
            TesterKey(code: 122, label: "F1"), TesterKey(code: 120, label: "F2"),
            TesterKey(code: 99, label: "F3"), TesterKey(code: 118, label: "F4"),
            TesterKey(code: 96, label: "F5"), TesterKey(code: 97, label: "F6"),
            TesterKey(code: 98, label: "F7"), TesterKey(code: 100, label: "F8"),
            TesterKey(code: 101, label: "F9"), TesterKey(code: 109, label: "F10"),
            TesterKey(code: 103, label: "F11"), TesterKey(code: 111, label: "F12")
        ],
        [
            TesterKey(code: 50, label: "`"), TesterKey(code: 18, label: "1"),
            TesterKey(code: 19, label: "2"), TesterKey(code: 20, label: "3"),
            TesterKey(code: 21, label: "4"), TesterKey(code: 23, label: "5"),
            TesterKey(code: 22, label: "6"), TesterKey(code: 26, label: "7"),
            TesterKey(code: 28, label: "8"), TesterKey(code: 25, label: "9"),
            TesterKey(code: 29, label: "0"), TesterKey(code: 27, label: "-"),
            TesterKey(code: 24, label: "="), TesterKey(code: 51, label: "⌫", width: 1.6)
        ],
        [
            TesterKey(code: 48, label: "⇥", width: 1.5),
            TesterKey(code: 12, label: "Q"), TesterKey(code: 13, label: "W"),
            TesterKey(code: 14, label: "E"), TesterKey(code: 15, label: "R"),
            TesterKey(code: 17, label: "T"), TesterKey(code: 16, label: "Y"),
            TesterKey(code: 32, label: "U"), TesterKey(code: 34, label: "I"),
            TesterKey(code: 31, label: "O"), TesterKey(code: 35, label: "P"),
            TesterKey(code: 33, label: "["), TesterKey(code: 30, label: "]"),
            TesterKey(code: 42, label: "\\", width: 1.1)
        ],
        [
            TesterKey(code: 57, label: "⇪", width: 1.7),
            TesterKey(code: 0, label: "A"), TesterKey(code: 1, label: "S"),
            TesterKey(code: 2, label: "D"), TesterKey(code: 3, label: "F"),
            TesterKey(code: 5, label: "G"), TesterKey(code: 4, label: "H"),
            TesterKey(code: 38, label: "J"), TesterKey(code: 40, label: "K"),
            TesterKey(code: 37, label: "L"), TesterKey(code: 41, label: ";"),
            TesterKey(code: 39, label: "'"), TesterKey(code: 36, label: "↩", width: 1.7)
        ],
        [
            TesterKey(code: 56, label: "⇧", width: 2.2),
            TesterKey(code: 6, label: "Z"), TesterKey(code: 7, label: "X"),
            TesterKey(code: 8, label: "C"), TesterKey(code: 9, label: "V"),
            TesterKey(code: 11, label: "B"), TesterKey(code: 45, label: "N"),
            TesterKey(code: 46, label: "M"), TesterKey(code: 43, label: ","),
            TesterKey(code: 47, label: "."), TesterKey(code: 44, label: "/"),
            TesterKey(code: 60, label: "⇧", width: 2.2)
        ],
        [
            TesterKey(code: 59, label: "⌃", width: 1.2),
            TesterKey(code: 58, label: "⌥", width: 1.2),
            TesterKey(code: 55, label: "⌘", width: 1.4),
            TesterKey(code: 49, label: "Space", width: 5.0),
            TesterKey(code: 54, label: "⌘", width: 1.4),
            TesterKey(code: 61, label: "⌥", width: 1.2),
            TesterKey(code: 123, label: "←"),
            TesterKey(code: 126, label: "↑"),
            TesterKey(code: 125, label: "↓"),
            TesterKey(code: 124, label: "→")
        ]
    ]

    private var totalKeyCount: Int {
        rows.reduce(0) { $0 + $1.count }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                if appState.isLocked {
                    HStack(spacing: 10) {
                        Image(systemName: "lock.fill")
                            .foregroundStyle(.orange)
                        Text("Your keyboard is currently locked. Unlock it to test key presses.")
                            .font(.callout)
                        Spacer(minLength: 0)
                    }
                    .padding(14)
                    .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }

                VStack(spacing: 16) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Press any key to test")
                                .font(.headline)
                            Text("\(testedKeys.count) of \(totalKeyCount) keys tested")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }

                        Spacer()

                        Button("Reset") {
                            testedKeys.removeAll()
                            pressedKeys.removeAll()
                        }
                        .disabled(testedKeys.isEmpty && pressedKeys.isEmpty)
                    }

                    VStack(spacing: 6) {
                        ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                            HStack(spacing: 6) {
                                ForEach(row) { key in
                                    keyCapView(key)
                                }
                            }
                        }
                    }
                }
                .card()
            }
            .padding(28)
            .frame(maxWidth: 820)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Keyboard Tester")
        .onAppear {
            startMonitoring()
        }
        .onDisappear {
            stopMonitoring()
        }
    }

    private func keyCapView(_ key: TesterKey) -> some View {
        let isPressed = pressedKeys.contains(key.code)
        let isTested = testedKeys.contains(key.code)

        let bgColor: Color = {
            if isPressed { return Color.accentColor }
            if isTested { return Color.green.opacity(0.22) }
            return Color(nsColor: .controlBackgroundColor)
        }()

        let borderColor: Color = {
            if isPressed { return Color.accentColor }
            if isTested { return Color.green.opacity(0.6) }
            return Color.primary.opacity(0.14)
        }()

        return Text(key.label)
            .font(.system(size: key.label.count > 2 ? 11 : 13, weight: .semibold, design: .rounded))
            .foregroundStyle(isPressed ? Color.white : Color.primary)
            .frame(maxWidth: .infinity)
            .frame(height: 40)
            .layoutPriority(Double(key.width))
            .background(bgColor, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: isPressed ? 1.5 : 1)
            }
            .scaleEffect(isPressed ? 0.95 : 1.0)
            .animation(.easeOut(duration: 0.08), value: isPressed)
    }

    private func startMonitoring() {
        guard eventMonitor == nil else { return }
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp, .flagsChanged]) { event in
            switch event.type {
            case .keyDown:
                pressedKeys.insert(event.keyCode)
                testedKeys.insert(event.keyCode)
                return nil
            case .keyUp:
                pressedKeys.remove(event.keyCode)
                return nil
            case .flagsChanged:
                handleFlagsChanged(event)
                return event
            default:
                return event
            }
        }
    }

    private func stopMonitoring() {
        if let eventMonitor {
            NSEvent.removeMonitor(eventMonitor)
            self.eventMonitor = nil
        }
        pressedKeys.removeAll()
    }

    private func handleFlagsChanged(_ event: NSEvent) {
        let code = event.keyCode
        let flags = event.modifierFlags
        let isDown: Bool
        switch code {
        case 56, 60: isDown = flags.contains(.shift)
        case 55, 54: isDown = flags.contains(.command)
        case 58, 61: isDown = flags.contains(.option)
        case 59: isDown = flags.contains(.control)
        case 57: isDown = flags.contains(.capsLock)
        default: return
        }

        if isDown {
            pressedKeys.insert(code)
            testedKeys.insert(code)
        } else {
            pressedKeys.remove(code)
        }
    }
}
