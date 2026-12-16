# Verification: event timing and density (polish task 5, backlog #49)

2026-12-16, macOS 26 (ARM64), Wolfram Engine. Nothing is committed.

## Change

**Timing** (stem-core `EventLayer`). Events are now placed the way
`SpatialLayer` and `MotionLayer` place the trajectory: the span
`First[t]..Last[t]` is stretched over samples 1..n of the audio, whatever
units `t` is in.

- `EventSample` maps a time to its sample. It is the inverse of
  SpatialLayer's
  `times = Rescale[Range[nSamples], {1, nSamples}, {t0, t1}]`.
- **Before:** an event went to sample `t / duration × n`, in the
  trajectory's own time. Where the span and the audio differed, events fell
  past the end and were skipped.
- **End of the audio:** a burst that would run past the end is moved back
  so it ends on the last sample. Without that, an event at the very end of
  the span (asteroids' closest approach, the last point) mapped to the last
  sample and kept 1 of its 1764 samples. It now fills the last 40 ms:
  −24.05 dBFS there, against −45.11 dBFS with the tone off.
- **scattering:** the copy of its trajectory with the time column
  rescaled to seconds (polish task 4) is removed. Its periapsis click
  stays where it was, within one sample: the WAVs differ only between
  30.53 and 30.57 s.

**Density** (`sonification.events.max_events`, default 24, 0 = no cap).

- **Strongest first.** `EventCap` keeps the strongest events by intensity.
  Whole groups of equal intensity are kept while they fit.
- **Ties at the cut.** The group the cut falls in is thinned evenly over
  its time order, taking the elements at positions
  `Round[(j − 0.5) n / k + 0.5]`, j = 1..k. That matters for crossings,
  which are all 0.6.
- **Output.** The kept events are returned in time order as `"events"`;
  every detected event is returned as `"detected"`.
- **Console.** `EventLayer` prints `  Events: n detected, m marked.`
  whenever event types were asked for. Checked on the real runs:
  "Events: 159 detected, 24 marked." (brownian) and "Events: 732
  detected, 8 marked." (henon, `max_events` 8).

## Before and after, every EventLayer app's default mode

**Method.** The runs used two instrumented git worktrees, HEAD
(`25b049c`) and HEAD plus this change, both since removed. Each logged
every EventLayer call: span, duration and events. Both used the same seeds
and, for asteroids, the same live NeoWs data (2026-12-10 to 2026-12-16).

**Columns:**

- **Detected:** events found by the detectors. These are the same before
  and after.
- **Heard before:** events whose sample was inside the audio at HEAD.
- **Marked after:** events written after this change.
- **Past the end before:** events dropped at HEAD.
- **LUFS and peak:** measured from the written WAV.

| App (mode) | Span → audio | Detected | Heard before | Marked after | Past the end before | LUFS before → after | Peak dBFS before → after |
|---|---|---|---|---|---|---|---|
| pendulum (double), bob 1 | 0–20 → 20 s | 48 | 48 | 24 | 0 | −17.00 → −17.00 | −3.71 → −3.88 |
| pendulum (double), bob 2 | 0–20 → 20 s | 45 | 45 | 24 | 0 | (same WAV) | (same WAV) |
| lorenz | 0–40 → 40 s | 48 | 48 | 24 | 0 | −21.92 → −20.72 | −0.26 → −0.26 |
| asteroids | 0–22.78 → 23.45 s | 1 | 1 | 1 | 0 | −17.00 → −17.00 | −1.24 → −1.23 |
| brownian | 0–20 → 10 s | 159 | 8 | 24 | 151 | −17.00 → −17.00 | −3.98 → −4.00 |
| henon (attractor) | 0–2000 → 10 s | 732 | 4 | 24 | 728 | −17.00 → −17.00 | −1.72 → −1.76 |
| lagrange (l4) | 0–37.70 → 18.85 s | 8 | 3 | 8 | 5 | −17.00 → −17.00 | −4.82 → −4.54 |
| primes (ulam) | 0–10 → 10 s | 25 | 25 | 24 | 0 | −17.00 → −17.00 | −0.71 → −0.71 |
| quantum (qho) | 0–12.55 → 12.55 s | 5 | 5 | 5 | 0 | −17.00 → −17.00 | −10.51 → −10.56 |
| qubit (gates) | 0–150 → 10 s | 4 | 0 | 4 | 4 | −17.00 → −17.00 | −4.25 → −4.26 |
| scattering (scatter) | 0–44.47 → 20 s | 1 | 1 | 1 | 0 | −17.00 → −17.00 | −7.71 → −7.71 |
| waves (ripple) | 0–20 → 20 s | 0 | 0 | 0 | 0 | −17.00 → −17.00 | −9.06 → −9.06 |

**Notes on the table:**

- **Previously dropped markers.** Of the events marked now, these were
  past the end at HEAD: henon 24 of 24, brownian 24 of 24, lagrange 5 of
  8, qubit 4 of 4. Before this change, qubit's WAV had no gate markers at
  all.
- **scattering:** at HEAD, scattering already had polish task 4's
  workaround, so 1 was heard before. Without it, it would have been 0.
- **waves:** waves calls EventLayer six times with no event types. The WAV
  is sample-identical.
- **quantum:** spans equal the audio, but the markers move by at most one
  sample. This is the rounding difference between `t / d × n` and
  `1 + t / d × (n − 1)`. The normalisation gain changes in the last digit,
  so 35038 samples differ by 1 LSB or by the marker shift (largest
  difference −19.9 dBFS).
- **lorenz:** lorenz is peak-held, with the limiter off since task 4. With
  24 apex clicks instead of 48, fewer clicks sit on the peaks that hold the
  level down, so it measures 1.2 dB louder. Its README, AGENTS.md and
  APPS.md row now give −20.7 LUFS.
- **Loudness:** every other WAV stays at −17.00 LUFS.

### Where the marked events fall (audio seconds of the sonified part)

- **henon, 24 marks:** 0.10, 1.12, 1.37, 1.42, 1.88, 2.61, 2.70, 3.35,
  3.51, 4.80, 4.88, 5.69, 6.36, 6.98, 7.47, 7.72, 8.02, 8.24, 8.54, 8.62,
  8.67, 8.90, 9.89, 9.94. Spread over the whole 10 s; every intensity is
  0.99 or 1.00.
- **brownian, 24 marks:** all between 7.80 and 9.56 s, intensities 0.84 to
  1.00. Strongest-first means the walk's farthest excursions (largest
  |y|), and those come late in this seed's walk. So the cap concentrates
  the clicks rather than spreading them. That is what the task's rule
  gives. A minimum spacing would spread them, if the listening comparison
  says so.
