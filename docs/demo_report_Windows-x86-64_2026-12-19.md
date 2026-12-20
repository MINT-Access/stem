# STEM Demo Report

Generated: Sat 19 Dec 2026 21:33:00

## System

- Wolfram Language: 15.0.0 for Microsoft Windows (64-bit) (June 2, 2026)
- Operating system: Windows 11 25H2 (build 26200), host ARM64, Wolfram Engine x86-64 under emulation

## Summary

| App | Preset | Duration | Files | Status |
|-----|--------|----------|-------|--------|
| pendulum | double pendulum, chaotic initial angles | 95.3 s | 3 | ✓ PASS |
| lorenz | Rossler attractor, 40 s | 258.6 s | 3 | ✓ PASS |
| dynamical | logistic map sweep, r 2.5 to 4.0, period-doubling route to chaos | 75.6 s | 3 | ✓ PASS |
| dynamical | logistic map iterate, r=3.830 (period-3 window) | 21.7 s | 3 | ✓ PASS |
| henon | attractor mode, canonical a=1.4, b=0.3 | 111.8 s | 4 | ✓ PASS |
| oscillator | driven damped pendulum, period-4 (gamma=1.081), Taylor's period-doubling cascade | 172.7 s | 3 | ✓ PASS |
| oscillator | driven damped pendulum, sweep over gamma 1.06 to 1.09 (talk preset), the bifurcation diagram | 281.4 s | 3 | ✓ PASS |
| asteroids | last 7 days, live NASA data with orbital elements | 236.5 s | 3 | ✓ PASS |
| lagrange | L4 libration, Sun-Jupiter μ=0.000954, 6 orbital periods | 35.2 s | 4 | ✓ PASS |
| resonance | galilean moons, 4:2:1 Laplace resonance, 8 Ganymede periods | 94.0 s | 3 | ✓ PASS |
| cellular | Game of Life, R-pentomino (300 generations) | 20.2 s | 4 | ✓ PASS |
| signal | chord mode (C major, Fourier analysis + narrative WAV) | 37.4 s | 9 | ✓ PASS |
| waves | ripple mode, 6 listening points, circular membrane | 51.8 s | 4 | ✓ PASS |
| fluid | Karman vortex street, Re=150, Strouhal frequency sonified | 16.0 s | 3 | ✓ PASS |
| quantum | QHO coherent state, alpha=3.0 (large amplitude) | 25.0 s | 4 | ✓ PASS |
| qubit | rabi mode, continuous Rabi oscillation, Omega=1.5 | 4.7 s | 3 | ✓ PASS |
| bell | chsh mode, derived-optimal angles, S=2*Sqrt[2] | 11.5 s | 4 | ✓ PASS |
| grover | compare mode, N=64, binaural classical vs quantum race | 114.8 s | 4 | ✓ PASS |
| hydrogen | full emission spectrum, n=2 to n=8, chord then UV-to-IR sweep | 24.4 s | 5 | ✓ PASS |
| thermo | Maxwell-Boltzmann distribution sweep, helium, 100K to 1000K | 14.6 s | 3 | ✓ PASS |
| quantum_statistics | fermi_sea mode, T-0 step function sharpening to blurring | 9.3 s | 4 | ✓ PASS |
| montecarlo | 2D Ising model sweep, 32x32 lattice, T 4.0 to 0.5 | 65.2 s | 3 | ✓ PASS |
| magnetic | magnetic mirror, trapped particle bouncing between reflection points | 153.1 s | 3 | ✓ PASS |
| scattering | Rutherford scattering discovery mode, Thomson vs Rutherford binaural comparison | 30.6 s | 3 | ✓ PASS |
| scattering | Rutherford scattering scatter mode, one alpha particle, b=1.0 (90 degrees) | 122.0 s | 3 | ✓ PASS |
| primes | prime gap rhythm, 5000 primes | 31.8 s | 4 | ✓ PASS |
| bayes | coin bias inference, theta_true=0.7, 100 flips (uniform prior) | 39.5 s | 3 | ✓ PASS |
| images | brightness mode, 2D Gaussian test image (64x64) | 25.2 s | 4 | ✓ PASS |
| mandelbrot | mandelbrot mode, the classic set over the standard window | 24.7 s | 4 | ✓ PASS |
| relativity | GW150914 chirp, 36+29 solar masses, 4x time stretch | 34.8 s | 7 | ✓ PASS |
| cosmology | CMB acoustic peaks, spectrum mode, simulated LCDM | 5.9 s | 3 | ✓ PASS |
| blackbody | Planck spectrum, solar T=5778K, chord then radio-to-X-ray sweep | 20.1 s | 4 | ✓ PASS |
| compton | Compton scattering, discovery mode, Thomson vs Compton binaural | 13.6 s | 3 | ✓ PASS |
| quantum_tunnelling | barrier, default preset, electron at 1eV vs a 2eV barrier | 14.2 s | 4 | ✓ PASS |
| clt | dice mode, sum of up to 10 fair six-sided dice | 10.2 s | 4 | ✓ PASS |
| brownian | ensemble mode, 150 walkers, sqrt(t) law | 11.4 s | 3 | ✓ PASS |
| trajectory | voices mode, built-in test signal (three damped oscillations, an earthquake-like response) | 137.7 s | 3 | ✓ PASS |

