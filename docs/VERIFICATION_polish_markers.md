# Verification: polish task 3 (markers, mandelbrot tail, waves GIF size)

Date: 2026-12-15, macOS (MacOSX-ARM64), Wolfram Engine, at most two kernels
at a time. Not committed.

## 1. Marker collisions

### What the backlog item actually describes

The task said dynamical's period-4 preset sounds 880 Hz and 440 Hz tones
that coincide with stem-core's apex markers. That does not hold:
- dynamical's iterate mode (presets incl. `period4`) plays only discrete
  notes on the C minor pentatonic scale from C3 (130.81 Hz). That scale
  holds neither 440 nor 880 Hz.
- dynamical never calls stem-core's `EventLayer`, so its WAVs contain no
  apex or crossing markers.

The October item is backlog #47 (`docs/PRE_RELEASE_REFINEMENTS.md`). It is
about meaning across apps: in the apps that use `EventLayer`, 880 Hz marks
an apex and 440 Hz a zero crossing, while in dynamical, henon and
oscillator the same pitches mark the period-4 bifurcation, the onset of
chaos and the end of the transient.

### Collisions inside one WAV (EventLayer apps, measured)

Measurement:
- A scratch copy of stem-core's `MixLayers` (worktree only, not in the
  repo) recorded the carrier pitch at every event the WAV marks.
- Each EventLayer app was run with its default seed and config.
- "Within 0.5 st" counts events where the marker's frequency was within
  half a semitone of the carrier sounding at that moment.

| App, mode | Carrier range | Events | Apex 880 Hz: within 0.5 st / 1 st | Crossing 440 Hz: within 0.5 st / 1 st | Octave-equivalent (0.5 st) |
|---|---|---|---|---|---|
| pendulum (double), rod 1 | 220–660 Hz | 27 apex, 21 crossing | 0 / 0 | 0 / 0 | 19 apex, 19 crossing |
| pendulum (double), rod 2 | 220–660 Hz | 16 apex, 29 crossing | 0 / 0 | 1 / 2 | 6 apex, 4 crossing |
| lorenz | 80–1200 Hz | 48 apex | 0 / 0 | — | 3 |
| lorenz rossler | 80–1200 Hz | 7 apex | 0 / 0 | — | 0 |
| henon attractor | 110–880 Hz | 732 apex | 0 / 0 | — | 0 |
| qubit gates | 110–880 Hz | 4 apex | 0 / 0 | — | 0 |
| brownian walk | 110–880 Hz | 159 apex | 0 / 0 | — | 0 |
| primes ulam | 120–1000 Hz | 25 apex | 0 / 2 | — | 0 |
| quantum qho | 110–880 Hz | 1 apex, 4 crossing | **1 / 1** (carrier at 880 Hz) | 0 / 0 | 1 |
| quantum box | 110–880 Hz | 1 apex | **1 / 1** (carrier at 880 Hz) | — | 1 |
| lagrange l4 | 110–880 Hz | 7 apex, 1 crossing | 0 / 1 | 0 / 0 | 0 |
| scattering scatter, asteroids, lagrange l1, montecarlo critical, qubit rabi, primes gaps | — | 0 | — | — | — |

- **Unison collisions:** quantum, both modes. The apex marker lands exactly
  on the carrier's 880 Hz top, because the apex is the maximum of |y| and
  y is mapped to pitch.
- **Near collisions:** one pendulum crossing within 0.5 st, and a few
  within 1 st (pendulum, primes, lagrange).
- **Octaves:** in pendulum most markers sit an octave or two above the
  carrier. The apex (|y| maximum) is the bob's lowest point, which maps to
  the bottom of the 220–660 Hz range.

### Change (decided with the user: EventLayer markers only, as noise)

Every data tone in the project is a sine. Making the EventLayer markers
noise clicks therefore separates them from data in every app, and removes
the shared pitches of #47 at the same time.

