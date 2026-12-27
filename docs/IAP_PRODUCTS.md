# In-App Purchase — Full Unlock Monthly

Custom Sound Bank (`com.pinkpurplered.CustomSoundBank`) includes every built-in instrument, gig stack, and preset during the free trial and while subscribed. Payment buys more time, not extra sounds.

## Product IDs

| Product ID | Type | Price (USD) | Reference name |
|------------|------|-------------|----------------|
| `com.pinkpurplered.CustomSoundBank.unlock` | Auto-renewable (1 month) | $4.99/month | Full Unlock Monthly |
| `com.pinkpurplered.CustomSoundBank.pro.expansion` | Non-consumable (legacy) | — | Pro Expansion |

Use exactly these strings in App Store Connect and in code (`IAPProductIDs.swift`).

The free trial is **3 days** and includes the full app. After that, the monthly subscription continues access. The trial clock is in-app.

## What is included

- **117** General MIDI / bundled instruments
- **16** gig stacks
- **6** importable gig live-set presets
- User sounds: layer stacks, imported SoundFonts, and recorded samples

## StoreKit 2 implementation

| Component | Path |
|-----------|------|
| Product IDs | `CustomSoundBank/StoreKit/IAPProductIDs.swift` |
| Trial clock | `CustomSoundBank/StoreKit/TrialAccess.swift` |
| Purchases / restore / entitlements | `CustomSoundBank/StoreKit/StoreKitManager.swift` |
| Store UI | `CustomSoundBank/Features/Store/ProPackStoreView.swift` |
| Local StoreKit testing config | `CustomSoundBank.storekit` (repo root) |

Access is refreshed from `Transaction.currentEntitlements` on launch and when the app becomes active. A legacy one-time Pro Expansion purchase still grants continued access.

## Sandbox testing

1. Open `CustomSoundBank.xcodeproj` in Xcode.
2. The shared scheme uses `CustomSoundBank.storekit`.
3. Confirm the 3-day trial includes every sound, then subscribe, restore, and confirm the catalog stays fully available.

Set environment variable `UITEST_PRO_UNLOCKED=1` to bypass StoreKit and treat access as active (used for screenshots / automation).
