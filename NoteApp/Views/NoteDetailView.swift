import SwiftUI

struct NoteDetailView: View {
    @Bindable var viewModel: NoteDetailViewModel
    @FocusState private var focusedField: Field?

    var body: some View {
        Form {
            Section {
                TextField("Title", text: $viewModel.title)
                    .font(.title2.weight(.semibold))
                    .focused($focusedField, equals: .title)

                TextField("Folder", text: $viewModel.folderPath)
                    .textInputAutocapitalization(.never)

                TextField("Tags", text: $viewModel.tagsText)
                    .textInputAutocapitalization(.never)
            }

            Section("Markdown") {
                TextEditor(text: $viewModel.markdownBody)
                    .font(.body.monospaced())
                    .frame(minHeight: 360)
                    .focused($focusedField, equals: .body)
            }

            if let rawTranscript = viewModel.note.rawTranscript, !rawTranscript.isEmpty {
                Section("Raw Transcript") {
                    Text(rawTranscript)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle(viewModel.title.isEmpty ? "Note" : viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    focusedField = nil
                    viewModel.save()
                } label: {
                    if viewModel.isSaving {
                        ProgressView()
                    } else {
                        Image(systemName: "checkmark")
                    }
                }
                .accessibilityLabel("Save note")
            }
        }
        .alert("Save Error", isPresented: errorBinding) {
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

    private enum Field {
        case title
        case body
    }
}
