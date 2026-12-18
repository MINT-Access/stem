# Lorenz chaos modes — verification (task 1 of 2)

Three new modes in `lorenz/`: `divergence`, `lyapunov`, `maxima`.
Measured on 2026-12-18.
Machine: macOS 26.7.3 (Tahoe) on ARM64.
Wolfram: 15.0.1 for Mac OS X ARM (64-bit).
Every kernel ran alone.
Parameters: σ = 10, b = 8/3, start (1, 1, 1), ρ from the preset.
Nothing is committed.

## Summary

- All six preset runs: exit 0, WAV, GIF and CSV written, checks 1–10 pass.
- `lorenz/tests/test_chaos.wl`: 80 passed, 0 failed.
- `lorenz/tests/test_model.wl`: 34 passed, 0 failed.
- `oscillator/tests/test_oscillator.wl`: 108 passed, 0 failed.
- `dynamical/tests/test_model.wl`: 114 passed, 0 failed.
- `tools/smoke_test.sh --quick`: exit 0, 8 of 8 apps, no messages.
- lorenz mode and rossler mode: WAV, GIF and CSV byte-identical to before.

## Four places where the result differs from the task text

Each is a decision for you to confirm or change.

1. **Check 1 averages 20 pairs on the attractor, not the played pair.**
   - The played pair from (1, 1, 1) has a slope of 0.5408 (classic) and 0.6595 (close).
   - Reason: (1, 1, 1) is off the attractor; the z perturbation grows only sixfold in the first 10 time units.
   - Single pairs on the attractor scatter with a standard deviation of 0.088 (20 pairs) to 0.10 (50 pairs).
   - The 20-pair mean is 0.8747, inside 0.90 ± 0.1.
   - The played pair's slope is printed with the check and not judged.
2. **Check 6: λ1 is positive from ρ = 23.8 in the sweep, below 24.06.**
   - From (1, 1, 1) the trajectory at ρ = 23.8 last changes wing at t = 6873.
   - At ρ = 23.9, 24.0 and 24.05 it is still changing wing at t = 20000.
   - Up to ρ = 23.7 it settles within t = 0.6.
   - The run is 1100 time units, so these points are measured in transient chaos.
   - For these grid points the check judges a second run started 0.01 above C+.
   - Those values are −0.0286 to −0.0210, so the fixed points are stable, as the check claims.
3. **Check 8 measures the spread about the curve, and leaves out the cusp's bin.**
   - The raw spread of z_{n+1} in a bin is 0.5 or more in 12 of 48 bins (largest 3.933).
   - Reason: a bin is 0.341 wide and the curve's slope is 1.1 to 12, so the curve itself spans more than 0.5.
   - The spread about the curve (distance from the chord through the two neighbours in z_n) is at most 0.0513 in the other 47 bins.
   - In the cusp's bin it is 0.5113, and 0.80, 0.14, 0.15 for runs of 100, 200, 1000 time units.
   - It is printed and not judged.
4. **The word "chaos" comes after the tone has jumped.**
   - The word and the 440 Hz marker sit at the first grid step at or past ρ_H = 24.7368, as specified.
   - The λ1 tone rises at ρ = 23.8 (item 2).
   - In `sweep` that is 2.0 s before the word; in `talk` 3.8 s.
   - Alternative: speak the word where λ1 first exceeds 0.01. One line in `LorenzAnnouncementPlan`.

Two smaller ones:

- Check 5 averages 10000 time units (0.9046). Over the sweep's 1000, λ1(28) is 0.895 to 0.916 between eight starting points, so ± 0.01 would fail by chance about one time in six. The sweep's own value at ρ = 28 is 0.9116.
- The maxima notes use a volume range of 0.35 to 0.80, not dynamical's 0.25 to 0.95. With the wider range the WAV reached −17.82 LUFS on its peak; now −17.00.

## stem-core change

- `STEMLyapunovSpectrum` was already model-agnostic and works for three vectors unchanged.
- One generalisation was needed: option `"Frame"` and a returned `"frame"`.
- Reason: from the identity frame the exponents at the Lorenz origin were wrong.
  - ρ = 0.9, 1000 time units: 0.012 off.
  - ρ = 0: 0.20 off.
  - The sum was right each time (5e-7).
- Cause: at the origin the z axis and the x-y plane are invariant, so the second vector stays in the plane until rounding moves it.
- `LorenzSpectrum` now runs the transient with the tangent vectors and starts the average from that frame.
- After the change, ρ = 0.9: 8.42e-7 off.
- Default behaviour is unchanged: oscillator's 108 tests pass.

