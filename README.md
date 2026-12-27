# Custom Sound Bank

iPhone app for live keyboard gigs — turn a MIDI controller into a low-latency sound bank routed through an audio interface.

**Signal chain:** MIDI controller → iRig Pro I/O → iPhone → iRig output → mixer or speakers

## What it does

- **Live** — favorites grid, mod/pitch wheels, transpose, per-pad and per-layer volume, live set presets
- **Samples** — browse every built-in instrument, gig stack, and preset. The free trial lasts **3 days** with the full app; then **$4.99/month** continues access ([IAP docs](docs/IAP_PRODUCTS.md))
- **My Sounds** — create a layer stack from 2 to 4 bundled instruments, import your own `.sf2` file from Files, or record one note and pitch-shift it across the keyboard
- Layered presets (e.g. Piano + Strings, custom gig mixes) via stacked SoundFont playback
- Core MIDI input with sustain, modulation, pitch bend, and channel filtering
- On-screen keyboard when no controller is connected
- Background audio with route recovery after interruptions or unplugging the interface

## Requirements

- Xcode 16+, iOS 17+
- IK Multimedia iRig Pro I/O (or any Core MIDI interface)
- iPhone connected via Lightning/USB

## Run

```bash
open CustomSoundBank.xcodeproj
```

Select the **CustomSoundBank** scheme, pick your device, and run. For local IAP testing, the scheme uses `CustomSoundBank.storekit` (Edit Scheme → Run → StoreKit Configuration).

Sound-bank playback is for a device. The iOS Simulator's AudioToolbox DLS loader can still abort (`EXC_BREAKPOINT` in `DlsCollection`) on a valid `.sf2` even after the app attaches the sampler to a running engine before `loadSoundBankInstrument`. That abort is inside CoreAudio and is not a thrown error the app can catch. A missing bank or a Git LFS pointer is rejected before that call so launch can continue. Confirm audio on a physical iPhone.

## Test

```bash
xcodebuild test -project CustomSoundBank.xcodeproj -scheme CustomSoundBank \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

## Hardware

Wiring and iOS audio settings: [docs/HARDWARE_SETUP.md](docs/HARDWARE_SETUP.md)

## Soundfonts

Bundled SF2 banks live in `CustomSoundBank/Resources/SoundBanks/` (Git LFS). Licensing: [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)

## Project layout

| Path | Role |
| --- | --- |
| `CustomSoundBank/AppModel.swift` | App state, MIDI/audio wiring, live sets |
| `CustomSoundBank/MIDI/` | Core MIDI input and event decoding |
| `CustomSoundBank/Audio/` | `AVAudioEngine` session and routing |
| `CustomSoundBank/Instruments/` | SoundFont samplers and layered playback |
| `CustomSoundBank/Features/` | SwiftUI screens (Live, Samples) |
| `project.yml` | XcodeGen spec — run `xcodegen generate` after structural changes |
