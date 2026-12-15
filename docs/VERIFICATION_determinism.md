# Verification: determinism (`simulation.seed`)

Loudness polish, task 2. Date: 2026-12-15, macOS (MacOSX-ARM64), Wolfram
Engine, at most two kernels at a time. Not committed.

## What changed

Every app whose output depends on random draws now takes `simulation.seed`
(integer, `--simulation.seed=<n>`), prints `  Random seed: n` once, right
after its heading, and seeds once at the start of the run:

```wolfram
runSeed = STEMRunSeed[cfg, default];   (* stem-core config.wl: reads, prints, returns *)
SeedRandom[runSeed];                   (* main.wl, before the run's first draw *)
```

- `0` means unseeded. `STEMRunSeed` draws a seed from the clock inside
  `BlockRandom`, prints it ("Random seed: 1971290932 (drawn because
  simulation.seed is 0; --simulation.seed=1971290932 repeats this run)") and
  returns it, so an unseeded run can still be repeated.
- A value that is not a whole number ≥ 0 prints a `[WARNING]` and uses the
  default.
- Default seeds: 1 for the apps that were unseeded. Apps that already had a
  seed keep its value, so their outputs and documented results do not change
  (decision taken with the user): asteroids, bayes, clt, montecarlo and
  scattering 42; qubit and brownian 7; bell 11; cosmology 271828. fluid's
  per-Re jitter streams are numbered so that seed 1 gives the same streams as
  before.
- The old keys are gone: `simulation.montecarlo.random_seed`,
  `simulation.bayes.random_seed`, `simulation.clt.random_seed`,
  `simulation.scattering.random_seed`, `simulation.qubit.seed`,
  `simulation.bell.seed` and `simulation.brownian.seed` are replaced by
  `simulation.seed`. config.json files, main.wl, experiments.wl, the
  READMEs, the AGENTS files and docs/APPS.md were updated to match.
- No library code calls `SeedRandom` on the global stream any more.
  - Functions that must repeat the same draws in several places take the
    seed as an argument and draw inside `BlockRandom[SeedRandom[seed]; ...]`:
    clt's per-step samples, scattering's two channels, bayes's data
    (generated again in model mode), qubit's and bell's outcomes, montecarlo's
    quench, cosmology's sky, fluid's per-Re jitter and asteroids' fallback
    angles.
  - So do the sanity checks that have their own fixed test points (henon 7
    and 42, brownian 42/43/44, clt 303/505, bell 123, qubit 314).
  - Before this change, each of these reset the global stream partway through
    the run.
- stem-core keeps no global random state. `MotionLayer` (roughness noise) is
  the only stem-core code that draws from the run's stream.
- The speech platform tier's temporary-file id no longer takes a draw from
  the app's stream. It now uses `BlockRandom` with a clock seed. Before, it
  took exactly one draw, so a run's output depended on which speech tier
  spoke. `stem-core/tests/test_speech.wl` now asserts zero draws.
- Small console fix: montecarlo quench no longer prints the seed a second
  time on its parameter line.

## Inventory of random-number uses

From `grep` for `RandomReal`, `RandomInteger`, `RandomVariate`,
`RandomChoice`, `RandomSample` and `SeedRandom` across every app and
stem-core (tests, demo/ and tools/ left out; other random functions such as
`RandomPoint` are not used). "Before" is the state at `7e020f4`.

