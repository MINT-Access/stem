# Open items before the next release (#48, #50, #51, trajectory in the docs) — verification

Measured on 18 December 2026, macOS 26.7.3 (Tahoe) on ARM64, Wolfram
15.0.1. Nothing is committed. Every kernel ran alone, one after the other.

## Commands

```sh
wolframscript -file henon/tests/test_model.wl
wolframscript -file scattering/tests/test_model.wl
wolframscript -file trajectory/tests/test_trajectory.wl
wolframscript -file henon/main.wl -- --simulation.mode=<attractor|sweep|reverse>
wolframscript -file scattering/main.wl          # before and after the change
tools/smoke_test.sh --quick
wolframscript -file demo.wl
wolframscript -file demo_html.wl
wolframscript -file demo.wl -- --check-only     # before and after the full run
wolframscript -file measure.wl                  # scratchpad: levels in the two scatter WAVs, pitch and pan arrays
```

## 1. #48: henon's file names

`main.wl` and `experiments.wl` now take their names from one function,
`HenonOutputPaths[outDir, name]` (henon/src/output.wl). The form is the
project's `<mode>_<preset>_<kind>`, as in dynamical and oscillator.
`main.wl` passes the mode (henon has no preset key, like dynamical's
`sweep_audio.wav`); `experiments.wl` passes `<mode>_<preset>` and its
names are unchanged.

**Renamed files (`henon/output/`, written by `main.wl`), 11:**

| Mode | Before | Now |
|---|---|---|
| attractor | `henon_attractor.wav` | `attractor_audio.wav` |
| attractor | `henon_attractor.gif` | `attractor.gif` |
| attractor | `henon_attractor.png` | `attractor.png` |
| attractor | `henon_attractor.csv` | `attractor_data.csv` |
| sweep | `henon_sweep.wav` | `sweep_audio.wav` |
| sweep | `henon_sweep.gif` | `sweep.gif` |
| sweep | `henon_sweep.png` | `sweep.png` |
| sweep | `henon_sweep.csv` | `sweep_data.csv` |
| reverse | `henon_reverse.wav` | `reverse_audio.wav` |
| reverse | `henon_reverse.png` | `reverse.png` |
| reverse | `henon_reverse.csv` | `reverse_data.csv` |

`experiments.wl` (not renamed): `attractor_canonical`, `sweep_full`,
`reverse_demo`, `sweep_cascade_zoom`, `sweep_chaos_zoom`,
`attractor_weakly_dissipative`, `reverse_demo_longer`, each with
`_audio.wav`, `.gif` (not reverse), `.png`, `_data.csv`.

**Runs.** The three modes, each exit 0, wrote exactly the 11 new names.
Compared with the old-named files already in `henon/output/`:

- 9 of 11 byte-identical (`cmp`): all three WAVs, all three CSVs, both
  GIFs and `attractor.png`.
- `sweep.png` and `reverse.png` differ from `henon_sweep.png` and
  `henon_reverse.png`. Those two old files are dated 7 October, before
  `ExportPNG` dropped the timestamp chunks (16 December), so they are not
  a like-for-like reference. I did not regenerate them at HEAD.

The old-named files are still in `henon/output/` (generated, gitignored);
nothing deletes them.

**Old names in demo.wl and demo_html.wl.** I read "keep the old names
readable" as: a `demo/` folder written before the rename must still be
accepted.

- `demo.wl`: henon's `expected` list has the new names; a new `legacy`
  key maps each to its old name. A full run checks the new names only
  (so a stale old file cannot hide a missing new one). `--check-only`
  accepts either name for an app with a `legacy` key, names the old ones
  it found, and fails if an expected file is there under neither name.
  The listening guide and play line it writes use the new name.
- `demo_html.wl`: `CurrentOrLegacyName` uses the new file when it is in
  `demo/<app>/output/`, otherwise the old one (`legacy_names` in the
  henon entry), and prints one line when it falls back.

Tested on the `demo/` folder as it was before today's full run (old
names only):

- `demo.wl --check-only`: "PASS henon — 37 file(s) in demo/henon/output/;
  attractor_audio.wav, attractor.gif, attractor.png, attractor_data.csv
  found under the earlier names henon_attractor.wav, henon_attractor.gif,
  henon_attractor.png, henon_attractor.csv".
- `demo_html.wl`: "henon: attractor_audio.wav not found, using the earlier
  name henon_attractor.wav" (and the GIF); "OK — all outputs present";
  the page linked `henon/output/henon_attractor.wav` and `.gif`.

After the full run the page links `henon/output/attractor_audio.wav` and
`attractor.gif`, and `--check-only` says "PASS henon — 41 file(s)".

**Other files that named the old files:** README.md (12 play lines),
docs/APPS.md, henon/README.md, henon/AGENTS.md. Verification files and
demo reports written before today keep the old names, as does the
"GIF/WAV duration sync" section of henon/AGENTS.md, which reports
measurements of that time.

