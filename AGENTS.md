# AGENTS.md — Guidance for Claude Code

This file covers the monorepo as a whole. For per-project detail, see the
`AGENTS.md` in each project directory. For the stem-core API, see
`stem-core/AGENTS.md`.

Per-project AGENTS files:
- [`pendulum/AGENTS.md`](pendulum/AGENTS.md)
- [`lorenz/AGENTS.md`](lorenz/AGENTS.md)
- [`dynamical/AGENTS.md`](dynamical/AGENTS.md)
- [`asteroids/AGENTS.md`](asteroids/AGENTS.md)
- [`cellular/AGENTS.md`](cellular/AGENTS.md)
- [`signal/AGENTS.md`](signal/AGENTS.md)
- [`quantum/AGENTS.md`](quantum/AGENTS.md)
- [`primes/AGENTS.md`](primes/AGENTS.md)
- [`relativity/AGENTS.md`](relativity/AGENTS.md)
- [`images/AGENTS.md`](images/AGENTS.md)
- [`cosmology/AGENTS.md`](cosmology/AGENTS.md)
- [`waves/AGENTS.md`](waves/AGENTS.md)
- [`lagrange/AGENTS.md`](lagrange/AGENTS.md)
- [`thermo/AGENTS.md`](thermo/AGENTS.md)
- [`montecarlo/AGENTS.md`](montecarlo/AGENTS.md)
- [`magnetic/AGENTS.md`](magnetic/AGENTS.md)
- [`hydrogen/AGENTS.md`](hydrogen/AGENTS.md)
- [`bayes/AGENTS.md`](bayes/AGENTS.md)
- [`scattering/AGENTS.md`](scattering/AGENTS.md)
- [`resonance/AGENTS.md`](resonance/AGENTS.md)
- [`fluid/AGENTS.md`](fluid/AGENTS.md)
- [`oscillator/AGENTS.md`](oscillator/AGENTS.md)
- [`trajectory/AGENTS.md`](trajectory/AGENTS.md)

---

## Repo structure

```
stem/
  stem-core/        Shared library — loaded by every project
  pendulum/         Physics simulation (pendulum ODE)
  lorenz/           Lorenz and Rossler attractors; chaos modes divergence, lyapunov, maxima (two solutions delta apart, the three Lyapunov exponents over rho, the Lorenz map; Lorenz 1963, Strogatz ch. 9)
  dynamical/        Logistic map and period-doubling route to chaos (sweep, iterate, Lyapunov exponent, divergence)
  asteroids/        Data project (NASA NeoWs API)
  cellular/         Cellular automata (Game of Life, Rule 110)
  signal/           Signal processing (Fourier analysis, direct audio output)
  quantum/          Quantum mechanics (coherent state QHO, particle-in-a-box)
  primes/           Prime number patterns (Ulam spiral, prime gap rhythm)
  relativity/       General relativity (chirp: PN binary inspiral; geodesic: Schwarzschild orbits)
  images/           Image sonification (Hilbert curve traversal; brightness / colour / hsb modes)
  cosmology/        CMB power spectrum sonification (spectrum + sky modes)
  waves/            2D wave propagation FEM (ripple + interference modes)
  lagrange/         CR3BP Lagrange points (l1 escape, l4/l5 libration)
  thermo/           Classical statistical mechanics (Maxwell-Boltzmann, ensemble, cooling, equipartition)
  montecarlo/       2D Ising model via Metropolis Monte Carlo (sweep, critical, quench)
  magnetic/         Charged particle motion in EM fields (cyclotron, drift, mirror, multi-particle chord)
  hydrogen/         Hydrogen atom quantum mechanics (orbitals, emission spectrum, cascade transitions)
  bayes/            Bayesian inference (coin bias, Gaussian mean, Bayes factor model comparison)
  scattering/       Rutherford alpha-particle scattering (single trajectory, beam, Thomson vs Rutherford)
  resonance/        Orbital resonance (Galilean 4:2:1 Laplace resonance, Kirkwood gaps, Cassini Division)
  fluid/            Karman vortex street (vortex shedding, Strouhal sweep, flag flutter)
  oscillator/       Driven damped pendulum (iterate, sweep, divergence, lyapunov: period doubling, bifurcation diagram, Feigenbaum, Lyapunov exponents, Taylor ch. 12 checks)
  trajectory/       A time series of a point moving in up to three directions, from a file (CSV or Abaqus XY report; voices, point; built-in earthquake-like test signal)
  config/           Global config defaults (config.json)
  docs/             Workflow guides
```

All app directories are siblings. Projects load stem-core with a
relative path that stays correct wherever the monorepo lives:

```wolfram
$projectRoot  = DirectoryName[$InputFileName];
$stemCoreRoot = FileNameJoin[{$projectRoot, "..", "stem-core"}];
Get[FileNameJoin[{$stemCoreRoot, "init.wl"}]];
```

