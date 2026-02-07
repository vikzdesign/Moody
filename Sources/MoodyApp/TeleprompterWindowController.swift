import AppKit
import SwiftUI

final class TeleprompterWindowController: NSWindowController, NSWindowDelegate, NSGestureRecognizerDelegate {
    private let hostingController: NSHostingController<TeleprompterView>

    private unowned let scriptStore: ScriptStore
    private unowned let preferences: TeleprompterPreferencesStore
    private unowned let voiceMonitor: VoiceActivityMonitor
    private unowned let controller: TeleprompterController

    private var dragStartWindowOrigin: NSPoint?
    private var dragStartMouseLocation: NSPoint?
    private var resizeStartFrame: NSRect?
    private let resizeCornerSize: CGFloat = 20
    private var dragGesture: NSPanGestureRecognizer!
    private var resizeGesture: NSPanGestureRecognizer!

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
        pan.delegate = self
        dragGesture = pan

        let resize = NSPanGestureRecognizer(target: self, action: #selector(handleResize(_:)))
        resize.delegate = self
        resizeGesture = resize

        hostingController.view.addGestureRecognizer(pan)
        hostingController.view.addGestureRecognizer(resize)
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


    // MARK: - NSGestureRecognizerDelegate

    func gestureRecognizerShouldBegin(_ gestureRecognizer: NSGestureRecognizer) -> Bool {
        let location = gestureRecognizer.location(in: hostingController.view)
        let bounds = hostingController.view.bounds
        let isInResizeCorner = location.x >= bounds.maxX - resizeCornerSize
                            && location.y >= bounds.maxY - resizeCornerSize

        // Controls bar occupies the top ~34px when not in presentation mode
        let isInControls = !controller.isPresentationMode && location.y <= 34

        if gestureRecognizer === resizeGesture {
            return isInResizeCorner
        } else {
            return !isInResizeCorner && !isInControls
        }
    }

    // MARK: - Dragging

    @objc private func handleDrag(_ gesture: NSPanGestureRecognizer) {
        guard let window = window else { return }

        switch gesture.state {
        case .began:
            dragStartWindowOrigin = window.frame.origin
            dragStartMouseLocation = NSEvent.mouseLocation
        case .changed:
            guard let startOrigin = dragStartWindowOrigin,
                  let startMouse = dragStartMouseLocation else { return }

            let currentMouse = NSEvent.mouseLocation
            var newOrigin = NSPoint(
                x: startOrigin.x + (currentMouse.x - startMouse.x),
                y: startOrigin.y + (currentMouse.y - startMouse.y)
            )

            if let screen = window.screen ?? NSScreen.main {
                let sf = screen.visibleFrame
                let size = window.frame.size
                // Keep at least 40px of the window visible on every edge
                newOrigin.x = max(sf.minX - size.width + 40, min(newOrigin.x, sf.maxX - 40))
                newOrigin.y = max(sf.minY, min(newOrigin.y, sf.maxY - 4))
            }

            window.setFrameOrigin(newOrigin)
        default:
            dragStartWindowOrigin = nil
            dragStartMouseLocation = nil
        }
    }

    // MARK: - Resizing

    @objc private func handleResize(_ gesture: NSPanGestureRecognizer) {
        guard let window = window else { return }
        let translation = gesture.translation(in: hostingController.view)

        switch gesture.state {
        case .began:
            resizeStartFrame = window.frame
        case .changed:
            guard let startFrame = resizeStartFrame else { return }
            var newFrame = startFrame
            newFrame.size.width = max(280, startFrame.width + translation.x)
            newFrame.size.height = max(100, startFrame.height + translation.y)
            // Keep top-left corner fixed
            newFrame.origin.y = startFrame.origin.y + startFrame.height - newFrame.size.height
            window.setFrame(newFrame, display: true)
            // Update text width to match new window size (80 = total horizontal padding)
            controller.contentWidth = max(200, newFrame.size.width - 80)
        default:
            resizeStartFrame = nil
        }
    }
}

