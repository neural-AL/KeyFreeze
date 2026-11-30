#if os(macOS)

import Foundation
import AppKit
import CoreGraphics
import Combine
import ApplicationServices

final class KeyboardLockManager: ObservableObject {

    @Published private(set) var isLocked = false
    @Published private(set) var isMonitoring = false
    @Published private(set) var statusMessage = "Not started"

    /// Called every time the lock state changes (button OR keyboard shortcut).
    var onLockChange: ((Bool) -> Void)?
    /// Called with 0.0...1.0 while the unlock shortcut is being held.
    var onHoldProgress: ((Double) -> Void)?

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?

    private var shortcutKeyCode: CGKeyCode = 40
    private var shortcutModifiers: CGEventFlags = [.maskCommand, .maskShift]
    var holdToUnlockDuration: TimeInterval = 1.5
    var blockPointerEvents = false
    var isPausedForRecording = false

    private var holdTimer: DispatchSourceTimer?
    private var holdStartDate: Date?
    private var isHoldingUnlockShortcut = false

    func updateShortcut(keyCode: CGKeyCode, modifiers: CGEventFlags) {
        shortcutKeyCode = keyCode
        shortcutModifiers = modifiers
    }

    // MARK: - Start Keyboard Monitoring

    func start() {

        guard eventTap == nil else {
            return
        }

        // Request Accessibility permission.
        let options = [
            kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true
        ] as CFDictionary

        guard AXIsProcessTrustedWithOptions(options) else {

            statusMessage = "Accessibility permission required"

            print("KeyFreeze: Accessibility permission is required.")

            return
        }

        // Listen for keyboard events (including modifier changes) and pointer events (for Screen Cleaning Mode).
        let keyboardMask =
            (CGEventMask(1) << CGEventType.keyDown.rawValue) |
            (CGEventMask(1) << CGEventType.keyUp.rawValue) |
            (CGEventMask(1) << CGEventType.flagsChanged.rawValue)
        let pointerMask =
            (CGEventMask(1) << CGEventType.leftMouseDown.rawValue) |
            (CGEventMask(1) << CGEventType.leftMouseUp.rawValue) |
            (CGEventMask(1) << CGEventType.rightMouseDown.rawValue) |
            (CGEventMask(1) << CGEventType.rightMouseUp.rawValue) |
            (CGEventMask(1) << CGEventType.otherMouseDown.rawValue) |
            (CGEventMask(1) << CGEventType.otherMouseUp.rawValue) |
            (CGEventMask(1) << CGEventType.mouseMoved.rawValue) |
            (CGEventMask(1) << CGEventType.leftMouseDragged.rawValue) |
            (CGEventMask(1) << CGEventType.rightMouseDragged.rawValue) |
            (CGEventMask(1) << CGEventType.scrollWheel.rawValue)
        let eventMask = keyboardMask | pointerMask

        let userInfo = UnsafeMutableRawPointer(
            Unmanaged.passUnretained(self).toOpaque()
        )

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: eventMask,
            callback: { proxy, type, event, refcon in

                guard let refcon else {
                    return Unmanaged.passUnretained(event)
                }

                let manager = Unmanaged<KeyboardLockManager>
                    .fromOpaque(refcon)
                    .takeUnretainedValue()

                return manager.handleEvent(
                    proxy: proxy,
                    type: type,
                    event: event
                )
            },
            userInfo: userInfo
        ) else {

            statusMessage = "Could not create keyboard event tap"

            print("KeyFreeze: Could not create keyboard event tap.")

            return
        }

        eventTap = tap

        guard let source = CFMachPortCreateRunLoopSource(
            kCFAllocatorDefault,
            tap,
            0
        ) else {

            eventTap = nil

            statusMessage = "Could not create run loop source"

            print("KeyFreeze: Could not create run loop source.")

            return
        }

        runLoopSource = source

        CFRunLoopAddSource(
            CFRunLoopGetMain(),
            source,
            .commonModes
        )

        CGEvent.tapEnable(
            tap: tap,
            enable: true
        )

        isMonitoring = true
        statusMessage = "Keyboard monitor active"

