import Foundation

protocol SnippetStore {
    func loadSnippets() throws -> [Snippet]
    func saveSnippets(_ snippets: [Snippet]) throws
}

final class UserDefaultsSnippetStore: SnippetStore {
    private let defaults: UserDefaults
    private let key = "saved-snippets"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func loadSnippets() throws -> [Snippet] {
        guard let data = defaults.data(forKey: key) else {
            return Snippet.samples
        }
        return try JSONDecoder().decode([Snippet].self, from: data)
    }

    func saveSnippets(_ snippets: [Snippet]) throws {
        let data = try JSONEncoder().encode(snippets)
        defaults.set(data, forKey: key)
    }
}
