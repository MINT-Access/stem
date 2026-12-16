# Verification: polish, task 4

2026-12-15, macOS 26 (ARM64), Wolfram Engine. Nothing is committed.

The task has five items:

1. The asteroids closest-approach tone.
2. Scattering's missing apex.
3. Byte-stable PNGs.
4. The loudness gain step.
5. The lorenz limiter.

Measurements come from scratch scripts. Some ran in an instrumented git
worktree that logged EventLayer's events and the buffer `RenderAudio`
received; the worktree was removed afterwards. Before/after comparisons
ran HEAD (`e2bec48`) and the working tree side by side, with the same
seeds.

## 1. asteroids: the approach detector

**Cause.** `asteroids/src/sonify.wl` asked `SonifyTrajectory` for
`{"approach"}` events. Its own header said "no detection is implemented
for this type", and `EventLayer` had no branch for it, so the event list
was always empty. `sonification.events.closest_approach_tone: true` in
`asteroids/config.json` was read nowhere.

One correction to the task: the README did not describe a tone. Its
sonification table had no row for one. The tone existed only as the
config key and the `"approach"` request.

**Detector** (stem-core `EventLayer`, `"approach"`):

- The distance is d = `Norm[{x, y, z}]` by default. When
  `sonification.events.approach_axis` is `"x"`, `"y"` or `"z"`, it is the
  absolute value of that column instead.
- An event is a local minimum of d:
  - strict, i.e. lower than both neighbours; or
  - an endpoint lower than its one neighbour, because a trajectory that
    closes in until it ends has its closest approach at the end.
- The minimum must also lie in the closer half of the range:
  d ≤ min + 0.5 (max − min). This mirrors apex's "above half the
  maximum".
- Intensity is 1 at the closest point and 0.5 at the threshold.
- The marker is the existing approach noise click: 40 ms, 1.4–2.8 kHz.

**asteroids.** asteroids sets `approach_axis` to `"y"`, the miss distance
in km. It requests the events only when `closest_approach_tone` is true.

The order is farthest → closest, so there is one minimum: the last,
closest asteroid.

**Default run** (2026-12-09 to 2026-12-15, live NeoWs data, 10 asteroids):

- Events: 1. It is `approach` at t = 22.78 s of a 23.45 s WAV,
  intensity 1.
- The 40 ms window at 22.78 s measures −23.15 dBFS with
  `closest_approach_tone=false` and −20.81 dBFS with the tone (+2.33 dB).
- Outside that window the two WAVs differ by at most −84.3 dBFS. They
  have the same seed, and the overall level differs by a factor of 0.999.
- Loudness: −17.00 LUFS both ways.

**Docs:**

- asteroids README: a "Closest approach" row in the sonification table.
- `docs/APPS.md`: a `sonification.events.closest_approach_tone` row.
- stem-core AGENTS: the detector's definition under `EventLayer`.

**Test:** `stem-core/tests/test_events.wl` (new, 13 tests) covers:

- a distance falling to the end, and one rising from the start;
- an interior 3D minimum;
- a minimum in the far half, which is rejected;
- `approach_axis`;
- marker placement, and events after the end of the audio.

## 2. scattering scatter: 0 apex events

There were two causes, and both had to be fixed before the click sounded.

**Sign.** The `y` column was `Log[1/r]`. At b = 1, r runs from 20 down
to 2.414 and back, so y is negative everywhere: −3.00 at the ends and
−0.88 at periapsis.

The apex detector looks for local maxima of `|y|` above half its maximum.
But `|y|` is smallest at periapsis, and its largest values are the two
endpoints, which are not interior points, so the detector found 0 events.

The column is now `Log[rMax/r]`, which is ≥ 0 and peaks at periapsis.
SpatialLayer rescales the pitch column over its own min..max, so the
constant shift does not change the pitch. Outside the click, the HEAD
WAV and the new WAV are bit-identical: largest difference −240 dBFS,
level ratio 1.0000.

