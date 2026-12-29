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
                    purchaseSection
                    legalFooter
                }
                .padding(20)
            }
            .background(AppTheme.screenBackground)
            .navigationTitle("Full Access")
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
            Label("Custom Sound Bank", systemImage: "star.circle.fill")
                .font(.title2.weight(.bold))
                .foregroundStyle(AppTheme.accent)

            Text("Every built-in sound is included. The free trial lasts 3 days. After that, \(store.monthlyPriceLabel)/month keeps the full app.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            if store.isSubscribed || store.hasLegacyUnlock {
                Label("Monthly access is active", systemImage: "checkmark.seal.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.green)
            } else if store.isInTrial, let remaining = TrialAccess.remainingTrialDescription {
                Label("Free trial · full app · ends \(remaining)", systemImage: "clock")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.accent)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.cardBackground, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var featureList: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Included for everyone")
                .font(.headline)

            featureRow(
                icon: "pianokeys",
                title: "\(BundledPad.freeInstrumentCount) built-in instruments",
                detail: "The full General MIDI catalog, with no locked sounds"
            )
            featureRow(
                icon: "square.stack.3d.up.fill",
                title: "\(BundledPad.proInstrumentCount) layered sounds",
                detail: "Extra built-in stacks and alternate banks"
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

    @ViewBuilder
    private var purchaseSection: some View {
        if let error = store.lastErrorMessage {
            Text(error)
                .font(.footnote)
                .foregroundStyle(.red)
                .frame(maxWidth: .infinity, alignment: .leading)
        }

        if store.isSubscribed || store.hasLegacyUnlock {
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
                Task { await store.purchaseMonthly() }
            } label: {
                Group {
                    if store.isPurchasing {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                    } else {
                        Text("Subscribe — \(store.monthlyPriceLabel)/month")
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
        VStack(alignment: .leading, spacing: 12) {
        Text("Payment is charged to your Apple ID at confirmation. The subscription renews each month unless you cancel at least 24 hours before the period ends. Manage or cancel in Settings → Apple ID → Subscriptions.")
            .font(.caption2)
            .foregroundStyle(.secondary)
        SubscriptionLegalLinks()
        }
    }
}

/// Compact access banner used in Samples during the trial or after it ends.
struct ProExpansionBanner: View {
    @EnvironmentObject private var store: StoreKitManager
    let onTap: () -> Void

    var body: some View {
        if store.isSubscribed || store.hasLegacyUnlock {
            EmptyView()
        } else {
            Button(action: onTap) {
                HStack(spacing: 12) {
                    Image(systemName: store.isInTrial ? "clock.fill" : "star.fill")
                        .font(.title2)
                        .foregroundStyle(.yellow)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(store.isInTrial ? "Free trial · full app" : "Trial ended")
                            .font(.subheadline.weight(.bold))
                        Text(bannerDetail)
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

    private var bannerDetail: String {
        if store.isInTrial, let remaining = TrialAccess.remainingTrialDescription {
            return "Every sound is included. Trial ends \(remaining). Then \(store.monthlyPriceLabel)/month."
        }
        return "Subscribe for \(store.monthlyPriceLabel)/month to keep using every sound."
    }
}

struct AccessPaywallView: View {
    @EnvironmentObject private var store: StoreKitManager

    var body: some View {
        VStack(spacing: 16) {
            Text("Free trial ended")
                .font(.title2.weight(.bold))
            Text("The 3-day trial includes every sound. Subscribe for \(store.monthlyPriceLabel)/month to keep using the full app.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            if let error = store.lastErrorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }
            Button {
                Task { await store.purchaseMonthly() }
            } label: {
                Text("Subscribe for \(store.monthlyPriceLabel)/month")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(AppTheme.accent)
            .disabled(store.isPurchasing || store.isLoadingProducts)
            Button("Restore purchases") {
                Task { await store.restorePurchases() }
            }
            .disabled(store.isRestoring)
            Text("Full Unlock Monthly renews each month until you cancel in your Apple Account settings.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            SubscriptionLegalLinks()
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.screenBackground)
    }
}

private struct SubscriptionLegalLinks: View {
    var body: some View {
        HStack(spacing: 20) {
            Link("Terms of Use", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
            Link("Privacy Policy", destination: URL(string: "https://github.com/pinkpurplered/custom_sound_bank/blob/main/docs/PRIVACY_POLICY.md")!)
        }
        .font(.footnote)
    }
}
