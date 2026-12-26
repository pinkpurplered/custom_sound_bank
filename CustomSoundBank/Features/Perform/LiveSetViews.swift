import SwiftUI

struct LiveSetToolbar: View {
    @EnvironmentObject private var appModel: AppModel
    let onAddSound: () -> Void

    @State private var showNewSetAlert = false
    @State private var newSetName = ""

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                Menu {
                    ForEach(appModel.liveSets) { set in
                        Button {
                            appModel.selectLiveSet(id: set.id)
                        } label: {
                            if appModel.activeLiveSetID == set.id {
                                Label(set.name, systemImage: "checkmark")
                            } else {
                                Text(set.name)
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(appModel.activeLiveSet?.name ?? "Live Set")
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                        Image(systemName: "chevron.down")
                            .font(.caption2.weight(.semibold))
                    }
                    .foregroundStyle(AppTheme.accent)
                }

                Spacer(minLength: 0)

                if appModel.liveSetIsDirty {
                    Text("Unsaved")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.orange)
                }

                Button("Save") {
                    appModel.saveActiveLiveSet()
                }
                .font(.subheadline.weight(.semibold))
                .disabled(!appModel.liveSetIsDirty)

                Button {
                    newSetName = appModel.suggestedLiveSetName()
                    showNewSetAlert = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                }
                .buttonStyle(.plain)
                .foregroundStyle(AppTheme.accent)
            }

            Button(action: onAddSound) {
                Label("Add Sound", systemImage: "plus")
                    .font(.caption.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.bordered)
            .tint(AppTheme.accent)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(AppTheme.cardBackground, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .alert("New Live Set", isPresented: $showNewSetAlert) {
            TextField("Name", text: $newSetName)
            Button("Create") {
                let name = newSetName.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !name.isEmpty else { return }
                appModel.createLiveSet(named: name)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Choose sounds, set volumes, then tap Save.")
        }
    }
}

struct AddSoundSheet: View {
    @EnvironmentObject private var appModel: AppModel
    @EnvironmentObject private var store: StoreKitManager
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""
    @State private var showProStore = false

    private var filteredPads: [BundledPad] {
        var pads = BundledPad.accessibleCatalog(proUnlocked: store.proExpansionUnlocked)
        guard !searchText.isEmpty else { return pads }
        return pads.filter {
            $0.displayName.localizedCaseInsensitiveContains(searchText)
            || $0.category.displayName.localizedCaseInsensitiveContains(searchText)
        }
    }

    private var filteredUserPads: [BundledPad] {
        let pads = appModel.userSoundPads
        guard !searchText.isEmpty else { return pads }
        return pads.filter {
            $0.displayName.localizedCaseInsensitiveContains(searchText)
            || ($0.isLayered ? "layer stack" : ($0.isRecordedSample ? "recorded" : "imported")).localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if !filteredUserPads.isEmpty {
                    Section("My Sounds") {
                        ForEach(filteredUserPads) { pad in
                            soundRow(
                                title: pad.displayName,
                                subtitle: pad.isLayered ? "Layer Stack" : (pad.isRecordedSample ? "Recorded Sound" : "Imported SoundFont"),
                                icon: pad.isLayered ? "square.stack.3d.up" : (pad.isRecordedSample ? "mic.fill" : "waveform"),
                                color: AppTheme.accent,
                                isInSet: appModel.isFavorite(pad: pad)
                            ) {
                                appModel.addBundledPadToActiveLiveSet(pad)
                                dismiss()
                            }
                        }
                    }
                }

                ForEach(PadCategory.allCases) { category in
                    let pads = filteredPads.filter { $0.category == category }
                    if !pads.isEmpty {
                        Section(category.displayName) {
                            ForEach(pads) { pad in
                                let locked = pad.isProOnly && !store.proExpansionUnlocked
                                soundRow(
                                    title: pad.displayName,
                                    subtitle: locked ? "Pro" : (pad.isLayered ? "Layered" : category.displayName),
                                    icon: locked ? "lock.fill" : category.iconName,
                                    color: AppTheme.categoryColor(category),
                                    isInSet: appModel.isFavorite(pad: pad)
                                ) {
                                    if locked {
                                        showProStore = true
                                    } else {
                                        appModel.addBundledPadToActiveLiveSet(pad)
                                        dismiss()
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Search sounds")
            .navigationTitle("Add Sound")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .sheet(isPresented: $showProStore) {
                ProPackStoreView().environmentObject(store)
            }
        }
    }

    private func soundRow(
        title: String,
        subtitle: String,
        icon: String,
        color: Color,
        isInSet: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.body)
                    .foregroundStyle(color)
                    .frame(width: 28)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)

                if isInSet {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(AppTheme.accent)
                }
            }
        }
    }
}