**Total elapsed:** 2454.9 s  |  37 passed

## App Results

### pendulum

- **Preset:** double pendulum, chaotic initial angles
- **Status:** PASS
- **Duration:** 95.4 s
- **Listen for:** Two bobs in binaural stereo — hear chaotic divergence between channels

**Output files:**

| File | Size |
|------|------|
| `double_animation.gif` | 4.4 MB |
| `double_audio.wav` | 3.4 MB |
| `double_results.csv` | 161.8 KB |

### lorenz

- **Preset:** Rossler attractor, 40 s
- **Status:** PASS
- **Duration:** 258.7 s
- **Listen for:** Melodic chaos — smoother than Lorenz, almost improvisational but never repeating

**Output files:**

| File | Size |
|------|------|
| `rossler_animation.gif` | 3 MB |
| `rossler_audio.wav` | 6.7 MB |
| `rossler_trajectory.csv` | 657.3 KB |

### dynamical

- **Preset:** logistic map sweep, r 2.5 to 4.0, period-doubling route to chaos
- **Status:** PASS
- **Duration:** 75.7 s
- **Listen for:** The rhythm doubling at r=3, doubling again, dissolving into chaos near r=3.57, then a surprising return to a clean three-note rhythm at the period-3 window near r=3.83

**Output files:**

| File | Size |
|------|------|
| `sweep_audio.wav` | 19.5 MB |
| `sweep_data.csv` | 110.6 KB |
| `sweep.gif` | 3.8 MB |

### dynamical

- **Preset:** logistic map iterate, r=3.830 (period-3 window)
- **Status:** PASS
- **Duration:** 21.7 s
- **Listen for:** A clean, repeating three-note rhythm — the period-3 window, a surprising island of order inside the chaotic region, heard here by iterating the map at a single fixed r rather than sweeping through it

**Output files:**

| File | Size |
|------|------|
| `iterate_period3_window_audio.wav` | 8.8 MB |
| `iterate_period3_window_data.csv` | 23.4 KB |
| `iterate_period3_window.gif` | 1.3 MB |

### henon

- **Preset:** attractor mode, canonical a=1.4, b=0.3
- **Status:** PASS
- **Duration:** 111.8 s
- **Listen for:** The Hénon map's strange attractor — Michel Hénon's simplified model of a Poincaré section through the Lorenz attractor. Pan tracks x, pitch tracks y, and accent tones mark each turning point where the trajectory folds back on itself

**Output files:**

| File | Size |
|------|------|
| `attractor_audio.wav` | 5.5 MB |
| `attractor_data.csv` | 197.5 KB |
| `attractor.gif` | 2.6 MB |
| `attractor.png` | 96.5 KB |

### oscillator

- **Preset:** driven damped pendulum, period-4 (gamma=1.081), Taylor's period-doubling cascade
- **Status:** PASS
- **Duration:** 172.7 s
- **Listen for:** From maps to a real physical system: a pendulum pushed by a periodic drive. A click marks every push; after the transient (an 880 Hz marker) the swing repeats only every fourth click — the period-doubling cascade the logistic map showed, here in a differential equation

**Output files:**

| File | Size |
|------|------|
| `iterate_period4_audio.wav` | 13.8 MB |
| `iterate_period4_data.csv` | 7.3 KB |
| `iterate_period4.gif` | 18 MB |

### oscillator

- **Preset:** driven damped pendulum, sweep over gamma 1.06 to 1.09 (talk preset), the bifurcation diagram
- **Status:** PASS
- **Duration:** 281.5 s
- **Listen for:** The whole cascade in two minutes: the drive strength rises step by step, eight notes per step, and one repeated pitch becomes two, four and eight alternating pitches before the notes scatter into chaos; the sweep says "period two", "period four" and "chaos" as it passes them, as the logistic map's sweep does

**Output files:**

| File | Size |
|------|------|
| `sweep_talk_audio.wav` | 20.9 MB |
| `sweep_talk_data.csv` | 1.6 MB |
| `sweep_talk.gif` | 4.1 MB |

### asteroids

- **Preset:** last 7 days, live NASA data with orbital elements
- **Status:** PASS
- **Duration:** 236.5 s
- **Listen for:** Each asteroid is one note — pitch = miss distance, bright timbre = hazardous

**Output files:**