- **lorenz, 24 marks:** from 10.76 to 37.97 s. The first 10.8 s, whose
  apexes are lower, now have no click; at HEAD there were 48 clicks from
  5.46 s.
- **pendulum:** 24 of 48 (bob 1) and 24 of 45 (bob 2). Apexes and the
  tied 0.6 crossings are mixed by intensity.

## Listening comparison (henon, brownian)

The `max_events` 8 runs:

- henon: 732 detected, 8 marked. Audio times 0.10, 2.61, 3.51, 7.47,
  8.02, 8.24, 8.67, 8.90 s. −17.00 LUFS, peak −1.73 dBFS.
- brownian: 159 detected, 8 marked. Six fall between 7.80 and 8.03 s,
  two at 9.54 and 9.55 s. −17.00 LUFS, peak −3.99 dBFS.

Three versions of each are in the apps' gitignored `output/` folders:

| File | Clicks heard |
|---|---|
| `henon/output/event_density/henon_attractor_before.wav` | 4 (HEAD) |
| `henon/output/event_density/henon_attractor_max24.wav` | 24 (new default) |
| `henon/output/event_density/henon_attractor_max8.wav` | 8 |
| `brownian/output/event_density/brownian_walk_before.wav` | 8 (HEAD) |
| `brownian/output/event_density/brownian_walk_max24.wav` | 24 |
| `brownian/output/event_density/brownian_walk_max8.wav` | 8 |

