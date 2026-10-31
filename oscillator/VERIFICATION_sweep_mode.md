# oscillator/ — verification of sweep mode (task 2 of 3)

Measured on 2026-10-31, macOS 26.7.1 (Tahoe) on ARM64, Wolfram 15.0.1.
Reference: Taylor, *Classical Mechanics*, ch. 12, section 12.7 and the threshold table in 12.6. Nothing is committed.

## Commands

```sh
wolframscript -file oscillator/main.wl -- --simulation.mode=sweep                                                # cascade (default sweep preset)
wolframscript -file oscillator/main.wl -- --simulation.mode=sweep --simulation.oscillator.sweep.preset=talk
wolframscript -file oscillator/main.wl -- --simulation.mode=sweep --simulation.oscillator.sweep.preset=overview
wolframscript -file oscillator/main.wl -- --simulation.oscillator.preset=<preset>                                 # the ten iterate presets, rerun
wolframscript -file oscillator/tests/test_oscillator.wl
wolframscript -file dynamical/tests/test_model.wl
wolframscript -file stem-core/tests/test_speech.wl
wolframscript -file tools/smoke_test.wl -- --quick
```

All were run back to back, with every console line prefixed by the seconds since the run started. GIF and WAV values were also read back with Python (PIL, `wave`).

## Computation

- Model: the task-1 model. One `DDPSystem` of 600 drive periods serves every γ (PoincareSweep, no continuation).
- Initial condition at every γ: φ(0) = −π/2, φ'(0) = 0. Both can be overridden: `simulation.oscillator.sweep.phi0` and `.dphi0`.
- Transient: 500 drive periods.
- Samples: t = 501 T to 600 T, 100 per γ.
- Period detection: `DetectPeriod`, as in iterate mode; its search is now stem-core `STEMSequencePeriod`.
- Tolerance: 1e-3 in φ (mod 2π) and in φ'.
- Periods tested: up to 50 (half of 100 samples).
- How 1e-3 separates 8 from 16: at γ = 1.0828 the period-8 test disagrees by 0.044 and the period-16 test by 9.6e-5. At γ = 1.0826 the period-8 test agrees to 6.2e-7. These were measured in scratch before the mode was written.
- The deviation floor at stable orbits after 600 periods is about 7e-7, from slow convergence and integration error.
- The γ grid is exact decimals: the grid's 1.081 is the literal 1.081 (see Findings).
- Integrator: NDSolve's automatic method (LSODA), PrecisionGoal 12, AccuracyGoal 12, MaxSteps Infinity.
- Cost per γ: 0.1–0.8 s (0.11 s at 1.078, 0.73 s at 1.4, 0.79 s at 1.5).

## Run times per preset

Every preset is well under the 15-minute limit, so no grid was coarsened.

cascade (γ 1.0600 to 1.0870, step 0.0001, 271 values, plotted φ wrapped):
- Sweep computation: 90.3 s.
- Whole run: 157 s, of which checks 1–9 took 6 s and checks 10–14 about 2 s.

talk (γ 1.0600 to 1.0900, step 0.0002, 151 values, plotted φ wrapped):
- Sweep computation: 48.4 s.
- Whole run: 92 s.

