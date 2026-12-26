import SwiftUI
import UniformTypeIdentifiers

extension UTType {
    static var soundFont: UTType {
        UTType(filenameExtension: "sf2") ?? .data
    }
}

struct UserSoundsSection: View {
    @EnvironmentObject private var appModel: AppModel
    @Binding var previewingID: String?
    var searchText: String = ""

    @State private var showStackEditor = false
    @State private var editingStack: CustomLayerStack?
    @State private var showImporter = false
    @State private var pendingImport: ImportedSoundFont?
    @State private var editingImport: ImportedSoundFont?
    @State private var stackPendingDelete: CustomLayerStack?
    @State private var importPendingDelete: ImportedSoundFont?
    @State private var showRecorder = false
    @State private var editingRecorded: RecordedSampleSound?
    @State private var recordedPendingDelete: RecordedSampleSound?

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
    ]

    private var filteredStacks: [CustomLayerStack] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return appModel.customLayerStacks }
        return appModel.customLayerStacks.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    private var filteredImports: [ImportedSoundFont] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return appModel.importedSoundFonts }
        return appModel.importedSoundFonts.filter {
            $0.name.localizedCaseInsensitiveContains(query)
                || $0.selectedPreset.displayName.localizedCaseInsensitiveContains(query)
        }
    }

    private var filteredRecordings: [RecordedSampleSound] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return appModel.recordedSampleSounds }
        return appModel.recordedSampleSounds.filter {
            $0.name.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "slider.horizontal.3")
                    .foregroundStyle(AppTheme.accent)
                Text("My Sounds")
                    .font(.headline)
                Spacer()
            }

            Text("Build a layer stack from 2 to 4 bundled instruments, import your own .sf2 file, or record one note and play it at other pitches.")
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                Button {
                    editingStack = nil
                    showStackEditor = true
                } label: {
                    Label("New Layer Stack", systemImage: "square.stack.3d.up")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(AppTheme.accent)

                Button {
                    showImporter = true
                } label: {
                    Label("Import .sf2", systemImage: "square.and.arrow.down")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(AppTheme.accent)
            }

            Button {
                showRecorder = true
            } label: {
                Label("Record a Note", systemImage: "mic.fill")
                    .font(.caption.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(AppTheme.accent)

            if filteredStacks.isEmpty && filteredImports.isEmpty && filteredRecordings.isEmpty {
                Text(searchText.isEmpty ? "No custom sounds yet." : "No matching custom sounds.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if !filteredStacks.isEmpty {
                Text("Layer Stacks")
                    .font(.subheadline.weight(.semibold))
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(filteredStacks) { stack in
                        userSoundCard(
                            pad: stack.asPad(),
                            subtitle: "\(stack.layers.count) layers",
                            onEdit: {
                                editingStack = stack
                                showStackEditor = true
                            },
                            onDelete: { stackPendingDelete = stack }
                        )
                    }
                }
            }

            if !filteredImports.isEmpty {
                Text("Imported SoundFonts")
                    .font(.subheadline.weight(.semibold))
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(filteredImports) { imported in
                        userSoundCard(
                            pad: imported.asPad(),
                            subtitle: imported.selectedPreset.displayName,
                            onEdit: { editingImport = imported },
                            onDelete: { importPendingDelete = imported }
                        )
                    }
                }
            }

            if !filteredRecordings.isEmpty {
                Text("Recorded Sounds")
                    .font(.subheadline.weight(.semibold))
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(filteredRecordings) { recorded in
                        userSoundCard(
                            pad: recorded.asPad(),
                            subtitle: "Root \(MIDIUtilities.noteName(for: recorded.rootMIDINote))",
                            onEdit: { editingRecorded = recorded },
                            onDelete: { recordedPendingDelete = recorded }
                        )
                    }
                }
            }
        }
        .sheet(isPresented: $showStackEditor) {
            CustomLayerStackEditor(existing: editingStack)
                .environmentObject(appModel)
                .id(editingStack?.id.uuidString ?? "new-stack")
        }
        .sheet(item: $pendingImport) { imported in
            ImportedPresetPicker(imported: imported)
                .environmentObject(appModel)
        }
        .sheet(item: $editingImport) { imported in
            ImportedSoundEditor(imported: imported)
                .environmentObject(appModel)
        }
        .sheet(isPresented: $showRecorder) {
            RecordNoteSheet()
                .environmentObject(appModel)
        }
        .sheet(item: $editingRecorded) { recorded in
            RecordedSoundEditor(recorded: recorded)
                .environmentObject(appModel)
        }
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: [.soundFont, .data],
            allowsMultipleSelection: false
        ) { result in
            handleImport(result)
        }
        .alert("Delete Layer Stack?", isPresented: Binding(
            get: { stackPendingDelete != nil },
            set: { if !$0 { stackPendingDelete = nil } }
        )) {
            Button("Delete", role: .destructive) {
                if let stack = stackPendingDelete {
                    appModel.deleteCustomLayerStack(id: stack.id)
                }
                stackPendingDelete = nil
            }
            Button("Cancel", role: .cancel) { stackPendingDelete = nil }
        } message: {
            Text(stackPendingDelete?.name ?? "")
        }
        .alert("Delete Imported Sound?", isPresented: Binding(
            get: { importPendingDelete != nil },
            set: { if !$0 { importPendingDelete = nil } }
        )) {
            Button("Delete", role: .destructive) {
                if let imported = importPendingDelete {
                    appModel.deleteImportedSoundFont(id: imported.id)
                }
                importPendingDelete = nil
            }
            Button("Cancel", role: .cancel) { importPendingDelete = nil }
        } message: {
            Text(importPendingDelete?.name ?? "")
        }
        .alert("Delete Recorded Sound?", isPresented: Binding(
            get: { recordedPendingDelete != nil },
            set: { if !$0 { recordedPendingDelete = nil } }
        )) {
            Button("Delete", role: .destructive) {
                if let recorded = recordedPendingDelete {
                    appModel.deleteRecordedSound(id: recorded.id)
                }
                recordedPendingDelete = nil
            }
            Button("Cancel", role: .cancel) { recordedPendingDelete = nil }
        } message: {
            Text(recordedPendingDelete?.name ?? "")
        }
        .alert("Could Not Use SoundFont", isPresented: Binding(
            get: { appModel.userSoundError != nil },
            set: { if !$0 { appModel.userSoundError = nil } }
        )) {
            Button("OK", role: .cancel) { appModel.userSoundError = nil }
        } message: {
            Text(appModel.userSoundError ?? "")
        }
    }

    private func userSoundCard(
        pad: BundledPad,
        subtitle: String,
        onEdit: @escaping () -> Void,
        onDelete: @escaping () -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SamplePadCard(
                title: pad.displayName,
                subtitle: subtitle,
                icon: pad.isLayered ? "square.stack.3d.up" : "waveform",
                color: AppTheme.accent,
                isSelected: appModel.isPadSelected(pad),
                isFavorite: appModel.isFavorite(pad: pad),
                isPreviewing: previewingID == pad.id,
                onFavoriteToggle: { appModel.toggleFavorite(pad: pad) },
                onSelect: { appModel.selectBundledPad(pad) },
                onPreview: {
                    previewingID = pad.id
                    appModel.previewBundledPad(pad)
                    Task {
                        try? await Task.sleep(for: .seconds(1.3))
                        if previewingID == pad.id {
                            previewingID = nil
                        }
                    }
                }
            )

            HStack {
                Button("Edit", action: onEdit)
                    .font(.caption.weight(.semibold))
                Spacer()
                Button("Delete", role: .destructive, action: onDelete)
                    .font(.caption.weight(.semibold))
            }
            .padding(.horizontal, 4)
        }
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .failure(let error):
            appModel.userSoundError = error.localizedDescription
        case .success(let urls):
            guard let url = urls.first else { return }
            do {
                let imported = try appModel.importSoundFont(from: url)
                if imported.presets.count > 1 {
                    pendingImport = imported
                }
            } catch {
                appModel.userSoundError = error.localizedDescription
            }
        }
    }
}

