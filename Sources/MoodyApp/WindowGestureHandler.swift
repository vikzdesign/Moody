import AppKit

@MainActor
final class WindowGestureHandler: NSObject, NSGestureRecognizerDelegate {
    private weak var window: NSWindow?
    private weak var hostView: NSView?
    private unowned let controller: TeleprompterController

    private(set) var dragGesture: NSPanGestureRecognizer!
    private(set) var resizeGesture: NSPanGestureRecognizer!

    private var dragStartWindowOrigin: NSPoint?
    private var dragStartMouseLocation: NSPoint?
    private var resizeStartFrame: NSRect?
    private let resizeCornerSize: CGFloat = 20

    init(window: NSWindow, hostView: NSView, controller: TeleprompterController) {
        self.window = window
        self.hostView = hostView
        self.controller = controller
        super.init()

        dragGesture = NSPanGestureRecognizer(target: self, action: #selector(handleDrag(_:)))
        dragGesture.delegate = self

        resizeGesture = NSPanGestureRecognizer(target: self, action: #selector(handleResize(_:)))
        resizeGesture.delegate = self

        hostView.addGestureRecognizer(dragGesture)
        hostView.addGestureRecognizer(resizeGesture)
    }

    // MARK: - NSGestureRecognizerDelegate

    func gestureRecognizerShouldBegin(_ gestureRecognizer: NSGestureRecognizer) -> Bool {
        guard let hostView = hostView else { return false }

        let location = gestureRecognizer.location(in: hostView)
        let bounds = hostView.bounds
        let isInResizeCorner = location.x >= bounds.maxX - resizeCornerSize
                            && location.y >= bounds.maxY - resizeCornerSize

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
        guard let window = window, let hostView = hostView else { return }
        let translation = gesture.translation(in: hostView)

        switch gesture.state {
        case .began:
            resizeStartFrame = window.frame
        case .changed:
            guard let startFrame = resizeStartFrame else { return }
            var newFrame = startFrame
            newFrame.size.width = max(280, startFrame.width + translation.x)
            newFrame.size.height = max(100, startFrame.height + translation.y)
            newFrame.origin.y = startFrame.origin.y + startFrame.height - newFrame.size.height
            window.setFrame(newFrame, display: true)
            controller.contentWidth = max(200, newFrame.size.width - 80)
        default:
            resizeStartFrame = nil
        }
    }
}