## Divergence

Integrator: lorenz mode's (NDSolve automatic, largest step 0.005).
40 time units at 0.5 s per time unit.

### classic (ρ = 28, δ = 1e-6)

- Distance first exceeds 1: t = 21.595.
- Distance first exceeds 20 (saturation marker): t = 26.715.
- Envelope slope: 0.5408 per time unit (45 local peaks).
- Plateau (median of the last 10 per-unit peaks): 38.7.
- Largest distance: 46.6.
- Separation tone: 208.5 to 880 Hz.
- Marker: 31.95 s into the audio.
- WAV: 60.66 s (intro 18.19 s, notes 20 s, outro 21.67 s).
- Loudness: −17.00 LUFS, peak −5.35 dBFS.
- GIF: 607 frames, 0.1 s each, 60.7 s, 0.038 s longer than the WAV.
- CSV: 801 rows, 9 columns.
- Run time: 42.1 s.

### close (ρ = 28, δ = 1e-9)

- Distance first exceeds 1: t = 31.215.
- Distance first exceeds 20: t = 34.385.
- Envelope slope: 0.6595 per time unit (82 local peaks).
- Plateau: 25.7 (only 5.6 time units after saturation).
- Largest distance: 47.4.
- Separation tone: 211.8 to 880 Hz.
- Marker: 35.79 s into the audio.
- WAV: 60.49 s (intro 18.2 s, notes 20 s, outro 21.49 s).
- Loudness: −17.00 LUFS, peak −5.17 dBFS.
- GIF: 605 frames, 60.5 s, 0.012 s longer than the WAV.
- CSV: 801 rows, 9 columns.
- Run time: 37.9 s.
- A thousand times closer start delays the separation by 9.6 time units.

### stable (ρ = 20, δ = 1e-6)

- Distance never exceeds 1; no marker.
- Largest distance: 3.43e-6.
- Distance at t = 40: 2.12e-8.
- Envelope slope: −0.1485 per time unit (36 per-unit peaks).
- Separation tone: 157.5 to 243.5 Hz.
- WAV: 57.88 s (intro 17.76 s, notes 20 s, outro 19.32 s).
- Loudness: −17.00 LUFS, peak −4.70 dBFS.
- GIF: 579 frames, 57.9 s, 0.024 s longer than the WAV.
- CSV: 801 rows, 9 columns.
- Run time: 34.7 s.

### Checks 1–2 (same in every divergence run)

- Check 1 [PASS]: mean slope over 20 pairs 0.8747 per time unit (0.90 ± 0.1; λ1 = 0.9056).
- Check 1: single-pair slopes 0.6463 to 0.9901, standard deviation 0.0881.
- Check 2 [PASS]: at ρ = 20 the distance goes from 1e-6 to 2.12e-8, slope −0.1485.

### δ = 1e-9 and the integrator's tolerance

- Distance at t = 10, default tolerances: 5.95e-9.
- Distance at t = 10, PrecisionGoal and AccuracyGoal 13: 5.30e-9.
- Distance at t = 15: 1.67e-7 against 1.76e-7.
- The same start integrated with the two settings differs by 8.1e-7 at t = 1.
- That error is common to both solutions of a pair, so δ = 1e-9 is resolved.

## Lyapunov

Benettin, three tangent vectors, QR every 0.1 time units.
Transient 100, average 1000 time units, classical Runge-Kutta steps of 0.005.

### sweep (ρ = 0 to 30, step 0.1, 301 values)

