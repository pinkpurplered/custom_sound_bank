import SwiftUI

struct PerformView: View {
    @EnvironmentObject private var appModel: AppModel
    @State private var showSettings = false
    @State private var showAddSound = false
    @State private var didApplyUITestLaunchState = false

    private let gridSpacing: CGFloat = 3
    private let horizontalPadding: CGFloat = 6
    private let wheelColumnWidth: CGFloat = 80

    var body: some View {
        NavigationStack {
            VStack(spacing: 6) {
                LiveSetToolbar { showAddSound = true }
                compactStatusBar

                HStack(spacing: 8) {
                    synthControlsColumn
                        .frame(width: wheelColumnWidth)

                    favoritePadsGrid
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(maxHeight: .infinity)

                voiceVolumeStrip
            }
            .padding(.horizontal, horizontalPadding)
            .padding(.bottom, 4)
            .background(AppTheme.screenBackground)
            .navigationTitle("Live")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: {
                        Image(systemName: "slider.horizontal.3")
                    }
                    .accessibilityIdentifier("liveSettingsButton")
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsSheet().environmentObject(appModel)
            }
            .sheet(isPresented: $showAddSound) {
                AddSoundSheet().environmentObject(appModel)
            }
            .keepScreenAwake()
            .onAppear(perform: applyUITestLaunchState)
        }
    }

    private func applyUITestLaunchState() {
        guard !didApplyUITestLaunchState else { return }
        didApplyUITestLaunchState = true
        if ProcessInfo.processInfo.environment["UITEST_INITIAL_TAB"] == "settings" {
            showSettings = true
        }
    }

    private var synthControlsColumn: some View {
        VStack(spacing: 8) {
            SynthWheelControl(
                title: "Mod",
                value: Binding(
                    get: { appModel.instrumentRouter.modulation },
                    set: { appModel.setModulation($0) }
                ),
                prominent: true
            )
            .frame(maxHeight: .infinity)

            SynthWheelControl(
                title: "Pitch",
                value: Binding(
                    get: { (appModel.instrumentRouter.pitchBend + 1) / 2 },
                    set: { appModel.setPitchBend($0 * 2 - 1) }
                ),
                centerSnap: true,
                prominent: true
            )
            .frame(maxHeight: .infinity)

            TransposeControl(
                semitones: Binding(
                    get: { appModel.settings.transposeSemitones },
                    set: { appModel.updateTransposeSemitones($0) }
                )
            )
            .padding(.horizontal, 2)
        }
    }

