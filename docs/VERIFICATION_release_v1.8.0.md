# Release v1.8.0 — verification

Measured on 16 December 2026, macOS 26.7.3 (Tahoe) on ARM64, Wolfram
15.0.1, 32 GB. Nothing is committed.

## Context

This is the v1.8.0 consolidation, after five polish tasks since v1.7.1:

| Commit | Task | Verification file |
|---|---|---|
| `7e020f4` | limiter rollout | docs/VERIFICATION_loudness_limiter_rollout.md |
| `55d8fe8` | `simulation.seed` | docs/VERIFICATION_determinism.md |
| `e2bec48` | noise markers, waves GIF size | docs/VERIFICATION_polish_markers.md |
| `25b049c` | approach events, scattering apex, PNG timestamps, loudness passes, lorenz limiter | docs/VERIFICATION_polish_task4.md |
| `1e6f00c` | event timing and density cap | docs/VERIFICATION_event_timing.md |

This pass:
- marked those tasks done in docs/PRE_RELEASE_REFINEMENTS.md;
- changed the loudness line's wording;
- wrote the release notes and archived the v1.7 notes;
- ran the full checks.

Wolfram kernels ran at most two at a time (the licence's limit). The
smoke test, demo.wl and demo_html.wl each ran with no other kernel
running (section 7).

## Commands

```sh
wolframscript -file <each of the 39 */tests/test_*.wl> < /dev/null
tools/smoke_test.sh
wolframscript -file demo.wl
wolframscript -file demo_html.wl
wolframscript -file wavcmp.wl -- <worktree> <dest> [apps]   # scratchpad: every app's default mode via STEMRunApp, WAVs copied out
wolframscript -file measwav.wl -- <dirs>                    # scratchpad: LUFS (stem-core meter), sample peak, length
```

## 1. Backlog (docs/PRE_RELEASE_REFINEMENTS.md)

- **New section "v1.8.0 polish tasks — DONE":** one entry per item, each
  naming its verification file:
  - limiter rollout;
  - `simulation.seed`;
  - EventLayer noise clicks;
  - waves GIF size;
  - asteroids' approach tone and scattering's periapsis click;
  - ExportPNG timestamps;
  - the `NormalizeToLoudness` passes with the lorenz limiter;
  - event timing.
- **#47 and #49:** already marked DONE (polish tasks 3 and 5). They stay
  in place and are cross-referenced from the new section.
- **#50 (scattering's silent periapsis):** open, cut to its one-line
  description with the measurement and its source.
- **#48 (henon's main.wl and experiments.wl name their files
  differently):** also still open. The task did not mention it, and no
  polish task touched it.
- **Under "Resolved":** a "v1.8.0 consolidation" entry, as for earlier
  releases.

The task's list says "EventPNG timestamps"; the function is `ExportPNG`.

## 2. Loudness line wording

**The fault.** The first loudness line printed "the WAV was normalised to
-17 LUFS and measures -21.92 LUFS" for lorenz. The peak ceiling had
stopped the gain short, so the WAV was not normalised to −17 LUFS.

**The change.** `STEMLoudnessLine` (stem-core/src/accessibility.wl) now
says "was aimed at" when the written WAV measures more than 0.05 LU below
the target. This is the threshold `STEMLoudnessShortfallLine` uses.
Otherwise it says "was normalised to", as before.

**dynamical.** It prints the same sentence from its own
`PrintLoudnessLine` (dynamical/src/output.wl), which got the same rule.
Its WAVs reach −17 LUFS, so its output does not change. No other file
prints this sentence (grep for "LUFS integrated").

**Tests.** stem-core/tests/test_loudness.wl has 3 new tests (36 in all):

- a WAV at the target reads "normalised to -17 LUFS and measures -17";
- a WAV about 12 LU below reads "aimed at -17 LUFS";
- 0.04 LU below still reads "normalised to".

**Docs.** The stem-core/AGENTS.md entry shows both forms.

**Smoke log** (`lorenz.txt`):

> Loudness: the WAV was aimed at -17 LUFS and measures -21.92 LUFS
> integrated, with a peak of -0.26 dBFS.

That line is followed by the unchanged shortfall sentence. relativity
chirp prints only the shortfall sentence, and montecarlo sweep (−17.01)
prints neither.

