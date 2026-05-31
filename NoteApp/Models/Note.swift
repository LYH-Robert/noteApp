import Foundation
import SwiftData

public enum NoteSource: String, Codable, CaseIterable, Sendable {
    case manual
    case voiceCapture
    case importedMarkdown
    case webClip
    case agentGenerated
}

public enum NoteProcessingState: String, Codable, CaseIterable, Sendable {
    case draft
    case queuedForTranscription
    case transcribing
    case queuedForStructuring
    case structured
    case embedded
    case failed
}

public struct NoteJSONLDMetadata: Codable, Hashable, Sendable {
    public var context: String
    public var type: String
    public var keywords: [String]
    public var source: NoteSource
    public var languageCode: String?
    public var agentHints: [String]
    public var linkedEntityIDs: [String]

    public init(
        context: String = "https://schema.org",
        type: String = "DigitalDocument",
        keywords: [String] = [],
        source: NoteSource = .manual,
        languageCode: String? = nil,
        agentHints: [String] = [],
        linkedEntityIDs: [String] = []
    ) {
        self.context = context
        self.type = type
        self.keywords = keywords
        self.source = source
        self.languageCode = languageCode
        self.agentHints = agentHints
        self.linkedEntityIDs = linkedEntityIDs
    }
}

@Model
public final class Note {
    public var id: String = UUID().uuidString
    public var title: String = "Untitled Note"
    public var markdownBody: String = ""
    public var rawTranscript: String?
    public var summary: String?
    public var folderPath: String = "/"
    public var tags: [String] = []
    public var sourceRawValue: String = NoteSource.manual.rawValue
    public var processingStateRawValue: String = NoteProcessingState.draft.rawValue
    public var jsonLDMetadata: NoteJSONLDMetadata = NoteJSONLDMetadata()
    public var syncMetadata: SyncMetadata = SyncMetadata()
    public var createdAt: Date = Date()
    public var updatedAt: Date = Date()
    public var deletedAt: Date?

    @Relationship(deleteRule: .cascade, inverse: \AudioChunk.note)
    public var audioChunks: [AudioChunk]?

    @Relationship(deleteRule: .cascade, inverse: \MemoryVector.note)
    public var memoryVectors: [MemoryVector]?

    public init(
        id: String = UUID().uuidString,
        title: String = "Untitled Note",
        markdownBody: String = "",
        rawTranscript: String? = nil,
        summary: String? = nil,
        folderPath: String = "/",
        tags: [String] = [],
        source: NoteSource = .manual,
        processingState: NoteProcessingState = .draft,
        jsonLDMetadata: NoteJSONLDMetadata = NoteJSONLDMetadata(),
        syncMetadata: SyncMetadata = SyncMetadata(),
        createdAt: Date = .now,
        updatedAt: Date = .now,
        deletedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.markdownBody = markdownBody
        self.rawTranscript = rawTranscript
        self.summary = summary
        self.folderPath = folderPath
        self.tags = tags
        self.sourceRawValue = source.rawValue
        self.processingStateRawValue = processingState.rawValue
        self.jsonLDMetadata = jsonLDMetadata
        self.syncMetadata = syncMetadata
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deletedAt = deletedAt
        self.audioChunks = []
        self.memoryVectors = []
    }
}

public extension Note {
    var source: NoteSource {
        get { NoteSource(rawValue: sourceRawValue) ?? .manual }
        set { sourceRawValue = newValue.rawValue }
    }

    var processingState: NoteProcessingState {
        get { NoteProcessingState(rawValue: processingStateRawValue) ?? .draft }
        set { processingStateRawValue = newValue.rawValue }
    }

    var isDeleted: Bool {
        deletedAt != nil || syncMetadata.state == .deleted || syncMetadata.state == .pendingDelete
    }

    func markUpdated(on deviceID: String = DeviceIdentity.currentIdentifier) {
        updatedAt = .now
        syncMetadata.localVersion += 1
        syncMetadata.lastModifiedDeviceID = deviceID
        syncMetadata.state = .pendingUpload
    }

    func softDelete(on deviceID: String = DeviceIdentity.currentIdentifier) {
        deletedAt = .now
        syncMetadata.localVersion += 1
        syncMetadata.lastModifiedDeviceID = deviceID
        syncMetadata.state = .pendingDelete
    }
}
