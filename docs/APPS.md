# STEM Apps — Quick Reference

All thirty-four apps share the same invocation pattern and config system. This
document covers CLI options, modes, config keys, and output files for each.

---

## Quick comparison

| App | Domain | Modes | Output dir | Has live data? |
|-----|--------|-------|-----------|---------------|
| `pendulum` | Physics ODE | `simple`, `double` | `output/` | No |
| `lorenz` | Strange attractor | `lorenz`, `rossler`, `divergence`, `lyapunov`, `maxima` | `output/` | No |
| `dynamical` | Logistic map / route to chaos | `sweep`, `iterate`, `lyapunov`, `divergence` | `output/` | No |
| `asteroids` | NASA NeoWs API | — | `output/` | Yes |
| `cellular` | Cellular automata | `life`, `rule110` | `output/` | No |
| `signal` | Fourier analysis | `chord`, `sweep`, `am` | `output/` | No |
| `quantum` | Quantum mechanics | `qho`, `box` | `output/` | No |
| `primes` | Prime number patterns | `ulam`, `gaps` | `output/` | No |
| `relativity` | General relativity | `chirp`, `geodesic` | `output/` | No |
| `images` | 2D image sonification | `brightness`, `scan_horizontal`, `colour`, `hsb` | `output/` | No |
| `cosmology` | CMB power spectrum | `spectrum`, `sky` | `output/` | Optional (Planck) |
| `waves` | 2D wave propagation | `ripple`, `interference` | `output/` | No |
| `lagrange` | CR3BP Lagrange points | `l4`, `l5`, `l1` | `output/` | No |
| `thermo` | Classical statistical mechanics | `distribution`, `ensemble`, `cooling`, `equipartition` | `output/` | No |
| `montecarlo` | 2D Ising model (Metropolis MCMC) | `sweep`, `critical`, `quench` | `output/` | No |
| `magnetic` | Charged particle motion (Lorentz force) | `cyclotron`, `drift`, `mirror`, `multi` | `output/` | No |
| `hydrogen` | Hydrogen atom (quantum mechanics) | `orbitals`, `spectrum`, `transitions` | `output/` | No |
| `bayes` | Bayesian inference | `coin`, `gaussian`, `model` | `output/` | No |
| `scattering` | Rutherford alpha-particle scattering | `scatter`, `distribution`, `discovery` | `output/` | No |
| `resonance` | Orbital resonance | `galilean`, `kirkwood`, `saturn` | `output/` | No |
| `fluid` | Kármán vortex street | `karman`, `strouhal`, `flag` | `output/` | No |
| `blackbody` | Planck black body radiation | `spectrum`, `temperature`, `star` | `output/` | No |
| `compton` | Compton scattering | `scatter`, `sweep`, `energy`, `discovery` | `output/` | No |
| `quantum_tunnelling` | Quantum tunnelling | `barrier`, `sweep`, `energy` | `output/` | No |
| `clt` | Central Limit Theorem | `sweep`, `compare`, `dice` | `output/` | No |
| `henon` | Hénon map (2D chaotic attractor) | `attractor`, `sweep`, `reverse` | `output/` | No |
| `brownian` | Brownian motion | `walk`, `ensemble`, `temperature` | `output/` | No |
| `qubit` | Single qubit (Bloch sphere, gates) | `gates`, `rabi`, `measurement` | `output/` | No |
| `bell` | Entanglement / Bell correlations | `correlations`, `chsh`, `measurement` | `output/` | No |
| `grover` | Grover's search algorithm | `search`, `compare`, `geometry` | `output/` | No |
| `quantum_statistics` | Bose-Einstein/Fermi-Dirac/Maxwell-Boltzmann | `spectrum`, `temperature`, `fermi_sea` | `output/` | No |
| `mandelbrot` | Mandelbrot/Julia sets | `mandelbrot`, `julia`, `zoom` | `output/` | No |
| `oscillator` | Driven damped pendulum / route to chaos | `iterate`, `sweep`, `divergence`, `lyapunov` | `output/` | No |
| `trajectory` | A point's motion from a file (CSV, Abaqus XY report) | `voices`, `point` | `output/` | No (reads your file) |

---

## Config system

Every app uses a four-layer config:

```
$HardcodedDefaults → config/config.json → <app>/config.json → CLI --key=value
```

Keys use dot notation for nesting. CLI overrides accept both
`--key.subkey=value` and `--key.subkey value` (space form) — all 34 apps
support both conventions.
Dump the active config without running the simulation:

```sh
wolframscript -file <app>/main.wl -- --config-dump    # already indented JSON
```

**Event markers.** The apps that use stem-core's `EventLayer` (pendulum,
lorenz, asteroids, brownian, henon, lagrange, primes, quantum, qubit,
scattering, waves) mark every apex, crossing and approach they detect,
unless `sonification.events.max_events` caps them (default `0` = no cap;
henon sets 24, brownian 12). With a cap, the marks are spread over the
whole sonified span: one window per mark, the strongest event in each,
at least `sonification.events.min_spacing_seconds` (default `0.25`)
apart. The console prints `Events: n detected, m marked.`:

```sh
wolframscript -file henon/main.wl -- --sonification.events.max_events=8
```

---

## pendulum

Solves the nonlinear pendulum ODE with `NDSolve`. Simple mode produces one
WAV + GIF; double mode produces a binaural WAV + GIF with chaotic trajectories.

**Run:**
```sh
wolframscript -file pendulum/main.wl
wolframscript -file pendulum/main.wl -- --simulation.mode=simple
wolframscript -file pendulum/main.wl -- --simulation.duration=30
```