overview (γ 1.030 to 1.530, step 0.001, 501 values, plotted φ'; φ wrapped is a CSV column):
- Sweep computation: 351.9 s.
- Whole run: 431 s.
- GIF rendering took 49 s.

## Correctness checks

Checks 1–9 are unchanged: their 22 console lines in the final `period2` run are identical to the follow-up run's (`diff`), and all ten iterate presets print `Checks: 1[PASS] … 9[PASS]`.

The values of checks 1–9 are in `VERIFICATION_iterate_mode.md` and `VERIFICATION_followup.md`. Checks 10–14 run for `cascade` and check 15 for `overview`; `talk` prints that it has none.

### Check 10: thresholds by bisection to 1e-5

- Method: `ThresholdBisection`, which is the Floquet multiplier of the period-k orbit passing −1, via the model-agnostic stem-core `STEMBisectThreshold`, seeded from the sweep's last sample at the lower end.
- Tolerance: 2e-4 from Taylor's four-decimal values.
- γ1 (1 → 2) in [1.06, 1.078]: 1.066376, half-width 4.4e-6, 11 bisections; Taylor 1.0663; difference +7.65e-5; PASS.
- γ2 (2 → 4) in [1.078, 1.081]: 1.079315, half-width 2.9e-6, 9 bisections; Taylor 1.0793; difference +1.54e-5; PASS.
- γ3 (4 → 8) in [1.081, 1.0826]: 1.082084, half-width 3.1e-6, 8 bisections; Taylor 1.0821; difference −1.56e-5; PASS.
- γ4 (8 → 16) in [1.0826, 1.0829]: 1.082680, half-width 4.7e-6, 5 bisections; Taylor 1.0827; difference −2.03e-5; PASS.

### Check 11: Feigenbaum ratios

- (γ2 − γ1)/(γ3 − γ2) = 4.6729.
- Its range over the brackets: 4.6601 to 4.6858.
- Against δ = 4.6692, a difference of 0.08 %; the tolerance is 15 %. PASS.
- (γ3 − γ2)/(γ4 − γ3) = 4.6512.
- Its range over every combination of γi ± half-width: 4.5810 to 4.7234, i.e. ±1.5 %. Reported, not pass/fail.

### Check 12: estimate of γc

- γ3 + (γ3 − γ2)/(δ − 1) = 1.082839.
- Taylor: 1.0829. Difference −6.1e-5; tolerance 2e-4. PASS.
- The same estimate from γ4 (informational): 1.082842.

### Check 13: the period-6 window

- Detected period at γ = 1.0845: 6, samples agreeing to 7.2e-7. PASS.

### Check 14: consistency with iterate mode

- γ = 1.078: the sweep's samples against the `period2` preset run for the same 600 periods differ by at most 0. PASS (tolerance 1e-6).
- γ = 1.081: the same comparison with the `period4` preset gives at most 0. PASS.
- Informational: the `period2` preset's own 60-period samples are within 2.22e-3 of the sweep's attractor, so they have not converged to 1e-6 after 30 periods. The `period4` preset's are within 4.9e-7.
- Read literally, the spec compares the sweep with the 60-period iterate samples; that comparison would fail for `period2`. The check therefore runs the iterate code path for the sweep's length, which is "same model, longer transient".

### Check 15: `overview`

- Detected period at γ = 1.13: 3.
- Detected period at γ = 1.4: 1.
- Rotation per drive cycle at γ = 1.4: −1 (φ falls by 2π every cycle, clockwise, as in Taylor's figure 12.19), equal to −1 within 1e-6.
- Result: PASS.

## Interval listing for `overview` (the run's console, 50 intervals)

This is the run's own version of Taylor's (a)–(f). The first three blocks are γ ranges with their detected period:

(a) cascade to chaos:
- 1.030–1.066: period 1 (37 steps).
- 1.067–1.079: period 2 (13 steps).
- 1.080–1.082: period 4 (3 steps).

(b) mostly chaos:
- 1.083–1.109: no period (27 steps).

(c) the period-3 window:
- 1.110–1.148: period 3 (39 steps).

(d) mostly chaos, 1.149–1.283:
- No period over 62 steps from 1.149.
- One-step windows: period 6 at 1.211, 3 at 1.223, 4 at 1.231, 3 at 1.247, 4 at 1.259, 8 at 1.263.
- Period 4 over 1.264–1.269.
- More one-step windows: period 12 at 1.276, 3 at 1.277, 5 at 1.279, 8 at 1.282, 4 at 1.283.
- Period 2 over 1.284–1.290, the reverse cascade into (e).

(e) period 1, then a second cascade:
- 1.291–1.423: period 1 (133 steps), the rolling motion of check 15.
- 1.424–1.459: period 2 (36 steps).
- 1.460–1.476: period 4 (17 steps).
- 1.477: period 8.

(f) mostly chaos:
- 1.478–1.484: no period.
- Then period 8 at 1.485, 4 over 1.486–1.488, 2 over 1.489–1.491, 3 at 1.492, 6 at 1.495.
- 1.496–1.508: no period.
- 1.509–1.517: period 5 (9 steps).
- Then periods 10, 20, 5 and none alternating up to 1.530.

The words spoken in `overview` (a change counts once it holds for 3 steps):
- "period two" at 1.067, "period four" at 1.080, "chaos" at 1.083.
- "window, period three" at 1.110, "chaos" at 1.149.
- "window, period four" at 1.264, "chaos" at 1.270.
- "window, period two" at 1.284, "window, period one" at 1.291, "window, period two" at 1.424, "window, period four" at 1.460.
- "chaos" at 1.478, "window, period four" at 1.486, "window, period two" at 1.489, "chaos" at 1.496.
- "window, period five" at 1.509.

## Interval listing for `cascade` (16 intervals)

- 1.0600–1.0660: period 1.
- 1.0661–1.0792: period 2.
- 1.0793–1.0820: period 4.
- 1.0821–1.0826: period 8.
- 1.0827–1.0828: period 16.
- 1.0829–1.0831: no period.
- Then, inside the chaos, one-step windows: period 12 at 1.0832, 20 at 1.0839, 6 at 1.0845, 12 at 1.0846, 18 at 1.0847, 7 at 1.0866.
- Grid thresholds printed:
  - period 2 between 1.0660 and 1.0661;
  - period 4 between 1.0792 and 1.0793;
  - period 8 between 1.0820 and 1.0821;
  - period 16 between 1.0826 and 1.0827;
  - chaos between 1.0828 and 1.0829.
- Spoken outro: "End of the sweep: the period doubled at gamma 1.0661, 1.0793, 1.0821 and 1.0827, and chaos began at 1.0829."
- `talk` outro: "… 1.0662, 1.0794, 1.0822 and 1.0828, and chaos began at 1.083."

## Sound

### Your decision

Dynamical's sweep had no spoken announcements; asked mid-task, you chose to add them to both apps.

### Shared code

- stem-core `notes.wl`: dynamical's `SynthesizeDiscreteNotes`, `OverlayEvent` and `PitchScale3Octaves`, moved there with an optional value range.
- stem-core `bifurcation.wl`: the period detector, the bisection, the interval listing, and the announcement plan and mixer.

### Oscillator sound per γ step

- The first 8 samples become 0.08 s notes, with the quantity's range mapped onto three octaves of the minor pentatonic scale from 130.81 Hz.
- cascade: φ from −0.70552 to −0.061933.
- Markers, as in dynamical: 660 Hz, 0.08 s; 440 Hz, 0.12 s; 528 Hz, 0.10 s. They are placed from the sweep's own detected changes: cascade 1.0661, 1.0829 and 1.0832; overview 1.067, 1.083 and 1.110.
- Words: centred, 0.15 s after their step, notes ducked to 0.35 while spoken, never overlapping.
- cascade: 15 words, 7 of them delayed, at most 3.9 s.
- talk: 13 words, 6 delayed, at most 2.4 s.
- overview: 16 words, none delayed.

### Dynamical's sweep with the words switched on

It says, at the r value given:
- "period two" at 2.981, "period four" at 3.4439, "period eight" at 3.5431, "period sixteen" at 3.5641;
- "chaos" at 3.5701;
- "window, period three" at 3.8287, "window, period six" at 3.8437;
- "chaos" at 3.8497.

Its settings: tolerance 1e-3, periods up to 50, a change counts after 2 steps; config `simulation.dynamical.sweep_announcements`. The WAV length is unchanged at 338.29 s.

### cmp: dynamical before and after this task

- Command: `wolframscript -file dynamical/main.wl -- --simulation.mode=<m> --simulation.dynamical.sweep_announcements.enabled=false`, then `cmp` against the baseline taken before the task-1 follow-up move.
- sweep_audio.wav, with the words switched off: identical.
- iterate_audio.wav: identical.
- lyapunov_audio.wav: identical.
- divergence_audio.wav: identical.

## WAV and GIF per sweep preset

- cascade WAV: 203.457 s, of which 15.84 s intro, 173.44 s notes and 13.37 s outro (plus two 0.4 s pauses); −17 LUFS, peak −2.62 dBFS.
- cascade GIF: 407 frames of 0.5 s, 203.50 s, 1200×840 px; GIF−WAV +0.043 s.
- talk WAV: 124.323 s, of which 13.90 s intro, 96.64 s notes and 12.98 s outro.
- talk GIF: 249 frames of 0.5 s, 124.50 s, 1200×840 px; GIF−WAV +0.177 s.
- overview WAV: 347.509 s, of which 17.71 s intro, 320.64 s notes and 8.36 s outro; peak −1.22 dBFS.
- overview GIF: 695 frames of 0.5 s, 347.50 s, 1200×840 px; GIF−WAV −0.009 s.
- GIF rate: 2 fps, from dynamical's 150-frame budget and GIFFramePlan's 2 fps floor.
- CSV rows (one per sample): cascade 27100, talk 15100, overview 50100; 10 columns each.

## Tests

- `oscillator/tests/test_oscillator.wl`: 67 passed, 0 failed, exit 0, 8 s. The 17 new tests cover:
  - 8 for intervals and announcements on synthetic data and for the exact grid;
  - 5 for `STEMBisectThreshold` on the logistic map:
    - r1 from the fixed point's slope = 2.99999999998, half-width 2.6e-11;
    - r1 from the detected period of 20000-iteration orbits = 2.99952, within the 2e-3 allowed;
    - a refused bracket;
    - a stopping Missing;
  - 4 for checks 13–15 at reduced resolution: transient 300, 60 samples, three γ around each value.
- `dynamical/tests/test_model.wl`: 114 passed, 0 failed, exit 0.
- `stem-core/tests/test_speech.wl`: 27 passed, 0 failed, exit 0.

## Smoke test

- Command: `wolframscript -file tools/smoke_test.wl -- --quick`.
- Exit code: 0.
- Duration: 432 s.
- Report: `smoke_test_MacOSX-ARM64_2026-10-31_0906.txt`.
- dynamical line: sweep, OK, 63.1 s, WAV 338.29 s, −17 LUFS, peak −1.08 dBFS (it was −1.13 without the words), GIF−WAV 0.215 s.
- oscillator line: iterate, OK, 44.2 s, WAV 75.99 s, GIF−WAV 0.012 s, 1226×656 px.
- Summary: 7 of 7 apps wrote a WAV; every GIF export succeeded; demo.wl OK, 4/4 runs passed, no step skipped. Messages: none.

## Findings

1. **The grid's thresholds lie just below the Floquet ones.**
   - Period 2 is detected from 1.0661, but the period-1 orbit loses stability only at 1.066376.
   - Just below a threshold, the flip mode still alternates by more than 1e-3 after 500 periods.
   - Check 10 therefore bisects on the multiplier, not on the detected period.
   - Dynamical shows the same effect: "period two" is spoken at r = 2.981, 4 s before the 660 Hz marker at r = 3. Open item 42.
2. **Coexisting attractors at the low end of `overview`.**
   - At γ = 1.030 and 1.031 the pendulum started from −π/2 settles on another period-1 orbit (φ' ≈ 14.3, φ ≈ −1.9). From 1.032 on it settles on the main branch (φ' ≈ 18.7).
   - This shows as two dots at the diagram's left edge.
3. **The grid must use exact decimals.**
   - With `Round[x, step/100]` the grid held 1.0810000000000002. The integrator then took different steps from the iterate preset's, and check 14 differed by 6.2e-7 instead of 0.
   - `SweepGrid` now rounds as an exact rational.
4. **A task-1 bug, fixed here.**
   - Every iterate CSV's first row was broken: φ'(0) = −2.6e-23 printed as a two-line "× 10^-23".
   - Fixed with `ExponentFunction -> (Null &)`. All ten iterate presets were rerun; all 13 oscillator CSVs now parse with no broken row.
   - The same fault affects every asteroids CSV on disk (its `missDistanceKm` column), and the root AGENTS.md rule recommends the form that breaks. Open item 40.
5. **The first GIF draft drew the diagram as a 30-pixel strip.** The automatic aspect ratio set γ (range 0.027) against φ (0.7); it is fixed with `AspectRatio -> 0.7` and checked on frames of `cascade` and `overview`.
6. **A test file stopped by a parse error exits 0.** A comment holding `*)` cut the new tests short, with no "Results" line and exit 0. Open item 41 covers every app's tests.
7. **The cascade's words crowd in its chaos.** 11 of 15 fall between 1.0829 and 1.0867. Open item 43.
8. **Not run:** `dynamical/experiments.wl`, which now also adds the words, and a full `demo.wl`. The demo plays oscillator's iterate mode only; item 39.