    private var voiceVolumeStrip: some View {
        Group {
            if case .bundled(let pad) = appModel.instrumentRouter.selectedInstrument, pad.isLayered {
                VStack(spacing: 6) {
                    InstrumentMasterVolumeRow()
                    LayerVolumeControls(layeredPad: pad)
                }
            } else {
                InstrumentMasterVolumeRow()
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(AppTheme.cardBackground, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var compactStatusBar: some View {
        VStack(spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: midiConnected ? "cable.connector" : "cable.connector.slash")
                    .foregroundStyle(midiConnected ? .green : .secondary)
                    .font(.caption2)

                Text(midiConnected ? (appModel.midiService.connectedSourceName ?? "MIDI") : "No MIDI")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Spacer(minLength: 0)

                Text(appModel.instrumentRouter.selectedInstrument.displayName)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.accent)
                    .lineLimit(1)
            }

            if !midiConnected {
                Button {
                    showSettings = true
                } label: {
                    Label("Tap pads to preview • Open keyboard in Settings", systemImage: "pianokeys")
                        .font(.caption2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
                .foregroundStyle(AppTheme.accent)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
    }

    private var favoritePadsGrid: some View {
        PerformPadsGrid(
            favorites: allFavorites,
            gridSpacing: gridSpacing,
            minCellHeight: 40,
            columnRange: 2...3,
            emptyMessage: "Tap Add Sound to build this live set."
        ) { item in
            favoritePadCell(item)
        }
    }

    @ViewBuilder
    private func favoritePadCell(_ item: FavoritePadItem) -> some View {
        if case .bundled(let pad) = item {
            FavoritePadCell(
                title: pad.displayName,
                color: AppTheme.categoryColor(pad.category),
                isSelected: appModel.isPadSelected(pad),
                volume: appModel.padVolume(for: pad),
                layeredPad: pad.isLayered ? pad : nil,
                onSelect: {
                    if midiConnected {
                        appModel.selectBundledPad(pad)
                    } else {
                        appModel.previewBundledPad(pad)
                    }
                },
                onVolumeChange: { appModel.setPadVolume($0, for: pad) }
            )
        }
    }

    private var allFavorites: [FavoritePadItem] {
        appModel.favoriteBundledPads().map { .bundled($0) }
    }

    private var midiConnected: Bool {
        appModel.midiService.connectedSourceName != nil
    }
}

private struct SettingsSheet: View {
    @EnvironmentObject private var appModel: AppModel
    @EnvironmentObject private var store: StoreKitManager
    @Environment(\.dismiss) private var dismiss
    @State private var showKeyboard = false
    @State private var showProStore = false

    private var midiConnected: Bool {
        appModel.midiService.connectedSourceName != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Audio") {
                    HStack {
                        Text("Master Volume")
                        Slider(
                            value: Binding(
                                get: { appModel.settings.masterVolume },
                                set: { appModel.updateMasterVolume($0) }
                            ),
                            in: 0...1
                        )
                        Text("\(Int(appModel.settings.masterVolume * 100))%")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(width: 40, alignment: .trailing)
                    }
                }

                Section("MIDI") {
                    TransposeControl(
                        semitones: Binding(
                            get: { appModel.settings.transposeSemitones },
                            set: { appModel.updateTransposeSemitones($0) }
                        )
                    )

                    if appModel.midiService.sources.isEmpty {
                        Text("No MIDI sources detected").foregroundStyle(.secondary)
                    } else {
                        Picker("Input Device", selection: Binding(
                            get: { appModel.midiService.sources.first(where: \.isConnected)?.id ?? "" },
                            set: { appModel.midiService.connect(toEndpointID: $0) }
                        )) {
                            ForEach(appModel.midiService.sources) { source in
                                Text(source.name).tag(source.id)
                            }
                        }
                    }

                    Picker("Channel", selection: Binding(
                        get: { Int(appModel.settings.midiChannel) },
                        set: { appModel.updateMIDIChannel(UInt8($0)) }
                    )) {
                        Text("All").tag(0)
                        ForEach(1...16, id: \.self) { Text("\($0)").tag($0) }
                    }

                    Button("Reconnect MIDI") {
                        appModel.midiService.refreshSources()
                        appModel.midiService.connectFirstAvailableSource()
                    }

                    Button("All Notes Off") { appModel.instrumentRouter.allNotesOff() }
                }

                Section {
                    Toggle("Show Keyboard", isOn: $showKeyboard)
                    if showKeyboard {
                        OnScreenKeyboard { note, velocity, isOn in
                            if isOn { appModel.instrumentRouter.noteOn(note: note, velocity: velocity) }
                            else { appModel.instrumentRouter.noteOff(note: note) }
                        }
                        .accessibilityIdentifier("onScreenKeyboard")
                        .listRowInsets(EdgeInsets())
                    }
                } header: {
                    Text("Play Without MIDI")
                } footer: {
                    Text("Use this on-screen keyboard when no MIDI controller is connected. You can also tap sound pads on Live or Samples to preview instruments.")
                }

                Section("Access") {
                    if store.isSubscribed || store.hasLegacyUnlock {
                        Label("Monthly access active", systemImage: "checkmark.seal.fill")
                            .foregroundStyle(.green)
                    } else if store.isInTrial {
                        Label("Free trial · full app", systemImage: "clock")
                        Text("3 days free with every sound, then \(store.monthlyPriceLabel)/month.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Button {
                            showProStore = true
                        } label: {
                            Label("Subscribe", systemImage: "star.fill")
                        }
                    } else {
                        Text("Trial ended. Subscribe for \(store.monthlyPriceLabel)/month to keep using the full app.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Button {
                            showProStore = true
                        } label: {
                            Label("Subscribe", systemImage: "star.fill")
                        }
                    }
                    Button {
                        Task { await store.restorePurchases() }
                    } label: {
                        Label("Restore Purchases", systemImage: "arrow.clockwise")
                    }
                    .disabled(store.isRestoring)
                }

                Section("Support") {
                    Link(destination: URL(string: "https://github.com/pinkpurplered/custom_sound_bank/issues")!) {
                        Label("Support & Feedback", systemImage: "lifepreserver.fill")
                    }
                    Link(destination: URL(string: "https://github.com/pinkpurplered/custom_sound_bank/blob/main/docs/PRIVACY_POLICY.md")!) {
                        Label("Privacy Policy", systemImage: "hand.raised.fill")
                    }
                    Link(destination: URL(string: "https://github.com/pinkpurplered/custom_sound_bank/blob/main/THIRD_PARTY_NOTICES.md")!) {
                        Label("Third-Party Notices", systemImage: "doc.text.fill")
                    }
                }

                Section("Diagnostics") {
                    LabeledContent("Output", value: appModel.audioEngine.routeSnapshot.outputName)
                    LabeledContent("Input", value: appModel.audioEngine.routeSnapshot.inputName)
                    LabeledContent("Sample Rate", value: "\(Int(appModel.audioEngine.routeSnapshot.sampleRate)) Hz")
                    LabeledContent("MIDI", value: appModel.midiService.connectedSourceName ?? "Not connected")
                    LabeledContent("MIDI Events", value: "\(appModel.midiService.receivedEventCount)")
                    if let lastEvent = appModel.midiService.lastReceivedEventDescription {
                        LabeledContent("Last MIDI Event", value: lastEvent)
                    }
                    if !appModel.instrumentRouter.activeNotes.isEmpty {
                        LabeledContent(
                            "Active Notes",
                            value: appModel.instrumentRouter.activeNotes.sorted().map(MIDIUtilities.noteName).joined(separator: ", ")
                        )
                    }
                    if let error = appModel.startupError ?? appModel.instrumentRouter.lastError ?? appModel.midiService.lastError ?? appModel.userSoundError {
                        Text(error).foregroundStyle(.red).font(.footnote)
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                if !midiConnected {
                    showKeyboard = true
                }
            }
        }
        .presentationDetents(
            ProcessInfo.processInfo.environment["UITEST_EXPAND_SETTINGS"] == "1"
                ? [.large]
                : [.medium, .large]
        )
        .sheet(isPresented: $showProStore) {
            ProPackStoreView().environmentObject(store)
        }
    }
}
