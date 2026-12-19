# AGENTS.md — Guidance for Claude Code

## Project overview

Lorenz attractor simulation in Wolfram Language, runnable from the terminal
via `wolframscript`. Produces a trajectory CSV, an animated GIF of the
butterfly-shaped attractor, and a WAV sonification.

## Project structure

- `main.wl`               — Full pipeline: solve → correctness checks → CSV → GIF → WAV
- `src/model.wl`          — Lorenz ODE (`SolveLorenz`), Rossler ODE (`SolveRossler`),
                            `DiscardTransient`, presets (`$lorenzPresets`,
                            `LorenzPresetParams`), pair solver (`SolveLorenzPair`), divergence
                            (`LorenzDivergence`), four correctness checks (see
                            "Correctness checks" below)
- `src/output.wl`         — CSV export (`ExportResults`, `ExportDivergence`,
                            `PrintSummary`, `PrintCorrectnessChecks`)
- `src/animate.wl`        — GIF export (`ExportAnimation`, `ExportDualAnimation`)
- `src/sonify.wl`         — WAV export (`ExportSonification`)
- `src/speech.wl`         — Narration text of the chaos modes
- `experiments.wl`        — 12 runs in one kernel (`STEMRunExperiments`): the six presets of
                            lorenz mode, then the six chaos runs
- `tests/test_model.wl`   — Unit tests (lorenz and rossler modes, 34)
- `tests/test_chaos.wl`   — Unit tests (chaos modes, 91)
- `VERIFICATION_chaos_modes.md` — measured values of the chaos modes (task 1)
- `VERIFICATION_chaos_modes_2.md` — task 2: divergence transient, spoken words of the sweep,
                            apex markers and limiter rule of lorenz mode, presentation videos

Modes: `lorenz` (default) and `rossler` are the original pipeline and are
described first; `divergence`, `lyapunov` and `maxima` are described under
"Chaos modes" near the end.
- `output/`                 — All output files (not committed)

## How to run

```bash
wolframscript -file main.wl          # full run
wolframscript -file main.wl -- --simulation.lorenz.preset=stable   # a named preset
wolframscript -file main.wl -- --simulation.mode=divergence   # classic; --simulation.lorenz.divergence_preset=close|stable (42 to 50 s each)
wolframscript -file main.wl -- --simulation.mode=lyapunov     # sweep (2.6 min); --simulation.lorenz.lyapunov_preset=talk (2 min)
wolframscript -file main.wl -- --simulation.mode=maxima       # the Lorenz map (1 min)
wolframscript -file experiments.wl   # 12 runs: the six lorenz presets, then the six chaos runs (about 14 min)
wolframscript -file tests/test_model.wl
wolframscript -file tests/test_chaos.wl
afplay output/lorenz_audio.wav         # play audio on macOS
```

## Parameters (passed as Association)

| Key       | Meaning                        | Classic value  |
|-----------|-------------------------------|----------------|
| Sigma     | Prandtl number                | 10.0           |
| Rho       | Rayleigh number               | 28.0           |
| Beta      | Geometric factor              | 8/3            |
| InitX/Y/Z | Initial conditions            | 1.0, 1.0, 1.0* |
| TimeEnd   | Simulation duration (seconds) | 40.0           |
| TimeStep  | Max ODE step size             | 0.005          |

