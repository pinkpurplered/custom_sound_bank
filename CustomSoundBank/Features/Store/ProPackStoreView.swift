import StoreKit
import SwiftUI

struct ProPackStoreView: View {
    @EnvironmentObject private var store: StoreKitManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    featureList
                    gigPresetList
                    purchaseSection
                    legalFooter
                }
                .padding(20)
            }
            .background(AppTheme.screenBackground)
            .navigationTitle("Pro Expansion")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Pro Gig Pack", systemImage: "star.circle.fill")
                .font(.title2.weight(.bold))
                .foregroundStyle(AppTheme.accent)

            Text("One-time unlock. All \(BundledPad.freeInstrumentCount) built-in sounds stay free forever.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            if store.proExpansionUnlocked {
                Label("Unlocked on this device", systemImage: "checkmark.seal.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.green)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.cardBackground, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var featureList: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("What you get")
                .font(.headline)

            featureRow(
                icon: "square.stack.3d.up.fill",
                title: "\(BundledPad.proInstrumentCount) gig stacks",
                detail: "Layered performance sounds tuned for live sets"
            )
            featureRow(
                icon: "music.note.list",
                title: "\(ProExpansionCatalog.gigPresets.count) gig presets",
                detail: "Import ready-made Live sets with one tap"
            )
            featureRow(
                icon: "crown.fill",
                title: "Alternate premium banks",
                detail: "Extra grand piano and pipe organ voices"
            )
        }
    }

    private func featureRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(AppTheme.accent)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private var gigPresetList: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Gig presets included")
                .font(.headline)
            ForEach(ProExpansionCatalog.gigPresets) { preset in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(preset.name).font(.subheadline.weight(.medium))
                        Text(preset.subtitle).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: store.proExpansionUnlocked ? "checkmark.circle" : "lock.fill")
                        .foregroundStyle(store.proExpansionUnlocked ? .green : .secondary)
                }
                .padding(.vertical, 4)
            }
        }
    }

    @ViewBuilder
    private var purchaseSection: some View {
        if let error = store.lastErrorMessage {
            Text(error)
                .font(.footnote)
                .foregroundStyle(.red)
                .frame(maxWidth: .infinity, alignment: .leading)
        }

        if store.proExpansionUnlocked {
            Button {
                Task { await store.restorePurchases() }
            } label: {
                Label("Restore Purchases", systemImage: "arrow.clockwise")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .disabled(store.isRestoring)
        } else {
            Button {
                Task { await store.purchaseProExpansion() }
            } label: {
                Group {
                    if store.isPurchasing {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                    } else if let product = store.proExpansionProduct {
                        Text("Unlock Pro — \(product.displayPrice)")
                            .frame(maxWidth: .infinity)
                    } else {
                        Text("Unlock Pro — $9.99")
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(AppTheme.accent)
            .disabled(store.isPurchasing || store.isLoadingProducts)

            Button {
                Task { await store.restorePurchases() }
            } label: {
                Text("Restore Purchases")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .disabled(store.isRestoring)
        }
    }

    private var legalFooter: some View {
        Text("Payment is charged to your Apple ID. Manage purchases in Settings → Apple ID → Media & Purchases.")
            .font(.caption2)
            .foregroundStyle(.tertiary)
    }
}

/// Compact upsell banner used in Samples when Pro is not unlocked.
struct ProExpansionBanner: View {
    @EnvironmentObject private var store: StoreKitManager
    let onTap: () -> Void

    var body: some View {
        if !store.proExpansionUnlocked {
            Button(action: onTap) {
                HStack(spacing: 12) {
                    Image(systemName: "star.fill")
                        .font(.title2)
                        .foregroundStyle(.yellow)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Pro Gig Pack")
                            .font(.subheadline.weight(.bold))
                        Text("+\(BundledPad.proInstrumentCount) stacks & \(ProExpansionCatalog.gigPresets.count) gig presets — one-time purchase")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .padding(14)
                .background(
                    LinearGradient(
                        colors: [AppTheme.accent.opacity(0.15), AppTheme.cardBackground],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                )
            }
            .buttonStyle(.plain)
        }
    }
}