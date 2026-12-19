# Release v1.9.0 — verification

Measured on 19 December 2026, macOS 26.7.3 (Tahoe) on ARM64, Wolfram
15.0.1, 32 GB. Nothing is committed.

## Context

This is the v1.9.0 consolidation, after four tasks since v1.8.0:

| Commit | Task | Verification file |
|---|---|---|
| `48fa6a2` | the `trajectory` app | trajectory/VERIFICATION_trajectory.md |
| `eab5170` | open items #48, #50, #51; 34 apps in the documents | docs/VERIFICATION_open_items_dec.md |
| `6cfda15` | lorenz chaos modes; the Benettin frame in stem-core | lorenz/VERIFICATION_chaos_modes.md |
| `e62a01c` | lorenz divergence transient, spoken words; UTF-8 video titles | lorenz/VERIFICATION_chaos_modes_2.md |

Every Wolfram kernel of this pass ran alone, one after the other.

## Commands

```sh
wolframscript -file lorenz/experiments.wl
wolframscript -file wavcmp.wl -- <tree> <dest>     # scratchpad: every app's default mode via STEMRunApp, WAVs copied out and measured
wolframscript -file <each of the 41 */tests/test_*.wl> < /dev/null
caffeinate -i -s tools/smoke_test.sh --quick
caffeinate -i -s tools/smoke_test.sh
wolframscript -file demo.wl
wolframscript -file demo_html.wl
wolframscript -file demo.wl -- --check-only
```

## 1. lorenz: one experiments file

- `lorenz/experiment.wl` is deleted (`git rm`). `lorenz/experiments.wl`
  now lists 12 runs: the six presets of lorenz mode (classic, butterfly,
  stable, wild, slow, rho9996), each as
  `--simulation.lorenz.preset=<name>`, then the six chaos runs as before.
- **Run once, one kernel:** exit 0, 810 s. Its summary line:

  > lorenz experiments: 12 of 12 runs finished as expected.

| Run | Seconds | Run | Seconds |
|---|---|---|---|
| lorenz classic | 49.9 | divergence classic | 45.5 |
| lorenz butterfly | 77.4 | divergence close | 43.9 |
| lorenz stable | 43.0 | divergence stable | 37.0 |
| lorenz wild | 42.6 | lyapunov sweep | 159.6 |
| lorenz slow | 47.5 | lyapunov talk | 124.0 |
| lorenz rho9996 | 85.0 | maxima | 53.6 |

- Each run wrote 3 files. The log has 30 `[PASS]` lines and no `[FAIL]`.
- This is the first time the six chaos runs ran in one kernel
  (lorenz/VERIFICATION_chaos_modes_2.md, "Not done").
- **Texts updated:** lorenz/README.md, lorenz/AGENTS.md (structure, run
  lines, a dated note on the merge), the comment in lorenz/src/model.wl,
  and docs/APPS.md (a preset line and the experiments line in lorenz's
  run block). Sections of lorenz/AGENTS.md that report earlier
  measurements still name `experiment.wl`; the note says so.
- The run's label prints as "(lorenz, lorenz classic)": the app name,
  then the label. Left as it is.

## 2. demo.wl: scattering twice, 37 runs for 34 apps

- `$demoApps` has a second scattering entry, `--simulation.mode=scatter`,
  right after `discovery`. It expects `scatter_audio.wav`, `scatter.gif`
  and `scatter_data.csv`.
- The listening guide and the play list that demo.wl writes name
  `scatter_audio.wav`; the announce line names the three apps that run
  twice.
- **demo_html.wl:** `scatter_audio.wav` was already scattering's first
  secondary WAV, with the label "single trajectory, b=1.0 (90°
  scattering)", so its entry did not change. Its summary line now counts
  three extra passes, not two.
- **Result:** `demo/scattering/output/scatter_audio.wav` is dated
  19 December (7 October before) and is byte-identical to the default
  run's WAV of section 5.
