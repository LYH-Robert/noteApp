import Foundation

@MainActor
final class VoiceAIPipeline {
    private let speechToText: SpeechToTextService
    private let noteStructurer: NoteStructuringService
    private let embeddingGenerator: EmbeddingGenerator

    init(
        speechToText: SpeechToTextService,
        noteStructurer: NoteStructuringService,
        embeddingGenerator: EmbeddingGenerator
    ) {
        self.speechToText = speechToText
        self.noteStructurer = noteStructurer
        self.embeddingGenerator = embeddingGenerator
    }

    func process(audioChunk: AudioChunk, into note: Note) async throws -> MemoryVector {
        note.processingState = .transcribing
        audioChunk.state = .queuedForUpload

        let transcript = try await speechToText.transcribe(
            audioFileURL: audioChunk.localFileURL,
            languageCode: note.jsonLDMetadata.languageCode
        )
        audioChunk.transcriptText = transcript
        audioChunk.transcriptionProvider = "openai"
        audioChunk.state = .transcribed

        note.processingState = .queuedForStructuring
        let structured = try await noteStructurer.structureTranscript(transcript, createdAt: note.createdAt)
        note.title = structured.title
        note.summary = structured.summary
        note.rawTranscript = structured.rawTranscript
        note.markdownBody = structured.markdown
        note.processingState = .structured
        note.markUpdated()

        let vector = try await embeddingGenerator.embedding(for: structured.markdown)
        let memory = MemoryVector(
            noteID: note.id,
            title: structured.title,
            content: structured.summary.isEmpty ? structured.markdown : structured.summary,
            kind: .note,
            visibility: .projectScoped,
            embedding: vector,
            embeddingMetadata: EmbeddingMetadata(
                provider: "openai",
                model: "text-embedding-3-small",
                dimensions: vector.count
            ),
            tags: note.tags,
            note: note
        )
        note.processingState = .embedded
        return memory
    }
}