| File | Purpose | Before | Now |
|---|---|---|---|
| `stem-core/sonification.wl` `MotionLayer` | roughness noise in the WAV of every app using `MixLayers` or `MotionLayer` (pendulum, lorenz, asteroids, quantum, primes, lagrange, waves, henon, qubit, scattering, montecarlo, brownian) | **unseeded** | run stream |
| `stem-core/src/speech.wl` `STEMSpeakPlatform` | temporary file id | one draw from the run stream | own stream (no effect on output) |
| `stem-core/config.wl` `STEMRunSeed` | drawing a seed when `simulation.seed` is 0 | — (new) | own stream |
| `montecarlo/src/model.wl` `RandomSpinGrid`, `RunOneSweep` | initial spins, Metropolis site and acceptance (sweep, critical) | **unseeded** | run stream (seed 42) |
| `montecarlo/src/model.wl` `RunQuenchMode` | quench spins and moves | seeded, `random_seed` 42, reset global stream | `BlockRandom`, `simulation.seed` 42 |
| `hydrogen/src/model.wl` `SimulateCascade` | decay path choice (transitions) | **unseeded** | run stream (seed 1) |
| `hydrogen/experiments.wl` | cascades | seeded 7 (script) | unchanged |
| `signal/src/model.wl` | added noise (chord, sweep, am) | **unseeded** | run stream (seed 1) |
| `thermo/src/model.wl` `SampleMBSpeeds`, `SimulateEnsemble` | initial speeds, collision pairs (ensemble) | **unseeded** | run stream (seed 1) |
| `cellular/src/model.wl` | `random` starting pattern (life), `random` initial row (rule110) | **unseeded** | run stream (seed 1) |
| `asteroids/src/animate.wl` `AugmentAsteroidsWithAngles`, `ExportAnimation` | fallback orbit angles | seeded 42, reset global stream | `BlockRandom`, `simulation.seed` 42 (ExportAnimation's fallback for experiment.wl keeps 42) |
| `henon/src/model.wl` checks 1 and 4 | test points | seeded 7 and 42, reset global stream | `BlockRandom`, fixed |
| `brownian/src/model.wl` walk functions | walk steps | seeded in main.wl, `simulation.brownian.seed` 7 | run stream, `simulation.seed` 7 |
| `brownian/src/model.wl` checks 1, 3, 4 | ensembles | seeded 42/43/44, reset global stream | `BlockRandom`, fixed |
| `brownian/experiments.wl` | walks | seeded (script) | key renamed only |
| `bayes/src/model.wl` `GenerateCoinFlips`, `GenerateGaussianObservations` | data | seeded, `random_seed` 42 | `BlockRandom`, `simulation.seed` 42 |
| `clt/src/model.wl` `SampleXbarN`, `SampleDiceSumN` | samples, seed + N per step | seeded, `random_seed` 42 | `BlockRandom`, `simulation.seed` 42 |
| `clt/src/model.wl` checks | samples | seeded 303, 505 | `BlockRandom`, fixed |
| `qubit/src/model.wl` `MeasurementTrials` | outcomes (measurement; check 314) | seeded, `qubit.seed` 7 | `BlockRandom`, `simulation.seed` 7 |
| `bell/src/model.wl` `MeasurementJointSample`, LHV check | outcomes (measurement; check 123) | seeded, `bell.seed` 11 | `BlockRandom`, `simulation.seed` 11 |
| `scattering/src/model.wl` distribution, discovery | impact parameters, Thomson angles | seeded, `random_seed` 42 | `BlockRandom`, `simulation.seed` 42 |
| `cosmology/src/model.wl` `GenerateSkyMap` | sky realisation | seeded 271828 (fixed) | `BlockRandom`, `simulation.seed` 271828 |
| `fluid/src/model.wl` `StrouhalSweepModel` | lift jitter above the turbulent transition | seeded per Re (fixed) | `BlockRandom`, stream `Round[1000 Re] + 1000003 (seed - 1)`, seed 1 |
| `tools/src/video_pipeline.wl` | temporary file names | unseeded | unchanged (tool, not an app; draws after the app has run) |

Apps without random draws (no `simulation.seed`): dynamical, oscillator,
relativity, images, magnetic, resonance, blackbody, compton,
quantum_tunnelling, grover, quantum_statistics, mandelbrot. The 21 apps that
take it: pendulum, lorenz, asteroids, cellular, signal, quantum, primes,
lagrange, waves, henon, qubit, scattering, montecarlo, brownian, hydrogen,
thermo, bayes, clt, bell, cosmology, fluid. Every mode of these apps prints
the seed, including modes that draw nothing (for example cellular with the
R-pentomino).

## cmp: same seed twice, another seed once

`STEMRunApp` ran each entry three times in one kernel, as demo.wl and the
smoke test do:
- A with the default seed;
- B with the default seed again, in reverse order, so each B run follows a
  different app than its A run did;
- C with the default seed + 1.

Each app's console then went to its own log, and the new output files were
copied out. Two kernels shared the 33 entries.

Result: **106 of 106 WAV, GIF and CSV files are byte-identical between A and
B.** Every app has at least one file that differs between A and C. Asteroids
used 2026-11-01 to 2026-11-03 with `--no-orbital-elements`, so all angles
came from the seed.

| App, mode | WAV | GIF | CSV | Other seed changes |
|---|---|---|---|---|
| montecarlo sweep | = | = | = | all three |
| montecarlo critical | = | = | = | all three |
| montecarlo quench | = | = | = | all three |
| hydrogen transitions | = | = | = | all three |
| thermo ensemble | = | = | = | all three |
| signal chord, sweep, am | = (4 WAVs each) | = | = | noisy, recovered, narrative WAVs, GIF, CSV; `*_clean.wav` has no noise and stays the same |
| cellular life (`random` pattern) | = | = | = (2 CSVs) | all |
| cellular rule110 (`random` row) | = | = | = (2 CSVs) | all |
| asteroids | = | = | = | all three |
| cosmology sky | = | = | = | all three |
| fluid strouhal | = | = | = | WAV only: the jitter is in the lift signal; the CSV holds the measured shedding frequency and St, from a separate window |
| pendulum, lorenz, quantum, primes, lagrange l4, waves ripple, henon attractor | = | = | = | WAV only (roughness noise is their one random draw) |
| qubit measurement | = | — | = | both |
| scattering distribution, discovery | = | = | = | all three |
| brownian walk, ensemble, temperature | = | = (walk) | = | all |
| bayes coin, gaussian, model | = | = | = | all three |
| clt sweep, compare, dice | = | = | = | all three |
| bell measurement | = | — | = | both |

**PNG files are never byte-identical.** Wolfram writes the creation time
into the PNG's `eXIf` and `tEXt` chunks. All 25 PNG pairs (signal, cellular
rule110, cosmology) were decoded, and the pixel data was identical in every
pair. The spec's three files are WAV, GIF and CSV; making PNGs byte-stable
would mean stripping that metadata in `ExportPNG`, which is not done here.

