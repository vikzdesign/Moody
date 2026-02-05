import Foundation
import AppKit
import UniformTypeIdentifiers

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
        didSet {
            persistState()
        }
    }

    @Published var currentScriptSelection: NSRange {
        didSet {
            currentScript.lastSelectedRange = currentScriptSelection
        }
    }

    private let userDefaultsKey = "Moody.CurrentScriptMetadata"

    init() {
        if let restored = Self.loadPersistedScript() {
            self.currentScript = restored
            self.currentScriptSelection = restored.lastSelectedRange
        } else {
            self.currentScript = Script()
            self.currentScriptSelection = NSRange(location: 0, length: 0)
        }
    }

    func updateScrollOffset(_ value: Double) {
        currentScript.lastScrollOffset = value
        persistState()
    }

    func openScriptPanel() {
        let panel = NSOpenPanel()
        var contentTypes: [UTType] = [.plainText]
        if let markdownType = UTType(filenameExtension: "md") {
            contentTypes.append(markdownType)
        }
        panel.allowedContentTypes = contentTypes
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.title = "Open Script"

        panel.begin { [weak self] response in
            guard response == .OK, let url = panel.url else { return }
            self?.openScript(from: url)
        }
    }

    func saveScriptPanel() {
        let panel = NSSavePanel()
        var contentTypes: [UTType] = [.plainText]
        if let markdownType = UTType(filenameExtension: "md") {
            contentTypes.append(markdownType)
        }
        panel.allowedContentTypes = contentTypes
        panel.canCreateDirectories = true
        panel.title = "Save Script"

        if let existingURL = currentScript.fileURL {
            panel.directoryURL = existingURL.deletingLastPathComponent()
            panel.nameFieldStringValue = existingURL.lastPathComponent
        }

        panel.begin { [weak self] response in
            guard response == .OK, let url = panel.url else { return }
            self?.saveScript(to: url)
        }
    }

    // MARK: - File I/O

    private func openScript(from url: URL) {
        guard let data = try? Data(contentsOf: url),
              let text = String(data: data, encoding: .utf8) else {
            return
        }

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
        do {
            try currentScript.text.data(using: .utf8)?.write(to: url)
            currentScript.fileURL = url
            persistState()
        } catch {
            // For now, fail silently to avoid disrupting presentations.
        }
    }

    // MARK: - Persistence

    private func persistState() {
        guard let data = try? JSONEncoder().encode(PersistedScript(from: currentScript)) else {
            return
        }
        UserDefaults.standard.set(data, forKey: userDefaultsKey)
    }

    private static func loadPersistedScript() -> Script? {
        guard let data = UserDefaults.standard.data(forKey: "Moody.CurrentScriptMetadata"),
              let persisted = try? JSONDecoder().decode(PersistedScript.self, from: data) else {
            return nil
        }

        let script = Script(
            id: persisted.id,
            text: persisted.text,
            lastScrollOffset: persisted.lastScrollOffset,
            lastSelectedRange: NSRange(location: persisted.lastSelectedLocation, length: 0),
            fileURL: persisted.fileURL
        )
        return script
    }
}

private struct PersistedScript: Codable {
    let id: UUID
    let text: String
    let lastScrollOffset: Double
    let lastSelectedLocation: Int
    let fileURL: URL?

    init(from script: Script) {
        self.id = script.id
        self.text = script.text
        self.lastScrollOffset = script.lastScrollOffset
        self.lastSelectedLocation = script.lastSelectedRange.location
        self.fileURL = script.fileURL
    }
}

