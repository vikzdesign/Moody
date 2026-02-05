import AppKit
import SwiftUI

final class TeleprompterWindowController: NSWindowController, NSWindowDelegate {
    private let hostingController: NSHostingController<TeleprompterView>

    private unowned let scriptStore: ScriptStore
    private unowned let preferences: TeleprompterPreferencesStore
    private unowned let voiceMonitor: VoiceActivityMonitor
    private unowned let controller: TeleprompterController

    private var dragStartLocation: NSPoint?

    init(
        scriptStore: ScriptStore,
        preferences: TeleprompterPreferencesStore,
        voiceMonitor: VoiceActivityMonitor,
        controller: TeleprompterController
    ) {
        self.scriptStore = scriptStore
        self.preferences = preferences
        self.voiceMonitor = voiceMonitor
        self.controller = controller

        let view = TeleprompterView(
            scriptStore: scriptStore,
            preferences: preferences,
            voiceMonitor: voiceMonitor,
            controller: controller
        )
        hostingController = NSHostingController(rootView: view)

        let window = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 140),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        window.level = .floating
        window.isOpaque = false
        window.hasShadow = false
        window.backgroundColor = .clear
        window.ignoresMouseEvents = false
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.isMovableByWindowBackground = false
        window.hidesOnDeactivate = false

        window.contentView = hostingController.view

        super.init(window: window)

        window.delegate = self
        let pan = NSPanGestureRecognizer(target: self, action: #selector(handleDrag(_:)))
        hostingController.view.addGestureRecognizer(pan)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Layout

    func positionNearNotchOrTopCenter() {
        guard let screen = NSScreen.main ?? NSScreen.screens.first,
              let window = window
        else { return }

        let visibleFrame = screen.visibleFrame
        let targetWidth = CGFloat(preferences.textWidth + 80)
        let width = min(max(targetWidth, 360), visibleFrame.width - 40)
        let height = CGFloat(140)

        let x = visibleFrame.midX - width / 2
        let y = visibleFrame.maxY - height - 8

        let frame = NSRect(x: x, y: y, width: width, height: height)
        window.setFrame(frame, display: true, animate: true)
    }

    // MARK: - Presentation

    func updatePresentationMode(_ isPresentationMode: Bool) {
        controller.isPresentationMode = isPresentationMode
    }

    func updatePlaybackState(isPlaying: Bool, useVoiceControl: Bool) {
        controller.isPlaying = isPlaying
        controller.useVoiceControl = useVoiceControl
    }

    func refreshScript() {
        // The view will automatically update when scriptStore.currentScript.text changes
        // via @ObservedObject and onChange handlers
    }

    func updateScrollAnchor(for selection: NSRange) {
        // The view observes scriptStore.currentScriptSelection changes automatically
        // via onChange handler, so this method call is handled reactively
    }

    // MARK: - Dragging

    @objc private func handleDrag(_ gesture: NSPanGestureRecognizer) {
        guard let window = window else { return }
        let view = hostingController.view
        let translation = gesture.translation(in: view)

        switch gesture.state {
        case .began:
            dragStartLocation = window.frame.origin
        case .changed:
            guard let start = dragStartLocation else { return }
            
            var newOrigin = start
            newOrigin.x += translation.x
            newOrigin.y -= translation.y // Invert Y because window coordinates are bottom-up

            var frame = window.frame
            frame.origin = newOrigin

            if let screen = window.screen {
                let maxY = screen.visibleFrame.maxY - 4
                frame.origin.y = min(frame.origin.y, maxY)
            }

            window.setFrame(frame, display: true)
            gesture.setTranslation(.zero, in: view)
        default:
            dragStartLocation = nil
        }
    }
}

