# Custom Sound Bank

iPhone app for live keyboard gigs — turn a MIDI controller into a low-latency sound bank routed through an audio interface.

**Signal chain:** MIDI controller → iRig Pro I/O → iPhone → iRig output → mixer or speakers

## What it does

- **Live** — favorites grid, mod/pitch wheels, transpose, per-pad and per-layer volume, live set presets
- **Samples** — browse 114 free GM instruments across 13 categories; optional **Pro Gig Pack** adds gig stacks and importable live-set presets ([IAP docs](docs/IAP_PRODUCTS.md))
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
