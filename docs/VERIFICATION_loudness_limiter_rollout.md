# Loudness limiter rollout (v1.8.0 series, task 1) — verification

Measured on 14–15 December 2026, macOS 26.7.3 (Tahoe) on ARM64, Wolfram
15.0.1. Not committed.

## Method

- Each app ran its default mode once (images: `--simulation.mode=hsb`) in
  one kernel, with `NormalizeToLoudness` wrapped to record the buffer it
  received (scratchpad `meas.wl`).
- That same buffer was then normalised twice: as the app does today
  (`NormalizeToLoudness`, −17 LUFS, peak ceiling 0.97), and with
  `LimitedNormalizeToLoudness` (ceiling −1 dBFS, 5 ms attack, 50 ms
  release, the lorenz settings). Both were written as 16-bit WAVs and
  measured from the files.
- LUFS: stem-core `MeasureIntegratedLoudness`. Peak: the sample peak.
- Maximum gain reduction: `$StemLastLimiter["maxReductionDB"]`.
- Fraction under reduction: the share of samples whose limiter gain is
  more than 0.1 dB below unity (also given at 0.01 dB and 1 dB).
- Contrast: RMS of every 1 s window on a 0.1 s hop, over the sonified
  part only (spoken intro and pause left out), both channels; loudest
  window minus quietest window whose RMS is above −60 dBFS before
  limiting, in dB. The same windows are used before and after. The value
  does not change with a −50 or −70 dBFS floor, except lagrange (below).
- Rule (from the task): limiter on where the maximum reduction is at most
  3 dB and the contrast changes by at most 1 dB; otherwise off, with a
  console sentence and a README note.

## Corrections to the task's figures

- relativity chirp: the smoke reports' −24.57 LUFS is `stellar.wav`, the
  longest of the four WAVs chirp mode writes (the smoke test measures the
  longest). `chirp.wav` itself measures −24.16 LUFS. Both are measured
  below.
- lagrange l4: −16.93 LUFS is above the target, not below it, and its
  peak is −4.74 dBFS, far from the ceiling. The single gain step of
  `NormalizeToLoudness` lands 0.07 LU above the target; why was not
  investigated.
- waves ripple: −17.00 LUFS in every report, peak −6.75 to −9.03 dBFS;
  not held back.
- montecarlo sweep is not seeded (only quench is), so its loudness differs
  from run to run: −19.66 LUFS on Linux and Windows, −19.47 on the Mac
  report of 8 December, −17.39 and −18.10 in two runs here. It was
  measured over 20 seeded runs as well (section 2).

## 1. relativity, chirp

`chirp.wav` (3.58 s, mono):
- LUFS before: −24.16
- LUFS after: −17.02
- Peak before: −0.26 dBFS
- Peak after: −1.00 dBFS
- Maximum gain reduction: 8.78 dB, at 3.38 s (the merger)
- Fraction under reduction (> 0.1 dB): 7.19 % (> 0.01 dB: 7.34 %; > 1 dB: 3.80 %)
- Contrast before: 5.57 dB
- Contrast after: 4.72 dB
- Contrast change: −0.85 dB
- Decision: off (reduction 8.78 dB > 3 dB).

`gw150914.wav`: the same model as `chirp.wav`; every value identical.