| Marker (stem-core `EventLayer`) | Before | After |
|---|---|---|
| apex | sine burst 880 Hz, 40 ms, decay e^(-8 i/len), peak 0.5 × intensity | band-limited noise 2.8–5.6 kHz (99 % of energy in band, centroid 4.3 kHz), same length, decay and peak |
| crossing | sine burst 440 Hz, same envelope | noise 0.7–1.4 kHz (81 % in band, centroid 1.0 kHz) |
| approach | sine burst 660 Hz | noise 1.4–2.8 kHz (93 % in band, centroid 2.3 kHz) |
| other | sine burst 550 Hz | noise 1–2 kHz |

- Implementation: 201-tap FIR band-pass (`BandpassFilter`) on uniform
  noise, cut to 40 ms after a 256-sample run-in, then the old envelope,
  scaled to peak 1.
- The noise is drawn inside `BlockRandom[SeedRandom[1009]; ...]`. Every
  burst of a type is identical, and the run's seeded stream is untouched,
  which was checked: the next draw after a burst equals the draw without
  one. Outputs stay byte-identical per seed.
- Affected WAVs: pendulum, lorenz, henon (attractor), qubit (gates),
  brownian, primes (ulam), quantum, lagrange (l4). Their GIFs and CSVs do
  not change.
- lorenz (limiter on): maximum gain reduction 10.22 → 10.11 dB, still
  −17.0x LUFS, peak −1 dBFS.

### Events after the end of the audio (found by the smoke test, fixed)

With the first version of the noise markers, the quick smoke test measured
henon's WAV at **−39.49 LUFS** (peak −0.26 dBFS), and brownian came out at
−23.40 LUFS.
- Cause: `EventLayer` clipped every event's start to the buffer, so apex
  events after the end of the audio (`sonification.duration` shorter than
  the trajectory) all landed on the last sample. Only their first sample
  fit there.
- For the old sine bursts that sample is sin 0 = 0, so the pile-up was
  silent. A noise burst starts at full amplitude, and the stack made one
  0.97 spike, 24 dB above the rest of the file (henon, at 28.57 s, the end
  of the notes). The peak ceiling then pulled the whole file down.
- Fix: an event whose start falls after the end of the audio is skipped,
  which is what the old bursts amounted to there; events at t ≤ 0 still
  start at sample 1.

Loudness of every EventLayer WAV, before the change, then after the fix:

| WAV | Before (sine markers) | First noise version | After fix |
|---|---|---|---|
| pendulum double | −17.00 LUFS, peak −4.52 dBFS | −17.00, −3.71 | −17.00, −3.71 |
| lorenz | −17.02, −1.00 (limited) | −17.01, −1.00 | −17.01, −1.00 |
| henon attractor | −17.00, −1.72 | **−39.49, −0.26** | −17.00, −1.72 |
| brownian walk | −17.00, −3.98 | **−23.40, −0.26** | −17.00, −3.98 |
| quantum qho | −17.00, −11.10 | −17.00, −10.51 | −17.00, −10.51 |
| quantum box | — | −17.00, −10.07 | −17.00, −10.07 |
| lagrange l4 | −17.00, −4.81 | −17.00, −4.82 | −17.00, −4.82 |
| primes ulam | −17.00, −1.08 | −17.00, −0.71 | −17.00, −0.71 |
| qubit gates | — | −17.00, −4.25 | −17.00, −4.25 |

Unchanged, as the task asked: dynamical's and oscillator's announcements,
reference tones and markers, including oscillator's 880 Hz
end-of-transient marker. Its comment no longer calls it "the same marker
the trajectory apps use".

### Inventory of fixed markers (not changed unless listed above)

From grep of every `src/sonify.wl` for literal frequencies in marker
calls. "In data range" means the marker frequency lies inside the range the
same WAV's data tones use (from code and config). That a marker can
coincide does not mean it does; these were not measured, by the agreed
scope.

