import SwiftUI

struct TeleprompterControlsBar: View {
    @ObservedObject var controller: TeleprompterController
    @ObservedObject var preferences: TeleprompterPreferencesStore
    @ObservedObject var voiceMonitor: VoiceActivityMonitor

    var body: some View {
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

                voiceStatusLabel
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

    @ViewBuilder
    private var voiceStatusLabel: some View {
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
}

struct TeleprompterResizeGrip: View {
    var body: some View {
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
}
