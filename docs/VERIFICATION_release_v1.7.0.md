# Release v1.7.0 — verification

Measured on 8–9 December 2026, macOS 26.7.3 (Tahoe) on ARM64, Wolfram
15.0.1, 32 GB. Nothing is committed.

## Context

This is the v1.7.0 consolidation. Pre-release items 33–46 were worked
through in order. 35, 36, 38 and 41–44 had already been resolved on
2026-10-31; this pass resolved 33, 34, 39, 40, 45 and 46, and each is
marked DONE in docs/PRE_RELEASE_REFINEMENTS.md with what was done.
Item 37 (periodic presets test periods only up to 15) is a decision the
spec did not cover; it stays open.

After that: the release notes were written and the full checks were
run, one Wolfram kernel at a time (two at most, the licence's limit).

## Commands

```sh
wolframscript -file <each of the 37 */tests/test_*.wl>
wolframscript -file oscillator/experiments.wl
wolframscript -file asteroids/main.wl -- <start> <end>       # once per date range on disk
wolframscript -file asteroids/experiment.wl                  # active preset, then B, C, D from copies
tools/smoke_test.sh
wolframscript -file demo.wl
wolframscript -file demo_html.wl
python3 csvcheck.py <dir>                                    # scratchpad CSV checker, see section 4
```

## 1. Items 33 and 34: oscillator in the docs and on the demo page

- docs/APPS.md: a quick-comparison row; an `oscillator` section with the
  run commands, the ten iterate presets and the sweep, divergence and
  lyapunov presets, the config keys with their defaults, the output
  files and checks 1–21 with the measured thresholds.
- README.md: layout line; Quick Start lines in the sh, PowerShell and
  cmd blocks; play lines (afplay, aplay, PowerShell, cmd); a Projects
  subsection; badge 1.7.0; the release-notes sentence names v1.7.0 and
  the archived v1.6.0 notes; the demo line says 35/35 runs, 33 apps,
  about eleven minutes.
- The app count is 33 wherever the current count is stated: docs/APPS.md,
  README.md, demo_outreach.wl, demo_html.wl, stem-core/README.md,
  stem-core/AGENTS.md, stem-core/ACCESSIBILITY.md, tools/README.md.
  Dated statements keep their numbers (the v1.6.0 Linux run's 32 of 32;
  tools/README's history).
- demo_html.wl: an `oscillator` entry after `henon`. Primary
  `iterate_period4_audio.wav`, GIF `iterate_period4.gif` with alt text,
  secondary `sweep_talk_audio.wav`, CLI line.
- Checked in the built page: demo/demo.html names `oscillator` 12 times,
  links `sweep_talk_audio.wav`, and gives the version v1.7.0 (from the
  highest RELEASE_NOTES_v*.md). demo_html.wl: exit 0, no messages.

## 2. Item 39: demo.wl and demo_html.wl

- oscillator's primary demo run stays iterate `period4`.
- demo.wl runs oscillator a second time: `--simulation.mode=sweep
  --simulation.oscillator.sweep.preset=talk`, expecting
  `sweep_talk_audio.wav`, `sweep_talk.gif` and `sweep_talk_data.csv`.
  demo/README.md lists and plays it.
- demo.wl therefore runs 35 passes for 33 apps (dynamical and
  oscillator run twice).
- Result of the full run: 35/35 passed, 655.8 s, exit 0, no messages.
  demo/oscillator/output/ holds the six expected files.

## 3. Item 46: flat oscillator keys

- New paths: `simulation.oscillator.transient_periods_audio`,
  `sonification.oscillator.layer`,
  `sonification.oscillator.poincare_low_hz`. The `iterate` sub-objects
  are gone from oscillator/config.json.
- `RenamedCfg` (oscillator/src/output.wl) reads an old path first. If it
  is set (config file or command line), it is used and one line is
  printed: "Note: <old> is deprecated; it still works, but use <new>."
- Byte comparison, `STEM_SPEECH=off`, `period3`:
  - HEAD (a scratch worktree of a8c1fe9) against the new code with its
    defaults: WAV and CSV identical (`cmp`).
  - The new code with the three old paths on the command line against
    the new code with its defaults: WAV and CSV identical; three notice
    lines, one per key.
  - The worktree was removed afterwards (`git worktree list` shows main
    only).
- Tests: 7 new in oscillator/tests/test_oscillator.wl (flat defaults, no
  `iterate` sub-keys, new and old CLI paths, one notice line, old path
  wins, default when neither is set); 101 in all.
- Docs: oscillator/AGENTS.md (with a paragraph on the old paths),
  oscillator/README.md, docs/APPS.md, comments in oscillator/src/sonify.wl.

## 4. Item 40: numbers in CSVs

### The rule

AGENTS.md's "NumberForm in CSV" became "Numbers in CSV": write
`ToString[NumberForm[x, spec, ExponentFunction -> (Null &)], OutputForm]`.
Without the `ExponentFunction`, NumberForm switches to scientific
notation for large or small numbers, and OutputForm prints that on two
lines; without `OutputForm`, ToString gives box forms.

### The fix

- asteroids/src/output.wl: all 12 NumberForm fields of `ExportResults`
  carry `ExponentFunction -> (Null &)`.
- asteroids/tests/test_analyse.wl: 4 new tests write a row with a miss
  distance of 4.5123456e7 km, which now reads `45123456.0`, and check the
  file parses with one field per header column; 33 tests in all.

### The other CSV writers

Every `.wl` file that calls `ExportCSV` or exports `"CSV"` was searched
for NumberForm (`grep`). Besides asteroids, two CSV cells use it without
the exponent rule; neither reaches scientific notation with the default
settings, so neither was changed:
- dynamical/src/output.wl:279, the lyapunov CSV's `bifurcation_r`
  column, `{10, 9}`: r lies between 3 and 4.
- quantum_statistics/src/output.wl:40, the column headers `n_FD_T<T>K`,
  `{6, 0}`: T runs from `temp_min` (100 K) to `temp_max` (50000 K). A
  `temp_max` of 1e6 K or more would put a two-line header in the file.

oscillator's CSV writers already carry the rule (4 of its 5 NumberForm
uses; the fifth, `Fixed`, writes console lines). relativity's NumberForm
calls are in its spoken summary, not its CSV.

### Every CSV on disk

The checker (scratchpad `csvcheck.py`) parses every `*.csv` under the
repo and counts a file as broken if any row's field count differs from
the header's or any field holds a newline, `×` or `*^`.

- Before: 555 files, 1,384,941 rows, 71 broken (25 in asteroids/output,
  46 in demo/asteroids/output, none elsewhere).
- asteroids/output was written again with the fixed writer:
  - 21 date ranges, one `main.wl` run each, all exit 0, no messages,
    46–1397 s each (the full year 1397 s);
  - `experiment.wl` (active preset `recent`) and the default run, exit 0;
  - the three presets chosen by editing experiment.wl
    (`hazardous_only`, `large_only`, `chelyabinsk_week`), from temporary
    copies with the preset switched, exit 0 each; the copies were deleted.
- After, and after the demo run: 561 files, 1,400,321 rows, 46 broken,
  all in demo/asteroids/output. asteroids/output: 27 files, 0 broken.
  Outside demo/: 0 broken.
- The 46 are old copies left in demo/asteroids/output by earlier demo
  runs (one per past week). demo.wl copies only the current week's
  files, which parse. At the user's request the 46 were deleted
  afterwards (the list came from the checker's BROKEN lines, all under
  demo/asteroids/output). The two current files were kept. Final count:
  515 files, 0 broken anywhere in the repo.

## 5. Item 45: oscillator/experiments.wl

- Runs: the ten iterate presets, sweep `talk`, divergence `chaos`,
  `window`, `rolling`, `period2`, `linear`, and lyapunov `talk`; 17 in
  all. The header says why `cascade` and `overview` are left out (time).
- Result: "17 of 17 runs finished as expected", exit 0, 17 min 12 s, no
  messages. Per run: iterate 44.8–70.2 s, sweep talk 78.1 s, divergence
  49.3–51.1 s, lyapunov talk 173.6 s, 3 files each.
- The lyapunov talk run repeats the item-44 numbers: λ tone 155.6 to
  303.9 Hz, A-weighting −2.7 to 3.3 dB, WAV 121.288 s, GIF 0.212 s
  longer, −17 LUFS, peak −10.56 dBFS.
- The header and oscillator/AGENTS.md said "about 21 min"; both now say
  17.

## 6. Release notes

- RELEASE_NOTES_v1.6.0.md moved to docs/archive/.
- RELEASE_NOTES_v1.7.0.md written in the v1.6.0 style; every number
  names its verification file. docs/RELEASE_NOTES_v1.7.0_EVIDENCE.md
  maps each section to its files.
- While writing, each figure was traced back to its file. Three drafted
  figures were wrong and were corrected before this report: the energy
  residual (6.53e-10 from φ(0) = −π/2, not the superseded 5.23e-10), the
  thresholds' distance from Taylor (within 7.7e-5, not 2.1e-5), and the
  window's cycles (9 to 21, not 8 to 20). A phrase with no source
  ("Taylor's sections a to f") was replaced by check 15's findings.
- Supported platforms: the README said all three platforms were tested
  "at this release". At v1.7.0 only the Mac was, so the README now says
  so, names the new Mac report, and dates the Windows and Linux runs as
  v1.6.0. The release notes say the same.

## 7. Tests: all 37 files

| file | exit | result | time |
|---|---|---|---|
| `asteroids/tests/test_analyse.wl` | 0 | 33 passed, 0 failed | 4 s |
| `bayes/tests/test_model.wl` | 0 | 23 passed, 0 failed | 1 s |
| `bell/tests/test_model.wl` | 0 | 35 passed, 0 failed | 1 s |
| `blackbody/tests/test_model.wl` | 0 | 23 passed, 0 failed | 0 s |
| `brownian/tests/test_model.wl` | 0 | 24 passed, 0 failed | 2 s |
| `cellular/tests/test_model.wl` | 0 | 16 passed, 0 failed | 1 s |
| `clt/tests/test_model.wl` | 0 | 23 passed, 0 failed | 1 s |
| `compton/tests/test_model.wl` | 0 | 25 passed, 0 failed | 1 s |
| `cosmology/tests/test_model.wl` | 0 | 27 passed, 0 failed | 1 s |
| `dynamical/tests/test_model.wl` | 0 | 114 passed, 0 failed | 1 s |
| `fluid/tests/test_model.wl` | 0 | 5 passed, 0 failed | 1 s |
| `grover/tests/test_model.wl` | 0 | 24 passed, 0 failed | 1 s |
| `henon/tests/test_model.wl` | 0 | 44 passed, 0 failed | 3 s |
| `hydrogen/tests/test_model.wl` | 0 | 23 passed, 0 failed | 1 s |
| `images/tests/test_model.wl` | 0 | 51 passed, 0 failed | 0 s |
| `lagrange/tests/test_model.wl` | 0 | 43 passed, 0 failed | 1 s |
| `lorenz/tests/test_model.wl` | 0 | 34 passed, 0 failed | 2 s |
| `magnetic/tests/test_model.wl` | 0 | 18 passed, 0 failed | 1 s |
| `mandelbrot/tests/test_model.wl` | 0 | 27 passed, 0 failed | 3 s |
| `montecarlo/tests/test_model.wl` | 0 | 19 passed, 0 failed | 1 s |
| `oscillator/tests/test_oscillator.wl` | 0 | 101 passed, 0 failed | 18 s |
| `pendulum/tests/test_model.wl` | 0 | 18 passed, 0 failed | 2 s |
| `primes/tests/test_model.wl` | 0 | 17 passed, 0 failed | 0 s |
| `quantum/tests/test_model.wl` | 0 | 14 passed, 0 failed | 1 s |
| `quantum_statistics/tests/test_model.wl` | 0 | 26 passed, 0 failed | 1 s |
| `quantum_tunnelling/tests/test_model.wl` | 0 | 20 passed, 0 failed | 1 s |
| `qubit/tests/test_model.wl` | 0 | 33 passed, 0 failed | 0 s |
| `relativity/tests/test_model.wl` | 0 | 16 passed, 0 failed | 1 s |
| `resonance/tests/test_model.wl` | 0 | 11 passed, 0 failed | 1 s |
| `scattering/tests/test_model.wl` | 0 | 7 passed, 0 failed | 1 s |
| `signal/tests/test_model.wl` | 0 | 13 passed, 0 failed | 0 s |
| `stem-core/tests/test_gifsync.wl` | 0 | 54 passed, 0 failed | 4 s |
| `stem-core/tests/test_loudness.wl` | 0 | 31 passed, 0 failed | 5 s |
| `stem-core/tests/test_platform.wl` | 0 | 21 passed, 0 failed | 1 s |
| `stem-core/tests/test_speech.wl` | 0 | 27 passed, 0 failed | 7 s |
| `thermo/tests/test_model.wl` | 0 | 28 passed, 0 failed | 1 s |
| `waves/tests/test_model.wl` | 0 | 23 passed, 0 failed | 1 s |

Total: 37 files, every one exit 0; 1091 passed, 0 failed.

- lagrange, magnetic, resonance and scattering print "Passed: n" and
  "Failed: 0" rather than a Results line.
- test_gifsync.wl prints 9 Export messages (`Export::fmterr`,
  `Export::fdir`); they come from its tests of failing GIF exports, which
  pass.
- In the first batch, thermo and waves exited 255 without running:
  "Your Wolfram product is not activated or is experiencing a
  license-related problem". The asteroids preset runs (section 4) were
  using kernels at the same time, so that was a licence count, not the
  tests. Both were run again alone: thermo 28 passed, waves 23 passed,
  exit 0. The first demo.wl attempt failed the same way at its start and
  was run again (section 9).

## 8. Smoke test

- Command: `tools/smoke_test.sh` (full run, not `--quick`).
- Exit 0, 23:27 to 23:52 (25 min).
- Report: docs/smoke_test_MacOSX-ARM64_2026-12-08_2327.txt (copied from
  the repo root, `cmp` identical).
- 33 of 33 apps OK and wrote a WAV; every GIF export succeeded; pendulum
  frame clipping PASS; demo.wl inside the run OK, 35/35, 634.7 s, no step
  skipped; Messages: none.
- Against the v1.6.0 Mac report (docs/smoke_test_MacOSX-ARM64_2026-10-16_1344.txt),
  only three app lines differ in mode, WAV length, loudness or peak:
  oscillator is new (iterate, 43.3 s, WAV 82.02 s, −17 LUFS, peak −3.96 dBFS);
  dynamical's peak moved from −1.13 to −1.07 dBFS (same WAV length and
  loudness; the spoken words moved, item 42); asteroids used a different
  week of live data. The 31 other apps took 538.4 s in all, against 552.8 s.