Sigma/Rho/Beta/TimeEnd/TimeStep's classic values are also this app's actual
shipped `config.json` defaults. *`InitX/Y/Z` is the exception: `(1,1,1)` is
the commonly-cited textbook starting point (and what the
presets and `tests/test_model.wl`'s fixture both use), but `config.json`'s
actual shipped default is `(0.1, 0.0, 0.0)` — a deliberately different,
near-origin starting point, not a stale table entry.

## Chaos regimes

- rho < 1:        fixed point at origin
- 1 < rho < 24.74: stable fixed points (two symmetric spirals)
- 24.06 < rho < 24.74: the stable fixed points coexist with a chaotic set,
  so a run can wander chaotically for a long time before settling (the old
  "stable" preset at rho = 24 was all transient over its 30 s)
- rho > 24.74:    chaotic strange attractor

## Transient and presets (config keys)

- `simulation.lorenz.transient_seconds` (default 5) and
  `simulation.rossler.transient_seconds` (default 50): main.wl integrates
  for transient + `simulation.duration`, then `DiscardTransient` drops the
  transient and restarts the time column at 0 before the CSV, the GIF and
  the WAV, the same way the Lyapunov checks discard their own transient.
  Why: from the config start (0.1, 0, 0) lorenz's first ~0.6 s is a
  transient at the top of the 80-1200 Hz pitch range that set the WAV's
  peak, so the -17 LUFS normalisation hit its 0.97 peak ceiling and lorenz
  mode measured -25 LUFS (presets -24.9 to -32.5). Discarding it raised
  lorenz mode to -21.6 LUFS, but most runs stay peak-limited: the
  sonification's own dynamic range (volume from speed over -24..0 dB, pitch
  up to 1200 Hz; 1 s RMS spans 30-50 dB, crest factor 25-30 dB) puts fast
  passages at the ceiling. Measured after the change (stem-core meter):
  lorenz -21.58, classic -23.61, butterfly -19.70, wild -21.71, slow
  -18.89, rho9996 -26.41; rossler -17.00 and stable -16.95 reach the
  target. Rossler's 50 s matches
  its slow spiral-out from near the origin (growth rate about a/2 = 0.1
  per time unit, about 46 time units from 0.1 to the attractor's size).
  Set either to 0 to hear the start again.
- `simulation.lorenz.preset` (default ""): one of `$lorenzPresets`
  (src/model.wl): classic, butterfly, stable, wild, slow, rho9996. A preset
  sets sigma, rho, beta and duration, starts from (1, 1, 1), and writes
  `lorenz_audio_<preset>.wav`, `lorenz_animation_<preset>.gif` and
  `lorenz_trajectory_<preset>.csv`; butterfly also solves the pair and
  renders the dual animation (the WAV sonifies the first trajectory). With
  a preset, checks 1-3 run at the canonical sigma = 10, rho = 28,
  beta = 8/3 (check 3's benchmark is the rho = 28 exponent, and the stable
  preset has a negative one); check 4 uses the run's trajectory.
- The `stable` preset is rho = 20 (was 24): after the 5 s transient the
  state is within 0.5 of C+ or C- for the second half of its 30 s and ends
  0.04 away at speed 0.4 (tested). rho = 15 or 13 settle faster but sit
  still for most of the 30 s.
- experiment.wl (one preset, chosen by editing its ACTIVE PRESET line) was
  merged into experiments.wl for v1.9.0 (2026-12-19): experiments.wl runs
  main.wl with `--simulation.lorenz.preset=<name>` for each of the six
  presets, then the six chaos runs, so each output is identical to the
  main.wl preset run. Sections below that name `experiment.wl` are dated
  records from before the merge.
- **Peak limiter: off (since the polish task 4, 2026-12-15).** `config.json`
  keeps `audio.limiter` with `modes: ["lorenz"]`, ceiling -1 dBFS, attack
  5 ms, release 50 ms, but `enabled: false`. It had been on, but the
  project's limiter rule (at most 3 dB of gain reduction and at most 1 dB
  of contrast change; `docs/VERIFICATION_loudness_limiter_rollout.md`) was
  never met. Measured from 16-bit files of the same buffer, plain vs.
  limited (stem-core meter; contrast = loudest minus quietest 1 s window
  above -60 dBFS):

  | Run | Plain LUFS | Max reduction | Contrast | Change |
  |---|---|---|---|---|
  | default | -21.92 | 10.11 dB | 41.57 -> 34.89 dB | -6.68 |
  | classic | -24.99 | 12.17 | 36.69 -> 29.17 | -7.51 |
  | butterfly | -21.30 | 6.70 | 28.51 -> 25.60 | -2.91 |
  | stable | -19.02 | 2.90 | 34.21 -> 33.89 | -0.32 |
  | wild | -23.61 | 12.04 | 15.96 -> 7.99 | -7.97 |
  | slow | -26.42 | 13.73 | 34.04 -> 26.19 | -7.85 |
  | rho9996 | -26.82 | 16.54 | 19.49 -> 10.76 | -8.74 |

  Only `stable` passes, so the limiter is off for the whole mode rather
  than per preset. main.wl prints the limiter sentence only when the
  limiter ran; otherwise `STEMLoudnessShortfallLine` says the WAV is
  below -17 LUFS because the fast swings at the top of the pitch range
  and the apex clicks on them are kept. `--audio.limiter.enabled=true`
  turns it back on. Rossler was never limited (-17.00 LUFS).
  Re-measured on 2026-12-18 (chaos modes task 2,
  `VERIFICATION_chaos_modes_2.md`): reductions 10.13, 12.17, 6.67, 2.89,
  12.02, 13.74, 16.59 dB and the same contrast changes within 0.03 dB, so
  six of seven still fail and off stays right. Apex clicks marked
  (no cap in lorenz): 48, 48, 41, 41, 41, 86, 228; none runs past the end,
  none is moved back, and in every run the sample that sets the WAV's
  peak lies inside an apex click.
