import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var preferences: TeleprompterPreferencesStore
    @EnvironmentObject private var voiceMonitor: VoiceActivityMonitor

    var body: some View {
        TabView {
            appearanceTab
                .tabItem {
                    Label("Appearance", systemImage: "textformat.size")
                }
            audioTab
                .tabItem {
                    Label("Voice", systemImage: "waveform")
                }
        }
        .padding()
        .frame(width: 420, height: 260)
    }

    private var appearanceTab: some View {
        Form {
            Section("Typography") {
                HStack {
                    Text("Font size")
                    Spacer()
                    Slider(value: $preferences.fontSize, in: 16...42)
                    Text("\(Int(preferences.fontSize)) pt")
                        .frame(width: 60, alignment: .trailing)
                }

                HStack {
                    Text("Line height")
                    Spacer()
                    Slider(value: $preferences.lineHeight, in: 1.0...2.0)
                    Text(String(format: "%.2f×", preferences.lineHeight))
                        .frame(width: 60, alignment: .trailing)
                }

                HStack {
                    Text("Text width")
                    Spacer()
                    Slider(value: $preferences.textWidth, in: 320...640)
                    Text("\(Int(preferences.textWidth)) pt")
                        .frame(width: 60, alignment: .trailing)
                }
            }

            Section("Scrolling") {
                HStack {
                    Text("Baseline speed")
                    Spacer()
                    Slider(value: $preferences.scrollSpeed, in: 10...160)
                    Text("\(Int(preferences.scrollSpeed)) px/s")
                        .frame(width: 80, alignment: .trailing)
                }
            }
        }
    }

    private var audioTab: some View {
        Form {
            Section("Microphone") {
                if voiceMonitor.microphonePermissionGranted {
                    Label("Microphone access granted", systemImage: "checkmark.seal.fill")
                        .foregroundColor(.green)
                } else {
                    Label("Microphone access not granted", systemImage: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    Text("Moody can still scroll manually when microphone access is unavailable.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }

            Section("Voice activity") {
                HStack {
                    Text("Sensitivity")
                    Spacer()
                    Slider(value: $preferences.voiceSensitivity, in: 0.2...0.9)
                }

                HStack {
                    Text("Pause threshold")
                    Spacer()
                    Slider(value: $preferences.pauseThreshold, in: 0.3...1.2)
                    Text(String(format: "%.1f s", preferences.pauseThreshold))
                        .frame(width: 60, alignment: .trailing)
                }
            }
        }
    }
}