## 9. demo.wl and demo_html.wl

- `wolframscript -file demo.wl`: exit 0, 03:45:17 to 03:56:14;
  "Passed: 35/35 runs (33 unique apps)", total 655.8 s; no messages.
- `wolframscript -file demo_html.wl`: exit 0, no messages; demo/demo.html
  94.3 KB, version v1.7.0.

## Open

- Item 37: was left open on 2026-12-09; resolved on 2026-12-12 (section 10).
- docs/STATE_supporting_apps.md (untracked): deleted on 2026-12-12 at the
  user's request; its two open findings are items 47 and 48 in
  docs/PRE_RELEASE_REFINEMENTS.md, open for after v1.7.0.

## Files changed

Modified: AGENTS.md, README.md, asteroids/src/output.wl,
asteroids/tests/test_analyse.wl, demo.wl, demo_html.wl,
demo_outreach.wl, docs/APPS.md, docs/PRE_RELEASE_REFINEMENTS.md,
oscillator/AGENTS.md, oscillator/README.md, oscillator/config.json,
oscillator/experiments.wl, oscillator/main.wl, oscillator/src/output.wl,
oscillator/src/sonify.wl, oscillator/tests/test_oscillator.wl,
stem-core/ACCESSIBILITY.md, stem-core/AGENTS.md, stem-core/README.md,
tools/README.md.