| App | Marker (what it marks) | Frequency, length | In data range |
|---|---|---|---|
| stem-core EventLayer | apex / crossing / approach | **was 880 / 440 / 660 Hz sine, now noise clicks** | was yes (see table above) |
| dynamical | first period-doubling / period-4 / chaos onset / period-3 window (sweep, lyapunov) | 660 / 880 / 440 / 528 Hz, 80–120 ms | yes (notes 131–1047 Hz); kept |
| dynamical, oscillator | separation saturation (divergence) | 1320 Hz, 120 ms | above notes; kept |
| oscillator | period 2 / chaos / window (sweep) | 660 / 440 / 528 Hz | kept |
| oscillator | end of transient (iterate) | 880 Hz, 40 ms | kept |
| oscillator | drive-maximum click | 2500 Hz, 4 ms | kept |
| henon | first doubling / chaos onset / window (sweep) | 660 / 440 / 528 Hz | yes (notes from 131 Hz) |
| henon | reverse-mode segment marker | 990 Hz, 100 ms | between scale notes (≈1 st from 932 and 1047 Hz) |
| bayes | evidence accents | 440 / 528 / 660 Hz, 120–200 ms | spectral partials from 131 Hz: yes |
| montecarlo | T_c crossing / sign flip / χ peak | 440 / 220 / 660 Hz, 150 / 50 / 100 ms | yes (carrier 110–880 Hz) |
| qubit | gate accent | 660 Hz, 80 ms | yes (carrier 110–880 Hz) |
| scattering | backscatter accent (distribution, discovery) | 660 Hz, 80 ms | yes (220–1760 Hz) |
| hydrogen | bell | 660 Hz | not checked |
| blackbody | bell | 880 Hz | not checked |
| images | orientation clicks 25/50/75 % | 880 Hz, 50 ms | colour mode notes 131–392 Hz: no; brightness: not checked |
| mandelbrot | orientation clicks 25/50/75 % | 880 Hz, 50 ms | yes (200–2200 Hz) |
| mandelbrot | zoom level chime | 220 × 1.5^level Hz, 250 ms | yes |
| compton | click / accent | 1500 Hz / 880 Hz, 60 ms | not checked |
| quantum_tunnelling | click / accent | 1500 / 1800 Hz | not checked |
| magnetic | event bursts | 440 Hz | yes (carrier 110–880 Hz) |
| fluid | shedding onset / turbulent transition (strouhal) | 880 / 200 Hz | not checked |
| cellular | event bursts | 150 / 900 Hz | at the edges of the 150–900 Hz note range |
| thermo | event burst | 220 Hz, 150 ms | not checked |
| resonance | gap / Cassini bursts | 220 Hz, 120–150 ms | not checked |

### Found on the way (not changed)

- **asteroids:** it asks `SonifyTrajectory` for `{"approach"}` events, but
  `EventLayer` has no approach detector. Only apex and crossing are
  implemented, so the "closest approach tone" never sounds: 0 events were
  measured.
- **scattering:** scatter mode requests `"apex"` (the periapsis accent its
  AGENTS.md describes), but the default run produced 0 apex events.

## 2. Mandelbrot's final marker

Not reproduced. Nothing is cut at the end of any mode's WAV, so no change
was made.

| WAV (current code) | Length | Last 0.5 s peak | Last sound above −40 dBFS ends | Last sample |
|---|---|---|---|---|
| mandelbrot | 81.23 s | −∞ (digital silence) | 0.99 s before the end | 0 |
| julia | 77.89 s | −∞ | 0.99 s before the end | 0 |
| zoom | 115.31 s | −14.52 dBFS | 0.19 s before the end | 0 |

- **Export length:** mandelbrot and julia end with `overlay_fade_seconds`
  (1.0 s) of silence. Zoom ends with its 0.2 s gap after the last level's
  pixel notes, and every 6 ms note carries its own decay envelope.
