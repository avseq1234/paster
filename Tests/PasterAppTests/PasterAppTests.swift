import Testing
@testable import PasterApp

struct PasterAppTests {
    @Test func snippetDraftNormalizesWhitespace() {
        let draft = SnippetDraft(
            title: "  Hello  ",
            content: "  World  ",
            shortcut: Shortcut(key: .digit3, modifiers: [.command, .shift]),
            isEnabled: true
        )

        let snippet = draft.normalized(existingID: nil)

        #expect(snippet.title == "Hello")
        #expect(snippet.content == "World")
        #expect(snippet.shortcut == Shortcut(key: .digit3, modifiers: [.command, .shift]))
    }

    @Test func userDefaultsStoreRoundTripsSnippets() throws {
        let defaults = UserDefaults(suiteName: #function)!
        defaults.removePersistentDomain(forName: #function)
        let store = UserDefaultsSnippetStore(defaults: defaults)
        let snippets = [
            Snippet(id: UUID(), title: "A", content: "Alpha", shortcut: Shortcut(key: .digit1, modifiers: [.command]), isEnabled: true),
            Snippet(id: UUID(), title: "B", content: "Beta", shortcut: Shortcut(key: .digit2, modifiers: [.option, .shift]), isEnabled: false),
        ]

        try store.saveSnippets(snippets)
        let loaded = try store.loadSnippets()

        #expect(loaded == snippets)
    }
}
