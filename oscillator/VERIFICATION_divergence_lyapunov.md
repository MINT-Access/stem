# oscillator/ — verification of task 3: fixes, divergence and lyapunov modes

Measured on 2026-10-31, macOS 26.7.1 (Tahoe) on ARM64, Wolfram 15.0.1. Nothing is committed.

## Commands

```sh
# Part A
wolframscript -file <every */tests/test_*.wl>                                   # 37 files, with and without the guard
wolframscript -file dynamical/main.wl -- --simulation.mode=sweep
wolframscript -file dynamical/experiments.wl
wolframscript -file oscillator/main.wl -- --simulation.mode=sweep --simulation.oscillator.sweep.preset=<cascade|talk|overview>
wolframscript -file dynamical/main.wl -- --simulation.mode=<m> --simulation.dynamical.sweep_announcements.enabled=false   # cmp
# Part B
wolframscript -file oscillator/main.wl -- --simulation.mode=divergence --simulation.oscillator.divergence.preset=<chaos|window|rolling|period2|linear>
wolframscript -file oscillator/main.wl -- --simulation.mode=lyapunov --simulation.oscillator.lyapunov.preset=<cascade|talk|overview>
wolframscript -file tools/smoke_test.wl -- --quick
```

Each run was timed with every console line prefixed by the seconds since its start. WAV and GIF values were also read back with Python (`wave`, PIL).

## Part A

### 1. Item 41: a test file that stops early now exits 1

#### Finding

`wolframscript -file` exits 0 when a script stops before its end. A probe file showed this for each of these cases:
- a syntax error: exit 0;
- `Abort[]`: exit 0;
- an uncaught `Throw[1]`: exit 0;
- a file with no `Exit` at all: exit 0.

`$Epilog` is not run at the end of a `-file` script, so a footer or exit hook cannot catch any of these.

#### Fix

- stem-core had no test helper. The fix is a new one: `stem-core/tests/harness.wl`, defining `STEMTestGuard[]`.
- All 37 `*/tests/test_*.wl` files start with `Get[.../stem-core/tests/harness.wl]; STEMTestGuard[];`.
- The guard reads the file again with `Get` inside `CheckAbort` and `Catch`.
- wolframscript's `Exit[n]` is a tagged `Throw[wsExitCode[n]]`. The guard passes it on, so the footer's own exit code stands.
- Anything else prints one `[FAIL]` sentence naming the cause and exits 1.

#### Probe files (scratchpad), with the guard

- Footer reached, 1 passed: exit 0.
- Footer with a failed test: exit 1.
- Syntax error: exit 1, "(a syntax error)".
- Comment holding `f(x*)`, which closes it early: exit 1, "(a syntax error)".
- `Abort[]`: exit 1, "(an abort)".
- `Throw[1]`: exit 1, "(an uncaught Throw[1])".
- `Throw[2, "tag"]`: exit 1, "(an uncaught Throw[2, "tag"])".
- No `Exit` at the end: exit 1, "(the end of the file without an Exit)".

#### Proof in the repo

- I made `oscillator/tests/test_zz_broken.wl`, a copy of the oscillator tests with a comment holding `*)`, and ran it.
- With the guard: exit 1, "[FAIL] test_zz_broken.wl stopped before its Results line (a syntax error), so the run exits with code 1."
- The same file without the two guard lines: exit 0, with no Results line.
- Both scratch files were deleted (`ls oscillator/tests` shows only `test_oscillator.wl`).

#### No change to results

- All 37 test files were run at HEAD (a scratch worktree) and with the guard.
- Exit code and Results line are identical for all 37 (`diff`).
- Totals: 973 passed in both.
- One failure appeared identically in both runs: `test_speech.wl`'s check that temporary files are deleted.
- The cause was the two batches running at the same time and sharing `$TemporaryDirectory`. Run alone, `test_speech.wl` gives 27 passed, 0 failed.

### 2. Item 42: doubling words at the known thresholds

The new stem-core function `STEMAnchorAnnouncements` moves each doubling word, and for dynamical the first "chaos", to the first grid step at or past the known value. Windows keep grid detection.

#### dynamical sweep

