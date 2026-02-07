import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var scriptStore: ScriptStore
    @EnvironmentObject private var teleprompterController: TeleprompterController
    @EnvironmentObject private var preferences: TeleprompterPreferencesStore
    @EnvironmentObject private var voiceMonitor: VoiceActivityMonitor

    @State private var isPresentationMode = false
    @State private var mouseDownMonitor: Any?
    @State private var keyDownMonitor: Any?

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
            teleprompterController.updateWindowVisibility()

            mouseDownMonitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { event in
                guard let window = event.window else { return event }
                let locationInWindow = event.locationInWindow
                if let hitView = window.contentView?.hitTest(locationInWindow) {
                    var view: NSView? = hitView
                    var isTextView = false
                    while let v = view {
                        if v is NSTextView {
                            isTextView = true
                            break
                        }
                        view = v.superview
                    }
                    if !isTextView, window.firstResponder is NSTextView {
                        window.makeFirstResponder(nil)
                    }
                }
                return event
            }

            keyDownMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
                guard event.keyCode == 49,
                      event.modifierFlags.intersection(.deviceIndependentFlagsMask) == [],
                      !event.isARepeat else {
                    return event
                }

                let voiceActive = teleprompterController.useVoiceControl && voiceMonitor.microphonePermissionGranted

                if voiceActive {
                    return event
                }

                if let firstResponder = event.window?.firstResponder, firstResponder is NSTextView {
                    return event
                }

                teleprompterController.togglePlayPause()
                return nil
            }
        }
        .onDisappear {
            if let monitor = mouseDownMonitor {
                NSEvent.removeMonitor(monitor)
                mouseDownMonitor = nil
            }
            if let monitor = keyDownMonitor {
                NSEvent.removeMonitor(monitor)
                keyDownMonitor = nil
            }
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

            Spacer()
        }
        .padding()
    }

    private var mainContent: some View {
        VStack(spacing: 0) {
            Divider()

            if !voiceMonitor.microphonePermissionGranted {
                HStack {
                    Spacer()
                    Text("Microphone access denied – using manual scrolling.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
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

