# In-App Purchase — Pro Gig Pack

Custom Sound Bank (`com.pinkpurplered.CustomSoundBank`) keeps all **117** General MIDI / bundled instruments **free**. The paid add-on is new content only.

## Product IDs

| Product ID | Type | Price (USD) | Reference name |
|------------|------|-------------|----------------|
| `com.pinkpurplered.CustomSoundBank.unlock` | Non-Consumable (purchase type unchanged: the product ID does not state a billing period) | $4.99 | Pro Gig Pack |

Use exactly these strings in App Store Connect and in code (`IAPProductIDs.swift`).

StoreKit display description: “One-time unlock. Built-in sounds stay free.”

A 1-day trial cannot be attached to this product. StoreKit introductory offers, promotional offers, and offer codes apply to auto-renewable subscriptions and require a billing period. `com.pinkpurplered.CustomSoundBank.unlock` does not state one, and this product stays a non-consumable. The app does not grant a local trial either.

The in-app store already says “One-time unlock. All 117 built-in sounds stay free forever.” That sentence was left as-is. The 117 built-in instruments stay free. This purchase still unlocks only the Pro gig expansion.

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

## Simulator audio

Launch loads the default instrument from `YDP-GrandPiano.sf2` via `AVAudioUnitSampler.loadSoundBankInstrument`. Two different failures showed up as the same Simulator crash (`EXC_BREAKPOINT` in CoreAudio `DlsCollection`):

1. **Not a SoundFont** (missing file, or a Git LFS pointer checked out instead of the binary). The app now checks the RIFF/`sfbk` header and throws, so bootstrap stays up and Settings shows the error.
2. **Sampler loaded while detached / engine stopped.** `loadSoundBankInstrument` ran inside `mutateGraph`, which stops the engine before the unit is attached. That path is what the Simulator asserts on. Loads now attach the sampler to a running engine first. The bank, program, and MSB/LSB are unchanged.

A **valid** `.sf2` can still trap inside the Simulator's DLS loader after that. That abort is not an `NSError` and cannot be caught. It does not change device playback. Verify sound on a physical iPhone; do not treat a Simulator `DlsCollection` abort on a real bank as an App Store blocker by itself.

## Sandbox testing (requires Mac + Xcode)

1. Open `CustomSoundBank.xcodeproj` in Xcode.
2. The shared scheme references `../../CustomSoundBank.storekit` (relative to `xcshareddata`, not a UUID). **Product → Scheme → Edit Scheme → Run → Options → StoreKit Configuration** should already show that file. The non-consumable is in the configuration’s `products` array (Xcode 27.2 does not load products that exist only under `inAppPurchases`).
3. Run on Simulator or device; use **Settings → Pro Expansion** or the Samples tab banner to purchase (no real charge in local StoreKit testing).
4. For App Store sandbox, create the non-consumable in App Store Connect with the product ID above, add a Sandbox tester, and test restore.

### UI tests

Set environment variable `UITEST_PRO_UNLOCKED=1` to bypass StoreKit and treat Pro as unlocked (used for screenshots / automation).

## App Store Connect checklist (not done in this PR)

- [ ] Create non-consumable IAP `com.pinkpurplered.CustomSoundBank.unlock` at $4.99 (billing period was not specified, so this stays a non-consumable)
- [ ] Localized display name **Pro Gig Pack** and description (see `.storekit` localization)
- [ ] Upload a new binary (version > 1.1) with this code
- [ ] App Review notes: explain one-time unlock, restore path, and that free content is unchanged
- [ ] Paid Apps Agreement / banking / tax if not already active
- [ ] Update App Review metadata (currently states no IAP) before submit

## Legal / privacy

This PR does **not** change public privacy HTML/gists. Purchases are processed by Apple; the app does not receive payment card data.