Anchors: r1 = 3, r2 = 1 + √6, r3 = 3.5441, r4 = 3.5644, onset 3.5699. Each word's time into the audio, before → after:

- "period two": r = 2.981 at 117.32 s → r = 3.002 at 121.80 s. The 660 Hz marker at r = 3 sounds at 121.01 s.
- "period four": r = 3.4439 at 215.88 s → r = 3.4499 at 217.16 s.
- "period eight": r = 3.5431 at 237.00 s → r = 3.5461 at 237.64 s.
- "period sixteen": r = 3.5641 at 241.48 s → r = 3.5671 at 242.12 s.
- "chaos": r = 3.5701 at 242.97 s → r = 3.5701 at 243.61 s. Same step; it now waits for "period sixteen" to finish.
- "window, period three", "window, period six" and "chaos": unchanged at 297.80 s, 301.00 s and 302.90 s.

#### oscillator `cascade`

Anchors: the bisected γ1..γ4 (`CascadeThresholds`): 1.066376, 1.079315, 1.082084 and 1.082680.

- "period two": γ = 1.0661 at 55.43 s → 1.0664 at 57.35 s.
- "period four": 1.0793 at 139.91 s → 1.0794 at 140.55 s.
- "period eight": 1.0821 at 157.83 s → 1.0821 at 157.83 s.
- "period sixteen": 1.0827 at 161.67 s → 1.0827 at 161.67 s.
- "chaos": 1.0829 at 163.16 s, unchanged (grid detection, as specified).

#### oscillator `talk`

- "period two": 1.0662 at 34.29 s → 1.0664 at 34.93 s.
- "period four", "period eight" and "period sixteen": unchanged (1.0794 at 76.53 s, 1.0822 at 85.49 s, 1.0828 at 87.41 s). The grid already sits at or past each threshold.

#### oscillator `overview`

- "period two" at 1.067 (41.94 s) and "period four" at 1.080 (50.26 s): unchanged.
- The 0.001 grid's first step past each threshold is the step that showed it.

The outros now state the bisected values: "the period doubled at gamma 1.0664, 1.0793, 1.0821 and 1.0827".

### 3. Item 43: inside chaos, only windows of period ≤ 6

- Config key: `announce_max_window_period` (oscillator) and `max_window_period` (dynamical), default 6.
- A longer window counts as chaos.
- `cascade`, 7 words (was 15; none waits now): "period two" 1.0664, "period four" 1.0794, "period eight" 1.0821, "period sixteen" 1.0827, "chaos" 1.0829, "window, period six" 1.0845, "chaos" 1.0846.
- `talk`, 5 words (was 13): "period two" 1.0664, "period four" 1.0794, "period eight" 1.0822, "period sixteen" 1.0828, "chaos" 1.0830.
  - Its windows (12, 7, 10) are all filtered out.
- `overview`, 16 words, unchanged:
  - "period two" 1.067, "period four" 1.080, "chaos" 1.083;
  - "window, period three" 1.110, "chaos" 1.149;
  - "window, period four" 1.264, "chaos" 1.270;
  - "window, period two" 1.284, "window, period one" 1.291, "window, period two" 1.424, "window, period four" 1.460;
  - "chaos" 1.478, "window, period four" 1.486, "window, period two" 1.489, "chaos" 1.496;
  - "window, period five" 1.509.
- dynamical: its windows (3 and 6) are not affected.

### 4. dynamical/experiments.wl

- Command: `wolframscript -file dynamical/experiments.wl`.
- Exit code: 0.
- Wall-clock: 129 s.
- Wolfram messages: 0.
- The sweep experiments (`sweep_full`, `sweep_fast_rhythm`, `sweep_cascade_zoom`, …) wrote their WAV, GIF and CSV.
- It ends with "All experiments complete".

### Shared-code moves and dynamical byte identity

