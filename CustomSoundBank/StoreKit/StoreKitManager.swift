import Foundation
import StoreKit

enum StoreKitPurchaseError: LocalizedError, Equatable {
    case productUnavailable
    case purchasePending
    case userCancelled
    case failedVerification
    case unknown

    var errorDescription: String? {
        switch self {
        case .productUnavailable:
            return "The monthly subscription is not available from the App Store right now."
        case .purchasePending:
            return "Your purchase is pending approval."
        case .userCancelled:
            return "Purchase cancelled."
        case .failedVerification:
            return "Could not verify the purchase with Apple."
        case .unknown:
            return "Something went wrong. Please try again."
        }
    }
}

@MainActor
final class StoreKitManager: ObservableObject {
    /// Catalog access is never sold separately. Kept for older call sites.
    @Published private(set) var proExpansionUnlocked = true
    @Published private(set) var isSubscribed = false
    @Published private(set) var hasLegacyUnlock = false
    @Published private(set) var monthlyProduct: Product?
    @Published private(set) var isLoadingProducts = false
    @Published private(set) var isPurchasing = false
    @Published private(set) var isRestoring = false
    @Published var lastErrorMessage: String?

    private var transactionListener: Task<Void, Never>?

    /// Full app: 3-day trial, active monthly subscription, or a legacy one-time unlock.
    var hasFullAccess: Bool {
        if Self.uiTestUnlocked { return true }
        return isSubscribed || hasLegacyUnlock || TrialAccess.isInTrial
    }

    var isInTrial: Bool {
        !isSubscribed && !hasLegacyUnlock && TrialAccess.isInTrial
    }

    var monthlyPriceLabel: String {
        monthlyProduct?.displayPrice ?? "$4.99"
    }

    /// Compatibility alias used by older store UI.
    var proExpansionProduct: Product? { monthlyProduct }

    init() {
        TrialAccess.recordTrialStartIfNeeded()
        if Self.uiTestUnlocked {
            isSubscribed = true
        }
        transactionListener = listenForTransactions()
        Task { await refreshEntitlements() }
        Task { await loadProducts() }
    }

    deinit {
        transactionListener?.cancel()
    }

    func loadProducts() async {
        isLoadingProducts = true
        defer { isLoadingProducts = false }
        do {
            let products = try await Product.products(for: IAPProductIDs.all)
            monthlyProduct = products.first { $0.id == IAPProductIDs.monthly && $0.type == .autoRenewable }
                ?? products.first { $0.id == IAPProductIDs.monthly }
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    func purchaseMonthly() async {
        guard let product = monthlyProduct else {
            lastErrorMessage = StoreKitPurchaseError.productUnavailable.errorDescription
            await loadProducts()
            return
        }

        isPurchasing = true
        lastErrorMessage = nil
        defer { isPurchasing = false }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try checkVerified(verification)
                await transaction.finish()
                await refreshEntitlements()
            case .userCancelled:
                break
            case .pending:
                lastErrorMessage = StoreKitPurchaseError.purchasePending.errorDescription
            @unknown default:
                lastErrorMessage = StoreKitPurchaseError.unknown.errorDescription
            }
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    func purchaseProExpansion() async {
        await purchaseMonthly()
    }

    func restorePurchases() async {
        isRestoring = true
        lastErrorMessage = nil
        defer { isRestoring = false }
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            if !isSubscribed && !hasLegacyUnlock {
                lastErrorMessage = "No active monthly subscription found for this Apple ID."
            }
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    func refreshEntitlements() async {
        if Self.uiTestUnlocked {
            isSubscribed = true
            return
        }

        var subscribed = false
        var legacy = false
        for await result in Transaction.currentEntitlements {
            guard let transaction = try? checkVerified(result) else { continue }
            if ActiveSubscription.contains(transaction, productID: IAPProductIDs.monthly) {
                subscribed = true
            }
            if transaction.productID == IAPProductIDs.legacyProExpansion,
               transaction.revocationDate == nil {
                legacy = true
            }
        }
        isSubscribed = subscribed
        hasLegacyUnlock = legacy
        proExpansionUnlocked = true
    }

    func canUse(pad: BundledPad) -> Bool {
        true
    }

    private func listenForTransactions() -> Task<Void, Never> {
        Task { [weak self] in
            for await result in Transaction.updates {
                guard let self else { continue }
                do {
                    let transaction = try self.checkVerified(result)
                    await transaction.finish()
                    await self.refreshEntitlements()
                } catch {
                    await MainActor.run {
                        self.lastErrorMessage = StoreKitPurchaseError.failedVerification.errorDescription
                    }
                }
            }
        }
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified:
            throw StoreKitPurchaseError.failedVerification
        case .verified(let safe):
            return safe
        }
    }

    private static var uiTestUnlocked: Bool {
        ProcessInfo.processInfo.environment["UITEST_PRO_UNLOCKED"] == "1"
    }
}

enum ActiveSubscription {
    static func contains(_ transaction: Transaction, productID: String, now: Date = Date()) -> Bool {
        guard transaction.productID == productID, transaction.revocationDate == nil else { return false }
        if let expiration = transaction.expirationDate {
            return expiration > now
        }
        // Non-consumable fallback if StoreKit still reports the old product type.
        return transaction.productType == .nonConsumable
    }
}