---

## How to run

```sh
wolframscript -file pendulum/main.wl
wolframscript -file lorenz/main.wl
wolframscript -file lorenz/main.wl -- --simulation.lorenz.preset=stable   # presets: classic butterfly stable wild slow rho9996
wolframscript -file lorenz/main.wl -- --simulation.mode=divergence       # two solutions 1e-6 apart, classic (presets: classic close stable)
wolframscript -file lorenz/main.wl -- --simulation.mode=lyapunov         # the three exponents over rho, sweep (presets: sweep talk)
wolframscript -file lorenz/main.wl -- --simulation.mode=maxima           # the Lorenz map: one note per maximum of z
wolframscript -file asteroids/main.wl                                    # last 7 days, MinorPentatonic
wolframscript -file asteroids/main.wl -- 2026-01-01 2026-12-31           # full year
wolframscript -file asteroids/main.wl -- 2026-01-01 2026-06-25 Phrygian  # date range + scale
wolframscript -file asteroids/main.wl -- 2026-06-20 2026-06-26 --no-orbital-elements
wolframscript -file cellular/main.wl                                     # Game of Life, R-pentomino
wolframscript -file cellular/main.wl -- --simulation.mode=rule110
wolframscript -file signal/main.wl                                       # chord (default)
wolframscript -file signal/main.wl -- --simulation.mode=sweep
wolframscript -file quantum/main.wl                                      # QHO coherent state
wolframscript -file quantum/main.wl -- --simulation.mode=box             # particle-in-a-box
wolframscript -file quantum/main.wl -- --simulation.qho.alpha=3.0
wolframscript -file primes/main.wl                                       # Ulam spiral (default)
wolframscript -file primes/main.wl -- --simulation.mode=gaps             # prime gap rhythm
wolframscript -file primes/main.wl -- --simulation.ulam.size=201
wolframscript -file relativity/main.wl                                   # GW150914 (chirp, default)
wolframscript -file relativity/main.wl -- --simulation.chirp.preset gw170817
wolframscript -file relativity/main.wl -- --sonification.chirp.time_stretch 8
wolframscript -file relativity/main.wl -- --simulation.mode geodesic    # bound orbit (default)
wolframscript -file relativity/main.wl -- --simulation.mode geodesic --simulation.geodesic.orbit_type plunging
wolframscript -file relativity/main.wl -- --simulation.mode geodesic --simulation.geodesic.orbit_type photon
wolframscript -file images/main.wl                                       # brightness mode, Gaussian (default)
wolframscript -file images/main.wl -- --simulation.mode=colour
wolframscript -file images/main.wl -- --simulation.mode=hsb
wolframscript -file images/main.wl -- --simulation.images.test_image=temperature
wolframscript -file cosmology/main.wl                                    # CMB power spectrum (default)
wolframscript -file cosmology/main.wl -- --simulation.mode=sky
wolframscript -file cosmology/main.wl -- --simulation.cosmology.source=planck  # requires internet
wolframscript -file waves/main.wl                                        # ripple mode (default)
wolframscript -file waves/main.wl -- --simulation.mode=interference
wolframscript -file waves/main.wl -- --simulation.waves.wave_speed=1.5
wolframscript -file lagrange/main.wl                                     # L4 libration (default)
wolframscript -file lagrange/main.wl -- --simulation.mode=l5
wolframscript -file lagrange/main.wl -- --simulation.mode=l1
wolframscript -file lagrange/main.wl -- --simulation.lagrange.preset=earth_moon
wolframscript -file dynamical/main.wl                                    # logistic map sweep (default)
wolframscript -file dynamical/main.wl -- --simulation.mode=iterate
wolframscript -file dynamical/main.wl -- --simulation.mode=iterate --simulation.dynamical.preset=extinction  # population dies out
wolframscript -file dynamical/main.wl -- --simulation.mode=iterate --simulation.dynamical.preset=growth      # settles at 0.5
wolframscript -file dynamical/main.wl -- --simulation.mode=lyapunov           # Lyapunov exponent vs. r
wolframscript -file dynamical/main.wl -- --simulation.mode=divergence         # two nearby orbits separating
wolframscript -file thermo/main.wl                                       # Maxwell-Boltzmann distribution (default)
wolframscript -file thermo/main.wl -- --simulation.mode=ensemble
wolframscript -file thermo/main.wl -- --simulation.mode=cooling
wolframscript -file thermo/main.wl -- --simulation.mode=equipartition
wolframscript -file montecarlo/main.wl                                   # 2D Ising sweep (default)
wolframscript -file montecarlo/main.wl -- --simulation.mode=critical
wolframscript -file montecarlo/main.wl -- --simulation.mode=quench
wolframscript -file magnetic/main.wl                                     # cyclotron orbit (default)
wolframscript -file magnetic/main.wl -- --simulation.mode=drift
wolframscript -file magnetic/main.wl -- --simulation.mode=mirror
wolframscript -file magnetic/main.wl -- --simulation.mode=multi
wolframscript -file hydrogen/main.wl                                     # orbitals, 2p (default)
wolframscript -file hydrogen/main.wl -- --simulation.mode=spectrum
wolframscript -file hydrogen/main.wl -- --simulation.mode=transitions
wolframscript -file bayes/main.wl                                        # coin (default)
wolframscript -file bayes/main.wl -- --simulation.mode=gaussian
wolframscript -file bayes/main.wl -- --simulation.mode=model
wolframscript -file scattering/main.wl                                   # scatter, b=1.0 (default)
wolframscript -file scattering/main.wl -- --simulation.mode=distribution
wolframscript -file scattering/main.wl -- --simulation.mode=discovery
wolframscript -file resonance/main.wl                                    # galilean (default)
wolframscript -file resonance/main.wl -- --simulation.mode=kirkwood
wolframscript -file resonance/main.wl -- --simulation.mode=saturn
wolframscript -file fluid/main.wl                                        # karman, Re=150 (default)
wolframscript -file fluid/main.wl -- --simulation.mode=strouhal
wolframscript -file fluid/main.wl -- --simulation.mode=flag
wolframscript -file oscillator/main.wl                                   # driven damped pendulum, period2 (default)
wolframscript -file oscillator/main.wl -- --simulation.oscillator.preset=chaos   # presets: linear period1 period2 period4 period8 subharmonic period3 chaos window rolling
wolframscript -file oscillator/main.wl -- --simulation.mode=sweep             # bifurcation diagram over gamma, cascade preset
wolframscript -file oscillator/main.wl -- --simulation.mode=sweep --simulation.oscillator.sweep.preset=overview   # sweep presets: cascade overview talk
wolframscript -file oscillator/main.wl -- --simulation.mode=divergence        # two pendulums 1e-4 apart, chaos (presets: chaos window rolling period2 linear)
wolframscript -file oscillator/main.wl -- --simulation.mode=lyapunov          # lambda1, lambda2 over gamma, cascade (presets: cascade talk overview)
wolframscript -file trajectory/main.wl                                   # voices, built-in test signal (default)
wolframscript -file trajectory/main.wl -- --simulation.mode=point        # one voice: pan, pitch, loudness; clicks at the extremes
wolframscript -file trajectory/main.wl -- --simulation.trajectory.file=run.rpt '--simulation.trajectory.columns=["X","U1","U2","U3"]'   # CSV or Abaqus XY report
wolframscript -file trajectory/main.wl -- --simulation.speech.language=de   # German narration (Anna on macOS; English elsewhere)
```