The AGENTS.md text ("`Log[1/r]` peaks exactly at periapsis … fires
exactly at closest approach") described the intent, not what happened.
It has been rewritten.

**Time units.** With the sign fixed, the apex was found at t = 22.19.
That is the trajectory's own time, in scaled units running 0..44.47, but
the audio is 20 s long.

`SpatialLayer` and `MotionLayer` stretch the trajectory's time span over
the audio. `EventLayer` places an event at `t / duration`. So the click
fell after the end of the audio and was skipped.

scattering now passes `EventLayer` a copy of the trajectory with its time
column rescaled to audio seconds. Spatial and Motion keep the original,
so the tremolo rate is unchanged.

**Result:** 1 apex event at 9.98 s of the 20 s sonification (30.53 s in
the WAV, after the 20.55 s intro), intensity 1.

**Found, not changed:**

- **The same mismatch in other apps.** Other apps have the same
  time-unit mismatch between EventLayer and the other two layers
  (default runs):

  | App | t span | Audio | Events | Past the end |
  |---|---|---|---|---|
  | brownian | 0–20 | 10 s | 159 | 151 |
  | henon | 0–2000 | 10 s | 732 | 728 |
  | lagrange l4 | 0–37.70 | 18.85 s | 8 | 5 |
  | qubit | 0–150 | 10 s | 4 | 4 |
  | asteroids | 0–22.78 | 23.45 s | 1 | 0 (0.67 s early) |

  These match: pendulum, lorenz, primes, quantum (qho, box) and waves
  (ripple, interference).

  Fixing EventLayer itself is one line. But henon would then get 732
  clicks in 10 s instead of 4, and brownian 159 instead of 8, so each app
  needs a decision on marker density first. Logged as backlog #49.
- **Periapsis is silent.** Volume follows speed, and a repelled alpha
  particle is slowest at closest approach, so MotionLayer's envelope is 0
  there. The quarter second at periapsis measures −78.6 dBFS at HEAD,
  against −16 dBFS at the ends.

  The intro's "rising pitch and volume as the particle approaches" is
  wrong about volume. The new click (−31.3 dBFS over its 40 ms) is now
  the only sound at that moment. Logged as backlog #50.

## 3. ExportPNG: byte-stable PNGs

`StripPNGTimestamps` moved from chaos-talk's `make_assets.wl` into
`stem-core/src/export.wl`, unchanged. `ExportPNG` calls it after every
export. It drops two chunks: `eXIf`, and the `tEXt` "Creation Time". It
copies every other chunk as it is, CRCs included.

chaos-talk's `ExportFigure` now calls `ExportPNG`, and its own copy is
gone.

**cosmology `--simulation.mode=sky`, two runs each:**

| | cmb_sky.png | GIF, WAV, CSV |
|---|---|---|
| HEAD | different (8426 bytes) | identical |
| now | identical (8171 bytes) | identical |

- **Chunks.** HEAD has IHDR, eXIf, pHYs, tEXt(Software), tEXt(Creation
  Time), IDAT, IEND. Now: IHDR, pHYs, tEXt(Software), IDAT, IEND.
- **Pixels.** HEAD's and the new PNG's pixels are identical: 64 × 64,
  `ImageData` equal.
- **chaos-talk.** `make_assets.wl -- --only=figures` regenerated all 17
  figure PNGs. All are byte-identical to those written before the move.
- **Test.** In `test_gifsync.wl`, two `ExportPNG` calls a second apart
  give the same bytes, the timestamp chunks are gone, and IHDR, pHYs,
  IDAT and the pixel size are kept.

## 4. NormalizeToLoudness: one gain step

**Cause.** BS.1770 integrated loudness is not linear in gain. The
absolute gate is fixed at −70 LUFS, so a gain change moves quiet blocks
across it. That changes the set of blocks behind the relative gate
(mean − 10 LU), and so the reading.

lagrange l4 (limiter off) has 49 of its 185 blocks between −80 and
−60 LUFS. Measured on its file:

| Gain | Change in reading |
|---|---|
| −12 dB | −11.85 dB |
| −6 dB | −5.93 dB |
| ±1 dB | exact |
| +6 dB | +5.72 dB |
| +12 dB | +11.65 dB |

Its one gain step therefore landed at −16.927 LUFS. lagrange l5, whose
blocks sit far above the gate (2 below −70), is exact at +12 dB.

**Fix.** After the first gain step, `NormalizeToLoudness` now measures
again and corrects:

- up to 3 more passes;
- it stops within 0.01 LU;
- then comes the peak-ceiling backstop, as before.

A file already within 0.01 LU after the first step is not touched again,
so its output is byte-identical.

**Before → after**, 16-bit WAV files, stem-core meter:

| Run | Before | After | WAV |
|---|---|---|---|
| lagrange l4, limiter off | −16.927 LUFS, −4.74 dBFS | −17.000 LUFS, −4.82 dBFS | changed |
| lagrange l4 (limiter on) | −17.00 | −17.00 | byte-identical |
| lagrange l1 | −17.00 | −17.00 | byte-identical |
| pendulum | −17.00 | −17.00 | byte-identical |
| henon | −17.00 | −17.00 | byte-identical |
| mandelbrot | −17.00 | −17.00 | byte-identical |
| cellular | −17.00 | −17.00 | byte-identical |
| qubit | −17.00 | −17.00 | byte-identical |
| montecarlo sweep | −17.009 | −17.009 | byte-identical |

montecarlo's 0.009 LU is the peak ceiling: its peak is at 0.97
(−0.26 dBFS). An extra gain pass cannot change it.

**Test** (`test_loudness.wl`, 33 tests): a 1 kHz tone decaying 60 dB over
20 s. One gain step lands at −17.119 LUFS; `NormalizeToLoudness` brings it
within 0.01 LU of −17.

## 5. lorenz: the limiter rule

**Rule** (task 1): the limiter stays on only if the maximum gain
reduction is ≤ 3 dB and the contrast changes by ≤ 1 dB. Contrast is the
loudest minus the quietest 1 s window (0.1 s hop, above −60 dBFS), on the
same windows before and after.

**Method.** The buffer `RenderAudio` receives was normalised both ways
and written as 16-bit WAVs, and those files were measured.

| Run | Plain LUFS | Limited LUFS | Max reduction | Contrast plain → limited | Change |
|---|---|---|---|---|---|
| default | −21.92 | −17.01 | 10.11 dB | 41.57 → 34.89 dB | −6.68 |
| classic | −24.99 | −17.01 | 12.17 | 36.69 → 29.17 | −7.51 |
| butterfly | −21.30 | −17.01 | 6.70 | 28.51 → 25.60 | −2.91 |
| stable | −19.02 | −17.01 | 2.90 | 34.21 → 33.89 | −0.32 |
| wild | −23.61 | −17.02 | 12.04 | 15.96 → 7.99 | −7.97 |
| slow | −26.42 | −17.01 | 13.73 | 34.04 → 26.19 | −7.85 |
| rho9996 | −26.82 | −17.04 | 16.54 | 19.49 → 10.76 | −8.74 |
| rossler (never limited) | −17.00 | −17.01 | 0.10 | 46.94 → 46.92 | −0.02 |

Every plain peak is −0.26 dBFS (the 0.97 ceiling), and every limited peak
is −1.00 dBFS.

**Decision: off.**

- **Why.** The default run fails both limits, and so does every preset but
  `stable`. Six of seven runs failing is a property of the mode, not of
  one preset, so a per-preset exception was not added.
- **Config.** `lorenz/config.json`: `audio.limiter.enabled` is false. The
  block stays, so `--audio.limiter.enabled=true` turns it back on; that
  run gives 10.11 dB and −17.01 LUFS, as before.
- **Console.** `lorenz/main.wl` prints the limiter sentence only when the
  limiter ran. Otherwise it prints `STEMLoudnessShortfallLine`, checked on
  the default run:

  > Loudness: lorenz_audio.wav measures -21.92 LUFS, below the -17 LUFS
  > target, because the signal's own peaks carry the information (the
  > fast swings at the top of the pitch range and the apex clicks on
  > them), so they are not limited.
