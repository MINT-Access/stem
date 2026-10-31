# oscillator/ — verification of iterate mode

> Superseded in part on 2026-10-31: `chaos`, `window` and `rolling` now
> start from φ(0) = −π/2, which changes checks 3, 7 and 8 and those three
> presets, and adds check 9. The new values are in
> `VERIFICATION_followup.md`; everything else below still holds.

Measured on 2026-10-30/31, macOS 26.7.1 (Tahoe) on ARM64, Wolfram 15.0.1.
Every value below comes from the commands listed with it. Reference
values are Taylor, *Classical Mechanics*, ch. 12, sections 12.4–12.6.

## Commands

```sh
# one run per preset (the logs below come from these ten commands)
for p in linear period1 period2 period4 period8 subharmonic period3 chaos window rolling; do
  wolframscript -file oscillator/main.wl -- --simulation.oscillator.preset=$p
done
# the same ten runs in one kernel
wolframscript -file oscillator/experiments.wl
# unit tests
wolframscript -file oscillator/tests/test_oscillator.wl
# smoke test
wolframscript -file tools/smoke_test.wl -- --quick
```

The GIF frame counts, pixel sizes and WAV durations were also measured
independently of Wolfram, by reading the written files with Python (PIL
for the GIF frames and delays, `wave` for the WAV header).

## Integrator

- Method: NDSolve's automatic method (LSODA).
- PrecisionGoal: 12.
- AccuracyGoal: 12.
- MaxSteps: Infinity.
- Cross-check: an explicit 8th-order Runge–Kutta run reaches the same `subharmonic` and `period3` attractors, agreeing to 1e-9.
- PrecisionGoal 14 cannot be reached in machine precision (NDSolve::ndtol), so 12 is the tightest setting used.
- Only φ and φ' are integrated. The drive and damping work integrals come from Simpson's rule on the interpolated φ' (step T/5000), not from extra ODE components (see Findings).

## Model parameters (all presets)

- ω = 2π rad/s = 6.283185 rad/s, so T = 1 s.
- ω0 = 1.5 ω = 9.424778 rad/s.
- β = ω0/4 = 2.356194 1/s.
- φ'(0) = 0.
- Transient: 30 drive periods.
- Period tolerance: 0.01 in φ (mod 2π) and in φ'.
- Largest period tested: 32, limited to half the samples after the transient (see Findings).

## The eight correctness checks

The checks run at the start of every `main.wl` run with Taylor's parameters. All ten preset runs printed identical values.

### 1. Free decay (γ = 0, φ(0) = 0.1)

- Reference: the envelope decays at β = 2.3561945 1/s.
- Tolerance: 1 %.
- Measured fitted decay rate: 2.3561952 1/s.
- Relative error: 3.15e-7.
- Peaks fitted: 9, from 0.0197 down to 4.56e-8 rad.
- Result: PASS.

### 2. Linear amplitude (`linear`, γ = 0.2)

- Reference: γω0²/√((ω0²−ω²)² + 4β²ω²) = 0.3086975 rad.
- Tolerance: 2 %.
- Measured steady-state amplitude: 0.313384 rad.
- Relative difference: +1.518 %. The sin φ term softens the spring at 0.31 rad.
- Result: PASS.

### 3. Energy balance (`chaos`, 100 drive periods)

- Reference: E(end) − E(0) = W_drive + W_damp.
- Tolerance: residual below 1e-6 of W_drive.
- ΔE: 224.9199428 (per unit m L²).
- W_drive: 70407.91588.
- W_damp: −70182.9959.
- Residual: −3.68e-5.
- Residual / W_drive: −5.23e-10.
- Quadrature check: halving the Simpson step changes the work by 7.28e-10.
- Result: PASS.

### 4. Taylor's tables at t = 30, 31, 32

- Tolerance: 1e-3 (not loosened).
- `subharmonic` reference: −6.6438, −6.4090, −6.6438.
- `subharmonic` measured: −6.64380, −6.40899, −6.64380.
- `subharmonic` largest difference: 5.51e-6.
- `subharmonic` attractor reached: period 2, after 1 net clockwise rotation.
- `period3` reference: 13.81225, 7.75854, 6.87265.
- `period3` measured: 13.81225, 7.75854, 6.87265.
- `period3` largest difference: 4.48e-6.
- `period3` attractor reached: period 3, after 2 net anticlockwise rotations.
- Result: PASS.