| File | Size |
|------|------|
| `asteroids_2026-12-13_2026-12-19.csv` | 6.9 KB |
| `asteroids_2026-12-13_2026-12-19.gif` | 2.6 MB |
| `asteroids_2026-12-13_2026-12-19.wav` | 4.4 MB |

### lagrange

- **Preset:** L4 libration, Sun-Jupiter μ=0.000954, 6 orbital periods
- **Status:** PASS
- **Duration:** 35.3 s
- **Listen for:** l4_audio.wav — pitch follows angular velocity as the test particle librates around Jupiter's L4 Trojan point; pan sweeps with x-position in the co-rotating frame; accent tones mark each closest approach

**Output files:**

| File | Size |
|------|------|
| `l4_audio.wav` | 3.2 MB |
| `l4.gif` | 947.6 KB |
| `l4.png` | 20.5 KB |
| `l4_trajectory.csv` | 103.6 KB |

### resonance

- **Preset:** galilean moons, 4:2:1 Laplace resonance, 8 Ganymede periods
- **Status:** PASS
- **Duration:** 94 s
- **Listen for:** galilean_audio.wav — Ganymede plays C3, Europa plays C4, Io plays C5 — a two-octave chord locked in place by gravity for billions of years; count exactly 4 Io notes and 2 Europa notes between each Ganymede note

**Output files:**

| File | Size |
|------|------|
| `galilean_audio.wav` | 9.6 MB |
| `galilean_data.csv` | 38.4 KB |
| `galilean.gif` | 1.2 MB |

### cellular

- **Preset:** Game of Life, R-pentomino (300 generations)
- **Status:** PASS
- **Duration:** 20.3 s
- **Listen for:** Five cells grow chaotically for 300 generations — hear population rise and settle

**Output files:**

| File | Size |
|------|------|
| `life_rpentomino_animation.gif` | 2 MB |
| `life_rpentomino_audio.wav` | 3 MB |
| `life_rpentomino_data.csv` | 3.6 KB |
| `life_rpentomino_stats.csv` | 12.1 KB |

### signal

- **Preset:** chord mode (C major, Fourier analysis + narrative WAV)
- **Status:** PASS
- **Duration:** 37.4 s
- **Listen for:** chord_narrative_full.wav — spoken guide to Fourier analysis; hear the chord buried in noise then recovered by the DFT

**Output files:**

| File | Size |
|------|------|
| `chord_animation.gif` | 2.8 MB |
| `chord_clean.wav` | 258.4 KB |
| `chord_narrative_full.wav` | 3.3 MB |
| `chord_noisy.wav` | 258.4 KB |
| `chord_recovered.wav` | 258.4 KB |
| `chord_recovery.png` | 80.5 KB |
| `chord_spectrum.csv` | 5.1 MB |
| `chord_spectrum.png` | 28.5 KB |
| `chord_waveform.png` | 85.5 KB |

### waves

- **Preset:** ripple mode, 6 listening points, circular membrane
- **Status:** PASS
- **Duration:** 51.9 s
- **Listen for:** ripple_audio.wav — four wavefront arrivals sweep left-to-right in stereo as the expanding ring reaches each listening point in sequence; reflected waves return from the boundary shortly after

**Output files:**

| File | Size |
|------|------|
| `ripple_audio.wav` | 3.4 MB |
| `ripple_data.csv` | 42.6 KB |
| `ripple.gif` | 3.2 MB |
| `ripple.png` | 98.7 KB |

### fluid

- **Preset:** Karman vortex street, Re=150, Strouhal frequency sonified
- **Status:** PASS
- **Duration:** 16 s
- **Listen for:** karman_audio.wav — a steady tone at the Strouhal frequency with clicks alternating 330 Hz / 220 Hz marking each vortex shed from the top and bottom of the cylinder -- the same pitch a wire or flagpole sings in the wind

**Output files:**

| File | Size |
|------|------|
| `karman_audio.wav` | 7.8 MB |
| `karman_data.csv` | 89.1 KB |
| `karman.gif` | 1.2 MB |

### quantum

- **Preset:** QHO coherent state, alpha=3.0 (large amplitude)
- **Status:** PASS
- **Duration:** 25.1 s
- **Listen for:** Smooth sinusoidal pitch — the quantum wave packet riding the harmonic potential

**Output files:**

| File | Size |
|------|------|
| `qho_audio.wav` | 2.1 MB |
| `qho_density.gif` | 2.9 MB |
| `qho_density.png` | 56 KB |
| `qho_timeseries.csv` | 16.3 KB |

### qubit

- **Preset:** rabi mode, continuous Rabi oscillation, Omega=1.5
- **Status:** PASS
- **Duration:** 4.8 s
- **Listen for:** qubit_rabi.wav — a continuously bending pitch tracing P(1)(t) = sin^2(Ωt/2) — the oscillation rate itself made audible, the same driven two-level system quantum/'s own coherent state sonifies from a different angle