        print("KeyFreeze: Keyboard event monitor started.")
    }

    // MARK: - Stop Keyboard Monitoring

    func stop() {

        // Always unlock before stopping.
        setLocked(false)

        if let eventTap {

            CGEvent.tapEnable(
                tap: eventTap,
                enable: false
            )

            self.eventTap = nil
        }

        if let runLoopSource {

            CFRunLoopRemoveSource(
                CFRunLoopGetMain(),
                runLoopSource,
                .commonModes
            )

            self.runLoopSource = nil
        }

        isMonitoring = false
        statusMessage = "Keyboard monitor stopped"

        print("KeyFreeze: Keyboard event monitor stopped.")
    }

    // MARK: - Lock and Unlock

    func lock() {

        guard isMonitoring else {

            statusMessage = "Keyboard monitor is not active"

            print("KeyFreeze: Cannot lock. Monitor is not active.")

            return
        }

        setLocked(true)
    }

    func unlock() {
        setLocked(false)
    }

    func toggleLock() {

        if isLocked {
            unlock()
        } else {
            lock()
        }
    }

    private func setLocked(_ locked: Bool) {

        guard isLocked != locked else {
            return
        }

        if !locked {
            blockPointerEvents = false
            cancelHoldToUnlock()
        }

        isLocked = locked

        statusMessage = locked
            ? "Keyboard Locked"
            : "Keyboard Unlocked"

        print(
            "KeyFreeze:",
            locked ? "Keyboard LOCKED" : "Keyboard UNLOCKED"
        )

        onLockChange?(locked)
    }

    private func startHoldToUnlock() {
        cancelHoldToUnlock()
        isHoldingUnlockShortcut = true
        holdStartDate = Date()

        let timer = DispatchSource.makeTimerSource(queue: .main)
        timer.schedule(deadline: .now(), repeating: .milliseconds(30))
        timer.setEventHandler { [weak self] in
            guard let self, self.isHoldingUnlockShortcut, let start = self.holdStartDate else { return }
            let elapsed = Date().timeIntervalSince(start)
            let duration = max(self.holdToUnlockDuration, 0.1)
            let progress = min(elapsed / duration, 1.0)
            self.onHoldProgress?(progress)

            if progress >= 1.0 {
                self.cancelHoldToUnlock()
                self.unlock()
            }
        }
        holdTimer = timer
        timer.resume()
    }

    private func cancelHoldToUnlock() {
        holdTimer?.cancel()
        holdTimer = nil
        holdStartDate = nil
        if isHoldingUnlockShortcut {
            isHoldingUnlockShortcut = false
            DispatchQueue.main.async {
                self.onHoldProgress?(0)
            }
        }
    }

    // MARK: - Keyboard Event Handler

    private func handleEvent(
        proxy: CGEventTapProxy,
        type: CGEventType,
        event: CGEvent
    ) -> Unmanaged<CGEvent>? {

        // Re-enable the tap if macOS disables it.
        if type == .tapDisabledByTimeout ||
           type == .tapDisabledByUserInput {

            if let eventTap {

                CGEvent.tapEnable(
                    tap: eventTap,
                    enable: true
                )
            }

            return Unmanaged.passUnretained(event)
        }

        guard type == .keyDown || type == .keyUp || type == .flagsChanged else {
            if isLocked && blockPointerEvents {
                return nil
            }
            return Unmanaged.passUnretained(event)
        }

        let flags = event.flags
        let relevantMask: CGEventFlags = [
            .maskCommand, .maskShift, .maskAlternate, .maskControl
        ]
        let pressedModifiers = flags.intersection(relevantMask)

        if type == .flagsChanged {
            if isHoldingUnlockShortcut && pressedModifiers != shortcutModifiers {
                cancelHoldToUnlock()
            }
            return Unmanaged.passUnretained(event)
        }

        let keyCode = CGKeyCode(
            event.getIntegerValueField(
                .keyboardEventKeycode
            )
        )

        let isOurShortcut =
            !isPausedForRecording &&
            keyCode == shortcutKeyCode &&
            pressedModifiers == shortcutModifiers

        // Configured emergency unlock shortcut (default: Command + Shift + K)
        // This is checked BEFORE the lock check, so it always works,
        // even while the keyboard is locked. It is the emergency unlock.
        if isOurShortcut {
            let isRepeat = event.getIntegerValueField(.keyboardEventAutorepeat) != 0

            if isLocked && holdToUnlockDuration > 0 {
                if type == .keyDown && !isRepeat && !isHoldingUnlockShortcut {
                    DispatchQueue.main.async {
                        self.startHoldToUnlock()
                    }
                } else if type == .keyUp {
                    DispatchQueue.main.async {
                        self.cancelHoldToUnlock()
                    }
                }
            } else if type == .keyDown && !isRepeat {
                DispatchQueue.main.async {
                    self.toggleLock()
                }
            }

            // Block the shortcut itself.
            return nil
        }

        // Block keyboard input while locked.
        if isLocked {
            return nil
        }

        // Allow keyboard input while unlocked.
        return Unmanaged.passUnretained(event)
    }

    deinit {
        stop()
    }
}

#endif
