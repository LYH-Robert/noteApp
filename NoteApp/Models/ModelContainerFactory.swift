import Foundation
import SwiftData

@MainActor
public enum ModelContainerFactory {
    public static func makeLocalContainer(
        inMemory: Bool = false
    ) throws -> ModelContainer {
        let schema = Schema([
            Note.self,
            AudioChunk.self,
            MemoryVector.self,
            AgentExportProfile.self
        ])

        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: inMemory,
            allowsSave: true
        )

        return try ModelContainer(for: schema, configurations: [configuration])
    }
}
