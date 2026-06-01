import Foundation

struct AgentExportDocument: Equatable, Sendable {
    var target: AgentExportTarget
    var outputPath: String
    var content: String
}

protocol AgentExportRendering: Sendable {
    var target: AgentExportTarget { get }
    func render(notes: [Note], memories: [MemoryVector], profile: AgentExportProfile) throws -> AgentExportDocument
}

final class AgentExporter {
    private let renderers: [AgentExportTarget: AgentExportRendering]

    init(renderers: [AgentExportRendering]) {
        self.renderers = Dictionary(uniqueKeysWithValues: renderers.map { ($0.target, $0) })
    }

    func export(
        notes: [Note],
        memories: [MemoryVector],
        profile: AgentExportProfile
    ) throws -> AgentExportDocument {
        let renderer = renderers[profile.target] ?? JSONMemoryRenderer()
        return try renderer.render(notes: notes, memories: memories, profile: profile)
    }

    static let defaultRenderers: [AgentExportRendering] = [
        ClaudeCodeMemoryRenderer(),
        CursorRulesRenderer(),
        OpenClawYAMLRenderer(),
        CodexSkillsJSONRenderer(),
        JSONMemoryRenderer()
    ]
}

struct ClaudeCodeMemoryRenderer: AgentExportRendering {
    let target: AgentExportTarget = .claudeCode

    func render(notes: [Note], memories: [MemoryVector], profile: AgentExportProfile) throws -> AgentExportDocument {
        var lines: [String] = [
            "# Project Memory",
            "",
            "Domain: \(profile.projectDomain)",
            "",
            "## Stable Preferences"
        ]

        append(memories: memories, kinds: [.preference, .fact], to: &lines)
        lines.append(contentsOf: ["", "## Workflows"])
        append(memories: memories, kinds: [.workflow, .skill], to: &lines)
        lines.append(contentsOf: ["", "## Source Notes"])
        lines.append(contentsOf: notes.prefix(20).map { "- \($0.title): \($0.summary ?? $0.markdownBody.prefix(160))" })

        return AgentExportDocument(target: target, outputPath: profile.outputPath, content: lines.joined(separator: "\n"))
    }

    private func append(memories: [MemoryVector], kinds: Set<MemoryKind>, to lines: inout [String]) {
        let filtered = memories.filter { kinds.contains($0.kind) }
        if filtered.isEmpty {
            lines.append("- None captured yet.")
        } else {
            lines.append(contentsOf: filtered.map { "- **\($0.title)**: \($0.content)" })
        }
    }
}

struct CursorRulesRenderer: AgentExportRendering {
    let target: AgentExportTarget = .cursor

    func render(notes: [Note], memories: [MemoryVector], profile: AgentExportProfile) throws -> AgentExportDocument {
        var lines = [
            "# Cursor Project Rules",
            "",
            "You are working in the \(profile.projectDomain) domain.",
            "Use the following durable project context and preferences.",
            "",
            "## Code Preferences"
        ]
        lines.append(contentsOf: memories.filter { $0.kind == .preference }.map { "- \($0.content)" })
        lines.append(contentsOf: ["", "## Workflows"])
        lines.append(contentsOf: memories.filter { $0.kind == .workflow || $0.kind == .skill }.map { "- \($0.title): \($0.content)" })
        lines.append(contentsOf: ["", "## Recent Context"])
        lines.append(contentsOf: notes.prefix(12).map { "- \($0.title)" })
        return AgentExportDocument(target: target, outputPath: profile.outputPath, content: lines.joined(separator: "\n"))
    }
}

struct OpenClawYAMLRenderer: AgentExportRendering {
    let target: AgentExportTarget = .openClaw

