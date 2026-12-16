# Test Matrix

Run on a physical iPhone with iRig Pro I/O unless noted.

The iOS Simulator is not a supported audio target. `AVAudioUnitSampler.loadSoundBankInstrument` can abort the process (`EXC_BREAKPOINT` in CoreAudio `DlsCollection`) on a valid `.sf2`. The app rejects a missing or non-SF2 bank (including a Git LFS pointer) and loads banks only after the sampler is attached to a running engine; a remaining Simulator abort on a real bank is inside AudioToolbox and is not catchable. Confirm T1–T13 on device.

| ID | Scenario | Steps | Expected |
| --- | --- | --- | --- |
| T1 | MIDI note playback | Connect controller, play middle C | Sound from iRig output within acceptable latency |
| T2 | Velocity response | Play soft and hard notes | Audible level difference |
| T3 | Sustain pedal | Hold pedal, release key, release pedal | Note sustains until pedal up |
| T4 | Channel filter | Set channel to 2, play on channel 1 | No sound |
| T5 | Instrument switch | Switch across bundled presets | Each preset loads without crash |
| T6 | Layered preset | Select Piano + Strings or a custom layered pad | All layers audible; per-layer volume works |
| T7 | Polyphony | Hold 10+ notes | No obvious dropouts on target device |
| T8 | Rapid retrigger | Repeat staccato notes quickly | Clean retrigger, no stuck notes |
| T9 | Route reconnect | Unplug/replug iRig during app open | Diagnostics update; audio recovers after reconnect |
| T10 | Interruption | Incoming call or alarm | Audio resumes after interruption ends |
| T11 | Pad preview | Disconnect MIDI, tap a pad on Live or Samples | Short preview plays without crash |
| T12 | On-screen keyboard | Open Settings → Show Keyboard, play notes | Notes play at selected instrument |
| T13 | Background | Send app to background during held note | Notes stop; no stuck audio on return |
| T14 | Live set | Save, switch, and restore a live set | Favorites and volumes restore correctly |

## Automated tests

Unit tests cover MIDI decoding and transposition math.

```bash
xcodebuild test -project CustomSoundBank.xcodeproj -scheme CustomSoundBank \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```
