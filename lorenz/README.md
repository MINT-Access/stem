# Lorenz Attractor

A Wolfram Language simulation of the Lorenz strange attractor, runnable
entirely from the terminal via `wolframscript`. Produces trajectory data,
an animated GIF visualisation, and an audio sonification.

## The mathematics

The Lorenz system (Lorenz, 1963) is a set of three coupled ODEs:

    x'(t) = sigma * (y - x)
    y'(t) = x * (rho - z) - y
    z'(t) = x * y - beta * z

With classic parameters sigma=10, rho=28, beta=8/3, the solution never
repeats and never escapes — it forms a strange attractor shaped like a
butterfly. Two trajectories starting arbitrarily close will eventually
diverge completely: this is the "butterfly effect".

## Requirements

- Mathematica or the free Wolfram Engine
- `wolframscript` on your PATH
- `stem-core` (sibling directory `../stem-core`) — loaded automatically by `main.wl`

## Usage

```bash
# Full run: CSV + GIF + WAV (Lorenz mode, default)
wolframscript -file main.wl

# Rössler attractor — both forms accepted
wolframscript -file main.wl -- --simulation.mode=rossler
wolframscript -file main.wl -- --simulation.mode rossler

# Named presets (classic, butterfly, stable, wild, slow, rho9996)
wolframscript -file main.wl -- --simulation.lorenz.preset=stable
wolframscript -file experiment.wl          # the preset on its ACTIVE PRESET line

# Hear the start-up transient too (default: the first 5 s are discarded)
wolframscript -file main.wl -- --simulation.lorenz.transient_seconds=0

# Chaos modes (see "Chaos modes" below)
wolframscript -file main.wl -- --simulation.mode=divergence                                             # classic
wolframscript -file main.wl -- --simulation.mode=divergence --simulation.lorenz.divergence_preset=close   # or stable
wolframscript -file main.wl -- --simulation.mode=lyapunov                                               # sweep, rho 0..30
wolframscript -file main.wl -- --simulation.mode=lyapunov --simulation.lorenz.lyapunov_preset=talk      # rho 20..30
wolframscript -file main.wl -- --simulation.mode=maxima                                                 # the Lorenz map
wolframscript -file experiments.wl         # all six chaos runs, about 8 min

# Tests
wolframscript -file tests/test_model.wl
wolframscript -file tests/test_chaos.wl

# Play sonification
# macOS
afplay output/lorenz_audio.wav
afplay output/rossler_audio.wav

# Linux
aplay output/lorenz_audio.wav
aplay output/rossler_audio.wav

# Windows PowerShell
(New-Object Media.SoundPlayer "$PWD\output\lorenz_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\output\rossler_audio.wav").PlaySync()
```

## Outputs

| File                              | Description                          |
|-----------------------------------|--------------------------------------|
| output/lorenz_trajectory.csv        | t, x, y, z, speed at each step      |
| output/lorenz_animation.gif         | Animated butterfly attractor (x-z)   |
| output/lorenz_audio.wav             | Sonification of x(t)                 |
| output/rossler_trajectory.csv       | t, x, y, z, speed at each step (`--simulation.mode=rossler`) |
| output/rossler_animation.gif        | Animated Rössler attractor (x-z)     |
| output/rossler_audio.wav            | Sonification of x(t) (Rössler)       |
| output/divergence_<preset>_audio.wav, .gif, _data.csv | Divergence mode: narrated WAV; the two trajectories (x-z) beside Log10 of their distance; t, both solutions, distance and audio time every 0.05 time units |
| output/lyapunov_<preset>_audio.wav, .gif, _data.csv   | Lyapunov mode: narrated WAV; the three exponents against rho, drawn as the sweep advances; rho, lambda1, lambda2, lambda3, their sum and audio time |
| output/maxima_audio.wav, maxima.gif, maxima_data.csv  | Maxima mode: narrated WAV; z_{n+1} against z_n accumulating; one row per maximum (n, t, z_n, z_next, above_cusp, pitch_hz, crossed_cusp, audio_time_s) |

## Correctness checks

Four checks run every invocation, printed as `[PASS]`/`[FAIL]`, diagnostic-only
(never abort). Lorenz and Rössler have genuinely different mathematical
structure, so check 1 tests a different (but always exact) claim per system
rather than assuming one transfers to the other:

1. **Phase-space divergence** — for Lorenz, `nabla.f` is exactly constant
   (`-(sigma+1+beta)`) at every point in space, verified at several arbitrary
   points via independent symbolic differentiation. For Rössler, `nabla.f`
   is genuinely position-dependent (`a+x-c`) — the check instead verifies
   *that* formula holds pointwise, and explicitly confirms the values are
   **not** all equal (unlike Lorenz). Exact relation, tight tolerance.
2. **Known equilibria satisfy f=0** — Lorenz's origin plus the nonzero pair
   `C+/C- = (+-sqrt(beta(rho-1)), +-sqrt(beta(rho-1)), rho-1)`; Rössler's
   two equilibria, derived from the quadratic that falls out of setting all
   three equations of motion to zero. Exact relation, tight tolerance.
3. **Largest Lyapunov exponent** — computed via Benettin's renormalization
   method (perturb, integrate a short interval, measure growth, renormalize,
   repeat, average) and compared against the commonly-cited literature value
   for each system's classic parameters (Lorenz ≈0.905, Rössler ≈0.07).
   Empirical benchmark comparison, generous tolerance.
4. **Trajectory boundedness** — the actual solved trajectory contains no
   `Overflow[]`/`Underflow[]`/`Indeterminate`/`ComplexInfinity` and stays
   within a generous magnitude bound. Sanity check.

## Sonification

`ExportSonification` (`src/sonify.wl`) is a thin wrapper around stem-core's
generic `SonifyTrajectory` pipeline (`SpatialLayer` + `MotionLayer` +
`EventLayer` + `MixLayers`) — a continuous carrier, not discrete
per-extremum notes on a fixed musical scale. The `{t,x,y,z}` solution is
augmented with a finite-difference speed column before being handed off:

| Parameter | Design |
|---|---|
| Pitch | y-value, mapped to `sonification.pitch.min_hz`/`max_hz` (config default 80-1200 Hz; `pitch.axis` itself defaults to `"y"` in stem-core) |
| Pan | x-value → stereo pan (`sonification.spatial.pan_axis = "x"`) |
| Event accents | `"apex"` events — local maxima of \|y\|, correlating with the trajectory crossing between the two wings (Lorenz) or completing a spiral cycle (Rössler) |
| Volume/texture | stem-core's `MotionLayer` (tremolo/roughness driven by trajectory periodicity and a chaos proxy) — not a fixed per-note envelope |

The two-wing structure of the attractor maps naturally to pitch space: the
positive-y wing tends toward higher pitch, the negative-y wing toward lower,
and the chaotic switching between wings produces the characteristic
unpredictable melodic contour. There is no scale/root-note option in the
current implementation (an earlier pentatonic-scale note synthesizer was
replaced by the shared stem-core `SonifyTrajectory` pipeline); the pitch
range is tunable via `sonification.pitch.min_hz`/`max_hz` in `config.json`.

## Animation

| Parameter | Design |
|---|---|
| View | 3D trajectory projected onto the x-z plane (classic butterfly view) |
| Colour gradient | Blue (early) → cyan → orange → red (recent) |
| Background | Dark for contrast |
| Frame count | 150 (render budget, default), fourth argument to `ExportAnimation` |
| Frame rate | Derived, not fixed: `Clip[frameCount / targetDuration, {2, 30}]` fps, where `targetDuration` is the matching WAV's duration, so GIF playback length tracks audio length |

`ExportDualAnimation` in `src/animate.wl` renders two near-identical
trajectories side-by-side, used by the `butterfly` experiment preset to
visualise how quickly they diverge.

## Presets (`simulation.lorenz.preset`, or experiment.wl)

Selected with `--simulation.lorenz.preset=<name>` on main.wl, or by the
ACTIVE PRESET line of experiment.wl, which runs main.wl with it. Every
preset starts from (1, 1, 1), discards the first
`simulation.lorenz.transient_seconds` (5 s), and writes
`lorenz_audio_<name>.wav`, `lorenz_animation_<name>.gif` and
`lorenz_trajectory_<name>.csv`.

| Label      | What it shows                                    |
|------------|--------------------------------------------------|
| classic    | Standard attractor, 40 s                         |
| butterfly  | Two trajectories 0.001 apart side by side in the GIF, 30 s (the WAV follows the first) |
| stable     | rho=20, 30 s — a spiral settling onto a fixed point (ends within 0.04 of it) |
| wild       | rho=99.96, different chaotic regime, 20 s        |
| slow       | sigma=4, slower mixing dynamics, 60 s            |
| rho9996    | rho=99.96 for 120 s, the GIF frame-rate stress test |