- **Marker placement:** there is no marker at the end in any mode. The
  orientation clicks sit at 25, 50 and 75 % of the traversal, and zoom's
  chime starts each level.
- **Amplitude clipping:** `AddQuadrantClicks` hard-clips its sum at ±1, but
  no click reaches it. The click peaks are 0.099 / 0.176 / 0.099, and the
  sum peaks 0.856 / 0.924 / 0.869 (mandelbrot), 0.856 / 0.924 / 0.865
  (julia): 0 samples over 1.
- **Limiter:** mandelbrot uses `NormalizeToLoudness` without the limiter.
- **GIF vs WAV:** zoom's GIF is 0.189 s longer than the WAV, less than one
  0.5 s frame, so `SyncWAVToGIF` does not pad, and nothing is cut.

If the clipping was heard somewhere else, such as a video made from these
files or an older output, that file would need checking.

## 3. waves GIF size

A bug, not a tiny tile on purpose:
- `AnimateRipple` built a 60 × 60 raster and wrapped it as
  `Image[raster, ImageSize -> 280]`. `ImageSize` on an `Image` is only a
  display hint; `ExportGIF` (`STEMRasterize[img_Image] := img`) writes an
  Image at its data size, so the GIF was 60 × 60 px on every platform.
- Interference mode has the same bug: its raster is 80 × 40 with
  `ImageSize -> {480, 240}`. Its old size comes from the code; only
  ripple's 60 × 60 was measured (earlier smoke reports and the
  determinism runs).

Fix: a new `WavesFrame[raster, factor]` scales the raster up by a whole
factor with nearest-neighbour resampling, so pixels and the LP dot stay
sharp. A 4 × 4 block was checked to equal its source pixel exactly. The
waves docs give no pixel size; the `ImageSize` values in the code (280,
and 480 × 240) are the intended sizes.

| GIF | Before | After | Frames | GIF − WAV |
|---|---|---|---|---|
| ripple.gif | 60 × 60 px, 473 kB | 280 × 280 px (70 × 70 raster × 4), 3.37 MB | 154 at 0.13 s (unchanged) | +0.02 s (unchanged; 20.02 s vs 20 s) |
| interference.gif | 80 × 40 px | 480 × 240 px (80 × 40 × 6), 4.88 MB | 145 at 0.11 s | −0.05 s (15.95 s vs 16 s) |

Ripple's raster went from 60 to 70 pixels across, so that 280 is a whole
multiple. The run took 18 s.

## Tests

All exit 0:

| Tests | Passed |
|---|---|
| waves | 23 |
| pendulum | 18 |
| lorenz | 34 |
| henon | 44 |
| qubit | 33 |
| brownian | 24 |
| primes | 17 |
| quantum | 14 |
| lagrange | all, 0 failed |
| scattering | all, 0 failed |
| montecarlo | 19 |
| oscillator | 108 |
| mandelbrot | 27 |
| stem-core test_gifsync | 54 |
| stem-core test_loudness | 31 |

henon, brownian and pendulum were run again after the end-of-audio fix:
44, 24 and 18 passed.

All runs OK: waves (ripple, interference), pendulum, lorenz, henon, qubit
gates, brownian, primes, quantum (qho, box), lagrange, scattering,
mandelbrot (zoom, julia).

## Smoke test

`tools/smoke_test.sh --quick`, after the end-of-audio fix
(`smoke_test_MacOSX-ARM64_2026-12-15_1903.txt`):

- 7 of 7 apps wrote a WAV, every one at −17 LUFS: henon −1.72 dBFS
  peak, pendulum −3.71.
- Every GIF export succeeded, and pendulum frame clipping passed.
- demo.wl --quick: OK, 4/4 runs passed.
- Messages: none.

The run before the fix (`…_1848.txt`) also reported 7/7 OK and no
messages, but with henon at −39.49 LUFS (see section 1).
