import SwiftUI

struct NoteListView: View {
    @Environment(AppServices.self) private var services
    @Bindable var viewModel: NotesViewModel

    var body: some View {
        NavigationSplitView {
            List {
                ForEach(viewModel.notes, id: \.id) { note in
                    Button {
                        viewModel.selectedNote = note
                    } label: {
                        NoteRow(note: note)
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(
                        viewModel.selectedNote?.id == note.id
                            ? Color.accentColor.opacity(0.12)
                            : Color.clear
                    )
                }
                .onDelete(perform: delete)
            }
            .navigationTitle("Notes")
            .searchable(text: $viewModel.searchText, prompt: "Search notes")
            .onChange(of: viewModel.searchText) {
                viewModel.loadNotes()
            }
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        viewModel.createNote()
                    } label: {
                        Image(systemName: "square.and.pencil")
                    }
                    .accessibilityLabel("New note")

                    Button {
                        Task { await viewModel.syncNow() }
                    } label: {
                        if viewModel.isSyncing {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.triangle.2.circlepath")
                        }
                    }
                    .accessibilityLabel("Sync")
                }
            }
            .overlay {
                if viewModel.notes.isEmpty && !viewModel.isLoading {
                    ContentUnavailableView(
                        "No Notes",
                        systemImage: "note.text",
                        description: Text("Create a note or record your first voice capture.")
                    )
                }
            }
        } detail: {
            if let note = viewModel.selectedNote {
                NoteDetailView(
                    viewModel: NoteDetailViewModel(
                        note: note,
                        repository: services.noteRepository
                    )
                )
                .id(note.id)
            } else {
                ContentUnavailableView(
                    "Select a Note",
                    systemImage: "sidebar.left",
                    description: Text("Choose a note from the list.")
                )
            }
        }
        .task {
            viewModel.loadNotes()
        }
        .alert("Notes Error", isPresented: errorBinding) {
            Button("OK") {
                viewModel.errorMessage = nil
            }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )
    }

    private func delete(offsets: IndexSet) {
        guard let index = offsets.first else { return }
        viewModel.selectedNote = viewModel.notes[index]
        viewModel.deleteSelectedNote()
    }
}

private struct NoteRow: View {
    let note: Note

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(note.title)
                .font(.headline)
                .lineLimit(1)

            Text(note.summary ?? note.markdownBody)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)

            HStack(spacing: 6) {
                Label(note.source.rawValue, systemImage: note.source == .voiceCapture ? "waveform" : "doc.text")
                    .font(.caption2)
                    .foregroundStyle(.secondary)

                ForEach(note.tags.prefix(3), id: \.self) { tag in
                    Text(tag)
                        .font(.caption2)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.thinMaterial, in: Capsule())
                }
            }
        }
        .padding(.vertical, 4)
    }
}
