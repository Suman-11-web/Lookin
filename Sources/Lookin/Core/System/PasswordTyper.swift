import Foundation
import AppKit
import ApplicationServices
import CoreGraphics
import IOKit.pwr_mgt

/// Handles Accessibility permission checks and multi-strategy password injection on the macOS Lock Screen.
public enum PasswordTyper {
    public static func isAccessibilityGranted() -> Bool {
        AXIsProcessTrusted()
    }

    @MainActor
    public static func requestAccessibilityPrompt() {
        let promptKey = "AXTrustedCheckOptionPrompt" as CFString
        let options = [promptKey: kCFBooleanTrue!] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)

        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    /// Strategy 1 (Primary): Clean nil-source Unicode CGEvent injection to .cghidEventTap.
    /// Avoids modifier flag bugs and works across all keyboard layouts.
    public static func typePasswordUnicodeHID(_ password: String) -> Bool {
        guard isAccessibilityGranted(), !password.isEmpty else { return false }

        var assertionID: IOPMAssertionID = 0
        IOPMAssertionDeclareUserActivity("Lookin Face Unlock" as CFString, kIOPMUserActiveLocal, &assertionID)
        defer { if assertionID != 0 { IOPMAssertionRelease(assertionID) } }

        // Gently wake mouse/UI so lock screen password box is ready
        if let move = CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: CGPoint(x: 500, y: 500), mouseButton: .left) {
            move.post(tap: .cghidEventTap)
        }
        usleep(120_000)

        for scalar in password.utf16 {
            var ch = scalar
            guard let down = CGEvent(keyboardEventSource: nil, virtualKey: 0, keyDown: true),
                  let up = CGEvent(keyboardEventSource: nil, virtualKey: 0, keyDown: false) else {
                continue
            }
            down.flags = []
            up.flags = []
            down.keyboardSetUnicodeString(stringLength: 1, unicodeString: &ch)
            up.keyboardSetUnicodeString(stringLength: 1, unicodeString: &ch)
            down.post(tap: .cghidEventTap)
            usleep(12_000)
            up.post(tap: .cghidEventTap)
            usleep(20_000)
        }

        usleep(120_000)
        // Return key (keyCode 36)
        if let retDown = CGEvent(keyboardEventSource: nil, virtualKey: 36, keyDown: true),
           let retUp = CGEvent(keyboardEventSource: nil, virtualKey: 36, keyDown: false) {
            retDown.flags = []
            retUp.flags = []
            retDown.post(tap: .cghidEventTap)
            usleep(15_000)
            retUp.post(tap: .cghidEventTap)
        }
        return true
    }

    /// Strategy 2 (Fallback): Direct postToPid(loginwindow) with hardware virtual keycodes.
    public static func typePasswordDirectToLoginWindow(_ password: String) -> Bool {
        guard isAccessibilityGranted(), !password.isEmpty else { return false }
        guard let loginPID = findLoginWindowPID() else { return false }

        // Clear any partial input with BackSpace x 32
        for _ in 0..<32 {
            if let d = CGEvent(keyboardEventSource: nil, virtualKey: 51, keyDown: true),
               let u = CGEvent(keyboardEventSource: nil, virtualKey: 51, keyDown: false) {
                d.postToPid(loginPID)
                u.postToPid(loginPID)
            }
        }
        usleep(80_000)

        for scalar in password.utf16 {
            var ch = scalar
            guard let down = CGEvent(keyboardEventSource: nil, virtualKey: 0, keyDown: true),
                  let up = CGEvent(keyboardEventSource: nil, virtualKey: 0, keyDown: false) else {
                continue
            }
            down.flags = []
            up.flags = []
            down.keyboardSetUnicodeString(stringLength: 1, unicodeString: &ch)
            up.keyboardSetUnicodeString(stringLength: 1, unicodeString: &ch)
            down.postToPid(loginPID)
            usleep(12_000)
            up.postToPid(loginPID)
            usleep(20_000)
        }

        usleep(120_000)
        if let retDown = CGEvent(keyboardEventSource: nil, virtualKey: 36, keyDown: true),
           let retUp = CGEvent(keyboardEventSource: nil, virtualKey: 36, keyDown: false) {
            retDown.postToPid(loginPID)
            usleep(15_000)
            retUp.postToPid(loginPID)
        }
        return true
    }

    public static func findLoginWindowPID() -> pid_t? {
        for app in NSWorkspace.shared.runningApplications {
            if app.bundleIdentifier == "com.apple.loginwindow" || app.localizedName == "loginwindow" {
                return app.processIdentifier
            }
        }
        return nil
    }
}
