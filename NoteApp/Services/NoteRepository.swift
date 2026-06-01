import Foundation
import SwiftData

@MainActor
protocol NoteRepository {
    func fetchNotes(searchText: String, includeDeleted: Bool) throws -> [Note]
    func createNote(title: String, markdownBody: String, source: NoteSource) throws -> Note
    func save(note: Note) throws
    func delete(note: Note) throws
    func fetchExportableMemories(filter: ExportFilter) throws -> [MemoryVector]
    func save(memory: MemoryVector) throws
    func save(audioChunk: AudioChunk, for note: Note) throws
}

@MainActor
final class SwiftDataNoteRepository: NoteRepository {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func fetchNotes(searchText: String = "", includeDeleted: Bool = false) throws -> [Note] {
        let descriptor = FetchDescriptor<Note>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )

        let normalizedSearch = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return try modelContext.fetch(descriptor).filter { note in
            guard includeDeleted || !note.isDeleted else { return false }
            guard !normalizedSearch.isEmpty else { return true }
            return note.title.localizedStandardContains(normalizedSearch)
                || note.markdownBody.localizedStandardContains(normalizedSearch)
                || (note.summary?.localizedStandardContains(normalizedSearch) ?? false)
                || note.tags.contains { $0.localizedStandardContains(normalizedSearch) }
        }
    }

    func createNote(title: String, markdownBody: String = "", source: NoteSource = .manual) throws -> Note {
        let note = Note(title: title, markdownBody: markdownBody, source: source)
        modelContext.insert(note)
        try modelContext.save()
        return note
    }

    func save(note: Note) throws {
        note.markUpdated()
        try modelContext.save()
    }

    func delete(note: Note) throws {
        note.softDelete()
        try modelContext.save()
    }

    func fetchExportableMemories(filter: ExportFilter) throws -> [MemoryVector] {
        let descriptor = FetchDescriptor<MemoryVector>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )

        return try modelContext.fetch(descriptor).filter { memory in
            memory.confidence >= filter.minimumConfidence
                && filter.includedMemoryKinds.contains(memory.kind)
                && (filter.includePrivateMemories || memory.visibility != .privateMemory)
                && (filter.includedTags.isEmpty || memory.tags.contains { filter.includedTags.contains($0) })
        }
    }

    func save(memory: MemoryVector) throws {
        modelContext.insert(memory)
        try modelContext.save()
    }

    func save(audioChunk: AudioChunk, for note: Note) throws {
        audioChunk.note = note
        audioChunk.noteID = note.id
        modelContext.insert(audioChunk)
        note.audioChunks?.append(audioChunk)
        note.markUpdated()
        try modelContext.save()
    }
}
