import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var scriptStore: ScriptStore
    @EnvironmentObject private var teleprompterController: TeleprompterController
    @EnvironmentObject private var preferences: TeleprompterPreferencesStore
    @EnvironmentObject private var voiceMonitor: VoiceActivityMonitor

    @State private var mouseDownMonitor: Any?
    @State private var keyDownMonitor: Any?

    var body: some View {
        NavigationSplitView {
            SidebarView(
                teleprompterController: teleprompterController,
                preferences: preferences,
                voiceMonitor: voiceMonitor,
                scriptStore: scriptStore
            )
        } detail: {
            mainContent
        }
        .frame(minWidth: 900, minHeight: 520)
        .onAppear {
            teleprompterController.bind(scriptStore: scriptStore,
                                        preferences: preferences,
                                        voiceMonitor: voiceMonitor)
            teleprompterController.updateWindowVisibility()
            mouseDownMonitor = installMouseDownMonitor()
            keyDownMonitor = installKeyDownMonitor(
                teleprompterController: teleprompterController,
                voiceMonitor: voiceMonitor
            )
        }
        .onDisappear {
            removeEventMonitor(&mouseDownMonitor)
            removeEventMonitor(&keyDownMonitor)
        }
    }

    private var mainContent: some View {
        VStack(spacing: 0) {
            Divider()

            if !voiceMonitor.microphonePermissionGranted {
                HStack {
                    Spacer()
                    Text("Microphone access denied \u{2013} using manual scrolling.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                .padding([.horizontal, .top])
            }

            ScriptEditorView(
                text: $scriptStore.currentScript.text,
                selectedRange: $scriptStore.currentScriptSelection
            )
        }
        .toolbar {
            ToolbarItemGroup {
                Button {
                    teleprompterController.togglePlayPause()
                } label: {
                    Image(systemName: teleprompterController.isPlaying ? "pause.fill" : "play.fill")
                }

                Button {
                    teleprompterController.rewindScript()
                } label: {
                    Image(systemName: "arrow.uturn.backward")
                }
            }
        }
    }
}
