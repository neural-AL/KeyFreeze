//
//  ShortcutConfig.swift
//  KeyFreeze
//
//  Persisted global shortcut configuration and key-label helpers.
//

import Foundation
import AppKit
import CoreGraphics

struct ShortcutConfig: Codable, Equatable {

    var keyCode: UInt16
    var modifiersRawValue: UInt

    static let userDefaultsKey = "customShortcut"

    static let defaultShortcut = ShortcutConfig(
        keyCode: 40, // K
        modifiers: [.command, .shift]
    )

    init(keyCode: UInt16, modifiers: NSEvent.ModifierFlags) {
        self.keyCode = keyCode
        self.modifiersRawValue = modifiers.intersection(Self.relevantModifierFlags).rawValue
    }

    static let relevantModifierFlags: NSEvent.ModifierFlags = [
        .control, .option, .shift, .command
    ]

    var modifiers: NSEvent.ModifierFlags {
        NSEvent.ModifierFlags(rawValue: modifiersRawValue)
            .intersection(Self.relevantModifierFlags)
    }

    var cgEventFlags: CGEventFlags {
        var result: CGEventFlags = []
        if modifiers.contains(.control) { result.insert(.maskControl) }
        if modifiers.contains(.option) { result.insert(.maskAlternate) }
        if modifiers.contains(.shift) { result.insert(.maskShift) }
        if modifiers.contains(.command) { result.insert(.maskCommand) }
        return result
    }

    var displayTokens: [String] {
        var tokens: [String] = []
        if modifiers.contains(.control) { tokens.append("⌃") }
        if modifiers.contains(.option) { tokens.append("⌥") }
        if modifiers.contains(.shift) { tokens.append("⇧") }
        if modifiers.contains(.command) { tokens.append("⌘") }
        tokens.append(Self.label(for: keyCode))
        return tokens
    }

    var displayString: String {
        displayTokens.joined(separator: " ")
    }

    var compactDisplayString: String {
        displayTokens.joined()
    }

    static func load() -> ShortcutConfig {
        guard let data = UserDefaults.standard.data(forKey: userDefaultsKey),
              let decoded = try? JSONDecoder().decode(ShortcutConfig.self, from: data),
              !decoded.modifiers.isEmpty else {
            return .defaultShortcut
        }
        return decoded
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: Self.userDefaultsKey)
        }
    }

    static func label(for keyCode: UInt16) -> String {
        keyCodeLabels[keyCode] ?? "Key \(keyCode)"
    }

    private static let keyCodeLabels: [UInt16: String] = [
        0: "A", 1: "S", 2: "D", 3: "F", 4: "H", 5: "G", 6: "Z", 7: "X",
        8: "C", 9: "V", 11: "B", 12: "Q", 13: "W", 14: "E", 15: "R",
        16: "Y", 17: "T", 18: "1", 19: "2", 20: "3", 21: "4", 22: "6",
        23: "5", 24: "=", 25: "9", 26: "7", 27: "-", 28: "8", 29: "0",
        30: "]", 31: "O", 32: "U", 33: "[", 34: "I", 35: "P", 36: "↩",
        37: "L", 38: "J", 39: "'", 40: "K", 41: ";", 42: "\\", 43: ",",
        44: "/", 45: "N", 46: "M", 47: ".", 48: "⇥", 49: "Space", 50: "`",
        51: "⌫", 53: "⎋",
        96: "F5", 97: "F6", 98: "F7", 99: "F3", 100: "F8", 101: "F9",
        103: "F11", 109: "F10", 111: "F12", 118: "F4", 120: "F2", 122: "F1",
        123: "←", 124: "→", 125: "↓", 126: "↑"
    ]
}
