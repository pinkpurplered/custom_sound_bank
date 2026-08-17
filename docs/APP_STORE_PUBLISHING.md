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
| Privacy Policy URL | https://github.com/pinkpurplered/custom_sound_bank/blob/remove-custom-sound/docs/PRIVACY_POLICY.md |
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

## Step 5 — App Review information

In App Store Connect, fill in:

- **Age Rating**: complete the questionnaire (no mature content expected)
- **Encryption**: select "No" for exempt encryption (already set in Info.plist)
- **Review notes**: mention the app requires a MIDI controller for full functionality; on-screen keyboard is available in Settings → Test

Example review note:

> Custom Sound Bank is a MIDI sound module for iPhone and iPad. Tap any sound pad on Live or Samples to preview instruments without MIDI hardware. On-screen keyboard: Live → Settings (slider icon) → Play Without MIDI → Show Keyboard. No login required. All processing is on-device.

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

## Troubleshooting

| Issue | Fix |
| --- | --- |
| No profiles found | Run with `-allowProvisioningUpdates` (script does this) |
| Upload auth failed | Check API key env vars |
| Missing compliance | Answer encryption question in App Store Connect |
| Invalid binary | Ensure PrivacyInfo.xcprivacy is in the bundle |
