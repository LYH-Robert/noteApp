import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class AppServices {
    let modelContainer: ModelContainer
    let noteRepository: NoteRepository
    let audioRecorder: AudioRecordingService
    let aiPipeline: VoiceAIPipeline
    let cloudSync: CloudSyncService
    let agentExporter: AgentExporter
    let memorySynthesis: MemorySynthesisService

    init(
        modelContainer: ModelContainer,
        noteRepository: NoteRepository,
        audioRecorder: AudioRecordingService,
        aiPipeline: VoiceAIPipeline,
        cloudSync: CloudSyncService,
        agentExporter: AgentExporter,
        memorySynthesis: MemorySynthesisService
    ) {
        self.modelContainer = modelContainer
        self.noteRepository = noteRepository
        self.audioRecorder = audioRecorder
        self.aiPipeline = aiPipeline
        self.cloudSync = cloudSync
        self.agentExporter = agentExporter
        self.memorySynthesis = memorySynthesis
    }

    static var live: AppServices {
        do {
            let container = try ModelContainerFactory.makeLocalContainer()
            let repository = SwiftDataNoteRepository(modelContext: container.mainContext)
            let openAI = OpenAIService(configuration: .fromBundle)
            let pipeline = VoiceAIPipeline(
                speechToText: openAI,
                noteStructurer: openAI,
                embeddingGenerator: openAI
            )

            return AppServices(
                modelContainer: container,
                noteRepository: repository,
                audioRecorder: AVFoundationAudioRecordingService(),
                aiPipeline: pipeline,
                cloudSync: CloudKitSyncService(modelContext: container.mainContext),
                agentExporter: AgentExporter(renderers: AgentExporter.defaultRenderers),
                memorySynthesis: MemorySynthesisService(embeddingGenerator: openAI)
            )
        } catch {
            fatalError("Unable to initialize SwiftData container: \(error)")
        }
    }
}