- Exponents: 130.8 s (0.43 s per ρ).
- λ1 ranges from −1.2816 to 0.9525.
- λ1 is positive at 63 of 301 values.
- Check 3 [PASS]: sum differs from −13.6667 by at most 6.4e-6 (at ρ = 30).
- Check 4 [PASS]: 10 grid points below 1, at most 8.42e-7 off (at ρ = 0.9).
- Check 4, ρ = 0.9: −0.091673, −2.666667, −10.908326 against −0.091673, −2.666667, −10.908327.
- Check 5 [PASS]: λ1(28) = 0.9046, λ2(28) = 0.0000, λ3(28) = −14.5713 (10000 time units).
- Check 6 [PASS]: 230 grid points in 1 < ρ < 24.06; λ1 ≤ 0 at 227 in the sweep (largest −0.0318).
- Check 6: ρ = 23.8, 23.9, 24.0 in transient chaos (λ1 = 0.7559, 0.7398, 0.7895); from near C+ −0.0286, −0.0255, −0.0223.
- Check 6: λ1(28) in the sweep = 0.9116.
- λ1 first exceeds 0.01 at ρ = 23.8; ρ_H = 24.7368 is 0.94 higher.
- λ tone: 155.6 to 425.8 Hz; level correction −5.1 to +3.3 dB.
- 660 Hz marker and "fixed point exchange": ρ = 1, 17.40 s and 17.55 s into the audio.
- 440 Hz marker and "chaos": grid step ρ = 24.8, 65.00 s and 65.15 s.
- WAV: 109.53 s (intro 15 s, notes 60 s, outro 33.73 s).
- Loudness: −17.00 LUFS, peak −8.80 dBFS.
- GIF: 219 frames, 0.5 s each, 109.5 s, 0.03 s shorter than the WAV.
- CSV: 301 rows, 6 columns.
- Run time: 155.2 s.

### talk (ρ = 20 to 30, step 0.05, 201 values)

- Exponents: 87 s.
- λ1 ranges from −0.1548 to 0.9526.
- λ1 is positive at 125 of 201 values.
- Check 3 [PASS]: at most 6.41e-6 (at ρ = 29.65).
- Check 4 [PASS]: the grid has no ρ < 1; computed at 0, 0.5, 0.9; at most 8.42e-7.
- Check 5 [PASS]: as sweep.
- Check 6 [PASS]: 82 grid points; λ1 ≤ 0 at 76 in the sweep (largest −0.0302).
- Check 6: ρ = 23.8 to 24.05 (6 points) in transient chaos (0.7398 to 0.7899); from near C+ −0.0286 to −0.0210.
- λ1 first exceeds 0.01 at ρ = 23.8.
- λ tone: 197.6 to 425.8 Hz.
- 440 Hz marker and "chaos": grid step ρ = 24.75, 34.43 s and 34.58 s.
- No word for ρ = 1 (outside the range).
- WAV: 89.55 s (intro 15.03 s, notes 40 s, outro 33.73 s).
- Loudness: −17.00 LUFS, peak −7.20 dBFS.
- GIF: 179 frames, 89.5 s, 0.053 s shorter than the WAV.
- CSV: 201 rows, 6 columns.
- Run time: 119.3 s.

## Maxima (ρ = 28, transient 50, 500 time units)

- Maxima of z: 666, between 30.109 and 47.157.
- Map points: 665, in 48 of 50 bins of width 0.341.
- Check 7 [PASS]: 1.332 maxima per time unit (1.3 ± 10 %).
- Check 8 [PASS]: spread about the curve at most 0.0513 over 47 bins (median 0.0014; limit 0.5).
- Check 8, not judged: cusp bin 0.5113; raw spread ≥ 0.5 in 12 of 48 bins.
- Check 9 [PASS]: |slope| > 1 in 48 of 48 occupied bins; magnitudes 1.096 to 11.9.
- Check 10 [PASS]: cusp at z_n = 38.552 (38.5 ± 1.0); largest z_{n+1} = 47.157.
- Notes: 666, 4 per second, 220 Hz (z = 30.11) to 880 Hz (z = 47.16).
- Clicks: 307 notes on the other side of the cusp from the one before.
- WAV: 204.97 s (intro 12.82 s, notes 166.5 s, outro 24.86 s).
- Loudness: −17.00 LUFS, peak −1.08 dBFS.
- GIF: 820 frames, 0.25 s each, 205 s, 0.027 s longer than the WAV.
- CSV: 666 rows, 8 columns.
- Run time: 53 s.

## Files written (`lorenz/output/`)

- `divergence_classic_audio.wav`, 10.7 MB; `divergence_classic.gif`, 22.4 MB; `divergence_classic_data.csv`.
- `divergence_close_audio.wav`, 10.7 MB; `divergence_close.gif`, 21.3 MB; `divergence_close_data.csv`.
- `divergence_stable_audio.wav`, 10.2 MB; `divergence_stable.gif`, 11.2 MB; `divergence_stable_data.csv`.
- `lyapunov_sweep_audio.wav`, 19.3 MB; `lyapunov_sweep.gif`, 5.5 MB; `lyapunov_sweep_data.csv`.
- `lyapunov_talk_audio.wav`, 15.8 MB; `lyapunov_talk.gif`, 3.9 MB; `lyapunov_talk_data.csv`.
- `maxima_audio.wav`, 36.2 MB; `maxima.gif`, 18.0 MB; `maxima_data.csv`.

