import Foundation
import AVFoundation
import Accelerate

#if os(iOS)
import UIKit
#endif

@MainActor
final class VoiceActivityMonitor: ObservableObject {
    @Published var isSpeaking: Bool = false
    @Published var microphonePermissionGranted: Bool = false

    private let audioEngine = AVAudioEngine()

    private var lastSpokeAt: TimeInterval = 0
    private var timer: Timer?

    // Updated from preferences
    var sensitivity: Double = 0.6
    var pauseThreshold: Double = 0.6

    init() {
        Task { [weak self] in
            await self?.requestPermissionAndStartIfPossible()
        }
    }

    func updateParameters(sensitivity: Double, pauseThreshold: Double) {
        self.sensitivity = sensitivity
        self.pauseThreshold = pauseThreshold
    }

    private func requestPermissionAndStartIfPossible() async {
        #if os(macOS)
        // On macOS there is no AVAudioSession; we try to start the engine and set permission from success/failure.
        // Ensure Info.plist includes NSMicrophoneUsageDescription so the system can prompt the user.
        startMonitoring()
        #elseif os(iOS)
        let session = AVAudioSession.sharedInstance()
        do {
            try await session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .allowBluetooth])
            try await session.setActive(true, options: [])
        } catch {
            microphonePermissionGranted = false
            return
        }
        let status = await AVAudioApplication.requestRecordPermission()
        microphonePermissionGranted = status
        if status {
            startMonitoring()
        }
        #endif
    }

    private func startMonitoring() {
        let inputNode = audioEngine.inputNode
        let format = inputNode.outputFormat(forBus: 0)

        inputNode.removeTap(onBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            self?.process(buffer: buffer)
        }

        do {
            try audioEngine.start()
            #if os(macOS)
            microphonePermissionGranted = true
            #endif
        } catch {
            microphonePermissionGranted = false
            return
        }

        lastSpokeAt = CACurrentMediaTime()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.updateSpeakingStateFromTimer()
            }
        }
    }

    private func process(buffer: AVAudioPCMBuffer) {
        guard let channelData = buffer.floatChannelData?[0] else { return }
        let frameLength = Int(buffer.frameLength)
        guard frameLength > 0 else { return }

        var rms: Float = 0
        vDSP_rmsqv(channelData, 1, &rms, vDSP_Length(frameLength))
        let level = rms

        let threshold = Float(sensitivity * 0.15) // Heuristic; tuned for conversational speech

        if level > threshold {
            lastSpokeAt = CACurrentMediaTime()
            Task { @MainActor in
                self.isSpeaking = true
            }
        }
    }

    private func updateSpeakingStateFromTimer() {
        let now = CACurrentMediaTime()
        let elapsed = now - lastSpokeAt
        let shouldBeSpeaking = elapsed < pauseThreshold

        if shouldBeSpeaking != isSpeaking {
            isSpeaking = shouldBeSpeaking
        }
    }

    deinit {
        audioEngine.stop()
        timer?.invalidate()
    }
}

