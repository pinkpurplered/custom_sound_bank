# Hardware Setup: iRig Pro I/O

## Connections

1. Connect the iRig Pro I/O to your iPhone with the included Lightning/USB cable.
2. Connect your MIDI controller MIDI OUT to the iRig MIDI IN using the included 2.5 mm TRS to 5-pin DIN adapter/cable.
3. Connect headphones, powered speakers, or a mixer to the iRig 1/8" stereo output.

## Power

- Use AA batteries or the optional DC supply for standalone use.
- For long sessions, use the DC supply so the iPhone can charge while performing.

## iOS audio routing

- Launch **Custom Sound Bank** after the iRig is connected.
- Open **Settings** (slider icon on the Live tab) and confirm diagnostics show the iRig as the active output.
- If audio is still on the iPhone speaker, reconnect the interface and tap **Reconnect MIDI**.

## Troubleshooting

| Symptom | Check |
| --- | --- |
| No MIDI input | Set channel to **All** or match your keyboard's transmit channel; pick the correct device under **Input Device**; cable in MIDI IN |
| No sound at speaker | iRig output volume; cable into powered speaker or mixer line input |
| High latency | Close background apps; keep sample rate at 44.1 kHz |
| Stuck notes | Tap **All Notes Off** in Settings |
