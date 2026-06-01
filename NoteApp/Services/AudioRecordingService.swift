import AVFoundation
import Foundation
import Observation

enum AudioRecordingError: LocalizedError {
    case permissionDenied
    case recorderUnavailable
    case missingRecording

    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            return "Microphone permission was denied."
        case .recorderUnavailable:
            return "Unable to start the audio recorder."
        case .missingRecording:
            return "No active recording is available."
        }
    }
}

@MainActor
protocol AudioRecordingService {
    var isRecording: Bool { get }
    func requestPermission() async -> Bool
    func startRecording(noteID: String?) async throws -> AudioChunk
    func stopRecording() throws -> AudioChunk
}

@MainActor
@Observable
final class AVFoundationAudioRecordingService: NSObject, AudioRecordingService, AVAudioRecorderDelegate {
    private var recorder: AVAudioRecorder?
    private var activeChunk: AudioChunk?

    var isRecording: Bool {
        recorder?.isRecording ?? false
    }

    func requestPermission() async -> Bool {
        await withCheckedContinuation { continuation in
            AVAudioApplication.requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    }

    func startRecording(noteID: String? = nil) async throws -> AudioChunk {
        guard await requestPermission() else {
            throw AudioRecordingError.permissionDenied
        }

        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .spokenAudio, options: [.defaultToSpeaker, .allowBluetooth])
        try session.setActive(true)

        let url = try Self.makeRecordingURL()
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44_100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        let recorder = try AVAudioRecorder(url: url, settings: settings)
        recorder.delegate = self
        recorder.isMeteringEnabled = true

        guard recorder.record() else {
            throw AudioRecordingError.recorderUnavailable
        }

        let chunk = AudioChunk(
            noteID: noteID,
            fileName: url.lastPathComponent,
            localFileURL: url,
            state: .recording
        )
        self.recorder = recorder
        self.activeChunk = chunk
        return chunk
    }

    func stopRecording() throws -> AudioChunk {
        guard let recorder, let activeChunk else {
            throw AudioRecordingError.missingRecording
        }

        recorder.stop()
        try AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)

        activeChunk.durationSeconds = recorder.currentTime
        activeChunk.byteCount = Self.fileSize(at: activeChunk.localFileURL)
        activeChunk.state = .recorded
        activeChunk.markUpdated()

        self.recorder = nil
        self.activeChunk = nil
        return activeChunk
    }

    private static func makeRecordingURL() throws -> URL {
        let directory = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        ).appendingPathComponent("Audio", isDirectory: true)

        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let formatter = ISO8601DateFormatter()
        let fileName = "voice-\(formatter.string(from: Date())).m4a"
            .replacingOccurrences(of: ":", with: "-")
        return directory.appendingPathComponent(fileName)
    }

    private static func fileSize(at url: URL) -> Int64 {
        let attributes = try? FileManager.default.attributesOfItem(atPath: url.path)
        return attributes?[.size] as? Int64 ?? 0
    }
}