Moved: RELEASE_NOTES_v1.6.0.md → docs/archive/RELEASE_NOTES_v1.6.0.md.

New: RELEASE_NOTES_v1.7.0.md, docs/RELEASE_NOTES_v1.7.0_EVIDENCE.md,
docs/VERIFICATION_release_v1.7.0.md,
docs/smoke_test_MacOSX-ARM64_2026-12-08_2327.txt.

Regenerated (gitignored output): asteroids/output, oscillator/output,
demo/.

## 10. Platform close-out, 2026-12-12

### The five reports

Filed in docs/ by the user, not edited here (`shasum` before and after
this section's work: identical).

| Report | Engine | Apps | demo.wl | Messages |
|---|---|---|---|---|
| smoke_test_Windows-x86-64_2026-12-10_2221.txt | 15.0.0, Windows-x86-64 | 33 of 33 OK | 35/35, 2129.7 s | none |
| smoke_test_Windows-ARM64_2026-12-11_0756.txt | 15.0.0, Windows-x86-64 | 33 of 33 OK | 35/35, 2079.3 s | none |
| smoke_test_Linux-x86-64_2026-12-11_2329.txt | 15.0.0, Linux-x86-64 | 33 of 33 OK | 35/35, 2694.8 s | none |

- All three: every GIF export succeeded, no demo step skipped, pendulum
  frame check PASS (500 frames, worst margins 119, 37, 37, 37 px), largest
  GIF/WAV difference 0.24 s (images).
- Loudness away from -17 LUFS by more than 0.05: lagrange -16.93,
  montecarlo -19.66 and relativity -24.57 in all three (Mac: -16.93,
  -19.47, -24.57); asteroids -17.22 in two (live data).
- demo_report_Windows-x86-64_2026-12-11.md (generated 09:18:38, 35 passed,
  2078 s) and demo_report_Linux-x86-64_2026-12-12.md (generated 01:09:24,
  35 passed, 2694.6 s) have the end time and duration of the demo.wl step
  in the 07:56 Windows and the Linux smoke run. They are those runs' demo
  reports, not further standalone runs.
- The 2026-12-10 Windows report has no "process ended" line, which the
  wrapper writes; the 2026-12-11 one has it, so `tools/smoke_test.ps1` has
  now run on Windows once, in its earlier form.
- The reports name the engine's architecture only. That the Windows host is
  ARM64 (Parallels on Apple silicon) comes from the user, and from the
  wrapper's `Windows-ARM64` file name.

### Speed against the Mac

Method as in docs/VERIFICATION_release_v1.6.0.md: the sum of the "seconds"
column over the apps common to both reports, asteroids excluded (live
data), here 32 apps; demo.wl's line separately. Reference:
docs/smoke_test_MacOSX-ARM64_2026-12-08_2327.txt.

| Run | Apps, s | Mac, s | Factor | demo.wl, s | Mac, s | Factor |
|---|---|---|---|---|---|---|
| Windows 12-10 22:21 | 2211.3 | 581.7 | 3.80 | 2129.7 | 634.7 | 3.36 |
| Windows 12-11 07:56 | 2251.0 | 581.7 | 3.87 | 2079.3 | 634.7 | 3.28 |
| Linux 12-11 23:29 | 2341.0 | 581.7 | 4.02 | 2694.8 | 634.7 | 4.25 |

At v1.6.0: Windows 3.5 and 3.2, Linux 3.9 and 4.5.

### tools/smoke_test.ps1 and the operating-system line

- The wrapper took the system ID from `PROCESSOR_ARCHITECTURE`, hence
  `Windows-ARM64` in the name of a report that says `Windows-x86-64`. It now
  runs `wolframscript -code 'Print[$SystemID]'` once before the run (not
  when `--out` is given) and keeps the output line that is a Windows ID;
  on the Mac the call prints the ID and then `Null`. If no ID comes back it
  warns and uses `Windows-x86-64`.
- `tools/smoke_test.sh` does not ask Wolfram: it maps `uname -s` and
  `uname -m`. It was left as it is; the names it gave on the Mac and on
  Linux equal `$SystemID`.
- `STEMPlatformDescription[]` (stem-core/src/platform.wl) also reads the
  host's architecture, from the registry's machine-wide environment key, in
  the PowerShell call it already made. If host and engine differ the line is
  "Windows 11 25H2 (build 26200), host ARM64, Wolfram Engine x86-64 under
  emulation"; if they agree, or the host is unknown, it is as before.
  tools/smoke_test.wl and demo.wl both print this function's result, so both
  reports get it without a change of their own.
- **Not run on Windows: there is no PowerShell on this Mac**, so neither the
  changed wrapper nor the registry read has been executed or parsed by
  PowerShell. What was run: the string functions in test_platform.wl, and
  the function's Windows branch with PowerShell's output replaced by
  `26200|25H2|ARM64` (the new line), `26200|25H2|AMD64`, `26200|25H2|` (both
  "... on x86-64") and nothing ("Windows 11 (build 26200) on x86-64", from
  `cmd /c ver`).

### Tests

- All 37 files again, after the change: every one exit 0; 1095 passed,
  0 failed. test_platform.wl has 25 (was 21); the others are as in section 7.
- The smoke test and demo.wl were not rerun on the Mac; its platform line is
  unchanged ("macOS 26.7.3 (Tahoe) on ARM64").

### Item 37

Resolved: "kept; the detector's limit of 15 exceeds every periodic preset's
period and the narration states it". The largest period among the presets is
8 (`period8`); the limit is spoken and printed when no period is found.

### Files changed in this section

tools/smoke_test.ps1, stem-core/src/platform.wl,
stem-core/tests/test_platform.wl, stem-core/AGENTS.md, AGENTS.md, README.md,
RELEASE_NOTES_v1.7.0.md, docs/RELEASE_NOTES_v1.7.0_EVIDENCE.md,
docs/PRE_RELEASE_REFINEMENTS.md, this file. New: the five reports.
