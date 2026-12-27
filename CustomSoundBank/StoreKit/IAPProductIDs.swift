import Foundation

/// App Store Connect product identifiers for Custom Sound Bank.
enum IAPProductIDs {
    /// Auto-renewable monthly access after the 3-day full-feature trial. US $4.99/month.
    static let monthly = "com.pinkpurplered.CustomSoundBank.unlock"
    /// Older one-time Pro Expansion purchase. Honored so existing buyers keep access.
    static let legacyProExpansion = "com.pinkpurplered.CustomSoundBank.pro.expansion"

    static let all: Set<String> = [monthly, legacyProExpansion]
}