- Console: every mode ends with the stem-core loudness line
  (`STEMLoudnessLine`) and Timing line (`STEMTimingLine`; lorenz has no
  narration, so intro, pauses and outro are 0 s).

## Sonification design (src/sonify.wl)

`ExportSonification[solution, params, cfg, filePath]` is a thin wrapper
around stem-core's `SonifyTrajectory[trajectory, cfg, filePath, {"apex"}]`
(`SpatialLayer`+`MotionLayer`+`EventLayer`+`MixLayers`) — not a bespoke
per-note synthesizer. The `{t,x,y,z}` solution is augmented with a
finite-difference speed column (`{t,x,y,z,speed}`) before being passed in.

- Pitch axis: `y` (stem-core's `pitch.axis` default), mapped to
  `sonification.pitch.min_hz`/`max_hz` (config.json: 80/1200 Hz)
- Pan axis: `x` (`sonification.spatial.pan_axis = "x"` in config.json)
- Event type: `"apex"` — local maxima of `|y|`, correlating with wing
  crossings (Lorenz) or spiral-cycle completion (Rössler)
- Volume/texture comes from stem-core's `MotionLayer` (tremolo/roughness
  driven by trajectory periodicity and a chaos proxy), not a fixed
  per-extremum envelope
- No scale/root-note option exists in the current implementation — there
  is no `ScaleLookup`/`BuildWaveform` call anywhere in `src/sonify.wl`;
  an earlier pentatonic-scale note synthesizer was replaced by the shared
  stem-core `SonifyTrajectory` pipeline.

## Animation design (src/animate.wl)

- Projects 3D trajectory onto x-z plane (classic butterfly view)
- Colour gradient: blue → cyan → orange → red (early to recent)
- Dark background for contrast
- `ExportDualAnimation` shows two trajectories side-by-side

## Correctness checks (added during the v1.5.0 correctness audit)

Four checks, diagnostic-only (`[PASS]`/`[FAIL]`, never `Exit[1]`), matching
`blackbody/AGENTS.md` §3's convention — this app predated that convention
and had none at all before this audit.

### 1. Check 1 tests a DIFFERENT claim per system — not the same check reused

Lorenz's phase-space divergence `nabla.f = d(fx)/dx+d(fy)/dy+d(fz)/dz` is
exactly `-(sigma+1+beta)` **everywhere in space** — verified by hand first
(`D[sigma*(y-x),x] + D[x*(rho-z)-y,y] + D[x*y-beta*z,z]` simplifies to
`-1-beta-sigma` symbolically, confirmed via WL's own `Simplify` before
writing `LorenzDivergenceCheck`), then checked at several ARBITRARY
`(x,y,z)` points (not points on the attractor — the claim says nothing
about the attractor specifically).

Rössler's divergence is `a+x-c` — genuinely position-dependent (also
verified symbolically first: `D[-y-z,x]+D[x+a*y,y]+D[b+z*(x-c),z]`
simplifies to `a-c+x`). **A "constant divergence" check would be
mathematically wrong for Rössler** — do not write one. `RosslerDivergenceCheck`
instead verifies the position-dependent formula holds pointwise, and the
test suite additionally confirms the computed values are NOT all equal
(a regression guard against someone "fixing" this check to assert
constancy by mistake, which would make it pass for the wrong reason on a
single test point).

