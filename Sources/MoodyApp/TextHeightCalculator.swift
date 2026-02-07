import AppKit
import Foundation

func computeTextHeight(
    text: String,
    fontSize: CGFloat,
    lineHeight: CGFloat,
    contentWidth: CGFloat
) -> CGFloat {
    guard !text.isEmpty else { return 0 }

    let font = NSFont.systemFont(ofSize: fontSize, weight: .regular)
    let lineSpacing = (lineHeight - 1.0) * fontSize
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
        with: NSSize(width: contentWidth, height: .greatestFiniteMagnitude),
        options: [.usesLineFragmentOrigin, .usesFontLeading]
    )
    return ceil(boundingRect.height)
}