    func render(notes: [Note], memories: [MemoryVector], profile: AgentExportProfile) throws -> AgentExportDocument {
        var lines = [
            "version: 1",
            "domain: \"\(profile.projectDomain.yamlEscaped)\"",
            "skills:"
        ]

        let skills = memories.filter { [.skill, .workflow, .codeSnippet].contains($0.kind) }
        if skills.isEmpty {
            lines.append("  []")
        } else {
            for memory in skills {
                lines.append("  - id: \"\(memory.id.yamlEscaped)\"")
                lines.append("    name: \"\(memory.title.yamlEscaped)\"")
                lines.append("    kind: \"\(memory.kind.rawValue)\"")
                lines.append("    confidence: \(memory.confidence)")
                lines.append("    description: \"\(memory.content.yamlEscaped)\"")
                lines.append("    tags: [\(memory.tags.map { "\"\($0.yamlEscaped)\"" }.joined(separator: ", "))]")
            }
        }

        return AgentExportDocument(target: target, outputPath: profile.outputPath, content: lines.joined(separator: "\n"))
    }
}

struct CodexSkillsJSONRenderer: AgentExportRendering {
    let target: AgentExportTarget = .codex

    func render(notes: [Note], memories: [MemoryVector], profile: AgentExportProfile) throws -> AgentExportDocument {
        let tools = memories
            .filter { [.skill, .workflow].contains($0.kind) }
            .map { memory in
                OpenAIToolSpec(
                    name: memory.title.slugifiedIdentifier,
                    description: memory.content,
                    parameters: .object(
                        properties: [
                            "input": .string(description: "User input for this workflow")
                        ],
                        required: ["input"]
                    )
                )
            }
        let data = try JSONEncoder.pretty.encode(["tools": tools])
        return AgentExportDocument(
            target: target,
            outputPath: profile.outputPath,
            content: String(decoding: data, as: UTF8.self)
        )
    }
}

struct JSONMemoryRenderer: AgentExportRendering {
    let target: AgentExportTarget = .custom

    func render(notes: [Note], memories: [MemoryVector], profile: AgentExportProfile) throws -> AgentExportDocument {
        let payload = JSONMemoryExport(
            domain: profile.projectDomain,
            notes: notes.map { .init(id: $0.id, title: $0.title, summary: $0.summary) },
            memories: memories.map { .init(id: $0.id, title: $0.title, content: $0.content, kind: $0.kind.rawValue, confidence: $0.confidence) }
        )
        let data = try JSONEncoder.pretty.encode(payload)
        return AgentExportDocument(
            target: profile.target,
            outputPath: profile.outputPath,
            content: String(decoding: data, as: UTF8.self)
        )
    }
}

private struct JSONMemoryExport: Encodable {
    var domain: String
    var notes: [NoteSummary]
    var memories: [MemorySummary]

    struct NoteSummary: Encodable {
        var id: String
        var title: String
        var summary: String?
    }

    struct MemorySummary: Encodable {
        var id: String
        var title: String
        var content: String
        var kind: String
        var confidence: Double
    }
}

private struct OpenAIToolSpec: Encodable {
    var type = "function"
    var function: FunctionDefinition

    init(name: String, description: String, parameters: JSONSchema) {
        self.function = FunctionDefinition(name: name, description: description, parameters: parameters)
    }

    struct FunctionDefinition: Encodable {
        var name: String
        var description: String
        var parameters: JSONSchema
    }
}

private indirect enum JSONSchema: Encodable {
    case object(properties: [String: JSONSchema], required: [String])
    case string(description: String)

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .object(let properties, let required):
            try container.encode("object", forKey: .type)
            try container.encode(properties, forKey: .properties)
            try container.encode(required, forKey: .required)
        case .string(let description):
            try container.encode("string", forKey: .type)
            try container.encode(description, forKey: .description)
        }
    }

    private enum CodingKeys: String, CodingKey {
        case type
        case properties
        case required
        case description
    }
}

private extension JSONEncoder {
    static var pretty: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}

private extension String {
    var yamlEscaped: String {
        replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: "\\n")
    }

    var slugifiedIdentifier: String {
        let lowered = lowercased()
        let allowed = lowered.map { character -> Character in
            character.isLetter || character.isNumber ? character : "_"
        }
        let collapsed = String(allowed).split(separator: "_").joined(separator: "_")
        return collapsed.isEmpty ? "run_workflow" : collapsed
    }
}
