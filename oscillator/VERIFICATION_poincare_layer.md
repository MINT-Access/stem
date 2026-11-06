# Verification: iterate mode, Poincaré note layer

Date: 2026-11-06. macOS ARM64, Wolfram 15.0, SpeechSynthesize narration.
Not committed.

## What changed

- `sonification.oscillator.iterate.layer`: `angle`, `poincare` or `both`.
  - The default is `both`.
  - `angle` is the earlier behaviour.
  - `poincare` keeps the clicks and the marker and drops the angle tone.
  - `both` ducks the angle tone to 0.3 under each note, with 10 ms ramps.
- `sonification.oscillator.iterate.poincare_low_hz`: 440.
  - This key was added; the octave runs from 440 to 880 Hz.
- `simulation.oscillator.iterate.transient_periods_audio`: 20.
  - The notes start at this drive maximum, and the 880 Hz marker moves there with them.
  - Period detection keeps `transient_periods` 30.
- Notes:
  - 0.15 s each, harmonics 1, 0.35, 0.12, amplitude 0.3;
  - one at each drive maximum, from n = 20 to the last one before the end.
- Pitch:
  - The pitch comes from the wrapped φ(nT), the value period detection compares (mod 2π).
  - It is linear in pitch over one octave: the attractor's smallest sample (n ≥ 30) sounds at 440 Hz and its largest at 880 Hz.
  - Notes for n = 20–29 that fall outside that range sit at the octave's edge. The console counts them.
- Unison threshold: 0.01 rad (the period tolerance), not 1e-6. This was your choice when asked.
  - Below that spread every note sounds at 622.3 Hz (440·√2).
  - With 1e-6, period1 (spread 6.2e-5) would have been stretched over the octave.
- Intro: in `poincare` and `both` a second sentence is added: "After the transient, one note per drive cycle; listen for how many notes before the pattern repeats."
- The CSV and the GIF are the same in every layer.
- Note amplitude: a first try at 0.45 drove the period3 WAV's peak to −0.26 dBFS, and it measured −17.14 LUFS. At 0.3 the ten peaks are −1.57 to −4.07 dBFS and every WAV measures −17 LUFS.

## Angle layer unchanged

```sh
STEM_SPEECH=off wolframscript -file oscillator/main.wl -- --simulation.oscillator.preset=period3                                            # before the change
STEM_SPEECH=off wolframscript -file oscillator/main.wl -- --simulation.oscillator.preset=period3 --sonification.oscillator.iterate.layer=angle
cmp  # both WAV and CSV against the before copies
```

- WAV: identical.
- CSV: identical.

## The ten presets, layer `both`

```sh
wolframscript -file oscillator/main.wl -- --simulation.oscillator.preset=<preset>
```

Spread is the largest minus the smallest wrapped φ(nT) for n ≥ 30, in rad.

### linear (γ 0.2)
- Smallest sample: 0.267346 rad.
- Largest sample: 0.267346 rad.
- Spread: 5.178e-9 rad (unison, 622.3 Hz).
- Notes: 40 (n = 20–59).
- Notes clamped: 0.
- WAV: 80.84 s.
- Detected period: 1.
- Run time: 52 s.

### period1 (γ 1.06)
- Smallest sample: −0.246597 rad.
- Largest sample: −0.246535 rad.
- Spread: 6.242e-5 rad (unison, 622.3 Hz).
- Notes: 40 (n = 20–59).
- Notes clamped: 0.
- WAV: 81.02 s.
- Detected period: 1.
- Run time: 52 s.

### period2 (γ 1.078)
- Smallest sample: −0.416208 rad.
- Largest sample: −0.103139 rad.
- Spread: 0.3131 rad.
- Notes: 40 (n = 20–59).
- Notes clamped: 6.
- WAV: 82.02 s.
- Detected period: 2.
- Run time: 52 s.

### period4 (γ 1.081)
- Smallest sample: −0.505032 rad.
- Largest sample: −0.0856157 rad.
- Spread: 0.4194 rad.
- Notes: 40 (n = 20–59).
- Notes clamped: 2.
- WAV: 81.91 s.
- Detected period: 4.
- Run time: 53 s.

### period8 (γ 1.0826)
- Smallest sample: −0.548633 rad.
- Largest sample: −0.0786989 rad.
- Spread: 0.4699 rad.
- Notes: 40 (n = 20–59).
- Notes clamped: 2.
- WAV: 81.99 s.
- Detected period: 8.
- Run time: 51 s.

### subharmonic (γ 1.073)
- Smallest sample: −0.360618 rad.
- Largest sample: −0.125809 rad.
- Spread: 0.2348 rad.
- Notes: 40 (n = 20–59).
- Notes clamped: 5.
- WAV: 82.89 s.
- Detected period: 2.
- Run time: 52 s.

### period3 (γ 1.077)
- Smallest sample: 0.589465 rad.
- Largest sample: 1.47535 rad.
- Spread: 0.8859 rad.
- Notes: 40 (n = 20–59).
- Notes clamped: 7.
- WAV: 82.82 s.
- Detected period: 3.
- Run time: 52 s.

### chaos (γ 1.105)
- Smallest sample: −3.03273 rad.
- Largest sample: −0.0335229 rad.
- Spread: 2.999 rad.
- Notes: 80 (n = 20–99).
- Notes clamped: 0.
- WAV: 121.22 s.
- Detected period: none up to 32.
- Run time: 73 s.

### window (γ 1.13)
- Smallest sample: 0.325521 rad.
- Largest sample: 1.14501 rad.
- Spread: 0.8195 rad.
- Notes: 80 (n = 20–99).
- Notes clamped: 0.
- WAV: 122.74 s.
- Detected period: 3.
- Run time: 73 s.

### rolling (γ 1.503)
- Smallest sample: −3.12257 rad.
- Largest sample: 3.03568 rad.
- Spread: 6.158 rad.
- Notes: 80 (n = 20–99).
- Notes clamped: 0.
- WAV: 123.10 s.
- Detected period: none up to 32.
- Run time: 73 s.

### Every preset
- Exit code: 0.
- Checks 1–9: PASS.
- Wolfram messages: none.
- Loudness: −17 LUFS integrated; peaks −1.57 (window) to −4.07 dBFS (linear).
- GIF against the WAV: within 0.042 s.
- The 880 Hz marker: at t = 20 T, the first note.
- WAV durations: about 6 s longer than before because of the intro's second sentence. Example: in period2 the intro is 16.16 s, against 10.13 s for the one sentence, so the WAV is 82.02 s instead of 76.0 s.

## Tests

```sh
wolframscript -file oscillator/tests/test_oscillator.wl
```

- Results: 94 passed, 0 failed (was 81). Exit code: 0.
- The 13 new tests cover:
  - the note range and times;
  - the attractor range from n ≥ the detection transient;
  - period 2 at 440 and 880 Hz;
  - clamping, the unison threshold and wrapping;
  - the duck envelope;
  - `angle` equal to SonifyIterate sample for sample;
  - the note count and marker for `poincare` and `both`;
  - no angle tone in `poincare`;
  - the duck ≤ 0.31 in `both`;
  - the two intro sentences.

## Notes

- In the converging presets, the notes from n = 20 to 29 are part of the transient that is heard: up to 7 of them (period3) sit at the octave's edge. From n = 30 on, every note lies inside the octave.
- Rolling's wrapped samples cover nearly the whole circle (spread 6.16 rad). Its notes jump across the octave like its angle tone does.