- dynamical's lyapunov tones and divergence separation voice moved to stem-core `tones.wl`, so oscillator/ uses the same code (`STEMLyapunovTones`, `STEMSeparationTone`, `LyapunovToneHz` and the rest).
- Command: `wolframscript -file dynamical/main.wl -- --simulation.mode=<m> --simulation.dynamical.sweep_announcements.enabled=false`, then `cmp` against the baseline taken before task 2.
- sweep_audio.wav: identical.
- iterate_audio.wav: identical.
- lyapunov_audio.wav: identical.
- divergence_audio.wav: identical.
- `dynamical/tests/test_model.wl`: 114 passed, 0 failed.

## Part B: divergence mode

### Design

- Two pendulums start at φ(0) = −π/2 and −π/2 + δ, with φ'(0) = 0, and run 40 drive periods at 1 s each.
- |Δφ| is the difference of the unwrapped angles, as in Taylor's figures and checks 7–8.
- Left channel: pendulum A. Right channel: pendulum B. Each is iterate mode's tone, with a shared speed scale.
- Centre: the separation voice, from dynamical via stem-core. δ sounds at 220 Hz and π at 880 Hz, linear in Log10 between them, and the voice holds at the top above π.
- The voice's floor is δ²/π, which puts the bottom at 55 Hz. With the first draft's fixed 1e-12 floor, δ = 1e-3 runs went down to 6 Hz.
- Saturation marker: 1320 Hz, 0.12 s, at the first time |Δφ| reaches π.
- Clicks at the drive maxima.
- The spoken intro and outro are padded to the longest of the five presets: 17.11 s and 6.38 s.

### chaos (γ 1.105, δ 1e-4)

- |Δφ| first exceeds 1: t = 14.936 T, in cycle 15.
- |Δφ| first reaches π: t = 16.04 T (marker at 33.55 s into the audio).
- Largest |Δφ|: 3.425 rad.
- Growth slope: 0.7246 per period (26 peaks).
- Levelling: plateau 2.42 rad, reached within a factor 2 in cycle 15.
- Taylor (fig. 12.13): about 3.5 at t = 16. This run's cycle-17 peak (t = 16 to 17) is 3.38.

### window (γ 1.13, δ 1e-3)

- Largest |Δφ|: 0.0312 rad; it never exceeds 1.
- Decay slope: −1.2673 per period (11 cycle peaks).
- Cycle peaks: 0.0311 in cycle 9 (t = 8 to 9) and 2.45e-8 in cycle 21 (t = 20 to 21), 6.1 orders apart.
- No levelling: the median of the last 10 cycle peaks is 2.79e-8.

### rolling (γ 1.503, δ 1e-3)

- |Δφ| first exceeds 1: t = 8.706 T, in cycle 9.
- |Δφ| first reaches π: t = 9.477 T.
- Growth slope: 0.7710 per period (15 peaks).
- Levelling: plateau 24.9 rad, reached in cycle 11. Taylor: grows for 9–10 cycles and levels by t ≈ 15.
- Largest |Δφ|: 53.07 rad. That exceeds 2π because the two pendulums roll over the top different numbers of times and |Δφ| uses unwrapped angles.

### period2 (γ 1.078, δ 1e-3)

- Largest |Δφ|: 0.00151 rad.
- Decay slope: −0.1634 per period (38 cycle peaks).
- Last cycle peak: 6.8e-7.

### linear (γ 0.2, δ 1e-3)

- Decay slope: −2.2444 per period (5 cycle peaks), against −β = −2.3562.
- The separation reaches the 1e-8 floor by cycle 9.

### Checks 16–17

- They are computed in divergence mode from the 40-period chaos and window runs, with Taylor's parameters.
- Checks 7–8 still run on every run of the app (100-period runs). The two pairs have separate homes on purpose: 7–8 guard the model in every mode, while 16–17 check the runs this mode plays.
- Check 16: |Δφ| exceeds 1 at t = 14.936 ≤ 16, and the slope is 0.7246 > 0. PASS.
- Check 17: 0.0311 → 2.453e-8 from cycle 8 to cycle 20, 6.10 orders ≥ 4 (Taylor: six). PASS.

### Run times and outputs

