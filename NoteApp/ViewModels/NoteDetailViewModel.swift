import Foundation
import Observation

@MainActor
@Observable
final class NoteDetailViewModel {
    private let repository: NoteRepository

    var note: Note
    var title: String
    var markdownBody: String
    var tagsText: String
    var folderPath: String
    var isSaving = false
    var errorMessage: String?

    init(note: Note, repository: NoteRepository) {
        self.note = note
        self.repository = repository
        self.title = note.title
        self.markdownBody = note.markdownBody
        self.tagsText = note.tags.joined(separator: ", ")
        self.folderPath = note.folderPath
    }

    func save() {
        isSaving = true
        defer { isSaving = false }

        note.title = title.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty ?? "Untitled Note"
        note.markdownBody = markdownBody
        note.folderPath = folderPath.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty ?? "/"
        note.tags = tagsText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        do {
            try repository.save(note: note)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private extension String {
    var nilIfEmpty: String? {
        isEmpty ? nil : self
    }
}
