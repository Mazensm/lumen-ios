# Lumen

**A camera that talks, for blind and low-vision people.** Point your iPhone and Lumen reads text aloud, tells you which bill you're holding, describes what's around you and where people are, and turns light into sound. Everything runs on the device, so it works offline and nothing you point it at is uploaded.

![Swift](https://img.shields.io/badge/Swift-5-orange) ![iOS 17+](https://img.shields.io/badge/iOS-17%2B-blue) ![CI](https://github.com/Mazensm/lumen-ios/actions/workflows/ci.yml/badge.svg)

About 2.2 billion people have a vision impairment. Everyday things like a medicine label, a street sign, an elevator panel, or which bill is a $20 shouldn't need another person's help.

## Modes

| Mode | What it does |
| --- | --- |
| **Text** | Reads signs, labels, and pages as the camera finds them. "Read all" reads the whole frame top to bottom. |
| **Money** | Identifies US banknotes ($1 to $100) with a haptic tap, and only re-announces when a different bill appears. |
| **Scene** | Describes the surroundings and where people are: "Two people: on your left and ahead." |
| **Light** | A tone that rises in pitch as it gets brighter, for finding windows, lights left on, or a lit screen. |

It also has a flashlight toggle for reading in the dark, Repeat, and Pause.

## Design decisions that matter for real users

- **It doesn't chatter.** Live OCR gives slightly different text on every frame, and a reader that speaks on every frame is unusable. `TextStabilizer` waits until the same text shows up on 3 of the last 5 frames (word-set similarity, tolerant of OCR mistakes like `tab1et`) and won't repeat what it just said.
- **It won't guess about money.** `CurrencyReader` only trusts numbers when the text actually looks like a US bill ("FEDERAL RESERVE", "IN GOD WE TRUST", and so on), so a receipt saying "Total 20.00" is never read as a $20. It handles traps like "ONE HUNDRED" (not a $1) and "LEGAL TENDER" (not a $10). `CurrencyVoter` requires agreeing frames before speaking.
- **It respects the person's settings.** Speech uses the voice and rate already set for VoiceOver (`prefersAssistiveTechnologySettings`), ducks other audio, and works with the silent switch on.
- **It's built for touch and VoiceOver.** Four large mode targets (84 pt), labelled controls with selected traits, a high-contrast output card with Dynamic Type, and the camera preview hidden from VoiceOver.
- **It's private by design.** Apple Vision runs on device, with no network code at all.

## Architecture

```
Lumen/
  Core/      pure, tested logic: TextStabilizer, CurrencyReader + CurrencyVoter,
             SceneDescriber (labels + people positions), LightMeter, AssistMode
  Camera/    AVCaptureSession, per-mode throttled Vision analysis, preview
  Audio/     AVSpeechSynthesizer wrapper, AVAudioEngine sine tone generator
  App/       AssistModel (@MainActor state machine), app entry
  Views/     SwiftUI
```

Frames are analyzed on a background queue at a mode-specific rate (Vision text about 2.5 times a second, the light meter 10 times a second, sampling the luma plane on a 16-pixel grid). Results hop to the main actor, where the pure-logic layer decides whether anything is worth saying.

## Tests

Unit tests cover text stabilization (jitter, repeats, noise, scene changes), banknote reading (every denomination format, "one hundred" vs "one", "tender" vs "ten", receipts, serial numbers, ties), the voting logic (agreement, no repeats, re-announcing after a bill is removed, flicker), light-to-pitch mapping, and scene and people descriptions. CI runs them on an iOS simulator on every push.

## Run it

Open `Lumen.xcodeproj` in Xcode 16+ and run it on an iPhone (the simulator has no camera).

## Not a mobility aid

Lumen is an assistive tool, not a replacement for a cane, a guide dog, or orientation and mobility training. Scene descriptions are best-effort.

## License

MIT © Mazen Mohammed