Where the sonified part starts:

- **henon:** from 18.57 s (18.17 s of spoken intro and a 0.4 s pause),
  for 10 s, then the outro.
- **brownian:** from 28.07 s (intro and a 0.4 s pause), for 10 s.

Each file is the default run with only `max_events` changed. The "before"
files are HEAD's output.

## Tests

`stem-core/tests/test_events.wl`: 24 passed (13 before this change).

**Changed.** The three old placement tests assumed `t / duration` or the
skip past the end. They were replaced:

- an event at t = 4 of span 0..10 starts at sample `1 + 0.4 (n − 1)`;
- an event at the end of the span ends on the last sample and is heard
  whole.

**New, mapping:**

- span 0..2000 over a 10 s audio: an approach at t = 1000 sounds at 5 s;
- a span starting at t = 5 maps 5 → sample 1 and 15 → the last sample;
- times outside the span are clipped to the audio.

**New, cap:**

- 20 events under a cap of 24 are all kept;
- 30 events with cap 24 keep the 24 strongest, in time order;
- 21 tied crossings with cap 7 keep every third (t = 2, 5, …, 20);
- 2 apexes plus 20 tied crossings with cap 6 keep both apexes and 4
  crossings;
- cap 0 keeps everything;
- the default cap: 40 apexes detected, 24 marked;
- `"detected"` lists all events;
- the console line reads "Events: 5 detected, 2 marked.";
- there is no console line when no event types are asked for.

**Other test files**, all exit 0:

| File | Result |
|---|---|
| pendulum/tests/test_model.wl | 18 passed |
| lorenz/tests/test_model.wl | 34 passed |
| asteroids/tests/test_analyse.wl | 33 passed |
| brownian/tests/test_model.wl | 24 passed |
| henon/tests/test_model.wl | 44 passed |
| lagrange/tests/test_model.wl | Failed: 0 |
| primes/tests/test_model.wl | 17 passed |
| quantum/tests/test_model.wl | 14 passed |
| qubit/tests/test_model.wl | 33 passed |
| scattering/tests/test_model.wl | Failed: 0 |
| waves/tests/test_model.wl | 23 passed |
| cellular/tests/test_model.wl (EventLayer preservation test) | 16 passed |
| stem-core/tests/test_loudness.wl | 33 passed |
| stem-core/tests/test_gifsync.wl | 57 passed |

## Smoke test

`tools/smoke_test.sh --quick` (`smoke_test_MacOSX-ARM64_2026-12-16_1305.txt`,
exit 0):

- **Apps:** 7 of 7 OK, every WAV at −17 LUFS. Two of them use EventLayer
  and have the new peaks: henon −1.76 dBFS and pendulum −3.88 dBFS (both
  as in the table above). Every other app is unchanged from the previous
  run.
- **GIFs:** every export succeeded.
- **demo.wl --quick:** OK, 4/4 runs passed.
- **Messages:** none.

The smoke logs carry the new console line: henon "Events: 732 detected,
24 marked.", and pendulum one line per bob.

## Files changed

- **stem-core:**
  - `sonification.wl`: `EventSample`, `EventCap`, the EventLayer
    placement, the cap, the console line and the `"detected"` key.
  - `tests/test_events.wl`.
  - `AGENTS.md`: the EventLayer timing and density cap.
- **scattering:** `src/sonify.wl` (workaround removed), `AGENTS.md`.
- **asteroids:** `AGENTS.md`, where the click now fills the last 40 ms.
- **lorenz:** `README.md` and `AGENTS.md`, for −20.7 LUFS.
- **Docs:**
  - `docs/APPS.md`: the "Event markers" note and the lorenz limiter row.
  - `docs/PRE_RELEASE_REFINEMENTS.md`: #49 marked done.
  - This file.

---

# Revision: spread marks, per-app caps (polish task 5b)

Werner listened to the comparison above and chose 24 marks for henon and
12 for brownian. This revision changes three things:

