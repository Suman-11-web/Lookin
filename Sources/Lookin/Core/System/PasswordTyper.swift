import Foundation
import ApplicationServices
import CoreGraphics

/// Handles Accessibility permission checks and secure keystroke injection on the lock screen.
public enum PasswordTyper {
    public static func isAccessibilityGranted() -> Bool {
        AXIsProcessTrusted()
    }

    public static func requestAccessibilityPrompt() {
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    /// Types the given password and submits Return via CGEvent.
    /// Caller MUST verify all 5 security gates (authorized session, locked screen, trusted place,
    /// face match, and liveness pass) before invoking this method.
    public static func typePasswordAndSubmit(_ password: String) -> Bool {
        guard isAccessibilityGranted(), !password.isEmpty else {
            return false
        }
        guard let source = CGEventSource(stateID: .hidSystemState) else {
            return false
        }

        // First clear any stale partial text with Escape
        postKey(virtualKey: 53, source: source)
        usleep(35_000)

        for scalar in password.utf16 {
            var char = scalar
            guard let keyDown = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: true),
                  let keyUp = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: false) else {
                continue
            }
            keyDown.keyboardSetUnicodeString(stringLength: 1, unicodeString: &char)
            keyUp.keyboardSetUnicodeString(stringLength: 1, unicodeString: &char)
            keyDown.post(tap: .cghidEventTap)
            keyUp.post(tap: .cghidEventTap)
            usleep(12_000)
        }

        usleep(30_000)
        // Press Return (keyCode 36)
        postKey(virtualKey: 36, source: source)
        return true
    }

    private static func postKey(virtualKey: CGKeyCode, source: CGEventSource) {
        if let down = CGEvent(keyboardEventSource: source, virtualKey: virtualKey, keyDown: true),
           let up = CGEvent(keyboardEventSource: source, virtualKey: virtualKey, keyDown: false) {
            down.post(tap: .cghidEventTap)
            up.post(tap: .cghidEventTap)
        }
    }
}
