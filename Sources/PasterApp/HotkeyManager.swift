import AppKit
import Carbon
import Foundation

protocol HotkeyManaging {
    func register(snippets: [Snippet], handler: @escaping (Snippet) -> Void) throws
}

enum HotkeyError: Error {
    case monitorInstallFailed
}

final class HotkeyManager: HotkeyManaging {
    private var snippetsByKeyCode: [UInt32: Snippet] = [:]
    private var callback: ((Snippet) -> Void)?

    private var globalMonitor: Any?
    private var localMonitor: Any?

    private var prefixActivatedTime: CFAbsoluteTime = 0
    private let prefixTimeoutSeconds: CFTimeInterval = 1.0

    func register(snippets: [Snippet], handler: @escaping (Snippet) -> Void) throws {
        callback = handler
        snippetsByKeyCode = snippets.reduce(into: [:]) { partial, snippet in
            partial[snippet.shortcut.key.carbonKeyCode] = snippet
        }

        try installMonitorsIfNeeded()
    }

    private func installMonitorsIfNeeded() throws {
        if globalMonitor == nil {
            globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
                self?.handle(event: event)
            }
        }

        if localMonitor == nil {
            localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                self?.handle(event: event)
                return event
            }
        }

        guard globalMonitor != nil, localMonitor != nil else {
            throw HotkeyError.monitorInstallFailed
        }
    }

    private func handle(event: NSEvent) {
        let keyCode = UInt32(event.keyCode)
        guard !event.isARepeat else { return }

        if keyCode == UInt32(kVK_ANSI_Grave) {
            prefixActivatedTime = CFAbsoluteTimeGetCurrent()
            return
        }

        let prefixFresh = CFAbsoluteTimeGetCurrent() - prefixActivatedTime <= prefixTimeoutSeconds
        guard prefixFresh else { return }

        guard let snippet = snippetsByKeyCode[keyCode] else { return }

        prefixActivatedTime = 0
        callback?(snippet)
    }
}