struct CustomLayerStackEditor: View {
    @EnvironmentObject private var appModel: AppModel
    @Environment(\.dismiss) private var dismiss

    let existing: CustomLayerStack?

    @State private var name = ""
    @State private var layers: [CustomLayer] = [
        CustomLayer(padID: "piano_grand", volume: 1.0),
        CustomLayer(padID: "strings_ensemble", volume: 0.65),
    ]
    @State private var errorMessage: String?
    @State private var pickingLayerIndex: Int?

    private var instruments: [BundledPad] {
        UserSoundLibrary.layerableInstruments()
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Layer stack name", text: $name)
                }

                Section {
                    ForEach(layers.indices, id: \.self) { index in
                        VStack(alignment: .leading, spacing: 8) {
                            Button {
                                pickingLayerIndex = index
                            } label: {
                                HStack {
                                    Text("Layer \(index + 1)")
                                    Spacer()
                                    Text(instrumentName(for: layers[index].padID))
                                        .foregroundStyle(.secondary)
                                    Image(systemName: "chevron.right")
                                        .font(.caption)
                                        .foregroundStyle(.tertiary)
                                }
                            }
                            .foregroundStyle(.primary)

                            HStack {
                                Text("Volume")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Slider(
                                    value: Binding(
                                        get: { layers[index].volume },
                                        set: { layers[index].volume = $0 }
                                    ),
                                    in: 0...1
                                )
                                Text("\(Int(layers[index].volume * 100))")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                                    .frame(width: 28, alignment: .trailing)
                            }

                            if layers.count > UserSoundLibrary.minLayers {
                                Button("Remove Layer", role: .destructive) {
                                    layers.remove(at: index)
                                }
                                .font(.caption)
                            }
                        }
                    }

                    if layers.count < UserSoundLibrary.maxLayers {
                        Button("Add Layer") {
                            let unused = instruments.first { instrument in
                                !layers.contains(where: { $0.padID == instrument.id })
                            }
                            layers.append(CustomLayer(padID: unused?.id ?? "piano_grand", volume: 0.5))
                        }
                    }
                } header: {
                    Text("Layers")
                } footer: {
                    Text("Choose 2 to 4 bundled instruments. Waveforms stay as they are in the built-in banks.")
                }
            }
            .navigationTitle(existing == nil ? "New Layer Stack" : "Edit Layer Stack")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                }
            }
            .onAppear {
                if let existing {
                    name = existing.name
                    layers = existing.layers
                }
            }
            .sheet(isPresented: Binding(
                get: { pickingLayerIndex != nil },
                set: { if !$0 { pickingLayerIndex = nil } }
            )) {
                if let pickingLayerIndex {
                    InstrumentPickerSheet(
                        instruments: instruments.filter { instrument in
                            instrument.id == layers[pickingLayerIndex].padID
                                || !layers.contains(where: { $0.padID == instrument.id })
                        },
                        selectedID: layers[pickingLayerIndex].padID
                    ) { pad in
                        layers[pickingLayerIndex].padID = pad.id
                        self.pickingLayerIndex = nil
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

    private func instrumentName(for padID: String) -> String {
        BundledPad.catalog.first { $0.id == padID }?.displayName ?? padID
    }

    private func save() {
        do {
            try appModel.saveCustomLayerStack(id: existing?.id, name: name, layers: layers)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct InstrumentPickerSheet: View {
    let instruments: [BundledPad]
    let selectedID: String
    let onPick: (BundledPad) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""

    private var filtered: [BundledPad] {
        guard !searchText.isEmpty else { return instruments }
        return instruments.filter { $0.displayName.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        NavigationStack {
            List(filtered) { pad in
                Button {
                    onPick(pad)
                    dismiss()
                } label: {
                    HStack {
                        Text(pad.displayName)
                            .foregroundStyle(.primary)
                        Spacer()
                        if pad.id == selectedID {
                            Image(systemName: "checkmark")
                                .foregroundStyle(AppTheme.accent)
                        }
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Search instruments")
            .navigationTitle("Choose Instrument")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

struct ImportedPresetPicker: View {
    @EnvironmentObject private var appModel: AppModel
    @Environment(\.dismiss) private var dismiss
    let imported: ImportedSoundFont
    @State private var selected: SoundFontPreset

    init(imported: ImportedSoundFont) {
        self.imported = imported
        _selected = State(initialValue: imported.selectedPreset)
    }

    var body: some View {
        NavigationStack {
            List(imported.presets) { preset in
                Button {
                    selected = preset
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(preset.displayName)
                                .foregroundStyle(.primary)
                            Text("Bank \(preset.bank) · Program \(preset.program)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if preset == selected {
                            Image(systemName: "checkmark")
                                .foregroundStyle(AppTheme.accent)
                        }
                    }
                }
            }
            .navigationTitle("Choose Preset")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Use Preset") {
                        try? appModel.selectImportedPreset(id: imported.id, preset: selected)
                        dismiss()
                    }
                }
            }
        }
    }
}

struct ImportedSoundEditor: View {
    @EnvironmentObject private var appModel: AppModel
    @Environment(\.dismiss) private var dismiss
    let imported: ImportedSoundFont
    @State private var name: String
    @State private var selected: SoundFontPreset
    @State private var errorMessage: String?

    init(imported: ImportedSoundFont) {
        self.imported = imported
        _name = State(initialValue: imported.name)
        _selected = State(initialValue: imported.selectedPreset)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Imported sound name", text: $name)
                }
                if imported.presets.count > 1 {
                    Section("Preset") {
                        Picker("Preset", selection: $selected) {
                            ForEach(imported.presets) { preset in
                                Text(preset.displayName).tag(preset)
                            }
                        }
                    }
                } else if let preset = imported.presets.first {
                    Section("Preset") {
                        Text(preset.displayName)
                    }
                }
            }
            .navigationTitle("Edit Imported Sound")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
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

    private func save() {
        do {
            try appModel.renameImportedSoundFont(id: imported.id, name: name)
            if imported.presets.contains(selected) {
                try appModel.selectImportedPreset(id: imported.id, preset: selected)
            }
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