### 5. Cascade periods

- Reference: periods 1, 2, 4, 8.
- `period1` (γ = 1.06): period 1, samples agree to 1.98e-4.
- `period2` (γ = 1.078): period 2, samples agree to 3.93e-3.
- `period4` (γ = 1.081): period 4, samples agree to 3.31e-7.
- `period8` (γ = 1.0826): period 8, samples agree to 1.86e-3.
- Result: PASS.

### 6. Thresholds γ1 and γ2

- Method: bisection on a Floquet multiplier of the period-1 or period-2 orbit (started at φ(0) = −π/2) passing −1. Newton refines the orbit at each γ.
- Tolerance: 1e-4.
- γ1 reference: 1.0663.
- γ1 measured: 1.066373 (bracket half-width 2.7e-7, 15 bisections).
- γ1 difference: 7.29e-5.
- γ2 reference: 1.0793.
- γ2 measured: 1.079314 (bracket half-width 3.7e-7, 12 bisections).
- γ2 difference: 1.36e-5.
- γ2 − γ1: 0.012941.
- γ3 (period 4 to 8, informational): 1.082085.
- Informational ratio (γ2 − γ1)/(γ3 − γ2): 4.6698 (Feigenbaum constant: 4.6692).
- Result: PASS.

### 7. Sensitivity in `chaos` (φ(0) = 0 and 1e-4)

- Reference: |Δφ| > 1 within 16 cycles. Taylor shows about 3.5 at t = 16.
- First time |Δφ| exceeds 1: t = 7.498.
- |Δφ| at t = 16: 2.3292.
- Peaks used for the fit: 11.
- Least-squares slope of ln|Δφ| at those peaks over the growth phase: 1.5363 per drive period (must be positive).
- Result: PASS.

### 8. Convergence in `window` (φ(0) = 0 and 1e-3)

- Reference: |Δφ| falls by at least 4 orders from cycle 8 to cycle 20. Taylor shows six.
- Peak |Δφ| in cycle 8: 0.01618.
- Peak |Δφ| in cycle 20: 2.931e-8.
- Decrease: 5.74 orders of magnitude.
- Result: PASS.

## Per preset

Every run exited with code 0 and printed no Wolfram messages and no `[FAIL]`.

### Detected period

- linear: 1 (samples agree to 8.99e-9).
- period1: 1 (1.98e-4).
- period2: 2 (3.93e-3).
- period4: 4 (3.31e-7).
- period8: 8 (1.86e-3).
- subharmonic: 2 (2.36e-7).
- period3: 3 (1.42e-6).
- chaos: no period up to 32.
- window: 3 (1.85e-7).
- rolling: no period up to 32.

### Net rotations over the whole run

- linear: 0.
- period1: 0.
- period2: 0.
- period4: 0.
- period8: 0.
- subharmonic: 1 clockwise.
- period3: 2 anticlockwise.
- chaos: 0.
- window: 1 clockwise.
- rolling: 15 anticlockwise in 100 cycles. In the first 18 cycles it made 1 net clockwise rotation against Taylor's 13 (see Findings).

### Energy balance residual / drive work

- linear: −4.28e-9.
- period1: −3.39e-10.
- period2: −4.74e-10.
- period4: −4.60e-10.
- period8: −4.23e-10.
- subharmonic: −2.78e-10.
- period3: 2.81e-11.
- chaos: −5.23e-10.
- window: −2.93e-9.
- rolling: −4.78e-10.

### WAV duration (spoken intro + tone + spoken outro, 44100 Hz stereo, −17 LUFS)

- linear: 74.804 s.
- period1: 74.990 s.
- period2: 75.988 s.
- period4: 75.872 s.
- period8: 75.953 s.
- subharmonic: 76.859 s.
- period3: 76.789 s.
- chaos: 114.409 s.
- window: 115.930 s.
- rolling: 116.290 s.