## 3. Release notes, archive, badge

- **RELEASE_NOTES_v1.8.0.md:** written in the v1.7.0 structure, with these
  sections:
  - loudness;
  - one seed for every app, including the seven removed keys by name;
  - markers;
  - fixes;
  - WAVs that changed since v1.7.1;
  - checked for this release;
  - supported platforms.

  Every number cites a verification file.
- **docs/RELEASE_NOTES_v1.8.0_EVIDENCE.md:** maps each section to its
  files.
- **Archive:** RELEASE_NOTES_v1.7.0.md and RELEASE_NOTES_v1.7.1.md moved to
  docs/archive/ (`git mv`). In the archived v1.7.1 notes, the link to
  docs/VERIFICATION_release_v1.7.1.md now reads `../`, so it still
  resolves.
- **README.md:**
  - badge 1.8.0, linking RELEASE_NOTES_v1.8.0.md;
  - the release-notes sentence names v1.8.0 and the two archived v1.7
    notes;
  - "Supported platforms" as in section 6.
- **demo/demo.html:** says v1.8.0, which demo_html.wl takes from the
  highest RELEASE_NOTES_v*.md in the root.

## 4. WAVs that changed since v1.7.1

**Method.**
- Two scratch worktrees: `v1.7.1`, and HEAD (`1e6f00c`) plus this pass's
  diff.
- Each ran every app's default mode in one kernel, in the smoke test's
  (alphabetical) order, through `STEMRunApp`. asteroids used the same live
  NeoWs range in both (2026-12-10 to 2026-12-16).
- Every WAV the run wrote was compared with `cmp`. Then v1.7.1 was run a
  second time for the apps that differed, to see whether v1.7.1 itself
  repeats.

**Result.** All 33 apps ran OK in each run, and 20 apps give byte-identical
WAVs: bayes, bell, blackbody, cellular, clt, compton, cosmology,
dynamical, fluid, grover, hydrogen, images, magnetic, mandelbrot,
oscillator, quantum_statistics, quantum_tunnelling, relativity (all 4
WAVs), resonance, thermo.

**The 13 that differ.** v1.7.1 run twice gave the same files for all 13
(16 WAVs). In this run order, an unseeded app always inherits the same
stream, because an earlier app resets it: asteroids seeds 42 first, and
henon's checks seed 7 and 42. So every difference below comes from a
change in v1.8.0.

| App (mode) | v1.7.1 LUFS, peak dBFS | v1.8.0 LUFS, peak dBFS | Changes that apply |
|---|---|---|---|
| lorenz | −17.02, −1.00 | −21.92, −0.26 | limiter off; noise clicks; roughness from the seed |
| montecarlo (sweep) | −19.47, −0.26 | −17.01, −0.26 | seeded (42) instead of inheriting the stream |
| lagrange (l4) | −16.93, −4.74 | −17.00, −4.54 | limiter path (loudness loop); noise clicks; 5 events no longer past the end; roughness from the seed |
| henon (attractor) | −17.00, −1.62 | −17.00, −1.76 | noise clicks; event timing; cap 24 (4 → 24 clicks); roughness from the seed |
| brownian (walk) | −17.00, −3.98 | −17.00, −3.97 | noise clicks; event timing; cap 12 (8 → 11 clicks); roughness from the seed |
| qubit (gates) | −17.00, −4.22 | −17.00, −4.26 | its 4 gate markers now sound (0 before); noise clicks; roughness from the seed |
| asteroids | −17.00, −1.21 | −17.00, −1.23 | closest-approach click at the end; roughness from the seed |
| scattering (scatter) | −17.00, −7.71 | −17.00, −7.71 | periapsis click; roughness from the seed |
| pendulum (double) | −17.00, −4.52 | −17.00, −3.71 | noise clicks; roughness from the seed |
| primes (ulam) | −17.00, −1.13 | −17.00, −0.71 | noise clicks; roughness from the seed |
| quantum (qho) | −17.00, −11.09 | −17.00, −10.56 | noise clicks; roughness from the seed |
| signal (chord) | −17.00, −4.48 | −17.00, −4.50 | added noise drawn from `simulation.seed`; `chord_clean.wav` identical, the other 3 WAVs differ |
| waves (ripple) | −17.00, −9.01 | −17.00, −9.06 | roughness from the seed; limiter path (0 dB of reduction) |