- Run times: chaos 61 s, window 62 s, rolling 63 s, period2 62 s, linear 63 s.
- Each preset: WAV 64.293 s; GIF 643 frames at 10 fps, 64.30 s, 1226×656 px; GIF−WAV +0.007 s; CSV 801 rows (every T/20), no broken row; exit 0; no messages.
- Separation voice range per preset:
  - chaos: 69.2 to 880 Hz;
  - window: 55 to 397.8 Hz;
  - rolling: 58.7 to 880 Hz;
  - period2: 55 to 236.3 Hz;
  - linear: 55 to 220 Hz.

## Part B: lyapunov mode

### Method

- At each γ, sweep mode's `SweepRun` gives the period and the words: transient 500, 100 samples, tolerance 1e-3.
- λ1 and λ2 come from Benettin's method: stem-core's new `STEMLyapunovSpectrum` on `DDPFlowSystem`.
- One step is one drive period, carrying the state and the variational matrix; QR runs every period.
- The exponents are averaged over 200 periods, starting from the first recorded sample.
- Units: per unit time, which is per drive period since T = 1.
- Cost: 0.45–0.53 s per γ.

### Sound

- Dynamical's lyapunov sound: a 220 Hz reference and the λ1 tone at 1 octave per unit, with harmonics 1, 0.25 and 0.12.
- Floor: −1.5 (set to −0.5 afterwards; see the addendum at the end).
- One γ step lasts 0.64 s, the same as sweep mode.
- The markers and words are the sweep's (same plan); for example cascade "period two" is at γ 1.0664 in both modes.

### Check 18: λ1 + λ2 = −2β = −4.712389 at every grid point

- Largest difference: 2.91e-11 over the cascade grid, 2.91e-11 over talk, 9.09e-10 over overview.
- Tolerance: 1e-3. PASS.
- QR preserves the determinant exactly, so this mostly tests the variational integration.

### Check 19: linear, γ = 0.2

- λ1 = −2.356093 and λ2 = −2.356296, against −β = −2.356194. PASS within 1e-3.
- Averaging: 3000 periods. The multipliers form a complex pair, so the finite-time exponents converge as 1/N.
- Measured in a prototype: 200 periods leave 0.0098, 1000 leave 0.0021, 3000 leave 1.0e-4.

### Check 20: λ1 at the thresholds and at Taylor's values (1000 periods)

At the bisected thresholds (|λ1| ≤ 0.02 required):
- γ1 = 1.066376: λ1 = −0.00012.
- γ2 = 1.079315: λ1 = −0.00054.
- γ3 = 1.082084: λ1 = −0.00044.
- γ4 = 1.082680: λ1 = +0.000061.

Signs at Taylor's values:
- 1.065: −0.0485 (negative expected).
- 1.078: −0.1217 (negative expected).
- 1.081: −0.4267 (negative expected).
- 1.105: +0.7002 (positive expected).
- 1.13: −1.346 (negative expected).
- 1.503: +1.044 (positive expected).

Result: PASS.

### Check 21: λ1 at 1.105 against the other two estimates

- λ1(1.105) = 0.7002 per period.
- Divergence growth slope (chaos preset): 0.7246.
- Taylor's four orders in 16 cycles: ln(10⁴)/16 = 0.5756.
- All three are positive and of the same order. PASS, on sign only; their agreement is not judged.

### Run times per preset

- cascade: 311 s (sweep 91.1 s, exponents 144 s, checks 18–21 about 33 s, GIF 22 s).
- talk: 198 s (sweep 48.3 s, exponents 79.3 s).
- overview: 681 s, i.e. 11.4 min, under the 15-minute limit (sweep 351.6 s, exponents 227.6 s, GIF 40 s).

### Outputs per preset

- cascade WAV: 198.425 s, of which 15.14 s intro, 172.80 s tones and 9.68 s outro.
- cascade GIF: 397 frames of 0.5 s, 198.50 s, 1200×840 px; GIF−WAV +0.075 s.
- talk WAV: 121.288 s.
- talk GIF: 243 frames, 121.50 s; GIF−WAV +0.212 s.
- overview WAV: 345.658 s.
- overview GIF: 691 frames, 345.50 s; GIF−WAV −0.158 s.
- CSVs (one row per γ, no broken row): 271, 151 and 501 rows.
- λ1 tone range:
  - cascade: 77.8 to 291.6 Hz, A-weighting correction −2.4 to +11.5 dB;
  - talk: 77.8 to 303.9 Hz;
  - overview: 77.8 to 624.6 Hz, correction −7.3 to +11.5 dB.
