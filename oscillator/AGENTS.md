# Nonlinear Oscillators — Agent Guide

## Project overview

The driven damped pendulum (DDP),

    phi'' + 2 beta phi' + omega0^2 sin(phi) = gamma omega0^2 cos(omega t),

and its route to chaos, after Taylor, *Classical Mechanics*, chapter 12
(sections 12.4–12.7), which is the reference for every default, preset
and check value. Defaults: omega = 2π (drive period T = 1), omega0 =
1.5 omega, beta = omega0 / 4, phi'(0) = 0.

All four modes exist: `iterate` (checks 1–9), `sweep` (the bifurcation
diagram over gamma, checks 10–15), `divergence` (two pendulums started
1e-4 or 1e-3 apart, checks 16–17) and `lyapunov` (lambda1 and lambda2
over gamma, checks 18–21); the last three follow dynamical/'s modes of
the same names and share their sound through stem-core.

| Mode | gamma | Time axis | Output |
|------|-------|-----------|--------|
| `iterate` | fixed (preset or custom) | drive periods, `seconds_per_period` s each | Stereo WAV (spoken intro, tone + clicks + transient marker + one Poincaré note per drive cycle after the transient, spoken outro); pendulum + phase-portrait GIF; Poincaré-sample CSV |
| `sweep` | a grid (preset or custom) | gamma steps, 8 notes × 0.08 s each | Stereo WAV (spoken intro, dynamical's sweep notes + markers + spoken period changes, spoken outro); progressive bifurcation-diagram GIF; CSV of every Poincaré sample |
| `divergence` | fixed (preset or custom) | 40 drive periods, `seconds_per_period` s each | Stereo WAV (the two pendulums left and right, separation voice in the centre, saturation marker, clicks; spoken intro/outro padded across presets); two pendulums + Log10\|Δφ\| GIF; CSV every T/20 |
| `lyapunov` | the sweep presets' grids | gamma steps, 0.64 s each (as sweep) | Stereo WAV (λ1 tone against a 220 Hz reference, sweep's markers and words); progressive λ1(γ) GIF; CSV of λ1, λ2 per gamma |

Divergence presets (gamma, delta): `chaos` (1.105, 1e-4; the config
default), `window` (1.13, 1e-3), `rolling` (1.503, 1e-3), `period2`
(1.078, 1e-3), `linear` (0.2, 1e-3); both pendulums start at −π/2 and
−π/2 + delta with phi'(0) = 0. Lyapunov presets are the sweep presets
(`cascade`, the default, `talk`, `overview`). Files:
`divergence_<preset>_…`, `lyapunov_<preset>_…`.

Sweep presets (gamma range, step, plotted quantity, announce after):
`cascade` (1.0600–1.0870, 0.0001, phi, 1 step; the config default),
`overview` (1.030–1.530, 0.001, phi', 3 steps), `talk` (1.060–1.090,
0.0002, phi, 1 step). Every gamma starts from phi(0) = −π/2, phi'(0) = 0
(keys `simulation.oscillator.sweep.phi0` / `dphi0`), discards 500 drive
periods and records 100 samples. Files: `sweep_<preset>_audio.wav`,
`sweep_<preset>.gif`, `sweep_<preset>_data.csv`. The GIF's vertical range
(`SweepPlotRange`, key `sonification.oscillator.sweep_plot_range`) is
computed once from the whole sweep: `fit` (default) is the plotted samples
with a 5 % margin on each side; `full`, and `fit` when the wrapped angles
span more than π (overview), is the whole circle for phi and, for phi',
all samples with a 4 % margin. `talk` fits to −2.925 … 0.082 rad, since
its samples from γ = 1.0894 on reach −2.79 rad.
`sonification.oscillator.sweep_plot_gamma_max` (default null) lets only
the samples up to that γ set the range, for a clip that ends before the
sweep does; dots outside the axis are then not drawn. The GIF keeps its
name, so copy it away before the next run.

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