**Notes:**
- The table lists the changes that apply to each app. Which of them moved
  which bytes was not separated.
- Every length is unchanged.
- The v1.7.1 figures equal the v1.7.0 Mac smoke report's
  (docs/smoke_test_MacOSX-ARM64_2026-12-08_2327.txt). The exception is
  asteroids, whose smoke run covered another week.

**Against that report**, the new smoke report differs in these ways:
- LUFS: lorenz, montecarlo, lagrange and asteroids (other dates).
- Peaks: henon, pendulum, primes, quantum, qubit, signal, waves,
  brownian and lagrange.
- GIF size: waves, 60x60 → 280x280.

Every one of those is in the table.

## 5. Tests

All 39 test files (`*/tests/test_*.wl` outside demo/), one kernel, stdin
closed, exit 0 each.

- **Total:** 1171 tests passed, 0 failed. 35 files print a Results line.
  The other four (lagrange, magnetic, resonance, scattering) print
  "Failed: 0", and their PASS lines were counted.
- **Since v1.7.0** (37 files, 1095 tests):
  - test_events.wl is new;
  - test_title_fit.wl came with v1.7.1;
  - tests were added in several files.

| File | Passed |
|---|---|
| asteroids/tests/test_analyse.wl | 33 |
| bayes/tests/test_model.wl | 23 |
| bell/tests/test_model.wl | 35 |
| blackbody/tests/test_model.wl | 23 |
| brownian/tests/test_model.wl | 24 |
| cellular/tests/test_model.wl | 16 |
| clt/tests/test_model.wl | 23 |
| compton/tests/test_model.wl | 25 |
| cosmology/tests/test_model.wl | 27 |
| dynamical/tests/test_model.wl | 114 |
| fluid/tests/test_model.wl | 5 |
| grover/tests/test_model.wl | 24 |
| henon/tests/test_model.wl | 44 |
| hydrogen/tests/test_model.wl | 23 |
| images/tests/test_model.wl | 51 |
| lagrange/tests/test_model.wl | 51 (PASS lines; "Failed: 0") |
| lorenz/tests/test_model.wl | 34 |
| magnetic/tests/test_model.wl | 26 (PASS lines; "Failed: 0") |
| mandelbrot/tests/test_model.wl | 27 |
| montecarlo/tests/test_model.wl | 19 |
| oscillator/tests/test_oscillator.wl | 108 |
| pendulum/tests/test_model.wl | 18 |
| primes/tests/test_model.wl | 17 |
| quantum/tests/test_model.wl | 14 |
| quantum_statistics/tests/test_model.wl | 26 |
| quantum_tunnelling/tests/test_model.wl | 20 |
| qubit/tests/test_model.wl | 33 |
| relativity/tests/test_model.wl | 16 |
| resonance/tests/test_model.wl | 12 (PASS lines; "Failed: 0") |
| scattering/tests/test_model.wl | 9 (PASS lines; "Failed: 0") |
| signal/tests/test_model.wl | 13 |
| stem-core/tests/test_events.wl | 28 |
| stem-core/tests/test_gifsync.wl | 57 |
| stem-core/tests/test_loudness.wl | 36 |
| stem-core/tests/test_platform.wl | 25 |
| stem-core/tests/test_speech.wl | 27 |
| thermo/tests/test_model.wl | 28 |
| tools/tests/test_title_fit.wl | 14 |
| waves/tests/test_model.wl | 23 |

**Note on running them:** a first loop fed the file list to `while read`
on stdin, and wolframscript consumed the rest of the list, so only one
file ran. Run with `< /dev/null`, all 39 ran. That is a fault of the
loop, not of the tests.

## 6. Platforms: what changed since v1.7.0

Windows and Linux were verified at v1.7.0 (full smoke test, 33 of 33,
demo.wl 35 of 35) and not run again.

**Unchanged since v1.7.0** (`git diff --stat v1.7.0` is empty for them):
- stem-core/src/platform.wl and stem-core/src/runapp.wl;
- tools/smoke_test.wl, tools/smoke_test.sh and tools/smoke_test.ps1;
- demo.wl and demo_html.wl.