**Output files:**

| File | Size |
|------|------|
| `qubit_rabi.csv` | 23.4 KB |
| `qubit_rabi.png` | 58.9 KB |
| `qubit_rabi.wav` | 3.7 MB |

### bell

- **Preset:** chsh mode, derived-optimal angles, S=2*Sqrt[2]
- **Status:** PASS
- **Duration:** 11.6 s
- **Listen for:** bell_chsh.wav — four notes build up the CHSH value term by term, then a sustained two-tone verdict — left holds the classical limit (S=2), right holds the actual measured S (2.83) — the audible gap is Bell's theorem, the result that won the 2022 Nobel Prize in Physics

**Output files:**

| File | Size |
|------|------|
| `bell_chsh.csv` | 231 B |
| `bell_chsh.gif` | 1.5 MB |
| `bell_chsh.png` | 21.8 KB |
| `bell_chsh.wav` | 3.3 MB |

### grover

- **Preset:** compare mode, N=64, binaural classical vs quantum race
- **Status:** PASS
- **Duration:** 114.9 s
- **Listen for:** grover_compare.wav — a binaural race: left channel ticks through an average-case classical search (32 queries), right channel ticks through Grover's algorithm (6 queries) — both start together, and the right channel's "found" chime rings out long before the left channel finishes, the quantum speedup made literally audible as a difference in time

**Output files:**

| File | Size |
|------|------|
| `grover_compare.csv` | 3.9 KB |
| `grover_compare.gif` | 2.4 MB |
| `grover_compare.png` | 62.9 KB |
| `grover_compare.wav` | 3.5 MB |

### hydrogen

- **Preset:** full emission spectrum, n=2 to n=8, chord then UV-to-IR sweep
- **Status:** PASS
- **Duration:** 24.5 s
- **Listen for:** spectrum_audio.wav — the chord of all 28 lines first, then a sweep from ultraviolet through the four bell-marked Balmer lines (the actual colour of hydrogen) to infrared; the same Rydberg formula behind every hydrogen spectrum ever measured, in any star or lab

**Output files:**

| File | Size |
|------|------|
| `spectrum_audio.wav` | 3.6 MB |
| `spectrum_chord.wav` | 258.4 KB |
| `spectrum_data.csv` | 2.9 KB |
| `spectrum.gif` | 1 MB |
| `spectrum_sweep.wav` | 723.6 KB |

### thermo

- **Preset:** Maxwell-Boltzmann distribution sweep, helium, 100K to 1000K
- **Status:** PASS
- **Duration:** 14.7 s
- **Listen for:** The spectrum broadening and rising in pitch as temperature climbs from 100K to 1000K, with a soft triple-tap at each step marking the most probable, mean, and RMS speeds

**Output files:**

| File | Size |
|------|------|
| `distribution_audio.wav` | 5.3 MB |
| `distribution_data.csv` | 7.4 KB |
| `distribution.gif` | 874.9 KB |

### quantum_statistics

- **Preset:** fermi_sea mode, T-0 step function sharpening to blurring
- **Status:** PASS
- **Duration:** 9.4 s
- **Listen for:** quantum_statistics_fermi_sea.wav — the textbook Fermi-Dirac step function, one chord per temperature: a bright, sharply-defined texture at the coldest step, softening into a duller, more even wash of sound as temperature rises and the step blurs — from thermo/'s classical Maxwell-Boltzmann gas to the deeper quantum statistics it is a limiting case of

**Output files:**

| File | Size |
|------|------|
| `quantum_statistics_fermi_sea.csv` | 19.4 KB |
| `quantum_statistics_fermi_sea.gif` | 601.5 KB |
| `quantum_statistics_fermi_sea.png` | 85.7 KB |
| `quantum_statistics_fermi_sea.wav` | 3.8 MB |

### montecarlo

- **Preset:** 2D Ising model sweep, 32x32 lattice, T 4.0 to 0.5
- **Status:** PASS
- **Duration:** 65.2 s
- **Listen for:** The loudest, most turbulent moment of the sweep is the phase transition itself — the system crossing from disordered noise into a steady, high-pitched ferromagnetic tone as it cools through T_c ≃ 2.269

**Output files:**

| File | Size |
|------|------|
| `sweep_audio.wav` | 13.7 MB |
| `sweep_data.csv` | 344.4 KB |
| `sweep.gif` | 3 MB |

### magnetic

- **Preset:** magnetic mirror, trapped particle bouncing between reflection points
- **Status:** PASS
- **Duration:** 153.2 s
- **Listen for:** mirror_audio.wav — pitch rises as the particle approaches each mirror point and falls as it retreats, with a sharp accent at every reflection — the same physics that traps solar-wind particles in Earth's Van Allen belts

