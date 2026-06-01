import Foundation
import Observation

@MainActor
@Observable
final class RecordingViewModel {
    private let repository: NoteRepository
    private let recorder: AudioRecordingService
    private let aiPipeline: VoiceAIPipeline

    var activeNote: Note?
    var activeChunk: AudioChunk?
    var isRecording = false
    var isProcessing = false
    var statusText = "Ready"
    var errorMessage: String?

    init(
        repository: NoteRepository,
        recorder: AudioRecordingService,
        aiPipeline: VoiceAIPipeline
    ) {
        self.repository = repository
        self.recorder = recorder
        self.aiPipeline = aiPipeline
    }

    func start() async {
        do {
            let note = try repository.createNote(
                title: "Voice Note",
                markdownBody: "",
                source: .voiceCapture
            )
            note.processingState = .queuedForTranscription
            activeNote = note
            activeChunk = try await recorder.startRecording(noteID: note.id)
            isRecording = true
            statusText = "Recording"
        } catch {
            errorMessage = error.localizedDescription
            statusText = "Recording failed"
        }
    }

    func stopAndProcess() async {
        do {
            let chunk = try recorder.stopRecording()
            isRecording = false
            statusText = "Processing transcript"

            guard let activeNote else {
                activeChunk = chunk
                statusText = "Saved audio"
                return
            }

            try repository.save(audioChunk: chunk, for: activeNote)
            isProcessing = true
            let memory = try await aiPipeline.process(audioChunk: chunk, into: activeNote)
            try repository.save(memory: memory)
            try repository.save(note: activeNote)
            statusText = "Structured note created"
            isProcessing = false
        } catch {
            isRecording = false
            isProcessing = false
            errorMessage = error.localizedDescription
            statusText = "Processing failed"
        }
    }
}
