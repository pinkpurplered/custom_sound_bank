import AVFoundation
import Foundation

@MainActor
final class NoteRecorder: NSObject, ObservableObject {
    @Published private(set) var isRecording = false
    @Published private(set) var elapsed: TimeInterval = 0

    static let maxDuration: TimeInterval = 6

    private var recorder: AVAudioRecorder?
    private var timer: Timer?
    private var outputURL: URL?

    func requestPermission() async -> Bool {
        await withCheckedContinuation { continuation in
            AVAudioApplication.requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    }

    func start() throws -> URL {
        stopTimer()
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetoothA2DP])
        try session.setActive(true)

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("csb-record-\(UUID().uuidString).caf")
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatLinearPCM),
            AVSampleRateKey: 44_100,
            AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 32,
            AVLinearPCMIsFloatKey: true,
            AVLinearPCMIsBigEndianKey: false,
        ]
        let recorder = try AVAudioRecorder(url: url, settings: settings)
        recorder.isMeteringEnabled = true
        guard recorder.record(forDuration: Self.maxDuration) else {
            throw NSError(domain: "NoteRecorder", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "Could not start recording."
            ])
        }
        self.recorder = recorder
        outputURL = url
        isRecording = true
        elapsed = 0
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, let recorder = self.recorder else { return }
                self.elapsed = recorder.currentTime
                if !recorder.isRecording {
                    self.isRecording = false
                    self.stopTimer()
                }
            }
        }
        return url
    }

    func stop() -> URL? {
        recorder?.stop()
        isRecording = false
        stopTimer()
        let url = outputURL
        recorder = nil
        return url
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}
