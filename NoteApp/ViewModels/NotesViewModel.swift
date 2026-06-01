import Foundation
import Observation

@MainActor
@Observable
final class NotesViewModel {
    private let repository: NoteRepository
    private let cloudSync: CloudSyncService

    var notes: [Note] = []
    var searchText: String = ""
    var selectedNote: Note?
    var isLoading = false
    var isSyncing = false
    var errorMessage: String?

    init(repository: NoteRepository, cloudSync: CloudSyncService) {
        self.repository = repository
        self.cloudSync = cloudSync
    }

    func loadNotes() {
        isLoading = true
        defer { isLoading = false }

        do {
            notes = try repository.fetchNotes(searchText: searchText, includeDeleted: false)
            if selectedNote == nil {
                selectedNote = notes.first
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func createNote() {
        do {
            let note = try repository.createNote(
                title: "Untitled Note",
                markdownBody: "# Untitled Note\n\n",
                source: .manual
            )
            selectedNote = note
            loadNotes()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func deleteSelectedNote() {
        guard let selectedNote else { return }
        do {
            try repository.delete(note: selectedNote)
            self.selectedNote = nil
            loadNotes()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func syncNow() async {
        isSyncing = true
        defer { isSyncing = false }

        do {
            try await cloudSync.syncNow()
            loadNotes()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
