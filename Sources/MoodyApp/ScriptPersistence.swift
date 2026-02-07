import AppKit
import Foundation
import UniformTypeIdentifiers

// MARK: - Codable Transfer Object

struct PersistedScript: Codable {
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

// MARK: - UserDefaults Persistence

private let persistenceKey = "Moody.CurrentScriptMetadata"

func persistScript(_ script: Script) {
    guard let data = try? JSONEncoder().encode(PersistedScript(from: script)) else { return }
    UserDefaults.standard.set(data, forKey: persistenceKey)
}

func loadPersistedScript() -> Script? {
    guard let data = UserDefaults.standard.data(forKey: persistenceKey),
          let persisted = try? JSONDecoder().decode(PersistedScript.self, from: data) else {
        return nil
    }
    return Script(
        id: persisted.id,
        text: persisted.text,
        lastScrollOffset: persisted.lastScrollOffset,
        lastSelectedRange: NSRange(location: persisted.lastSelectedLocation, length: 0),
        fileURL: persisted.fileURL
    )
}

// MARK: - File I/O Panels

func showOpenScriptPanel(completion: @escaping (URL) -> Void) {
    let panel = NSOpenPanel()
    panel.allowedContentTypes = scriptContentTypes()
    panel.allowsMultipleSelection = false
    panel.canChooseDirectories = false
    panel.title = "Open Script"

    panel.begin { response in
        guard response == .OK, let url = panel.url else { return }
        completion(url)
    }
}

func showSaveScriptPanel(currentFileURL: URL?, completion: @escaping (URL) -> Void) {
    let panel = NSSavePanel()
    panel.allowedContentTypes = scriptContentTypes()
    panel.canCreateDirectories = true
    panel.title = "Save Script"

    if let existingURL = currentFileURL {
        panel.directoryURL = existingURL.deletingLastPathComponent()
        panel.nameFieldStringValue = existingURL.lastPathComponent
    }

    panel.begin { response in
        guard response == .OK, let url = panel.url else { return }
        completion(url)
    }
}

func readScriptFile(from url: URL) -> String? {
    guard let data = try? Data(contentsOf: url),
          let text = String(data: data, encoding: .utf8) else {
        return nil
    }
    return text
}

func writeScriptFile(_ text: String, to url: URL) -> Bool {
    do {
        try text.data(using: .utf8)?.write(to: url)
        return true
    } catch {
        return false
    }
}

// MARK: - Helpers

private func scriptContentTypes() -> [UTType] {
    var types: [UTType] = [.plainText]
    if let markdownType = UTType(filenameExtension: "md") {
        types.append(markdownType)
    }
    return types
}