`asteroids/main.wl` and `asteroids/experiment.wl` accept `[-- YYYY-MM-DD YYYY-MM-DD [Scale]]`.
Ranges longer than 7 days are split into ≤7-day API requests automatically.
Valid scales: `MinorPentatonic` `MajorPentatonic` `Major` `Minor` `WholeTone` `Phrygian`

Inspect any app's active config without running the simulation:

```sh
wolframscript -file <app>/main.wl -- --config-dump    # already indented JSON
```

Override any config key at runtime:

```sh
wolframscript -file pendulum/main.wl -- --simulation.mode=simple --simulation.duration=30
wolframscript -file cellular/main.wl -- --simulation.life.starting_pattern=gliderlgun
wolframscript -file signal/main.wl -- --simulation.chord.noise_level=0.8
```

Tests (run from the `stem/` root or from within the project directory):

```sh
wolframscript -file pendulum/tests/test_model.wl
wolframscript -file lorenz/tests/test_model.wl
wolframscript -file lorenz/tests/test_chaos.wl
wolframscript -file asteroids/tests/test_analyse.wl
wolframscript -file images/tests/test_model.wl
wolframscript -file cosmology/tests/test_model.wl
wolframscript -file waves/tests/test_model.wl
wolframscript -file lagrange/tests/test_model.wl
wolframscript -file dynamical/tests/test_model.wl
wolframscript -file thermo/tests/test_model.wl
wolframscript -file montecarlo/tests/test_model.wl
wolframscript -file magnetic/tests/test_model.wl
wolframscript -file hydrogen/tests/test_model.wl
wolframscript -file bayes/tests/test_model.wl
wolframscript -file scattering/tests/test_model.wl
wolframscript -file resonance/tests/test_model.wl
wolframscript -file fluid/tests/test_model.wl
wolframscript -file oscillator/tests/test_oscillator.wl
wolframscript -file trajectory/tests/test_trajectory.wl
wolframscript -file stem-core/tests/test_gifsync.wl
wolframscript -file stem-core/tests/test_loudness.wl
wolframscript -file stem-core/tests/test_events.wl
wolframscript -file stem-core/tests/test_speech.wl
wolframscript -file stem-core/tests/test_platform.wl
wolframscript -file tools/tests/test_title_fit.wl
```

