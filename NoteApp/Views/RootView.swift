import SwiftUI

struct RootView: View {
    @Environment(AppServices.self) private var services

    var body: some View {
        TabView {
            NotesScene(services: services)
                .tabItem {
                    Label("Notes", systemImage: "note.text")
                }

            RecordingScene(services: services)
                .tabItem {
                    Label("Record", systemImage: "waveform")
                }

            SettingsScene(services: services)
                .tabItem {
                    Label("Settings", systemImage: "gearshape")
                }
        }
    }
}

private struct NotesScene: View {
    @State private var viewModel: NotesViewModel

    init(services: AppServices) {
        _viewModel = State(
            initialValue: NotesViewModel(
                repository: services.noteRepository,
                cloudSync: services.cloudSync
            )
        )
    }

    var body: some View {
        NoteListView(viewModel: viewModel)
    }
}

private struct RecordingScene: View {
    @State private var viewModel: RecordingViewModel

    init(services: AppServices) {
        _viewModel = State(
            initialValue: RecordingViewModel(
                repository: services.noteRepository,
                recorder: services.audioRecorder,
                aiPipeline: services.aiPipeline
            )
        )
    }

    var body: some View {
        NavigationStack {
            RecordingView(viewModel: viewModel)
        }
    }
}

private struct SettingsScene: View {
    @State private var viewModel: SettingsViewModel

    init(services: AppServices) {
        _viewModel = State(
            initialValue: SettingsViewModel(
                repository: services.noteRepository,
                exporter: services.agentExporter,
                memorySynthesis: services.memorySynthesis
            )
        )
    }

    var body: some View {
        NavigationStack {
            SettingsView(viewModel: viewModel)
        }
    }
}