**Output files:**

| File | Size |
|------|------|
| `mirror_audio.wav` | 8.1 MB |
| `mirror_data.csv` | 681 KB |
| `mirror.gif` | 2.9 MB |

### scattering

- **Preset:** Rutherford scattering discovery mode, Thomson vs Rutherford binaural comparison
- **Status:** PASS
- **Duration:** 30.7 s
- **Listen for:** discovery_audio.wav — binaural: left channel Thomson (quiet, confined to under one degree), right channel Rutherford (same background plus rare loud backscatter events) — the 1909-1911 experiment that discovered the atomic nucleus

**Output files:**

| File | Size |
|------|------|
| `discovery_audio.wav` | 7.4 MB |
| `discovery_data.csv` | 5.8 KB |
| `discovery.gif` | 2.1 MB |

### scattering

- **Preset:** Rutherford scattering scatter mode, one alpha particle, b=1.0 (90 degrees)
- **Status:** PASS
- **Duration:** 122.1 s
- **Listen for:** scatter_audio.wav — one alpha particle on its hyperbolic path: pitch and loudness rise as it approaches the nucleus (the loudness follows the repelling force), a click marks the closest approach, and the tone leaves at the scattering angle

**Output files:**

| File | Size |
|------|------|
| `scatter_audio.wav` | 7.4 MB |
| `scatter_data.csv` | 83.3 KB |
| `scatter.gif` | 1.3 MB |

### primes

- **Preset:** prime gap rhythm, 5000 primes
- **Status:** PASS
- **Duration:** 31.8 s
- **Listen for:** gaps_slow.wav at quarter tempo — twin-prime pairs as double-attacks; large gaps leave audible rests

**Output files:**

| File | Size |
|------|------|
| `gaps_animation.gif` | 1.9 MB |
| `gaps_audio.wav` | 2.5 MB |
| `gaps_slow.wav` | 10.1 MB |
| `gaps_stats.csv` | 128.7 KB |

### bayes

- **Preset:** coin bias inference, theta_true=0.7, 100 flips (uniform prior)
- **Status:** PASS
- **Duration:** 39.5 s
- **Listen for:** coin_audio.wav — the sound begins broad, every bias equally plausible, then narrows to a focused tone as 100 flips accumulate — probability updating made directly audible

**Output files:**

| File | Size |
|------|------|
| `coin_audio.wav` | 6 MB |
| `coin_data.csv` | 6.5 KB |
| `coin.gif` | 2.4 MB |

### images

- **Preset:** brightness mode, 2D Gaussian test image (64x64)
- **Status:** PASS
- **Duration:** 25.2 s
- **Listen for:** A smooth sweep from low pitch (dark edges) to high pitch (bright Gaussian peak) — the Hilbert curve makes spatially adjacent pixels adjacent in time

**Output files:**

| File | Size |
|------|------|
| `images_brightness_audio.wav` | 8.3 MB |
| `images_brightness_data.csv` | 209 KB |
| `images_brightness.gif` | 19 MB |
| `images_brightness.png` | 5.6 KB |

### mandelbrot

- **Preset:** mandelbrot mode, the classic set over the standard window
- **Status:** PASS
- **Duration:** 24.8 s
- **Listen for:** mandelbrot_mandelbrot.wav — the same Hilbert-traversal technique images/ uses, now sonifying escape-iteration count: calm, steady stretches deep inside or far outside the set, giving way to a rapid, chaotic pitch blur right at the boundary — measured, not just asserted, to be over 5 times jumpier than the interior and nearly 58 times jumpier than the exterior

**Output files:**

| File | Size |
|------|------|
| `mandelbrot_mandelbrot.csv` | 183.8 KB |
| `mandelbrot_mandelbrot.gif` | 9.1 MB |
| `mandelbrot_mandelbrot.png` | 21.3 KB |
| `mandelbrot_mandelbrot.wav` | 6.8 MB |

### relativity

- **Preset:** GW150914 chirp, 36+29 solar masses, 4x time stretch
- **Status:** PASS
- **Duration:** 34.9 s
- **Listen for:** chirp.wav — rising pitch and amplitude, abrupt merger, fading ringdown; this is what LIGO heard on 14 September 2015

**Output files:**

| File | Size |
|------|------|
| `chirp.gif` | 1.3 MB |
| `chirp.png` | 74.9 KB |
| `chirp_timeseries.csv` | 27.5 KB |
| `chirp.wav` | 308.4 KB |
| `gw150914.wav` | 308.4 KB |
| `gw170817.wav` | 1.3 MB |
| `stellar.wav` | 2.4 MB |

### cosmology

