import SwiftUI
import AppKit

struct TeleprompterView: View {
    @ObservedObject private var scriptStore: ScriptStore
    @ObservedObject private var preferences: TeleprompterPreferencesStore
    @ObservedObject private var voiceMonitor: VoiceActivityMonitor
    @ObservedObject private var controller: TeleprompterController

    @State private var offset: CGFloat = 0
    @State private var lastTick: CFTimeInterval = CACurrentMediaTime()
    @State private var anchorLocation: Int = 0

    private let timer = Timer.publish(every: 1.0 / 60.0, on: .main, in: .common).autoconnect()

    init(
        scriptStore: ScriptStore,
        preferences: TeleprompterPreferencesStore,
        voiceMonitor: VoiceActivityMonitor,
        controller: TeleprompterController
    ) {
        self._scriptStore = ObservedObject(initialValue: scriptStore)
        self._preferences = ObservedObject(initialValue: preferences)
        self._voiceMonitor = ObservedObject(initialValue: voiceMonitor)
        self._controller = ObservedObject(initialValue: controller)
    }

    var body: some View {
        ZStack(alignment: .top) {
            background

            VStack(spacing: 0) {
                Spacer(minLength: 4)

                teleprompterText

                Spacer(minLength: 4)
            }
            .padding(.horizontal, 16)

            if !controller.isPresentationMode {
                overlayControls
            }
        }
        .onReceive(timer) { _ in
            tick()
        }
        .onAppear {
            offset = CGFloat(scriptStore.currentScript.lastScrollOffset)
            lastTick = CACurrentMediaTime()
        }
    }

    private var background: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(.ultraThinMaterial)
            .shadow(color: Color.black.opacity(0.18), radius: 12, x: 0, y: 10)
    }

    private var teleprompterText: some View {
        GeometryReader { geo in
            let totalHeight = geo.size.height

            Text(scriptStore.currentScript.text.isEmpty ? "Paste or open your script to begin." : scriptStore.currentScript.text)
                .font(.system(size: preferences.fontSize, weight: .regular, design: .default))
                .lineSpacing((preferences.lineHeight - 1.0) * preferences.fontSize)
                .kerning(0.4)
                .multilineTextAlignment(.center)
                .frame(width: preferences.textWidth, alignment: .center)
                .fixedSize(horizontal: false, vertical: true)
                .foregroundStyle(Color.primary)
                .offset(y: -offset + totalHeight * 0.25)
                .animation(nil, value: offset)
                .onChange(of: scriptStore.currentScript.text) { _ in
                    refreshText()
                    recenterOnAnchor()
                }
                .onChange(of: scriptStore.currentScriptSelection) { newSelection in
                    updateScrollAnchor(for: newSelection)
                }
                .onChange(of: anchorLocation) { _ in
                    recenterOnAnchor()
                }
        }
    }

    private var overlayControls: some View {
        VStack {
            HStack {
                Button {
                    controller.togglePlayPause()
                } label: {
                    Image(systemName: controller.isPlaying ? "pause.fill" : "play.fill")
                }
                .buttonStyle(.borderless)

                Slider(value: $preferences.scrollSpeed, in: 10...160)
                    .frame(width: 120)

                Spacer()

                if controller.useVoiceControl && voiceMonitor.microphonePermissionGranted {
                    Label(voiceMonitor.isSpeaking ? "Listening" : "Waiting",
                          systemImage: voiceMonitor.isSpeaking ? "waveform.circle.fill" : "waveform.circle")
                        .font(.caption2)
                        .foregroundStyle(voiceMonitor.isSpeaking ? .green : .secondary)
                } else {
                    Text("Manual")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 6)

            Spacer()
        }
    }

    // MARK: - Playback

    private func tick() {
        let now = CACurrentMediaTime()
        let dt = now - lastTick
        lastTick = now

        let shouldScroll: Bool
        if controller.isPlaying {
            if controller.useVoiceControl, voiceMonitor.microphonePermissionGranted {
                shouldScroll = voiceMonitor.isSpeaking
            } else {
                shouldScroll = true
            }
        } else {
            shouldScroll = false
        }

        guard shouldScroll else { return }

        let distance = CGFloat(preferences.scrollSpeed) * CGFloat(dt)
        offset += distance

        scriptStore.updateScrollOffset(offset)
    }

    func refreshText() {
        // Called when the script text changes; keep current offset but ensure within bounds.
        offset = min(max(offset, 0), maxOffsetEstimate())
    }

    func updateScrollAnchor(for selection: NSRange) {
        anchorLocation = selection.location
    }

    private func recenterOnAnchor() {
        // Heuristic: assume a constant vertical advance per character for centering.
        let averageLineHeight = preferences.fontSize * preferences.lineHeight
        let approximateLines = CGFloat(anchorLocation) / 40.0
        let target = approximateLines * averageLineHeight
        offset = target
        scriptStore.updateScrollOffset(offset)
    }

    private func maxOffsetEstimate() -> CGFloat {
        // Conservative: do not clamp aggressively to avoid jumps.
        CGFloat(scriptStore.currentScript.text.count) * preferences.fontSize * 0.04
    }
}