- **Decision taken without asking:** scattering's other secondary WAV,
  `distribution_audio.wav`, stays on the page. No demo run writes it, so
  the copy in `demo/` is still the one from 7 October. The same holds
  for the secondary recordings of 18 other apps: 36 of the page's 42
  secondary files are dated 7 October. That is how the page has worked
  since October, and removing or refreshing them was not in the task. It
  is listed as open in docs/PRE_RELEASE_REFINEMENTS.md.

**Counts updated to 37 runs, 34 apps:**

- demo.wl (header, announce line, a comment), demo_html.wl (summary
  line);
- README.md (the demo sentence: 37/37 runs, three apps twice, about
  twelve minutes);
- AGENTS.md (the demo section: 37 runs; "about 12 min" instead of
  "~4–5 min");
- demo_outreach.wl: one sentence still said "33 simulations"; now 34.
- docs/APPS.md, stem-core/README.md, stem-core/AGENTS.md,
  stem-core/ACCESSIBILITY.md and tools/README.md state the app count, 34
  since 18 December, and no run count; nothing to change there.

**Dated statements left as they are:** README's v1.7.0 figures for
Windows and Linux (33 of 33, 35 of 35), the archived release notes, the
earlier verification files and smoke reports.

## 3. Smoke test: lorenz `maxima` in the quick set

- `tools/smoke_test.wl`: `$smokeQuickApps` has nine apps (lorenz added).
  `$smokeQuickArgs` gives lorenz `--simulation.mode=maxima` under
  `--quick` only. The report's mode column shows the mode run, and the
  section title names the exception.
- The full run is unchanged: every app's default mode, lorenz included.
- **Quick run** (`smoke_test_MacOSX-ARM64_2026-12-19_1008.txt`, in the
  repository root, not filed): exit 0, 483 s, 10:08 to 10:16.
  - Title: `== Apps (9, default mode each; lorenz with --simulation.mode=maxima) ==`
  - Line: `lorenz | maxima | OK | 52.5 | 204.97 | -17 | -1.08 | 205 | 0.027 | 960x1016 | yes | -`
  - Summary: 9 of 9 apps wrote a WAV; every GIF export succeeded;
    demo.wl OK, 4/4 runs passed; Messages: none.
  - The task says 58 s for maxima; it took 52.5 s here (53.6 s in
    section 1).
- **Texts updated:** the headers of tools/smoke_test.wl and
  tools/smoke_test.sh, tools/README.md (9 apps, about 8 min), README.md
  (it still said six apps and five minutes), AGENTS.md.
  tools/smoke_test.ps1 states no count.

## 4. Backlog, release notes, archive, badge

- **docs/PRE_RELEASE_REFINEMENTS.md:**
  - new section "v1.9.0 work, December 2026 — DONE": the four tasks
    above and the three changes of this pass, each naming its
    verification file;
  - #48, #50 and #51 were already marked DONE on 18 December and stay in
    place;
  - "Open after v1.9.0": seven items, one line each;
  - under "Resolved": a "v1.9.0 consolidation" entry.
- **RELEASE_NOTES_v1.9.0.md:** the v1.8.0 structure, with sections for
  the trajectory app, the Lorenz chaos modes, fixes, the WAVs that
  changed since v1.8.0, what was checked, and platforms. Every number
  names its file.
- **docs/RELEASE_NOTES_v1.9.0_EVIDENCE.md:** maps each section to its
  files.
- **Archive:** RELEASE_NOTES_v1.8.0.md moved to docs/archive/ (`git mv`).
  It holds no links, so nothing in it needed fixing.
- **README.md:** badge 1.9.0, linking RELEASE_NOTES_v1.9.0.md; the
  release-notes sentence names v1.9.0 and the archived v1.8.0 notes.
- **demo/demo.html:** says v1.9.0, taken from the highest
  RELEASE_NOTES_v*.md in the root.

## 5. WAVs that changed since v1.8.0