- **Preset:** CMB acoustic peaks, spectrum mode, simulated LCDM
- **Status:** PASS
- **Duration:** 5.9 s
- **Listen for:** cmb_spectrum_audio.wav — hear the Sachs-Wolfe plateau give way to the first acoustic peak swell at l≃220, then the second and third harmonics fading into the Silk damping tail

**Output files:**

| File | Size |
|------|------|
| `cmb_spectrum_audio.wav` | 4.2 MB |
| `cmb_spectrum_data.csv` | 89.8 KB |
| `cmb_spectrum.png` | 49.2 KB |

### blackbody

- **Preset:** Planck spectrum, solar T=5778K, chord then radio-to-X-ray sweep
- **Status:** PASS
- **Duration:** 20.2 s
- **Listen for:** spectrum_audio.wav — the full radio-to-X-ray curve as a single chord, two soft taps marking the narrow visible-light window, then a sweep through the same curve one bin at a time — notice how briefly the taps land relative to the whole sweep

**Output files:**

| File | Size |
|------|------|
| `spectrum_audio.wav` | 7.1 MB |
| `spectrum_data.csv` | 4.8 KB |
| `spectrum.gif` | 1.6 MB |
| `spectrum.png` | 35.5 KB |

### compton

- **Preset:** Compton scattering, discovery mode, Thomson vs Compton binaural
- **Status:** PASS
- **Duration:** 13.6 s
- **Listen for:** discovery_audio.wav — binaural: left channel Thomson (flat, no shift at any angle), right channel Compton (pitch measurably drops as angle increases) — the 1923 measurement that decided the wave/particle debate

**Output files:**

| File | Size |
|------|------|
| `discovery_audio.wav` | 7.4 MB |
| `discovery_data.csv` | 4 KB |
| `discovery.png` | 56.2 KB |

### quantum_tunnelling

- **Preset:** barrier, default preset, electron at 1eV vs a 2eV barrier
- **Status:** PASS
- **Duration:** 14.2 s
- **Listen for:** barrier_audio.wav — incoming tone, a marker click at the barrier, then a reflected tone and a transmitted tone sounding simultaneously, loud in proportion to probability — a classically impossible crossing, made audible

**Output files:**

| File | Size |
|------|------|
| `barrier_audio.wav` | 7.9 MB |
| `barrier_data.csv` | 137 B |
| `barrier.gif` | 217.5 KB |
| `barrier.png` | 12.4 KB |

### clt

- **Preset:** dice mode, sum of up to 10 fair six-sided dice
- **Status:** PASS
- **Duration:** 10.3 s
- **Listen for:** dice_audio.wav — a single die's flat, jagged, six-outcome sound smoothing into an unmistakable bell shape purely from summing more dice — the Central Limit Theorem's most recognisable illustration

**Output files:**

| File | Size |
|------|------|
| `dice_audio.wav` | 4 MB |
| `dice_data.csv` | 4.7 KB |
| `dice.gif` | 195.2 KB |
| `dice.png` | 35.9 KB |

### brownian

- **Preset:** ensemble mode, 150 walkers, sqrt(t) law
- **Status:** PASS
- **Duration:** 11.5 s
- **Listen for:** brownian_ensemble.wav — a single rising tone tracking the ensemble's average distance from the origin, its climb visibly slowing over time — displacement growing as the square root of time, not linearly, the same running-sum-of-random-steps setup as clt/, here embodied in real 2D space

**Output files:**

| File | Size |
|------|------|
| `brownian_ensemble.csv` | 253.5 KB |
| `brownian_ensemble.png` | 211.8 KB |
| `brownian_ensemble.wav` | 5.8 MB |

### trajectory

- **Preset:** voices mode, built-in test signal (three damped oscillations, an earthquake-like response)
- **Status:** PASS
- **Duration:** 137.7 s
- **Listen for:** Data from a file rather than from a model: three tones, left, centre and right, one for each direction of a point's motion. They rest on 220, 330 and 440 Hz, then swing up and down with the displacement, the centre tone a quarter period behind the left one and the right tone half a period behind, and the swings die away

**Output files:**

| File | Size |
|------|------|
| `voices_synthetic_audio.wav` | 11 MB |
| `voices_synthetic_data.csv` | 415 KB |
| `voices_synthetic.gif` | 17.9 MB |

## Audio Guide

All audio files are in `demo/<app>/output/`. The commands below are for Windows, the platform this report was made on; run them from the repository root, in an interactive desktop session (audio does not play over SSH).

- macOS: `afplay demo/<app>/output/<file>.wav`
- Linux: `aplay demo/<app>/output/<file>.wav`
- Windows PowerShell: `(New-Object Media.SoundPlayer "$PWD\demo\<app>\output\<file>.wav").PlaySync()`