- **Docs.** lorenz README gives the measured reason. lorenz AGENTS has
  the table above. The lorenz row in `docs/APPS.md` is updated. The
  stem-core AGENTS limiter example now shows lagrange's `["l4"]`.

## Tests

Every test file exited 0:

| File | Result |
|---|---|
| stem-core/tests/test_events.wl (new) | 13 passed |
| stem-core/tests/test_gifsync.wl | 57 passed |
| stem-core/tests/test_loudness.wl | 33 passed |
| stem-core/tests/test_speech.wl | 27 passed |
| asteroids/tests/test_analyse.wl | 33 passed |
| scattering/tests/test_model.wl | Failed: 0 |
| lorenz/tests/test_model.wl | 34 passed |
| cosmology/tests/test_model.wl | 27 passed |
| lagrange/tests/test_model.wl | Failed: 0 |
| pendulum/tests/test_model.wl | 18 passed |
| henon/tests/test_model.wl | 44 passed |
| brownian/tests/test_model.wl | 24 passed |
| qubit/tests/test_model.wl | 33 passed |
| primes/tests/test_model.wl | 17 passed |
| quantum/tests/test_model.wl | 14 passed |
| waves/tests/test_model.wl | 23 passed |
| montecarlo/tests/test_model.wl | 19 passed |
| mandelbrot/tests/test_model.wl | 27 passed |
| cellular/tests/test_model.wl | 16 passed |
| images/tests/test_model.wl | 51 passed |

