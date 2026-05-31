# Step 1 Data Model Schema

These SwiftData models are designed for local-first storage and later CloudKit mapping. Each model uses a stable `id` string for cross-device identity, plus `SyncMetadata` for record state, CloudKit identifiers, versioning, conflict state, and last writer information. The models intentionally avoid SwiftData uniqueness constraints because CloudKit-backed SwiftData stores do not support every local-only schema feature.

## Note

Primary Markdown-centric note record.

```json
{
  "@context": "https://schema.org",
  "@type": "DigitalDocument",
  "id": "uuid",
  "title": "Auto-generated or user title",
  "markdownBody": "# Title\n\n## Summary\n...",
  "rawTranscript": "Original speech transcript",
  "summary": "Short generated summary",
  "folderPath": "/Work/AI",
  "tags": ["ios", "architecture"],
  "source": "voiceCapture",
  "processingState": "structured",
  "createdAt": "2026-05-31T00:00:00Z",
  "updatedAt": "2026-05-31T00:00:00Z"
}
```

## AudioChunk

Audio asset metadata for lock-screen and long-running voice capture. Audio bytes should live on disk locally and map to CloudKit assets remotely.

```json
{
  "id": "uuid",
  "noteID": "note-uuid",
  "fileName": "voice-20260531-0001.m4a",
  "localFileURL": "Application Support/Audio/voice-20260531-0001.m4a",
  "codec": "m4a",
  "sampleRate": 44100,
  "channelCount": 1,
  "durationSeconds": 43.2,
  "sequenceIndex": 0,
  "state": "queuedForUpload"
}
```

## MemoryVector

Embedding-backed long-term memory unit extracted from notes.

```json
{
  "id": "uuid",
  "noteID": "note-uuid",
  "title": "Preferred Swift architecture",
  "content": "User prefers protocol-based exporters with one implementation per target.",
  "kind": "preference",
  "visibility": "exportable",
  "embeddingMetadata": {
    "provider": "openai",
    "model": "text-embedding-3-small",
    "dimensions": 1536
  },
  "clusterID": "ios-ai-exporters",
  "confidence": 0.92,
  "tags": ["ios", "agents"]
}
```

## AgentExportProfile

Configuration for exporting synthesized memories and skills into IDE or agent-specific files.

```json
{
  "id": "uuid",
  "name": "Cursor Rules",
  "target": "cursor",
  "format": "cursorRules",
  "outputPath": ".cursorrules",
  "projectDomain": "General",
  "filter": {
    "includedFolderPaths": [],
    "includedTags": [],
    "includedMemoryKinds": ["insight", "fact", "preference", "skill", "workflow"],
    "minimumConfidence": 0.65,
    "includePrivateMemories": false
  },
  "status": "ready"
}
```

## Cloud Sync Notes

- `SyncMetadata.conflictPolicy` defaults to Last-Write-Wins.
- `SyncMetadata.hasUnresolvedConflict` marks records that require manual diff review.
- `deletedAt` and `pendingDelete` support tombstone-based sync instead of immediate destructive deletes.
- Audio files should be synced as CloudKit assets or Supabase object storage references, not stored inline in the model.
