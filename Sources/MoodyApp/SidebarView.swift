import SwiftUI

struct SidebarView: View {
    @ObservedObject var teleprompterController: TeleprompterController
    @ObservedObject var preferences: TeleprompterPreferencesStore
    @ObservedObject var voiceMonitor: VoiceActivityMonitor
    @ObservedObject var scriptStore: ScriptStore

    @State private var isPresentationMode = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            scriptSection
            Divider()
            controlsSection
            Divider()
            slidersSection
            Spacer()
        }
        .padding()
    }

    // MARK: - Sections

    private var scriptSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Script")
                .font(.headline)

            HStack(spacing: 8) {
                Button("Open...") {
                    scriptStore.openScriptPanel()
                }
                Button("Save As...") {
                    scriptStore.saveScriptPanel()
                }
            }
        }
    }

    private var controlsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Controls")
                .font(.headline)

            Toggle(isOn: $teleprompterController.isTeleprompterVisible) {
                Text("Show Teleprompter")
            }
            .onChange(of: teleprompterController.isTeleprompterVisible) { _ in
                teleprompterController.updateWindowVisibility()
            }

            Toggle(isOn: $teleprompterController.isPlaying) {
                Text("Scrolling (Play / Pause)")
            }

            Toggle(isOn: $teleprompterController.useVoiceControl) {
                Text("Voice-aware scrolling")
            }
            .disabled(!voiceMonitor.microphonePermissionGranted)

            Toggle(isOn: $isPresentationMode) {
                Text("Presentation mode")
            }
            .onChange(of: isPresentationMode) { newValue in
                teleprompterController.isPresentationMode = newValue
            }
        }
    }

    private var slidersSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Scroll speed")
                Slider(value: $preferences.scrollSpeed, in: 10...80)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Font size")
                Slider(value: $preferences.fontSize, in: 16...42)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Window opacity")
                Slider(value: $preferences.windowOpacity, in: 0.1...1.0)
            }
        }
    }
}