`tools/smoke_test.wl` (`-- --quick` for a short run: nine apps, lorenz in its
`maxima` mode) runs every app's default
mode and demo.wl in one kernel and writes `smoke_test_<SystemID>_<date>_<HHMM>.txt`
in the repo root (gitignored): environment, one line per app, the pendulum
frame-clipping check, every Wolfram message. Use it first on a new machine.
`--demo-timeout-seconds=N` sets demo.wl's time limit (default 3600 s, printed
in the report); on a timeout the report lists the finished demo steps and the
one that was running. Each app's console output and messages go to
`smoke_logs_<SystemID>_<date>_<HHMM>/<app>.txt`, flushed line by line; the report is
written as the run goes, and its Messages section copies, for every app that
failed or issued a message, the GIF diagnostics lines, the `[GIF FAILED]`
sentence and the 20 log lines before the first message. `--resume` continues
an interrupted run (kernel crash) from the report being written. Report and
log names carry the time (`_<date>_<HHMM>`). `tools/smoke_test.sh`
(`tools/smoke_test.ps1` on Windows) wraps the run for unattended machines:
console file, a heartbeat file every 10 s, and one line appended to the
report with the exit code and signal when wolframscript ends.

`cellular`, `signal`, `quantum`, `primes`, and `relativity` do not have test files. All existing test files exit 0 on success, 1 on failure.
Every test file starts with `Get[.../stem-core/tests/harness.wl]; STEMTestGuard[];`, so a file that stops
before its Results line (syntax error, abort, uncaught `Throw`) also exits 1 (see `stem-core/AGENTS.md`,
"Test harness"); new test files take the same two lines first.

---

## stem-core API (quick reference)

After `Get[".../stem-core/init.wl"]` all of the following are available:

