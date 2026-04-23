import SwiftUI

struct MenuBarContentView: View {
    @EnvironmentObject private var appModel: AppModel
    @Environment(\.windowManager) private var windowManager

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Paster")
                .font(.title3.weight(.semibold))

            PermissionBannerView()

            if let success = appModel.lastSuccessMessage {
                StatusMessageView(message: success, color: .green)
            }

            if let error = appModel.lastErrorMessage {
                StatusMessageView(message: error, color: .red)
            }

            Text("Quick Paste")
                .font(.headline)

            if appModel.snippets.isEmpty {
                Text("No snippets yet. Open the manager to create your first one.")
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(appModel.snippets.filter(\.isEnabled)) { snippet in
                    Button {
                        appModel.pasteSnippet(snippet)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(snippet.title)
                                Text(snippet.shortcut.displayName)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "arrow.up.doc")
                        }
                    }
                    .buttonStyle(.plain)
                    .padding(8)
                    .background(Color(nsColor: .controlBackgroundColor))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }

            Divider()

            Button("New Snippet") {
                windowManager?.showNewSnippetEditor()
            }

            Button("Manage Snippets") {
                windowManager?.showManager()
            }

            Button("Settings") {
                windowManager?.showSettings()
            }

            Button("Quit Paster") {
                NSApp.terminate(nil)
            }
        }
        .padding(16)
    }
}

struct SnippetManagerWindowView: View {
    let windowManager: WindowManager

    var body: some View {
        SnippetManagerView()
            .environment(\.windowManager, windowManager)
            .frame(minWidth: 820, minHeight: 560)
    }
}

struct SettingsWindowView: View {
    let windowManager: WindowManager

    var body: some View {
        SettingsView()
            .environment(\.windowManager, windowManager)
            .frame(minWidth: 560, minHeight: 320)
    }
}

struct SnippetManagerView: View {
    @EnvironmentObject private var appModel: AppModel
    @Environment(\.windowManager) private var windowManager
    @State private var selectedSnippetID: UUID?

