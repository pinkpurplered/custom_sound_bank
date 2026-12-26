import SwiftUI

struct RecordNoteSheet: View {
    @EnvironmentObject private var appModel: AppModel
    @Environment(\.dismiss) private var dismiss
    @StateObject private var recorder = NoteRecorder()

    @State private var name = "Recorded Sound"
    @State private var rootNote: UInt8 = PitchShiftGenerator.defaultRootNote
    @State private var recordingURL: URL?
    @State private var isGenerating = false
    @State private var errorMessage: String?
    @State private var permissionDenied = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Record one note. The app pitch-shifts that recording across the keyboard so you can play it at other pitches. This is a sampled recording, not a modeled piano.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Recording") {
                    HStack {
                        Text(recorder.isRecording ? "Recording…" : (recordingURL == nil ? "Ready" : "Recorded"))
                        Spacer()
                        Text(String(format: "%.1fs", recorder.isRecording ? recorder.elapsed : 0))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }

                    if recorder.isRecording {
                        Button("Stop", role: .destructive) {
                            recordingURL = recorder.stop()
                            restorePlayback()
                        }
                    } else {
                        Button(recordingURL == nil ? "Record" : "Record Again") {
                            Task { await startRecording() }
                        }
                    }
                }

                Section("Pitch of this recording") {
                    Picker("Root pitch", selection: $rootNote) {
                        ForEach(0..<128, id: \.self) { note in
                            Text(MIDIUtilities.noteName(for: UInt8(note))).tag(UInt8(note))
                        }
                    }
                    Text("Defaults to middle C if you do not choose another pitch.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Name") {
                    TextField("Sound name", text: $name)
                }

                if isGenerating {
                    Section {
                        ProgressView("Generating other pitches…")
                    }
                }
            }
            .navigationTitle("Record a Note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if recorder.isRecording {
                            _ = recorder.stop()
                            restorePlayback()
                        }
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Generate Pitches") {
                        Task { await save() }
                    }
                    .disabled(recordingURL == nil || recorder.isRecording || isGenerating)
                }
            }
            .alert("Could Not Record", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
            .alert("Microphone Access Needed", isPresented: $permissionDenied) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Allow microphone access to record a note.")
            }
        }
    }

    private func startRecording() async {
        let granted = await recorder.requestPermission()
        guard granted else {
            permissionDenied = true
            return
        }
        do {
            appModel.audioEngine.stop()
            recordingURL = try recorder.start()
        } catch {
            errorMessage = error.localizedDescription
            restorePlayback()
        }
    }

    private func save() async {
        guard let recordingURL else { return }
        isGenerating = true
        defer { isGenerating = false }
        do {
            try await appModel.saveRecordedSound(
                name: name,
                rootNote: rootNote,
                recordingURL: recordingURL
            )
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func restorePlayback() {
        appModel.recoverAudio()
        appModel.applyActiveLiveSetSelection()
    }
}

struct RecordedSoundEditor: View {
    @EnvironmentObject private var appModel: AppModel
    @Environment(\.dismiss) private var dismiss
    let recorded: RecordedSampleSound
    @State private var name: String
    @State private var errorMessage: String?

    init(recorded: RecordedSampleSound) {
        self.recorded = recorded
        _name = State(initialValue: recorded.name)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Recorded sound name", text: $name)
                }
                Section("Root pitch") {
                    Text(MIDIUtilities.noteName(for: recorded.rootMIDINote))
                }
            }
            .navigationTitle("Edit Recorded Sound")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        do {
                            try appModel.renameRecordedSound(id: recorded.id, name: name)
                            dismiss()
                        } catch {
                            errorMessage = error.localizedDescription
                        }
                    }
                }
            }
            .alert("Could Not Save", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }
}
