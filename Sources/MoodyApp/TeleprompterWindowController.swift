import AppKit
import SwiftUI

final class TeleprompterWindowController: NSWindowController, NSWindowDelegate {
    private let hostingController: NSHostingController<TeleprompterView>
    private var gestureHandler: WindowGestureHandler?

    private unowned let preferences: TeleprompterPreferencesStore

    init(
        scriptStore: ScriptStore,
        preferences: TeleprompterPreferencesStore,
        voiceMonitor: VoiceActivityMonitor,
        controller: TeleprompterController
    ) {
        self.preferences = preferences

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
        gestureHandler = WindowGestureHandler(
            window: window,
            hostView: hostingController.view,
            controller: controller
        )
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
}