**Method.** A scratch worktree at tag `v1.8.0` and the working tree each
ran every app's default mode in one kernel, in alphabetical order,
through `STEMRunApp`, with each app's default seed. Every WAV a run
wrote was copied out and compared with `cmp`. asteroids used the same
live NeoWs range in both (2026-12-13 to 2026-12-19).

**Result.** 33 of 33 apps OK at v1.8.0, 34 of 34 now, no message.

- **Byte-identical, same name:** 37 WAVs of 31 apps: asteroids, bayes,
  bell, blackbody, brownian, cellular, clt, compton, cosmology,
  dynamical, fluid, grover, hydrogen, images, lagrange, lorenz,
  magnetic, mandelbrot, montecarlo, oscillator, pendulum, primes,
  quantum, quantum_statistics, quantum_tunnelling, qubit, relativity
  (4 WAVs), resonance, signal (4 WAVs), thermo, waves.
- **Changed:** scattering, `scatter_audio.wav`.
- **Renamed:** henon, `henon_attractor.wav` → `attractor_audio.wav`;
  `cmp` of the two files: identical.
- **New:** trajectory, `voices_synthetic_audio.wav`.

That is what the task expected, and nothing else.

| WAV | v1.8.0 | v1.9.0 |
|---|---|---|
| scattering `scatter_audio.wav` | 40.550 s, −17.00 LUFS, peak −7.71 dBFS | 43.801 s, −17.00 LUFS, peak −4.56 dBFS |
| henon attractor | 30.949 s, −17.00 LUFS, peak −1.76 dBFS | the same bytes |
| lorenz `lorenz_audio.wav` | 40.000 s, −21.92 LUFS, peak −0.26 dBFS | the same bytes |
| trajectory `voices_synthetic_audio.wav` | (no such app) | 64.523 s, −17.00 LUFS, peak −8.30 dBFS |

**Found on the way: the Mac slept during the working-tree run.** Four
apps took about 15 minutes longer than usual: blackbody 928 s, brownian
1040 s, dynamical 986 s, henon 990 s (henon at v1.8.0: 21.7 s). `pmset
-g log` shows the machine in idle or maintenance sleep four times
between 08:53 and 09:59, about 15 minutes each. The kernel was stopped
while the machine slept; the files are byte-identical all the same. The
runs of sections 3, 7 and 8 were started under `caffeinate -i -s` and
show normal times. This is the likely cause of the quick smoke run of
18 December that took 1219 s instead of 431 s
(lorenz/VERIFICATION_chaos_modes.md, "Smoke test"); I did not check
that day's sleep log. `tools/smoke_test.sh` does not hold sleep off
itself; listed as open.

## 6. Tests

All 41 test files (`*/tests/test_*.wl`), one kernel at a time, stdin
closed, exit 0 each.

- **Total:** 1408 tests passed, 0 failed. 37 files print a Results line.
  The other four (lagrange, magnetic, resonance, scattering) print
  "Failed: 0"; for the first three the PASS lines were counted, as at
  v1.8.0, and for scattering its own "Passed: 16".
- **Since v1.8.0** (39 files, 1171 tests): two new files,
  test_trajectory.wl (131) and test_chaos.wl (91); henon 44 → 49,
  scattering 9 → 16, test_title_fit.wl 14 → 17.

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
| henon/tests/test_model.wl | 49 |
| hydrogen/tests/test_model.wl | 23 |
| images/tests/test_model.wl | 51 |
| lagrange/tests/test_model.wl | 51 (PASS lines; prints "Passed: 43", "Failed: 0") |
| lorenz/tests/test_chaos.wl | 91 |
| lorenz/tests/test_model.wl | 34 |
| magnetic/tests/test_model.wl | 26 (PASS lines; prints "Passed: 18", "Failed: 0") |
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
| resonance/tests/test_model.wl | 12 (PASS lines; prints "Passed: 11", "Failed: 0") |
| scattering/tests/test_model.wl | 16 ("Passed: 16", "Failed: 0") |
| signal/tests/test_model.wl | 13 |
| stem-core/tests/test_events.wl | 28 |
| stem-core/tests/test_gifsync.wl | 57 |
| stem-core/tests/test_loudness.wl | 36 |
| stem-core/tests/test_platform.wl | 25 |
| stem-core/tests/test_speech.wl | 27 |
| thermo/tests/test_model.wl | 28 |
| tools/tests/test_title_fit.wl | 17 |
| trajectory/tests/test_trajectory.wl | 131 |
| waves/tests/test_model.wl | 23 |

