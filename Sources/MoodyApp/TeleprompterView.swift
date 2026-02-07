import SwiftUI
import AppKit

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
                    offset = min(max(offset, 0), maxOffset)
                    scriptStore.updateScrollOffset(offset)
                }
            )

            if !controller.isPresentationMode {
                overlayControls
                resizeGrip
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .onHover { hovering in
            isHovering = hovering
        }
        .onReceive(timer) { _ in
            tick()
        }
        .onAppear {
            offset = CGFloat(scriptStore.currentScript.lastScrollOffset)
            refreshText() // Clamp offset to valid bounds
            lastTick = CACurrentMediaTime()
        }
        .onChange(of: controller.rewindCounter) { _ in
            offset = 0
            scriptStore.updateScrollOffset(0)
            lastTick = CACurrentMediaTime()
        }
        .onChange(of: preferences.fontSize) { _ in
            cachedTextHeight = computeTextHeight()
        }
        .onChange(of: preferences.lineHeight) { _ in
            cachedTextHeight = computeTextHeight()
        }
        .onChange(of: controller.contentWidth) { _ in
            cachedTextHeight = computeTextHeight()
        }
    }

    private var background: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(.ultraThinMaterial)
            .opacity(preferences.windowOpacity)
            .shadow(color: Color.black.opacity(0.18 * preferences.windowOpacity), radius: 12, x: 0, y: 10)
    }

    private var teleprompterText: some View {
        GeometryReader { geo in
            let totalHeight = geo.size.height

            Text(scriptStore.currentScript.text.isEmpty ? "Paste or open your script to begin." : scriptStore.currentScript.text)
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
                let delta = newHeight - lastKnownHeight
                offset -= delta * 0.25
                offset = min(max(offset, 0), maxOffset)
            }
            lastKnownHeight = newHeight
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

                Slider(value: $preferences.scrollSpeed, in: 10...80)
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
            .padding(.vertical, 6)
            .background(
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .opacity(max(preferences.windowOpacity, 0.6))
                    .padding(.horizontal, -4)
                    .padding(.top, -4)
            )

            Spacer()
        }
    }

    private var resizeGrip: some View {
        VStack {
            Spacer()
            HStack {
                Spacer()
                Image(systemName: "arrow.down.right")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.secondary.opacity(0.4))
                    .padding(5)
            }
        }
        .allowsHitTesting(false)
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
                shouldScroll = !isHovering
            }
        } else {
            shouldScroll = false
        }

        guard shouldScroll else { return }

        let distance = CGFloat(preferences.scrollSpeed) * CGFloat(dt)
        offset += distance
        offset = min(offset, maxOffset)

        scriptStore.updateScrollOffset(offset)
    }

    private var maxOffset: CGFloat {
        max(0, cachedTextHeight - lastKnownHeight * 0.75)
    }

    func refreshText() {
        cachedTextHeight = computeTextHeight()
        offset = min(max(offset, 0), maxOffset)
    }

    private func computeTextHeight() -> CGFloat {
        let text = scriptStore.currentScript.text
        guard !text.isEmpty else { return 0 }

        let font = NSFont.systemFont(ofSize: preferences.fontSize, weight: .regular)
        let lineSpacing = (preferences.lineHeight - 1.0) * preferences.fontSize
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineSpacing = lineSpacing
        paragraphStyle.alignment = .center

        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .paragraphStyle: paragraphStyle,
            .kern: 0.4
        ]

        let attributed = NSAttributedString(string: text, attributes: attributes)
        let boundingRect = attributed.boundingRect(
            with: NSSize(width: controller.contentWidth, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading]
        )
        return ceil(boundingRect.height)
    }
}

// MARK: - Scroll Wheel

private struct ScrollWheelView: NSViewRepresentable {
    var onScroll: (CGFloat) -> Void

    func makeNSView(context: Context) -> ScrollWheelNSView {
        let view = ScrollWheelNSView()
        view.onScroll = onScroll
        return view
    }

    func updateNSView(_ nsView: ScrollWheelNSView, context: Context) {
        nsView.onScroll = onScroll
    }
}

private final class ScrollWheelNSView: NSView {
    var onScroll: ((CGFloat) -> Void)?
    private var monitor: Any?

    override func hitTest(_ point: NSPoint) -> NSView? {
        return nil // Pass through all mouse clicks/drags to views below
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window != nil && monitor == nil {
            monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
                guard let self = self,
                      let window = self.window,
                      event.window === window else { return event }
                let delta = event.scrollingDeltaY
                let adjusted = event.hasPreciseScrollingDeltas ? delta : delta * 10
                self.onScroll?(adjusted)
                return event
            }
        } else if window == nil {
            removeMonitor()
        }
    }

    private func removeMonitor() {
        if let monitor = monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
    }

    deinit {
        if let monitor = monitor {
            NSEvent.removeMonitor(monitor)
        }
    }
}

// MARK: - PreferenceKey

private struct ViewHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

