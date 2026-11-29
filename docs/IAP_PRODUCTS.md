# In-App Purchase — Pro Gig Pack

Custom Sound Bank (`com.pinkpurplered.CustomSoundBank`) keeps all **114** General MIDI / bundled instruments **free**. The paid add-on is new content only.

## Product IDs

| Product ID | Type | Price (USD) | Reference name |
|------------|------|-------------|----------------|
| `com.pinkpurplered.CustomSoundBank.pro.expansion` | Non-Consumable | $9.99 | Pro Gig Pack |

Use exactly these strings in App Store Connect and in code (`IAPProductIDs.swift`).

## What Pro unlocks

- **16** Pro-only gig stacks (layered performance sounds in `ProExpansionCatalog.swift`)
- **6** importable gig live-set presets (worship, jazz, synthwave, acoustic, cinematic, rock)
- **2** alternate bank voices (Ballad Grand, Cathedral Pipe)

Free users can browse Pro stacks with a lock icon; purchase unlocks playback, favorites, and preset import.

## StoreKit 2 implementation

| Component | Path |
|-----------|------|
| Product IDs | `CustomSoundBank/StoreKit/IAPProductIDs.swift` |
| Purchases / restore / entitlements | `CustomSoundBank/StoreKit/StoreKitManager.swift` |
| Pro content catalog | `CustomSoundBank/Models/ProExpansionCatalog.swift` |
| Store UI | `CustomSoundBank/Features/Store/ProPackStoreView.swift` |
| Local StoreKit testing config | `CustomSoundBank.storekit` (repo root) |

Entitlement is cached in `UserDefaults` (`proExpansionUnlocked`) and refreshed from `Transaction.currentEntitlements` on launch and when the app becomes active.

## Sandbox testing (requires Mac + Xcode)

1. Open `CustomSoundBank.xcodeproj` in Xcode.
2. **Product → Scheme → Edit Scheme → Run → Options → StoreKit Configuration** → select `CustomSoundBank.storekit`.
3. Run on Simulator or device; use **Settings → Pro Expansion** or the Samples tab banner to purchase (no real charge in local StoreKit testing).
4. For App Store sandbox, create the non-consumable in App Store Connect with the product ID above, add a Sandbox tester, and test restore.

### UI tests

Set environment variable `UITEST_PRO_UNLOCKED=1` to bypass StoreKit and treat Pro as unlocked (used for screenshots / automation).

## App Store Connect checklist (not done in this PR)

- [ ] Create non-consumable IAP `com.pinkpurplered.CustomSoundBank.pro.expansion` at $9.99 (tier 10)
- [ ] Localized display name **Pro Gig Pack** and description (see `.storekit` localization)
- [ ] Upload a new binary (version > 1.1) with this code
- [ ] App Review notes: explain one-time unlock, restore path, and that free content is unchanged
- [ ] Paid Apps Agreement / banking / tax if not already active
- [ ] Update App Review metadata (currently states no IAP) before submit

## Legal / privacy

This PR does **not** change public privacy HTML/gists. Purchases are processed by Apple; the app does not receive payment card data.