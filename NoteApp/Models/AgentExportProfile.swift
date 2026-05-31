import Foundation
import SwiftData

public enum AgentExportTarget: String, Codable, CaseIterable, Sendable {
    case claudeCode
    case cursor
    case openClaw
    case codex
    case custom
}

public enum AgentExportFormat: String, Codable, CaseIterable, Sendable {
    case markdown
    case cursorRules
    case yaml
    case json
}

public enum AgentExportStatus: String, Codable, CaseIterable, Sendable {
    case draft
    case ready
    case exporting
    case exported
    case failed
}

public struct ExportFilter: Codable, Hashable, Sendable {
    public var includedFolderPaths: [String]
    public var includedTags: [String]
    public var includedMemoryKinds: [MemoryKind]
    public var minimumConfidence: Double
    public var includePrivateMemories: Bool

    public init(
        includedFolderPaths: [String] = [],
        includedTags: [String] = [],
        includedMemoryKinds: [MemoryKind] = MemoryKind.allCases,
        minimumConfidence: Double = 0.65,
        includePrivateMemories: Bool = false
    ) {
        self.includedFolderPaths = includedFolderPaths
        self.includedTags = includedTags
        self.includedMemoryKinds = includedMemoryKinds
        self.minimumConfidence = minimumConfidence
        self.includePrivateMemories = includePrivateMemories
    }
}

@Model
public final class AgentExportProfile {
    public var id: String = UUID().uuidString
    public var name: String = ""
    public var targetRawValue: String = AgentExportTarget.custom.rawValue
    public var formatRawValue: String = AgentExportFormat.json.rawValue
    public var outputPath: String = ""
    public var projectDomain: String = "General"
    public var filter: ExportFilter = ExportFilter()
    public var statusRawValue: String = AgentExportStatus.draft.rawValue
    public var lastExportedAt: Date?
    public var lastExportedChecksum: String?
    public var syncMetadata: SyncMetadata = SyncMetadata()
    public var createdAt: Date = Date()
    public var updatedAt: Date = Date()

    public init(
        id: String = UUID().uuidString,
        name: String,
        target: AgentExportTarget,
        format: AgentExportFormat,
        outputPath: String,
        projectDomain: String = "General",
        filter: ExportFilter = ExportFilter(),
        status: AgentExportStatus = .draft,
        lastExportedAt: Date? = nil,
        lastExportedChecksum: String? = nil,
        syncMetadata: SyncMetadata = SyncMetadata(),
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.targetRawValue = target.rawValue
        self.formatRawValue = format.rawValue
        self.outputPath = outputPath
        self.projectDomain = projectDomain
        self.filter = filter
        self.statusRawValue = status.rawValue
        self.lastExportedAt = lastExportedAt
        self.lastExportedChecksum = lastExportedChecksum
        self.syncMetadata = syncMetadata
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public extension AgentExportProfile {
    var target: AgentExportTarget {
        get { AgentExportTarget(rawValue: targetRawValue) ?? .custom }
        set { targetRawValue = newValue.rawValue }
    }

    var format: AgentExportFormat {
        get { AgentExportFormat(rawValue: formatRawValue) ?? .json }
        set { formatRawValue = newValue.rawValue }
    }

    var status: AgentExportStatus {
        get { AgentExportStatus(rawValue: statusRawValue) ?? .draft }
        set { statusRawValue = newValue.rawValue }
    }

    static let claudeCodeDefault = AgentExportProfile(
        name: "Claude Code Memory",
        target: .claudeCode,
        format: .markdown,
        outputPath: ".claudecode/memory.md"
    )

    static let cursorDefault = AgentExportProfile(
        name: "Cursor Rules",
        target: .cursor,
        format: .cursorRules,
        outputPath: ".cursorrules"
    )

    static let openClawDefault = AgentExportProfile(
        name: "OpenClaw Skills",
        target: .openClaw,
        format: .yaml,
        outputPath: "config/agents/skills.yaml"
    )

    static let codexDefault = AgentExportProfile(
        name: "Codex Skills",
        target: .codex,
        format: .json,
        outputPath: "skills.json"
    )
}
