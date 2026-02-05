import Foundation
import AppKit

@MainActor
final class TeleprompterController: ObservableObject {
    @Published var isTeleprompterVisible: Bool = false
    @Published var isPlaying: Bool = false
    @Published var useVoiceControl: Bool = true
    @Published var isPresentationMode: Bool = false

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
        windowController?.showWindow(nil)
        windowController?.positionNearNotchOrTopCenter()
        windowController?.updatePresentationMode(isPresentationMode)
    }

    func resetToDefaultPosition() {
        windowController?.positionNearNotchOrTopCenter()
    }

    // MARK: - Playback

    func togglePlayPause() {
        isPlaying.toggle()
        windowController?.updatePlaybackState(isPlaying: isPlaying, useVoiceControl: useVoiceControl)
    }

    func refreshScript() {
        windowController?.refreshScript()
    }

    func updateScrollAnchor(for selection: NSRange) {
        windowController?.updateScrollAnchor(for: selection)
    }
}

