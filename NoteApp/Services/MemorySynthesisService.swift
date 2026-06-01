import Foundation

@MainActor
final class MemorySynthesisService {
    private let embeddingGenerator: EmbeddingGenerator

    init(embeddingGenerator: EmbeddingGenerator) {
        self.embeddingGenerator = embeddingGenerator
    }

    func synthesizeCandidateMemories(from notes: [Note]) async throws -> [MemoryVector] {
        var memories: [MemoryVector] = []
        for note in notes where !note.markdownBody.isEmpty {
            let candidates = Self.extractHeuristicCandidates(from: note)
            for candidate in candidates {
                let embedding = try await embeddingGenerator.embedding(for: candidate.content)
                memories.append(
                    MemoryVector(
                        noteID: note.id,
                        title: candidate.title,
                        content: candidate.content,
                        kind: candidate.kind,
                        visibility: .projectScoped,
                        embedding: embedding,
                        embeddingMetadata: EmbeddingMetadata(dimensions: embedding.count),
                        clusterID: candidate.clusterID,
                        confidence: candidate.confidence,
                        tags: note.tags,
                        note: note
                    )
                )
            }
        }
        return memories
    }

    private static func extractHeuristicCandidates(from note: Note) -> [CandidateMemory] {
        let lines = note.markdownBody
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }

        return lines.compactMap { line in
            let lowercased = line.lowercased()
            if lowercased.contains("prefer") || lowercased.contains("preference") {
                return CandidateMemory(title: note.title, content: line.trimmedBullet, kind: .preference, clusterID: "preferences", confidence: 0.72)
            }
            if lowercased.contains("workflow") || lowercased.contains("step") {
                return CandidateMemory(title: note.title, content: line.trimmedBullet, kind: .workflow, clusterID: "workflows", confidence: 0.70)
            }
            if lowercased.contains("remember") || lowercased.contains("fact") {
                return CandidateMemory(title: note.title, content: line.trimmedBullet, kind: .fact, clusterID: "facts", confidence: 0.68)
            }
            return nil
        }
    }
}

private struct CandidateMemory {
    var title: String
    var content: String
    var kind: MemoryKind
    var clusterID: String
    var confidence: Double
}

private extension String {
    var trimmedBullet: String {
        trimmingCharacters(in: CharacterSet(charactersIn: "-* ").union(.whitespacesAndNewlines))
    }
}