### GIF frame count (10 fps, 1226 × 656 px)

- linear: 748 frames, 74.80 s, GIF−WAV −0.004 s.
- period1: 750 frames, 75.00 s, GIF−WAV +0.010 s.
- period2: 760 frames, 76.00 s, GIF−WAV +0.012 s.
- period4: 759 frames, 75.90 s, GIF−WAV +0.028 s.
- period8: 760 frames, 76.00 s, GIF−WAV +0.047 s.
- subharmonic: 769 frames, 76.90 s, GIF−WAV +0.041 s.
- period3: 768 frames, 76.80 s, GIF−WAV +0.011 s.
- chaos: 1144 frames, 114.40 s, GIF−WAV −0.009 s.
- window: 1159 frames, 115.90 s, GIF−WAV −0.030 s.
- rolling: 1163 frames, 116.30 s, GIF−WAV +0.010 s.

### Wall-clock time per run

- 60-period presets: 51–52 s each.
- chaos: 74 s.
- window: 78 s.
- rolling: 76 s on a rerun with per-line timestamps. In the batch run it took 3671 s (see Findings).

## Unit tests

- Command: `wolframscript -file oscillator/tests/test_oscillator.wl`.
- Tests passed: 50.
- Tests failed: 0.
- Coverage: WrapAngle (8), RotationCount (5) and DetectPeriod on synthetic sequences (14, including a rolling period-1 sequence stepping by −2π). Also checks 1, 2, 3 and 5 at reduced run length, PoincareSweep with continuation, SonifyIterate and the narration conventions.

## Smoke test

- Command: `wolframscript -file tools/smoke_test.wl -- --quick`.
- Exit code: 0.
- Duration: 419 s.
- Report: `smoke_test_MacOSX-ARM64_2026-10-31_0010.txt` (gitignored).
- oscillator line: iterate, OK, 42.5 s, WAV 75.99 s, −17 LUFS, peak −4.2 dBFS, GIF 76 s, GIF−WAV 0.012 s, 1226×656 px, intro yes, no message.
- Summary: 7 of 7 apps wrote a WAV; every GIF export succeeded; demo.wl OK, 4/4 runs passed, no step skipped.
- Messages: none.

## Findings

1. **`rolling` from φ(0) = 0 does not give Taylor's 13 clockwise rotations in 18 cycles.**
   - φ(0) = 0 gives 1 net clockwise rotation in 18 cycles and 15 anticlockwise in 100.
   - φ(0) = −π/2 gives exactly 13 clockwise (φ(18) = −83.39).
   - The preset keeps φ(0) = 0 as specified. The console states the 18-cycle count against Taylor's, marked "not a check".
   - Open item 36 in `docs/PRE_RELEASE_REFINEMENTS.md`.
2. **A 60-period run tests periods up to 15 only.**
   - After a 30-period transient there are 31 samples, and k is tested only up to half of them.
   - The 100-period presets test up to 32.
   - Open item 37.
3. **The cascade presets converge slowly**, so the detector tolerance is 0.01. The residuals of period2 (3.9e-3) and period8 (1.9e-3) sit within a factor 3–5 of it.
4. **Check 2's margin is narrow:** +1.518 % against a 2 % tolerance. The gap is the physical nonlinearity at 0.31 rad, not numerical error.
5. **Work integrals in the ODE set a noise floor.** Integrating W_drive and W_damp alongside φ floored the window-run difference at about 2e-8 instead of 4e-11, so they are computed by quadrature instead. This changed the chaos end state (ΔE 206.36 → 224.92), which is expected sensitivity in the chaotic regime.
6. **The one slow batch run did not reproduce.**
   - In the batch, `rolling` started at 23:08:51 and wrote its WAV at 00:09:08, so the hour was spent before the WAV: in the checks, the integration or the narration.
   - The system did not sleep (pmset shows only display on/off).
   - A rerun with per-line timestamps took 76 s, with narration done at 17 s.
   - The cause is not established. The speech tier is the likeliest suspect: the smoke test reports `SpeechSynthesize` returning no audio, so narration falls back to `say`.