The stable preset was rho = 24 until it was measured: 24 lies in the
range 24.06-24.74 where a chaotic set coexists with the stable fixed
points, and the whole 30 s was chaotic transient.

## Transient

`simulation.lorenz.transient_seconds` (default 5) and
`simulation.rossler.transient_seconds` (default 50) are integrated and
then dropped before the CSV, GIF and WAV; the time column restarts at 0
and `simulation.duration` is the length of what remains. Without it the
lorenz start from (0.1, 0, 0) produced a loud transient at the top of the
pitch range in the first 0.6 s, the loudness normalisation hit its peak
ceiling, and the WAV came out near -25 LUFS instead of -17. With the
transient discarded lorenz mode still measured about -21.5 LUFS, because
fast passages at the top of the pitch range kept hitting the peak ceiling.
Those peaks are the loudest parts of the attractor, the fast swings at
the top of the pitch range with the apex clicks on them, so lorenz mode
keeps them and stays below the target: about -21.9 LUFS on the default
run, and the console says why in one sentence. The look-ahead peak
limiter (`audio.limiter` in config.json: ceiling -1 dBFS, 5 ms attack,
50 ms release, lorenz mode only) is off. Measured on the default run, it
reached -17.0 LUFS but took up to 10.1 dB off those swings and narrowed
the contrast between the loudest and quietest second from 41.6 to
34.9 dB (−6.7 dB). The project allows at most 3 dB of reduction and 1 dB
of contrast change. Of the presets only `stable` stays inside both (2.9 dB,
−0.3 dB); see `docs/VERIFICATION_polish_task4.md`. To hear the limited
version, add `--audio.limiter.enabled=true`. Rossler is unchanged at
-17.0 LUFS. See AGENTS.md "Transient and presets".

## Chaos modes

Three further modes sound like the modes of the same names in `dynamical/`
and `oscillator/`. Each speaks an intro (what is heard) and an outro (what
happened, then each check result in one sentence), uses σ = 10, b = 8/3 and
starts from (1, 1, 1).

**`divergence`** — two solutions δ apart in z, 40 time units at 0.5 s
each. One solution first runs from (1, 1, 1) for a transient of 20 time
units (`simulation.lorenz.divergence_transient`), so that the pair starts
on the attractor; δ is applied at the point it has reached, and that is
t = 0. Left channel: the first solution; right channel: the second, each
with lorenz mode's pitch (y over 80–1200 Hz). Centre: a tone for the
logarithm of their distance, 220 Hz at δ and 880 Hz at 20, with a 1320 Hz
marker when the distance first exceeds 20. The slope heard in the run (the
envelope slope of ln distance) is printed and spoken against the largest
Lyapunov exponent, λ1 = 0.9056.

| Preset | ρ | δ | Distance exceeds 1 at | exceeds 20 at | Envelope slope | Against λ1 = 0.9056 |
|---|---|---|---|---|---|---|
| `classic` | 28 | 1e-6 | t = 13.51 | t = 16.61 | 0.8959 | 0.0097 below |
| `close` | 28 | 1e-9 | t = 19.8 | t = 23.485 | 0.973 | 0.0674 above |
| `stable` | 20 | 1e-6 | never | never | −0.1551 | (no growth) |

Without the transient (`divergence_transient` 0) the pair starts at
(1, 1, 1), off the attractor, and the slopes are 0.5408 and 0.6595.

**`lyapunov`** — the three Lyapunov exponents over ρ (Benettin's method,
three tangent vectors, QR every 0.1 time units, transient 100, average
1000). A steady 220 Hz tone is λ = 0; the gliding tone is λ1, an octave per
unit. Presets `sweep` (ρ 0 to 30, step 0.1, 60 s) and `talk` (ρ 20 to 30,
step 0.05, 40 s). The sweep says "fixed point exchange" at ρ = 1,
"chaos" at the first grid step where λ1 exceeds 0.01, and "fixed points
lose stability" at the Hopf value ρ_H = 24.74. From (1, 1, 1) "chaos"
comes at ρ = 23.8, where the tone jumps, before ρ_H: below 24.06 the
fixed points are the only attractors, but the chaotic transient outlasts
the run. The two bifurcations of the fixed points have a 660 Hz marker,
chaos a 440 Hz one.

**`maxima`** — the Lorenz map. The 666 successive maxima of z over 500 time
units at ρ = 28, one note each at 4 notes per second, 220 Hz for the
smallest maximum (30.1) to 880 Hz for the largest (47.2); a click marks a
note on the other side of the cusp (z = 38.55) from the one before. The GIF
draws z_{n+1} against z_n as the notes play.