**Poincaré note layer** (`sonification.oscillator.layer`:
`angle`, `poincare`, `both`; default `both`). `angle` is the tone above
alone and is sample-for-sample the WAV it was before the layer existed
(cmp on period3). `poincare` and `both` add one note (0.15 s, harmonics
1, 0.35, 0.12, amplitude 0.3) at every drive maximum from
`simulation.oscillator.transient_periods_audio` (default 20) to
the last one before the end; the 880 Hz marker moves there too, while
period detection keeps its 30-period transient. Pitch: the wrapped
φ(nT), linear in pitch over one octave from
`sonification.oscillator.poincare_low_hz` (440 Hz): the
attractor's smallest sample (n ≥ 30) at 440 Hz, its largest at 880 Hz;
notes between n = 20 and 30 outside that range sit at the octave's edge
(the console counts them). A spread below the period tolerance (0.01
rad) gives every note one pitch, 622 Hz: the spec asked for 1e-6, but
period1 (γ = 1.06) still spreads 6e-5 after 30 periods (it converges
slowly near γ1), and an octave stretch would play that as two pitches.

The three keys sat one level deeper until v1.7.0
(`simulation.oscillator.iterate.transient_periods_audio`,
`sonification.oscillator.iterate.layer`,
`sonification.oscillator.iterate.poincare_low_hz`). `RenamedCfg`
(src/output.wl) still reads the old paths, from a config file or the
command line: an old path that is set wins and prints one line, "Note:
<old> is deprecated; it still works, but use <new>." config.json holds
only the new paths.
`poincare` drops the angle tone (clicks and marker stay); `both` ducks it
to 0.3 under each note, with 10 ms ramps. The intro adds "After the
transient, one note per drive cycle; listen for how many notes before
the pattern repeats." The CSV and the GIF do not change with the layer.

### 7. Narration: one sentence in (two with the note layer), one sentence out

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

### 9. Sweep mode: transient 500, tolerance 1e-3, so period 8 and 16 separate

Each gamma is one DDPRun of 600 periods from the same `DDPSystem`
(PoincareSweep without continuation; 0.1–0.8 s each), and the period is
`DetectPeriod` (stem-core `STEMSequencePeriod`) on the 100 samples at
t = 501 … 600 with tolerance 1e-3, periods up to 50. At gamma = 1.0828
the period-8 test disagrees by 0.044 and the period-16 test by 9.6e-5,
so 1e-3 separates them; the floor at stable orbits is about 7e-7.

- **The grid's thresholds lie below the Floquet ones.** Period 2 is
  detected from 1.0661, while the period-1 orbit loses stability at
  1.066376: just below a threshold the flip mode decays as |mu|^n with
  |mu| close to 1, so after 500 periods the samples still alternate by
  more than 1e-3 and repeat every 2. Check 10 therefore bisects on the
  Floquet multiplier (as check 6 does), seeded from the sweep's own
  samples, not on the detected period.
- **The grid is exact decimals** (`SweepGrid` rounds to 1e-8 as a
  rational): with `Round[x, step/100]` the grid's 1.081 was
  1.0810000000000002, the integrator took different steps from the
  iterate preset's, and check 14 differed by 6.2e-7 instead of 0.
