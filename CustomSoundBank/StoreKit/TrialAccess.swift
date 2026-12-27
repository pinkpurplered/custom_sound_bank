import Foundation

/// App-managed 3-day trial of the full Custom Sound Bank.
/// Every instrument, gig stack, and preset is included. After the trial,
/// a monthly subscription continues access. Payment buys more time, not extra sounds.
enum TrialAccess {
    static let trialDays = 3
    private static let trialStartKey = "customSoundBank.trialStartedAt"

    static var trialStartDate: Date? {
        UserDefaults.standard.object(forKey: trialStartKey) as? Date
    }

    /// Starts the trial clock on first launch.
    static func recordTrialStartIfNeeded() {
        guard trialStartDate == nil else { return }
        UserDefaults.standard.set(Date(), forKey: trialStartKey)
    }

    static var isInTrial: Bool {
        guard let start = trialStartDate else { return false }
        return Date().timeIntervalSince(start) < Double(trialDays * 24 * 60 * 60)
    }

    static var trialEndsAt: Date? {
        guard let start = trialStartDate else { return nil }
        return start.addingTimeInterval(Double(trialDays * 24 * 60 * 60))
    }

    static var remainingTrialDescription: String? {
        guard isInTrial, let end = trialEndsAt else { return nil }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: end, relativeTo: Date())
    }
}