Ten checks, printed `[PASS]`/`[FAIL]`; a failure exits with code 1:

| # | Mode | What | Measured |
|---|---|---|---|
| 1 | divergence | growth rate of ln(distance), mean over 20 pairs on the attractor, 0.90 ± 0.1 | 0.8747 |
| 2 | divergence | at ρ = 20 the distance decays (after the transient of 20) | 1e-6 → 1.97e-9 |
| 3 | lyapunov | λ1 + λ2 + λ3 = −13.6667 within 1e-3 at every ρ | 6.4e-6 |
| 4 | lyapunov | ρ < 1: the exponents are the origin's eigenvalues within 1e-3 | 8.4e-7 |
| 5 | lyapunov | λ1(28) = 0.9056 ± 0.01, λ2(28) = 0 ± 0.01 (10000 time units) | 0.9046, 0.0000 |
| 6 | lyapunov | λ1 ≤ 0 at the stable fixed points (1 < ρ < 24.06), λ1 > 0 at 28 | ≤ −0.021; 0.9116 |
| 7 | maxima | maxima per time unit within 10 % of 1.3 | 1.332 |
| 8 | maxima | spread about the curve below 0.5 in every bin away from the cusp | 0.0513 |
| 9 | maxima | \|slope\| > 1 in at least 95 % of the bins | 48 of 48 |
| 10 | maxima | cusp at z_n = 38.5 ± 1.0 | 38.552 |

Design decisions and the three places where a check differs from its
one-line description (1, 6, 8): `AGENTS.md`, "Chaos modes"; all measured
values: `VERIFICATION_chaos_modes.md` and, for the divergence transient
and the spoken words of the sweep, `VERIFICATION_chaos_modes_2.md`.

## Project structure

    lorenz/
    ├── main.wl              Entry point (modes lorenz, rossler, divergence, lyapunov, maxima)
    ├── experiment.wl        One named preset of lorenz mode
    ├── experiments.wl       The six chaos runs (STEMRunExperiments)
    ├── src/
    │   ├── model.wl         Lorenz/Rossler ODEs, pair solver, divergence,
    │   │                    four correctness checks (per system where they differ);
    │   │                    chaos modes: pairs, Lyapunov spectrum, maxima, checks 1-10
    │   ├── output.wl        CSV export, console summary, PrintCorrectnessChecks;
    │   │                    chaos modes: console sentences, check lines, CSVs
    │   ├── animate.wl       GIF animation (single + dual; the chaos modes' three)
    │   ├── sonify.wl        WAV sonification (SonifyTrajectory; the chaos modes' three)
    │   └── speech.wl        Narration text of the chaos modes
    ├── tests/
    │   ├── test_model.wl    Unit tests (lorenz and rossler modes)
    │   └── test_chaos.wl    Unit tests (chaos modes)
    ├── output/                Output directory (not committed)
    ├── AGENTS.md            Guidance for Claude Code
    └── README.md

## Console output

`main.wl` prints one complete line per event so VoiceOver reads each chunk
as a self-contained announcement. Headings use `STEMHeading`; the step count
in `PrintSummary` uses `STEMPrintN`; the x/y/z range lines carry two values
each and remain as bare `Print`; the four correctness checks print as a
`Checks: 1[PASS] 2[PASS] 3[PASS] 4[PASS]` line via `PrintCorrectnessChecks`,
followed by one detail line per check; export confirmations use
`STEMDescribeCSV` (1 row per step, 5 columns), `STEMDescribeGIF` (frame
count and fps as actually rendered — see "Animation" above), and
`STEMDescribeWAV` (duration from `params["TimeEnd"]`). After the GIF/WAV sync
sentence each run prints the loudness line (`STEMLoudnessLine`: target,
measured integrated LUFS and peak) and the Timing line (`STEMTimingLine`:
intro, pause, notes, pause, outro and total; lorenz has no narration, so
only the notes are non-zero).
`STEMSay` is called at each pipeline phase (ODE solve, correctness checks,
animation, sonification) and as the final completion message with the
platform-appropriate play command.

To also hear a spoken announcement when the run finishes, set `STEM_SPEAK=1`
before running:

```sh
STEM_SPEAK=1 wolframscript -file main.wl
```

See [`docs/voiceover-wolframscript-guide.md`](../docs/voiceover-wolframscript-guide.md)
for the full VoiceOver + wolframscript workflow.
