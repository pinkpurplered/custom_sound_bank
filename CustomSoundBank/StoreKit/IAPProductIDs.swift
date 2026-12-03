import Foundation

/// App Store Connect product identifiers for Custom Sound Bank in-app purchases.
enum IAPProductIDs {
    /// One-time non-consumable Pro expansion: extra gig stacks + importable live-set presets.
    static let proExpansion = "com.pinkpurplered.CustomSoundBank.pro.expansion"

    static let all: Set<String> = [proExpansion]
}