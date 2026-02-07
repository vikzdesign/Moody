import SwiftUI

@MainActor
final class TeleprompterPreferencesStore: ObservableObject {
    @AppStorage("Moody.fontSize") var fontSize: Double = 24
    @AppStorage("Moody.lineHeight") var lineHeight: Double = 1.4
    @AppStorage("Moody.textWidth") var textWidth: Double = 420
    @AppStorage("Moody.scrollSpeed") var scrollSpeed: Double = 20
    @AppStorage("Moody.voiceSensitivity") var voiceSensitivity: Double = 0.6
    @AppStorage("Moody.pauseThreshold") var pauseThreshold: Double = 0.6
    @AppStorage("Moody.windowOpacity") var windowOpacity: Double = 1.0
}

