# App Review Information — Custom Sound Bank

Use this when replying to App Review in **App Store Connect → Resolution Center**, and paste the same content into **App Review Information → Notes** for future submissions.

## Checklist before resubmitting

- [ ] Record a **physical-device** screen video (not Simulator) on the latest iOS
- [ ] Attach the video to your **Resolution Center reply**
- [ ] Paste the notes below into **App Review Information → Notes**
- [ ] Run `fastlane metadata` to sync notes from `fastlane/metadata/review_information/notes.txt`
- [ ] Confirm at least one **iPhone 6.7"** screenshot shows the Live tab in use (not splash/login only)
- [ ] Confirm **Privacy Policy URL** loads in a browser

## Screen recording script (~2–3 minutes)

**Automated (simulator):**

```bash
fastlane upload_review_video   # record + upload attachment via API
# or record only:
./scripts/record-review-video.sh
```

The recording demonstrates: launch → Live pad preview → on-screen keyboard → Samples browsing (~75s).

**Manual (physical device)** — use if Apple requests it after simulator submission:

1. **Launch** — tap the app icon; Live tab appears.
2. **Pad preview** — tap 2–3 sound pads; audio plays without MIDI hardware.
3. **On-screen keyboard** — tap slider icon (top right) → Settings → scroll to "Play Without MIDI" → play a few notes on the keyboard.
4. **Samples** — switch to Samples tab → pick a category → tap an instrument → hear preview.
5. **Optional** — if you have a USB MIDI controller, show a note playing from the controller (skip if unavailable).

No login. The 3-day trial includes every sound. After the trial, subscribe monthly to keep using the full app. Restore Purchases is in Settings.

## Resolution Center reply template

Copy and adapt when replying to the Guideline 2.1 rejection:

```
Thank you for the review. Please find the requested information below.

1. Screen recording: Attached to this message (physical iPhone, latest iOS, full core flow from launch through Live preview, on-screen keyboard, and Samples browsing).

2. Tested devices: iPhone (physical), iOS 18.x; iPhone 17 Simulator for automated tests; iPad supported via universal binary.

3. App purpose: MIDI sound module for musicians. 117 GM instruments, live sets, modulation/pitch wheels, low-latency on-device audio. No account required.

4. Review instructions: No login needed. Tap pads on Live or Samples to preview sounds. On-screen keyboard: Live → Settings (slider icon) → Play Without MIDI → Show Keyboard.

5. External services: None for core functionality. Apple frameworks only (AVFoundation, Core MIDI, SwiftUI). Optional user-opened support link to GitHub Issues.

6. Regional differences: None — identical worldwide.

7. Third-party material: Bundled soundfonts under CC/redistribution licenses. See in-app Settings → Third-Party Notices and THIRD_PARTY_NOTICES.md in the repo.

Full notes are also in App Review Information → Notes.
```

## What is NOT applicable

| Apple asked about | This app |
| --- | --- |
| Account registration / login / deletion | No accounts |
| Paid content / subscriptions | 3-day full-feature trial, then monthly subscription. Every sound is included. |
| User-generated content / reporting | No UGC |
| Sensitive permission prompts | No mic, camera, location, contacts, or ATT |
| Demo credentials | Not needed — state "N/A" if prompted |

## Sync metadata with fastlane

```bash
fastlane metadata
```

## Related docs

- [APP_STORE_PUBLISHING.md](APP_STORE_PUBLISHING.md) — full publish workflow
- [PRIVACY_POLICY.md](PRIVACY_POLICY.md) — privacy policy text
- [TEST_MATRIX.md](TEST_MATRIX.md) — device test scenarios
