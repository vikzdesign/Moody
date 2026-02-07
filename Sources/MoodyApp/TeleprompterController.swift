import Foundation

@MainActor
final class TeleprompterController: ObservableObject {
    @Published var isTeleprompterVisible: Bool = true
    @Published var isPlaying: Bool = false
    @Published var useVoiceControl: Bool = false
    @Published var isPresentationMode: Bool = false
    @Published var contentWidth: CGFloat = 420
    @Published var rewindCounter: Int = 0

    private var windowController: TeleprompterWindowController?

    private weak var scriptStore: ScriptStore?
    private weak var preferences: TeleprompterPreferencesStore?
    private weak var voiceMonitor: VoiceActivityMonitor?

    func bind(
        scriptStore: ScriptStore,
        preferences: TeleprompterPreferencesStore,
        voiceMonitor: VoiceActivityMonitor
    ) {
        self.scriptStore = scriptStore
        self.preferences = preferences
        self.voiceMonitor = voiceMonitor

        voiceMonitor.updateParameters(
            sensitivity: preferences.voiceSensitivity,
            pauseThreshold: preferences.pauseThreshold
        )
    }

    // MARK: - Window Management

    func updateWindowVisibility() {
        if isTeleprompterVisible {
            showWindow()
        } else {
            windowController?.close()
        }
    }

    func toggleVisibility() {
        isTeleprompterVisible.toggle()
        updateWindowVisibility()
    }

    private func showWindow() {
        guard let scriptStore, let preferences, let voiceMonitor else { return }

        if windowController == nil {
            windowController = TeleprompterWindowController(
                scriptStore: scriptStore,
                preferences: preferences,
                voiceMonitor: voiceMonitor,
                controller: self
            )
        }
        contentWidth = CGFloat(preferences.textWidth)
        windowController?.showWindow(nil)
        windowController?.positionNearNotchOrTopCenter()
    }

    func resetToDefaultPosition() {
        windowController?.positionNearNotchOrTopCenter()
    }

    // MARK: - Playback

    func togglePlayPause() {
        isPlaying.toggle()
    }

    func rewindScript() {
        rewindCounter += 1
    }

}