**Key config keys (`pendulum/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"double"` | `"simple"` or `"double"` |
| `simulation.seed` | `1` | Random seed for the motion layer's roughness noise in the WAV (stem-core `MotionLayer`); `0` draws a new seed and prints it, so the run can be repeated |
| `simulation.duration` | `20.0` | Simulation time in seconds |
| `simulation.timestep` | `0.01` | ODE integration step size |
| `simulation.simple.angle_deg` | `45.0` | Initial angle for simple pendulum |
| `simulation.simple.damping` | `0.0` | Damping coefficient |
| `simulation.double.angle1_deg` | `120.0` | Initial angle, rod 1 |
| `simulation.double.angle2_deg` | `170.0` | Initial angle, rod 2 |
| `sonification.pitch.min_hz` | `220` | Lowest note frequency |
| `sonification.pitch.max_hz` | `660` | Highest note frequency |

**Output files:**

| File | Description |
|------|-------------|
| `output/simple_audio.wav` | Simple mode sonification |
| `output/simple_animation.gif` | Simple pendulum animation |
| `output/simple_results.csv` | Angle and velocity time series |
| `output/double_audio.wav` | Double mode sonification |
| `output/double_animation.gif` | Double pendulum animation |
| `output/double_results.csv` | Angles and velocities, both rods |

---

## lorenz

Simulates strange attractors. Notes are triggered at local extrema of x(t);
spatial position sets the stereo pan. The GIF grows the trajectory frame by
frame.

**Run:**
```sh
wolframscript -file lorenz/main.wl
wolframscript -file lorenz/main.wl -- --simulation.mode=rossler
wolframscript -file lorenz/main.wl -- --simulation.lorenz.rho=35
wolframscript -file lorenz/main.wl -- --simulation.mode=divergence                                             # classic (also close, stable)
wolframscript -file lorenz/main.wl -- --simulation.mode=divergence --simulation.lorenz.divergence_preset=close
wolframscript -file lorenz/main.wl -- --simulation.mode=lyapunov                                               # sweep, rho 0..30
wolframscript -file lorenz/main.wl -- --simulation.mode=lyapunov --simulation.lorenz.lyapunov_preset=talk      # rho 20..30
wolframscript -file lorenz/main.wl -- --simulation.mode=maxima                                                 # the Lorenz map
wolframscript -file lorenz/main.wl -- --simulation.lorenz.preset=butterfly                                     # presets: classic butterfly stable wild slow rho9996
wolframscript -file lorenz/experiments.wl                                                                      # 12 runs: the six presets, then the six chaos runs (about 14 min)
```

The three chaos modes (`divergence`, `lyapunov`, `maxima`) share the sound
of `dynamical` and `oscillator`, speak an intro and an outro (the outro gives
each check result in one sentence), and exit with code 1 if one of their
ten checks fails. They use σ = 10, b = 8/3 and start from (1, 1, 1); in
`divergence` mode one solution first runs for 20 time units, and δ is
applied at the point it has reached.

**Key config keys (`lorenz/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"lorenz"` | `"lorenz"`, `"rossler"`, `"divergence"`, `"lyapunov"` or `"maxima"` |
| `simulation.seed` | `1` | Random seed for the motion layer's roughness noise in the WAV (stem-core `MotionLayer`); `0` draws a new seed and prints it, so the run can be repeated |
| `simulation.duration` | `40.0` | Integration time |
| `simulation.timestep` | `0.005` | ODE step size |
| `simulation.lorenz.sigma` | `10.0` | Lorenz σ parameter |
| `simulation.lorenz.rho` | `28.0` | Lorenz ρ parameter |
| `simulation.lorenz.beta` | `2.6667` | Lorenz β parameter |
| `simulation.rossler.a` | `0.2` | Rössler a parameter |
| `simulation.rossler.b` | `0.2` | Rössler b parameter |
| `simulation.rossler.c` | `5.7` | Rössler c parameter |
| `sonification.pitch.min_hz` | `80` | Lowest note frequency |
| `sonification.pitch.max_hz` | `1200` | Highest note frequency |
| `simulation.lorenz.divergence_preset` | `"classic"` | `classic` (ρ 28, δ 1e-6), `close` (ρ 28, δ 1e-9), `stable` (ρ 20, δ 1e-6); `custom` reads `divergence_rho` and `divergence_delta` |
| `simulation.lorenz.divergence_time` | `40.0` | Time units integrated in divergence mode |
| `simulation.lorenz.divergence_transient` | `20.0` | Time units one solution runs from (1, 1, 1) before δ is applied, so the pair starts on the attractor; `0` starts the pair at (1, 1, 1) |
| `simulation.lorenz.divergence_check_pairs` | `20` | Pairs on the attractor averaged by check 1 |
| `simulation.lorenz.lyapunov_preset` | `"sweep"` | `sweep` (ρ 0 to 30, step 0.1), `talk` (ρ 20 to 30, step 0.05); `custom` reads `lyapunov_rho_start`, `lyapunov_rho_end`, `lyapunov_rho_step` |
| `simulation.lorenz.lyapunov_transient` / `lyapunov_average` | `100.0` / `1000.0` | Time units discarded and averaged at each ρ |
| `simulation.lorenz.lyapunov_renormalise_every` / `lyapunov_substeps` | `0.1` / `20` | QR interval in time units, and Runge-Kutta steps per interval |
| `simulation.lorenz.lyapunov_check_average` | `10000.0` | Time units averaged for check 5 (λ1 at ρ = 28) |
| `simulation.lorenz.maxima_rho` / `maxima_transient` / `maxima_time` / `maxima_bins` | `28.0` / `50.0` / `500.0` / `50` | The Lorenz map's run and the bins of its checks |
| `sonification.lorenz.seconds_per_time_unit` | `0.5` | Divergence mode: seconds of audio per time unit |
| `sonification.lorenz.separation_top` | `20.0` | Distance at which the separation voice reaches 880 Hz and the 1320 Hz marker sounds |
| `sonification.lorenz.lyapunov_seconds_per_step` | `0.2` | Lyapunov mode: seconds per step of ρ |
| `sonification.lorenz.lyapunov_reference_hz` / `lyapunov_octaves_per_unit` / `lyapunov_floor` | `220` / `1.0` / `-0.5` | The λ1 tone: reference at λ1 = 0, octaves per unit, lowest λ1 sounded |
| `sonification.lorenz.lyapunov_announcements` | `true` | Speak "fixed point exchange" (ρ = 1), "chaos" (the first grid step with λ1 > 0.01; 23.8 from (1, 1, 1)) and "fixed points lose stability" (ρ_H = 24.74) |
| `sonification.lorenz.notes_per_second` / `maxima_low_hz` / `maxima_max_notes` | `4` / `220` / `0` | Maxima mode: note rate, pitch of the smallest maximum (the largest is two octaves higher), number of maxima played (0 = all) |
| `animation.fps` | `10` | Frame rate of the divergence GIF |
| `audio.limiter` | `{"enabled": false, "modes": ["lorenz"], "ceiling_dbfs": -1.0, "attack_ms": 5, "release_ms": 50}` | Look-ahead peak limiter, off: on the default run it took 10.1 dB of reduction and 6.7 dB of contrast (rule: 3 dB / 1 dB), so lorenz mode stays near -21.9 LUFS and says why; `--audio.limiter.enabled=true` turns it on for lorenz mode |

**Output files:**

| File | Description |
|------|-------------|
| `output/lorenz_audio.wav` | Sonification of x(t) extrema events |
| `output/lorenz_animation.gif` | Growing trajectory animation |
| `output/lorenz_trajectory.csv` | x, y, z time series |
| `output/divergence_<preset>_audio.wav` / `.gif` / `_data.csv` | Divergence mode: narrated WAV, the two trajectories with Log10 distance, and t, both solutions, distance every 0.05 |
| `output/lyapunov_<preset>_audio.wav` / `.gif` / `_data.csv` | Lyapunov mode: narrated WAV, the exponent curves, and ρ, λ1, λ2, λ3, their sum |
| `output/maxima_audio.wav` / `maxima.gif` / `maxima_data.csv` | Maxima mode: narrated WAV, the Lorenz map accumulating, and one row per maximum |

---

## dynamical

Sonifies the logistic map (x_{n+1} = r·x_n·(1-x_n)) and its period-doubling
route to chaos. `sweep` mode traverses r from `r_start` to `r_end`, sonifying
the long-term attractor recorded at each step. `iterate` mode fixes r (or a
named preset) and sonifies the map's actual time evolution over
`n_iterations` steps, transient included. Discrete per-point note synthesis
(not the continuous `SonifyTrajectory` pipeline used by `lorenz`/`pendulum`)
makes period-doubling audible as a directly countable rhythm — period-4
genuinely sounds like a four-note cycle. `lyapunov` mode sweeps r and
sonifies the Lyapunov exponent λ(r) as a continuous tone gliding around a
steady reference tone at λ = 0: above it the orbit is chaotic, below it
periodic, and beating between the two marks a zero crossing.
`divergence` mode plays two orbits started 1e-6 apart in the left and
right ears plus a centred tone tracking Log10 of their separation, whose
rate of rise is the Lyapunov exponent. Every mode has a spoken intro and a
spoken outro (the end marker); sweep and iterate narration frames the map
as a population model (x = fraction of the maximum population, r = growth
rate, next year's population from this year's), and iterate outros state
the fixed point and whether it attracts or repels (|2 − r| below or above
one).

**Run:**
```sh
wolframscript -file dynamical/main.wl                                       # sweep mode, r 2.5→4.0
wolframscript -file dynamical/main.wl -- --simulation.mode=iterate          # iterate at r=3.8
wolframscript -file dynamical/main.wl -- --simulation.mode=iterate --simulation.dynamical.preset=extinction
wolframscript -file dynamical/main.wl -- --simulation.mode=iterate --simulation.dynamical.preset=growth
wolframscript -file dynamical/main.wl -- --simulation.dynamical.preset=fixed_point
wolframscript -file dynamical/main.wl -- --simulation.dynamical.preset=period2
wolframscript -file dynamical/main.wl -- --simulation.dynamical.preset=period4
wolframscript -file dynamical/main.wl -- --simulation.dynamical.preset=period3_window
wolframscript -file dynamical/main.wl -- --simulation.dynamical.preset=chaos
wolframscript -file dynamical/main.wl -- --simulation.dynamical.r=3.83
wolframscript -file dynamical/main.wl -- --simulation.dynamical.r_steps=1000
wolframscript -file dynamical/main.wl -- --simulation.mode=lyapunov          # λ(r), r 2.5→4.0, 120 s
wolframscript -file dynamical/main.wl -- --simulation.mode=lyapunov --simulation.dynamical.preset=lyapunov_window
wolframscript -file dynamical/main.wl -- --simulation.mode=divergence        # two orbits, r=4.0
wolframscript -file dynamical/main.wl -- --simulation.mode=divergence --simulation.dynamical.preset=divergence_edge
```

Named presets (`iterate` mode): `extinction` (r=0.8), `growth` (r=2.0,
x0=0.1), `fixed_point` (r=2.8), `period2` (r=3.2),
`period4` (r=3.5), `period3_window` (r=3.830), `chaos` (r=4.0). The
`period3_window` preset uses r=3.830 rather than the textbook-cited 3.8284 —
that value is the window's exact tangent-bifurcation opening edge, where
convergence to the 3-cycle is pathologically slow; 3.830 converges cleanly
within the default `n_iterations`. Named preset (`lyapunov` mode):
`lyapunov_window` (r 3.40→3.90, 500 steps, 40 s — the range of the
listening prototype `dynamical/prototype_lyapunov.wl`). Named presets
(`divergence` mode, same length, for playing in sequence):
`divergence_chaotic` (r=4.0), `divergence_edge` (3.57),
`divergence_periodic` (3.2, x0=0.513 on the 2-cycle), `divergence_stable` (2.8).

**Key config keys (`dynamical/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"sweep"` | `"sweep"`, `"iterate"`, `"lyapunov"` or `"divergence"` |
| `simulation.dynamical.r_start` | `2.5` | Sweep start r (sweep mode) |
| `simulation.dynamical.r_end` | `4.0` | Sweep end r (sweep mode) |
| `simulation.dynamical.r_steps` | `500` | Number of r values sampled (sweep mode) |
| `simulation.dynamical.r` | `3.8` | Fixed r value (iterate mode, used when `preset` is empty) |
| `simulation.dynamical.preset` | `""` | Named preset (iterate mode) — see above |
| `simulation.dynamical.n_transient` | `200` | Transient iterations discarded before recording the attractor (sweep mode) |
| `simulation.dynamical.n_attractor` | `100` | Attractor iterations recorded per r-step (sweep mode) |
| `simulation.dynamical.n_iterations` | `300` | Total iterations (iterate mode) |
| `simulation.dynamical.note_duration` | `0.08` | Seconds per note, sweep and iterate modes |
| `simulation.dynamical.x0` | `0.5` | Initial population fraction |
| `simulation.dynamical.lyapunov.r_min` / `.r_max` | `2.5` / `4.0` | Sweep range (lyapunov mode) |
| `simulation.dynamical.lyapunov.steps` | `750` | Number of r values |
| `simulation.dynamical.lyapunov.duration_seconds` | `120` | Length of the sonified sweep |
| `simulation.dynamical.lyapunov.reference_hz` | `220` | Reference tone (λ = 0) |
| `simulation.dynamical.lyapunov.octaves_per_unit` | `1.0` | λ tone: octaves per unit of λ |
| `simulation.dynamical.lyapunov.floor` | `-0.5` | λ clip; keeps the λ tone's harmonics off the reference |
| `simulation.dynamical.lyapunov.transient` | `1000` | Iterations discarded per r |
| `simulation.dynamical.lyapunov.average_iterations` | `10000` | Iterations averaged per r |
| `simulation.dynamical.divergence.r` / `.x0` / `.delta` | `4.0` / `0.3` / `1.0e-6` | The two orbits start at x0 and x0 + delta (divergence mode) |
| `simulation.dynamical.divergence.iterations` | `119` | Iterations per orbit |
| `simulation.dynamical.divergence.iterations_per_second` | `3` | Tempo; 120 notes (x_0 … x_119) play for 40 s |
| `simulation.dynamical.divergence.saturation` | `0.1` | Separation that counts as saturated |
| `simulation.dynamical.divergence.separation_voice` | `true` | Centre separation tone on/off |

**Output files:**

| File | Description |
|------|-------------|
| `output/sweep_audio.wav` | Spoken intro + sweep sonification + spoken outro (stereo) |
| `output/sweep.gif` | Progressive bifurcation diagram animation with r cursor |
| `output/sweep_data.csv` | r, iteration_index, x_n, pitch_hz, pan, volume, event_label |
| `output/iterate_audio.wav` | Spoken intro + iteration sonification + spoken outro with the fixed point's stability (stereo); `iterate_<preset>_audio.wav` with a preset |
| `output/iterate.gif` | x_n vs. n time-series animation; `iterate_<preset>.gif` with a preset |
| `output/iterate_data.csv` | n, x_n, pitch_hz, pan, volume |
| `output/lyapunov_audio.wav` | Spoken intro + λ tone, reference tone, markers + spoken outro (stereo) |
| `output/lyapunov.gif` | Bifurcation diagram above λ(r), shared r axis, moving cursor with r and λ |
| `output/lyapunov_data.csv` | r, lambda, at_floor, sweep_time_s, audio_time_s, lambda_tone_hz, crossing, crossing_r, bifurcation_period_born, bifurcation_r |
| `output/divergence_audio.wav` | Spoken intro + orbit x (left), orbit y (right), separation tone (centre) + spoken outro |
| `output/divergence.gif` | Two orbits above log10 separation, fit and λ prediction, cursor |
| `output/divergence_data.csv` | n, x_n, y_n, separation, log10_separation, in_fit, note_start_s, pitches, volumes |

**Notes:**
- Sonification mapping: pitch = x_n on a 3-octave minor pentatonic scale
  (root C3); pan = x_n rescaled to [-1,1]; volume = |x_n − x_{n-1}| — the
  chaotic region's larger jumps sound louder and more active than the
  steady periodic region.
- Sweep mode marks three named events with accent tones, announced in the
  console and via speech as the sweep reaches them: the first
  period-doubling bifurcation (660 Hz, r≈3.0, located numerically), the
  onset of chaos (440 Hz, r≈3.57), and the period-3 window (528 Hz, r≈3.83).
- Six correctness checks run on every invocation, printed as
  `Checks: 1[PASS] 2[PASS] 3[PASS] 4[PASS] 5[PASS] 6[PASS]`: Feigenbaum convergence
  (period-doubling points r1 … r5 located by bisection on the cycle's
  multiplier reaching −1, to better than 1e-12 in r; the interval ratios
  δ1, δ2, δ3 = 4.7514, 4.6563, 4.6682 approach δ = 4.669201609, and the
  check passes when δ3 is within 0.5 % and the differences shrink at
  every step), the
  analytic fixed point x*=1−1/r at r=2.8, the period-2 sum formula
  (r+1)/r at r=3.2, and the Lyapunov exponent at r=4.0 (verified within
  5% of log 2 ≈ 0.693), and check 5, the λ(r) curve lyapunov mode
  sonifies: λ(2.8) = log 0.8, λ(3.2) = the closed-form period-2 value,
  λ(4.0) = log 2 (each within 0.01), and λ(3.835) < 0 in the period-3 window;
  check 6, the fitted growth rate of two orbits' separation against
  `LyapunovExponent` within 25% at r=4.0 and r=2.8.
- Sweep mode audio duration scales as `r_steps × 8 × note_duration` — only
  8 of each r-step's recorded attractor points become audible notes (all
  are equally valid post-transient points; 8 is enough to make any
  periodicity up to period-8 clearly audible while keeping the default
  500-step sweep to ~5.3 minutes rather than the ~66 minutes a
  one-note-per-attractor-point mapping would produce).
- See [`dynamical/LISTENING_GUIDE.md`](../dynamical/LISTENING_GUIDE.md) for
  the recommended five-preset listening sequence.

---

## asteroids

Fetches live close-approach data from NASA's NeoWs API. Each asteroid becomes
one note. Date ranges longer than 7 days are split into multiple API calls
automatically.

**Run:**
```sh
wolframscript -file asteroids/main.wl                          # last 7 days
wolframscript -file asteroids/main.wl -- 2026-01-01 2026-12-31 # explicit range
wolframscript -file asteroids/main.wl -- 2026-01-01 2026-06-25 Phrygian
wolframscript -file asteroids/main.wl -- 2026-06-20 2026-06-26 --no-orbital-elements
```

Positional arguments: `[-- YYYY-MM-DD YYYY-MM-DD [Scale]]`

Valid scales: `MinorPentatonic` `MajorPentatonic` `Major` `Minor` `WholeTone` `Phrygian`

**Key config keys (`asteroids/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.seed` | `42` | Random seed for the fallback angles of asteroids without orbital elements, and the motion layer's roughness noise in the WAV (stem-core `MotionLayer`); `0` draws a new seed and prints it, so the run can be repeated |
| `simulation.days_ahead` | `7` | Days from today when no dates given |
| `simulation.max_objects` | `10` | Max asteroids to sonify |
| `simulation.use_orbital_elements` | `true` | Fetch Keplerian elements from JPL SBDB for real angles |
| `sonification.pitch.min_hz` | `150` | Miss-distance → pitch low bound |
| `sonification.pitch.max_hz` | `900` | Miss-distance → pitch high bound |
| `sonification.events.closest_approach_tone` | `true` | A 40 ms noise click (1.4-2.8 kHz) at the closest asteroid, from stem-core EventLayer's `"approach"` detector |

**Output files:**

Output filenames include the date range, e.g. `asteroids_2026-06-21_2026-06-27.wav`.

| File | Description |
|------|-------------|
| `output/asteroids_{start}_{end}.wav` | Sonification (one note per asteroid) |
| `output/asteroids_{start}_{end}.gif` | Top-down solar system animation with computed directions |
| `output/asteroids_{start}_{end}.csv` | 17 columns: distance, velocity, size, orbital elements, geocentric angle |

**API key:** The DEMO_KEY allows ~30 requests/hour. For unrestricted access
set `NASA_API_KEY` in your environment before running.

**Notes:**
- Asteroid directions are computed from Keplerian elements fetched from the JPL Small Body
  Database (SBDB) API — no key required. Each asteroid's heliocentric ecliptic position is
  solved at closest-approach date using Newton-Raphson Kepler equation solving, then
  converted to a geocentric angle. Pass `--no-orbital-elements` to skip this step and use
  seeded random angles instead (faster, offline-safe).
- The SBDB fetch rate-limits itself to 1 request per 0.5 s. A 7-day run (~40 asteroids)
  takes ~20 s for the orbital elements step.

---

## cellular

Two cellular automata. Both produce a population statistics CSV, an animated
GIF, and a sonification of population dynamics over time.

**Run:**
```sh
wolframscript -file cellular/main.wl                           # Game of Life, R-pentomino
wolframscript -file cellular/main.wl -- --simulation.mode=rule110
wolframscript -file cellular/main.wl -- --simulation.life.starting_pattern=gliderlgun
wolframscript -file cellular/main.wl -- --simulation.life.starting_pattern=random
wolframscript -file cellular/main.wl -- --simulation.life.generations=500
```

**Key config keys (`cellular/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"life"` | `"life"` or `"rule110"` |
| `simulation.seed` | `1` | Random seed for the `random` starting pattern (life) and the `random` initial row (rule110); `0` draws a new seed and prints it, so the run can be repeated |
| `simulation.life.rows` | `80` | Grid rows |
| `simulation.life.cols` | `80` | Grid columns |
| `simulation.life.generations` | `300` | Number of generations to run |
| `simulation.life.starting_pattern` | `"rpentomino"` | `"rpentomino"`, `"gliderlgun"`, or `"random"` |
| `simulation.life.wrap` | `true` | Toroidal (wrap-around) boundary |
| `simulation.rule110.width` | `120` | Row width for 1D automaton |
| `simulation.rule110.generations` | `200` | Number of generations |
| `simulation.rule110.initial` | `"single_cell"` | Initial condition |
| `sonification.pitch.min_hz` | `150` | Pitch at minimum population |
| `sonification.pitch.max_hz` | `900` | Pitch at maximum population |
| `sonification.events.extinction` | `true` | Low burst on >40% population drop |
| `sonification.events.explosion` | `true` | High burst on >40% population rise |
| `simulation.cellular.articulation_mode` | `"relative"` | `"relative"` or `"absolute"` — how population-change is measured to decide when to articulate a new note |
| `simulation.cellular.articulation_threshold` | `0.15` | Relative change (fraction) that triggers a new note, when `articulation_mode="relative"` |
| `simulation.cellular.articulation_threshold_abs` | `5` | Absolute population change that triggers a new note, when `articulation_mode="absolute"` |
| `simulation.cellular.base_note_duration` | `0.06` | Seconds per note during a held (unarticulated) run; overridable per mode, e.g. `simulation.cellular.rule110.base_note_duration` (default `0.10`) |

**Output files:**

| File | Description |
|------|-------------|
| `output/life_rpentomino_audio.wav` | Game of Life sonification |
| `output/life_rpentomino_animation.gif` | Game of Life animation |
| `output/life_rpentomino_stats.csv` | Population per generation |
| `output/life_rpentomino_data.csv` | Per-generation articulation record: generation, population, articulated, run_length |
| `output/rule110_audio.wav` | Rule 110 sonification |
| `output/rule110_animation.gif` | Rule 110 animated space-time diagram |
| `output/rule110_animation_spacetime.png` | Rule 110 static space-time image |
| `output/rule110_stats.csv` | Row density per generation |
| `output/rule110_data.csv` | Per-generation articulation record: generation, population, articulated, run_length |

**Notes:**
- Run-length articulation (note-holding): a new note is only triggered when
  population changes by more than `articulation_threshold` (relative mode)
  or `articulation_threshold_abs` (absolute mode) since the last articulated
  note; otherwise the current pitch holds. Stable periods sound sustained;
  population changes are clearly marked. Applies to both Game of Life and
  Rule 110. EventLayer extinction/explosion accents are unaffected.

---

## signal

Demonstrates the discrete Fourier transform. The output WAV files **are** the
phenomenon — the user hears what filtering does directly.

**Run:**
```sh
wolframscript -file signal/main.wl                             # chord (C major)
wolframscript -file signal/main.wl -- --simulation.mode=sweep
wolframscript -file signal/main.wl -- --simulation.mode=am
wolframscript -file signal/main.wl -- --simulation.chord.noise_level=0.8
```

**Key config keys (`signal/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"chord"` | `"chord"`, `"sweep"`, or `"am"` |
| `simulation.seed` | `1` | Random seed for the added noise (all modes); `0` draws a new seed and prints it, so the run can be repeated |
| `simulation.chord.frequencies` | `[261.63, 329.63, 392.00]` | C major chord (Hz) |
| `simulation.chord.amplitudes` | `[1.0, 0.8, 0.6]` | Per-frequency amplitudes |
| `simulation.chord.duration` | `3.0` | Signal duration in seconds |
| `simulation.chord.noise_level` | `0.4` | Gaussian noise amplitude |
| `simulation.sweep.start_hz` | `100.0` | Chirp start frequency |
| `simulation.sweep.end_hz` | `2000.0` | Chirp end frequency |
| `simulation.sweep.duration` | `4.0` | Sweep duration in seconds |
| `simulation.sweep.noise_level` | `0.3` | Gaussian noise amplitude |
| `simulation.am.carrier_hz` | `440.0` | AM carrier frequency |
| `simulation.am.modulator_hz` | `4.0` | AM modulation frequency |
| `simulation.am.modulation_depth` | `0.8` | AM modulation depth (0–1) |
| `simulation.am.noise_level` | `0.35` | Gaussian noise amplitude |

**Output files (mode-prefixed, e.g. `chord_`):**

| File | Description |
|------|-------------|
| `output/{mode}_clean.wav` | Signal without noise |
| `output/{mode}_noisy.wav` | Signal after noise is added |
| `output/{mode}_recovered.wav` | Signal after Fourier filtering |
| `output/{mode}_narrative_full.wav` | Spoken narrative + all three stages |
| `output/{mode}_animation.gif` | Animated waveform/spectrum visualisation |
| `output/{mode}_waveform.png` | Waveform comparison (clean vs noisy vs recovered) |
| `output/{mode}_spectrum.png` | Frequency spectrum plot |
| `output/{mode}_recovery.png` | SNR improvement visualisation |
| `output/{mode}_spectrum.csv` | Frequency axis and power values |

The `{mode}_narrative_full.wav` file is the most accessible output — it chains
spoken introductions with audio playback of each stage so the demonstration
can be followed by listening alone.

---

## quantum

Simulates quantum mechanical wave-packet evolution in two exactly-solvable
systems using a truncated energy-eigenstate basis (ħ=m=1 throughout).

**Run:**
```sh
wolframscript -file quantum/main.wl
wolframscript -file quantum/main.wl -- --simulation.mode=qho
wolframscript -file quantum/main.wl -- --simulation.mode=box
wolframscript -file quantum/main.wl -- --simulation.qho.alpha=3.0
```

**Key config keys (`quantum/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"qho"` | `"qho"` or `"box"` |
| `simulation.seed` | `1` | Random seed for the motion layer's roughness noise in the WAV (stem-core `MotionLayer`); `0` draws a new seed and prints it, so the run can be repeated |
| `simulation.qho.alpha` | `2.0` | Coherent state amplitude α |
| `simulation.qho.omega` | `1.0` | Oscillator frequency ω |
| `simulation.qho.n_modes` | `20` | Number of Hermite-Gauss basis functions |
| `simulation.qho.x_range` | `[-8.0, 8.0]` | Spatial grid extent |
| `simulation.qho.n_points` | `200` | Spatial grid points |
| `simulation.qho.duration` | `12.56637` | Simulation time (≈ 2π/ω, one period) |
| `simulation.qho.timestep` | `0.05` | Time step |
| `simulation.box.L` | `10.0` | Box length |
| `simulation.box.n_modes` | `10` | Number of energy eigenstates in basis |
| `simulation.box.n_points` | `200` | Spatial grid points |
| `simulation.box.duration` | `20.0` | Simulation time |
| `simulation.box.timestep` | `0.05` | Time step |
| `sonification.pitch.min_hz` | `110` | Pitch at minimum variance |
| `sonification.pitch.max_hz` | `880` | Pitch at maximum variance |

**Output files (mode-prefixed, e.g. `qho_`):**

| File | Description |
|------|-------------|
| `output/{mode}_density.gif` | Animated \|ψ(x,t)\|² (≤100 frames) |
| `output/{mode}_density.png` | 3×3 snapshot grid at equal time intervals |
| `output/{mode}_timeseries.csv` | Time series of ⟨x⟩, Var(x), and speed |
| `output/{mode}_audio.wav` | Sonification: pan=⟨x⟩, pitch=Var(x), vol=\|d⟨x⟩/dt\| |

**Physics notes:**
- QHO coherent state: ⟨E⟩ = ω(\|α\|² + ½). For α=2, ω=1: ⟨E⟩ = 4.5.
- Box superposition: ⟨E⟩ = (E₁ + E₂)/2, where Eₙ = n²π²/(2L²).
  For L=10: ⟨E⟩ ≈ 0.1234.
- Normalisation ∫\|ψ\|²dx is verified at every 10th timestep; a warning
  is printed if any sample deviates from 1 by more than 1%.

---

## primes

Visualises prime number structure in two modes. Both share the four-layer config
system and write all output to `output/`.

**Run:**
```sh
wolframscript -file primes/main.wl
wolframscript -file primes/main.wl -- --simulation.mode=gaps
wolframscript -file primes/main.wl -- --simulation.ulam.size=201
wolframscript -file primes/main.wl -- --simulation.gaps.count=10000
```

**Key config keys (`primes/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"ulam"` | `"ulam"` or `"gaps"` |
| `simulation.seed` | `1` | Random seed for the motion layer's roughness noise in the WAV (stem-core `MotionLayer`); `0` draws a new seed and prints it, so the run can be repeated |
| `simulation.ulam.size` | `101` | Grid side length (odd; even values incremented by 1) |
| `simulation.ulam.color_primes` | `"white"` | Prime cell colour: `"white"` or `"black"` |
| `simulation.ulam.color_composite` | `"black"` | Composite cell colour |
| `simulation.gaps.count` | `5000` | Number of primes to analyse |
| `simulation.gaps.max_gap_display` | `72` | Y-axis cap for the gap chart |
| `sonification.pitch.min_hz` | `120` | Pitch for the smallest prime (p₁ = 2) |
| `sonification.pitch.max_hz` | `1000` | Pitch for the largest prime |
| `sonification.gaps.tempo_bpm` | `120` | Base tempo; controls normalised audio duration |
| `sonification.gaps.tone_duration_ms` | `80` | Duration of each prime's sine burst in ms |

**Output files — `ulam` mode:**

| File | Description |
|------|-------------|
| `output/ulam_spiral.png` | Full-resolution prime/composite grid |
| `output/ulam_spiral.gif` | Single-frame GIF (pipeline consistency) |
| `output/ulam_centre_zoom.png` | 31×31 centre crop with cell borders visible |
| `output/ulam_spiral.csv` | integer, row, col, is_prime for each prime in the grid |
| `output/ulam_audio.wav` | Row-scan sonification (pan=asymmetry, pitch=density) |

**Output files — `gaps` mode:**

| File | Description |
|------|-------------|
| `output/gaps_animation.gif` | Animated gap chart with progressive reveal (50 frames) |
| `output/gaps_stats.csv` | n, prime, next_prime, gap, cumulative_gap, is_twin_prime |
| `output/gaps_audio.wav` | Percussive sonification at base tempo (≈30 s at 120 bpm) |
| `output/gaps_slow.wav` | Same sonification at quarter tempo (≈120 s); gaps easier to count |

**Notes:**
- Ulam audio: rows scanned top-to-bottom; pan = right-minus-left prime density,
  pitch = row density, volume = |row-to-row density change|.
- Gaps audio: attack time for prime pₙ = (pₙ − p₁)/(p\_count − p₁) × baseDuration.
  All relative gap ratios are preserved exactly.
- baseDuration = 30 × 120 / tempo\_bpm seconds. At tempo=120: base ≈ 30 s, slow ≈ 120 s.
- For 5000 primes: mean gap ≈ 9.72, largest gap = 72, twin prime pairs = 680.

---

## relativity

Two modes of general relativity simulation. `chirp` models gravitational wave
emission from a binary inspiral (post-Newtonian approximation). `geodesic`
integrates test-particle and photon orbits in the Schwarzschild metric via
NDSolve.

**Run — chirp mode:**
```sh
wolframscript -file relativity/main.wl                                      # GW150914 (default)
wolframscript -file relativity/main.wl -- --simulation.mode chirp
wolframscript -file relativity/main.wl -- --simulation.chirp.preset gw170817
wolframscript -file relativity/main.wl -- --simulation.chirp.preset stellar
wolframscript -file relativity/main.wl -- --simulation.chirp.mass1_solar 50
wolframscript -file relativity/main.wl -- --simulation.chirp.mass2_solar 50
wolframscript -file relativity/main.wl -- --simulation.chirp.distance_mpc 200
wolframscript -file relativity/main.wl -- --sonification.chirp.time_stretch 8
```

**Run — geodesic mode:**
```sh
wolframscript -file relativity/main.wl -- --simulation.mode geodesic          # bound orbit (default)
wolframscript -file relativity/main.wl -- --simulation.mode geodesic --simulation.geodesic.orbit_type plunging
wolframscript -file relativity/main.wl -- --simulation.mode geodesic --simulation.geodesic.orbit_type photon
wolframscript -file relativity/main.wl -- --simulation.geodesic.mass_solar 30
wolframscript -file relativity/main.wl -- --simulation.geodesic.bound.r_start_rs 15
wolframscript -file relativity/main.wl -- --simulation.geodesic.bound.angular_momentum_factor 0.70
wolframscript -file relativity/main.wl -- --simulation.geodesic.photon.impact_parameter_factor 1.05
```

**Key config keys — chirp (`relativity/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"chirp"` | `"chirp"` or `"geodesic"` |
| `simulation.chirp.mass1_solar` | `36.0` | Primary mass (M☉) |
| `simulation.chirp.mass2_solar` | `29.0` | Secondary mass (M☉) |
| `simulation.chirp.distance_mpc` | `410.0` | Luminosity distance (Mpc) |
| `simulation.chirp.sample_rate` | `4096` | Model sample rate (Hz) |
| `simulation.chirp.frequency_min_hz` | `20.0` | Starting GW frequency |
| `simulation.chirp.frequency_max_hz` | `500.0` | Clip frequency (PN breaks down near merger) |
| `simulation.chirp.ringdown_duration` | `0.05` | Ringdown duration in seconds |
| `simulation.chirp.preset` | `""` | `"gw150914"`, `"gw170817"`, or `"stellar"` |
| `sonification.chirp.time_stretch` | `4.0` | Slow-down factor for audio |
| `sonification.chirp.frequency_shift` | `1.0` | Pitch shift multiplier |

**Key config keys — geodesic (`relativity/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.geodesic.mass_solar` | `10.0` | Black hole mass (M☉) |
| `simulation.geodesic.orbit_type` | `"bound"` | `"bound"`, `"plunging"`, or `"photon"` |
| `simulation.geodesic.tau_max_m` | `3000.0` | Max proper time / affine param (units of M) |
| `simulation.geodesic.n_steps` | `50000` | Sample points in output arrays |
| `simulation.geodesic.bound.r_start_rs` | `10.0` | Starting radius (Schwarzschild radii) |
| `simulation.geodesic.bound.angular_momentum_factor` | `0.85` | L / L_circ at r_start; < 1 makes orbit elliptical |
| `simulation.geodesic.plunging.r_start_rs` | `10.0` | Starting radius (Schwarzschild radii) |
| `simulation.geodesic.plunging.angular_momentum_factor` | `0.30` | Low L ensures L² < 12 (no potential barrier) |
| `simulation.geodesic.photon.r_start_rs` | `50.0` | Starting radius (Schwarzschild radii) |
| `simulation.geodesic.photon.impact_parameter_factor` | `1.5` | b / b_crit; > 1 deflects, < 1 captures |
| `sonification.geodesic.pitch_base_hz` | `220.0` | Mean pitch mapped to this frequency (Hz) |
| `sonification.geodesic.duration_s` | `10.0` | Audio output duration in seconds |

**Output files — chirp mode:**

| File | Description |
|------|-------------|
| `output/chirp.gif` | 60-frame animation revealing waveform + frequency dot |
| `output/chirp.png` | Static two-panel: full strain waveform + frequency sweep |
| `output/chirp.wav` | Main audio: h(t) time-stretched and normalised to 0.9 peak |
| `output/chirp_timeseries.csv` | Every 10th sample: time_s, strain_h, frequency_hz, amplitude |
| `output/gw150914.wav` | GW150914 preset (36+29 M☉, 410 Mpc) |
| `output/gw170817.wav` | GW170817 preset — last 10 s of neutron-star inspiral |
| `output/stellar.wav` | Stellar preset (10+8 M☉, 100 Mpc) |

**Output files — geodesic mode:**

| File | Description |
|------|-------------|
| `output/geodesic.gif` | 60-frame animation of particle/photon moving along orbit |
| `output/geodesic.png` | Static full-trajectory polar plot with reference circles |
| `output/geodesic.wav` | Sonified orbit (10 s); pitch = orbital ω or blueshift, amplitude = redshift |
| `output/geodesic_trajectory.csv` | Subsampled trajectory: tau_M, r_rs, phi_rad, x_rs, y_rs |

**Notes:**
- Chirp audio: the strain h(t) is literally the WAV data — no indirect
  sonification. Three preset WAVs are always produced alongside the main output.
- Geodesic audio pitch mapping by orbit type:
  - `bound` — pitch ∝ dφ/dτ (orbital angular velocity); wobbles fast at periapsis, slow at apoapsis
  - `plunging` — pitch ∝ 1/√(1 − 2M/r) (gravitational blueshift); rises as particle falls
  - `photon` — same blueshift formula; brief frequency blip as photon passes closest approach
- Amplitude for all geodesic modes is modulated by √(1 − 2M/r) (gravitational redshift);
  most dramatic for plunging, where it fades to silence at the event horizon.
- Key radii (1 r_s = 2M): event horizon at 1 r_s, photon sphere at 1.5 r_s, ISCO at 3 r_s.
- Bound orbit requires angular_momentum_factor giving L̃² > 12; the app warns if this is violated.
- Four physical correctness checks run on every chirp invocation and abort the run on failure.

---

## images

Converts 2D images into audio via Hilbert curve traversal. Four modes encode
pixel data as pitch, with the Hilbert locality property ensuring spatial
gradients become smooth temporal sweeps. `scan_horizontal` is a pedagogical
raster-scan counterpart to `brightness`, included so a listener can hear the
Hilbert-curve locality benefit directly by comparing the two.

**Run:**
```sh
wolframscript -file images/main.wl                                       # brightness mode (default, log scale)
wolframscript -file images/main.wl -- --simulation.mode=scan_horizontal  # pedagogical raster scan
wolframscript -file images/main.wl -- --simulation.mode=colour
wolframscript -file images/main.wl -- --simulation.mode=hsb
wolframscript -file images/main.wl -- --simulation.images.test_image=temperature
wolframscript -file images/main.wl -- --simulation.images.test_image=quantum
wolframscript -file images/main.wl -- --simulation.images.input_file=myimage.png
wolframscript -file images/main.wl -- --simulation.images.size=128
wolframscript -file images/main.wl -- --simulation.images.brightness_scale=linear
wolframscript -file images/main.wl -- --simulation.images.brightness_gamma=2.0
wolframscript -file images/main.wl -- --simulation.images.note_duration_base=0.05
```

**Key config keys (`images/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"brightness"` | `"brightness"`, `"scan_horizontal"`, `"colour"`, or `"hsb"` |
| `simulation.images.size` | `64` | Grid side length (image resized to size×size; must be a power of 2) |
| `simulation.images.input_file` | `""` | Path to a user image file (empty = use built-in test image) |
| `simulation.images.test_image` | `"gaussian"` | Built-in test image: `"gaussian"`, `"temperature"`, or `"quantum"` |
| `simulation.images.freq_min` | `200` | Lowest frequency in Hz (brightness/scan_horizontal modes) |
| `simulation.images.freq_max` | `2000` | Highest frequency in Hz (brightness/scan_horizontal modes) |
| `simulation.images.brightness_scale` | `"log"` | `"log"` (default) or `"linear"` brightness-to-frequency mapping |
| `simulation.images.brightness_gamma` | `1.0` | Log-scale exponent; >1 compresses highlights, <1 compresses shadows |
| `simulation.images.note_duration_base` | `0.02` | Seconds per pixel (brightness/scan_horizontal/hsb); seconds-per-pixel run-length factor (colour) |
| `simulation.images.scan_direction` | `"hilbert"` | `"hilbert"` (default) or `"raster"`; `scan_horizontal` always uses raster regardless of this key |
| `audio.limiter` | `{"enabled": true, "modes": ["hsb"], "ceiling_dbfs": -1.0, "attack_ms": 5, "release_ms": 50}` | Look-ahead peak limiter in the final loudness normalisation, hsb mode only; `--audio.limiter.enabled=false` turns it off |

**Output files (mode-prefixed):**

| File | Description |
|------|-------------|
| `output/images_{mode}_audio.wav` | Spoken intro + sonification audio |
| `output/images_{mode}.gif` | 32-frame traversal animation (Hilbert path, or sweep line for scan_horizontal) |
| `output/images_{mode}_data.csv` | Per-pixel table: hilbert_index, col, row, brightness, hue, saturation, frequency_assigned |
| `output/images_{mode}.png` | The processed (resized) source image |

**Notes:**
- In `colour` mode, pixels are matched to the nearest of 9 colours ordered by
  position in the visible light spectrum (violet = lowest pitch, C3, through
  red = highest pitch, D4, plus white and black) using colour distance in
  the perceptually uniform Lab colour space. Consecutive pixels of the same
  colour merge into a single held note, duration proportional to run length.
- In `hsb` mode, hue sets a shared pitch on both channels (100–3900 Hz); the
  left channel is a pure reference tone, and the right channel's timbre
  grows richer with brightness (pure sine → +2nd harmonic → +2nd and 3rd
  harmonics) — pitch encodes colour, timbre encodes brightness.
  Saturation controls the amplitude of both channels.
- `brightness`/`scan_horizontal` default to logarithmic brightness-to-pitch
  scaling (matches how human hearing perceives frequency); `linear` is also
  available via `brightness_scale`.
- For images larger than 32×32, `brightness` and `hsb` modes mix in three
  brief 880 Hz orientation clicks at the 25%/50%/75% points of the traversal.
- Audio duration = size² × note_duration_base seconds (e.g. 64×64 at the
  default 20 ms/pixel = ~82 s). Reduce `note_duration_base` or `size` for
  faster exploration.
- See [`images/LISTENING_GUIDE.md`](../images/LISTENING_GUIDE.md) for the
  recommended listening sequence (scan_horizontal → brightness → colour →
  hsb) and the full colour-to-pitch reference table.

---

## cosmology

Sonifies the CMB angular power spectrum. Spectrum mode traverses ℓ values as
notes; sky mode traverses a simulated 2D temperature map via Hilbert curve.
Optionally fetches real Planck 2018 data.

**Run:**
```sh
wolframscript -file cosmology/main.wl                                    # spectrum mode, simulated
wolframscript -file cosmology/main.wl -- --simulation.mode=sky
wolframscript -file cosmology/main.wl -- --simulation.cosmology.source=planck   # real Planck data
wolframscript -file cosmology/main.wl -- --simulation.cosmology.l_max=1000
wolframscript -file cosmology/main.wl -- --simulation.cosmology.sky_resolution=128
```

**Key config keys (`cosmology/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"spectrum"` | `"spectrum"` or `"sky"` |
| `simulation.seed` | `271828` | Random seed for the simulated sky (sky mode); `0` draws a new seed and prints it, so the run can be repeated |
| `simulation.cosmology.source` | `"simulated"` | `"simulated"` or `"planck"` (fetches from Planck Legacy Archive) |
| `simulation.cosmology.l_max` | `2000` | Maximum multipole ℓ |
| `simulation.cosmology.sky_resolution` | `64` | Sky patch grid side length (power of 2); affects sky mode only |
| `simulation.cosmology.time_stretch` | `1.0` | Audio duration multiplier |

**Output files — spectrum mode:**

| File | Description |
|------|-------------|
| `output/cmb_spectrum_audio.wav` | Spectrum sonification: each multipole ℓ mapped to a note |
| `output/cmb_spectrum.png` | D_ℓ vs log ℓ power spectrum plot with peak markers |
| `output/cmb_spectrum_data.csv` | ℓ, C_ℓ, D_ℓ, is_peak per row |

**Output files — sky mode:**

| File | Description |
|------|-------------|
| `output/cmb_sky_audio.wav` | Sky map sonification via Hilbert traversal |
| `output/cmb_sky.gif` | 32-frame animated Hilbert traversal of the sky patch |
| `output/cmb_sky.png` | Static false-colour temperature map |
| `output/cmb_sky_data.csv` | Per-pixel temperature and assigned frequency |

**Notes:**
- Simulated source: analytic approximation (5 Gaussian peaks + Sachs-Wolfe plateau) matching
  Planck 2018 peak positions and approximate amplitudes. Not a Boltzmann code output.
- Planck source: fetches the official Planck 2018 best-fit TT spectrum (D_ℓ, ℓ=2 to 2508)
  from the Planck Legacy Archive. Falls back to simulated if the fetch fails.
- Four sanity checks run in spectrum mode: spectrum non-negative, at least three peaks found,
  first peak in expected ℓ range, peak amplitudes decreasing as expected.

---

## waves

Solves the 2D wave equation via FEM (Wolfram's `NDSolveValue` on a spatial
`Region`) and sonifies displacement at listening points.

**Run:**
```sh
wolframscript -file waves/main.wl                                        # ripple mode (default)
wolframscript -file waves/main.wl -- --simulation.mode=interference
wolframscript -file waves/main.wl -- --simulation.waves.wave_speed=1.5
wolframscript -file waves/main.wl -- --simulation.waves.source_frequency=3.0
wolframscript -file waves/main.wl -- --simulation.waves.listening_points=8
```

**Key config keys (`waves/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"ripple"` | `"ripple"` or `"interference"` |
| `simulation.seed` | `1` | Random seed for the motion layer's roughness noise in the WAV (stem-core `MotionLayer`); `0` draws a new seed and prints it, so the run can be repeated |
| `simulation.waves.wave_speed` | `1.0` | Wave speed c (larger → faster propagation, wider fringe spacing) |
| `simulation.waves.membrane_radius` | `1.0` | Radius of circular membrane (ripple mode) |
| `simulation.waves.tank_width` | `2.0` | Width of rectangular tank (interference mode) |
| `simulation.waves.tank_height` | `1.0` | Height of rectangular tank (interference mode) |
| `simulation.waves.source_frequency` | `2.0` | Driving frequency of point sources in Hz (interference mode) |
| `simulation.waves.duration` | `4.0` | Simulation time in seconds |
| `simulation.waves.listening_points` | `6` | Number of radial listening points (ripple mode) |
| `audio.limiter` | `{"enabled": true, "modes": ["ripple"], "ceiling_dbfs": -1.0, "attack_ms": 5, "release_ms": 50}` | Look-ahead peak limiter in the final loudness normalisation, ripple mode only; `--audio.limiter.enabled=false` turns it off |

**Output files:**

| File | Description |
|------|-------------|
| `output/ripple_audio.wav` | Sonified wavefront arrivals at each listening point |
| `output/ripple.gif` | Animated displacement field — expanding circular wavefront |
| `output/ripple.png` | 3D surface plot of displacement at the final time step |
| `output/ripple_data.csv` | Displacement time series at all listening points |
| `output/interference_audio.wav` | LP sweeping through constructive/destructive fringe bands |
| `output/interference.gif` | Animated interference pattern (yellow dot = moving LP, green = sources) |
| `output/interference.png` | Final-frame fringe pattern |
| `output/interference_data.csv` | LP position, displacement, and fixed-LP reference over time |

**Notes:**
- Ripple mode: stereo pan places the closest listening point hard left, most distant hard right;
  the sequence of wavefront arrivals sweeps left to right across the stereo field.
- Interference mode: a moving listening point sweeps perpendicular to the source axis; stereo
  pan tracks its physical x-position.
- Four sanity checks run on every execution: amplitude bounded, wavefront arrival time matches
  distance/speed, causality (inner point receives wavefront first), Dirichlet boundary near zero.

---

## lagrange

Integrates test-particle motion in the circular restricted three-body problem
(CR3BP) via NDSolve with WhenEvent for early-stop escape detection.

**Run:**
```sh
wolframscript -file lagrange/main.wl                                     # L4 libration, Sun-Jupiter
wolframscript -file lagrange/main.wl -- --simulation.mode=l5
wolframscript -file lagrange/main.wl -- --simulation.mode=l1             # L1 saddle escape
wolframscript -file lagrange/main.wl -- --simulation.lagrange.preset=earth_moon
wolframscript -file lagrange/main.wl -- --simulation.lagrange.perturbation=0.05
wolframscript -file lagrange/main.wl -- --simulation.lagrange.duration_periods=12
```

Named presets: `sun_jupiter` (μ = 0.000954, default), `earth_moon` (μ = 0.012151),
`sun_earth` (μ = 3.003×10⁻⁶).

**Key config keys (`lagrange/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"l4"` | `"l4"`, `"l5"`, or `"l1"` |
| `simulation.seed` | `1` | Random seed for the motion layer's roughness noise in the WAV (stem-core `MotionLayer`); `0` draws a new seed and prints it, so the run can be repeated |
| `simulation.lagrange.preset` | `"sun_jupiter"` | Named mass-ratio preset (overrides `mass_ratio`) |
| `simulation.lagrange.mass_ratio` | `0.000954` | μ = m₂/(m₁+m₂); set directly or via preset |
| `simulation.lagrange.perturbation` | `0.02` | Initial displacement from the Lagrange point (co-rotating units) |
| `simulation.lagrange.duration_periods` | `6` | Integration duration in orbital periods (l4/l5 modes) |
| `audio.limiter` | `{"enabled": true, "modes": ["l4"], "ceiling_dbfs": -1.0, "attack_ms": 5, "release_ms": 50}` | Look-ahead peak limiter in the final loudness normalisation, l4 mode only; `--audio.limiter.enabled=false` turns it off |

**Output files — l4 and l5 modes:**

| File | Description |
|------|-------------|
| `output/l4_audio.wav` | Sonified libration — pitch from angular velocity, pan from x-position |
| `output/l4.gif` | 32-frame animated trajectory in the co-rotating frame |
| `output/l4.png` | Full static trajectory with primaries and all 5 Lagrange points |
| `output/l4_trajectory.csv` | 600 rows × 9 columns: t, x, y, vx, vy, omega, r1, r2, dist_to_L4 |
| `output/l5_audio.wav` | Same for L5 mode |
| `output/l5.gif` | Animated L5 trajectory |
| `output/l5.png` | L5 static plot |
| `output/l5_trajectory.csv` | L5 trajectory data |

**Output files — l1 mode:**

| File | Description |
|------|-------------|
| `output/l1_audio.wav` | Sonified escape — wider pitch range (55–1760 Hz) for dramatic dynamics |
| `output/l1.gif` | Animated escape trajectory |
| `output/l1.png` | Full escape trajectory static plot |
| `output/l1_trajectory.csv` | 500 rows × 9 columns: t, x, y, vx, vy, omega, r1, r2, dist_to_L1 |

**Notes:**
- Sonification: pitch ∝ angular velocity ω = (xẏ−yẋ)/(x²+y²); pan ∝ x-position;
  volume ∝ 1/min(r₁,r₂)+0.01 (proximity to nearest primary). l4/l5: 110–880 Hz; l1: 55–1760 Hz.
- Four sanity checks run on every execution: Jacobi constant drift < 0.5%, L4/L5 equilateral
  geometry (r₁=r₂=1 to 10⁻⁵), bounded motion (max dist from L-point < 1.5 units) or escape
  confirmed (distance grew > 3×), no escape from barycentre (max dist < 2.5 units) or early stop.
- The `$mu` global is set in `main.wl` before any src/ functions are called; EOM helpers in
  `src/model.wl` use `$mu` via delayed evaluation.

---

## thermo

Sonifies classical statistical mechanics: the Maxwell-Boltzmann speed
distribution, particle ensembles under elastic collisions, thermal
relaxation, and the equipartition theorem. Purely classical — no quantum
statistics anywhere in this app.

**Run:**
```sh
wolframscript -file thermo/main.wl                                    # distribution (default), helium, 100K->1000K
wolframscript -file thermo/main.wl -- --simulation.mode=ensemble       # 20-particle chord, 300K
wolframscript -file thermo/main.wl -- --simulation.mode=cooling        # thermal relaxation, 1000K->50K
wolframscript -file thermo/main.wl -- --simulation.mode=equipartition  # monatomic vs. diatomic
wolframscript -file thermo/main.wl -- --simulation.thermo.preset=nitrogen
wolframscript -file thermo/main.wl -- --simulation.thermo.T_fixed=600
```

**Key config keys (`thermo/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"distribution"` | `"distribution"`, `"ensemble"`, `"cooling"`, or `"equipartition"` |
| `simulation.seed` | `1` | Random seed for the initial speeds and collision pairs (ensemble mode); `0` draws a new seed and prints it, so the run can be repeated |
| `simulation.thermo.preset` | `"helium"` | Named gas: `hydrogen`, `helium`, `nitrogen`, `oxygen`, `argon` |
| `simulation.thermo.mass_amu` | `4` | Fallback mass (amu) used only if `preset` is unrecognised |
| `simulation.thermo.T_start` / `T_end` | `100` / `1000` | Temperature sweep range, K (distribution, equipartition) |
| `simulation.thermo.T_hot` / `T_cold` | `1000` / `50` | Cooling curve endpoints, K (cooling) |
| `simulation.thermo.T_fixed` | `300` | Fixed temperature, K (ensemble) |
| `simulation.thermo.n_particles` | `20` | Ensemble size, max 50 (ensemble) |
| `simulation.thermo.n_steps` | `100` | Number of temperature steps (distribution, equipartition) |
| `simulation.thermo.n_timesteps` | `200` | Elastic-collision steps (ensemble) |
| `simulation.thermo.n_bins` | `64` | Spectral bins per frame (distribution, cooling, equipartition) |
| `simulation.thermo.frame_duration` | `0.1` | Seconds per frame/timestep (all modes) |
| `simulation.thermo.freq_min` / `freq_max` | `80` / `4000` | Audio frequency range, Hz (all modes) |
| `simulation.thermo.molecule` | `"diatomic"` | `"monatomic"` or `"diatomic"` (equipartition; drives mass via `RepresentativeGasForMoleculeType`, independent of `preset`) |

**Output files (mode-prefixed):**

| File | Description |
|------|-------------|
| `output/distribution_audio.wav` | Spoken intro + Maxwell-Boltzmann temperature sweep (additive synthesis) |
| `output/distribution.gif` | Animated MB curve, colour shifting blue→red as T rises |
| `output/distribution_data.csv` | Per-step: T, v_p, v_mean, v_rms |
| `output/ensemble_audio.wav` | Spoken intro + particle-ensemble chord |
| `output/ensemble.gif` | Animated speed histogram vs. the analytic MB curve |
| `output/ensemble_data.csv` | Per-(timestep, particle): speed, collided flag |
| `output/cooling_audio.wav` | Spoken intro + thermal relaxation sonification |
| `output/cooling.gif` | Two-panel: T(t) curve + current MB distribution |
| `output/cooling_data.csv` | Per-frame: time, T, amplitude scale, equilibrium flag |
| `output/equipartition_audio.wav` | Spoken intro + binaural translational/rotational comparison |
| `output/equipartition.gif` | Side-by-side monatomic vs. diatomic energy-partition pie charts |
| `output/equipartition_data.csv` | Per-step: T, translational/rotational/total energy, rotational fraction |

**Notes:**
- Additive synthesis, not stem-core's `SonifyTrajectory` pipeline: each frame
  synthesises many simultaneous sine partials (one per MB bin, or one per
  ensemble particle) so the frame's spectral envelope literally *is* the
  Maxwell-Boltzmann curve — a third sonification paradigm alongside
  trajectory-based and Hilbert-field-based (see root `AGENTS.md`).
- Two correctness checks run on every invocation (normalisation, characteristic
  speed ratios `v_mean/v_p = Sqrt[4/pi]` and `v_rms/v_p = Sqrt[3/2]`); `ensemble`
  and `equipartition` each add one more (equilibration within 10%, translational
  KE = (3/2)kT within 1%).
- `equipartition` mode's mass comes from `molecule`, not `preset`/`mass_amu` —
  those two drive `distribution`/`ensemble`/`cooling` only.
- See [`thermo/LISTENING_GUIDE.md`](../thermo/LISTENING_GUIDE.md) for the
  recommended five-step listening sequence.

---

## montecarlo

Sonifies the 2D ferromagnetic Ising model via Metropolis Monte Carlo — one of
the few exactly-solved phase transitions in statistical physics (Onsager
1944), critical temperature `T_c = 2J/k / ln(1+sqrt(2)) ≈ 2.269 J/k`.

**Run:**
```sh
wolframscript -file montecarlo/main.wl                                        # sweep (default), 32x32, T 4.0->0.5
wolframscript -file montecarlo/main.wl -- --simulation.mode=critical          # fixed at T_c
wolframscript -file montecarlo/main.wl -- --simulation.mode=quench            # instantaneous T_hot->T_cold
wolframscript -file montecarlo/main.wl -- --simulation.montecarlo.lattice_size=64
wolframscript -file montecarlo/main.wl -- --simulation.montecarlo.N_T_steps=100
wolframscript -file montecarlo/main.wl -- --simulation.montecarlo.T_fixed=3.0  # above T_c
wolframscript -file montecarlo/main.wl -- --simulation.montecarlo.T_fixed=1.5  # below T_c
```

**Key config keys (`montecarlo/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"sweep"` | `"sweep"`, `"critical"`, or `"quench"` |
| `simulation.seed` | `42` | Random seed for the initial spins and Metropolis moves (all modes) and the motion layer's roughness noise in the WAV (stem-core `MotionLayer`); `0` draws a new seed and prints it, so the run can be repeated |
| `simulation.montecarlo.lattice_size` | `32` | Grid side length (coerced to the nearest power of 2 for the Hilbert spatial layer) |
| `simulation.montecarlo.T_start` / `T_end` | `4.0` / `0.5` | Sweep endpoints (sweep) |
| `simulation.montecarlo.N_T_steps` | `50` | Number of temperature steps (sweep) |
| `simulation.montecarlo.n_equilibration` | `200` | Discarded sweeps per temperature step (sweep) |
| `simulation.montecarlo.n_measurement` | `100` | Recorded sweeps per temperature step (sweep) |
| `simulation.montecarlo.T_fixed` | `2.2692` | Fixed temperature (critical) |
| `simulation.montecarlo.T_hot` / `T_cold` | `4.0` / `0.5` | Quench endpoints (quench) |
| `simulation.montecarlo.n_sweeps` | `500` | Sweep count (critical; `main.wl` defaults quench's own count to 400) |
| `simulation.montecarlo.J` | `1.0` | Coupling constant |
| `simulation.montecarlo.pixel_duration` | `0.001` | Seconds per spin before run-length grouping (spatial layer) |
| `sonification.montecarlo.spatial_layer_gain` | `-12` | Spatial (Hilbert) layer level relative to the observable layer, dB |

**Output files (mode-prefixed):**

| File | Description |
|------|-------------|
| `output/sweep_audio.wav` | Spoken intro + two-layer temperature-sweep sonification |
| `output/sweep.gif` | Two-panel: spin grid + M(T) curve with a T_c marker |
| `output/sweep_data.csv` | Per-sweep: T, M, E_per_spin, \|dM\|, chi_estimate, articulated |
| `output/critical_audio.wav` | Spoken intro + fixed-T_c sonification |
| `output/critical.gif` | Spin grid at T_c, fractal-like domain structure |
| `output/critical_data.csv` | Per-sweep data at fixed T |
| `output/quench_audio.wav` | Spoken intro + quench sonification |
| `output/quench.gif` | Spin grid coarsening from noise to large domains |
| `output/quench_data.csv` | Per-sweep data during the quench |

**Notes:**
- Two simultaneous sonification layers, mixed together: global observables
  (|M|, energy, susceptibility) via stem-core's continuous
  `SpatialLayer`/`MotionLayer` carrier, plus a quieter Hilbert-curve spatial
  scan of the spin grid itself (run-length held notes, reusing `cellular/`'s
  note-holding technique) — the first app in the project to combine the
  trajectory-based and Hilbert-field-based paradigms in one output.
- Three correctness checks run on every invocation (Onsager T_c, energy
  bounds, detailed balance); `sweep` adds a fourth (magnetisation convergence,
  |M| > 0.8 below T=1.0).
- See [`montecarlo/LISTENING_GUIDE.md`](../montecarlo/LISTENING_GUIDE.md) for
  the recommended three-mode listening sequence.

---

## magnetic

Simulates and sonifies charged-particle motion under the Lorentz force,
`F = q(E + v x B)`, across four field configurations: cyclotron orbits, E×B
drift, magnetic mirror trapping, and a multi-particle cyclotron chord.

**Run:**
```sh
wolframscript -file magnetic/main.wl                                          # cyclotron (default)
wolframscript -file magnetic/main.wl -- --simulation.mode=drift               # E x B drift cycloid
wolframscript -file magnetic/main.wl -- --simulation.mode=mirror              # magnetic mirror
wolframscript -file magnetic/main.wl -- --simulation.mode=multi               # proton+alpha+electron chord
wolframscript -file magnetic/main.wl -- --simulation.magnetic.v_parallel=0.5  # helix orbit (cyclotron mode)
wolframscript -file magnetic/main.wl -- --simulation.magnetic.B_z=2.0         # stronger field
```

**Key config keys (`magnetic/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"cyclotron"` | `"cyclotron"`, `"drift"`, `"mirror"`, or `"multi"` |
| `simulation.magnetic.B_z` | `1.0` | Uniform field strength (cyclotron, drift, multi) |
| `simulation.magnetic.E_x` | `0.5` | Electric field strength (drift only) |
| `simulation.magnetic.B_0` | `1.0` | Minimum field strength at the mirror midplane |
| `simulation.magnetic.alpha` | `0.5` | Mirror field gradient (larger = stronger, shorter mirror) |
| `simulation.magnetic.charge_mass_ratio` | `1.0` | q/m for the single-particle modes |
| `simulation.magnetic.v_perp` | `1.0` | Initial speed perpendicular to B |
| `simulation.magnetic.v_parallel` | `0.0` | Initial speed along B (cyclotron helix / mirror pitch angle); `main.wl` substitutes `0.8` for mirror mode unless overridden on the CLI |
| `simulation.magnetic.n_periods` | `5` | Cyclotron periods to simulate (cyclotron, drift, multi) |
| `simulation.magnetic.mirror_duration` | `30.0` | Total integration time, mirror mode |
| `simulation.magnetic.base_freq_hz` | `110.0` | Hz mapped to `omega_c = 1` (app-wide audio scale, all four modes) |

Note: `v_perp` also defaults differently per mode in practice — `main.wl`
substitutes `1.5` for mirror mode unless the CLI overrides it — for the same
reason `v_parallel` does (mirror mode's own default pitch angle differs from
cyclotron/drift's pure-circular-orbit default).

**Output files (mode-prefixed):**

| File | Description |
|------|-------------|
| `output/cyclotron_audio.wav` | Steady tone at the cyclotron frequency, panning with the orbit |
| `output/cyclotron.gif` | 2D circle or 3D helix trajectory |
| `output/cyclotron_data.csv` | Time series: t, x, y, z, vx, vy, vz, speed, kinetic_energy |
| `output/drift_audio.wav` | Oscillating pitch, steadily drifting pan |
| `output/drift.gif` | 2D cycloid trajectory, coloured by speed |
| `output/drift_data.csv` | Drift trajectory time series |
| `output/mirror_audio.wav` | Rising/falling pitch, accent at each reflection |
| `output/mirror.gif` | 3D spiral trajectory with a field-strength gradient |
| `output/mirror_data.csv` | Mirror trajectory time series |
| `output/multi_audio.wav` | Three-particle cyclotron chord (proton/alpha/electron) |
| `output/multi.gif` | Three simultaneous orbits |
| `output/multi_data.csv` | Long format: one row per particle per timestep, with a `particle` label column |

**Notes:**
- Orbit integration via `NDSolve`, the same pattern used by `lagrange/` and
  `relativity/`'s `geodesic` mode. Mirror mode additionally includes the
  small radial field component required by `div B = 0` — a purely axial
  `Bz(z)` field cannot physically produce a mirroring force on its own.
- `multi` mode uses a closed-form solution rather than `NDSolve`: the
  electron's charge-to-mass ratio is 1836x the proton's, so resolving its
  gyration numerically over the same time window as the proton would need
  ~1836x finer steps for a physically trivial (exact) result.
- Four correctness checks run on every invocation: cyclotron period
  (cyclotron), E×B drift velocity (drift), mirror trapping (mirror), energy
  conservation (all modes — constant for cyclotron/mirror/multi, periodic
  return for drift since the electric field does instantaneous but not net
  work).
- See [`magnetic/LISTENING_GUIDE.md`](../magnetic/LISTENING_GUIDE.md) for the
  recommended listening sequence.

---

## hydrogen

Sonifies the quantum mechanics of the hydrogen atom: energy levels and the
Rydberg formula, wave functions/orbitals via Hilbert-curve traversal, and
electron cascade transitions respecting the electric-dipole selection rule.
The only atom whose Schrödinger equation is exactly solvable.

**Run:**
```sh
wolframscript -file hydrogen/main.wl                                          # orbitals, 2p (210)
wolframscript -file hydrogen/main.wl -- --simulation.hydrogen.orbital=100     # 1s
wolframscript -file hydrogen/main.wl -- --simulation.hydrogen.orbital=320     # 3d, m=0
wolframscript -file hydrogen/main.wl -- --simulation.hydrogen.orbital=321     # 3d, four-lobe clover
wolframscript -file hydrogen/main.wl -- --simulation.mode=spectrum            # emission spectrum
wolframscript -file hydrogen/main.wl -- --simulation.mode=transitions         # electron cascades
wolframscript -file hydrogen/main.wl -- --simulation.hydrogen.n_start=7
wolframscript -file hydrogen/main.wl -- --simulation.hydrogen.n_realizations=5
```

Orbital presets (`orbitals` mode, `--simulation.hydrogen.orbital`): `100`
(1s), `200` (2s), `210` (2p, m=0, default), `300` (3s), `320` (3d, m=0),
`321` (3d, m=±1 clover).

**Key config keys (`hydrogen/config.json`):**

| Key | Default | Description |
|-----|---------|--------------|
| `simulation.mode` | `"orbitals"` | `"orbitals"`, `"spectrum"`, or `"transitions"` |
| `simulation.seed` | `1` | Random seed for the decay paths (transitions mode); `0` draws a new seed and prints it, so the run can be repeated |
| `simulation.hydrogen.orbital` | `"210"` | Named orbital preset (orbitals mode) — see above |
| `simulation.hydrogen.grid_size` | `64` | Cross-section grid side length (rounded to nearest power of 2, capped at 256) |
| `simulation.hydrogen.n_max` | `8` | Highest n_upper included in the emission spectrum (spectrum mode) |
| `simulation.hydrogen.n_start` | `5` | Cascade starting principal quantum number (transitions mode) |
| `simulation.hydrogen.l_start` | `2` | Cascade starting angular momentum quantum number (clipped to ≤ n_start−1) |
| `simulation.hydrogen.n_realizations` | `20` | Independent cascades simulated (max 100) |
| `simulation.hydrogen.max_steps` | `50` | Safety cap on cascade length |
| `simulation.hydrogen.freq_min` | `100` | Audio frequency floor, Hz (all modes) |
| `simulation.hydrogen.freq_max` | `4000` | Audio frequency ceiling, Hz (all modes) |
| `simulation.hydrogen.chord_duration` | `3.0` | Spectrum chord duration, seconds (spectrum mode) |
| `simulation.hydrogen.note_duration` | `0.3` | Spectrum sweep per-line duration, seconds (spectrum mode) |

**Output files (mode-prefixed):**

| File | Description |
|------|--------------|
| `output/orbitals_audio.wav` | Hilbert-traversal sonification of \|psi_nlm\|^2 (log pitch and amplitude) |
| `output/orbitals.gif` / `.png` | Traversal sweep animation / static cross-section plot |
| `output/orbitals_data.csv` | Per-pixel table: Hilbert index, position, density, assigned frequency |
| `output/spectrum_audio.wav` | Full narrated file: intro, chord, sweep, outro |
| `output/spectrum_chord.wav` / `spectrum_sweep.wav` | Raw chord / UV→IR sweep, no narration |
| `output/spectrum.gif` / `spectrum_data.csv` | Growing stem-plot animation with sweeping cursor / per-line data |
| `output/transitions_audio.wav` | Spoken intro + stereo cascade sonification (pan = l of emitting state) |
| `output/transitions.gif` | Grotrian (energy-level) diagram animation |
| `output/transitions_data.csv` | Per-transition table: n/l upper and lower, series, wavelength, Einstein A |

**Notes:**
- Energy levels: E_n = -13.6057/n^2 eV (infinite-nuclear-mass Rydberg
  constant). The Balmer series (n_lower=2) is the visible-light emission,
  discovered empirically in 1885.
- Selection rules: electric-dipole transitions require \|Delta l\| = 1;
  `transitions` mode's cascade simulator excludes 2s as a landing state (it
  is metastable under Delta l=±1, matching real hydrogen).
- Four correctness checks: energy levels vs -13.6057/n^2 (all modes),
  Rydberg check (H-alpha = 656.279 nm within 0.1%, all modes), wave-function
  normalisation (orbitals mode), selection rule \|Delta l\|=1 (transitions
  mode).
- See [`hydrogen/LISTENING_GUIDE.md`](../hydrogen/LISTENING_GUIDE.md) for the
  recommended listening sequence.

---

## bayes

Sonifies Bayesian inference: probability distributions narrowing as evidence
accumulates. Three conjugate-update scenarios, all exact (no numerical
integration needed for the posteriors themselves): Beta-Binomial coin bias,
Normal-Normal Gaussian mean, and a Bayes-factor model comparison.

**Run:**
```sh
wolframscript -file bayes/main.wl                                           # coin, theta_true=0.7, 100 flips
wolframscript -file bayes/main.wl -- --simulation.mode=gaussian             # Gaussian mean estimation
wolframscript -file bayes/main.wl -- --simulation.mode=model                # Bayes factor comparison
wolframscript -file bayes/main.wl -- --simulation.bayes.theta_true=0.5      # fair coin, slow convergence
wolframscript -file bayes/main.wl -- --simulation.bayes.theta_true=0.9      # strongly biased coin
wolframscript -file bayes/main.wl -- --simulation.bayes.n_flips=200
wolframscript -file bayes/main.wl -- --simulation.seed=123
wolframscript -file bayes/main.wl -- --simulation.bayes.mu_true=0.5
```

**Key config keys (`bayes/config.json`):**

| Key | Default | Description |
|-----|---------|--------------|
| `simulation.mode` | `"coin"` | `"coin"`, `"gaussian"`, or `"model"` |
| `simulation.seed` | `42` | Random seed for the generated data (all modes); `0` draws a new seed and prints it, so the run can be repeated |
| `simulation.bayes.theta_true` | `0.7` | True coin bias (coin/model modes) |
| `simulation.bayes.theta_alt` | `0.7` | H2's hypothesised bias (model mode) |
| `simulation.bayes.mu_true` | `2.5` | True Gaussian mean (gaussian mode) |
| `simulation.bayes.mu_0` | `0.0` | Prior mean (gaussian mode) |
| `simulation.bayes.sigma_0` | `2.0` | Prior standard deviation (gaussian mode) |
| `simulation.bayes.sigma` | `1.0` | Observation noise standard deviation (gaussian mode) |
| `simulation.bayes.n_flips` | `100` | Number of coin flips (coin/model modes) |
| `simulation.bayes.n_obs` | `80` | Number of observations (gaussian mode) |
| `simulation.bayes.frame_duration` | `0.15` | Seconds per spectral frame or per-flip step |
| `simulation.bayes.freq_min` | `100` | Lowest frequency in the spectral/pitch mapping, Hz |
| `simulation.bayes.freq_max` | `4000` | Highest frequency in the spectral/pitch mapping, Hz |
| `simulation.bayes.n_bins` | `128` | Frequency bins in the spectral posterior (coin/gaussian) |
| `sonification.bayes.summary_layer_gain` | `-12` | dB gain of the pentatonic summary layer relative to the spectral layer |

**Output files (mode-prefixed):**

| File | Description |
|------|--------------|
| `output/coin_audio.wav` | Spoken intro + Beta posterior spectral narrowing + pentatonic summary layer |
| `output/coin.gif` | Beta posterior density narrowing toward theta_true |
| `output/coin_data.csv` | Per-flip: flip, outcome, alpha, beta, posterior mean/variance/mode |
| `output/gaussian_audio.wav` | Spoken intro + Gaussian posterior narrowing and shifting |
| `output/gaussian.gif` | Gaussian posterior shifting toward mu_true with 95% credible interval shaded |
| `output/gaussian_data.csv` | Per-observation: x_obs, posterior mean/variance, credible interval bounds |
| `output/model_audio.wav` | Spoken intro + Bayes-factor stereo-pan sonification |
| `output/model.gif` | Bayes factor meter with revealed flip sequence |
| `output/model_data.csv` | Per-flip: outcome, log_bayes_factor, pan, pitch, evidence level |

**Notes:**
- Coin/Gaussian posteriors are sonified as a spectral envelope (additive
  synthesis) — the same technique `thermo/`'s Maxwell-Boltzmann distribution
  mode uses, but driven by accumulating data rather than temperature.
- Model mode's stereo pan tracks log10(Bayes factor); accent tones mark
  \|log10 K\| crossing 1 (K=10) and 2 (K=100).
- Four correctness checks: Beta posterior mean/mode (h=7,t=3), Gaussian
  posterior mean/variance, Bayes factor value and sign, and a 5-realisation
  convergence check.
- See [`bayes/LISTENING_GUIDE.md`](../bayes/LISTENING_GUIDE.md) for the
  recommended listening sequence.

---

## scattering

Simulates and sonifies Rutherford alpha-particle scattering — the
1909-1911 Geiger-Marsden experiment that discovered the atomic nucleus.
Three modes: a single hyperbolic trajectory, a realistic beam distribution,
and a binaural Thomson-vs-Rutherford historical comparison.

**Run:**
```sh
wolframscript -file scattering/main.wl                                            # scatter, b=1.0 (90 deg)
wolframscript -file scattering/main.wl -- --simulation.scattering.preset=glancing
wolframscript -file scattering/main.wl -- --simulation.scattering.preset=headon
wolframscript -file scattering/main.wl -- --simulation.scattering.preset=backscatter
wolframscript -file scattering/main.wl -- --simulation.scattering.b=2.0
wolframscript -file scattering/main.wl -- --simulation.mode=distribution          # beam of 200 particles
wolframscript -file scattering/main.wl -- --simulation.mode=discovery             # Thomson vs Rutherford
wolframscript -file scattering/main.wl -- --simulation.scattering.n_particles=500
wolframscript -file scattering/main.wl -- --simulation.scattering.b_max=12.0
```

Presets (`--simulation.scattering.preset`, scatter mode): `glancing`
(b=5.0), `moderate` (b=1.0, the default `b` value, not set via `preset`),
`headon` (b=0.1), `backscatter` (b=0.0).

**Key config keys (`scattering/config.json`):**

| Key | Default | Description |
|-----|---------|--------------|
| `simulation.mode` | `"scatter"` | `"scatter"`, `"distribution"`, or `"discovery"` |
| `simulation.seed` | `42` | Random seed for the impact parameters and Thomson angles (distribution, discovery; both channels of discovery use it) and the motion layer's roughness noise in the WAV (stem-core `MotionLayer`); `0` draws a new seed and prints it, so the run can be repeated |
| `simulation.scattering.b` | `1.0` | Impact parameter, scaled units (scatter mode) |
| `simulation.scattering.preset` | `""` | Named preset overriding `b` — see above (scatter mode) |
| `simulation.scattering.r_initial` | `20.0` | Starting distance, scaled units (scatter mode) |
| `simulation.scattering.n_points` | `500` | Trajectory sample resolution (scatter mode) |
| `simulation.scattering.n_particles` | `200` | Beam size (distribution mode) |
| `simulation.scattering.b_max` | `8.0` | Maximum impact parameter (distribution/discovery modes) |
| `simulation.scattering.note_duration` | `0.08` | Seconds per particle note (distribution mode) |
| `simulation.scattering.n_seconds` | `8.0` | Total playback duration (discovery mode) |

**Output files (mode-prefixed):**

| File | Description |
|------|--------------|
| `output/scatter_audio.wav` | Approach/periapsis/departure: pitch follows 1/r, loudness the repelling force 1/r² (both highest at closest approach, marked by a click) |
| `output/scatter.gif` | 2D hyperbolic trajectory around the nucleus |
| `output/scatter_data.csv` | Time series: position, speed, phi, pitch/pan/volume (volume from the force) |
| `output/distribution_audio.wav` | Dense small-angle event stream with rare backscatter accents |
| `output/distribution.gif` | Impact parameter vs. scattering angle scatter plot + histogram |
| `output/distribution_data.csv` | One row per particle: b, theta, cross-section weight, pitch/pan/volume |
| `output/discovery_audio.wav` | Binaural: Thomson (left) vs Rutherford (right) |
| `output/discovery.gif` | Side-by-side growing angle histograms |
| `output/discovery_data.csv` | One row per particle: b, Thomson angle, Rutherford angle |

**Notes:**
- Scaled units: the head-on (b=0) distance of closest approach and the
  asymptotic speed are both set to 1, giving the exact closed form
  theta = 2*ArcCot[b] and cross-section dSigma/dOmega = 1/sin^4(theta/2).
- Four correctness checks: Rutherford formula (b=1 → theta=90°, all
  modes), angular momentum conservation (scatter), energy conservation
  (scatter), cross-section check against the analytic 1/b_max^2 backscatter
  fraction (distribution).
- See [`scattering/LISTENING_GUIDE.md`](../scattering/LISTENING_GUIDE.md) for
  the recommended listening sequence.

---

## resonance

Sonifies orbital resonance across the solar system: the Galilean moons'
exact 4:2:1 Laplace resonance, the Kirkwood gaps Jupiter clears in the
asteroid belt, and the Cassini Division Mimas clears in Saturn's rings.

**Run:**
```sh
wolframscript -file resonance/main.wl                                          # galilean, 8 Ganymede periods
wolframscript -file resonance/main.wl -- --simulation.mode=kirkwood            # asteroid belt gaps
wolframscript -file resonance/main.wl -- --simulation.mode=saturn              # Saturn ring structure
wolframscript -file resonance/main.wl -- --simulation.resonance.n_periods=4    # shorter galilean
wolframscript -file resonance/main.wl -- --simulation.resonance.n_periods=16   # longer galilean
wolframscript -file resonance/main.wl -- --simulation.resonance.gap_width_AU=0.02
```

**Key config keys (`resonance/config.json`):**

| Key | Default | Description |
|-----|---------|--------------|
| `simulation.mode` | `"galilean"` | `"galilean"`, `"kirkwood"`, or `"saturn"` |
| `simulation.resonance.n_periods` | `8` | Ganymede periods simulated (galilean mode) |
| `simulation.resonance.n_steps` | `200` | Sample/bin resolution (all modes; saturn defaults internally to 300 if unset) |
| `simulation.resonance.a_min_AU` / `a_max_AU` | `2.0` / `3.5` | Asteroid belt inner/outer edge (kirkwood mode) |
| `simulation.resonance.gap_width_AU` | `0.05` | Kirkwood gap width (kirkwood mode) |
| `simulation.resonance.r_min_km` / `r_max_km` | `74000` / `137000` | Ring inner/outer edge (saturn mode) |
| `simulation.resonance.freq_min` / `freq_max` | `150` / `3000` | Sweep/chord frequency range, Hz (kirkwood/saturn modes) |
| `simulation.resonance.duration_per_step` | `0.05` | Seconds per sweep step (kirkwood/saturn modes) |
| `simulation.resonance.chord_duration` | `4.0` | Seconds for the simultaneous chord (kirkwood/saturn modes) |
| `sonification.resonance.trajectory_layer_gain` | `-12` | dB gain of the continuous drone layer (galilean mode) |

**Output files (mode-prefixed):**

| File | Description |
|------|--------------|
| `output/galilean_audio.wav` | Rhythmic canon (event layer, C3/C4/C5) + 4:2:1 drone (trajectory layer) |
| `output/galilean.gif` | Top-down orbital animation, Io/Europa/Ganymede with fading trails |
| `output/galilean_data.csv` | Time series: angles, positions, orbit-completion event flags |
| `output/kirkwood_audio.wav` | Chord, then sweep with Kirkwood gaps audible as silences |
| `output/kirkwood.gif` | Animated sweep across the asteroid belt density curve |
| `output/kirkwood_data.csv` | One row per sample: semi-major axis, density, pitch, amplitude |
| `output/saturn_audio.wav` | Chord, then sweep with the Cassini Division audible as a gap |
| `output/saturn.gif` | Animated sweep across Saturn's ring density, false-coloured by region |
| `output/saturn_data.csv` | One row per sample: orbital radius, ring region, density, pitch |

**Notes:**
- Resonance radii use Kepler's third law, a = a_Jupiter*(q/p)^(2/3), applied
  uniformly to both the Kirkwood gaps and the Cassini Division.
- Four correctness checks: period ratio (galilean, Io:Europa:Ganymede =
  4:2:1 within 0.01 orbits), Kepler's third law (kirkwood, all five gap radii
  within 0.5% of reference), Cassini Division location (saturn, idealised
  2-body prediction within 1000 km of the real observed value — the
  point-mass formula cannot reach the originally-specified 100 km tolerance,
  see `resonance/AGENTS.md`), musical interval (galilean, C3:C4:C5 = 1:2:4
  within 0.01%).
- Two sonification paradigms in one app: `galilean` mode is event-based
  (canon + drone, `SonifyTrajectory`-style); `kirkwood`/`saturn` modes are
  spectral-synthesis-based (chord + sweep, matching `thermo/`'s technique) —
  the first app in the project to use both approaches in different modes.
- See [`resonance/LISTENING_GUIDE.md`](../resonance/LISTENING_GUIDE.md) for
  the recommended listening sequence.

---

## fluid

Simulates and sonifies vortex shedding behind a bluff body — the Kármán
vortex street — making the Strouhal frequency directly audible. Three
modes: a fixed-Reynolds-number vortex street, a Reynolds-number sweep from
onset through transition, and a flag-flutter aeroelastic oscillator.

**Run:**
```sh
wolframscript -file fluid/main.wl                                               # karman, Re=150
wolframscript -file fluid/main.wl -- --simulation.mode=strouhal                 # Re sweep 20->300
wolframscript -file fluid/main.wl -- --simulation.mode=flag                     # flag flutter
wolframscript -file fluid/main.wl -- --simulation.fluid.Re=80                   # lower Re, cleaner tone
wolframscript -file fluid/main.wl -- --simulation.fluid.Re=250                  # higher Re, noisier
wolframscript -file fluid/main.wl -- --simulation.fluid.audio_freq_target=440
wolframscript -file fluid/main.wl -- --simulation.fluid.flag_length=10.0
wolframscript -file fluid/main.wl -- --simulation.fluid.duration=80
```

**Key config keys (`fluid/config.json`):**

| Key | Default | Description |
|-----|---------|--------------|
| `simulation.mode` | `"karman"` | `"karman"`, `"strouhal"`, or `"flag"` |
| `simulation.seed` | `1` | Random seed for the wake jitter above the turbulent transition (strouhal mode); each Re draws from its own stream, and seed 1 gives the jitter of v1.7; `0` draws a new seed and prints it, so the run can be repeated |
| `simulation.fluid.Re` | `150` | Reynolds number (karman mode) |
| `simulation.fluid.U` | `1.0` | Freestream velocity |
| `simulation.fluid.D` | `1.0` | Cylinder diameter |
| `simulation.fluid.duration` | `40` | Simulation duration, convective time units (karman/strouhal; `main.wl` substitutes `30` for flag mode unless overridden) |
| `simulation.fluid.n_vortices_max` | `200` | Max vortices retained in the domain (karman mode) |
| `simulation.fluid.Re_start` / `Re_end` | `20` / `300` | Strouhal sweep range |
| `simulation.fluid.Re_steps` | `50` | Number of sweep steps |
| `simulation.fluid.duration_per_Re` | `10` | Simulation time per sweep step |
| `simulation.fluid.audio_freq_target` | `220` | Reference pitch, Hz, at the canonical configuration |
| `simulation.fluid.flag_length` | `5.0` | Flag length (flag mode) |
| `simulation.fluid.flag_stiffness` | `0.1` | Dimensionless flag stiffness (flag mode) |

**Output files (mode-prefixed):**

| File | Description |
|------|--------------|
| `output/karman_audio.wav` | Strouhal tone + melodic modulation + alternating shed-event clicks |
| `output/karman.gif` | Vortex street animation, centroid drifting downstream |
| `output/karman_data.csv` | Time series: lift proxy, vortex centroid, positive/negative vortex counts |
| `output/strouhal_audio.wav` | Silence -> onset tone -> broadening tone as Re sweeps |
| `output/strouhal.gif` | Live flow snapshot alongside a building St-vs-Re curve |
| `output/strouhal_data.csv` | Per Re-step: Re, shedding flag, predicted/measured f_shed and St |
| `output/flag_audio.wav` | Flutter tone panning left-right with each flap |
| `output/flag.gif` | Flag tip animation |
| `output/flag_data.csv` | Time series: tip displacement, velocity, pitch/pan/volume |

**Notes:**
- Vortex particle method: the wake is a growing list of discrete point
  vortices shed alternately top/bottom at the Strouhal frequency, advected
  by freestream + mutual Biot-Savart induction — an educational
  approximation, not a Navier-Stokes solver (see `fluid/AGENTS.md` for the
  full list of simplifications).
- Four correctness checks: Strouhal/shedding frequency (FFT peak vs
  St*U/D within 10%), onset Reynolds number (40-60 range), Strouhal number
  range (St in [0.18,0.22] for Re in [250,2000]), flag flutter frequency
  (dedicated 12-period check vs 0.15*U/flagLength within 20%).
- See [`fluid/LISTENING_GUIDE.md`](../fluid/LISTENING_GUIDE.md) for the
  recommended listening sequence.

---

## blackbody

Sonifies Planck black body radiation: a photon-frequency spectrum sweep,
a temperature sweep (Wien's displacement law + Stefan-Boltzmann law),
and a tour of six named stars/remnants.

**Run:**
```sh
wolframscript -file blackbody/main.wl                                          # spectrum (default), solar temperature
wolframscript -file blackbody/main.wl -- --simulation.mode=temperature         # 2500K-40000K sweep
wolframscript -file blackbody/main.wl -- --simulation.mode=star --simulation.blackbody.preset=rigel
wolframscript -file blackbody/main.wl -- --simulation.blackbody.temperature=3200
```

**Key config keys (`blackbody/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"spectrum"` | `"spectrum"`, `"temperature"`, or `"star"` |
| `simulation.blackbody.temperature` | `5778` | Fixed temperature, K (spectrum mode) |
| `simulation.blackbody.temp_min` / `temp_max` | `2500` / `40000` | Temperature sweep range, K (temperature mode) |
| `simulation.blackbody.n_steps` | `100` | Temperature steps (temperature mode) |
| `simulation.blackbody.preset` | `"sun"` | Named star (star mode): `red_dwarf`, `betelgeuse`, `sun`, `sirius_a`, `rigel`, `white_dwarf`, or `all` for the full tour |
| `simulation.blackbody.freq_min` / `freq_max` | `1e6` / `1e19` | Physical frequency domain, Hz (all modes) |
| `simulation.blackbody.n_bins` | `64` | Spectral bins (all modes) |
| `simulation.blackbody.audio_freq_min` / `audio_freq_max` | `100` / `4000` | Audio pitch range, Hz (all modes) |
| `simulation.blackbody.chord_duration` | `4.0` | Chord duration, seconds (spectrum, star single preset) |
| `simulation.blackbody.note_duration` | `0.08` | Sweep note length, seconds (spectrum, star single preset) |
| `simulation.blackbody.frame_duration` | `0.12` | Seconds per temperature step (temperature mode) |
| `simulation.blackbody.tour_segment_duration` | `2.5` | Seconds per star (star mode, `preset=all`) |

**Output files:**

| File | Description |
|------|-------------|
| `output/spectrum_audio.wav` | Chord + radio-to-X-ray sweep |
| `output/spectrum.gif` / `.png` | Animated sweep marker / static curve, visible band shaded |
| `output/spectrum_data.csv` | Per-bin: frequency, wavelength, relative radiance, audio frequency |
| `output/temperature_audio.wav` | Per-step frames, Wien's-law peak marker, Stefan-Boltzmann loudness |
| `output/temperature.gif` / `.png` | Animated curve shifting/broadening / composite of representative curves |
| `output/temperature_data.csv` | Per-step: temperature, peak frequency/wavelength, loudness scale |
| `output/star_audio.wav` | Single-preset chord+sweep, or full spoken tour (`preset=all`) |
| `output/star.gif` / `.png` | Single-preset animation/plot, or all-preset tour/composite |
| `output/star_data.csv` | Single-preset bin table, or per-preset long-format table |

**Notes:**
- Spectrum mode's spectral envelope reuses `thermo/`'s additive-synthesis
  technique; the chord-then-sweep structure matches `hydrogen/spectrum`.
- Four correctness checks run on every invocation: the Rayleigh-Jeans
  low-frequency limit, the Wien high-frequency limit, Wien's displacement
  law (numerically located peak vs. `b`), and the Stefan-Boltzmann `T^4`
  law (numerically integrated).
- See [`blackbody/LISTENING_GUIDE.md`](../blackbody/LISTENING_GUIDE.md) for
  the recommended four-step listening sequence.

---

## compton

Sonifies Compton scattering: a single collision event, a continuous
angle-sweep glissando, an incident-energy sweep across the electron rest
energy, and a binaural Thomson-vs-Compton historical comparison.

**Run:**
```sh
wolframscript -file compton/main.wl                                       # scatter (default), 71pm at 90 degrees
wolframscript -file compton/main.wl -- --simulation.mode=sweep            # continuous angle glissando
wolframscript -file compton/main.wl -- --simulation.mode=energy           # 1 keV - 5 MeV incident-energy sweep
wolframscript -file compton/main.wl -- --simulation.mode=discovery        # Thomson vs Compton, binaural
wolframscript -file compton/main.wl -- --simulation.compton.angle_deg=180
```

**Key config keys (`compton/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"scatter"` | `"scatter"`, `"sweep"`, `"energy"`, or `"discovery"` |
| `simulation.compton.wavelength_pm` | `71.0` | Incident photon wavelength, pm (scatter, sweep, discovery) |
| `simulation.compton.angle_deg` | `90` | Scattering angle, degrees (scatter, energy) |
| `simulation.compton.angle_min` / `angle_max` | `0` / `180` | Angle sweep range, degrees (sweep, discovery) |
| `simulation.compton.energy_min_kev` / `energy_max_kev` | `1` / `5000` | Incident-energy sweep range, keV (energy mode; also the shared pitch-mapping domain for all modes) |
| `simulation.compton.n_steps` | `100` | Sweep resolution (sweep, energy, discovery) |
| `simulation.compton.audio_freq_min` / `audio_freq_max` | `200` / `3000` | Audio pitch range, Hz (all modes) |
| `simulation.compton.frame_duration` | `0.1` | Seconds per dyad frame (energy mode) |
| `simulation.compton.sweep_duration` | `6.0` | Sweep duration, seconds (sweep mode) |
| `simulation.compton.discovery_duration` | `8.0` | Duration, seconds (discovery mode) |

**Output files:**

| File | Description |
|------|-------------|
| `output/scatter_audio.wav` | Narrated incoming/collision/outgoing/recoil sequence |
| `output/scatter.gif` / `.png` | Animated / static collision diagram |
| `output/scatter_data.csv` | Incident/scattered wavelength & energy, angle, recoil energy |
| `output/sweep_audio.wav` | Continuous angle-sweep glissando |
| `output/sweep.gif` / `.png` | Animated / static `Delta_lambda` vs. angle curve |
| `output/sweep_data.csv` | Per-step: angle, `Delta_lambda`, outgoing energy, pan |
| `output/energy_audio.wav` | Incident-energy sweep, dyad chords, 511 keV accent |
| `output/energy.gif` / `.png` | Animated / static fractional-energy-loss curve |
| `output/energy_data.csv` | Per-step: incident/outgoing energy, fractional shift |
| `output/discovery_audio.wav` | Binaural Thomson (left) vs Compton (right) |
| `output/discovery.png` | Overlaid classical-flat and Compton-curved predictions |
| `output/discovery_data.csv` | Per-step: angle, Thomson wavelength, Compton wavelength |

**Notes:**
- Sweep mode's continuous glissando reuses `relativity/`'s chirp
  phase-accumulation technique; discovery mode reuses
  `scattering/discovery`'s binaural classical-vs-quantum structure.
- Four correctness checks run on every invocation: the forward-scattering
  limit, the backscatter limit, the Thomson (low-energy) limit, and
  energy-momentum conservation (two independent computations).
- See [`compton/LISTENING_GUIDE.md`](../compton/LISTENING_GUIDE.md) for
  the recommended five-step listening sequence.

---

## quantum_tunnelling

Sonifies quantum tunnelling: a single barrier-crossing event, a
barrier-width sweep, and an incident-energy sweep across the barrier
height into the perfect-transmission resonance regime.

**Run:**
```sh
wolframscript -file quantum_tunnelling/main.wl                                              # barrier (default)
wolframscript -file quantum_tunnelling/main.wl -- --simulation.quantum_tunnelling.preset=stm
wolframscript -file quantum_tunnelling/main.wl -- --simulation.quantum_tunnelling.preset=alpha_decay
wolframscript -file quantum_tunnelling/main.wl -- --simulation.mode=sweep                   # barrier-width sweep
wolframscript -file quantum_tunnelling/main.wl -- --simulation.mode=energy                  # energy sweep across V0
```

**Key config keys (`quantum_tunnelling/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"barrier"` | `"barrier"`, `"sweep"`, or `"energy"` |
| `simulation.quantum_tunnelling.preset` | `"default"` | Named preset (barrier mode): `default`, `stm`, `alpha_decay`, or `manual` |
| `simulation.quantum_tunnelling.energy_ev` | `1.0` | Particle energy, eV (barrier `preset=manual`; sweep/energy's fixed companion value) |
| `simulation.quantum_tunnelling.barrier_height_ev` | `2.0` | Barrier height V0, eV (barrier `preset=manual`, sweep, energy) |
| `simulation.quantum_tunnelling.barrier_width_nm` | `0.5` | Barrier width L, nm (barrier `preset=manual`, energy) |
| `simulation.quantum_tunnelling.mass_ev` | `510998.95` | Particle rest mass, eV (barrier `preset=manual`, sweep, energy; default is the electron) |
| `simulation.quantum_tunnelling.width_min_nm` / `width_max_nm` | `0.1` / `3.0` | Barrier-width sweep range, nm (sweep mode) |
| `simulation.quantum_tunnelling.energy_min_ev` / `energy_max_ev` | `0.1` / `6.0` | Incident-energy sweep range, eV (energy mode) |
| `simulation.quantum_tunnelling.n_steps` | `100` | Sweep resolution (sweep, energy) |
| `simulation.quantum_tunnelling.audio_freq_min` / `audio_freq_max` | `150` / `2500` | Audio pitch range, Hz (all modes) |
| `simulation.quantum_tunnelling.sweep_duration` | `6.0` | Sweep duration, seconds (sweep mode) |
| `simulation.quantum_tunnelling.energy_duration` | `8.0` | Duration, seconds (energy mode) |

**Output files:**

| File | Description |
|------|-------------|
| `output/barrier_audio.wav` | Narrated single-event sequence (reflected + transmitted, simultaneous) |
| `output/barrier.gif` / `.png` | Animated / static incoming/barrier/reflected/transmitted diagram |
| `output/barrier_data.csv` | Preset, E, V0, L, mass, T, R, regime |
| `output/sweep_audio.wav` | Continuous barrier-width-sweep fade |
| `output/sweep.gif` / `.png` | Animated / static `T` vs. width curve (log-y) |
| `output/sweep_data.csv` | Per-step: width, T, R |
| `output/energy_audio.wav` | Continuous energy sweep, `E=V0` accent, resonance wobble |
| `output/energy.gif` / `.png` | Animated / static `T` vs. energy curve spanning both regimes |
| `output/energy_data.csv` | Per-step: energy, T, R, regime |

**Notes:**
- Barrier mode reuses `compton/scatter`'s discrete narrated-event idiom;
  sweep mode's log-compressed loudness reuses `blackbody/temperature`'s
  technique for the same reason (an exponentially collapsing quantity).
- Four correctness checks run on every invocation: the `L->0` limit, the
  deep-tunnelling asymptotic, the resonance condition (`T=1` at
  `k*L=Pi`), and probability conservation (`T+R=1`).
- See [`quantum_tunnelling/LISTENING_GUIDE.md`](../quantum_tunnelling/LISTENING_GUIDE.md)
  for the recommended four-step listening sequence.

---

## clt

Sonifies the Central Limit Theorem: a sample-mean sweep for one source
distribution, a standardized binaural comparison of two sources, and the
sum of N fair dice.

**Run:**
```sh
wolframscript -file clt/main.wl                                        # sweep (default), uniform source
wolframscript -file clt/main.wl -- --simulation.mode=compare           # binaural: uniform vs exponential
wolframscript -file clt/main.wl -- --simulation.mode=dice              # sum of N fair dice
wolframscript -file clt/main.wl -- --simulation.clt.source=bernoulli
```

**Key config keys (`clt/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"sweep"` | `"sweep"`, `"compare"`, or `"dice"` |
| `simulation.seed` | `42` | Random seed for the samples (all modes; step N draws with seed + N, the right-hand source of compare with seed + 10000 + N); `0` draws a new seed and prints it, so the run can be repeated |
| `simulation.clt.source` | `"uniform"` | Source distribution (sweep mode): `"uniform"`, `"exponential"`, or `"bernoulli"` |
| `simulation.clt.bernoulli_p` | `0.5` | Coin bias (sweep/compare, `bernoulli` source only) |
| `simulation.clt.source_left` / `source_right` | `"uniform"` / `"exponential"` | Left/right channel sources (compare mode) |
| `simulation.clt.n_max` | `30` (sweep/compare; dice mode uses its own inline default of `10`) | Highest N swept — not declared in config.json |
| `simulation.clt.n_samples` | `5000` | Monte Carlo samples per N (all modes) |
| `simulation.clt.n_bins` | `48` | Spectral envelope resolution (all modes) |
| `simulation.clt.audio_freq_min` / `audio_freq_max` | `100` / `4000` | Audio pitch range, Hz (all modes) |
| `simulation.clt.frame_duration` | `0.2` | Seconds per N step (all modes) |

**Output files:**

| File | Description |
|------|-------------|
| `output/sweep_audio.wav` | Narrowing-and-smoothing spectral sweep, N=1..n_max |
| `output/sweep.gif` / `.png` | Animated sample-mean histogram / small-multiple snapshots |
| `output/sweep_data.csv` | N, empirical mean, empirical variance, per-bin density |
| `output/compare_audio.wav` | Binaural standardized-shape convergence |
| `output/compare.gif` / `.png` | Animated overlaid standardized densities / static overlay at n_max |
| `output/compare_data.csv` | N, both channels' empirical standardized moments |
| `output/dice_audio.wav` | Flat-to-bell-shaped dice-sum sweep |
| `output/dice.gif` / `.png` | Animated dice-sum bar chart / small-multiple snapshots |
| `output/dice_data.csv` | N, sum value, empirical probability, exact probability (N=1,2) |

**Notes:**
- Sweep/compare's additive spectral synthesis reuses `thermo/`'s
  Maxwell-Boltzmann-sweep and `bayes/`'s posterior-narrowing technique.
- Every density is built via Monte Carlo; exact closed forms (Irwin-Hall,
  dice combinatorics) are used only as independent references for the
  correctness checks, never as the sonification path.
- Four correctness checks run on every invocation: variance scaling
  (`sigma^2/N`), the Irwin-Hall exact density, dice-sum exact
  combinatorics, and kurtosis-decay rate.
- See [`clt/LISTENING_GUIDE.md`](../clt/LISTENING_GUIDE.md) for the
  recommended four-step listening sequence.

---

## henon

Sonifies the Hénon map — a 2D invertible chaotic attractor built as a
simplified Poincaré section of the Lorenz attractor. Three modes: the
canonical strange attractor, a period-doubling parameter sweep, and an
exact-inverse-map demonstration.

**Run:**
```sh
wolframscript -file henon/main.wl                               # attractor (default), a=1.4, b=0.3
wolframscript -file henon/main.wl -- --simulation.mode=sweep    # period-doubling route to chaos, a 0.2->1.4
wolframscript -file henon/main.wl -- --simulation.mode=reverse  # forward / reversed / exact-inverse demo
wolframscript -file henon/main.wl -- --simulation.henon.a=1.2
```

**Key config keys (`henon/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"attractor"` | `"attractor"`, `"sweep"`, or `"reverse"` |
| `simulation.seed` | `1` | Random seed for the motion layer's roughness noise in the WAV (stem-core `MotionLayer`); the sanity checks' test points keep their own fixed seeds; `0` draws a new seed and prints it, so the run can be repeated |
| `simulation.henon.a` / `b` | `1.4` / `0.3` | Map parameters (attractor, reverse; `b` also fixed for sweep) |
| `simulation.henon.x0` / `y0` | `0.1` / `0.1` | Initial condition before the transient (all modes) |
| `simulation.henon.n_transient` | `500` | Discarded transient iterations (all modes) |
| `simulation.henon.n_points` | `2000` | Recorded attractor points (attractor mode) |
| `simulation.henon.a_min` / `a_max` | `0.2` / `1.4` | Parameter sweep range (sweep mode) |
| `simulation.henon.a_steps` | `250` | Sweep resolution (sweep mode) |
| `simulation.henon.n_attractor` | `40` | Settled points recorded per sweep step (sweep mode) |
| `simulation.henon.n_forward` | `40` | Forward segment length (reverse mode) |
| `simulation.henon.reverse_steps` | `10` | Exact-inverse demonstration length (reverse mode) |
| `simulation.henon.note_duration` | `0.08` | Seconds per note (sweep, reverse) |
| `sonification.events.max_events` | `24` | Apex clicks marked in attractor mode, spread over the 10 s (732 detected); `0` marks all; see "Event markers" above |

**Output files:**

| File | Description |
|------|-------------|
| `output/attractor_audio.wav` | Narrated continuous-trajectory sonification |
| `output/attractor.gif` / `.png` | Growing point-cloud animation / full static attractor |
| `output/attractor_data.csv` | Per-iterate: n, x, y, pitch, pan, volume |
| `output/sweep_audio.wav` | Discrete-note sweep with 3 landmark events |
| `output/sweep.gif` / `.png` | Animated / static bifurcation diagram |
| `output/sweep_data.csv` | Per-note: a, iteration index, x_n, y_n, pitch, pan, volume, event label |
| `output/reverse_audio.wav` | Forward / reversed / inverse-demo three-phase audio |
| `output/reverse.png` | Overlay: forward path, highlighted subsequence, recovered inverse points |
| `output/reverse_data.csv` | Per-point: n, x, y, direction |

The names are `<mode>_audio.wav`, `<mode>.gif`, `<mode>.png` and
`<mode>_data.csv`, as in `dynamical` and `oscillator`;
`henon/experiments.wl` writes `<mode>_<preset>_…` in the same form. Until
v1.8.0 `main.wl` wrote `henon_<mode>.wav`, `.gif`, `.png` and `.csv`.

**Notes:**
- Attractor mode reuses `lorenz/`'s continuous-trajectory sonification
  pipeline; sweep mode reuses `dynamical/sweep`'s discrete
  note-per-iterate idiom.
- Four correctness checks run on every invocation: the constant Jacobian
  determinant (`det=-b`), the Lyapunov exponent sum (`log(b)`), the
  largest Lyapunov exponent vs. the literature benchmark (~0.42), and
  inverse-map exactness (forward-then-inverse round trip).
- See [`henon/LISTENING_GUIDE.md`](../henon/LISTENING_GUIDE.md) for the
  recommended listening sequence.

---

## brownian

Sonifies Brownian motion: a single random walk, an ensemble's sqrt(t)
RMS-displacement law, and the Stokes-Einstein temperature dependence of
the diffusion coefficient.

**Run:**
```sh
wolframscript -file brownian/main.wl                                   # walk (default), 1 micron particle, room temp
wolframscript -file brownian/main.wl -- --simulation.mode=ensemble     # 150 walkers, sqrt(t) law
wolframscript -file brownian/main.wl -- --simulation.mode=temperature  # D(T) via Stokes-Einstein, 275K-350K
wolframscript -file brownian/main.wl -- --simulation.brownian.particle_radius_um=5.0
```

**Key config keys (`brownian/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"walk"` | `"walk"`, `"ensemble"`, or `"temperature"` |
| `simulation.seed` | `7` | Random seed for the walk steps (all modes) and the motion layer's roughness noise in the WAV (stem-core `MotionLayer`); the sanity checks keep their own fixed seeds; `0` draws a new seed and prints it, so the run can be repeated |
| `simulation.brownian.particle_radius_um` | `1.0` | Particle radius, microns (walk, ensemble, temperature) |
| `simulation.brownian.viscosity_pa_s` | `0.001` | Fluid dynamic viscosity, Pa·s (walk, ensemble, temperature; water at room temp) |
| `simulation.brownian.temperature_k` | `293.15` | Fixed temperature, K (walk, ensemble) |
| `simulation.brownian.n_steps` | `2000` | Steps per walk (walk, ensemble) |
| `simulation.brownian.dt` | `0.01` | Time step, seconds (all modes) |
| `simulation.brownian.n_walkers` | `150` | Ensemble size (ensemble mode) |
| `simulation.brownian.temp_min` / `temp_max` | `275.0` / `350.0` | Temperature sweep range, K (temperature mode) |
| `simulation.brownian.n_temp_steps` | `6` | Temperature steps (temperature mode) |
| `simulation.brownian.n_steps_per_frame` | `40` | Per-step snippet length (temperature mode) |
| `simulation.brownian.frame_duration` | `3.0` | Seconds per snippet (temperature mode) |
| `sonification.events.max_events` | `12` | Apex clicks marked in walk mode, spread over the 10 s (159 detected, 11 fit 0.25 s apart; temperature mode's snippets detect 1-8 each, so all are marked); `0` marks all; see "Event markers" above |

**Output files:**

| File | Description |
|------|-------------|
| `output/brownian_walk.wav` | Narrated continuous-trajectory sonification |
| `output/brownian_walk.gif` / `.png` | Growing path animation / full static path, colour-graded by time |
| `output/brownian_walk.csv` | Per-step: n, t, x, y, r |
| `output/brownian_ensemble.wav` | Rising glissando tracking ensemble RMS(t) |
| `output/brownian_ensemble.png` | RMS(t) vs. individual walkers vs. sqrt(4Dt) theory |
| `output/brownian_ensemble.csv` | Per-step: n, t, ensemble RMS, ensemble MSD, sample walker r(t) columns |
| `output/brownian_temperature.wav` | Per-temperature-step audio, coldest to hottest |
| `output/brownian_temperature.png` | Small-multiples panel, one representative walk per temperature |
| `output/brownian_temperature.csv` | Per-step: T, D, final/max/RMS displacement |

**Notes:**
- Walk mode reuses `lorenz/`'s and `henon/attractor`'s continuous-trajectory
  pipeline (volume from displacement-from-origin rather than speed);
  ensemble mode reuses `compton/sweep`'s and `relativity/`'s
  phase-accumulation glissando; temperature mode reuses
  `thermo/distribution`'s per-step-frame concatenation.
- Four correctness checks run on every invocation: MSD scaling
  (`<r^2(t)>` vs. `4Dt`), the Stokes-Einstein realistic scale, exact-zero
  excess kurtosis at N=8, and sqrt(t) growth shape.
- See [`brownian/LISTENING_GUIDE.md`](../brownian/LISTENING_GUIDE.md) for
  the recommended listening sequence.

---

## qubit

Sonifies a single qubit: the Bloch sphere, gate operations, Rabi
oscillation, and Born-rule measurement. The foundational app of a small
quantum-computing batch — `bell/` and `grover/` build directly on it.

**Run:**
```sh
wolframscript -file qubit/main.wl                                          # gates (default), H,T,H,S,X on |0>
wolframscript -file qubit/main.wl -- --simulation.mode=rabi                # continuous Rabi oscillation
wolframscript -file qubit/main.wl -- --simulation.mode=measurement         # 2000 Born-rule measurements
wolframscript -file qubit/main.wl -- --simulation.qubit.gate_sequence='["H"]'
```

**Key config keys (`qubit/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"gates"` | `"gates"`, `"rabi"`, or `"measurement"` |
| `simulation.seed` | `7` | Random seed for the measurement outcomes (measurement mode) and the motion layer's roughness noise in the WAV (stem-core `MotionLayer`); `0` draws a new seed and prints it, so the run can be repeated |
| `simulation.qubit.gate_sequence` | `["H","T","H","S","X"]` | Gate sequence applied to `\|0>` (gates mode) |
| `simulation.qubit.initial_theta_deg` / `initial_phi_deg` | `0.0` / `0.0` | Initial Bloch-sphere angles (gates mode; default is `\|0>`) |
| `simulation.qubit.n_steps_per_gate` | `30` | Animation/trajectory resolution per gate (gates mode) |
| `simulation.qubit.rabi_frequency` | `1.5` | Rabi frequency Omega (rabi mode) |
| `simulation.qubit.rabi_duration` | `10.0` | Simulation duration (rabi mode) |
| `simulation.qubit.n_trials` | `2000` | Independent measurements (measurement mode) |
| `simulation.qubit.measurement_theta_deg` / `measurement_phi_deg` | `90.0` / `0.0` | State to measure (measurement mode; default is equal superposition) |

**Output files:**

| File | Description |
|------|-------------|
| `output/qubit_gates.wav` | Narrated continuous Bloch-vector rotation, per-gate accents |
| `output/qubit_gates.gif` / `.png` | Animated / full static 3D Bloch sphere with traced path |
| `output/qubit_gates.csv` | Per-gate: gate name, resulting state, Bloch coordinates |
| `output/qubit_rabi.wav` | Continuous pitch-glissando tracking P(1)(t) |
| `output/qubit_rabi.png` | P(1)(t) curve |
| `output/qubit_rabi.csv` | Per-sample: t, P(0), P(1) |
| `output/qubit_measurement.wav` | Continuous pitch-glissando tracking the running frequency |
| `output/qubit_measurement.png` | Running empirical P(0) vs. trial, true value dashed |
| `output/qubit_measurement.csv` | Per-trial: trial number, outcome, running P(0) |

**Notes:**
- Gates mode reuses `lorenz/`'s and `henon/attractor`'s continuous-trajectory
  pipeline (the Bloch vector `{x,y,z}` maps directly onto the trajectory's
  spatial columns); rabi/measurement reuse the phase-accumulation
  glissando technique.
- Four correctness checks run on every invocation: gate unitarity
  (`U^dagger U=I`), Bloch length conservation (`|r|=1` after every gate),
  the Rabi formula vs. an independent `NDSolve` integration, and the Born
  rule via Monte Carlo (20000 trials).
- See [`qubit/LISTENING_GUIDE.md`](../qubit/LISTENING_GUIDE.md) for the
  recommended listening sequence.

---

## bell

Sonifies two entangled qubits: Bell correlations, the CHSH inequality,
and repeated Bell-state measurement — the EPR (1935) -> Bell's theorem
(1964) -> Aspect (1980s) -> 2022 Nobel Prize story made audible.

**Run:**
```sh
wolframscript -file bell/main.wl                                    # correlations (default), binaural sweep
wolframscript -file bell/main.wl -- --simulation.mode=chsh          # the actual inequality-violating S, as a gauge
wolframscript -file bell/main.wl -- --simulation.mode=measurement   # 2000 paired Born-rule measurements
```

**Key config keys (`bell/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"correlations"` | `"correlations"`, `"chsh"`, or `"measurement"` |
| `simulation.seed` | `11` | Random seed for the measurement outcomes (measurement mode); `0` draws a new seed and prints it, so the run can be repeated |
| `simulation.bell.n_steps` | `200` | Sweep resolution (correlations mode) |
| `simulation.bell.b_angle_deg` | `0.0` | Bob's fixed angle; sweep is over Alice's angle difference from this (correlations mode) |
| `simulation.bell.chsh_a_deg` / `chsh_ap_deg` | `-45.0` / `45.0` | Alice's two settings, derived-optimal (chsh mode) |
| `simulation.bell.chsh_b_deg` / `chsh_bp_deg` | `0.0` / `90.0` | Bob's two settings, derived-optimal (chsh mode) |
| `simulation.bell.alice_angle_deg` / `bob_angle_deg` | `-45.0` / `0.0` | Measurement angles (measurement mode) |
| `simulation.bell.n_trials` | `2000` | Paired measurement trials (measurement mode) |

**Output files:**

| File | Description |
|------|-------------|
| `output/bell_correlations.wav` | Binaural: classical (left) vs quantum (right) correlation sweep |
| `output/bell_correlations.gif` / `.png` | Animated / static `E(a,b)` curve, quantum vs classical overlay |
| `output/bell_correlations.csv` | Per-step: angle difference, quantum E, classical E |
| `output/bell_chsh.wav` | Narrated build-up + binaural classical/quantum verdict |
| `output/bell_chsh.gif` / `.png` | Gauge animation / static final reading, S built up term by term |
| `output/bell_chsh.csv` | The four correlation terms, S, and both bounds |
| `output/bell_measurement.wav` | Binaural Alice/Bob outcome clicks, then running-correlation glissando |
| `output/bell_measurement.png` | Running correlation estimate vs. trial, true value dashed |
| `output/bell_measurement.csv` | Per-trial: trial number, Alice outcome, Bob outcome, running correlation |

**Notes:**
- Correlations/measurement reuse the phase-accumulation glissando
  technique (`compton/sweep`, `relativity/`'s chirp, `qubit/rabi`);
  correlations' binaural structure is a third member of the
  `compton/discovery`/`scattering/discovery` classical-vs-quantum lineage.
- Four correctness checks run on every invocation: Bell state
  normalization, the quantum correlation formula (`E(a,b)=Cos[a-b]`) vs.
  an independent diagonalisation-based computation, CHSH optimality
  (derived angles give `2*Sqrt[2]`), and the local hidden-variable bound
  (exhaustive enumeration of all 16 deterministic strategies plus a Monte
  Carlo sweep).
- See [`bell/LISTENING_GUIDE.md`](../bell/LISTENING_GUIDE.md) for the
  recommended listening sequence.

---

## grover

Sonifies Grover's search algorithm: the optimal-stopping search curve, a
binaural classical-vs-quantum speedup race, and the algorithm's own
literal 2D rotation geometry.

**Run:**
```sh
wolframscript -file grover/main.wl                                  # search (default), N=64
wolframscript -file grover/main.wl -- --simulation.mode=compare     # binaural classical-vs-quantum race
wolframscript -file grover/main.wl -- --simulation.mode=geometry    # the literal 2D rotation, continuous
```

**Key config keys (`grover/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"search"` | `"search"`, `"compare"`, or `"geometry"` |
| `simulation.grover.n_items` | `64` | Database size N, must be a power of 2 (search, compare, geometry) |
| `simulation.grover.marked_index` | `42` | Index of the marked item (search, compare, geometry) |
| `simulation.grover.n_iterations` | `12` | Iterations to run, deliberately past the optimum (search, geometry) |
| `simulation.grover.compare_n_min` / `compare_n_max` | `4.0` / `1048576.0` | Swept N range for the growing-gap chart (compare mode) |
| `simulation.grover.compare_n_steps` | `100` | Sweep resolution (compare mode) |

**Output files:**

| File | Description |
|------|-------------|
| `output/grover_search.wav` | Discrete per-iteration notes, accent at the optimum |
| `output/grover_search.gif` / `.png` | Animated / static `P(marked)` curve, rise then fall, optimum marked |
| `output/grover_search.csv` | Per-iteration: iteration k, P(marked) |
| `output/grover_compare.wav` | Binaural race: classical (left) vs quantum (right) |
| `output/grover_compare.gif` / `.png` | Classical vs quantum query count, growing gap across N |
| `output/grover_compare.csv` | N, classical queries, quantum queries |
| `output/grover_geometry.wav` | Continuous rotation, pan/pitch phase-accumulated |
| `output/grover_geometry.gif` / `.png` | 2D unit-circle rotation diagram, vector advancing |
| `output/grover_geometry.csv` | Per-iteration: iteration, angle (rad), amplitude on marked state |

**Notes:**
- Geometry mode reuses the phase-accumulation technique (`compton/sweep`,
  `bell/correlations`); compare mode's binaural race is the third member
  of the `compton/discovery`/`scattering/discovery`/`bell/correlations`
  classical-vs-quantum lineage.
- Four correctness checks run on every invocation: the exact rotation
  angle (the Grover operator, restricted to the `{|w>,|s'>}` subspace,
  equals `RotationMatrix[2*theta]`), the exact optimal iteration count
  (vs. direct period-windowed simulation, eight N values), operator
  unitarity, and the closed form vs. direct matrix simulation.
- See [`grover/LISTENING_GUIDE.md`](../grover/LISTENING_GUIDE.md) for the
  recommended listening sequence.

---

## quantum_statistics

Sonifies Bose-Einstein, Fermi-Dirac, and Maxwell-Boltzmann occupation
numbers — the quantum/thermo bridge completing the connection `thermo/`'s
classical Maxwell-Boltzmann speed distribution has always implied.

**Run:**
```sh
wolframscript -file quantum_statistics/main.wl                                     # spectrum (default), T=300K
wolframscript -file quantum_statistics/main.wl -- --simulation.mode=temperature    # all three vs T, fixed energy
wolframscript -file quantum_statistics/main.wl -- --simulation.mode=fermi_sea      # Fermi-Dirac step vs T
```

**Key config keys (`quantum_statistics/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"spectrum"` | `"spectrum"`, `"temperature"`, or `"fermi_sea"` |
| `simulation.quantum_statistics.temperature` | `300.0` | Fixed temperature, K (spectrum mode) |
| `simulation.quantum_statistics.temp_min` / `temp_max` | `100.0` / `50000.0` | Temperature sweep range, K (temperature, fermi_sea) |
| `simulation.quantum_statistics.energy_min` / `energy_max` | `0.001` / `2.0` | Energy domain, eV (spectrum, fermi_sea) |
| `simulation.quantum_statistics.reference_energy` | `1.0` | Fixed energy (temperature mode) / Fermi energy mu (fermi_sea mode), eV |
| `simulation.quantum_statistics.n_steps` | `150` | Energy or temperature resolution (all modes) |
| `simulation.quantum_statistics.n_temp_steps` | `6` | Temperature frames (fermi_sea mode) |

**Output files:**

| File | Description |
|------|-------------|
| `output/quantum_statistics_spectrum.wav` | Three simultaneous voices (BE/FD/MB), distinct pan+register |
| `output/quantum_statistics_spectrum.gif` / `.png` | Animated / static three-curve overlay (log10 n vs energy) |
| `output/quantum_statistics_spectrum.csv` | Per-step: energy, n_BE, n_FD, n_MB |
| `output/quantum_statistics_temperature.wav` | Three voices swept continuously over T, log-compressed |
| `output/quantum_statistics_temperature.gif` / `.png` | Animated / static three-curve overlay (log10 n vs log10 T) |
| `output/quantum_statistics_temperature.csv` | Per-step: T, n_BE, n_FD, n_MB at the reference energy |
| `output/quantum_statistics_fermi_sea.wav` | One spectral frame per T, sharp to blurred |
| `output/quantum_statistics_fermi_sea.gif` / `.png` | Animated / overlaid FD(eps) step across T steps |
| `output/quantum_statistics_fermi_sea.csv` | Energy, then one n_FD column per T |

**Notes:**
- Spectrum/temperature modes reuse `thermo/`'s additive spectral-envelope
  technique (`SynthesizeAdditiveFrame`) as three simultaneous voices;
  temperature mode also reuses `blackbody/temperature`'s log-compressed
  loudness; fermi_sea reuses `thermo/distribution`'s per-T-frame
  concatenation.
- Four correctness checks run on every invocation: the classical-limit
  exact identity, the Fermi-Dirac bound (`n_FD<1`), the T->0 Fermi step's
  linear-in-`kT` transition width, and Bose-Einstein's divergence as
  `eps->mu+` with its domain guard.
- See [`quantum_statistics/LISTENING_GUIDE.md`](../quantum_statistics/LISTENING_GUIDE.md)
  for the recommended listening sequence.

---

## mandelbrot

Sonifies the Mandelbrot set, its Julia-set counterparts, and
self-similarity at successively deeper magnifications, via the same
Hilbert-curve traversal `images/` and `cosmology/sky` use.

**Run:**
```sh
wolframscript -file mandelbrot/main.wl                                  # mandelbrot (default), classic set
wolframscript -file mandelbrot/main.wl -- --simulation.mode=julia       # fixed c, sweep z0
wolframscript -file mandelbrot/main.wl -- --simulation.mode=zoom        # four successively deeper magnifications
```

**Key config keys (`mandelbrot/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"mandelbrot"` | `"mandelbrot"`, `"julia"`, or `"zoom"` |
| `simulation.mandelbrot.max_iterations` | `300` | Escape-iteration cap (all modes) |
| `simulation.mandelbrot.grid_size` | `64` | Grid side length, must be a power of 2 (all modes) |
| `simulation.mandelbrot.julia_c_real` / `julia_c_imag` | `-0.123` / `0.745` | Fixed `c` (julia mode; the "Douady rabbit") |
| `simulation.mandelbrot.zoom_center_real` / `zoom_center_imag` | `-0.743643887037151` / `0.131825904205330` | Zoom centre, a "seahorse valley" boundary point (zoom mode) |
| `simulation.mandelbrot.zoom_levels` | `4` | Number of successive magnification levels (zoom mode) |

**Output files:**

| File | Description |
|------|-------------|
| `output/mandelbrot_mandelbrot.wav` | Per-pixel notes, Hilbert order, orientation clicks |
| `output/mandelbrot_mandelbrot.gif` / `.png` | Animated Hilbert traversal / full rendered set |
| `output/mandelbrot_mandelbrot.csv` | Hilbert index, c_real, c_imag, iteration count |
| `output/mandelbrot_julia.wav` | Same per-pixel technique, swept over z0 instead of c |
| `output/mandelbrot_julia.gif` / `.png` | Animated Hilbert traversal / full rendered Julia set |
| `output/mandelbrot_julia.csv` | Hilbert index, z0_real, z0_imag, iteration count |
| `output/mandelbrot_zoom.wav` | One combined WAV, a chime marks each new zoom level |
| `output/mandelbrot_zoom.gif` / `.png` | Cycles through zoom levels / all levels shown side by side |
| `output/mandelbrot_zoom.csv` | Level, magnification, Hilbert index, iteration count |

**Notes:**
- All three modes reuse `stem-core`'s `HilbertTraversalOrder` and
  `images/`'s brightness-to-frequency log-mapping (iteration count
  standing in for brightness).
- Four correctness checks run on every invocation: the escape-radius
  argument (six `(c,z)` test points), three exactly-knowable membership
  facts (`c=0,-1,1`), the main cardioid's exact boundary (three points
  straddling it), and the boundary's headline "most complex audio" claim,
  quantified directly (mean pitch-jump 5.4x the interior's, 57.7x the
  exterior's).
- See [`mandelbrot/LISTENING_GUIDE.md`](../mandelbrot/LISTENING_GUIDE.md)
  for the recommended listening sequence.

---

## oscillator

Sonifies the driven damped pendulum,
φ'' + 2β φ' + ω0² sin φ = γ ω0² cos ωt, and its period-doubling route to
chaos after Taylor, *Classical Mechanics*, chapter 12: the cascade the
logistic map (`dynamical/`) shows, here in a differential equation.
Defaults are Taylor's: drive period T = 1, ω0 = 1.5 ω, β = ω0/4,
φ'(0) = 0. Four modes: one run at fixed γ (`iterate`), the bifurcation
diagram over γ (`sweep`), two pendulums started δ apart (`divergence`),
and the Lyapunov exponents over γ (`lyapunov`). The last three share
their sound with `dynamical/`'s modes of the same names through
stem-core.

**Run:**
```sh
wolframscript -file oscillator/main.wl                                                # iterate, period2 (default)
wolframscript -file oscillator/main.wl -- --simulation.oscillator.preset=period4
wolframscript -file oscillator/main.wl -- --simulation.oscillator.preset=custom --simulation.oscillator.gamma=1.09
wolframscript -file oscillator/main.wl -- --sonification.oscillator.layer=angle        # angle tone only
wolframscript -file oscillator/main.wl -- --simulation.mode=sweep                     # cascade, 2.5 min
wolframscript -file oscillator/main.wl -- --simulation.mode=sweep --simulation.oscillator.sweep.preset=talk       # 1.5 min
wolframscript -file oscillator/main.wl -- --simulation.mode=sweep --simulation.oscillator.sweep.preset=overview   # 7 min
wolframscript -file oscillator/main.wl -- --simulation.mode=divergence                # chaos, 1 min
wolframscript -file oscillator/main.wl -- --simulation.mode=divergence --simulation.oscillator.divergence.preset=window
wolframscript -file oscillator/main.wl -- --simulation.mode=lyapunov --simulation.oscillator.lyapunov.preset=talk  # 3.3 min
wolframscript -file oscillator/experiments.wl                                         # all four modes, 17 runs
```

**Presets:**

| Mode | Preset key | Presets (default first) |
|------|------------|-------------------------|
| `iterate` | `simulation.oscillator.preset` | `period2` (γ 1.078), `linear` (0.2), `period1` (1.06), `period4` (1.081), `period8` (1.0826), `subharmonic` (1.073), `period3` (1.077), `chaos` (1.105), `window` (1.13), `rolling` (1.503), `custom` |
| `sweep` | `simulation.oscillator.sweep.preset` | `cascade` (γ 1.0600–1.0870, step 0.0001, φ), `overview` (1.030–1.530, 0.001, φ'), `talk` (1.060–1.090, 0.0002, φ), `custom` |
| `divergence` | `simulation.oscillator.divergence.preset` | `chaos` (γ 1.105, δ 1e-4), `window` (1.13, 1e-3), `rolling` (1.503, 1e-3), `period2` (1.078, 1e-3), `linear` (0.2, 1e-3), `custom` |
| `lyapunov` | `simulation.oscillator.lyapunov.preset` | the sweep presets: `cascade`, `talk`, `overview`, `custom` |

The iterate presets start from φ(0) = −π/2 (`period1`, `period2`,
`period4`, `period8`, `chaos`, `window`, `rolling`) or 0 (`linear`,
`subharmonic`, `period3`) and run 60 drive periods, or 100 for `chaos`,
`window` and `rolling`.

**Key config keys (`oscillator/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"iterate"` | `"iterate"`, `"sweep"`, `"divergence"` or `"lyapunov"` |
| `simulation.oscillator.preset` | `"period2"` | Iterate preset; `"custom"` uses the next four keys |
| `simulation.oscillator.gamma` / `phi0` / `dphi0` / `n_periods` | `1.078` / `0` / `0` / `60` | Custom iterate run |
| `simulation.oscillator.drive_period` / `omega0_over_omega` / `beta_over_omega0` | `1.0` / `1.5` / `0.25` | The pendulum (the checks always use Taylor's values) |
| `simulation.oscillator.transient_periods` | `30` | Drive periods before period detection |
| `simulation.oscillator.period_tolerance` / `max_period` | `0.01` / `32` | Period detection (iterate) |
| `simulation.oscillator.transient_periods_audio` | `20` | Where the Poincaré notes and the 880 Hz marker begin (iterate) |
| `simulation.oscillator.sweep.preset` | `"cascade"` | Sweep preset; `"custom"` uses `gamma_start` / `gamma_end` / `gamma_step` / `quantity` |
| `simulation.oscillator.sweep.phi0` / `dphi0` | `−π/2` / `0` | Start of every γ in the sweep |
| `simulation.oscillator.sweep.transient_periods` / `samples` | `500` / `100` | Discarded drive periods / recorded samples per γ |
| `simulation.oscillator.sweep.period_tolerance` / `max_period` | `0.001` / `50` | Period detection per γ |
| `simulation.oscillator.sweep.announce_min_steps` / `announce_max_window_period` | `1` / `6` | Spoken period changes: steps a period must hold; longest window period spoken inside the chaos |
| `simulation.oscillator.divergence.preset` | `"chaos"` | Divergence preset; `"custom"` uses `gamma` / `delta` |
| `simulation.oscillator.divergence.n_periods` | `40` | Length of the two runs |
| `simulation.oscillator.lyapunov.preset` | `"cascade"` | Lyapunov preset (a sweep grid) |
| `simulation.oscillator.lyapunov.average_periods` / `check_periods` / `linear_periods` | `200` / `1000` / `3000` | Benettin averaging per γ / for check 20 / for check 19 |
| `sonification.seconds_per_period` | `1.0` | Seconds of audio per drive period (iterate, divergence) |
| `sonification.oscillator.layer` | `"both"` | Iterate: `"angle"` (the angle tone), `"poincare"` (one note per drive maximum) or `"both"` |
| `sonification.oscillator.poincare_low_hz` | `440` | Iterate: the Poincaré notes span one octave up from here |
| `sonification.oscillator.sweep_plot_range` | `"fit"` | Sweep GIF, vertical axis: `"fit"` (all samples of the sweep, 5 % margin; the full range if the pendulum rolls) or `"full"` (the whole circle) |
| `sonification.oscillator.sweep_plot_gamma_max` | `null` | Sweep GIF: only samples up to this γ set the vertical axis (for a clip that ends before the sweep); dots outside it are not drawn |
| `sonification.pitch.min_hz` / `max_hz` | `220` / `660` | The angle tone's range (iterate, divergence) |
| `sonification.sweep.note_duration` / `notes_per_step` / `announcements` | `0.08` / `8` / `true` | Sweep notes and spoken period changes |
| `sonification.lyapunov.seconds_per_step` / `reference_hz` / `octaves_per_unit` / `floor` / `announcements` | `0.64` / `220` / `1.0` / `−0.5` / `true` | The λ1 tone against its reference |
| `animation.fps` | `10` | GIF frame rate |

Until v1.7.0 `transient_periods_audio`, `layer` and `poincare_low_hz`
sat one level deeper (`simulation.oscillator.iterate.*`,
`sonification.oscillator.iterate.*`); the old paths still work and print
one deprecation line.

**Output files:**

| File | Description |
|------|-------------|
| `output/iterate_<preset>_audio.wav` | Spoken intro; the angle as a gliding tone, a click at every drive maximum, an 880 Hz marker at the end of the audible transient, one note per drive maximum after it; spoken outro naming the period found |
| `output/iterate_<preset>.gif` | The pendulum (with a drive bar) and its phase portrait, Poincaré samples as dots |
| `output/iterate_<preset>_data.csv` | Per drive maximum: n, t, φ, φ wrapped, φ', net rotations, energy, after transient, pitch, audio time |
| `output/sweep_<preset>_audio.wav` | Eight notes per γ step, markers at period 2 (660 Hz), chaos (440 Hz) and the first window (528 Hz), spoken period changes |
| `output/sweep_<preset>.gif` | The bifurcation diagram drawn left to right |
| `output/sweep_<preset>_data.csv` | Per recorded sample: γ, period, n, t, φ, φ wrapped, φ', plotted value, note, audio time |
| `output/divergence_<preset>_audio.wav` | The two pendulums left and right, their separation as a centre tone, a 1320 Hz ping at half a turn apart |
| `output/divergence_<preset>.gif` | Both pendulums and log10 \|Δφ\| over time |
| `output/divergence_<preset>_data.csv` | Every T/20: t, both angles and velocities, \|Δφ\|, cycle, audio time |
| `output/lyapunov_<preset>_audio.wav` | λ1 as a tone against a steady 220 Hz (zero), with the sweep's markers and words |
| `output/lyapunov_<preset>.gif` | λ1(γ) drawn left to right |
| `output/lyapunov_<preset>_data.csv` | Per γ: λ1, λ2, their sum, period, audio time |

**Notes:**
- Every run prints numbered correctness checks against Taylor's values
  and exits with code 1 if one fails: checks 1–9 on every run (decay
  rate, linear amplitude, energy balance, Taylor's tables, the cascade's
  periods, γ1 and γ2, sensitivity in chaos, convergence in the window,
  13 clockwise rotations for `rolling`); sweep adds 10–15 (γ1..γ4 by
  bisection, the Feigenbaum ratio, γc, the period-6 window, sweep against
  iterate, the overview's period-3 window and rolling motion);
  divergence 16–17; lyapunov 18–21 (λ1 + λ2 = −2β, the linear exponents,
  λ1 at the thresholds, λ1 against the divergence slope).
- Measured: γ1..γ4 = 1.066376, 1.079315, 1.082084, 1.082680 (Taylor:
  1.0663, 1.0793, 1.0821, 1.0827); Feigenbaum ratios 4.6729 and 4.6512.
- See [`oscillator/README.md`](../oscillator/README.md) for the
  listening guide and [`oscillator/AGENTS.md`](../oscillator/AGENTS.md)
  for the design and every check's measured value.

---

## trajectory

Plays a measured or simulated time series of a point moving in up to
three directions, read from a file: a CSV with a header, or an Abaqus XY
report (`.rpt`). It is the one app whose data comes from a file you
supply. Without a file it plays a built-in test signal: three damped
oscillations, a quarter period apart, that resemble an earthquake
response (33 s). The audio is as long as the data
(`sonification.seconds_per_second`).

**Run:**
```sh
wolframscript -file trajectory/main.wl                                     # voices, built-in test signal (default)
wolframscript -file trajectory/main.wl -- --simulation.mode=point           # one tone that is the point
wolframscript -file trajectory/main.wl -- --simulation.trajectory.file=/path/to/run.csv --simulation.trajectory.columns=t,ux,uy
wolframscript -file trajectory/main.wl -- --simulation.trajectory.file=/path/to/run.rpt '--simulation.trajectory.columns=["X","U1","U2","U3"]'
wolframscript -file trajectory/main.wl -- --simulation.trajectory.units=mm --simulation.trajectory.time_units=ms
wolframscript -file trajectory/main.wl -- --sonification.seconds_per_second=2   # half speed
wolframscript -file trajectory/main.wl -- --simulation.speech.language=de       # German narration
wolframscript -file trajectory/experiments.wl                                   # five runs
```

**Modes:**

| Mode | What you hear |
|------|---------------|
| `voices` (default) | One tone per direction: direction 1 on the left around 220 Hz, direction 2 in the centre around 330 Hz, direction 3 on the right around 440 Hz. Pitch follows displacement: the largest displacement in the file is one octave up, the same the other way one octave down |
| `point` | One tone that is the point: direction 1 is left and right, direction 2 the pitch (around 330 Hz), direction 3 the loudness. A click marks every extreme larger than half a direction's largest displacement; a soft steady 330 Hz tone in the centre is the rest position. With two directions the loudness is constant and the tone is brighter on the right |

**Key config keys (`trajectory/config.json`):**

| Key | Default | Description |
|-----|---------|-------------|
| `simulation.mode` | `"voices"` | `"voices"` or `"point"` |
| `simulation.trajectory.file` | `"synthetic"` | `"synthetic"` (the test signal) or a path; `.rpt` is read as an Abaqus XY report, anything else as a delimited table with a header |
| `simulation.trajectory.columns` | `["t", "x", "y", "z"]` | The time column, then one to three value columns: names from the file's header or positions from 1. On the command line also `t,ux,uy` |
| `simulation.trajectory.units` / `time_units` | `"m"` / `"s"` | Units spoken and shown; no value is converted |
| `simulation.trajectory.free_from` | `null` | Time from which the motion is free (for the damping ratio of a file) |
| `simulation.trajectory.interpolation_order` | `3` | Resampling onto the audio grid, 1 to 3 |
| `simulation.speech.language` | `"en"` | `"en"` or `"de"` (German narration, see the notes) |
| `sonification.seconds_per_second` | `1.0` | Seconds of sound per unit of data time (2 = half speed) |
| `sonification.trajectory.scale` | `"common"` | `"common"`: one largest displacement sets the octave for all directions; `"each"`: every direction its own |
| `sonification.trajectory.equal_loudness` | `true` | `voices`: the three tones equally loud |
| `sonification.trajectory.voices.centres_hz` / `pans` | `[220, 330, 440]` / `[-0.8, 0.0, 0.8]` | `voices`: rest pitch and stereo position of each direction |
| `sonification.trajectory.point.reference_db` | `-20` | `point`: level of the rest-position tone |
| `sonification.events.max_events` / `min_spacing_seconds` | `0` / `0.25` | `point`: cap on the clicks (0 = every extreme) |
| `animation.fps` | `5` | GIF frame rate |

**Output files** (`<name>` is the input file's name without its
extension, `synthetic` for the test signal):

| File | Description |
|------|-------------|
| `output/<mode>_<name>_audio.wav` | Spoken introduction (file, directions, duration, units, largest displacement), the tones, a spoken sentence at the end (dominant period, how fast the motion decays) |
| `output/<mode>_<name>.gif` | The curves as an XY plot with a cursor that moves with the sound |
| `output/<mode>_<name>_data.csv` | One row per sample of the file: the time, the directions, `audio_time_s` (seconds into the WAV), then `pitch_hz_<direction>` per direction (`voices`) or `pan`, `pitch_hz`, `amplitude` (`point`) |

A default run writes `output/voices_synthetic_audio.wav`,
`voices_synthetic.gif` and `voices_synthetic_data.csv`.

**Notes:**
- **German narration:** `--simulation.speech.language=de` speaks German
  sentences with a German `say` voice chosen by name (Anna) on macOS. On
  Windows and Linux the narration stays English, with one console
  sentence saying so. This is the only app with a second narration
  language.
- If a column name is not in the file, the run stops with exit code 1
  and lists the file's columns. Time steps need not be uniform; an
  Abaqus report may hold several blocks, which are merged on time.
- Six correctness checks on every run: largest displacement, dominant
  period, damping ratio and the lag between directions (with reference
  values for the test signal), the resampling, and a round trip through
  the Abaqus report format.
- The output does not depend on random draws, so there is no
  `simulation.seed`.
- See [`trajectory/README.md`](../trajectory/README.md) for the
  listening guide and [`trajectory/AGENTS.md`](../trajectory/AGENTS.md)
  for the design.