```powershell
(New-Object Media.SoundPlayer "$PWD\demo\pendulum\output\double_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\lorenz\output\rossler_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\dynamical\output\sweep_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\dynamical\output\iterate_period3_window_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\henon\output\attractor_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\oscillator\output\iterate_period4_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\oscillator\output\sweep_talk_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\asteroids\output\asteroids_2026-12-13_2026-12-19.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\lagrange\output\l4_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\resonance\output\galilean_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\cellular\output\life_rpentomino_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\signal\output\chord_clean.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\signal\output\chord_narrative_full.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\signal\output\chord_noisy.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\signal\output\chord_recovered.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\waves\output\ripple_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\fluid\output\karman_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\quantum\output\qho_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\qubit\output\qubit_rabi.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\bell\output\bell_chsh.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\grover\output\grover_compare.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\hydrogen\output\spectrum_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\hydrogen\output\spectrum_chord.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\hydrogen\output\spectrum_sweep.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\thermo\output\distribution_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\quantum_statistics\output\quantum_statistics_fermi_sea.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\montecarlo\output\sweep_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\magnetic\output\mirror_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\scattering\output\discovery_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\scattering\output\scatter_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\primes\output\gaps_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\primes\output\gaps_slow.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\bayes\output\coin_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\images\output\images_brightness_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\mandelbrot\output\mandelbrot_mandelbrot.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\relativity\output\chirp.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\relativity\output\gw150914.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\relativity\output\gw170817.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\relativity\output\stellar.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\cosmology\output\cmb_spectrum_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\blackbody\output\spectrum_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\compton\output\discovery_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\quantum_tunnelling\output\barrier_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\clt\output\dice_audio.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\brownian\output\brownian_ensemble.wav").PlaySync()
(New-Object Media.SoundPlayer "$PWD\demo\trajectory\output\voices_synthetic_audio.wav").PlaySync()
```

### Most interesting file per app