The tests ran before the full smoke run and after every code change of
this pass (lorenz/experiments.wl, demo.wl, demo_html.wl,
tools/smoke_test.wl); none of those four files is loaded by a test.

## 7. Smoke test

Full run with no other kernel running, filed as
docs/smoke_test_MacOSX-ARM64_2026-12-19_1018.txt:

- Exit code 0, 10:18 to 10:44 (1565 s).
- 34 of 34 apps OK and wrote a WAV; every GIF export succeeded; 697 s of
  app time.
- Every app at −17 LUFS (montecarlo −17.01), except the two that keep
  their peaks on purpose: lorenz −21.92 and relativity chirp
  (`stellar.wav`) −24.57.
- Pendulum frame clipping: PASS, 500 frames.
- demo.wl inside it: OK, 37 of 37 runs, 701.4 s, no step skipped.
- Messages: none.
- Against the v1.8.0 report
  (docs/smoke_test_MacOSX-ARM64_2026-12-16_1637.txt): scattering's line
  (43.8 s, peak −4.56 dBFS), the new trajectory line, and asteroids
  (another week). No segmentation fault.

## 8. demo.wl and demo_html.wl

- **`wolframscript -file demo.wl`:** exit 0, 37 of 37 runs (34 unique
  apps), 718.3 s; no Wolfram message in its console;
  demo/demo-report.md lists no failure. scattering: discovery 14.9 s,
  scatter 25.7 s, 3 files each.
- **`wolframscript -file demo_html.wl`:** exit 0, 1 s; 34 apps with
  complete outputs, none missing; demo/demo.html 96.8 KB with 76
  `<audio>` elements; it says v1.9.0.
- **`demo.wl --check-only`:** exit 0, 37 of 37 PASS.

## 9. README "Supported platforms"

- macOS: verified at v1.9.0, linking the new report and this file.
- Windows and Linux: "pending, v1.9.0 runs to follow", last verified at
  v1.7.0; the section names what has not yet run on either system
  (trajectory, lorenz's chaos modes, the v1.8.0 changes). The v1.7.0
  report links and the Linux notes below it are unchanged.
- The release notes' platform section says the same.

## 10. Left open

- **Windows and Linux at v1.9.0:** not run.
- **The 36 secondary recordings from 7 October on the demo page**
  (section 2).
- **Sleep during long runs on the Mac** (section 5).
- The other open lines are in docs/PRE_RELEASE_REFINEMENTS.md, "Open
  after v1.9.0".

## Found, not changed

- demo.wl's last console line says "37 of 37 apps passed"; it counts
  runs.
- demo_html.wl prints "Size: 96.80000000000001 KB".

## Files changed in this pass

- `lorenz/experiments.wl` (12 runs); `lorenz/experiment.wl` deleted;
  `lorenz/README.md`, `lorenz/AGENTS.md`, `lorenz/src/model.wl` (one
  comment).
- `demo.wl`, `demo_html.wl`, `demo_outreach.wl`.
- `tools/smoke_test.wl`, `tools/smoke_test.sh` (header),
  `tools/README.md`.
- `README.md`, `AGENTS.md`, `docs/APPS.md`,
  `docs/PRE_RELEASE_REFINEMENTS.md`.
- New: `RELEASE_NOTES_v1.9.0.md`,
  `docs/RELEASE_NOTES_v1.9.0_EVIDENCE.md`, this file,
  `docs/smoke_test_MacOSX-ARM64_2026-12-19_1018.txt`.
- Moved: `docs/archive/RELEASE_NOTES_v1.8.0.md`.
