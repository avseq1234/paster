import Combine
import Foundation

@MainActor
final class AppModel: ObservableObject {
    @Published private(set) var snippets: [Snippet] = []
    @Published var permissionState: PermissionState
    @Published var lastErrorMessage: String?
    @Published var lastSuccessMessage: String?

    private let store: SnippetStore
    private let pasteService: PasteServiceProtocol
    private let hotkeyManager: HotkeyManaging
    private let permissionService: PermissionServiceProtocol

    init(
        store: SnippetStore = UserDefaultsSnippetStore(),
        pasteService: PasteServiceProtocol = PasteService(),
        hotkeyManager: HotkeyManaging = HotkeyManager(),
        permissionService: PermissionServiceProtocol = PermissionService()
    ) {
        self.store = store
        self.pasteService = pasteService
        self.hotkeyManager = hotkeyManager
        self.permissionService = permissionService
        self.permissionState = permissionService.currentState()

        loadSnippets()
        configureHotkeys()
        refreshPermissionState()
    }

    func loadSnippets() {
        do {
            snippets = try store.loadSnippets()
                .map { snippet in
                    var normalizedSnippet = snippet
                    if !normalizedSnippet.shortcut.key.isDigit {
                        normalizedSnippet.shortcut.key = .digit1
                    }
                    normalizedSnippet.shortcut.modifiers = []
                    return normalizedSnippet
                }
                .sorted(using: KeyPathComparator(\.title, order: .forward))
        } catch {
            snippets = Snippet.samples
            lastErrorMessage = "Could not load saved snippets. Sample snippets were loaded instead."
        }
    }

    func refreshPermissionState() {
        permissionState = permissionService.currentState()
    }

    func requestAccessibilityPermission() {
        permissionService.requestAccessIfNeeded()
        refreshPermissionState()
    }

    func openSystemSettingsForAccessibility() {
        permissionService.openAccessibilitySettings()
    }

    func saveSnippet(_ draft: SnippetDraft, editing existingSnippet: Snippet? = nil) -> Bool {
        let normalized = draft.normalized(existingID: existingSnippet?.id)
        guard !normalized.title.isEmpty else {
            lastErrorMessage = "Snippet title cannot be empty."
            return false
        }
        guard !normalized.content.isEmpty else {
            lastErrorMessage = "Snippet content cannot be empty."
            return false
        }
        guard normalized.shortcut.key.isDigit else {
            lastErrorMessage = "Shortcut key must be a number (0-9)."
            return false
        }
        guard shortcutIsAvailable(normalized.shortcut, excluding: existingSnippet?.id) else {
            lastErrorMessage = "That shortcut is already assigned to another snippet."
            return false
        }

        if let existingSnippet {
            if let index = snippets.firstIndex(where: { $0.id == existingSnippet.id }) {
                snippets[index] = normalized
            }
        } else {
            snippets.append(normalized)
        }

        persistSnippets()
        lastSuccessMessage = "Snippet saved."
        return true
    }

    func deleteSnippet(id: UUID) {
        snippets.removeAll { $0.id == id }
        persistSnippets()
        lastSuccessMessage = "Snippet deleted."
    }

    func updateEnabled(id: UUID, enabled: Bool) {
        guard let index = snippets.firstIndex(where: { $0.id == id }) else { return }
        snippets[index].isEnabled = enabled
        persistSnippets()
    }

    func pasteSnippet(_ snippet: Snippet) {
        pasteSnippet(snippet, triggerCharactersToDelete: 0)
    }

    private func pasteSnippet(_ snippet: Snippet, triggerCharactersToDelete: Int) {
        refreshPermissionState()

        guard permissionState == .granted else {
            lastErrorMessage = "Accessibility permission is required before Paster can insert text into other apps."
            return
        }

        do {
            try pasteService.insert(snippet.content, triggerCharactersToDelete: triggerCharactersToDelete)
            lastSuccessMessage = "Inserted \"\(snippet.title)\"."
            lastErrorMessage = nil
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    func clearFeedback() {
        lastErrorMessage = nil
        lastSuccessMessage = nil
    }

    private func shortcutIsAvailable(_ shortcut: Shortcut, excluding id: UUID?) -> Bool {
        !snippets.contains(where: { $0.shortcut == shortcut && $0.id != id })
    }

    private func persistSnippets() {
        do {
            try store.saveSnippets(snippets)
            configureHotkeys()
            lastErrorMessage = nil
        } catch {
            lastErrorMessage = "Could not save snippets."
        }
    }

    private func configureHotkeys() {
        let activeSnippets = snippets.filter(\.isEnabled)
        do {
            try hotkeyManager.register(snippets: activeSnippets) { [weak self] snippet in
                Task { @MainActor in
                    self?.pasteSnippet(snippet, triggerCharactersToDelete: 2)
                }
            }
        } catch {
            lastErrorMessage = "Could not register global shortcuts."
        }
    }
}
