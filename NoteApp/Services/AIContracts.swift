import Foundation

struct StructuredNote: Codable, Equatable, Sendable {
    var title: String
    var summary: String
    var actionItems: [String]
    var markdown: String
    var rawTranscript: String
}

struct AIUsage: Codable, Equatable, Sendable {
    var promptTokens: Int?
    var completionTokens: Int?
    var totalTokens: Int?
}

protocol SpeechToTextService: Sendable {
    func transcribe(audioFileURL: URL, languageCode: String?) async throws -> String
}

protocol NoteStructuringService: Sendable {
    func structureTranscript(_ transcript: String, createdAt: Date) async throws -> StructuredNote
}

protocol EmbeddingGenerator: Sendable {
    func embedding(for text: String) async throws -> [Float]
}

enum AIPipelineError: LocalizedError {
    case missingAPIKey
    case invalidResponse
    case emptyTranscript

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "Missing OpenAI API key. Add OPENAI_API_KEY to Info.plist or inject a key provider."
        case .invalidResponse:
            return "The AI provider returned an unexpected response."
        case .emptyTranscript:
            return "The transcript was empty."
        }
    }
}