One frame of `divergence_classic.gif`, `lyapunov_sweep.gif` and `maxima.gif` was looked at: axes, header and curves as intended.

## Run times

- `lorenz/experiments.wl` (the six runs): 443 s, exit 0, 6 of 6 OK.
- divergence classic: 42.1 s.
- divergence close: 37.9 s.
- divergence stable: 34.7 s.
- lyapunov sweep: 155.2 s.
- lyapunov talk: 119.3 s.
- maxima: 53.0 s.
- `lorenz/tests/test_chaos.wl`: 5 s.
- `lorenz/tests/test_model.wl`: 2 s.
- `oscillator/tests/test_oscillator.wl`: 17 s.
- `dynamical/tests/test_model.wl`: 2 s.
- lorenz mode (default): 46 s. rossler mode: 47 s.
- `tools/smoke_test.sh --quick`: 1219 s wall time.

## Tests

- `lorenz/tests/test_chaos.wl` (new): 80 passed, 0 failed.
  - 11 for `STEMLyapunovSpectrum` on linear 3D systems: eigenvalues 0.5, −1, −3 to 1e-9 with the frame; a complex pair; the Lorenz origin's matrix at ρ = 0.9; the trace; `"Frame"` default.
  - 9 for the tangent step, ρ_H, C+, the grid and presets: state against NDSolve to 1e-7, variational matrix against central differences to 1e-6, underflow at ρ = 0.
  - 8 for `LocalMaximaParabolic`: Sin, three Gaussian peaks between grid points (times to 1e-5, heights to 1e-6), edge cases.
  - 6 for `LorenzMapAnalysis` on a tent map, a two-valued map and a map of slope 0.5.
  - 6 for checks 1–2 (8 pairs; the classic and stable pairs).
  - 10 for checks 3–6 at an average of 200 time units (check 5: 2000).
  - 6 for checks 7–10 over 200 time units.
  - 12 for the sonification: buffer lengths, 220/880/55 Hz anchors, the words' steps, the clicks.
  - 8 for narration conventions and number formatting.
  - 4 for the config keys.
- `lorenz/tests/test_model.wl`: 34 passed, 0 failed (unchanged).
- `oscillator/tests/test_oscillator.wl`: 108 passed, 0 failed (stem-core change).
- `dynamical/tests/test_model.wl`: 114 passed, 0 failed.

## Regression

- `lorenz_audio.wav`, `lorenz_animation.gif`, `lorenz_trajectory.csv`, `rossler_audio.wav`: MD5 equal before and after.
- An unknown mode prints "expected lorenz, rossler, divergence, lyapunov or maxima" and exits with code 1.

## Smoke test (`--quick`)

- Exit 0.
- 8 of 8 apps wrote a WAV; every GIF export succeeded.
- demo.wl `--quick`: OK, 4 of 4 runs.
- Messages: none.
- Wall time 1219 s, against 431 s for the same run earlier today; the apps' own times in the report are as before (7 to 59 s each, demo 72 s). The extra time is not explained.
- lorenz is not in the quick set; its default mode ran separately (above).
- Report: `smoke_test_MacOSX-ARM64_2026-12-18_1641.txt` in the repo root (gitignored).

## Files changed

- `stem-core/src/bifurcation.wl`: `"Frame"` option and `"frame"` result.
- `stem-core/AGENTS.md`, `AGENTS.md`, `README.md`, `docs/APPS.md`: the new modes and the option.
- `lorenz/main.wl`: three mode branches; exit code 1 on a failed chaos check.
- `lorenz/config.json`: flat keys under `simulation.lorenz.*` and `sonification.lorenz.*`; `animation.fps`.
- `lorenz/src/model.wl`, `sonify.wl`, `animate.wl`, `output.wl`: a "Chaos modes" section each.
- `lorenz/src/speech.wl` (new): narration text.
- `lorenz/experiments.wl` (new): the six runs. `experiment.wl` (lorenz presets) is unchanged.
- `lorenz/tests/test_chaos.wl` (new).
- `lorenz/AGENTS.md`, `lorenz/README.md`: "Chaos modes".
- `demo.wl`: unchanged; the demo keeps `lorenz`.
