import AppKit

// MARK: - Event Monitor Helpers

func installMouseDownMonitor() -> Any? {
    NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { event in
        guard let window = event.window else { return event }
        let hitView = window.contentView?.hitTest(event.locationInWindow)
        let clickedTextView = hitView?.ancestorOrSelf(ofType: NSTextView.self) != nil
        if !clickedTextView, window.firstResponder is NSTextView {
            window.makeFirstResponder(nil)
        }
        return event
    }
}

@MainActor
func installKeyDownMonitor(
    teleprompterController: TeleprompterController,
    voiceMonitor: VoiceActivityMonitor
) -> Any? {
    NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
        let isUnmodifiedSpacebar = event.keyCode == 49
            && event.modifierFlags.intersection(.deviceIndependentFlagsMask) == []
            && !event.isARepeat

        guard isUnmodifiedSpacebar else { return event }

        let voiceActive = MainActor.assumeIsolated {
            teleprompterController.useVoiceControl
                && voiceMonitor.microphonePermissionGranted
        }
        let focusedOnTextView = event.window?.firstResponder is NSTextView

        guard !voiceActive, !focusedOnTextView else { return event }

        MainActor.assumeIsolated {
            teleprompterController.togglePlayPause()
        }
        return nil
    }
}

func removeEventMonitor(_ monitor: inout Any?) {
    if let active = monitor {
        NSEvent.removeMonitor(active)
        monitor = nil
    }
}

// MARK: - NSView Helpers

extension NSView {
    func ancestorOrSelf<T: NSView>(ofType type: T.Type) -> T? {
        var current: NSView? = self
        while let view = current {
            if let match = view as? T { return match }
            current = view.superview
        }
        return nil
    }
}