### Apps that already had a seed: same output as v1.7.1

The same modes were run from a clean worktree at `7e020f4`, then the new
default-seed files were compared with those.

- Identical: every WAV, GIF and CSV of bayes (3 modes), clt (3), bell
  measurement, qubit measurement, scattering (2), brownian (3), cosmology
  sky and fluid strouhal; the CSV and GIF of montecarlo quench and asteroids.
- Different: the WAVs of montecarlo quench and asteroids. In both, the
  roughness noise used to come from wherever the stream stood after the
  library reset it; it now comes from the run's seed. The data, the
  animation and every documented number are unchanged.

### Seed 0 and bad values (bell measurement)

- Two runs with `--simulation.seed=0` drew 1971290932 and 1215444464, and
  their CSVs differ.
- A rerun with `--simulation.seed=1971290932` gave a CSV and WAV identical to
  the first of those runs.
- `--simulation.seed=-3` printed `[WARNING] simulation.seed must be a whole
  number 0 or above, not -3; using 11.` and ran with 11.

## montecarlo sweep with the default seed (42)

| Run | Seed | Integrated loudness | Peak | Console |
|---|---|---|---|---|
| A | 42 | −17.01 LUFS | −0.26 dBFS | no shortfall sentence (within 0.05 LU of −17) |
| B | 42 | −17.01 LUFS | −0.26 dBFS | the same; the WAV is byte-identical to A |
| C | 43 | −17.00 LUFS | −1.32 dBFS | no shortfall sentence |

The smoke reports stop varying: the sweep no longer depends on the app run
before it. The earlier −19.66 LUFS came from another app's seed carrying
over. The montecarlo README's Loudness section now gives these figures; the
limiter stays off for the reasons in
`docs/VERIFICATION_loudness_limiter_rollout.md`.

## Tests

All exit 0:

| Tests | Passed |
|---|---|
| asteroids | 33 |
| bayes | 23 |
| bell | 35 |
| brownian | 24 |
| cellular | 16 |
| clt | 23 |
| cosmology | 27 |
| fluid | 5 |
| henon | 44 |
| hydrogen | 23 |
| lagrange | all, 0 failed |
| lorenz | 34 |
| montecarlo | 19 |
| pendulum | 18 |
| primes | 17 |
| quantum | 14 |
| qubit | 33 |
| scattering | all, 0 failed |
| signal | 13 |
| thermo | 28 |
| waves | 23 |
| stem-core test_speech | 27 |
| stem-core test_loudness | 31 |

## Smoke test

`tools/smoke_test.sh --quick`, report `smoke_test_MacOSX-ARM64_2026-12-15_1742.txt`:

- 7 of 7 apps wrote a WAV: dynamical, henon, images, mandelbrot,
  oscillator, pendulum, signal.
- Every GIF export succeeded, and pendulum frame clipping passed.
- demo.wl --quick: OK, 4/4 runs passed, no step skipped.
- Messages: none.

The quick set does not include montecarlo; the full smoke run does. The
sweep figures above were measured the same way the smoke test runs apps:
`STEMRunApp`, one kernel, after other apps.