    var body: some View {
        NavigationSplitView {
            List(selection: $selectedSnippetID) {
                ForEach(appModel.snippets.sorted(using: KeyPathComparator(\.title))) { snippet in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(snippet.title)
                            if !snippet.isEnabled {
                                Text("Disabled")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Text(snippet.shortcut.displayName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .tag(snippet.id)
                    .contextMenu {
                        Button("Edit") {
                            windowManager?.showSnippetEditor(snippet: snippet)
                        }
                        Button(snippet.isEnabled ? "Disable" : "Enable") {
                            appModel.updateEnabled(id: snippet.id, enabled: !snippet.isEnabled)
                        }
                        Button("Delete", role: .destructive) {
                            appModel.deleteSnippet(id: snippet.id)
                        }
                    }
                }
            }
            .navigationTitle("Snippets")
            .toolbar {
                ToolbarItemGroup {
                    Button {
                        windowManager?.showNewSnippetEditor()
                    } label: {
                        Label("New Snippet", systemImage: "plus")
                    }

                    if let selectedSnippet = selectedSnippet {
                        Button {
                            windowManager?.showSnippetEditor(snippet: selectedSnippet)
                        } label: {
                            Label("Edit", systemImage: "pencil")
                        }

                        Button {
                            appModel.pasteSnippet(selectedSnippet)
                        } label: {
                            Label("Paste Now", systemImage: "arrow.up.doc")
                        }
                    }
                }
            }
        } detail: {
            if let selectedSnippet = selectedSnippet {
                SnippetDetailView(snippet: selectedSnippet)
            } else {
                VStack(spacing: 14) {
                    Image(systemName: "text.badge.plus")
                        .font(.system(size: 38))
                        .foregroundStyle(.secondary)
                    Text("Select a Snippet")
                        .font(.title3.weight(.semibold))
                    Text("Create a snippet or select one to review its content and shortcut.")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private var selectedSnippet: Snippet? {
        appModel.snippets.first(where: { $0.id == selectedSnippetID })
    }
}

struct SnippetDetailView: View {
    @EnvironmentObject private var appModel: AppModel
    let snippet: Snippet

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text(snippet.title)
                    .font(.largeTitle.weight(.semibold))
                Text(snippet.shortcut.displayName)
                    .foregroundStyle(.secondary)
                Toggle("Enabled", isOn: Binding(
                    get: { snippet.isEnabled },
                    set: { appModel.updateEnabled(id: snippet.id, enabled: $0) }
                ))
                .toggleStyle(.switch)
                .frame(maxWidth: 180)
            }

            Text("Snippet Text")
                .font(.headline)

            ScrollView {
                Text(snippet.content)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .textSelection(.enabled)
                    .background(Color(nsColor: .textBackgroundColor))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            Spacer()
        }
        .padding(24)
    }
}

struct SnippetEditorSheet: View {
    @EnvironmentObject private var appModel: AppModel
    @Environment(\.windowManager) private var windowManager
    @Environment(\.dismiss) private var dismiss

    let snippet: Snippet?
    @State private var draft: SnippetDraft

    init(snippet: Snippet?) {
        self.snippet = snippet
        _draft = State(initialValue: snippet.map(SnippetDraft.init) ?? SnippetDraft())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(snippet == nil ? "New Snippet" : "Edit Snippet")
                .font(.title2.weight(.semibold))

            TextField("Title", text: $draft.title)

            Picker("Shortcut", selection: $draft.shortcut.key) {
                ForEach(ShortcutKey.digitCases) { shortcut in
                    Text(shortcut.displayName).tag(shortcut)
                }
            }

            Text("Shortcut preview: ` + \(draft.shortcut.key.displayName)")
                .font(.caption)
                .foregroundStyle(.secondary)

            Toggle("Enabled", isOn: $draft.isEnabled)

            Text("Content")
                .font(.headline)

            TextEditor(text: $draft.content)
                .font(.body)
                .frame(minHeight: 180)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.secondary.opacity(0.2))
                )

            HStack {
                Spacer()
                Button("Cancel") {
                    close()
                }
                Button("Save") {
                    if appModel.saveSnippet(draft, editing: snippet) {
                        close()
                    }
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 520)
    }

    private func close() {
        if let windowManager {
            windowManager.closeEditor()
        } else {
            dismiss()
        }
    }
}

struct SnippetEditorWindowView: View {
    let windowManager: WindowManager
    let snippet: Snippet?

    var body: some View {
        SnippetEditorSheet(snippet: snippet)
            .environment(\.windowManager, windowManager)
    }
}

struct SettingsView: View {
    @EnvironmentObject private var appModel: AppModel

    var body: some View {
        Form {
            Section("Permissions") {
                Text("Paster needs Accessibility permission to paste or type text into other apps.")
                HStack {
                    Text(appModel.permissionState == .granted ? "Accessibility: Enabled" : "Accessibility: Not Enabled")
                    Spacer()
                    Button("Request Access") {
                        appModel.requestAccessibilityPermission()
                    }
                    Button("Open Settings") {
                        appModel.openSystemSettingsForAccessibility()
                    }
                }
            }

            Section("Shortcuts") {
                Text("Shortcuts use a fixed prefix: press ` first, then press a number key such as 1, 2, or 3.")
            }
        }
        .padding(20)
    }
}

private struct WindowManagerKey: EnvironmentKey {
    static let defaultValue: WindowManager? = nil
}

extension EnvironmentValues {
    var windowManager: WindowManager? {
        get { self[WindowManagerKey.self] }
        set { self[WindowManagerKey.self] = newValue }
    }
}

struct PermissionBannerView: View {
    @EnvironmentObject private var appModel: AppModel

    var body: some View {
        Group {
            if appModel.permissionState == .missing {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Accessibility permission is required before snippets can be inserted into other apps.")
                        .fixedSize(horizontal: false, vertical: true)
                    HStack {
                        Button("Request Access") {
                            appModel.requestAccessibilityPermission()
                        }
                        Button("Open Settings") {
                            appModel.openSystemSettingsForAccessibility()
                        }
                    }
                }
                .padding(12)
                .background(Color.yellow.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }
}

struct StatusMessageView: View {
    let message: String
    let color: Color

    var body: some View {
        Text(message)
            .font(.caption)
            .foregroundStyle(color)
            .fixedSize(horizontal: false, vertical: true)
    }
}