- **pendulum**: Two bobs in binaural stereo — hear chaotic divergence between channels
- **lorenz**: Melodic chaos — smoother than Lorenz, almost improvisational but never repeating
- **dynamical**: The rhythm doubling at r=3, doubling again, dissolving into chaos near r=3.57, then a surprising return to a clean three-note rhythm at the period-3 window near r=3.83
- **dynamical**: A clean, repeating three-note rhythm — the period-3 window, a surprising island of order inside the chaotic region, heard here by iterating the map at a single fixed r rather than sweeping through it
- **henon**: The Hénon map's strange attractor — Michel Hénon's simplified model of a Poincaré section through the Lorenz attractor. Pan tracks x, pitch tracks y, and accent tones mark each turning point where the trajectory folds back on itself
- **oscillator**: From maps to a real physical system: a pendulum pushed by a periodic drive. A click marks every push; after the transient (an 880 Hz marker) the swing repeats only every fourth click — the period-doubling cascade the logistic map showed, here in a differential equation
- **oscillator**: The whole cascade in two minutes: the drive strength rises step by step, eight notes per step, and one repeated pitch becomes two, four and eight alternating pitches before the notes scatter into chaos; the sweep says "period two", "period four" and "chaos" as it passes them, as the logistic map's sweep does
- **asteroids**: Each asteroid is one note — pitch = miss distance, bright timbre = hazardous
- **lagrange**: l4_audio.wav — pitch follows angular velocity as the test particle librates around Jupiter's L4 Trojan point; pan sweeps with x-position in the co-rotating frame; accent tones mark each closest approach
- **resonance**: galilean_audio.wav — Ganymede plays C3, Europa plays C4, Io plays C5 — a two-octave chord locked in place by gravity for billions of years; count exactly 4 Io notes and 2 Europa notes between each Ganymede note
- **cellular**: Five cells grow chaotically for 300 generations — hear population rise and settle
- **signal**: chord_narrative_full.wav — spoken guide to Fourier analysis; hear the chord buried in noise then recovered by the DFT
- **waves**: ripple_audio.wav — four wavefront arrivals sweep left-to-right in stereo as the expanding ring reaches each listening point in sequence; reflected waves return from the boundary shortly after
- **fluid**: karman_audio.wav — a steady tone at the Strouhal frequency with clicks alternating 330 Hz / 220 Hz marking each vortex shed from the top and bottom of the cylinder -- the same pitch a wire or flagpole sings in the wind
- **quantum**: Smooth sinusoidal pitch — the quantum wave packet riding the harmonic potential
- **qubit**: qubit_rabi.wav — a continuously bending pitch tracing P(1)(t) = sin^2(Ωt/2) — the oscillation rate itself made audible, the same driven two-level system quantum/'s own coherent state sonifies from a different angle
- **bell**: bell_chsh.wav — four notes build up the CHSH value term by term, then a sustained two-tone verdict — left holds the classical limit (S=2), right holds the actual measured S (2.83) — the audible gap is Bell's theorem, the result that won the 2022 Nobel Prize in Physics
- **grover**: grover_compare.wav — a binaural race: left channel ticks through an average-case classical search (32 queries), right channel ticks through Grover's algorithm (6 queries) — both start together, and the right channel's "found" chime rings out long before the left channel finishes, the quantum speedup made literally audible as a difference in time
- **hydrogen**: spectrum_audio.wav — the chord of all 28 lines first, then a sweep from ultraviolet through the four bell-marked Balmer lines (the actual colour of hydrogen) to infrared; the same Rydberg formula behind every hydrogen spectrum ever measured, in any star or lab
- **thermo**: The spectrum broadening and rising in pitch as temperature climbs from 100K to 1000K, with a soft triple-tap at each step marking the most probable, mean, and RMS speeds
- **quantum_statistics**: quantum_statistics_fermi_sea.wav — the textbook Fermi-Dirac step function, one chord per temperature: a bright, sharply-defined texture at the coldest step, softening into a duller, more even wash of sound as temperature rises and the step blurs — from thermo/'s classical Maxwell-Boltzmann gas to the deeper quantum statistics it is a limiting case of
- **montecarlo**: The loudest, most turbulent moment of the sweep is the phase transition itself — the system crossing from disordered noise into a steady, high-pitched ferromagnetic tone as it cools through T_c ≃ 2.269
- **magnetic**: mirror_audio.wav — pitch rises as the particle approaches each mirror point and falls as it retreats, with a sharp accent at every reflection — the same physics that traps solar-wind particles in Earth's Van Allen belts
- **scattering**: discovery_audio.wav — binaural: left channel Thomson (quiet, confined to under one degree), right channel Rutherford (same background plus rare loud backscatter events) — the 1909-1911 experiment that discovered the atomic nucleus
- **scattering**: scatter_audio.wav — one alpha particle on its hyperbolic path: pitch and loudness rise as it approaches the nucleus (the loudness follows the repelling force), a click marks the closest approach, and the tone leaves at the scattering angle
- **primes**: gaps_slow.wav at quarter tempo — twin-prime pairs as double-attacks; large gaps leave audible rests
- **bayes**: coin_audio.wav — the sound begins broad, every bias equally plausible, then narrows to a focused tone as 100 flips accumulate — probability updating made directly audible
- **images**: A smooth sweep from low pitch (dark edges) to high pitch (bright Gaussian peak) — the Hilbert curve makes spatially adjacent pixels adjacent in time
- **mandelbrot**: mandelbrot_mandelbrot.wav — the same Hilbert-traversal technique images/ uses, now sonifying escape-iteration count: calm, steady stretches deep inside or far outside the set, giving way to a rapid, chaotic pitch blur right at the boundary — measured, not just asserted, to be over 5 times jumpier than the interior and nearly 58 times jumpier than the exterior
- **relativity**: chirp.wav — rising pitch and amplitude, abrupt merger, fading ringdown; this is what LIGO heard on 14 September 2015
- **cosmology**: cmb_spectrum_audio.wav — hear the Sachs-Wolfe plateau give way to the first acoustic peak swell at l≃220, then the second and third harmonics fading into the Silk damping tail
- **blackbody**: spectrum_audio.wav — the full radio-to-X-ray curve as a single chord, two soft taps marking the narrow visible-light window, then a sweep through the same curve one bin at a time — notice how briefly the taps land relative to the whole sweep
- **compton**: discovery_audio.wav — binaural: left channel Thomson (flat, no shift at any angle), right channel Compton (pitch measurably drops as angle increases) — the 1923 measurement that decided the wave/particle debate
- **quantum_tunnelling**: barrier_audio.wav — incoming tone, a marker click at the barrier, then a reflected tone and a transmitted tone sounding simultaneously, loud in proportion to probability — a classically impossible crossing, made audible
- **clt**: dice_audio.wav — a single die's flat, jagged, six-outcome sound smoothing into an unmistakable bell shape purely from summing more dice — the Central Limit Theorem's most recognisable illustration
- **brownian**: brownian_ensemble.wav — a single rising tone tracking the ensemble's average distance from the origin, its climb visibly slowing over time — displacement growing as the square root of time, not linearly, the same running-sum-of-random-steps setup as clt/, here embodied in real 2D space
- **trajectory**: Data from a file rather than from a model: three tones, left, centre and right, one for each direction of a point's motion. They rest on 220, 330 and 440 Hz, then swing up and down with the displacement, the centre tone a quarter period behind the left one and the right tone half a period behind, and the swings die away

## Re-running

```sh
wolframscript -file demo.wl                                    # full run
# macOS / Linux:
NASA_API_KEY=$NASA_API_KEY wolframscript -file demo.wl         # with asteroids
# Windows PowerShell:
# $env:NASA_API_KEY='your_key'; wolframscript -file demo.wl
wolframscript -file demo.wl -- --check-only                    # verify outputs
```