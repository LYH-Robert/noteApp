import Foundation
import SwiftData

public enum AudioChunkState: String, Codable, CaseIterable, Sendable {
    case recording
    case recorded
    case queuedForUpload
    case uploaded
    case transcribed
    case failed
}

public enum AudioCodec: String, Codable, CaseIterable, Sendable {
    case m4a
    case wav
    case caf
}

@Model
public final class AudioChunk {
    public var id: String = UUID().uuidString
    public var noteID: String?
    public var fileName: String = ""
    public var localFileURL: URL = URL(fileURLWithPath: "")
    public var cloudAssetID: String?
    public var codecRawValue: String = AudioCodec.m4a.rawValue
    public var sampleRate: Double = 44_100
    public var channelCount: Int = 1
    public var durationSeconds: Double = 0
    public var byteCount: Int64 = 0
    public var sequenceIndex: Int = 0
    public var stateRawValue: String = AudioChunkState.recorded.rawValue
    public var transcriptText: String?
    public var transcriptionProvider: String?
    public var syncMetadata: SyncMetadata = SyncMetadata()
    public var createdAt: Date = Date()
    public var updatedAt: Date = Date()

    public var note: Note?

    public init(
        id: String = UUID().uuidString,
        noteID: String? = nil,
        fileName: String,
        localFileURL: URL,
        cloudAssetID: String? = nil,
        codec: AudioCodec = .m4a,
        sampleRate: Double = 44_100,
        channelCount: Int = 1,
        durationSeconds: Double = 0,
        byteCount: Int64 = 0,
        sequenceIndex: Int = 0,
        state: AudioChunkState = .recorded,
        transcriptText: String? = nil,
        transcriptionProvider: String? = nil,
        syncMetadata: SyncMetadata = SyncMetadata(),
        createdAt: Date = .now,
        updatedAt: Date = .now,
        note: Note? = nil
    ) {
        self.id = id
        self.noteID = noteID
        self.fileName = fileName
        self.localFileURL = localFileURL
        self.cloudAssetID = cloudAssetID
        self.codecRawValue = codec.rawValue
        self.sampleRate = sampleRate
        self.channelCount = channelCount
        self.durationSeconds = durationSeconds
        self.byteCount = byteCount
        self.sequenceIndex = sequenceIndex
        self.stateRawValue = state.rawValue
        self.transcriptText = transcriptText
        self.transcriptionProvider = transcriptionProvider
        self.syncMetadata = syncMetadata
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.note = note
    }
}

public extension AudioChunk {
    var codec: AudioCodec {
        get { AudioCodec(rawValue: codecRawValue) ?? .m4a }
        set { codecRawValue = newValue.rawValue }
    }

    var state: AudioChunkState {
        get { AudioChunkState(rawValue: stateRawValue) ?? .recorded }
        set { stateRawValue = newValue.rawValue }
    }

    func markUpdated(on deviceID: String = DeviceIdentity.currentIdentifier) {
        updatedAt = .now
        syncMetadata.localVersion += 1
        syncMetadata.lastModifiedDeviceID = deviceID
        syncMetadata.state = .pendingUpload
    }
}