`test_events.wl` is listed in AGENTS.md. stem-core AGENTS' count of
guarded test files was 37 and is now 39; HEAD already had 38.

## Smoke test

`tools/smoke_test.sh --quick` (`smoke_test_MacOSX-ARM64_2026-12-15_2320.txt`,
exit 0):

- **Apps:** 7 of 7 OK (dynamical, henon, images, mandelbrot, oscillator,
  pendulum, signal), every WAV at −17 LUFS. Peaks and GIF−WAV
  differences are the same as in the previous run (`…_1903.txt`).
- **GIFs:** every export succeeded.
- **demo.wl --quick:** OK, 4/4 runs passed, no step skipped.
- **Messages:** none.

The quick set runs none of the apps changed here (asteroids, scattering,
lorenz, cosmology). Those were checked by their tests and the runs above.

## Files changed

- **stem-core:**
  - `sonification.wl`: the approach detector.
  - `src/export.wl`: `ExportPNG` and `StripPNGTimestamps`.
  - `src/synth.wl`: `NormalizeToLoudness` correction passes.
  - `tests/test_events.wl` (new), `tests/test_gifsync.wl`,
    `tests/test_loudness.wl`.
  - `AGENTS.md`.
- **asteroids:** `src/sonify.wl`, `README.md`, `AGENTS.md`.
- **scattering:** `src/sonify.wl`, `AGENTS.md`.
- **lorenz:** `config.json`, `main.wl`, `README.md`, `AGENTS.md`.
- **Docs:** `AGENTS.md`, `docs/APPS.md`, `docs/PRE_RELEASE_REFINEMENTS.md`
  (#49 and #50), this file.
- **Outside this repo:** `~/Projects/chaos-talk/make_assets.wl`, where
  `ExportFigure` now uses `ExportPNG`. That directory is not a git
  repository; the previous file is at
  `/private/tmp/claude-501/s/134769791420/scratchpad/make_assets.wl.bak`.
