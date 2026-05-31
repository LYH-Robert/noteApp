import Foundation
import SwiftData

public enum MemoryKind: String, Codable, CaseIterable, Sendable {
    case note
    case insight
    case fact
    case preference
    case skill
    case workflow
    case codeSnippet
}

public enum MemoryVisibility: String, Codable, CaseIterable, Sendable {
    case privateMemory
    case projectScoped
    case exportable
}

public struct EmbeddingMetadata: Codable, Hashable, Sendable {
    public var provider: String
    public var model: String
    public var dimensions: Int
    public var inputTokenCount: Int?
    public var sourceRange: Range<Int>?

    public init(
        provider: String = "openai",
        model: String = "text-embedding-3-small",
        dimensions: Int = 1_536,
        inputTokenCount: Int? = nil,
        sourceRange: Range<Int>? = nil
    ) {
        self.provider = provider
        self.model = model
        self.dimensions = dimensions
        self.inputTokenCount = inputTokenCount
        self.sourceRange = sourceRange
    }
}

@Model
public final class MemoryVector {
    public var id: String = UUID().uuidString
    public var noteID: String?
    public var title: String = ""
    public var content: String = ""
    public var kindRawValue: String = MemoryKind.note.rawValue
    public var visibilityRawValue: String = MemoryVisibility.privateMemory.rawValue
    public var embedding: [Float] = []
    public var embeddingMetadata: EmbeddingMetadata = EmbeddingMetadata()
    public var clusterID: String?
    public var confidence: Double = 1.0
    public var tags: [String] = []
    public var syncMetadata: SyncMetadata = SyncMetadata()
    public var createdAt: Date = Date()
    public var updatedAt: Date = Date()

    public var note: Note?

    public init(
        id: String = UUID().uuidString,
        noteID: String? = nil,
        title: String,
        content: String,
        kind: MemoryKind = .note,
        visibility: MemoryVisibility = .privateMemory,
        embedding: [Float] = [],
        embeddingMetadata: EmbeddingMetadata = EmbeddingMetadata(),
        clusterID: String? = nil,
        confidence: Double = 1.0,
        tags: [String] = [],
        syncMetadata: SyncMetadata = SyncMetadata(),
        createdAt: Date = .now,
        updatedAt: Date = .now,
        note: Note? = nil
    ) {
        self.id = id
        self.noteID = noteID
        self.title = title
        self.content = content
        self.kindRawValue = kind.rawValue
        self.visibilityRawValue = visibility.rawValue
        self.embedding = embedding
        self.embeddingMetadata = embeddingMetadata
        self.clusterID = clusterID
        self.confidence = confidence
        self.tags = tags
        self.syncMetadata = syncMetadata
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.note = note
    }
}

public extension MemoryVector {
    var kind: MemoryKind {
        get { MemoryKind(rawValue: kindRawValue) ?? .note }
        set { kindRawValue = newValue.rawValue }
    }

    var visibility: MemoryVisibility {
        get { MemoryVisibility(rawValue: visibilityRawValue) ?? .privateMemory }
        set { visibilityRawValue = newValue.rawValue }
    }

    func markUpdated(on deviceID: String = DeviceIdentity.currentIdentifier) {
        updatedAt = .now
        syncMetadata.localVersion += 1
        syncMetadata.lastModifiedDeviceID = deviceID
        syncMetadata.state = .pendingUpload
    }
}
