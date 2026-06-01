import SwiftUI

struct RecordingView: View {
    @Bindable var viewModel: RecordingViewModel

    var body: some View {
        VStack(spacing: 28) {
            Spacer()

            ZStack {
                Circle()
                    .fill(viewModel.isRecording ? Color.red.opacity(0.16) : Color.accentColor.opacity(0.12))
                    .frame(width: 220, height: 220)

                Image(systemName: viewModel.isRecording ? "stop.fill" : "mic.fill")
                    .font(.system(size: 72, weight: .semibold))
                    .foregroundStyle(viewModel.isRecording ? .red : .accent)
            }

            VStack(spacing: 8) {
                Text(viewModel.statusText)
                    .font(.title3.weight(.semibold))

                if viewModel.isProcessing {
                    ProgressView("Structuring note")
                } else if let note = viewModel.activeNote {
                    Text(note.title)
                        .foregroundStyle(.secondary)
                } else {
                    Text("Tap once to capture a voice note.")
                        .foregroundStyle(.secondary)
                }
            }

            Button {
                Task {
                    if viewModel.isRecording {
                        await viewModel.stopAndProcess()
                    } else {
                        await viewModel.start()
                    }
                }
            } label: {
                Label(
                    viewModel.isRecording ? "Stop Recording" : "Start Recording",
                    systemImage: viewModel.isRecording ? "stop.circle.fill" : "record.circle"
                )
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(viewModel.isProcessing)

            Spacer()
        }
        .padding(24)
        .navigationTitle("Record")
        .alert("Recording Error", isPresented: errorBinding) {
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
}
