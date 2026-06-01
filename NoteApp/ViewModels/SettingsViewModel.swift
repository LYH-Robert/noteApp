import Foundation
import Observation

@MainActor
@Observable
final class SettingsViewModel {
    private let repository: NoteRepository
    private let exporter: AgentExporter
    private let memorySynthesis: MemorySynthesisService

    var selectedProfile: AgentExportProfile = .cursorDefault
    var exportPreview: AgentExportDocument?
    var isGeneratingMemories = false
    var errorMessage: String?

    init(
        repository: NoteRepository,
        exporter: AgentExporter,
        memorySynthesis: MemorySynthesisService
    ) {
        self.repository = repository
        self.exporter = exporter
        self.memorySynthesis = memorySynthesis
    }

    func previewExport() {
        do {
            let notes = try repository.fetchNotes(searchText: "", includeDeleted: false)
            let memories = try repository.fetchExportableMemories(filter: selectedProfile.filter)
            exportPreview = try exporter.export(notes: notes, memories: memories, profile: selectedProfile)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func synthesizeMemories() async {
        isGeneratingMemories = true
        defer { isGeneratingMemories = false }

        do {
            let notes = try repository.fetchNotes(searchText: "", includeDeleted: false)
            let memories = try await memorySynthesis.synthesizeCandidateMemories(from: notes)
            for memory in memories {
                try repository.save(memory: memory)
            }
            previewExport()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func select(target: AgentExportTarget) {
        switch target {
        case .claudeCode:
            selectedProfile = .claudeCodeDefault
        case .cursor:
            selectedProfile = .cursorDefault
        case .openClaw:
            selectedProfile = .openClawDefault
        case .codex:
            selectedProfile = .codexDefault
        case .custom:
            selectedProfile = AgentExportProfile(
                name: "Custom JSON",
                target: .custom,
                format: .json,
                outputPath: "memory.json"
            )
        }
    }
}