**Tests:** `henon/tests/test_model.wl`, 49 passed, 0 failed, exit 0 (44
before; 5 new: the two name forms, the directory, both scripts call
`HenonOutputPaths`, neither holds a file-name literal of its own).

## 2. #50: scattering `scatter`, loudness from the force

**Cause.** `SpatialLayer` takes the volume from the trajectory's fifth
column and `MotionLayer` multiplies by an envelope that is the same
column rescaled to 0..1. The column held the speed, and a repelled
particle is slowest at closest approach: lowest volume times envelope 0.

**Change** (scattering/src/sonify.wl, `ScatterStereoBuffer`):

- `SpatialLayer` gets a copy of the trajectory whose fifth column is
  `ScatterLoudnessColumn[r] = 2 Log[rMax/r]`, the logarithm of the force
  1/r² shifted to start at 0. The layer rescales it linearly onto the
  mode's volume range, −24 to −3 dB. So the level in dB is linear in the
  logarithm of the force, as the pitch is linear in `Log[1/r]`.
- `MotionLayer` still gets the real speed (tremolo, roughness, the same
  random draws); its envelope is replaced by 1.
- The CSV's `volume` column uses the same function.
- `main.wl`'s console line says "loudness is the force, a click marks
  closest approach".

**Decision taken without asking: 21 dB, not the force's full range.** At
b = 1 the force changes by a factor 68.6 along the path (r from 20 to
2.414), 36.7 dB as an amplitude ratio. Amplitude strictly proportional
to the force would put the first seconds 37 dB below closest approach,
close to inaudible beside the narration. I kept the 21 dB range the mode
already had. `$ScatterVolumeRangeDb` in sonify.wl changes it.

**Pitch unchanged.** The two trajectories given to `SpatialLayer`
(old: speed; new: force) give identical pitch arrays and identical pan
arrays (`===`, 882 000 samples each); 220 to 1760 Hz, 1760 Hz at closest
approach. The GIF is byte-identical.

**Intro.**

- Before: "… Listen for the rising pitch and volume as the particle
  approaches the nucleus, the accent tone at closest approach, then the
  departure at 90.0 degrees."
- Now: "… Listen for pitch and loudness rising as the particle approaches
  the nucleus: the loudness follows the repelling force. A click marks
  closest approach, then both fall as the particle departs at 90.0
  degrees."

The marker has been a noise click since v1.8.0, so "accent tone" went
too. The spoken intro is 23.80 s (20.55 s before); the WAV 43.80 s
(40.55 s). A first, longer wording took 27.09 s and was shortened.

**Levels** in `scatter_audio.wav`, default run (b = 1), both channels,
closest approach at 9.98 s of the 20 s sonified part:

| | Before | After |
|---|---|---|
| Quarter second centred on closest approach (click included) | −39.3 dBFS | −14.1 dBFS |
| 100 ms just before the click | −85.7 dBFS | −14.2 dBFS |
| 100 ms after the click's 40 ms | −85.6 dBFS | −14.1 dBFS |
| First quarter second of the path | −15.3 dBFS | −35.1 dBFS |
| Last quarter second | −15.2 dBFS | −35.0 dBFS |
| Whole sonified part | −18.6 dBFS | −21.9 dBFS |
| File peak | −7.7 dBFS | −4.6 dBFS |
| Integrated loudness | −17.0 LUFS | −17.0 LUFS |

The −78.6 dBFS of the backlog entry was measured on 15 December, before
the click existed and before the v1.8.0 loudness passes changed the
file's gain. Today's "before" file has the click in that quarter second
(−39.3 dBFS) and −85.7 dBFS beside it. I did not rebuild the 15 December
file to reproduce −78.6 exactly.

Volume array from `SpatialLayer` at start, closest approach, end: before
−3.0, −24.0, −3.0 dB; after −24.0, −3.0, −24.0 dB.

**Tests:** `scattering/tests/test_model.wl`, 16 passed, 0 failed, exit 0
(7 assertions before; 9 new in test 6: the loudness column, 20 s of
stereo, closest approach within 0.5 dB of the loudest quarter second and
15 to 24 dB above the first and last, the level rising through the
approach, the intro text). Measured in the test, before normalisation:
−6.6 dB at closest approach, −27.5 and −27.4 dB at the ends.

**Not rerun:** the other three scatter presets (`glancing`, `headon`,
`backscatter`) and `scattering/experiments.wl`. The `distribution` and
`discovery` modes are not touched by the change.

**Texts updated:** scattering/README.md, AGENTS.md (decision 1),
LISTENING_GUIDE.md, docs/APPS.md, README.md, demo_html.wl.

## 3. #51: a full smoke run should be the only kernel

