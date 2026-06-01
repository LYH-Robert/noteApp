import Foundation

struct OpenAIConfiguration: Sendable {
    var apiKey: String?
    var baseURL: URL
    var transcriptionModel: String
    var structuringModel: String
    var embeddingModel: String

    static var fromBundle: OpenAIConfiguration {
        let key = Bundle.main.object(forInfoDictionaryKey: "OPENAI_API_KEY") as? String
        return OpenAIConfiguration(
            apiKey: key,
            baseURL: URL(string: "https://api.openai.com/v1")!,
            transcriptionModel: "gpt-4o-mini-transcribe",
            structuringModel: "gpt-4o-mini",
            embeddingModel: "text-embedding-3-small"
        )
    }
}

final class OpenAIService: SpeechToTextService, NoteStructuringService, EmbeddingGenerator {
    private let configuration: OpenAIConfiguration
    private let session: URLSession
    private let decoder = JSONDecoder()

    init(configuration: OpenAIConfiguration, session: URLSession = .shared) {
        self.configuration = configuration
        self.session = session
    }

    func transcribe(audioFileURL: URL, languageCode: String? = nil) async throws -> String {
        let apiKey = try requireAPIKey()
        let boundary = "Boundary-\(UUID().uuidString)"
        var request = URLRequest(url: configuration.baseURL.appendingPathComponent("audio/transcriptions"))
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var body = Data()
        body.appendMultipartField(name: "model", value: configuration.transcriptionModel, boundary: boundary)
        body.appendMultipartField(name: "response_format", value: "json", boundary: boundary)
        if let languageCode {
            body.appendMultipartField(name: "language", value: languageCode, boundary: boundary)
        }
        try body.appendMultipartFile(
            name: "file",
            fileName: audioFileURL.lastPathComponent,
            mimeType: "audio/mp4",
            fileURL: audioFileURL,
            boundary: boundary
        )
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        request.httpBody = body

        let response: TranscriptionResponse = try await perform(request)
        return response.text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func structureTranscript(_ transcript: String, createdAt: Date = .now) async throws -> StructuredNote {
        let trimmed = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw AIPipelineError.emptyTranscript
        }

        let apiKey = try requireAPIKey()
        var request = URLRequest(url: configuration.baseURL.appendingPathComponent("chat/completions"))
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let payload = ChatCompletionRequest(
            model: configuration.structuringModel,
            messages: [
                .init(role: "developer", content: Self.structuringSystemPrompt),
                .init(role: "user", content: "Created at: \(createdAt.formatted(date: .abbreviated, time: .shortened))\n\nTranscript:\n\(trimmed)")
            ],
            temperature: 0.2
        )
        request.httpBody = try JSONEncoder().encode(payload)

        let response: ChatCompletionResponse = try await perform(request)
        guard let markdown = response.choices.first?.message.content.trimmingCharacters(in: .whitespacesAndNewlines),
              !markdown.isEmpty else {
            throw AIPipelineError.invalidResponse
        }

        return StructuredNote(
            title: Self.extractTitle(from: markdown),
            summary: Self.extractSection("Summary", from: markdown),
            actionItems: Self.extractBullets(section: "Action Items", from: markdown),
            markdown: markdown,
            rawTranscript: trimmed
        )
    }

    func embedding(for text: String) async throws -> [Float] {
        let apiKey = try requireAPIKey()
        var request = URLRequest(url: configuration.baseURL.appendingPathComponent("embeddings"))
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let payload = EmbeddingRequest(
            model: configuration.embeddingModel,
            input: text,
            encodingFormat: "float"
        )
        request.httpBody = try JSONEncoder().encode(payload)

        let response: EmbeddingResponse = try await perform(request)
        guard let vector = response.data.first?.embedding else {
            throw AIPipelineError.invalidResponse
        }
        return vector
    }

    private func requireAPIKey() throws -> String {
        guard let apiKey = configuration.apiKey, !apiKey.isEmpty else {
            throw AIPipelineError.missingAPIKey
        }
        return apiKey
    }

    private func perform<T: Decodable>(_ request: URLRequest) async throws -> T {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw AIPipelineError.invalidResponse
        }
        return try decoder.decode(T.self, from: data)
    }
}

private extension OpenAIService {
    static let structuringSystemPrompt = """
    You transform messy voice transcripts into concise Markdown notes.

    Requirements:
    - Remove filler words and repeated false starts.
    - Preserve concrete facts, names, dates, code terms, and decisions.
    - Do not invent details.
    - Return Markdown only with this exact structure:
      # Title
      ## Summary
      A short paragraph.
      ## Action Items
      - Action item or "- None"
      ## Raw Transcript
      <details>
      <summary>Show transcript</summary>

      Original transcript text.

      </details>
    """

    static func extractTitle(from markdown: String) -> String {
        markdown
            .split(separator: "\n")
            .first { $0.hasPrefix("# ") }
            .map { String($0.dropFirst(2)).trimmingCharacters(in: .whitespacesAndNewlines) }
            ?? "Voice Note"
    }

    static func extractSection(_ title: String, from markdown: String) -> String {
        guard let range = markdown.range(of: "## \(title)") else { return "" }
        let remaining = markdown[range.upperBound...]
        let end = remaining.range(of: "\n## ")?.lowerBound ?? remaining.endIndex
        return remaining[..<end].trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func extractBullets(section: String, from markdown: String) -> [String] {
        extractSection(section, from: markdown)
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.hasPrefix("- ") }
            .map { String($0.dropFirst(2)) }
    }
}

private struct TranscriptionResponse: Decodable {
    var text: String
}

private struct ChatCompletionRequest: Encodable {
    var model: String
    var messages: [Message]
    var temperature: Double

    struct Message: Encodable {
        var role: String
        var content: String
    }
}

private struct ChatCompletionResponse: Decodable {
    var choices: [Choice]

    struct Choice: Decodable {
        var message: Message
    }

    struct Message: Decodable {
        var content: String
    }
}

private struct EmbeddingRequest: Encodable {
    var model: String
    var input: String
    var encodingFormat: String

    enum CodingKeys: String, CodingKey {
        case model
        case input
        case encodingFormat = "encoding_format"
    }
}

private struct EmbeddingResponse: Decodable {
    var data: [EmbeddingData]

    struct EmbeddingData: Decodable {
        var embedding: [Float]
    }
}

private extension Data {
    mutating func appendMultipartField(name: String, value: String, boundary: String) {
        append("--\(boundary)\r\n".data(using: .utf8)!)
        append("Content-Disposition: form-data; name=\"\(name)\"\r\n\r\n".data(using: .utf8)!)
        append("\(value)\r\n".data(using: .utf8)!)
    }

    mutating func appendMultipartFile(
        name: String,
        fileName: String,
        mimeType: String,
        fileURL: URL,
        boundary: String
    ) throws {
        append("--\(boundary)\r\n".data(using: .utf8)!)
        append("Content-Disposition: form-data; name=\"\(name)\"; filename=\"\(fileName)\"\r\n".data(using: .utf8)!)
        append("Content-Type: \(mimeType)\r\n\r\n".data(using: .utf8)!)
        append(try Data(contentsOf: fileURL))
        append("\r\n".data(using: .utf8)!)
    }
}