`stellar.wav` (28.96 s, the smoke reports' file):
- LUFS before: −24.57
- LUFS after: −17.00
- Peak before: −0.26 dBFS
- Peak after: −1.00 dBFS
- Maximum gain reduction: 9.02 dB, at 28.75 s (the merger)
- Fraction under reduction (> 0.1 dB): 1.82 %
- Contrast before: 10.05 dB
- Contrast after: 8.62 dB
- Contrast change: −1.43 dB
- Fails both conditions.

`gw170817.wav`: −17.00 LUFS, peak −2.45 dBFS, no reduction; reaches the
target without the limiter.

The 1 s contrast understates the effect here: the limiting falls on the
last 0.1–0.2 s before the merger, the loudest part of the inspiral.

## 2. montecarlo, sweep

Harness run, default mode (the first of two):
- LUFS before: −17.39
- LUFS after: −17.00
- Peak before: −0.26 dBFS
- Peak after: −1.00 dBFS
- Maximum gain reduction: 1.12 dB, at 30.7 s of the sonified part
- Maximum gain reduction in the spoken intro: 0 dB
- Fraction under reduction (> 0.1 dB): 0.19 % (> 0.01 dB: 0.48 %; > 1 dB: 0.01 %)
- Contrast before: 9.50 dB
- Contrast after: 9.50 dB
- Contrast change: 0.00 dB

Second harness run: −18.10 LUFS before, maximum reduction 1.84 dB, contrast
10.49 dB before and after.

20 seeded runs (`SeedRandom[1..20]`, `RunSweepMode` + `SonifyIsingRun` with
the app's config, the same 19.97 s spoken intro):
- LUFS before: −17.00 to −19.41
- Runs already at −17 LUFS without limiting: 7 of 20
- Maximum gain reduction: 0 to 3.15 dB
- Runs over 3 dB: 2 (seed 1: 3.05 dB; seed 13: 3.15 dB)
- Fraction under reduction (> 0.1 dB): 0 to 0.36 %
- Contrast: 8.52 to 10.47 dB
- Contrast change: 0.00 dB in all 20

The WAV on disk before this work (`sweep_audio.wav`, 13 December): −17.00
LUFS, peak −1.30 dBFS, no reduction.

The smoke reports' run (−19.66 LUFS at −0.26 dBFS) could not be
reproduced. Lifting it to −17 LUFS needs 2.66 dB of gain, and its peak
then lies 3.40 dB above the −1 dBFS ceiling, so the limiter would have
taken at least 3.4 dB off it.

Where the limiting falls (seeds 1, 3, 13; a 61.44 s sonified part): on
the file's loudest sample. In seed 1 that is the 440 Hz T_c-crossing
accent at 30.73 s (T = 2.214); in seeds 3 and 13 it is a 660 Hz
susceptibility-peak accent at 28.27 s (T = 2.357). The loudest 1 s window
is elsewhere, in the first 10 s (high T) in all 20 runs, so the 1 s
contrast does not see the limiting.

- Decision: off (reduction over 3 dB in 2 of 20 seeded runs and, by the
  calculation above, in the smoke reports' run).

## 3. lagrange, l4

- LUFS before: −16.93
- LUFS after: −17.00
- Peak before: −4.74 dBFS
- Peak after: −4.81 dBFS
- Maximum gain reduction: 0 dB
- Fraction under reduction: 0
- Contrast before: 46.57 dB
- Contrast after: 46.57 dB
- Contrast change: 0.00 dB
- Decision: on.

The contrast depends on the floor here (36.61 dB at −50 dBFS, 56.84 dB at
−70 dBFS): the libration fades to near-silence. The change is 0.00 dB at
every floor. The only effect of the limiter path is its loudness loop,
which brings the file from −16.93 to −17.00 LUFS.

## 4. waves, ripple

- LUFS before: −17.00
- LUFS after: −17.00
- Peak before: −9.03 dBFS
- Peak after: −9.03 dBFS
- Maximum gain reduction: 0 dB
- Fraction under reduction: 0
- Contrast before: 29.11 dB
- Contrast after: 29.11 dB
- Contrast change: 0.00 dB
- Decision: on (no effect on this signal).

## 5. images, hsb

- LUFS before: −18.00
- LUFS after: −17.01
- Peak before: −0.26 dBFS
- Peak after: −1.00 dBFS
- Maximum gain reduction: 1.84 dB, at 10.21 s, in the spoken intro (18.85 s with the pause)
- Maximum gain reduction in the sonified part: 0 dB
- Fraction under reduction (> 0.1 dB): 3.34 % (> 0.01 dB: 6.32 %; > 1 dB: 0.39 %)
- Contrast before: 1.66 dB
- Contrast after: 1.66 dB
- Contrast change: 0.00 dB
- Decision: on.

The peak that held hsb back is in the spoken intro (macOS voice
Samantha). Another voice (espeak-ng on Linux, System.Speech on Windows)
will give other values; they were not measured.

## 6. What changed

- `lagrange/config.json`: `audio.limiter` enabled, modes `["l4"]`.
- `waves/config.json`: `audio.limiter` enabled, modes `["ripple"]`.
- `images/config.json`: `audio.limiter` enabled, modes `["hsb"]`.
  `images/main.wl` now calls `LimitedNormalizeToLoudness` when
  `LimiterSettings[cfg]` is set (its export does not go through
  `RenderAudio`).
- lagrange, waves and images print the limiter sentence after their WAV.
  It moved from `lorenz/main.wl` into stem-core as `STEMLimiterLine`,
  with the same wording; lorenz uses it.
- montecarlo (sweep) and relativity (chirp, every chirp WAV): the limiter
  stays off. New stem-core `STEMLoudnessShortfallLine` prints one sentence
  when the written WAV is more than 0.05 LU below −17 LUFS, e.g.
  "Loudness: chirp.wav measures -24.16 LUFS, below the -17 LUFS target,
  because the signal's own peaks carry the information (the amplitude
  rising to the merger, which is the inspiral itself), so they are not
  limited." Both READMEs have a "Loudness" section with the reason.
- `docs/APPS.md`: an `audio.limiter` row for lorenz, lagrange, waves and
  images. AGENTS.md and stem-core/AGENTS.md list the two new helpers.
- Modes not measured (lagrange l5 and l1, waves interference, images
  brightness, colour and scan_horizontal, montecarlo critical and quench,
  relativity geodesic) are unchanged.

## 7. Runs after the change

Each app once, default mode (images hsb), exit 0, no Wolfram messages:

- lagrange l4: −17.00 LUFS, peak −4.81 dBFS; limiter sentence, 0 dB
- waves ripple: −17.00 LUFS, peak −9.11 dBFS; limiter sentence, 0 dB
- images hsb: −17.01 LUFS, peak −1.00 dBFS; limiter sentence, 1.84 dB
- relativity chirp: `chirp.wav` −24.16 LUFS, `stellar.wav` −24.57 LUFS,
  peak −0.26 dBFS; the shortfall sentence for chirp.wav, gw150914.wav and
  stellar.wav, not for gw170817.wav
- montecarlo sweep: −17.01 LUFS, peak −0.26 dBFS; this run reached the
  target, so no sentence. The sentence was checked on the −17.39 LUFS
  file from section 2, where it prints; on the limited version
  (−17.00 LUFS) it does not.
- lorenz (helper change): −17.02 LUFS, peak −1.00 dBFS, maximum reduction
  10.22 dB, the same sentence as before.

## 8. Tests

- montecarlo/tests/test_model.wl: 19 passed, 0 failed, exit 0
- relativity/tests/test_model.wl: 16 passed, 0 failed, exit 0
- lagrange/tests/test_model.wl: 51 PASS lines, 0 FAIL, exit 0
- waves/tests/test_model.wl: 23 passed, 0 failed, exit 0
- images/tests/test_model.wl: 51 passed, 0 failed, exit 0
- lorenz/tests/test_model.wl: 34 passed, 0 failed, exit 0
- stem-core/tests/test_loudness.wl: 31 passed, 0 failed, exit 0

## 9. Smoke test

`tools/smoke_test.sh --quick`, 15 December 2026, 07:10 to 07:16:
- Exit code: 0
- Apps that wrote a WAV: 7 of 7
- GIF exports failed: 0
- Pendulum frame clipping: PASS, 500 frames
- demo.wl --quick: 4 of 4 runs
- Wolfram messages: none

The quick run covers none of the five apps' changed modes (its apps are
dynamical, henon, images brightness, mandelbrot, oscillator, pendulum and
signal); section 7 covers them. The full smoke test was not run.