- Where λ1 is positive: cascade 41 of 271 values of γ (largest 0.41), talk 34 of 151 (0.47), overview 171 of 501 (1.51).

## Tests

- `oscillator/tests/test_oscillator.wl`: 81 passed, 0 failed, exit 0, 20 s. New since task 2:
  - 4 for the window limit and the anchors;
  - 3 for `STEMLyapunovSpectrum` on constant matrices: eigenvalues −1 and −3 recovered to 1e-10, a complex pair 0.5 ± i gives 0.5 and 0.5, and the exponents sum to the trace;
  - 2 for the unforced damped pendulum: λ1 + λ2 = −2β to 1e-9, and both within 0.05 of −β;
  - 5 for checks 16–20 at reduced resolution: 22-period divergence runs, exponents over 300 periods after a 300-period transient, check 19 kept at 3000 periods.
- All 37 test files with the guard: every one exits 0; 988 passed, 0 failed.
- That includes dynamical 114, stem-core gifsync 54, loudness 31, platform 21 and speech 27.

## Smoke test

- Command: `wolframscript -file tools/smoke_test.wl -- --quick`.
- Exit code: 0.
- Duration: 430 s.
- Report: `smoke_test_MacOSX-ARM64_2026-10-31_1133.txt`.
- dynamical line: sweep, OK, 62.6 s, WAV 338.29 s, peak −1.07 dBFS, GIF−WAV 0.215 s.
- oscillator line: iterate, OK, 43.7 s, WAV 75.99 s, GIF−WAV 0.012 s.
- Summary: 7 of 7 apps wrote a WAV; every GIF export succeeded; demo.wl OK, 4/4 runs passed, no step skipped. Messages: none.

## Findings

1. **The spec's lyapunov floor of −1.5 clashes with the λ tone's harmonics.**
   - With 1 octave per unit, the 2nd harmonic passes through the reference at λ = −1, a false beat. The console warns about it on every run.
   - The A-weighting correction reaches +11.5 dB at 78 Hz.
   - dynamical's floor of −0.5 avoids both.
   - Kept as specified; open item 44.
2. **The first draft fitted the converging runs' slope to noise.** It fitted their local peaks, which are mostly the noise floor, and gave −0.09 for the window. It now fits the cycle peaks.
   - window: −1.27, against λ1 = −1.35.
   - period2: −0.16, against λ1 = −0.12.
   - linear: −2.24, against −β = −2.36.
3. **The separation voice's floor is now relative to δ.** It is δ²/π, so the voice goes no lower than 55 Hz. The fixed 1e-12 floor had sent it to 6 Hz.
4. **The intro's padding was reported as a pause.** The timing line said "0.5 s pause" when the intro was padded to its slot. `PrintTiming` now counts the padding as part of the intro.
5. **Rolling's |Δφ| grows past 2π.** It reaches 53 rad because it uses unwrapped angles. Taylor's footnote (Δφ < 2π) applies to wrapped angles. The separation voice holds at π either way.
6. **Open items added:** 44 (the floor) and 45 (`experiments.wl` covers iterate presets only). Item 39 was extended to the new modes. Items 41, 42 and 43 are marked done.

## Addendum: lyapunov floor −0.5 (item 44)

The floor default is now −0.5, as in dynamical. Rerun:

```sh
wolframscript -file oscillator/main.wl -- --simulation.mode=lyapunov --simulation.oscillator.lyapunov.preset=talk
```

- Exit code: 0.
- Run time: 197.7 s.
- λ1 tone: 155.6 to 303.9 Hz (was 77.8 to 303.9 Hz).
- A-weighting correction: −2.7 to +3.3 dB (was up to +11.5 dB at the floor).
- Harmonic-crossing warning: not printed.
- WAV: 121.288 s (unchanged).
- GIF: 243 frames, 0.212 s longer than the WAV.
- Loudness: −17 LUFS integrated, peak −10.56 dBFS.
- Checks 1–9 and 18–21: all PASS.