- **Default:** `sonification.events.max_events` is now 0 (no cap). Only
  `henon/config.json` (24) and `brownian/config.json` (12) set it.
- **Selection:** strongest-first is replaced by spreading.
- **New key:** `sonification.events.min_spacing_seconds` (default 0.25).

## The rule

`EventCap` runs only when there are more events than the cap. Otherwise
every event is marked and the spacing is not used.

1. **Window pass.** The sonified span is cut into `max_events` equal
   windows. Walking them in time order, each window keeps its strongest
   event that is at least `min_spacing_seconds` after the last mark. On
   equal intensity, the event nearest the window's centre wins.
2. **Fill pass.** Windows with no event leave marks over. Each one goes to
   the event farthest from every mark so far, if it is at least the
   spacing from all of them. On equal distance, the stronger wins.

So no stretch of the span takes every mark. Fewer than `max_events` are
marked only when no further event fits the spacing.

## Marked times under the new rule (audio seconds of the sonified part)

**henon** (732 detected, 24 marked): 0.10, 0.66, 1.12, 1.41, 1.88, 2.30,
2.61, 3.04, 3.51, 3.89, 4.24, 4.80, 5.17, 5.69, 5.95, 6.35, 6.97, 7.47,
7.72, 8.02, 8.67, 8.98, 9.30, 9.94.

- Every window got a mark; the fill pass added none.
- Gaps between marks run from 0.25 to 0.65 s. Under strongest-first
  (above) they ran from 0.05 to 1.29 s.
- Intensities run from 0.956 to 1.00. henon's apexes are nearly all at
  full height, so spreading costs no strength.

**brownian** (159 detected, 11 marked): 0.94, 6.65, 7.34, 7.60, 7.87,
8.35, 8.65, 8.95, 9.24, 9.55, 9.97.

- **Window pass:** 6 marks (0.94, 6.65, 7.34, 7.87, 8.35, 9.55).
- **Fill pass:** 5 more (7.60, 8.65, 8.95, 9.24, 9.97). After those, no
  remaining event is 0.25 s from every mark, so the run marks 11, not 12.
- **Intensities:** 0.57 to 1.00. Under strongest-first they were 0.84 to
  1.00, all between 7.80 and 9.56 s.
- **The silent stretch is in the detection, not the cap.** The detected
  events lie only in 0.83–0.94 s and 5.83–10 s (counts per 0.83 s window:
  0, 8, 0, 0, 0, 0, 0, 5, 25, 36, 41, 44). An apex needs |y| above half
  its maximum, and this seed's walk stays near the origin until about
  6 s. So 1.0–6.6 s has no mark whatever the cap.
- **Temperature mode:** it calls EventLayer once per 3 s snippet. The
  snippets detect 1, 4, 8, 7, 5 and 6 events, all under the cap of 12,
  so every one is marked.

Console: "Events: 732 detected, 24 marked." (henon) and "Events: 159
detected, 11 marked." (brownian).

| Run | LUFS | Peak dBFS |
|---|---|---|
| henon default (24, spread) | −17.00 | −1.76 |
| brownian default (12, spread) | −17.00 | −3.97 |

Listening files, next to the three earlier versions of each:

- `henon/output/event_density/henon_attractor_spread24.wav`
- `brownian/output/event_density/brownian_walk_spread12.wav`

Each is byte-identical to its app's default output on the final code.
They were checked against an instrumented copy of the code, which logged
the times above.

## Every other EventLayer app: byte-identical to the uncapped version

The reference is a scratch worktree of this task without the cap: HEAD,
plus the task 5 diff, with the `EventCap` line removed. That code has the
span mapping and end anchoring, and no cap.

Each app's default mode was run from that worktree and from the final
working tree, then compared with `cmp`:

