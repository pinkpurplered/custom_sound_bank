# App Store Publishing Guide

This guide walks through publishing **Custom Sound Bank** to the App Store.

## Prerequisites (done)

- [x] Paid Apple Developer Program membership
- [x] Bundle ID: `com.pinkpurplered.CustomSoundBank`
- [x] Team ID: `75R8BQ422C`
- [x] App icon (1024×1024)
- [x] Privacy manifest (`PrivacyInfo.xcprivacy`)
- [x] Export compliance (`ITSAppUsesNonExemptEncryption = false`)
- [x] Privacy policy URL
- [x] Release archive builds successfully

## Step 1 — Create an App Store Connect API Key

1. Go to [App Store Connect → Users and Access → Integrations → App Store Connect API](https://appstoreconnect.apple.com/access/integrations/api)
2. Click **+** to generate a new key with **App Manager** access
3. Download the `.p8` file (you can only download it once)
4. Note the **Key ID** and **Issuer ID**

Store the key locally, for example:

```bash
mkdir -p ~/.appstoreconnect/private_keys
mv ~/Downloads/AuthKey_XXXXXXXXXX.p8 ~/.appstoreconnect/private_keys/
```

Set environment variables (add to `~/.zshrc`):

```bash
export APP_STORE_CONNECT_API_KEY_ID="YOUR_KEY_ID"
export APP_STORE_CONNECT_ISSUER_ID="YOUR_ISSUER_ID"
export APP_STORE_CONNECT_API_KEY_PATH="$HOME/.appstoreconnect/private_keys/AuthKey_XXXXXXXXXX.p8"
```

## Step 2 — Create the App Store listing

```bash
cd /Users/pinkredpurple/Documents/custom_sound_bank
fastlane create_app
fastlane metadata
```

Or create manually at [App Store Connect → Apps → +](https://appstoreconnect.apple.com/apps).

Use these values:

| Field | Value |
| --- | --- |
| Name | Custom Sound Bank |
| Bundle ID | com.pinkpurplered.CustomSoundBank |
| SKU | custom-sound-bank-2026 |
| Primary Language | English (U.S.) |
| Category | Music |
| Privacy Policy URL | https://github.com/pinkpurplered/custom_sound_bank/blob/main/docs/privacy.html |
| Support URL | https://github.com/pinkpurplered/custom_sound_bank/issues |

## Step 3 — Build and upload

```bash
./scripts/publish-app-store.sh
```

Or with fastlane:

```bash
fastlane build
fastlane upload
```

## Step 4 — Screenshots (required)

You need at least one iPhone screenshot. Capture on a 6.7" simulator (iPhone 17 Pro Max):

```bash
xcrun simctl boot "iPhone 17 Pro Max" 2>/dev/null || true
open -a Simulator
# Run the app, navigate to Live tab, take screenshot (Cmd+S)
```

Upload screenshots in App Store Connect under **App Store → Screenshots**, or:

```bash
# Place PNGs in fastlane/screenshots/en-US/ then:
fastlane deliver --skip_binary_upload
```

## Step 5 — App Review information (Guideline 2.1)

Apple requires **all seven items** below in **App Review Information → Notes** and in your **Resolution Center reply**. A template is in [APP_REVIEW_INFORMATION.md](APP_REVIEW_INFORMATION.md).

### Required before resubmitting

1. **Screen recording** — capture on a **physical iPhone** (latest iOS), from app launch through Live pad preview, on-screen keyboard, and Samples browsing. Attach to your Resolution Center reply.
2. **Review notes** — run `fastlane metadata` to upload `fastlane/metadata/review_information/notes.txt` (covers all seven Apple checklist items).
3. **Screenshots** — at least one must show the app in use (Live or Samples tab), not only splash art.
4. **Demo account** — leave blank; the app has no login.

### Also fill in App Store Connect

- **Age Rating**: complete the questionnaire (no mature content expected)
- **Encryption**: select "No" for exempt encryption (already set in Info.plist)
- **Contact**: first name, last name, phone, email (synced via fastlane `review_information/`)

### Not applicable for this app

- Subscriptions / IAP (Guideline 3.1.2) — none offered
- Purpose strings (Guideline 5.1.1) — no microphone, camera, location, contacts, or ATT prompts
- Account deletion — no accounts

## Step 6 — Submit for review

1. In App Store Connect, open your build under **TestFlight** (processing takes ~10–30 minutes)
2. Once processed, select the build under **App Store → Version 1.0**
3. Click **Add for Review** → **Submit to App Review**

## Repeat releases

Bump version in `Info.plist` and `project.yml`, then:

```bash
./scripts/publish-app-store.sh
fastlane metadata
```

## Step 7 — Set App Store availability (API-first workflows)

If App Store Connect shows **"This app was removed from sale"** while the version is **Ready for Distribution** or **Ready for Sale**, review passed but **App Availability** was never set. This is separate from review submission.

```bash
python3 scripts/set-app-availability.py
# or
fastlane set_availability
```

Run this after your first API-driven submission, or whenever Pricing and Availability shows **Set Up Availability**. Changes can take up to 24 hours to appear in the public store.

## Troubleshooting

| Issue | Fix |
| --- | --- |
| Removed from sale (review passed) | Run `fastlane set_availability` — territories were never configured |
| No profiles found | Run with `-allowProvisioningUpdates` (script does this) |
| Upload auth failed | Check API key env vars |
| Missing compliance | Answer encryption question in App Store Connect |
| Invalid binary | Ensure PrivacyInfo.xcprivacy is in the bundle |