| Symbol | Module | Purpose |
|---|---|---|
| `$StemSampleRate` | scales | `44100` Hz constant |
| `$StemScales` | scales | Association of scale name → semitone list |
| `SemitoneToHz[semitones, rootHz]` | scales | Equal-temperament conversion |
| `ScaleLookup[value, lo, hi, scale, rootHz]` | scales | Map a data value to a frequency |
| `StemSynthNote[freq, dur, vol, harmonics, decayFrac, sr]` | synth | Generate PCM samples for one note |
| `NormalizeBuffer[buffer, ceiling]` | synth | Scale buffer peak to ≤ ceiling |
| `MeasureIntegratedLoudness[channels, sr]` | synth | Integrated loudness (LUFS), ITU-R BS.1770-4, written out (K-weighting for any sample rate, 400 ms/100 ms complete blocks, both gates) |
| `NormalizeToLoudness[buffer, target, peakCeiling, sr]` | synth | Scale to a target LUFS with a peak-ceiling backstop (every app's final export) |
| `LimiterSettings[cfg]` / `LimitedNormalizeToLoudness[...]` / `PeakLimit[...]` | synth | Opt-in look-ahead peak limiter, config `audio.limiter` (enabled, ceiling_dbfs, attack_ms, release_ms, modes); off = byte-identical output |
| `ExportAudioBuffer[buffer, filePath, sr]` | synth | Write WAV (headless-safe) |
| `ExportCSV[rows, filePath]` | export | Write CSV, create directory if needed |
| `GIFFramePlan[audioDur, desiredFps, opts]` | export | Whole-centisecond frame delay + frame count for a GIF timed to audio |
| `ExportGIF[frames, filePath, plan]` | export | Write looping animated GIF with the plan's delay, frames rasterised at 144 dpi |
| `ExportPNG[filePath, expr]` / `STEMRasterize[expr]` | export | Write a PNG / rasterise at the fixed 144 dpi (`$STEMImageResolution`), so pixel sizes do not depend on the host's display scale |
| `SyncWAVToGIF[gifPath, wavPath, opts]` | export | Measure both files, pad WAV if GIF is longer by > 1 frame delay, print the sync line |
| `EnsureDir[filePath]` | utils | Create parent directory if absent |
| `STEMRunSeed[cfg, default]` | config | The run's random seed from `simulation.seed` (0 draws one); prints `  Random seed: n` and returns it; main.wl then calls `SeedRandom` |
| `LogError[message, logPath]` | utils | Append timestamped error to log file |
| `FmtN[x, spec]` | utils | Format number (sig figs or {total,decimals}), single-line (use in Print) |
| `FmtDec[x, maxDecimals]` | utils | Format with at most 3 (default) decimals, no trailing zeros |
| `STEMHeading[text]` | accessibility | Print `=== text ===` — major section title |
| `STEMSection[title]` | accessibility | Print `-- title --` — sub-section marker |
| `STEMBullet[text]` | accessibility | Print `  * text` — list item |
| `STEMPrintN[label, x, unit, spec]` | accessibility | Print `  label: value unit` — one numeric value per line |
| `STEMDescribeCSV[path, nRows, nCols]` | accessibility | Print CSV export summary line |
| `STEMDescribeWAV[path, durationSec]` | accessibility | Print WAV export summary line |
| `STEMDescribeGIF[path, nFrames, fps]` | accessibility | Print GIF export summary line |
| `STEMLoudnessLine[wavPath, targetLUFS]` | accessibility | Measure the written WAV and print its integrated loudness and peak |
| `STEMLimiterLine[wavPath]` / `STEMLoudnessShortfallLine[wavPath, target, what]` | accessibility | Print the limiter's gain reduction for the WAV, or (limiter off on purpose) why the WAV stays below the loudness target |
| `STEMTimingLine[<\|"intro", "introPause", "notes", "outroPause", "outro"\|>]` | accessibility | Print the WAV's structure (zero parts stated) |
| `$STEMSpeakEnabled` | accessibility | Boolean flag; `True` when `STEM_SPEAK=1` env var is set at load time |
| `STEMSay[text]` | accessibility | Print text + optionally speak via `say` |
| `SpeakNarration[text, sr]` / `ExportNarratedWAV[outWAV, intro, left, right, outro, sr, introSlot, outroSlot]` | narration | Narration one cached sentence at a time; the narrated WAV (intro, 0.4 s, notes, 0.4 s, outro, −17 LUFS, optional speech slots); also `NarrationSentences`, `NarrationConventionIssues`, `SpeakSentence` |
| `SynthesizeDiscreteNotes[...]` / `OverlayEvent[...]` | notes | Discrete note bursts (one note per attractor point) and accent tones, shared by dynamical and oscillator |
| `STEMSequencePeriod` / `STEMBisectThreshold` / `STEMPeriodAnnouncementPlan` / `STEMAnchorAnnouncements` / `STEMMixAnnouncements` / `STEMLyapunovSpectrum` | bifurcation | Period of a sample sequence, model-agnostic threshold bisection, spoken period changes ("period two", "chaos", "window, period six") in a sweep, doubling words moved to known thresholds, Lyapunov exponents by Benettin's method (any dimension; option `"Frame"` starts from a warmed-up set of tangent vectors) |
| `STEMLyapunovTones` / `STEMSeparationTone` | tones | The Lyapunov tone against its reference, and the separation voice of divergence modes (dynamical, oscillator and lorenz) |
| `STEMSpeakToBuffer[text, sr]` | speech | Narration PCM: SpeechSynthesize[] -> platform tool (UTF-8 text file) -> `{}` with one warning sentence |
| `STEMRunApp[appDir, args, opts]` / `STEMRunExperiments[appDir, runs]` | runapp | Run a main.wl in this kernel (demo.wl's Block + Get pattern), record status, messages and new files; used by experiments.wl files and tools/smoke_test.wl |
| `STEMSpeechAvailable[]` | speech | `True` when a speech tier can produce audio (`False` under `STEM_SPEECH_OFF=1`) |
| `STEMPlatformDescription[]` | platform | Human-readable OS line for reports, e.g. `macOS 26.7.1 (Tahoe) on ARM64`, `Windows 11 25H2 (build 26200) on x86-64` (names host and engine when they differ) |

See `stem-core/AGENTS.md` for full parameter descriptions and constraints.

---

## Critical: headless wolframscript environment

All code must run correctly via `wolframscript -file` with no display server.

**Never use:**
- `Audio[]` — requires a display context on macOS builds; produces a silent or
  broken WAV in headless mode
- `SoundNote` / `Sound[SoundNote[...]]` — requires the notebook front end to
  render MIDI; silent under `wolframscript`
- `NotebookOpen`, `CreateDialog`, `Dynamic`, `AudioPlay`, `SystemOpen` — all
  require a GUI

**Always use:**
- `StemSynthNote` + `ExportAudioBuffer` for audio output (uses `SampledSoundList`
  internally, which exports WAV correctly in headless sessions on all platforms)

---

## Conventions (all projects)

- **Variable scoping**: always use `Module[{locals}, ...]`. Never introduce
  free variables that leak into the global context.
- **Parameters**: always passed as an `Association`. Never use global variables
  for simulation parameters.
- **File paths**: always build with `FileNameJoin[{...}]`. Never concatenate
  path strings manually.
- **Output directories**: rely on `EnsureDir` (via the `ExportCSV`, `ExportGIF`,
  `ExportAudioBuffer` helpers) — do not call `CreateDirectory` directly.
- **Units**: SI throughout. Variable names include units where helpful
  (e.g. `velocityKmS`, `distanceKm`).
- **Numbers in CSV**: when a CSV field needs a fixed number of digits, write
  `ToString[NumberForm[x, spec, ExponentFunction -> (Null &)], OutputForm]`.
  This form is always one line of plain decimals (45123456.0, 0.0001; a value
  below the last decimal prints as 0.000 or -0.000), so it cannot break a row.
  Both parts are needed: without `ExponentFunction -> (Null &)`, NumberForm
  switches to scientific notation for large or small values, and OutputForm
  prints that on two lines (`4.5 × 10` with the exponent on the line above);
  without `OutputForm`, `ToString` gives the box form with embedded newlines.
  Plain numbers (no NumberForm) are fine: `ExportCSV` writes them on one line.
- **NumberForm in Print**: always use `FmtN[x, spec]` — `ToString[NumberForm[x,
  spec], OutputForm]` renders scientific notation as multi-line superscripts in
  headless mode; `FmtN` produces inline `*^` notation instead.
- **Single-value numeric console lines**: use `STEMPrintN[label, x, unit, spec]`
  rather than a bare `Print` with `FmtN` — it guarantees one complete stdout line
  and consistent `  label: value unit` formatting for VoiceOver. Keep bare `Print`
  only for lines that carry two values (e.g. `[min, max]` ranges) or that use
  `IntegerString` formatting.
- **GIF timing**: choose the frame delay and count with `GIFFramePlan[audioDur,
  desiredFps]`, export with `ExportGIF[frames, path, plan]`, and call
  `SyncWAVToGIF[gifPath, wavPath]` in `main.wl` once both files exist.
  A failed GIF export is reported by `ExportGIF` and skipped by
  `SyncWAVToGIF`; the WAV is still written. Every `main.wl` ends with
  `STEMExitStatus[]`, which exits with code 2 after a failed GIF
  (`STEM_GIF_DIAG=1` adds diagnostics; see `stem-core/AGENTS.md`). GIF
  delays are whole centiseconds, so a count computed from a non-round fps
  drifts from the audio; the plan derives the count from the rounded delay.
- **Image resolution**: export PNGs with `ExportPNG[path, graphics]` and GIFs
  with `ExportGIF`; both rasterise at 144 dpi so the pixel size is the same on
  every platform. Never `Export` a `Graphics` to PNG or GIF directly, and give
  any other `Rasterize` an explicit `ImageResolution` or `RasterSize`.
- **Running several presets**: experiments.wl files list `{label, args}` runs
  and call `STEMRunExperiments`; never start a child `wolframscript` with
  `Run` or `RunProcess` (a second kernel licence, and unquoted paths).
- **Text encoding**: `stem-core/init.wl` and every `main.wl` set
  `$CharacterEncoding = "UTF8"`, and every `Export` of `"Text"`/`"CSV"` and
  `Import` of JSON passes `CharacterEncoding -> "UTF8"`. That does not change
  how `wolframscript -file` decodes the script itself (Latin-1), so string
  literals in files run with `-file` (`main.wl`, `experiments.wl`, `demo*.wl`,
  `tests/*.wl`) must be ASCII: write `\[EAcute]`, `\[LongDash]`, `\[Times]`,
  `\:2609` and so on. Files loaded with `Get` (`src/`, stem-core) are read as
  UTF-8 and may hold raw non-ASCII.
- **Random numbers**: an app whose output depends on random draws takes
  `simulation.seed` (integer; `--simulation.seed=<n>`) and seeds once, at the
  start of the run, right after its heading:
  `runSeed = STEMRunSeed[cfg, default]; SeedRandom[runSeed];`. `STEMRunSeed`
  prints `  Random seed: n`; `0` means unseeded (a seed is drawn, printed and
  used, so the run can be repeated). The default is 1, or the value an app
  used before the key existed (asteroids, bayes, clt, montecarlo, scattering
  42; qubit, brownian 7; bell 11; cosmology 271828). Every later draw comes
  from that one stream in a fixed order, so the same seed gives byte-identical
  WAV, GIF and CSV. Library code (stem-core and `src/`) never calls
  `SeedRandom` on the global stream: a function that must repeat the same
  draws in several places (clt's per-step samples, scattering's two channels)
  takes the seed as an argument and draws inside
  `BlockRandom[SeedRandom[seed]; ...]`, and a sanity check with its own fixed
  test points does the same, so neither disturbs the run's stream. stem-core
  draws from the run's stream only in `MotionLayer` (roughness noise).
  Verified in `docs/VERIFICATION_determinism.md`.
- **Tests**: `Exit[1]` on any failure so CI tools detect broken runs.

---

## Demo script (demo.wl)

`demo.wl` at the repo root runs all 34 apps with their most compelling presets
(37 runs: dynamical, oscillator and scattering run twice) and
collects every output into `demo/<appname>/`. It also writes `demo/demo-report.md`
(machine-readable run report) and `demo/README.md` (listening guide).

```sh
wolframscript -file demo.wl                        # full run (about 12 min)
STEM_SPEAK=1 wolframscript -file demo.wl           # with speech
NASA_API_KEY=... wolframscript -file demo.wl       # include live asteroids
wolframscript -file demo.wl -- --check-only        # verify a previous run
```

**Architecture** — `demo.wl` loads each app's `main.wl` inline using
`Get[appMainWl]` inside a `Block[{$projectRoot, $stemCoreRoot, ..., $ScriptCommandLine = cliArgs}]`.
This avoids spawning child `wolframscript` processes, which would fail due to
Wolfram Engine's single-kernel licence constraint. App output is suppressed
(redirected to `/dev/null`) so only demo's own structured status lines are printed.

**`demo/` is gitignored** — it is generated output, not source. Do not add
source files or `AGENTS.md` there; any file placed in `demo/` will be
overwritten or deleted on the next `wolframscript -file demo.wl` run.

**When editing `demo.wl`:**
- The `$demoApps` list near the top defines the preset for each app — edit here
  to change which mode or args are used.
- `cliArgs` in each app Association mirrors what `$ScriptCommandLine` would be
  when the app's `main.wl` is run standalone; `Rest[$ScriptCommandLine]` inside
  the app sees these args exactly as if it were invoked from the shell.
- Do not use `Return[]` inside `Scan[Function[...]]` — in WL, `Return` propagates
  through `Module` and exits the entire `Scan`, not just the current iteration.
  Use `If/Else` nesting instead (as the current code does).
- Do not open `/dev/null` inside the per-app loop — it can only be opened once
  per wolframscript session. The script opens `$nullSink` once before `Scan` and
  reuses it for every app.

---

## Sonification paradigms

The apps use three distinct sonification strategies:

**Trajectory-based** (`SonifyTrajectory` pipeline in `stem-core/src/sonification.wl`):
pendulum, lorenz, asteroids, cellular, quantum, primes, relativity, waves, lagrange,
magnetic. A simulation produces an `n × 5` matrix `{t, x, y, z, speed}`. The three
pipeline layers (SpatialLayer → MotionLayer → EventLayer) map position to stereo pan,
speed to pitch, and labelled events to accent tones, then mix to a stereo WAV.
`magnetic` integrates its trajectories via `NDSolve` the same way `lagrange` and
`relativity`'s `geodesic` mode do, but (like `relativity`'s chirp/geodesic sonify
functions) builds its carrier manually rather than calling `SonifyTrajectory`
directly — see `magnetic/AGENTS.md` design decision 1 for why a constant-frequency
tone requirement is incompatible with `SpatialLayer`'s generic rescale-to-range
pitch mapping. `scattering`'s `scatter` mode and `fluid`'s `karman`/`flag` modes
follow the same manual-carrier pattern: each is a single simulated trajectory
(a hyperbolic scattering path; a vortex-street centroid; a flag tip) turned into
pitch/pan/volume by hand rather than via `SonifyTrajectory`. `scattering` and
`resonance` join `lagrange` and `magnetic` as the project's orbital/celestial
mechanics apps; `fluid` joins `waves` as a continuum-mechanics app (both solve a
field/flow problem rather than a single-body orbit).

`trajectory` is the one app whose trajectory comes from a file (a CSV or an Abaqus
XY report) rather than from a model. It calls the three layers and `MixLayers`
directly, as pendulum's double mode does, but computes the mapping itself (pitch
exponential in displacement around a centre tone, stereo position 0 at rest) and
gives `SpatialLayer` a trajectory `{t, pan, Hz, 0, dB}` whose config ranges are the
columns' own ranges, so the layer returns them unchanged and `MixLayers` renders
them; see `trajectory/AGENTS.md` design decision 1.

