import CloudKit
import Foundation
import SwiftData

enum CloudSyncError: LocalizedError {
    case accountUnavailable

    var errorDescription: String? {
        switch self {
        case .accountUnavailable:
            return "iCloud account is unavailable. Sign in to iCloud to sync notes."
        }
    }
}

@MainActor
protocol CloudSyncService {
    func syncNow() async throws
}

@MainActor
final class CloudKitSyncService: CloudSyncService {
    private let modelContext: ModelContext
    private let database: CKDatabase

    init(
        modelContext: ModelContext,
        container: CKContainer = .default()
    ) {
        self.modelContext = modelContext
        self.database = container.privateCloudDatabase
    }

    func syncNow() async throws {
        let accountStatus = try await CKContainer.default().accountStatus()
        guard accountStatus == .available else {
            throw CloudSyncError.accountUnavailable
        }

        try await uploadPendingNotes()
        try await uploadPendingMemories()
        try modelContext.save()
    }

    private func uploadPendingNotes() async throws {
        let notes = try modelContext.fetch(FetchDescriptor<Note>()).filter {
            $0.syncMetadata.state == .pendingUpload || $0.syncMetadata.state == .pendingDelete
        }
        for note in notes {
            let record = CKRecord(recordType: "Note", recordID: CKRecord.ID(recordName: note.id))
            record["title"] = note.title
            record["markdownBody"] = note.markdownBody
            record["summary"] = note.summary
            record["folderPath"] = note.folderPath
            record["tags"] = note.tags
            record["source"] = note.source.rawValue
            record["processingState"] = note.processingState.rawValue
            record["updatedAt"] = note.updatedAt
            record["deletedAt"] = note.deletedAt

            let saved = try await database.save(record)
            note.syncMetadata.cloudRecordID = saved.recordID.recordName
            note.syncMetadata.changeTag = saved.recordChangeTag
            note.syncMetadata.state = note.deletedAt == nil ? .active : .deleted
            note.syncMetadata.lastSyncedAt = .now
        }
    }

    private func uploadPendingMemories() async throws {
        let memories = try modelContext.fetch(FetchDescriptor<MemoryVector>()).filter {
            $0.syncMetadata.state == .pendingUpload
        }
        for memory in memories {
            let record = CKRecord(recordType: "MemoryVector", recordID: CKRecord.ID(recordName: memory.id))
            record["noteID"] = memory.noteID
            record["title"] = memory.title
            record["content"] = memory.content
            record["kind"] = memory.kind.rawValue
            record["visibility"] = memory.visibility.rawValue
            record["clusterID"] = memory.clusterID
            record["confidence"] = memory.confidence
            record["tags"] = memory.tags
            record["updatedAt"] = memory.updatedAt

            let saved = try await database.save(record)
            memory.syncMetadata.cloudRecordID = saved.recordID.recordName
            memory.syncMetadata.changeTag = saved.recordChangeTag
            memory.syncMetadata.state = .active
            memory.syncMetadata.lastSyncedAt = .now
        }
    }
}
