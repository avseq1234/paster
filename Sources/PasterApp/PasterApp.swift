import SwiftUI
import AppKit

@main
struct PasterApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var appModel = AppModel()
    @State private var windowManager: WindowManager?

    var body: some Scene {
        MenuBarExtra("Paster", systemImage: "doc.on.clipboard") {
            MenuBarContentView()
                .environmentObject(appModel)
                .environment(\.windowManager, windowManager)
                .frame(width: 340)
                .onAppear {
                    if windowManager == nil {
                        windowManager = WindowManager(appModel: appModel)
                    }
                }
        }
        .menuBarExtraStyle(.window)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
    }
}

@MainActor
final class WindowManager {
    private let appModel: AppModel
    private var managerWindowController: NSWindowController?
    private var settingsWindowController: NSWindowController?
    private var editorWindowController: NSWindowController?

    init(appModel: AppModel) {
        self.appModel = appModel
    }

    func showManager() {
        let rootView = SnippetManagerWindowView(windowManager: self)
            .environmentObject(appModel)
        managerWindowController = presentWindow(
            existing: managerWindowController,
            title: "Snippet Manager",
            size: NSSize(width: 900, height: 620),
            rootView: rootView
        )
    }

    func showSettings() {
        let rootView = SettingsWindowView(windowManager: self)
            .environmentObject(appModel)
        settingsWindowController = presentWindow(
            existing: settingsWindowController,
            title: "Settings",
            size: NSSize(width: 560, height: 320),
            rootView: rootView
        )
    }

    func showNewSnippetEditor() {
        showSnippetEditor(snippet: nil)
    }

    func showSnippetEditor(snippet: Snippet?) {
        let rootView = SnippetEditorWindowView(windowManager: self, snippet: snippet)
            .environmentObject(appModel)
        let title = snippet == nil ? "New Snippet" : "Edit Snippet"
        editorWindowController = presentWindow(
            existing: editorWindowController,
            title: title,
            size: NSSize(width: 560, height: 480),
            rootView: rootView
        )
    }

    func closeEditor() {
        editorWindowController?.close()
        editorWindowController = nil
    }

    private func presentWindow<Content: View>(
        existing: NSWindowController?,
        title: String,
        size: NSSize,
        rootView: Content
    ) -> NSWindowController {
        let hostingController = NSHostingController(rootView: AnyView(rootView))

        if let existing {
            existing.showWindow(nil)
            existing.window?.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            existing.window?.contentViewController = hostingController
            existing.window?.title = title
            return existing
        }

        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.center()
        window.title = title
        window.contentViewController = hostingController
        window.isReleasedWhenClosed = false
        let controller = NSWindowController(window: window)
        controller.showWindow(nil)
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        return controller
    }
}