Both checks redefine their system's `fx,fy,fz` symbolically (the same
functional form `SolveLorenz`/`SolveRossler`'s `NDSolve` equations use)
and take partial derivatives via `D[]`, rather than hardcoding either
closed form as the computation itself — this is what makes them
independent calculus checks of the claimed formula, not restatements of
it (the standing lesson from `cosmology/AGENTS.md`: a check that shares
its formula with the generator can agree with a wrong generator).

### 2. Equilibrium check: Rössler's equilibria are derived, not assumed

Lorenz's nonzero equilibria `C+/C- = (+-sqrt(beta(rho-1)), +-sqrt(beta(rho-1)),
rho-1)` are the standard textbook result. Rössler's equilibria are NOT
commonly memorized the same way, so `RosslerEquilibria` derives them from
scratch: setting all three RHS components to zero gives `z=-y` (from
`-y-z=0`), `y=-x/a` (from `x+a*y=0`, so `z=x/a`), and substituting into
`b+z(x-c)=0` gives the quadratic `a*x^2-c*x+a*b==0`, roots
`x=(c+-sqrt(c^2-4ab))/2`. Cross-checked against WL's own `Solve` on the
full three-equation system before writing the closed form (both agree).
Both Lorenz's and Rössler's equilibria are then verified by plugging back
into their own RHS function and confirming the result is (numerically)
zero — this is the same "does the claimed exact fact actually hold"
verification pattern as check 1, applied to a different exact fact.

### 3. Lyapunov exponent: renormalization method required, naive growth-rate fit is NOT reliable

A single-perturbation growth-rate fit (integrate once, measure the final
separation, divide by elapsed time) was tried first and rejected: it is
sensitive to the initial transient before the perturbation direction
aligns with the dominant Lyapunov eigendirection, and underestimates
`lambda1` substantially unless the integration window is very long.
`BenettinLyapunov` instead uses the standard renormalization method:
integrate a short fixed interval, measure the growth factor, renormalize
the perturbation back to its original tiny size (keeping its NEW
direction), repeat many times, average the log-growth rate. This
converges quickly because renormalization forces the perturbation to
track the dominant direction after only a few steps, regardless of where
it started.

**A fixed (not random) initial perturbation direction (`{1,0,0}`) works
just as reliably as a random one** — verified across multiple random
seeds and the fixed direction while calibrating `dtRenorm`/`nSteps` below;
using a fixed direction makes the check fully deterministic (no
`SeedRandom` needed, unlike most Monte-Carlo-style checks elsewhere in
this codebase).

**`dtRenorm`/`nSteps` are tuned per system, not shared** — Lorenz
(`dtRenorm=0.2`, `nSteps=400`, 20-time-unit transient) converges
consistently to within ~3% of the commonly-cited `lambda1~0.905`
(`sigma=10,rho=28,beta=8/3`). Rössler's slower spiral-and-fold dynamics
need a longer renormalization interval: `dtRenorm=1.0` gave noisy,
seed-dependent estimates (~0.065-0.094 spread across trials);
`dtRenorm=2.0` (with a 100-time-unit transient, since Rössler's
transient decay is slower) converged consistently to ~0.065-0.069,
matching the commonly-cited `lambda1~0.07` (`a=b=0.2,c=5.7`). Both
figures were computed by this app's own `BenettinLyapunov`, not assumed
from the literature blindly — see the actual computed values in
`README.md`'s correctness-checks section and this task's own report.
Generous tolerance (30% relative) throughout, since this is an empirical
literature comparison, not an exact relation — contrast with checks 1-2's
tight tolerances.

### 4. Boundedness check: the `Overflow[]` gotcha

`Overflow[]` (WL's tag for floating-point overflow) passes BOTH `NumericQ`
and `NumberQ` as `True` — a naive `Max[Abs[...]] < limit` comparison would
silently fail to catch a diverged trajectory (the comparison itself stays
unevaluated rather than returning `True`/`False`). `TrajectoryBoundedCheck`
uses `FreeQ[coords, Overflow[]|Underflow[]|Indeterminate|ComplexInfinity|
DirectedInfinity[___]]` first, THEN checks magnitude — the same pattern
`henon/src/model.wl`'s `TrajectoryIsBounded` discovered and documented.
Not expected to ever fail for this app's own classic-parameter presets
(Lorenz/Rössler are well-behaved at their standard parameter ranges), but
cheap and worth having regardless, the same "removes the failure mode
entirely rather than trusting every future config to stay safe" reasoning
as `henon/AGENTS.md`'s own version of this check.

## GIF/WAV duration sync — `rho9996` stress-test preset (post-audit follow-up)

The cross-app duration-sync fix (`ExportAnimation`/`ExportDualAnimation` now
take `targetDuration = solution[[-1,1]]` instead of a hardcoded `30`) landed
correctly in `experiment.wl` and was verified against the `butterfly` preset.
An external review later caught that `output/lorenz_rho9996_animation.gif`
(`lorenz_rho9996_audio.wav` at its side) still showed the original bug:
GIF=4.50s vs WAV=119.925s, a ~26.6x mismatch, unchanged from the original bug
report.

**Root cause: not a code bug at all — a stale, undocumented output artifact.**
`lorenz_rho9996_*` was never a named preset in `experiment.wl`; grepping the
full git history of this file for "rho9996" finds nothing. The files' mtimes
(2026-06-25) predate both the duration-sync fix (2026-08-12, `bfde133`) and
even the file-naming convention currently in use (`lorenz_<type>_<label>.*`
vs. the old files' `lorenz_<label>_<type>.*` ordering). They were produced by
a one-off local edit of the ACTIVE PRESET block — Sigma=10, Rho=99.96,
Beta=8/3, InitXYZ=(1,1,1), TimeEnd=120, TimeStep=0.005 (recovered from the
stale CSV's own header/last row, since the params were never committed) —
run against the *pre-fix* pipeline, then never regenerated after the fix
landed. Because `output/` is gitignored, `git status` gave no signal that
this file was out of date relative to the code that (correctly) produced it.

**Fix:** added `rho9996` as a proper, documented preset (block F in
`experiment.wl`, alongside the others) instead of leaving it as an
un-reproducible local edit, then ran it through the current (already-correct)
pipeline. Old `lorenz_rho9996_{animation,audio,trajectory}.*` (old naming
scheme) deleted; new `lorenz_{animation,audio,trajectory}_rho9996.*` (current
naming scheme) generated in their place.

Result: GIF=120.000s, WAV=120.000s (240 frames @ 2fps, clamped at
`$MinAnimationFps`) — exact match.

All six `experiment.wl` presets (`classic`, `butterfly`, `stable`, `wild`,
`slow`, `rho9996`) plus `main.wl`'s default `lorenz` and `rossler` runs were
regenerated and measured directly (GIF: frame count x per-frame delay from
the file's own header; WAV: sample count / sample rate from the file's own
header) — not assumed:

| Output          | GIF frames | GIF s   | WAV s   | diff  |
|------------------|-----------:|--------:|--------:|------:|
| lorenz (default) |        150 |  40.500 |  40.000 | 1.25% |
| butterfly        |        150 |  30.000 |  30.000 | 0.00% |
| classic          |        150 |  40.500 |  40.000 | 1.25% |
| rho9996          |        240 | 120.000 | 120.000 | 0.00% |
| slow             |        150 |  60.000 |  60.000 | 0.00% |
| stable           |        150 |  30.000 |  30.000 | 0.00% |
| wild             |        150 |  19.500 |  20.000 | 2.50% |
| rossler          |        150 |  40.500 |  40.000 | 1.25% |

All within the ~3% GIF-format centisecond frame-delay quantization floor
(the same tolerance established across the rest of the 31-app duration-sync
fix); nothing regressed.

## Chaos modes: divergence, lyapunov, maxima

Three modes in the chaos language `dynamical/` and `oscillator/` share
(stem-core `tones.wl`, `bifurcation.wl`, `notes.wl`, `narration.wl`).
References: Lorenz 1963; Strogatz, *Nonlinear Dynamics and Chaos*, ch. 9.
All three use σ = 10, b = 8/3 exactly (`LorenzChaosParams`) and start from
(1, 1, 1); ρ comes from the preset. In divergence mode δ is applied after
a transient of 20 time units (C1). `oscillator/` is the template for the
layout. Measured values: `VERIFICATION_chaos_modes.md`.

| Mode | Presets | Time axis | Output |
|------|---------|-----------|--------|
| `divergence` | `classic` (ρ 28, δ 1e-6), `close` (ρ 28, δ 1e-9), `stable` (ρ 20, δ 1e-6) | 40 time units, 0.5 s each | Narrated stereo WAV (solution A left, B right, separation voice centre, 1320 Hz saturation marker); x-z trajectories + Log10 distance GIF; CSV every 0.05 |
| `lyapunov` | `sweep` (ρ 0..30, step 0.1), `talk` (ρ 20..30, step 0.05) | one ρ step per 0.2 s | Narrated WAV (λ1 tone against 220 Hz, markers and words at ρ = 1, at the first step with λ1 > 0.01 and at ρ_H); exponent-curve GIF; CSV of λ1, λ2, λ3 per ρ |
| `maxima` | none (ρ 28) | 4 notes per second | Narrated WAV (one note per maximum of z, click at each change of branch); z_{n+1} against z_n GIF; CSV per maximum |

Config keys are flat: `simulation.lorenz.divergence_*`, `lyapunov_*`,
`maxima_*` and `sonification.lorenz.*` (config.json; table in
`docs/APPS.md`). A preset name of `custom` reads the `divergence_rho` /
`divergence_delta` or `lyapunov_rho_start` / `_end` / `_step` keys. Files:
`<mode>_<preset>_audio.wav`, `<mode>_<preset>.gif`,
`<mode>_<preset>_data.csv`; maxima writes `maxima_audio.wav`, `maxima.gif`,
`maxima_data.csv`.

**The checks are numbered 1-10 across the three modes** (1-2 divergence,
3-6 lyapunov, 7-10 maxima) and are not lorenz mode's four diagnostic
checks. A failed one prints `[FAIL]`, the outputs are still written and
the run exits with code 1 (as oscillator); lorenz and rossler modes are
unchanged.

### C1. Divergence: lorenz mode's integrator, and why check 1 averages pairs

`LorenzFlow` is `SolveLorenz`'s NDSolve call (automatic method and
tolerances, `MaxStepSize` 0.005) returning the interpolating functions.
The distance is Euclidean, on a grid of 0.005 (`LorenzPairAnalysis`).

- **δ = 1e-9 is above the integrator's noise.** With the default
  tolerances the two solutions of `close` separate as with
  PrecisionGoal/AccuracyGoal 13: 5.95e-9 against 5.30e-9 at t = 10,
  1.67e-7 against 1.76e-7 at t = 15. (The same initial condition
  integrated with the two settings differs by 8e-7 at t = 1: the
  tolerance error is common to both solutions of a pair and cancels in
  their difference.)
- **The pair from (1, 1, 1) grows slowly at first.** (1, 1, 1) is not on
  the attractor, and a z perturbation there first shrinks: the distance
  is only 6 times δ at t = 10. Its envelope slope is 0.54 (classic) and
  0.66 (close) per time unit, not 0.9.
- **So δ is applied after a transient (task 2).** One solution runs from
  (1, 1, 1) for `simulation.lorenz.divergence_transient` (20) time units
  (`LorenzTransientStart`); the point it reaches, (13.7975, 12.958,
  34.9057) at ρ = 28, is solution A's start and t = 0, and B starts δ
  higher in z. The heard slope is then 0.8959 (classic, 0.0097 below
  λ1 = 0.9056) and 0.973 (close, 0.0674 above); the distance passes 1 at
  t = 13.51 and 19.8 instead of 21.6 and 31.2. `PrintLorenzHeardSlope`
  prints the comparison (ρ = 28 only: the reference is that ρ's
  exponent), and the outro's first sentence speaks it. It is reported,
  not judged (next item). At ρ = 20 the start is 0.51 from C−, the
  distance never exceeds its start, and the slope is −0.1551, the fixed
  point's −0.155. Check 2 uses the same pair as the stable preset.
  A transient of 0 gives the task-1 behaviour and the old intro wording.
- **Check 1 is therefore an average over 20 pairs on the attractor**
  (`DivergenceRateCheck`: the solution from (1, 1, 1) at t = 50, 60, …,
  each with a partner 1e-6 higher in z, 40 time units, the same slope
  routine): 0.8747, single pairs 0.65 to 0.99 with standard deviation
  0.088. The task asked for "the slope at ρ = 28 is 0.90 ± 0.1"; a single
  pair cannot meet ± 0.1 reliably (over 50 pairs: sd 0.10, 33 within
  0.8..1.0), so the run's own slope is printed and not judged. Do not
  replace the average by the played pair.
- Slope: growth = least squares of ln(distance) at its local peaks up to
  the first time it exceeds 1 (oscillator's check 7 method); decay =
  at the per-time-unit peaks from the largest on.
- Separation voice (stem-core `STEMSeparationTone`): δ at 220 Hz, 20 at
  880 Hz (`sonification.lorenz.separation_top`; the marker's threshold
  and about the attractor's size — the plateau of the per-unit peaks is
  39, the largest distance 47), floor δ²/20 at 55 Hz.
- The two voices are lorenz mode's mapping without its pan and motion
  layer: pitch linear in y over 80–1200 Hz, volume from speed over
  −24..0 dB, with the y range and speed range shared by both solutions,
  so the channels are identical while the solutions are.
- The narration is not padded across presets (oscillator's is): the WAVs
  are 70.7, 71.0 and 61.5 s (the intro names the transient and the outro
  the heard slope: 21.9 s and 28.1 s of speech around 20 s of notes in
  classic).

### C2. Lyapunov: a compiled Runge-Kutta step, and stem-core's new "Frame"

`STEMLyapunovSpectrum` was already model- and dimension-agnostic
(`step[x]` → `{xNext, J}`); it needed one generalisation. `LorenzSpectrum`
gives it `LorenzTangentStep`: 20 classical Runge-Kutta steps of 0.005 for
the state and the 3×3 variational matrix, compiled to the Wolfram virtual
machine (no C compiler; 24 µs per 0.1 time units, 0.43 s per ρ for 100 +
1000 time units). NDSolve per step would take minutes per ρ.

- **Warm-up frame (the generalisation).** From the identity, the
  exponents for ρ < 1 were wrong by 0.012 (ρ = 0.9) to 0.2 (ρ = 0): at the
  origin the z axis and the x-y plane are invariant, so the second vector
  stays in the plane until rounding lets it fall onto the z axis, and the
  averages mix −10.9 and −2.67. `STEMLyapunovSpectrum` now returns
  `"frame"` and takes `"Frame"`; `LorenzSpectrum` runs the transient with
  the tangent vectors and starts the average from that frame. Error at
  ρ = 0.9 after that: 8.4e-7. The default path is unchanged (oscillator's
  108 tests pass).
- **Underflow.** For ρ < 1 the state decays past 1e-308 within the run;
  the compiled step has `"CatchMachineUnderflow" -> False` (tested at
  ρ = 0 over 850 time units).
- **Check 5 averages 10000 time units**, not the sweep's 1000: over 1000,
  λ1(28) scatters by 0.007 between starting points (0.895 to 0.916 over
  eight), so ± 0.01 would fail about one time in six by chance. 10000
  give 0.9046 (3.9 s).
- **Check 6 and transient chaos.** From (1, 1, 1) with a transient of
  100, λ1 is positive from ρ = 23.8, not from 24.06 or ρ_H = 24.74: just
  below 24.06 the trajectory wanders chaotically far longer than the run
  (last change of wing at t = 6873 for ρ = 23.8; still changing at
  t = 20000 for 23.9, 24.0, 24.05; none after t = 0.6 up to 23.7). For
  the grid points in 1 < ρ < 24.06 with positive λ1 (3 in sweep, 6 in
  talk), check 6 judges a second run started 0.01 above C+ (−0.029 to
  −0.021): its claim is about the fixed points. The first grid ρ with
  λ1 > 0.01 (23.8) and ρ_H are printed and spoken, not judged.
- **Three words (task 2).** `LorenzAnnouncementPlan[rhos, lambda1]`:
  "fixed point exchange" and 660 Hz at ρ = 1; "chaos" and 440 Hz at the
  first grid step where the sweep's λ1 exceeds 0.01
  (`LorenzFirstChaosStep`, `$lorenzChaosThreshold`; ρ = 23.8 in both
  presets, where the tone jumps); "fixed points lose stability" and
  660 Hz at the first grid step at or past ρ_H (24.8 in sweep, 24.75 in
  talk). The two bifurcations of the fixed points sit at their exact
  values (as dynamical's markers) and share the 660 Hz marker; "chaos" is
  data-dependent. In task 1 "chaos" sat at ρ_H, 2 s (sweep) or 3.8 s
  (talk) after the tone had jumped. The 660 Hz marker at ρ_H is a choice
  the task did not specify. A grid that starts in chaos says "chaos" at
  its first step; on a shared step "chaos" is spoken first and the other
  word is moved after it (`STEMMixAnnouncements`).
- Sound: dynamical's (`STEMLyapunovTones`), 220 Hz at λ1 = 0, an octave
  per unit, floor −0.5; 0.2 s per ρ step (60 s for sweep, 40 s for talk).

### C3. Maxima: the Lorenz map

`LorenzMaxima` samples z every 0.005 over 500 time units after a
transient of 50 and refines each local maximum with a parabola through
three samples (`LocalMaximaParabolic`; exact to 1e-6 on Gaussian test
peaks). 666 maxima, 1.332 per time unit.

- **Check 8 uses the spread about the curve, and leaves out the cusp's
  bin.** The raw spread of z_{n+1} in a bin of width 0.34 includes the
  curve's own rise (slope 1.1 to 12): 12 of 48 bins exceed 0.5 although
  every point lies on the curve. `LorenzMapAnalysis` measures each point's
  distance from the chord through its two neighbours in z_n (on its own
  side of the cusp): at most 0.051 away from the cusp, median 0.0014. In
  the cusp's bin the slope grows without bound, and the value depends on
  how close the nearest points fall (0.80, 0.14, 0.51, 0.15 for 100, 200,
  500, 1000 time units), so it is printed and not judged. A two-valued
  map (every second maximum moved by 1) gives 6.4 and fails (tested).
- Check 9 counts occupied bins (48 of 50); the slope is a least-squares
  line through the 5 pairs nearest the bin centre.
- Sound: one note per maximum, dynamical's note (harmonics 1, 0.25;
  decay 0.35; pan from the value), but **pitch continuous over two
  octaves** (220 Hz at the smallest maximum, 880 Hz at the largest)
  instead of `SynthesizeDiscreteNotes`' three-octave pentatonic scale,
  and **volume over 0.35..0.80** instead of 0.25..0.95 (with the wider
  range the WAV stopped at −17.8 LUFS on its peak). A 2.5 kHz, 6 ms click
  starts each note whose z_n lies on the other side of the cusp from the
  previous one (307 of 666).
- All 666 maxima are played (166.5 s);
  `sonification.lorenz.maxima_max_notes` shortens the audio and the GIF
  without changing the checks.

### Chaos-mode pitfalls

1. `main.wl`, `experiments.wl` and `tests/*.wl` are run with `-file`:
   ASCII string literals only. `src/` may hold UTF-8.
2. Small numbers in console lines go through `LorenzSci` ("1e-6"); `FmtN`
   prints them as `1.*^-6`.
3. `PrintTiming`/`PrintNarration` exist as `LorenzPrintTiming` and
   `LorenzPrintNarration` here and under their plain names in
   oscillator/src/output.wl: a candidate for stem-core.
4. Chaotic end states differ between integrator setups and platforms
   (oscillator decision 2); compare rates and counts, not trajectories.

## Conventions

- Functions scoped with `Module`
- Parameters always in an `Association`; never global
- SI units throughout
- Tests use `Exit[1]` on failure
- `PrintSummary` uses `STEMPrintN` (stem-core) for the step count line. The
  x/y/z range lines each carry two values (`[min, max]`) and remain as bare
  `Print`. Follow the same rule for any additions: `STEMPrintN` for one value,
  bare `Print` for two.

## Dependencies

- Mathematica or Wolfram Engine (any recent version)
- `stem-core` (sibling directory `../stem-core`) — loaded automatically by `main.wl`
- No external paclets required
