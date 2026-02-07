import Foundation

struct Script: Identifiable, Equatable {
    let id: UUID
    var text: String
    var lastScrollOffset: Double
    var lastSelectedRange: NSRange
    var fileURL: URL?

    init(
        id: UUID = UUID(),
        text: String = "",
        lastScrollOffset: Double = 0,
        lastSelectedRange: NSRange = NSRange(location: 0, length: 0),
        fileURL: URL? = nil
    ) {
        self.id = id
        self.text = text
        self.lastScrollOffset = lastScrollOffset
        self.lastSelectedRange = lastSelectedRange
        self.fileURL = fileURL
    }
}

@MainActor
final class ScriptStore: ObservableObject {
    @Published var currentScript: Script {
        didSet { persistScript(currentScript) }
    }

    @Published var currentScriptSelection: NSRange {
        didSet { currentScript.lastSelectedRange = currentScriptSelection }
    }

    init() {
        if let restored = loadPersistedScript() {
            self.currentScript = restored
            self.currentScriptSelection = restored.lastSelectedRange
        } else {
            self.currentScript = Script()
            self.currentScriptSelection = NSRange(location: 0, length: 0)
        }
    }

    func updateScrollOffset(_ value: Double) {
        currentScript.lastScrollOffset = value
        persistScript(currentScript)
    }

    // MARK: - File Operations

    func openScriptPanel() {
        showOpenScriptPanel { [weak self] url in
            self?.openScript(from: url)
        }
    }

    func saveScriptPanel() {
        showSaveScriptPanel(currentFileURL: currentScript.fileURL) { [weak self] url in
            self?.saveScript(to: url)
        }
    }

    private func openScript(from url: URL) {
        guard let text = readScriptFile(from: url) else { return }

        let newScript = Script(
            text: text,
            lastScrollOffset: 0,
            lastSelectedRange: NSRange(location: 0, length: 0),
            fileURL: url
        )
        currentScript = newScript
        currentScriptSelection = newScript.lastSelectedRange
    }

    private func saveScript(to url: URL) {
        if writeScriptFile(currentScript.text, to: url) {
            currentScript.fileURL = url
            persistScript(currentScript)
        }
    }
}