- **Coexisting attractors.** At gamma = 1.030 and 1.031 the pendulum
  started from −π/2 settles on a different period-1 orbit (phi' ≈ 14.3)
  than from 1.032 on (phi' ≈ 18.7); the overview diagram shows it as two
  dots at its left edge. That is the physics, not noise.

### 10. Sweep sound: dynamical's, plus spoken period changes (shared)

The sound is dynamical's sweep, so both apps speak one language: per
gamma step the first 8 samples become 0.08 s notes (stem-core
`SynthesizeDiscreteNotes`, minor pentatonic over three octaves, over the
quantity's range in this sweep), and the markers are dynamical's (660 Hz
first period doubling, 440 Hz chaos onset, 528 Hz first window), placed
from the sweep's own detected periods. On top, the sweep speaks its
period changes ("period two", "chaos", "window, period six"; stem-core
`STEMPeriodAnnouncementPlan` and `STEMMixAnnouncements`), which
dynamical's sweep now does too. The doubling words are spoken at the
bisected thresholds γ1..γ4 (`CascadeThresholds`, stem-core
`STEMAnchorAnnouncements`), not where the grid first shows them (from
1.0661 for γ1 = 1.066376); this applies only to sweeps from the
cascade's φ(0) = −π/2, φ'(0) = 0, whose thresholds they are. Windows
stay where the grid finds them, and inside the chaos only windows of
period ≤ 6 are spoken (`announce_max_window_period`); a longer one
counts as chaos. A change counts once it holds for the
preset's `minSteps`: 1 for cascade and talk (their windows are a single
step), 3 for overview (whose windows of one or two steps would crowd the
words). Words never overlap; with the window limit no word waits in the
cascade (7 words) or talk (5); before it the cascade spoke 15, 7 of them
up to 3.9 s late.

### 11. Divergence mode: unwrapped |Δφ|, a voice that holds at π

Two DDPRuns of 40 periods from −π/2 and −π/2 + δ. |Δφ| is the
difference of the unwrapped angles, as in Taylor's figures and checks 7–8
(so for `rolling` it grows past 2π, to 53 rad, as the pendulums roll
different numbers of times). The console gives the first time |Δφ| > 1,
the first time it reaches π (the 1320 Hz saturation marker), the
peak-envelope slope and the levelling cycle (`DivergenceAnalysis`).

- **Slope**: for a growing run the least-squares slope of ln|Δφ| at its
  local peaks up to |Δφ| = 1 (check 7's method); for a converging run at
  the per-cycle peaks from the largest down to the 1e-7 floor. Fitting
  converging runs on their local peaks (first draft) gave −0.09 for the
  window, because most of those peaks are the noise floor; the cycle
  peaks give −1.27, close to its λ1 = −1.35 (period2 −0.16 vs −0.12,
  linear −2.24 vs −β = −2.36).
- **Separation voice** (stem-core `STEMSeparationTone`, dynamical's):
  δ at 220 Hz, π at 880 Hz, linear in Log10, holding at the top beyond π
  (where the curve levels off). Its floor is δ²/π, as many decades under
  δ as π is over it, so the bottom is 55 Hz as in dynamical; a fixed
  1e-12 floor sent δ = 1e-3 runs down to 6 Hz.
- The two pendulum voices are iterate mode's tone, hard left and right,
  with one shared speed scale so they are identical while the pendulums
  are; clicks at the drive maxima in both channels.
- Narration is padded to the longest intro and outro of the five
  presets (as dynamical's divergence), so all render to 64.29 s.
- Checks 16–17 are computed here from the 40-period chaos and window
  runs; checks 7–8 stay in the block every run computes (100 periods).
  Two homes on purpose: 7–8 guard the model in every mode, 16–17 the
  runs this mode actually plays.

### 12. Lyapunov mode: Benettin over drive periods, sweep's grid and words

At each γ the sweep's run (`SweepRun`, same transient, samples and
tolerance) gives the period and the words; λ1 and λ2 then come from
stem-core `STEMLyapunovSpectrum` on `DDPFlowSystem`: one step is one
drive period (state and variational matrix), QR every period, averaged
over 200 periods from the first recorded sample (0.45–0.53 s per γ).
Units: per unit time = per drive period (T = 1).

- λ1 + λ2 = −2β to about 1e-10 (check 18): QR keeps det exactly, so
  this tests the variational integration (Liouville) more than the
  method itself.
- At γ = 0.2 the multipliers are a complex pair of modulus e^(−βT), so
  the finite-time exponents approach −β only as 1/N: 200 periods leave
  0.01, 1000 leave 2e-3, 3000 leave 1e-4 (check 19 uses 3000).
- The sound is dynamical's (stem-core `STEMLyapunovTones`), one γ step
  per 0.64 s like sweep, with the sweep's markers and words at the same
  steps. The floor is −0.5, as in dynamical (its decision 6): the
  λ tone stays at or above 155.6 Hz, its 2nd harmonic a tritone above the
  reference, and the A-weighting correction within +3.3 dB. The first
  spec's −1.5 put the 2nd harmonic through the reference at λ = −1 (a
  false beat; the console warned) and the correction up to +11.5 dB at
  78 Hz (pre-release item 44).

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

## Sweep checks 10–15

Run in sweep mode for the preset they belong to (10–14 for `cascade`,
15 for `overview`), with Taylor's parameters; a failure is printed and
the run exits with code 1, as for checks 1–9.

| # | What | Rule | Measured (cascade / overview) |
|---|------|------|----------|
| 10 | gamma1..gamma4 by Floquet bisection to a bracket ≤ 1e-5, in [1.06, 1.078], [1.078, 1.081], [1.081, 1.0826], [1.0826, 1.0829] | within 2e-4 of 1.0663, 1.0793, 1.0821, 1.0827 | 1.066376, 1.079315, 1.082084, 1.08268 |
| 11 | (g2 − g1)/(g3 − g2) and (g3 − g2)/(g4 − g3) vs delta = 4.6692 | first within 15 %; second reported with its range | 4.6729 (0.08 %); 4.6512, range 4.581–4.723 |
| 12 | gamma_c ≈ g3 + (g3 − g2)/(delta − 1) | within 2e-4 of 1.0829 | 1.082839 |
| 13 | detected period at gamma = 1.0845 | 6 | 6 |
| 14 | sweep samples at 1.078 and 1.081 vs the iterate presets run 600 periods | below 1e-6 | 0 and 0 |
| 15 | overview: period at 1.13; period and rotation per cycle at 1.4 | 3; 1 and −1 | 3; 1 and −1 |

Check 14 also prints how far the iterate presets' own 60-period samples
are from the sweep's attractor (period2: 2.2e-3, not yet converged;
period4: 4.9e-7).

## Divergence and Lyapunov checks 16–21

| # | What | Rule | Measured |
|---|------|------|----------|
| 16 | divergence `chaos` (1.105, δ 1e-4, 40 periods): first \|Δφ\| > 1; growth slope | by cycle 16; > 0 | t = 14.936; 0.7246 per period (26 peaks) |
| 17 | divergence `window` (1.13, δ 1e-3): cycle peak 8 → 20 | ≥ 4 orders | 0.0311 → 2.45e-8, 6.1 orders |
| 18 | λ1 + λ2 + 2β at every grid point | ≤ 1e-3 | 2.9e-11 (cascade, talk), 9.1e-10 (overview) |
| 19 | γ = 0.2, 3000 periods: λ1, λ2 vs −β = −2.356194 | ≤ 1e-3 | −2.356093, −2.356296 |
| 20 | λ1 at γ1..γ4 (1000 periods); signs at 1.065, 1.078, 1.081, 1.105, 1.13, 1.503 | \|λ1\| ≤ 0.02; −, −, −, +, −, + | −1.2e-4, −5.4e-4, −4.4e-4, +6.1e-5; −0.049, −0.122, −0.427, +0.700, −1.346, +1.044 |
| 21 | λ1(1.105) vs divergence growth slope vs Taylor's ln(10⁴)/16 | all positive (sizes not judged) | 0.7002, 0.7246, 0.5756 |

## Project structure

```
oscillator/
  main.wl            — config, the nine checks, iterate mode
  config.json        — defaults (simulation.oscillator, sonification, animation)
  experiments.wl     — all four modes (ten iterate presets, sweep talk, five divergence, lyapunov talk) via STEMRunExperiments
  AGENTS.md          — this file
  README.md          — user-facing summary
  VERIFICATION_iterate_mode.md — measured values of task 1
  VERIFICATION_followup.md     — follow-up before task 2
  VERIFICATION_sweep_mode.md   — measured values of task 2
  VERIFICATION_divergence_lyapunov.md — measured values of task 3
  src/
    model.wl    — DDPParameters, $oscillatorPresets, $taylorTables, $taylorThresholds,
                  WrapAngle, AngleDifference, RotationCount,
                  DDPSystem, DDPRun, PoincareSamples, PoincareSweep,
                  DetectPeriod, DDPEnergy, SimpsonWork, EnergyBalance, RunSummary,
                  DDPFlowSystem, CycleNewton, GenuinePeriodQ, UnstableByFlipQ, ThresholdBisection,
                  LogSlope, DecayRateCheck, LinearAmplitudeCheck, EnergyBalanceCheck,
                  TaylorTableCheck, CascadeCheck, ThresholdCheck, DeltaPhi, LocalPeaks,
                  SensitivityCheck, WindowCheck, RollingRotationCheck,
                  FloquetFlipTest, DDPSampleDistance,
                  $sweepPresets, $taylorCascade, SweepGrid, SweepRun, SweepQuantity, SweepIndex,
                  SweepThresholdCheck, FeigenbaumRatioCheck, GammaCCheck, WindowSixCheck,
                  IterateConsistencyCheck, OverviewCheck, CascadeThresholds, CascadeAnchors,
                  $divergencePresets, DivergenceRuns, DivergenceAnalysis, DivergenceChaosCheck,
                  DivergenceWindowCheck, DDPLyapunov, DDPLyapunovAt, LyapunovSweepDDP,
                  ExponentSumCheck, LinearExponentCheck, ExponentPointsCheck, ChaosRateCheck
    sonify.wl   — MarkerBurst, AddBurst, AnglePitchHz, SonifyIterate, PoincareNotes, DuckEnvelope, SonifyIterateLayers,
                  $sweepMarkers, SweepMarkerSteps, SweepAnnouncementPlan, SonifySweepDDP,
                  DivergenceSeparationFloor, PendulumTone, SonifyDivergenceDDP, SonifyLyapunovDDP
    speech.wl   — narration text (sentence cache: stem-core narration.wl),
                  SpokenDec, SpokenAngle, SpokenCycles, BuildIterateIntroText/OutroText,
                  SpokenQuantity, BuildSweepIntroText/OutroText, SweepThresholdsFound,
                  SpokenSmall, BuildDivergenceIntroText/OutroText, BuildLyapunovIntroText/OutroText
    animate.wl  — PhasePortraitLines, RenderOscillatorFrame, AnimateIterate,
                  RenderSweepFrame, AnimateSweep, RenderDivergenceFrame, AnimateDivergence,
                  RenderLyapunovFrame, AnimateLyapunovDDP
    output.wl   — PrintParameters, PrintChecks, PrintPoincareSamples, PrintRunSummary,
                  RotationPhrase, ExportIterateCSV, PrintTiming, PrintNarration,
                  PrintSweepParameters, PrintSweepIntervals, PrintSweepAnnouncements,
                  PrintSweepThresholds, PrintSweepChecks, ExportSweepCSV, PrintAnchors,
                  PrintDivergenceSummary, PrintDivergenceChecks, ExportDivergenceCSV,
                  PrintLyapunovPoints, PrintLyapunovChecks, ExportLyapunovCSV
                  (ExportNarratedWAV: stem-core narration.wl)
  tests/
    test_oscillator.wl — period detector (synthetic, incl. a rolling period-1 sequence),
                         wrap, rotation count, checks 1-3 and 5 at reduced run length,
                         PoincareSweep, sonification length/clicks, narration conventions;
                         period intervals and announcements (synthetic), STEMBisectThreshold
                         on the logistic map (r1 = 3), checks 13-15 at reduced resolution;
                         STEMLyapunovSpectrum on constant matrices, the exponent sum of the
                         unforced pendulum, checks 16-20 at reduced resolution, the iterate config paths (108 tests)
  output/              — generated files (gitignored)
```

## How to run

```sh
wolframscript -file oscillator/main.wl                                                   # period2 (default)
wolframscript -file oscillator/main.wl -- --simulation.oscillator.preset=period4
wolframscript -file oscillator/main.wl -- --simulation.oscillator.preset=chaos
wolframscript -file oscillator/main.wl -- --simulation.oscillator.preset=custom --simulation.oscillator.gamma=1.09 --simulation.oscillator.phi0=-1.5708
wolframscript -file oscillator/main.wl -- --sonification.seconds_per_period=0.5
wolframscript -file oscillator/main.wl -- --sonification.oscillator.layer=angle              # angle tone only (poincare: notes only)
wolframscript -file oscillator/main.wl -- --simulation.mode=sweep                         # cascade (2.5 min)
wolframscript -file oscillator/main.wl -- --simulation.mode=sweep --simulation.oscillator.sweep.preset=talk      # 1.5 min
wolframscript -file oscillator/main.wl -- --simulation.mode=sweep --simulation.oscillator.sweep.preset=overview  # 7 min
wolframscript -file oscillator/main.wl -- --simulation.mode=divergence                    # chaos (1 min)
wolframscript -file oscillator/main.wl -- --simulation.mode=divergence --simulation.oscillator.divergence.preset=window
wolframscript -file oscillator/main.wl -- --simulation.mode=lyapunov                      # cascade (5 min)
wolframscript -file oscillator/main.wl -- --simulation.mode=lyapunov --simulation.oscillator.lyapunov.preset=talk      # 3.3 min
wolframscript -file oscillator/main.wl -- --simulation.mode=lyapunov --simulation.oscillator.lyapunov.preset=overview  # 11.4 min
wolframscript -file oscillator/main.wl -- --config-dump
wolframscript -file oscillator/tests/test_oscillator.wl
wolframscript -file oscillator/experiments.wl                                # all four modes, 17 runs, about 17 min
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
   SonifyIterateLayers (SonifyIterate + PoincareNotes) -> {leftBuf, rightBuf}; BuildIterateIntroText/OutroText -> SpeakNarration
   ExportNarratedWAV: [intro, 0.4 s, notes, 0.4 s, outro] -> -17 LUFS -> WAV
   |
   AnimateIterate -> GIF (whole WAV; holds during intro and outro); SyncWAVToGIF; STEMLoudnessLine
   ExportIterateCSV -> one row per Poincare sample
```

## CSV columns

Iterate: `n, t, phi, phi_wrapped, phi_dot, net_rotations, energy,
after_transient, pitch_hz, audio_time_s` — one row per drive maximum
t = nT, n = 0 … N; `audio_time_s` is when that click sounds in the WAV
(intro included).

Sweep: `gamma, period, n, t, phi, phi_wrapped, phi_dot,
plotted_phi_wrapped | plotted_phi_dot, note, audio_time_s` — one row per
Poincaré sample (100 per gamma); `period` is empty where none was found;
`note` is 1 for the 8 samples played, with their time in the WAV.

Divergence: `t, phi_a, phi_a_wrapped, phi_dot_a, phi_b, phi_b_wrapped,
phi_dot_b, abs_delta_phi, cycle, audio_time_s` — every T/20.

Lyapunov: `gamma, lambda1, lambda2, lambda_sum, period, audio_time_s` —
one row per gamma (lambda per drive period).

Numbers are written with `NumberForm[x, {16, 10}, ExponentFunction ->
(Null &)]`: without the ExponentFunction a value such as phi'(0) =
−2.6e-23 printed as a two-line "× 10^-23" and broke the iterate CSVs'
first row.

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