**Spatial-field-based** (`HilbertTraversalOrder` from `stem-core/src/hilbert.wl`):
images, cosmology, hydrogen (`orbitals` mode only). A 2D spatial field (an image, a
sky temperature map, or a quantum orbital's cross-section) is visited in Hilbert
curve order so that spatially adjacent points become temporally adjacent notes.
Pitch and volume are derived from the field value at each step (brightness, colour
index, CMB temperature, or `|psi|^2` probability density). This paradigm does not
use `SonifyTrajectory`. `hydrogen` is the project's other quantum-mechanics app
alongside `quantum` — `quantum` covers time-dependent wave-packet dynamics in one
spatial dimension, while `hydrogen` covers a static, exactly-solvable
three-dimensional system and its spectroscopy (its `spectrum`/`transitions` modes
use bespoke chord/sweep and per-transition synthesis instead, matching neither
this paradigm nor the trajectory-based one).

**Spectral-synthesis-based** (additive synthesis): thermo, bayes (`coin`/`gaussian`
modes), resonance (`kirkwood`/`saturn` modes). Rather than mapping a single
trajectory value to pitch, each audio frame synthesises many simultaneous sine
partials whose amplitudes trace an actual probability density or spatial density
(the Maxwell-Boltzmann speed distribution; a Bayesian posterior; asteroid-belt or
ring density vs. orbital radius) — the frame's spectral envelope literally *is*
the physics, not a sonification of a derived scalar. Uses neither
`SonifyTrajectory` nor `HilbertTraversalOrder`. `bayes` is the project's first
statistics app, and reuses `thermo`'s exact spectral-narrowing technique — driven
by accumulating *information* rather than *temperature*.

**montecarlo is the first app to combine two paradigms in one output**: its global
observables (magnetisation, energy, susceptibility) drive a trajectory-based
continuous carrier, mixed with a quieter Hilbert-curve spatial scan of the spin
grid itself running simultaneously — reusing `cellular/`'s run-length note-holding
technique for the spatial layer. **`resonance` is the first app to use two
paradigms in different modes of the same app** (rather than combined in one
output): `galilean` mode is event-based (a bespoke rhythmic canon plus a
constant-frequency drone, `StemSynthNote` per orbit completion), while
`kirkwood`/`saturn` modes are spectral-synthesis-based (chord + sweep, the same
`SynthesizeAdditiveFrame` technique as `thermo`/`bayes`).

**fluid is an educational approximation, not a CFD tool**: the wake is modelled
with the vortex particle method — a handful of discrete point vortices shed at the
Strouhal frequency and advected by mutual Biot-Savart induction — which reproduces
the correct shedding frequency and alternating staggered-row structure but has no
viscous core diffusion and no resolved boundary layer. A future enhancement could
replace this with a full finite-element Navier-Stokes solve (as `waves/` already
does for the linear wave equation) if runtime permits; see `fluid/AGENTS.md` for
the complete list of simplifications.

---

## Spoken audio generation

Every narrated app (23 of them) gets its spoken audio from one stem-core
helper, `STEMSpeakToBuffer[text, sampleRate]` (`stem-core/src/speech.wl`):
`SpeechSynthesize[]` first on every platform, then the platform tool (macOS
`say` + `afconvert`, Linux `espeak-ng`/`espeak`, Windows PowerShell
`System.Speech`) given the text through a temporary UTF-8 file, each with an
explicit English voice (never the system default; optional config keys
`simulation.speech.voice` and `simulation.speech.rate_wpm`), then nothing:
one warning sentence naming the app, the tiers tried and the seconds of
narration lost, and `{}` returned so the app still writes its WAV without
the segment (`signal/` substitutes 0.5 s of silence). Never a hard error.
Apps keep only their narration text and how they place the buffer (pause,
normalisation); they must not carry their own TTS code. Apps that narrate
sentence by sentence use stem-core `SpeakNarration` (a per-run sentence
cache) and `ExportNarratedWAV` (narration.wl), as dynamical and oscillator do. `STEMSpeechAvailable[]`
says whether a tier can speak; `STEM_SPEECH=platform|synthesize|off` forces a
tier (or none) for testing. This is distinct from `STEMSay[text]` (stem-core), which is a
*console-only* announcement (spoken via the OS's TTS command when
`STEM_SPEAK=1`, otherwise just printed) — it never produces WAV file content.

Narration is English everywhere except `trajectory/`, which accepts
`simulation.speech.language=de`: German sentences, spoken by a German `say` voice
chosen by name (Anna) on macOS through the same stem-core path, and the English
sentences and voice with one console sentence on Windows and Linux. The mechanism
is kept to that app; `trajectory/AGENTS.md` decision 8 lists what a general one in
stem-core would need.

## Sanity check pattern

Since `relativity`, all new apps run exactly **four numbered sanity checks** before
exporting, printing `[PASS]` or `[FAIL]` for each. The checks are app-specific but
follow the same structural contract:

1. A numerical accuracy check (e.g. Jacobi constant drift, energy conservation)
2. A geometry or analytical reference check (exact formula vs. computed result)
3. A physics outcome check for the "stable" mode (e.g. bounded motion)
4. A physics outcome check for the "unstable" mode (e.g. escape confirmed)

Apps that implement this: `relativity`, `cosmology`, `waves`, `lagrange`.
Earlier apps (`pendulum` through `primes`) pre-date the pattern and use ad-hoc checks.
New apps should follow the four-check pattern.

---

## Where new code belongs

| If you are adding… | Put it in… |
|---|---|
| A new musical scale | `stem-core/src/scales.wl` — `$StemScales` Association |
| A new synthesis shape (harmonics preset) | `stem-core/src/synth.wl` comment; use it as a `harmonics` argument |
| A shared file-export pattern | `stem-core/src/export.wl` |
| A new simulation or data source | A new sibling directory, loaded like the existing projects |
| Physics or domain logic specific to one project | That project's `src/` |
| A new screen-reader output helper | `stem-core/src/accessibility.wl` |
| A workflow or usage guide | `docs/` |

If a helper appears in more than one project's `src/`, it belongs in stem-core.
