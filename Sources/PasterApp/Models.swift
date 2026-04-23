import Carbon
import Foundation

struct Snippet: Identifiable, Codable, Equatable {
    let id: UUID
    var title: String
    var content: String
    var shortcut: Shortcut
    var isEnabled: Bool

    static let samples: [Snippet] = [
        Snippet(
            id: UUID(),
            title: "Greeting",
            content: "Hello! Thanks for your message.",
            shortcut: .defaultCommandShift1,
            isEnabled: true
        ),
        Snippet(
            id: UUID(),
            title: "Address",
            content: "123 Orchard Road, Singapore 238888",
            shortcut: Shortcut(key: .digit2, modifiers: [.command, .shift]),
            isEnabled: false
        ),
    ]

    private enum CodingKeys: String, CodingKey {
        case id
        case title
        case content
        case shortcut
        case isEnabled
    }

    init(id: UUID, title: String, content: String, shortcut: Shortcut, isEnabled: Bool) {
        self.id = id
        self.title = title
        self.content = content
        self.shortcut = shortcut
        self.isEnabled = isEnabled
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        content = try container.decode(String.self, forKey: .content)
        isEnabled = try container.decode(Bool.self, forKey: .isEnabled)

        if let decodedShortcut = try? container.decode(Shortcut.self, forKey: .shortcut) {
            shortcut = decodedShortcut
        } else {
            let legacyShortcut = try container.decode(LegacyShortcutKey.self, forKey: .shortcut)
            shortcut = legacyShortcut.migratedShortcut
        }
    }
}

struct SnippetDraft: Equatable {
    var title: String = ""
    var content: String = ""
    var shortcut: Shortcut = .defaultCommandShift1
    var isEnabled: Bool = true

    init() {}

    init(snippet: Snippet) {
        title = snippet.title
        content = snippet.content
        shortcut = Shortcut(key: snippet.shortcut.key.isDigit ? snippet.shortcut.key : .digit1, modifiers: [])
        isEnabled = snippet.isEnabled
    }

    func normalized(existingID: UUID?) -> Snippet {
        let normalizedKey = shortcut.key.isDigit ? shortcut.key : .digit1
        return Snippet(
            id: existingID ?? UUID(),
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            content: content.trimmingCharacters(in: .whitespacesAndNewlines),
            shortcut: Shortcut(key: normalizedKey, modifiers: []),
            isEnabled: isEnabled
        )
    }
}

struct Shortcut: Codable, Equatable, Hashable {
    var key: ShortcutKey
    var modifiers: Set<ShortcutModifier>

    static let defaultCommandShift1 = Shortcut(key: .digit1, modifiers: [])

    var displayName: String {
        "` + \(key.displayName)"
    }

    var carbonKeyCode: UInt32 {
        key.carbonKeyCode
    }

    var carbonModifiers: UInt32 {
        modifiers.reduce(0) { partial, modifier in
            partial | modifier.carbonFlag
        }
    }
}

enum ShortcutModifier: String, CaseIterable, Codable, Identifiable, Hashable {
    case command
    case shift
    case option
    case control

    var id: String { rawValue }

    var orderIndex: Int {
        switch self {
        case .command: 0
        case .shift: 1
        case .option: 2
        case .control: 3
        }
    }

    var displayName: String {
        switch self {
        case .command: "Cmd"
        case .shift: "Shift"
        case .option: "Option"
        case .control: "Ctrl"
        }
    }

    var carbonFlag: UInt32 {
        switch self {
        case .command: UInt32(cmdKey)
        case .shift: UInt32(shiftKey)
        case .option: UInt32(optionKey)
        case .control: UInt32(controlKey)
        }
    }
}

enum ShortcutKey: String, CaseIterable, Codable, Identifiable {
    case grave
    case digit1
    case digit2
    case digit3
    case digit4
    case digit5
    case digit6
    case digit7
    case digit8
    case digit9
    case digit0

    var id: String { rawValue }

    static let digitCases: [ShortcutKey] = [
        .digit1, .digit2, .digit3, .digit4, .digit5,
        .digit6, .digit7, .digit8, .digit9, .digit0,
    ]

    var displayName: String {
        switch self {
        case .grave: "` (~)"
        case .digit1: "1"
        case .digit2: "2"
        case .digit3: "3"
        case .digit4: "4"
        case .digit5: "5"
        case .digit6: "6"
        case .digit7: "7"
        case .digit8: "8"
        case .digit9: "9"
        case .digit0: "0"
        }
    }

    var carbonKeyCode: UInt32 {
        switch self {
        case .grave: UInt32(kVK_ANSI_Grave)
        case .digit1: UInt32(kVK_ANSI_1)
        case .digit2: UInt32(kVK_ANSI_2)
        case .digit3: UInt32(kVK_ANSI_3)
        case .digit4: UInt32(kVK_ANSI_4)
        case .digit5: UInt32(kVK_ANSI_5)
        case .digit6: UInt32(kVK_ANSI_6)
        case .digit7: UInt32(kVK_ANSI_7)
        case .digit8: UInt32(kVK_ANSI_8)
        case .digit9: UInt32(kVK_ANSI_9)
        case .digit0: UInt32(kVK_ANSI_0)
        }
    }

    var isDigit: Bool {
        Self.digitCases.contains(self)
    }
}

enum PermissionState: Equatable {
    case granted
    case missing
}

private enum LegacyShortcutKey: String, Codable {
    case digit1
    case digit2
    case digit3
    case digit4
    case digit5
    case digit6
    case digit7
    case digit8
    case digit9
    case digit0

    var migratedShortcut: Shortcut {
        let key: ShortcutKey
        switch self {
        case .digit1: key = .digit1
        case .digit2: key = .digit2
        case .digit3: key = .digit3
        case .digit4: key = .digit4
        case .digit5: key = .digit5
        case .digit6: key = .digit6
        case .digit7: key = .digit7
        case .digit8: key = .digit8
        case .digit9: key = .digit9
        case .digit0: key = .digit0
        }
        return Shortcut(key: key, modifiers: [.command, .shift])
    }
}
