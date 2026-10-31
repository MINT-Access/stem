# Nonlinear Oscillators — Agent Guide

## Project overview

The driven damped pendulum (DDP),

    phi'' + 2 beta phi' + omega0^2 sin(phi) = gamma omega0^2 cos(omega t),

and its route to chaos, after Taylor, *Classical Mechanics*, chapter 12
(sections 12.4–12.6), which is the reference for every default, preset
and check value. Defaults: omega = 2π (drive period T = 1), omega0 =
1.5 omega, beta = omega0 / 4, phi'(0) = 0.

This is task 1 of 3: the model, `iterate` mode and the correctness
checks. Planned: `sweep` (bifurcation diagram over gamma), then
`divergence` and `lyapunov` (after dynamical/'s modes of the same names).
The model is structured for them (decision 1).

| Mode | gamma | Time axis | Output |
|------|-------|-----------|--------|
| `iterate` | fixed (preset or custom) | drive periods, `seconds_per_period` s each | Stereo WAV (spoken intro, tone + clicks + transient marker, spoken outro); pendulum + phase-portrait GIF; Poincaré-sample CSV |

Presets (gamma, phi(0), drive periods): `linear` (0.2, 0, 60), `period1`
(1.06, −π/2, 60), `period2` (1.078, −π/2, 60, the config default),
`period4` (1.081, −π/2, 60), `period8` (1.0826, −π/2, 60), `subharmonic`
(1.073, 0, 60), `period3` (1.077, 0, 60), `chaos` (1.105, −π/2, 100),
`window` (1.13, −π/2, 100), `rolling` (1.503, −π/2, 100). `preset=custom` uses
the `gamma`, `phi0`, `dphi0` and `n_periods` keys. Files are named after
the preset: `iterate_<preset>_audio.wav`, `iterate_<preset>.gif`,
`iterate_<preset>_data.csv`.

## Key design decisions

### 1. The integrator is built once; later modes ask it for Poincaré samples

`DDPSystem[params, nPeriods]` builds one `ParametricNDSolveValue` in
(gamma, phi(0), phi'(0)). `DDPRun[sys, gamma, phi0, dphi0]` evaluates it;
`PoincareSamples[run]` gives `{n, t, phi, phi'}` at t = nT, n = 0 … N;
`PoincareSweep[sys, gammas, phi0, dphi0, "Continuation" -> True|False]`
returns the samples for a list of gamma values from the same system —
the hook for `sweep` mode. With `"Continuation" -> True` each gamma
starts from the previous one's final state (t = NT is a drive maximum,
so the drive phase matches). `DDPFlowSystem[params]` is the same
equation with its variational equations (monodromy matrix over k
periods), for Floquet multipliers; `CycleNewton` and
`ThresholdBisection` use it, and `sweep` can use it to mark the
bifurcations exactly.

Everything takes the parameter Association from `DDPParameters`
(`T`, `omega`, `omega0`, `beta`), built from the config keys
`drive_period`, `omega0_over_omega`, `beta_over_omega0`. **The nine
checks always use Taylor's parameters (`DDPParameters[]`)**, whatever the
config says, because their references are Taylor's numbers.

### 2. Integrator settings, and why the work integrals are not in the ODE system

NDSolve's automatic method (LSODA), `PrecisionGoal 12`, `AccuracyGoal
12`, `MaxSteps Infinity` (`$ddpPrecisionGoal`, `$ddpAccuracyGoal`,
printed by every run). Measured:

- Goals of 8 already reproduce Taylor's subharmonic and period-3 tables
  to 1e-5; 12 matches them to 5.5e-6 (Taylor's own rounding).
- An explicit Runge–Kutta of order 8 at goals 13 reaches the same
  attractors; phi(30), phi(31), phi(32) agree with LSODA to 1e-9.
- Goals of 14 fail in machine precision (`NDSolve::ndtol` near t = 0.02).
- Check 1 alone uses `AccuracyGoal 16`, because it fits peaks down to
  1e-8 rad.

The first version integrated the work done by the drive and the damping
as two more ODE components. They grow to about 7e4 over a chaotic run,
and with them in the system the difference of two converging window runs
(check 8) stopped falling at about 2e-8; without them it falls to 4e-11.
So `DDPSystem` integrates (phi, phi') only, and `EnergyBalance`
integrates the work along the run's own interpolated trajectory with
Simpson's rule at T/5000 (it also reports the change at T/2500, the
quadrature's own error: 7e-10 on 7e4). The energy residual is therefore
a property of the trajectory that is sonified.

**Chaotic end states are not reproducible across integrator setups**:
changing the system (as above) changed the chaos run's E(100) − E(0) from
206.36 to 224.92. That is sensitivity to initial conditions acting on
1e-12 step errors, not a bug; compare residuals, not end states.

### 3. Angles: unwrapped for the tables, wrapped for sound and periods

phi is kept unwrapped (Taylor's tables reach 13.8 because the pendulum
rolls over the top). `WrapAngle` maps to (−π, π] (π stays π, −π becomes
π). `AngleDifference[a, b]` is a − b wrapped to [−π, π], used to compare
samples mod 2π. `RotationCount[phiStart, phiEnd]` = Floor[(phiEnd + π) /
2π] − Floor[(phiStart + π) / 2π]: the net number of passes over the top
of a continuous motion, negative clockwise (phi decreasing).

### 4. Period detection: tolerance 0.01, and only periods the data can show

`DetectPeriod[samples, transient, tol, maxPeriod]` drops the first
`transient` samples and returns the smallest k for which samples n and
n + k agree within `tol` for every n — in phi mod 2π and in phi'. Two
rules matter:

- **Tolerance 0.01 (`period_tolerance`)**, because the cascade presets
  sit close to their bifurcations and converge slowly. Measured largest
  disagreement over cycles 30–60 at the true period: period1 2.0e-4,
  period2 3.9e-3 (gamma = 1.078 is 0.0013 below gamma2, multiplier
  −0.78 at the lower bracket), period4 3.3e-7, period8 1.9e-3 (0.0826 is
  just below gamma4 ≈ 1.0827). The nearest wrong candidates are far
  above: period4 at k = 2 differs by 0.22, period8 at k = 4 by 0.12.
- **A period k is tested only with at least 2k samples after the
  transient** (k comparisons), so `testedUpTo` = Min[`max_period`,
  Floor[m/2]]. A 60-period run with a transient of 30 has m = 31 samples
  and tests periods up to 15, not 32; the 100-period presets test up to
  32. The outro and the console say "no period up to <testedUpTo>",
  never a larger number than was tested.

### 5. Check 6 bisects on Floquet multipliers, not on simulated periods

Near a period doubling the approach to the attractor is slow (critical
slowing down: multiplier → −1), so a bisection that simulates and
detects periods would need ever longer runs at 1e-4 from the threshold.
Instead `ThresholdBisection` finds the period-k orbit by Newton on
P^k(x) = x (`CycleNewton`, phi compared mod 2π, stopping at residual
1e-10 or stagnation), takes the eigenvalues of its monodromy matrix, and
bisects gamma on "a multiplier is below −1" to a bracket narrower than
1e-6. The other multiplier is tiny (det M = e^(−2 beta k T)), so only a
real one can reach −1. Safeguards: both bracket ends are verified
(stable genuine period k at the lower end, multiplier < −1 at the upper,
else `Missing["BadBracket", …]`); each midpoint's Newton starts from
the orbit at the current lower end, so it follows one branch; for even k
`GenuinePeriodQ` rejects a collapse onto the period-k/2 orbit
(`Missing["LostOrbit", …]`). Seeds are the attractor at the lower
bracket after the full run from phi(0) = −π/2.

Measured: gamma1 = 1.066373, gamma2 = 1.079314 (Taylor 1.0663, 1.0793;
differences 7.3e-5 and 1.4e-5), gamma3 = 1.082085 (informational),
(gamma2 − gamma1)/(gamma3 − gamma2) = 4.6698 against Feigenbaum's 4.6692.
All three take about 1 s together.

### 6. Sound: the pendulum app's mapping, on a fixed angle range

A phase-accumulated sine follows the angle continuously, on pendulum/'s
conventions (stem-core `SpatialLayer`): pitch linear in the angle
between `sonification.pitch.min_hz` and `max_hz` (220 and 660 Hz), pan
from the bob's horizontal position sin(phi) (constant-power), volume
from |phi'| over −24 to 0 dB. **The one difference**: the angle is the
wrapped phi mapped over its whole range (−π → 220 Hz, 0 → 440 Hz, π →
660 Hz) instead of rescaled to the run's own minimum and maximum, so an
angle has the same pitch in every preset (the `linear` preset's ±0.31
rad is a ±22 Hz wobble, as it should be) and a roll over the top is a
jump between the top and the bottom of the range.

Markers (sonify.wl): a 4 ms, 2.5 kHz click (amplitude 0.3) at every
drive maximum t = nT, n = 0 … N − 1, so period 2 repeats every second
click; at t = `transient_periods` · T the apex marker of stem-core's
`EventLayer` (880 Hz, 40 ms, e^(−8 i/len), amplitude 0.5). Real-time
scale `sonification.seconds_per_period` (default 1.0).

### 7. Narration: one sentence in, one sentence out

Speech goes through stem-core `STEMSpeakToBuffer`, one cached sentence
at a time (stem-core `SpeakNarration`, narration.wl, shared with dynamical).
Intro (`BuildIterateIntroText`): one sentence with the preset's spoken
name, gamma, phi(0) ("minus pi over two" / "zero") and what to listen
for (`"listen"` in `$oscillatorPresets`). Outro
(`BuildIterateOutroText`): "End of the run: after the transient, the
motion repeats every 2 drive cycles." or "End of the run: no period up
to 32 drive cycles was found." Same conventions as dynamical: capital
letter, full stop (tested over every preset), the outro is the audible
end. Measured: the period2 intro is 10.13 s and the outro 5.06 s with
SpeechSynthesize on macOS.

### 8. `chaos`, `window` and `rolling` start from phi(0) = −π/2

Taylor's figures for gamma = 1.105, 1.13 and 1.503 use the cascade's
initial conditions (the captions of his figures 12.14 and 12.15 say so),
so these three presets start from −π/2 like `period1` … `period8`. The
first version started them from 0: `rolling` then made 1 net clockwise
rotation in the first 18 cycles instead of Taylor's 13; from −π/2 it
makes exactly 13 (phi(18) = −83.39), which is now check 9.

## The nine correctness checks

Run by every `main.wl` before the mode (about 6 s), printed `[PASS]` /
`[FAIL]` with the reference value; a failure prints a summary line,
the outputs are still written, and the run exits with code 1 (the smoke
test records FAIL; inside demo.wl the run continues).

| # | What | Rule | Measured |
|---|------|------|----------|
| 1 | gamma = 0, phi(0) = 0.1: envelope decay rate (LSQ slope of ln peak, 9 peaks to 1e-8) | within 1 % of beta | 3.2e-7 relative |
| 2 | `linear`: steady-state amplitude vs. linear response | within 2 % | +1.518 % (sin φ softens the spring at 0.31 rad) |
| 3 | `chaos`, 100 periods: E(end) − E(0) − (W_drive + W_damp) | below 1e-6 of W_drive | 6.5e-10 |
| 4 | `subharmonic`, `period3` at t = 30, 31, 32 vs. Taylor's tables | within 1e-3 | 5.5e-6, 4.5e-6 |
| 5 | detected periods of `period1/2/4/8` | 1, 2, 4, 8 | 1, 2, 4, 8 |
| 6 | gamma1, gamma2 by Floquet bisection | within 1e-4 of 1.0663, 1.0793 | 1.066373, 1.079314 |
| 7 | `chaos` from −π/2 and −π/2 + 1e-4: \|Δφ\| > 1 within 16 cycles; LSQ slope of ln\|Δφ\| peaks over the growth phase > 0 | both | t = 14.936, \|Δφ\|(16) = 2.74; slope 0.737 per period (28 peaks) |
| 8 | `window` from −π/2 and −π/2 + 1e-3: peak \|Δφ\| cycle 8 → cycle 20 | ≥ 4 orders | 6.05 orders (0.0311 → 2.8e-8) |
| 9 | `rolling` from −π/2: net rotations in the first 18 cycles | 13 clockwise (−13) | 13 clockwise, phi(18) = −83.39 |

Check 4 also prints which attractor was reached (period and net
rotations: subharmonic period 2 after 1 clockwise rotation, period3
period 3 after 2 anticlockwise). If it ever fails, **do not loosen the
tolerance**: those runs have wild 20-cycle transients and several
attractors exist, so an integrator change can land elsewhere — that is
a finding to report. Check 8's cycle-20 value moves with the integrator
(1.3e-9 in a standalone prototype, 2.9e-8 here) because cycle 20's
difference sits within a few orders of the integration error floor;
cycle 8's value is stable to 1e-8.

## Project structure

```
oscillator/
  main.wl            — config, the nine checks, iterate mode
  config.json        — defaults (simulation.oscillator, sonification, animation)
  experiments.wl     — all ten presets via stem-core STEMRunExperiments
  AGENTS.md          — this file
  README.md          — user-facing summary
  VERIFICATION_iterate_mode.md — measured values of task 1
  src/
    model.wl    — DDPParameters, $oscillatorPresets, $taylorTables, $taylorThresholds,
                  WrapAngle, AngleDifference, RotationCount,
                  DDPSystem, DDPRun, PoincareSamples, PoincareSweep,
                  DetectPeriod, DDPEnergy, SimpsonWork, EnergyBalance, RunSummary,
                  DDPFlowSystem, CycleNewton, GenuinePeriodQ, UnstableByFlipQ, ThresholdBisection,
                  LogSlope, DecayRateCheck, LinearAmplitudeCheck, EnergyBalanceCheck,
                  TaylorTableCheck, CascadeCheck, ThresholdCheck, DeltaPhi, LocalPeaks,
                  SensitivityCheck, WindowCheck, RollingRotationCheck
    sonify.wl   — MarkerBurst, AddBurst, AnglePitchHz, SonifyIterate
    speech.wl   — narration text (sentence cache: stem-core narration.wl),
                  SpokenDec, SpokenAngle, SpokenCycles, BuildIterateIntroText/OutroText
    animate.wl  — PhasePortraitLines, RenderOscillatorFrame, AnimateIterate
    output.wl   — PrintParameters, PrintChecks, PrintPoincareSamples, PrintRunSummary,
                  RotationPhrase, ExportIterateCSV, PrintTiming, PrintNarration
                  (ExportNarratedWAV: stem-core narration.wl)
  tests/
    test_oscillator.wl — period detector (synthetic, incl. a rolling period-1 sequence),
                         wrap, rotation count, checks 1-3 and 5 at reduced run length,
                         PoincareSweep, sonification length/clicks, narration conventions
  output/              — generated files (gitignored)
```

## How to run

```sh
wolframscript -file oscillator/main.wl                                                   # period2 (default)
wolframscript -file oscillator/main.wl -- --simulation.oscillator.preset=period4
wolframscript -file oscillator/main.wl -- --simulation.oscillator.preset=chaos
wolframscript -file oscillator/main.wl -- --simulation.oscillator.preset=custom --simulation.oscillator.gamma=1.09 --simulation.oscillator.phi0=-1.5708
wolframscript -file oscillator/main.wl -- --sonification.seconds_per_period=0.5
wolframscript -file oscillator/main.wl -- --config-dump
wolframscript -file oscillator/tests/test_oscillator.wl
wolframscript -file oscillator/experiments.wl
```

## Data flow

```
config.json + CLI args -> LoadConfig (stem-core)
   |
   [nine checks on Taylor's parameters: DDPSystem 60 and 100 periods, DDPFlowSystem]
   |
   preset -> gamma, phi(0), periods -> DDPSystem -> DDPRun -> RunSummary
        (PoincareSamples, DetectPeriod, RotationCount, EnergyBalance)
   |
   SonifyIterate -> {leftBuf, rightBuf}; BuildIterateIntroText/OutroText -> SpeakNarration
   ExportNarratedWAV: [intro, 0.4 s, notes, 0.4 s, outro] -> -17 LUFS -> WAV
   |
   AnimateIterate -> GIF (whole WAV; holds during intro and outro); SyncWAVToGIF; STEMLoudnessLine
   ExportIterateCSV -> one row per Poincare sample
```

## CSV columns

`n, t, phi, phi_wrapped, phi_dot, net_rotations, energy, after_transient,
pitch_hz, audio_time_s` — one row per drive maximum t = nT, n = 0 … N;
`audio_time_s` is when that click sounds in the WAV (intro included).

## Common pitfalls

1. **Do not put more components into `DDPSystem`** without re-measuring
   check 8's floor (decision 2).
2. **`Optional[x_?NumericQ, default]`**, never `x_?NumericQ : default`
   (see dynamical/AGENTS.md pitfall 1).
3. **InterpolatingFunction on a list** (`run["phi"][ts]`) is vectorised
   and fast; SonifyIterate evaluates 2.6 M (60 periods) to 4.4 M (100)
   points this way. Do not Map over the samples.
4. **The GIF header line is a fixed-size, non-wrapping `Pane`** (600 × 20
   pt, `LineBreakWithin -> False`). As a plain Grid cell, a longer
   header (rotation count −10 in `rolling`) widened every frame from
   1226 to 1239 px; a bare fixed-width Pane wrapped it onto two clipped
   lines; `Text` inside a `Graphics` rendered only "0". The current text
   fits with a 4-digit rotation count at 11 pt. Frames are 1226 × 656 px.
5. **`main.wl` and `tests/*.wl` are run with `-file`**, so their string
   literals must be ASCII (repo convention); `src/` may hold UTF-8.
