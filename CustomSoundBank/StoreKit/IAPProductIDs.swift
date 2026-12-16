import Foundation

/// App Store Connect product identifiers for Custom Sound Bank in-app purchases.
enum IAPProductIDs {
    /// Paid unlock. Product ID has no billing period, so purchase stays the non-consumable the app already implements.
    /// Unlocks extra gig stacks and importable live-set presets. The 117 built-in instruments stay free.
    static let proExpansion = "com.pinkpurplered.CustomSoundBank.unlock"

    static let all: Set<String> = [proExpansion]
}