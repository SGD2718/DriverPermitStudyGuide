import SwiftUI
import AppKit
import UniformTypeIdentifiers

@main
struct DriverPermitStudyGuideApp: App {
    @StateObject private var store = DataStore()

    var body: some Scene {
        // Main study window
        WindowGroup("Permit Coach") {
            LearnView()
                .environmentObject(store)
        }
        // Attach menus to the main window scene
        .commands {
            CommandMenu("Data") {
                Button("Import Question Bank…") {
                    importQuestionBank()
                }
                Button("Reset Question Bank from Bundle") {
                    store.resetBankFromBundle()
                }
                Button("Reveal Data Folder in Finder") {
                    let url = FilePaths.appSupportDir
                    NSWorkspace.shared.activateFileViewerSelecting([url])
                }
            }
        }

        // Standard macOS Settings window (⌘,)
        #if os(macOS)
        Settings {
            SettingsView()
                .environmentObject(store)
                .frame(minWidth: 560, idealWidth: 640, maxWidth: 820)
        }
        #endif
    }

    // MARK: - Import
    private func importQuestionBank() {
        let panel = NSOpenPanel()
        panel.title = "Select QuestionBank.json"
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.allowedContentTypes = [.json]

        if panel.runModal() == .OK, let url = panel.url {
            do {
                try store.importQuestionBank(from: url)
            } catch {
                store.lastError = "Import failed: \(error.localizedDescription)"
            }
        }
    }
}
