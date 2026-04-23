import ApplicationServices
import AppKit
import Foundation

protocol PermissionServiceProtocol {
    func currentState() -> PermissionState
    func requestAccessIfNeeded()
    func openAccessibilitySettings()
}

struct PermissionService: PermissionServiceProtocol {
    func currentState() -> PermissionState {
        AXIsProcessTrusted() ? .granted : .missing
    }

    func requestAccessIfNeeded() {
        let options = [kAXTrustedCheckOptionPrompt.takeRetainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    func openAccessibilitySettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") else {
            return
        }
        NSWorkspace.shared.open(url)
    }
}