| App | WAV | cmp | LUFS | Peak dBFS | Events |
|---|---|---|---|---|---|
| pendulum | `double_audio.wav` | identical | −17.00 | −3.71 | 48 and 45, all marked |
| lorenz | `lorenz_audio.wav` | identical | −21.92 | −0.26 | 48, all marked |
| asteroids | `asteroids_2026-12-10_2026-12-16.wav` | identical | −17.00 | −1.23 | 1 |
| lagrange l4 | `l4_audio.wav` | identical | −17.00 | −4.54 | 8 |
| primes | `ulam_audio.wav` | identical | −17.00 | −0.71 | 25 |
| quantum qho | `qho_audio.wav` | identical | −17.00 | −10.56 | 5 |
| qubit | `qubit_gates.wav` | identical | −17.00 | −4.26 | 4 |
| scattering | `scatter_audio.wav` | identical | −17.00 | −7.71 | 1 |
| waves | `ripple_audio.wav` | identical | −17.00 | −9.06 | 0 |

The comparison ran twice: once before the fill pass was added, and once
on the final code. Both runs were identical for all nine apps.

With no cap, the task 5 side effects of the default of 24 are gone:

- **lorenz:** back to −21.92 LUFS. Its README, AGENTS.md and APPS.md
  limiter row say −21.9 again; the −20.7 edits were reverted.
- **pendulum:** peak back to −3.71 dBFS.
- **primes:** marks all 25 again.

## Tests (5b)

`stem-core/tests/test_events.wl`: 28 passed, 0 failed (24 before). The
density section was rewritten for the new rule. It checks that:

- no cap is needed below the limit;
- cap 0 and a non-integer cap keep everything;
- 30 events rising in strength under cap 6 give one per 5 s window
  (4, 9, 14, 19, 24, 30), not the last six;
- 21 tied crossings under cap 7 give the one nearest each window's centre;
- within a window the strongest wins (both apexes kept);
- `min_spacing` skips an event 0.2 s after a mark, and 0 does not;
- empty windows pass their marks on (events only in 5–10 s, cap 4 gives
  4 marks at least 0.25 s apart, in both halves);
- fewer marks than the cap appear only when nothing else fits (5.0–5.4 s,
  cap 4 gives 5.0 and 5.4);
- with no cap by default, 40 apexes give 40 marks;
- `max_events` 24 with `min_spacing_seconds` 1 gives at most 10 marks,
  at least 1 s apart, so the key reaches `EventCap`;
- the console line and `"detected"` work as before.

The same 15 test files as in task 5 all exit 0. Counts are unchanged
except `test_events.wl`: pendulum 18, lorenz 34, asteroids 33,
brownian 24, henon 44, lagrange (Failed: 0), primes 17, quantum 14,
qubit 33, scattering (Failed: 0), waves 23, cellular 16, test_events 28,
test_loudness 33, test_gifsync 57.

## Smoke test (5b)

`tools/smoke_test.sh --quick`, report
`smoke_test_MacOSX-ARM64_2026-12-16_1532.txt`, exit 0.

- **Apps:** 7 of 7 OK, every WAV at −17 LUFS. henon's peak is −1.76 dBFS.
  pendulum's is back to −3.71 dBFS.
- **GIFs:** every export succeeded.
- **demo.wl --quick:** OK, 4/4 runs passed, no step skipped.
- **Messages:** none.
- **Logs:** henon prints "Events: 732 detected, 24 marked."; pendulum
  prints "48 detected, 48 marked." and "45 detected, 45 marked.".

## Files changed (5b, on top of task 5)

- **stem-core:**
  - `sonification.wl`: `EventCap` rewritten (window and fill passes);
    default `max_events` 0; `min_spacing_seconds`.
  - `tests/test_events.wl`.
  - `AGENTS.md`: the density cap paragraph.
- **Configs:** `henon/config.json` (`max_events` 24) and
  `brownian/config.json` (`max_events` 12).
- **Docs:**
  - `docs/APPS.md`: the "Event markers" note, and henon and brownian
    config rows. The lorenz limiter row is back to −21.9.
  - `docs/PRE_RELEASE_REFINEMENTS.md`: the #49 Done paragraph.
  - This section.
- **Reverted:** the task 5 edits to `lorenz/README.md` and
  `lorenz/AGENTS.md`, so they are unchanged from HEAD.
