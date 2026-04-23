import AppKit
import ApplicationServices
import Carbon
import Foundation

protocol PasteServiceProtocol {
    func insert(_ text: String, triggerCharactersToDelete: Int) throws
}

enum PasteError: LocalizedError {
    case cannotAccessPasteboard
    case cannotCreateEvent
    case insertionFailed

    var errorDescription: String? {
        switch self {
        case .cannotAccessPasteboard:
            "Paster could not access the clipboard."
        case .cannotCreateEvent:
            "Paster could not generate the keyboard event needed to insert text."
        case .insertionFailed:
            "Paster could not insert the snippet into the current app."
        }
    }
}

struct PasteService: PasteServiceProtocol {
    func insert(_ text: String, triggerCharactersToDelete: Int = 0) throws {
        if triggerCharactersToDelete > 0 {
            try deletePreviousCharacters(triggerCharactersToDelete)
        }

        do {
            try pasteViaClipboard(text)
        } catch {
            try typeText(text)
        }
    }

    private func pasteViaClipboard(_ text: String) throws {
        let pasteboard = NSPasteboard.general
        let previousContents = pasteboard.pasteboardItems?.map { item in
            item.types.compactMap { type -> NSPasteboardItem? in
                guard let data = item.data(forType: type) else { return nil }
                let copy = NSPasteboardItem()
                copy.setData(data, forType: type)
                return copy
            }
        }

        pasteboard.clearContents()
        guard pasteboard.setString(text, forType: .string) else {
            throw PasteError.cannotAccessPasteboard
        }

        try sendPasteShortcut()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            pasteboard.clearContents()
            if let previousContents {
                previousContents.flatMap { $0 }.forEach { pasteboard.writeObjects([$0]) }
            }
        }
    }

    private func sendPasteShortcut() throws {
        guard
            let source = CGEventSource(stateID: .combinedSessionState),
            let keyDown = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: true),
            let keyUp = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: false)
        else {
            throw PasteError.cannotCreateEvent
        }

        keyDown.flags = .maskCommand
        keyUp.flags = .maskCommand
        keyDown.post(tap: .cghidEventTap)
        keyUp.post(tap: .cghidEventTap)
    }

    private func typeText(_ text: String) throws {
        guard let source = CGEventSource(stateID: .combinedSessionState) else {
            throw PasteError.cannotCreateEvent
        }

        for scalar in text.unicodeScalars {
            guard
                let keyDown = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: true),
                let keyUp = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: false)
            else {
                throw PasteError.cannotCreateEvent
            }

            let value = UniChar(scalar.value)
            var mutableValue = value
            keyDown.keyboardSetUnicodeString(stringLength: 1, unicodeString: &mutableValue)
            keyUp.keyboardSetUnicodeString(stringLength: 1, unicodeString: &mutableValue)
            keyDown.post(tap: .cghidEventTap)
            keyUp.post(tap: .cghidEventTap)
        }
    }

    private func deletePreviousCharacters(_ count: Int) throws {
        guard count > 0 else { return }
        guard let source = CGEventSource(stateID: .combinedSessionState) else {
            throw PasteError.cannotCreateEvent
        }

        for _ in 0..<count {
            guard
                let keyDown = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_Delete), keyDown: true),
                let keyUp = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_Delete), keyDown: false)
            else {
                throw PasteError.cannotCreateEvent
            }

            keyDown.post(tap: .cghidEventTap)
            keyUp.post(tap: .cghidEventTap)
        }
    }
}