One line added to `tools/README.md` (after the two commands) and to the
headers of `tools/smoke_test.sh` and `tools/smoke_test.ps1`. The item is
closed in docs/PRE_RELEASE_REFINEMENTS.md as "noted, not reproduced". No
attempt was made to reproduce the crash. `bash -n tools/smoke_test.sh`
passes; the `.ps1` was not run (no Windows here).

While there: both files said `--quick` runs 6 apps; it runs 8 (7 before
trajectory joined the list).

## 4. App count 34, and `trajectory` in the documents

- **README.md:** layout line; Quick Start commands in the bash, PowerShell
  and cmd blocks; play lines for macOS, Linux, PowerShell and cmd; a
  Projects subsection (modes, the file and columns keys, output names,
  German narration); "thirty-four" three times; the demo sentence
  (36/36 runs, 34 unique apps, about eleven and a half minutes).
- **docs/APPS.md:** "thirty-four", "all 34 apps"; a quick-comparison row;
  a `trajectory` section: run lines, the two modes, 14 config rows with
  defaults, the three output files and the CSV's columns, German
  narration (Anna on macOS, English with one console sentence on Windows
  and Linux), the six checks, no `simulation.seed`.
- **demo_html.wl:** `trajectory` is the last entry of `$appOrder` (after
  cosmology, as in demo.wl) with an `appMeta` entry; the summary line's
  counts now come from `$appOrder` instead of the literals 35 and 33.
- **Also:** demo_outreach.wl (three counts), stem-core/README.md,
  stem-core/AGENTS.md, stem-core/ACCESSIBILITY.md, tools/README.md.
- **Left at 33 on purpose:** README's "Supported platforms" (it describes
  the v1.8.0 and v1.7.0 runs), the release notes and the earlier
  verification files.
- trajectory/VERIFICATION_trajectory.md still ends with "Not updated: the
  root README.md, docs/APPS.md, demo_html.wl"; that was true when it was
  written and I left the file as it is.

## 5. Runs

| Run | Result |
|---|---|
| `henon/tests/test_model.wl` | exit 0, 49 passed, 0 failed |
| `scattering/tests/test_model.wl` | exit 0, 16 passed, 0 failed |
| `trajectory/tests/test_trajectory.wl` | exit 0, 131 passed, 0 failed |
| `tools/smoke_test.sh --quick` | exit 0, 431 s, 14:46 to 14:53 |
| `demo.wl` (full) | exit 0, 36 of 36 runs (34 unique apps), 689.3 s |
| `demo_html.wl` | exit 0, 2 s |
| `demo.wl --check-only` | exit 0, every app PASS |

**Quick smoke test** (`smoke_test_MacOSX-ARM64_2026-12-18_1446.txt`, in
the repository root, not filed in docs/): 8 of 8 apps wrote a WAV; every
GIF export succeeded; every app at −17 LUFS; demo.wl `--quick` OK, 4 of
4 runs; Messages: none. henon: attractor, 30.95 s WAV, 30.87 s GIF.
trajectory: voices, 64.52 s WAV, 64.6 s GIF. scattering is not in the
quick list.

**demo.wl:** no Wolfram message in its console. trajectory is run 36 of
36: PASS, 38.4 s, 3 files. henon: PASS, 21.5 s, 4 files under the new
names. asteroids ran with live data (73.5 s). The v1.8.0 run took
658.8 s for 35 runs.

**demo_html.wl:** 34 apps with complete outputs, none missing;
`demo/demo.html` 96.8 KB, 76 `<audio>` elements (75 at v1.8.0).

## 6. Found, not changed

- **The demo page's scatter recording is from 7 October.** demo.wl runs
  scattering in `discovery` mode only and copies only the files a run
  wrote, so `demo/scattering/output/scatter_audio.wav` (and the
  `distribution` files), which the page offers under "More audio
  outputs", are left over from October: the old loudness, the old intro,
  no click. The page's text now describes the new behaviour. Running
  `scattering/main.wl` and copying the three scatter files into
  `demo/scattering/output/`, or adding a scatter run to demo.wl, would
  fix it.
- **Old-named henon files** remain in `henon/output/` and
  `demo/henon/output/` beside the new ones.

## Files changed

- henon: `main.wl`, `experiments.wl`, `src/output.wl`,
  `tests/test_model.wl`, `README.md`, `AGENTS.md`.
- scattering: `main.wl`, `src/sonify.wl`, `src/output.wl`,
  `tests/test_model.wl`, `README.md`, `AGENTS.md`, `LISTENING_GUIDE.md`.
- `demo.wl`, `demo_html.wl`, `demo_outreach.wl`.
- `README.md`, `docs/APPS.md`, `docs/PRE_RELEASE_REFINEMENTS.md`,
  `stem-core/README.md`, `stem-core/AGENTS.md`,
  `stem-core/ACCESSIBILITY.md`.
- `tools/README.md`, `tools/smoke_test.sh`, `tools/smoke_test.ps1`.
- New: this file.
