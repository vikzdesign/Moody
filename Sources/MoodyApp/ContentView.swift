import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var scriptStore: ScriptStore
    @EnvironmentObject private var teleprompterController: TeleprompterController
    @EnvironmentObject private var preferences: TeleprompterPreferencesStore
    @EnvironmentObject private var voiceMonitor: VoiceActivityMonitor

    @State private var isPresentationMode = false

    var body: some View {
        NavigationSplitView {
            sidebar
        } detail: {
            mainContent
        }
        .frame(minWidth: 900, minHeight: 520)
        .onAppear {
            teleprompterController.bind(scriptStore: scriptStore,
                                        preferences: preferences,
                                        voiceMonitor: voiceMonitor)
        }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Script")
                .font(.headline)

            HStack(spacing: 8) {
                Button("Open…") {
                    scriptStore.openScriptPanel()
                }
                Button("Save As…") {
                    scriptStore.saveScriptPanel()
                }
            }

            Divider()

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

            Divider()

            VStack(alignment: .leading, spacing: 4) {
                Text("Scroll speed")
                Slider(value: $preferences.scrollSpeed, in: 10...160)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Font size")
                Slider(value: $preferences.fontSize, in: 16...42)
            }

            Spacer()
        }
        .padding()
    }

    private var mainContent: some View {
        VStack(spacing: 0) {
            if !isPresentationMode {
                HStack {
                    Text("Moody Script Editor")
                        .font(.title3)
                        .fontWeight(.semibold)
                    Spacer()
                    if !voiceMonitor.microphonePermissionGranted {
                        Text("Microphone access denied – using manual scrolling.")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                }
                .padding([.horizontal, .top])
            }

            ScriptEditorView(
                text: $scriptStore.currentScript.text,
                selectedRange: $scriptStore.currentScriptSelection
            )
            .onChange(of: scriptStore.currentScript.text) { _ in
                teleprompterController.refreshScript()
            }
            .onChange(of: scriptStore.currentScriptSelection) { newRange in
                teleprompterController.updateScrollAnchor(for: newRange)
            }
        }
        .toolbar {
            ToolbarItemGroup {
                Button {
                    teleprompterController.togglePlayPause()
                } label: {
                    Image(systemName: teleprompterController.isPlaying ? "pause.fill" : "play.fill")
                }

                Button {
                    teleprompterController.resetToDefaultPosition()
                } label: {
                    Image(systemName: "arrow.uturn.backward")
                }
            }
        }
    }
}

