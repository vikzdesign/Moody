import AppKit
import SwiftUI

struct TeleprompterView: View {
    @ObservedObject private var scriptStore: ScriptStore
    @ObservedObject private var preferences: TeleprompterPreferencesStore
    @ObservedObject private var voiceMonitor: VoiceActivityMonitor
    @ObservedObject private var controller: TeleprompterController

    @State private var offset: CGFloat = 0
    @State private var lastTick: CFTimeInterval = CACurrentMediaTime()
    @State private var cachedTextHeight: CGFloat = 0
    @State private var lastKnownHeight: CGFloat = 0
    @State private var isHovering: Bool = false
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
                Spacer(minLength: controller.isPresentationMode ? 4 : 32)
                teleprompterText
                Spacer(minLength: 4)
            }
            .padding(.horizontal, 16)
            .overlay(
                ScrollWheelView { delta in
                    offset -= delta
                    clampOffset()
                    scriptStore.updateScrollOffset(offset)
                }
            )

            if !controller.isPresentationMode {
                TeleprompterControlsBar(
                    controller: controller,
                    preferences: preferences,
                    voiceMonitor: voiceMonitor
                )
                TeleprompterResizeGrip()
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .onHover { isHovering = $0 }
        .onReceive(timer) { _ in tick() }
        .onAppear {
            offset = CGFloat(scriptStore.currentScript.lastScrollOffset)
            refreshText()
            lastTick = CACurrentMediaTime()
        }
        .onChange(of: controller.rewindCounter) { _ in
            offset = 0
            scriptStore.updateScrollOffset(0)
            lastTick = CACurrentMediaTime()
        }
        .onChange(of: preferences.fontSize) { _ in recalculateTextHeight() }
        .onChange(of: preferences.lineHeight) { _ in recalculateTextHeight() }
        .onChange(of: controller.contentWidth) { _ in recalculateTextHeight() }
    }

    // MARK: - Sub-views

    private var background: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(.ultraThinMaterial)
            .opacity(preferences.windowOpacity)
            .shadow(color: Color.black.opacity(0.18 * preferences.windowOpacity), radius: 12, x: 0, y: 10)
    }

    private var displayText: String {
        let script = scriptStore.currentScript.text
        return script.isEmpty ? "Paste or open your script to begin." : script
    }

    private var teleprompterText: some View {
        GeometryReader { geo in
            let totalHeight = geo.size.height

            Text(displayText)
                .font(.system(size: preferences.fontSize, weight: .regular, design: .default))
                .lineSpacing((preferences.lineHeight - 1.0) * preferences.fontSize)
                .kerning(0.4)
                .multilineTextAlignment(.center)
                .frame(width: controller.contentWidth, alignment: .center)
                .fixedSize(horizontal: false, vertical: true)
                .foregroundStyle(Color.primary)
                .shadow(color: .white.opacity(1 - preferences.windowOpacity), radius: 0.3)
                .shadow(color: .white.opacity(1 - preferences.windowOpacity), radius: 0.6)
                .offset(y: -offset + totalHeight * 0.25)
                .animation(nil, value: offset)
                .onChange(of: scriptStore.currentScript.text) { _ in
                    refreshText()
                }
                .preference(key: ViewHeightKey.self, value: totalHeight)
        }
        .clipped()
        .onPreferenceChange(ViewHeightKey.self) { newHeight in
            if lastKnownHeight > 0 {
                offset -= (newHeight - lastKnownHeight) * 0.25
                clampOffset()
            }
            lastKnownHeight = newHeight
        }
    }

    // MARK: - Playback

    private func tick() {
        let now = CACurrentMediaTime()
        let dt = now - lastTick
        lastTick = now

        let voiceControlActive = controller.useVoiceControl && voiceMonitor.microphonePermissionGranted
        let shouldScroll = controller.isPlaying
            && (voiceControlActive ? voiceMonitor.isSpeaking : !isHovering)

        guard shouldScroll else { return }

        offset += CGFloat(preferences.scrollSpeed) * CGFloat(dt)
        offset = min(offset, maxOffset)
        scriptStore.updateScrollOffset(offset)
    }

    private var maxOffset: CGFloat {
        max(0, cachedTextHeight - lastKnownHeight * 0.75)
    }

    private func clampOffset() {
        offset = min(max(offset, 0), maxOffset)
    }

    func refreshText() {
        recalculateTextHeight()
        clampOffset()
    }

    private func recalculateTextHeight() {
        cachedTextHeight = computeTextHeight(
            text: scriptStore.currentScript.text,
            fontSize: preferences.fontSize,
            lineHeight: preferences.lineHeight,
            contentWidth: controller.contentWidth
        )
    }
}

// MARK: - PreferenceKey

private struct ViewHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}
