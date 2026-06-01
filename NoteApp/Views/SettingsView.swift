import SwiftUI

struct SettingsView: View {
    @Bindable var viewModel: SettingsViewModel

    var body: some View {
        List {
            Section("Agent Export") {
                Picker("Target", selection: targetBinding) {
                    Text("Claude Code").tag(AgentExportTarget.claudeCode)
                    Text("Cursor").tag(AgentExportTarget.cursor)
                    Text("OpenClaw").tag(AgentExportTarget.openClaw)
                    Text("Codex").tag(AgentExportTarget.codex)
                    Text("Custom").tag(AgentExportTarget.custom)
                }

                LabeledContent("Output", value: viewModel.selectedProfile.outputPath)
                LabeledContent("Format", value: viewModel.selectedProfile.format.rawValue)

                Button {
                    viewModel.previewExport()
                } label: {
                    Label("Preview Export", systemImage: "doc.text.magnifyingglass")
                }

                Button {
                    Task { await viewModel.synthesizeMemories() }
                } label: {
                    if viewModel.isGeneratingMemories {
                        ProgressView()
                    } else {
                        Label("Synthesize Memories", systemImage: "brain.head.profile")
                    }
                }
            }

            if let preview = viewModel.exportPreview {
                Section("Preview") {
                    LabeledContent("Path", value: preview.outputPath)

                    ScrollView(.horizontal) {
                        Text(preview.content)
                            .font(.footnote.monospaced())
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(minHeight: 260)
                }
            }

            Section("AI Configuration") {
                Text("Set `OPENAI_API_KEY` in Info.plist or inject a secure key provider before using transcription, structuring, and embeddings.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Settings")
        .alert("Settings Error", isPresented: errorBinding) {
            Button("OK") {
                viewModel.errorMessage = nil
            }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private var targetBinding: Binding<AgentExportTarget> {
        Binding(
            get: { viewModel.selectedProfile.target },
            set: { viewModel.select(target: $0) }
        )
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )
    }
}
