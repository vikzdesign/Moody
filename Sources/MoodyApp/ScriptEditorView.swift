import SwiftUI
import AppKit

private class PassthroughTextField: NSTextField {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

struct ScriptEditorView: NSViewRepresentable {
    @Binding var text: String
    @Binding var selectedRange: NSRange

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSTextView.scrollableTextView()
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.borderType = .noBorder
        scrollView.drawsBackground = false

        let textView = scrollView.documentView as! NSTextView
        textView.delegate = context.coordinator
        textView.isRichText = false
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.font = .systemFont(ofSize: 16, weight: .regular)
        textView.textColor = .labelColor
        textView.backgroundColor = .clear
        textView.textContainerInset = NSSize(width: 16, height: 14)

        textView.string = text
        textView.selectedRange = selectedRange

        let placeholder = PassthroughTextField(labelWithString: "Write your script to begin.")
        placeholder.font = .systemFont(ofSize: 16, weight: .regular)
        placeholder.textColor = .placeholderTextColor
        placeholder.backgroundColor = .clear
        placeholder.isBordered = false
        placeholder.isEditable = false
        placeholder.translatesAutoresizingMaskIntoConstraints = false
        textView.addSubview(placeholder)
        NSLayoutConstraint.activate([
            placeholder.topAnchor.constraint(equalTo: textView.topAnchor, constant: 14),
            placeholder.leadingAnchor.constraint(equalTo: textView.leadingAnchor, constant: 21)
        ])
        placeholder.isHidden = !text.isEmpty
        context.coordinator.placeholderLabel = placeholder

        context.coordinator.textView = textView

        return scrollView
    }

    func updateNSView(_ nsView: NSScrollView, context: Context) {
        guard let textView = context.coordinator.textView else { return }

        if textView.string != text {
            textView.string = text
        }

        if textView.selectedRange != selectedRange {
            textView.selectedRange = selectedRange
            textView.scrollRangeToVisible(selectedRange)
        }

        context.coordinator.placeholderLabel?.isHidden = !text.isEmpty
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: ScriptEditorView
        weak var textView: NSTextView?
        weak var placeholderLabel: NSTextField?

        init(parent: ScriptEditorView) {
            self.parent = parent
        }

        func textDidChange(_ notification: Notification) {
            guard let textView = textView else { return }
            parent.text = textView.string
            parent.selectedRange = textView.selectedRange
            placeholderLabel?.isHidden = !textView.string.isEmpty
        }

        func textViewDidChangeSelection(_ notification: Notification) {
            guard let textView = textView else { return }
            parent.selectedRange = textView.selectedRange
        }
    }
}