**Changed, all platform-neutral Wolfram Language** (v1.7.0..working
tree):

- **stem-core:**
  - `sonification.wl`: event markers, detectors, timing and cap.
  - `src/synth.wl`: loudness correction passes.
  - `src/export.wl`: `ExportPNG` drops the timestamp chunks, rewriting the
    file byte by byte. It has run only on the Mac.
  - `config.wl`: `STEMRunSeed`.
  - `src/accessibility.wl`: the limiter, shortfall and loudness sentences.
  - `init.wl`: export list and comment.
- **`src/speech.wl`:** one line. In `STEMSpeakPlatform`, the temporary
  file's id is drawn inside `BlockRandom`. The commands for `say`,
  `espeak-ng` and PowerShell are unchanged.
- **App code:** 46 files of main.wl, src/*.wl and experiments.wl (seed
  handling, limiter calls, sonify fixes, oscillator's sweep axis from
  v1.7.1).
- **App configs:** 23 `config.json` files (`simulation.seed`, limiter
  blocks, henon's and brownian's `max_events`).
- **tools/:** `make_presentation_video.wl` and `src/video_pipeline.wl`
  (v1.7.1 title fit). These are not part of the smoke test.

## 7. Smoke test

**First full run** (`smoke_test_MacOSX-ARM64_2026-12-16_1609.txt`, left
in the repository root and not filed):
- 33 of 33 apps passed: OK, no message.
- The pendulum frame check passed.
- The kernel then ended with exit code 139 (SIGSEGV) as demo.wl started,
  1108 s into the run. The console's last line was "The product exited
  for an unknown reason."
- A second kernel was running the v1.8.0 WAV comparison at that moment.
  One other run earlier the same day also died with 139 while a second
  kernel was running, and several two-kernel runs finished cleanly. The
  cause is not known.

**Second full run**, with no other kernel running, filed as
docs/smoke_test_MacOSX-ARM64_2026-12-16_1637.txt:

- Exit code 0, 16:37 to 17:01.
- 33 of 33 apps OK and wrote a WAV; every GIF export succeeded; 654 s of
  app time.
- Every app at −17 LUFS (montecarlo −17.01), except two that keep their
  peaks on purpose: lorenz −21.92 and relativity chirp (`stellar.wav`)
  −24.57.
- Pendulum frame clipping: PASS, 500 frames.
- demo.wl inside it: OK, 35 of 35 runs, 634.7 s, no step skipped. demo's
  own log says 634.6 s; the v1.7.0 report's 634.7 s is a coincidence.
- Messages: none.
- Event lines in the logs: henon "732 detected, 24 marked", brownian
  "159 detected, 11 marked", and every other EventLayer app marks all of
  its events.

## 8. demo.wl and demo_html.wl

- **`wolframscript -file demo.wl`:** exit 0, 35 of 35 runs (33 unique
  apps), 658.8 s; no Wolfram message in its console;
  demo/demo-report.md lists no failure.
- **`wolframscript -file demo_html.wl`:** exit 0, 1 s; 33 apps with
  complete outputs, demo/demo.html 94.3 KB with 75 `<audio>` elements;
  no message.

## 9. Left open

- **#48:** henon's file names.
- **#50:** scattering's silent periapsis.
- **Windows and Linux at v1.8.0:** not run (section 6).
- **The segmentation fault of the first smoke run:** not reproduced, and
  not investigated beyond the observation in section 7.

## Files changed in this pass

- `stem-core/src/accessibility.wl`, `dynamical/src/output.wl`: the
  wording.
- `stem-core/tests/test_loudness.wl`, `stem-core/AGENTS.md`.
- `docs/PRE_RELEASE_REFINEMENTS.md`.
- New: `RELEASE_NOTES_v1.8.0.md`, `docs/RELEASE_NOTES_v1.8.0_EVIDENCE.md`,
  this file, `docs/smoke_test_MacOSX-ARM64_2026-12-16_1637.txt`.
- Moved: `docs/archive/RELEASE_NOTES_v1.7.0.md` and
  `docs/archive/RELEASE_NOTES_v1.7.1.md` (its link to the v1.7.1
  verification file fixed).
- `README.md`: badge, platforms, release-notes sentence.
