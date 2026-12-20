# MINT Access stem — Pre-Release Refinements

This document tracks small issues, wording improvements, and polish items to address before the next release tag. Items are added as they are noticed during development and should be reviewed and resolved before tagging the next version.

---

## oscillator/ app — post-implementation items (target: v1.7.0)

Added after task 1 of 3 (model, `iterate` mode, eight correctness
checks); `sweep`, `divergence` and `lyapunov` follow. demo.wl already
runs oscillator/ (period4, entry 26 after henon/), and the smoke test's
`--quick` list includes it.

### 33. docs/APPS.md and root README.md — add oscillator/ — DONE 2026-12-09

**Fix:** APPS.md entry (iterate mode, the ten presets, config keys
`simulation.oscillator.*`, `sonification.seconds_per_period`, output
names `iterate_<preset>_*`); README layout line, Quick Start commands and
a Projects subsection (driven damped pendulum, Taylor ch. 12, period
doubling in a differential equation after the logistic map). Wait until
the remaining modes exist, so the entries are written once.

**Done:** docs/APPS.md: a quick-comparison row and an `oscillator`
section (the four modes, every preset with its γ, 24 config keys with
defaults, the 12 output file kinds, checks 1–21, the measured
thresholds). README: layout line, Quick Start commands in the bash,
PowerShell and cmd blocks, play lines for macOS, Linux, PowerShell and
cmd, and a Projects subsection. "Thirty-two" and "32" read 33 wherever
they state the current count (APPS.md, README, demo_outreach.wl,
stem-core README/AGENTS/ACCESSIBILITY, tools/README); the dated ones
(the v1.6.0 Linux run's "32 of 32", tools/README's v1.5.1 history) are
kept. See docs/VERIFICATION_release_v1.7.0.md.

### 34. demo_html.wl — add oscillator/ — DONE 2026-12-09

**Fix:** appMeta entry for oscillator/ (primary WAV
`iterate_period4_audio.wav`, GIF `iterate_period4.gif`), matching the
demo.wl entry and its listening text.

**Done:** appMeta `oscillator` (title, description, listening guide,
primary `iterate_period4_audio.wav`, GIF `iterate_period4.gif` with alt
text, secondary `sweep_talk_audio.wav`, CLI line), placed after `henon`
in `$appOrder` as in demo.wl; the page now counts 33 apps. See
docs/VERIFICATION_release_v1.7.0.md.

### 35. stem-core — one copy of the narration sentence cache and narrated WAV export — DONE 2026-10-31

**Fix:** `SpeakNarration` / `SpeakSentence` / `NarrationSentences` /
`NarrationConventionIssues` (speech.wl) and `ExportNarratedWAV`
(output.wl) now exist in both dynamical/ and oscillator/ (copied, with
app-named globals). Move one copy to stem-core and have both apps use
it; dynamical/'s divergence mode needs the slot-padding arguments.

**Done:** stem-core `src/narration.wl` holds `NarrationSentences`,
`NarrationConventionIssues`, `SpeakSentence`, `SpeakNarration` and
`ExportNarratedWAV` (with dynamical's `introSlot`/`outroSlot`); both apps
use it and keep no copy. dynamical's four modes give byte-identical WAVs
(`cmp`). See `oscillator/VERIFICATION_followup.md`.

### 36. oscillator/ `rolling` preset — phi(0) = 0 or −π/2? — DONE 2026-10-31

**Decide:** the spec gives (1.503, 0) with "13 clockwise rotations in the
first 18 cycles". Measured: phi(0) = 0 gives 1 net clockwise rotation in
18 cycles, phi(0) = −π/2 gives exactly 13. The preset was kept at 0 and
the console prints the measured count next to Taylor's 13; switch it to −π/2 if the
preset should reproduce Taylor's figure.

**Done:** `chaos`, `window` and `rolling` start from −π/2 (Taylor's
figures 12.14 and 12.15 use the cascade's initial conditions); `rolling`
makes 13 clockwise rotations in the first 18 cycles, now check 9.

### 37. oscillator/ — periodic presets test periods only up to 15 — RESOLVED 2026-12-12, kept

**Decide:** with 60 drive periods and a transient of 30, a period k is
tested only when the 31 samples after the transient hold two of its
cycles, so the detector tests up to 15 (the 100-period presets test up
to 32). The narration says "no period up to 15" in that case. If "up to
32" should hold for every preset, the periodic presets need 94 drive
periods (or a shorter transient).

**Resolved:** kept; the detector's limit of 15 exceeds every periodic
preset's period and the narration states it. (The largest is `period8`'s 8;
the outro and the console give the limit whenever no period is found.)

### 38. oscillator/ — one `rolling` run took 3671 s instead of ~76 s — CLOSED 2026-10-31, not reproduced

**Investigate:** in a batch of ten back-to-back preset runs on
2026-10-30, `rolling` spent an hour before writing its WAV (started
23:08:51, WAV at 00:09:08); the system did not sleep. A rerun with
per-line timestamps took 76 s. Not reproduced; the speech tier (`say`,
since `SpeechSynthesize` returns no audio on this machine) is the
likeliest suspect. See `oscillator/VERIFICATION_iterate_mode.md`,
finding 6.

**Closed:** the ten presets were run back to back again with per-line
timestamps (52–76 s each, 9 min 54 s in all); it did not recur. The speech
suspicion does not hold up: every narration in both batches went through
`SpeechSynthesize[]` with Samantha, and its intermittent failure
(`SpeechSynthesize::interr`, about 1 call in 10, in the Claude Code shell
and in Terminal alike) returns in 0.2 s, not after an hour. See
`oscillator/VERIFICATION_followup.md`.


### 39. oscillator/ sweep, divergence and lyapunov modes — demo.wl and demo_html.wl — DONE 2026-12-09

**Decide:** demo.wl runs oscillator in iterate mode (period4) only;
divergence (`chaos`, 1 min) and lyapunov (`talk`, 3.3 min) are now there too. A
sweep entry (`talk`, 1.5 min, or `cascade`, 2.5 min) would let the demo
play the bifurcation diagram; demo_html.wl has no oscillator entry at all
(item 34).

**Done:** oscillator's primary stays iterate `period4`; demo.wl runs it a
second time, sweep `talk` (35 runs for 33 apps: dynamical and oscillator
twice), and demo_html.wl plays `sweep_talk_audio.wav` as its secondary
WAV. demo/README.md lists and plays it after period4. Divergence and
lyapunov stay out of the demo (1 and 3.3 min more). See
docs/VERIFICATION_release_v1.7.0.md.

### 40. asteroids/ CSVs — numbers printed on two lines — DONE 2026-12-09

**Fix:** `missDistanceKm` (millions of km) is written with
`ToString[NumberForm[x, spec], OutputForm]`, which prints large values
as a two-line "× 10^6", so every asteroids CSV on disk has broken rows
(25 files, e.g. 34 of 34 rows in `asteroids_2026-10-01_2026-10-07.csv`).
oscillator/'s iterate CSVs had the same fault (phi'(0) = −2.6e-23) and
now pass `ExponentFunction -> (Null &)`. The root AGENTS.md CSV rule
recommends the form that breaks; it needs the ExponentFunction (or a
stem-core formatter), and every app's CSV writer a look.

**Done:** the AGENTS.md rule ("Numbers in CSV") now gives
`ToString[NumberForm[x, spec, ExponentFunction -> (Null &)], OutputForm]`,
which is always one line of plain decimals, and says why both parts are
needed. asteroids/src/output.wl uses it for all 12 numeric fields; 4 new
tests (33 in all) write a row with a miss distance of 4.5e7 km and read it
back. The other CSV writers were looked at (every file that calls
ExportCSV or exports "CSV"): two cells still use NumberForm without the
exponent rule, and neither can reach scientific notation with the
default settings: dynamical's `bifurcation_r` column (r between 3 and 4)
and quantum_statistics' column headers (`n_FD_T<T>K`, temperatures from
`temp_min` 100 K to `temp_max` 50000 K; a `temp_max` of 1e6 K or more
would break them). Every
asteroids CSV on disk was written again with its own date range or
preset (27 files). Every CSV on disk outside demo/ parses. See
docs/VERIFICATION_release_v1.7.0.md for the counts and for demo/.

### 41. Test harness — a parse error exits 0 — DONE 2026-10-31

**Fix:** the apps' tests count PASS/FAIL and exit 1 only when a counted
test fails. A syntax error in a test file (seen in oscillator's while
writing it: a comment holding `*)`) stops the script after the tests
before it, prints no "Results" line and exits 0. Each test file could
exit 1 unless it reaches its last line, e.g. by checking `$MessageList`
for `Syntax::` or counting the expected tests.

**Done:** stem-core `tests/harness.wl` (`STEMTestGuard[]`), two lines at
the top of all 37 test files: the file is read again with `Get` under
`CheckAbort`/`Catch`, and anything but the footer's `Exit` ends in
`Exit[1]` with a sentence naming the cause. All 37 files give the same
exit code and Results line with and without it; a deliberately broken
copy of the oscillator tests exits 1 (0 without the guard). See
`oscillator/VERIFICATION_divergence_lyapunov.md`.

### 42. dynamical/ sweep — "period two" spoken 4 s before the 660 Hz marker — DONE 2026-10-31

**Decide:** the spoken changes are detected (tolerance 1e-3, 200
transient iterations, 2 steps) and say "period two" at r = 2.981; the
marker sits at the exact r1 = 3. Just below r1 the alternation decays
too slowly to fall under 1e-3. Options: leave it (the words report what
the sound does), a longer detection transient for the words only, or
markers from the detected changes as in oscillator/.

**Done:** both apps speak the doubling words at the known thresholds
(stem-core `STEMAnchorAnnouncements`): dynamical at r1 = 3, 1 + √6,
3.5441, 3.5644 and the onset 3.5699 ("period two" now at r = 3.002,
121.80 s, was 2.981, 117.32 s); oscillator at the bisected γ1..γ4
(cascade "period two" at 1.0664, 57.35 s, was 1.0661, 55.43 s).
Windows keep grid detection.

### 43. oscillator/ sweep — words queue up in the cascade's chaos — DONE 2026-10-31

**Decide:** with announce_min_steps 1 the cascade speaks 15 changes, 11 of
them from 1.0829 to 1.0867 (chaos and the single-step windows 12, 20, 6,
12, 18, 7), and 7 wait for the previous word, up to 3.9 s behind their step (talk: up to
2.4 s). Options: keep (every window is named), or speak only windows of
at least 2 steps after the first chaos.

**Done:** inside the chaos only windows of period ≤ 6 are spoken
(`announce_max_window_period` / `max_window_period`, default 6, in both
apps); a longer window counts as chaos. cascade: 7 words (was 15, none
waits now); talk: 5 (was 13); overview: unchanged (16).

### 44. oscillator/ lyapunov — the floor of −1.5 against the tone's harmonics — DONE 2026-10-31

**Decide:** the spec sets the floor to −1.5 with 1 octave per unit λ. Then
the λ tone's 2nd harmonic passes through the 220 Hz reference at λ = −1
(a beat that sounds like a zero crossing; the console warns), and the
A-weighting correction reaches +11.5 dB at 78 Hz. dynamical/ chose −0.5
for exactly this (its decision 6: 2nd harmonic a tritone above the
reference, correction within +3.3 dB). Options: a floor above −1 (e.g.
−0.9), 0.6 octave per unit (clearance positive down to −1.5), or a λ
tone without the 2nd harmonic in oscillator/.

**Done:** the floor default is −0.5, as in dynamical (`oscillator/config.json`
`sonification.lyapunov.floor` and the fallback in main.wl). `lyapunov` with
`talk`, rerun: the λ1 tone runs from 155.6 to 303.9 Hz (was 77.8 to 303.9),
the A-weighting correction from −2.7 to +3.3 dB, the harmonic-crossing
warning no longer appears, the WAV is 121.3 s (unchanged), checks 18–21
pass, 198 s to run.

### 45. oscillator/ experiments.wl — iterate presets only — DONE 2026-12-09

**Decide:** experiments.wl runs the ten iterate presets. The five
divergence presets (1 min each) and the sweep and lyapunov `talk` runs
(1.5 and 3.3 min) could join it; `cascade`/`overview` take 2.6–11 min.
dynamical/experiments.wl was run once after its spoken words were added
(exit 0, 129 s).

**Done:** experiments.wl covers all four modes: the ten iterate presets,
sweep `talk`, the five divergence presets and lyapunov `talk`, 17 runs;
`cascade`/`overview` are named in its header as left out for time. Run:
17 of 17 as expected, exit 0, 17 min 12 s, no messages. See
docs/VERIFICATION_release_v1.7.0.md.

### 46. oscillator/ config — the iterate keys at two depths — DONE 2026-12-09

**Housekeeping for the v1.7.0 consolidation, not now:** the Poincaré
layer's keys sit under `simulation.oscillator.iterate.*`
(`transient_periods_audio`) and `sonification.oscillator.iterate.*`
(`layer`, `poincare_low_hz`), while the older iterate keys are flat
under `simulation.oscillator` (`preset`, `gamma`, `transient_periods`, …).
Worth flattening when the docs are written.

**Done:** the keys are `simulation.oscillator.transient_periods_audio`,
`sonification.oscillator.layer` and `sonification.oscillator.poincare_low_hz`.
`RenamedCfg` (oscillator/src/output.wl) still reads the old paths from a
config file or the command line; an old path that is set wins and prints
one line ("Note: <old> is deprecated; it still works, but use <new>.").
7 new tests (101 in all). period3's WAV and CSV are byte-identical at
HEAD, with the new keys and with the old paths given on the command
line. Docs: oscillator/AGENTS.md, oscillator/README.md, docs/APPS.md.
See docs/VERIFICATION_release_v1.7.0.md.

---

## Chaos apps side by side — open items (after v1.7.0)

Found on 2026-10-06 while comparing pendulum/, lorenz/ and henon/ with
dynamical/ for the chaos talk; checked against the code and filed here on
2026-12-12.

### 47. Marker tones — 880 Hz and 440 Hz mean different things across apps — DONE 2026-12-15

**Decide:** in the apps that use stem-core's EventLayer (pendulum/,
lorenz/, henon/ attractor mode), 880 Hz marks an apex and 440 Hz a zero
crossing, 40 ms each. In dynamical/, 880 Hz marks the period-4 bifurcation
(lyapunov mode) and 440 Hz the onset of chaos; henon/'s and oscillator/'s
sweeps use 440 Hz for the onset of chaos too, and oscillator/'s iterate
mode uses 880 Hz for the end of the transient. In a talk that mixes the
apps, the same pitch means different things. Either give one family other
pitches, or say it in the listening guides.

**Done:** stem-core's EventLayer markers are now 40 ms band-limited noise
clicks (apex 2.8-5.6 kHz, crossing 0.7-1.4 kHz), so no data tone can be
mistaken for them and they share no pitch with dynamical's, henon's or
oscillator's markers, which stay as they were. See
docs/VERIFICATION_polish_markers.md.

### 48. henon/ — main.wl and experiments.wl name their files differently — DONE 2026-12-18

main.wl writes `henon_<mode>.wav` and `henon_<mode>.csv` (attractor, sweep,
reverse); experiments.wl writes `<name>_audio.wav` and `<name>_data.csv`, the
form dynamical/ and oscillator/ use. If main.wl changes, demo.wl,
demo_html.wl, README.md, docs/APPS.md, henon/README.md and henon/AGENTS.md
name the old files.

**Done:** both files take their names from `HenonOutputPaths`
(henon/src/output.wl). main.wl now writes `<mode>_audio.wav`, `<mode>.gif`,
`<mode>.png` and `<mode>_data.csv`; experiments.wl's names are unchanged.
11 files renamed (list in docs/VERIFICATION_open_items_dec.md); their
contents are the same. demo.wl, demo_html.wl, README.md, docs/APPS.md,
henon/README.md and henon/AGENTS.md use the new names; `demo.wl
--check-only` and demo_html.wl accept the old attractor names in a `demo/`
folder from an earlier run.

### 49. stem-core EventLayer — event times in trajectory units, audio in seconds — DONE 2026-12-16

`SpatialLayer` and `MotionLayer` stretch the trajectory's own time span
(`First[t]`..`Last[t]`) over the whole audio (`sonification.duration`), but
`EventLayer` places an event at `t / duration`. Where the two differ, the
markers are at the wrong moment and those after the end of the audio are
dropped (they were silently piled on the last sample before 2026-12-15).
Measured on the default runs (polish task 4,
`docs/VERIFICATION_polish_task4.md`):

| App | t span | Audio | Events | Past the end |
|---|---|---|---|---|
| brownian | 0-20 | 10 s | 159 | 151 |
| henon | 0-2000 | 10 s | 732 | 728 |
| lagrange l4 | 0-37.7 | 18.85 s | 8 | 5 |
| qubit | 0-150 | 10 s | 4 | 4 |
| asteroids | 0-22.78 | 23.45 s | 1 | 0 (0.67 s early) |

pendulum, lorenz, primes, quantum and waves match (span = duration).
scattering had the same mismatch and passes EventLayer a copy in audio
seconds since task 4. The fix in EventLayer is one line (rescale the event
time from the span onto the audio), but it changes how those apps sound:
henon would get 732 clicks in 10 s instead of 4, brownian 159 instead of 8.
Each needs a decision on how many markers it should have (a minimum spacing,
or a stronger prominence threshold) before the line changes.

**Done (polish tasks 5 and 5b):** EventLayer stretches the trajectory's
time span over the audio, as SpatialLayer and MotionLayer do; a burst that
would run past the end ends on the last sample. scattering's per-app copy
is gone. Every detected event is marked unless
`sonification.events.max_events` caps them (default 0); henon sets 24 and
brownian 12, chosen by listening. A cap spreads the marks over the whole
span (one window per mark, the strongest in each, at least
`sonification.events.min_spacing_seconds` = 0.25 s apart), and EventLayer
prints `Events: n detected, m marked.`. henon 732 detected -> 24 marked
(4 heard before), brownian 159 -> 11 (8); lagrange l4 now marks all 8 (3
before), qubit all 4 (0). The other EventLayer apps' WAVs are
byte-identical to the uncapped timing fix. Measurements:
`docs/VERIFICATION_event_timing.md`.

### 50. scattering/ scatter — the intro promises rising volume; periapsis is silent — DONE 2026-12-18

The intro says "rising pitch and volume" as the particle nears the nucleus, but the volume follows speed, so periapsis is silent (-78.6 dBFS) apart from its click (docs/VERIFICATION_polish_task4.md, section 2).

**Done:** the loudness follows the repelling force 1/r² (level in dB
linear in the logarithm of the force, over the mode's 21 dB range), so
closest approach is the loudest moment; the pitch and pan arrays are
identical to before. The intro now says so and calls the marker a click.
Closest approach, quarter second: −39.3 dBFS before (click included;
−85.7 dBFS beside the click), −14.1 dBFS after. See
docs/VERIFICATION_open_items_dec.md and scattering/AGENTS.md, decision 1.

### 51. Full smoke runs — no second kernel during the run — CLOSED 2026-12-18, noted, not reproduced

Full smoke runs: no second kernel during the run; two SIGSEGVs (exit 139) on 2026-12-16 with one, none without (docs/VERIFICATION_release_v1.8.0.md, section 7).

**Closed:** one line in tools/README.md and in the headers of
tools/smoke_test.sh and tools/smoke_test.ps1 says that a full smoke run
should be the only kernel. The crash was not reproduced and its cause is
not known.

## v1.8.0 polish tasks — DONE 2026-12-15 to 2026-12-16

Five polish tasks after v1.7.1, each with its verification file. #47 and
#49 above were closed by tasks 3 and 5.

### Loudness limiter rollout — DONE 2026-12-15

The look-ahead limiter is on for lagrange l4, waves ripple and images
hsb, and stays off with a console sentence and a README section for
relativity chirp and montecarlo sweep (rule: at most 3 dB of reduction
and 1 dB of contrast change). See docs/VERIFICATION_loudness_limiter_rollout.md.

### `simulation.seed` for every app with random draws — DONE 2026-12-15

21 apps take `simulation.seed`, print it and seed once; the per-app seed
keys are gone; library code draws inside `BlockRandom`; the speech tier
no longer takes a draw. Same seed, byte-identical WAV, GIF and CSV (106 of
106 files). See docs/VERIFICATION_determinism.md.

### EventLayer markers as noise clicks — DONE 2026-12-15

Closes #47. Apex, crossing and approach markers are band-limited noise,
so they share no pitch with any data tone; events after the end of the
audio no longer pile up on the last sample. See
docs/VERIFICATION_polish_markers.md, section 1.

### waves GIFs at their intended size — DONE 2026-12-15

ripple.gif 280 x 280 px (was 60 x 60), interference.gif 480 x 240 px
(was 80 x 40). See docs/VERIFICATION_polish_markers.md, section 3.

### asteroids' closest-approach tone and scattering's periapsis click — DONE 2026-12-16

EventLayer has an `"approach"` detector, so asteroids' tone sounds;
scattering's apex column is `Log[rMax/r]`, so its periapsis click is
found. See docs/VERIFICATION_polish_task4.md, sections 1 and 2.

### ExportPNG timestamps — DONE 2026-12-16

`ExportPNG` drops the `eXIf` and Creation Time chunks, so a PNG is
byte-identical across runs. See docs/VERIFICATION_polish_task4.md, section 3.

### NormalizeToLoudness correction passes and the lorenz limiter — DONE 2026-12-16

Up to three correction passes bring a file within 0.01 LU of the target
(lagrange l4: -16.927 to -17.000 LUFS); the lorenz limiter is off with a
stated reason (10.11 dB of reduction on the default run). The loudness
line says "aimed at -17 LUFS" when the peak ceiling stops the gain short
(v1.8.0 consolidation). See docs/VERIFICATION_polish_task4.md, sections 4
and 5, and docs/VERIFICATION_release_v1.8.0.md.

### EventLayer event timing and density cap — DONE 2026-12-16

Closes #49. See #49 above and docs/VERIFICATION_event_timing.md.

## v1.9.0 work, December 2026 — DONE 2026-12-17 to 2026-12-19

Four tasks after v1.8.0 and the consolidation pass, each with its
verification file. #48, #50 and #51 above were closed by the second.

### trajectory/ — new app — DONE 2026-12-17

A point's motion from a file (CSV or Abaqus XY report), modes `voices`
and `point`, German narration on macOS, six checks. See
trajectory/VERIFICATION_trajectory.md.

### Open items #48, #50, #51 and trajectory in the documents — DONE 2026-12-18

henon's file names, scattering's loudness from the force, the
single-kernel note for full smoke runs, 34 apps in the documents. See
docs/VERIFICATION_open_items_dec.md.

### lorenz/ chaos modes `divergence`, `lyapunov`, `maxima` — DONE 2026-12-18

Ten checks; `STEMLyapunovSpectrum` takes a starting frame (`"Frame"`).
See lorenz/VERIFICATION_chaos_modes.md.

### lorenz/ divergence transient, the sweep's spoken words; UTF-8 video titles — DONE 2026-12-18

δ is applied after 20 time units; "chaos" is spoken where λ1 first
exceeds 0.01; `tools/make_presentation_video.wl` decodes a UTF-8 title.
See lorenz/VERIFICATION_chaos_modes_2.md.

### The demo page's scatter recording from 7 October — DONE 2026-12-19

Found in docs/VERIFICATION_open_items_dec.md, section 6. demo.wl runs
scattering a second time, in `scatter` mode, so
`demo/scattering/output/scatter_audio.wav` is written by every full run.
See docs/VERIFICATION_release_v1.9.0.md, section 2.

### lorenz/ — one experiments file — DONE 2026-12-19

`experiment.wl` (one preset, chosen by editing a line) is merged into
`experiments.wl`: the six presets of lorenz mode and the six chaos runs,
12 runs in one kernel. See docs/VERIFICATION_release_v1.9.0.md, section 1.

### Smoke test `--quick` — one chaos mode of lorenz — DONE 2026-12-19

The quick set has nine apps; lorenz runs in `maxima` mode there. See
docs/VERIFICATION_release_v1.9.0.md, section 3.

### Windows and Linux at v1.9.0; sleep during long Mac runs — DONE 2026-12-19 to 2026-12-20

Both systems ran the full smoke test (34 of 34, demo.wl 37 of 37) and
`lorenz/experiments.wl` (12 of 12) on 2026-12-19. `tools/smoke_test.sh`
starts itself under `caffeinate -i -s` on macOS. See
docs/VERIFICATION_release_v1.9.0.md, sections 11 and 12.

### Open after v1.9.0

- trajectory/ German narration on Windows and Linux: the default (English) run passed there on 2026-12-19; `--simulation.speech.language=de` and its English fallback have not been run on those systems, only tested through the function (trajectory/VERIFICATION_trajectory.md, "Not run").
- `tools/make_presentation_video.wl`: the UTF-8 title decoding has not been tried on Windows or Linux (lorenz/VERIFICATION_chaos_modes_2.md, section 4).
- scattering/: the scatter presets `glancing`, `headon` and `backscatter` and `scattering/experiments.wl` were not rerun after #50 (docs/VERIFICATION_open_items_dec.md, section 2).
- trajectory/experiments.wl has not been run as a whole (trajectory/VERIFICATION_trajectory.md, "Not run").
- lorenz mode prints the loudness measurement twice: the standard loudness line and the shortfall line both carry it; the shortfall line should carry only the reason.
- The demo page's other secondary recordings (fluid, bayes, qubit and so on, 36 files dated 7 October) are still left over from October, as scattering's scatter recording was (docs/VERIFICATION_release_v1.9.0.md, section 2).

---

## To be triaged (noticed but not yet fully specified)

*(Add items here as they come up during development — move to a numbered section above once the fix is clear)*

---

## Resolved

### v1.9.0 consolidation: release notes, archival, badge — Fixed in v1.9.0

**Fixed:** `RELEASE_NOTES_v1.9.0.md` written in the v1.8.0 style (the
trajectory app, the Lorenz chaos modes, fixes, the WAVs that changed since
v1.8.0), every number citing its file; `docs/RELEASE_NOTES_v1.9.0_EVIDENCE.md`
maps sections to files. `RELEASE_NOTES_v1.8.0.md` moved to `docs/archive/`;
README badge 1.9.0. demo.wl makes 37 runs for 34 apps. The December tasks
are marked done above; what is open is listed under "Open after v1.9.0".
See docs/VERIFICATION_release_v1.9.0.md.

### v1.8.0 consolidation: release notes, archival, badge — Fixed in v1.8.0

**Fixed:** `RELEASE_NOTES_v1.8.0.md` written in the v1.7.0 style (loudness,
determinism, markers, fixes, the WAVs that changed since v1.7.1), every
number citing its verification file; `docs/RELEASE_NOTES_v1.8.0_EVIDENCE.md`
maps sections to files. `RELEASE_NOTES_v1.7.0.md` and
`RELEASE_NOTES_v1.7.1.md` moved to `docs/archive/`; README badge 1.8.0. The
loudness line says "aimed at" when the peak ceiling stopped the gain
short. The five polish tasks are marked done above; #48 and #50 stay open.
See docs/VERIFICATION_release_v1.8.0.md.

### v1.4.0 consolidation, Part C: release notes, archival, badge link — Fixed in v1.4.0

**Fixed:** `RELEASE_NOTES_v1.4.0.md` written in the same structure, tone,
and level of detail as `RELEASE_NOTES_v1.3.0.md` — an opening paragraph
situating the release, one prose subsection per new app (`hydrogen/`,
`bayes/`, `scattering/`, `resonance/`, `fluid/`, in demo listening order)
each covering the scientific concept with a real-world anchor, the
sonification approach, sensory listening guidance, and a runnable
`afplay` example, a new "What comes next" section documenting the
strategic pause, an updated three-command "Getting started" section
(demo runtime corrected to the actual measured 306.6 s / ~5 minutes for
22 passes / 21 unique apps, not the brief's guessed 12-15 minutes; crown
jewel set to `resonance/`'s galilean mode per spec), and an updated
Acknowledgements section thanking the broader Wolfram Language community.
`RELEASE_NOTES_v1.3.0.md` moved to `docs/archive/RELEASE_NOTES_v1.3.0.md`
via `git mv`, matching the v1.0.0/v1.1.0/v1.2.0 archival pattern. Root
`README.md`'s version badge already pointed to `RELEASE_NOTES_v1.4.0.md`
(set ahead of the file's existence back in Part A, the same "badge
updated ahead of the file" pattern the v1.3.0 pass used) and is now
valid; the inline body link ("See RELEASE_NOTES_v1.3.0.md for full app
descriptions...") still pointed at the now-archived v1.3.0 file and has
been updated to `RELEASE_NOTES_v1.4.0.md` to match.

**Consistent with Parts A and B:** this document uses **21** apps
throughout, not the "22" figure repeated in each part's own brief text —
the release notes' opening paragraph and "Getting started" section say
"twenty-one" apps / "all twenty-one apps," matching `docs/APPS.md`, root
`README.md`, `AGENTS.md`, `demo.wl`, and `demo_html.wl`, all already
corrected to this count in Parts A and B. Introducing "22" into the
public-facing release notes at this final step would have reopened the
exact inconsistency the last two passes closed.

### v1.4.0 consolidation, Part B: demo.wl and demo_html.wl for hydrogen/, scattering/, resonance/, fluid/ (bayes/ already done)

**Fixed:** Items 20 (hydrogen/), 26 (scattering/), 29 (resonance/), and 32
(fluid/) — the `demo.wl`/`demo_html.wl` integration left open by Part A.
Confirmed by inspection (not assumed) that `demo.wl`'s `$demoApps` already
contained `hydrogen` (spectrum mode, positioned after `quantum`, before
`thermo`), `resonance` (galilean mode, after `lagrange`, before `cellular`),
and `fluid` (karman mode, after `waves`, before `quantum`) from earlier
sessions — only `scattering` was actually still missing. Added a
`scattering` entry (discovery mode) to `$demoApps` immediately after
`magnetic`, before `primes` — honouring the "after magnetic/" half of this
item's own instruction literally (magnetic and primes are already
adjacent) rather than "before resonance/" (an alternate phrasing floated
in Part B's own brief), which is not achievable without moving `resonance`
seven positions earlier — the identical "before X" mismatch bayes/thermo/
montecarlo/magnetic/fluid/resonance's own build notes hit, resolved the
same way. Updated `demo.wl`'s header comment ("20 apps" -> "21 apps"),
`demo/README.md`'s generated app-count text ("20" -> "21"), the
hand-curated numbered listening-order list (inserted `scattering` as a
new item 9, ahead of `hydrogen`, on the reasoning that discovering the
nucleus narratively precedes explaining the atom built around it —
renumbering `hydrogen`..`cosmology` from 9-20 to 10-21), and the `afplay`
example list.

`demo_html.wl` had only `bayes` among the five v1.4.0 apps in its
`appMeta`/`$appOrder` (per item 23, already resolved) — `hydrogen`,
`scattering`, `resonance`, and `fluid` were still entirely missing. Added
full `appMeta` entries for all four (title, description, listening guide,
primary/secondary WAV labels, GIF, alt text, CLI, `listening_guide_note`
pointing to each app's `LISTENING_GUIDE.md`, matching the `bayes`/`images`
precedent), using the exact content this task's own brief specified,
adapted to this file's actual `secondary_wavs` schema (list of
`<|"file"->..., "label"->...|>` associations, not the brief's flat
parallel-list form) and given the mandatory `gif_static`/`gif_alt` keys
`GifFigure` requires (omitted from the brief's snippets). `$appOrder`
gained all four apps, each placed by the same rule used above: honour
whichever half of "after X, before Y" already holds true in this array,
insert immediately after X otherwise-adjacent app when Y does not. Three
of the four resolved to literal placements per the brief's own primary
instruction (`fluid` after `waves`/before `pendulum` — both hold here
directly; `resonance` after `lagrange`, landing before `images` since
`asteroids` already precedes `lagrange`; `hydrogen` after `quantum`,
landing before `thermo` since `primes` already precedes `quantum`), while
`scattering` needed the same "after magnetic" resolution as in `demo.wl`
(landing before `lorenz`, since `primes` already precedes `magnetic` in
this array). Also updated the header/footer version strings (v1.3.0 ->
v1.4.0), the "Seventeen"/"seventeen" app-count text (-> "Twenty-one"/
"twenty-one"), and the "19 passes total, 18 unique apps" summary comment
(-> "22 passes total, 21 unique apps").

Verified, not assumed: ran the full `demo.wl` (22/22 passes, 21 unique
apps, 306.6s total, including live asteroid data and the new `scattering`
run) and then `demo_html.wl` (21/21 sections "OK — all outputs present",
zero `[WARNING]` lines; the generated `demo/demo.html` has 21 correctly
numbered sections, 1-21, in the specified order, confirmed by grepping
both the nav list and the section headings — they match exactly).
Confirmed every secondary WAV/GIF referenced in the four new `appMeta`
entries actually exists in `demo/<app>/output/` (each app's own
`output/` directory already had all three of its modes' outputs from
earlier development sessions, which `demo.wl`'s copy step — copying
every file present in `<app>/output/`, not just the invoked mode's
"expected" list — carried into `demo/<app>/output/` even though `demo.wl`
itself only invokes one mode per app).

### v1.4.0 consolidation, Part A: docs for hydrogen/, bayes/, scattering/, resonance/, fluid/

**Fixed:** Items 18-19 (hydrogen/), 21-22 (bayes/), 24-25 (scattering/),
27-28 (resonance/), and 30-31 (fluid/) — `docs/APPS.md` and root
`README.md` entries for all five v1.4.0 apps. `docs/APPS.md` gained full
entries (all modes, config keys sourced from each app's actual
`config.json`, output filenames sourced from each app's `main.wl`) for
all five, positioned after `magnetic`. Root `README.md` gained: five
repository-layout lines; Quick Start CLI examples for all three modes of
each app; five Projects subsections (matched in length/level to the
existing subsections); nine `afplay` examples
(`spectrum_audio.wav`/`transitions_audio.wav` for hydrogen,
`coin_audio.wav`/`model_audio.wav` for bayes, `discovery_audio.wav` for
scattering, `galilean_audio.wav`/`kirkwood_audio.wav` for resonance,
`karman_audio.wav`/`strouhal_audio.wav` for fluid); and the version badge
bumped to 1.4.0, linking to `RELEASE_NOTES_v1.4.0.md` (not yet
created — Part C's job, same "badge updated ahead of the file" pattern
the v1.3.0 pass used).

Root `AGENTS.md` also updated (not separately numbered above, same
"leave the listing complete" precedent set by the v1.3.0 pass's
`dynamical/` fix): all five apps added to the per-project `AGENTS.md`
list, the repo-structure diagram, the "How to run" CLI block, and the
"Tests" block (all five ship a `tests/test_model.wl`). The "Sonification
paradigms" section was extended: `hydrogen` (`orbitals` mode) added to
the spatial-field-based group alongside `images`/`cosmology`, noting it
is the project's other quantum-mechanics app alongside `quantum`; `bayes`
(`coin`/`gaussian` modes) added to the spectral-synthesis-based group
alongside `thermo`, noted as the project's first statistics app reusing
`thermo`'s exact technique; `scattering` and `resonance` noted as joining
`lagrange`/`magnetic` in the orbital/celestial-mechanics group, `fluid`
as joining `waves` in the continuum-mechanics group; a note that
`resonance` is the first app to use two sonification paradigms in
different modes of the same app (event-based `galilean`, versus
spectral-synthesis-based `kirkwood`/`saturn`); and a note that `fluid`'s
vortex-particle-method wake model is an educational approximation, not a
CFD tool, with a future-enhancement pointer to a full FEM/Navier-Stokes
solve if runtime permits.

Per-app `README.md` files for all five were spot-checked against
`relativity/README.md` and `thermo/README.md` for structural parity
(physics section, mode descriptions with sensory listening language,
config-key table, output-filename table, `LISTENING_GUIDE.md` reference)
and found already complete — no changes needed. (No app `README.md` in
this repo links back to the root `README.md`; that is not an established
convention here, so none was added.)

**Correction, not assumed:** this brief's own text states "the project
now has 22 apps." Counting actual app directories (`ls -d */`, excluding
`stem-core/`, `config/`, `docs/`, and the gitignored `demo/`) gives
**21**, matching this brief's own itemised list (8 + 5 + 3 + 5 = 21), not
22. `docs/APPS.md`'s and root `README.md`'s app-count text now reads
"twenty-one"/"21" throughout, not "twenty-two"/"22" — the same kind of
stale-count correction the v1.3.0 pass made ("sixteen" -> the real count
of that pass). Items 20, 23, 26, 29, 32 (demo.wl/demo_html.wl
integration) remain open above — those are Part B; note that `demo.wl`
itself (inspected, not assumed) already contains entries for `hydrogen`,
`bayes`, `resonance`, and `fluid` from earlier sessions — only
`scattering` (item 26) is actually still missing from `demo.wl` itself,
though all five still need their `demo_html.wl` `appMeta` entries per
items 20/23/26/29/32's own text.

### Item 23 resolved: demo.wl and demo_html.wl — add bayes/

### Item 23 resolved: demo.wl and demo_html.wl — add bayes/

**Fixed:** `demo.wl`'s `$demoApps` array gained a `bayes` entry (coin mode,
defaults: theta_true=0.7, 100 flips — no CLI overrides needed since the
demo preset matches `bayes/config.json`'s own defaults exactly), inserted
between `primes` and `images` per this item's instruction (the array's
`primes` entry is already immediately followed by `images`, so no
reordering conflict here, unlike the demo_html.wl case below). Header
comment, demo/README.md's app count ("17" -> "18 STEM apps"), the
numbered listening-order list, and the afplay examples list were all
updated; the listening-order list and afplay list place `bayes` right
after `primes` (position 6, renumbering `quantum`..`cosmology` from
6-17 to 7-18) since that list has always been a separate hand-curated
narrative order from the run-order array, not identical to it.

`demo_html.wl`'s `$appOrder` gained `"bayes"` positioned after
`"primes"` and before `"quantum"` — **not** "before images" as this
item's own text stated. The page's listening order already has
`primes` at position 5 immediately followed by `quantum` at position 6,
with `images` much later at position 14 (seven apps further along);
following the page's own established order (the same resolution
`demo.wl`/`demo_html.wl`'s items 10/14/17 for thermo/montecarlo/magnetic
used for an identical "before X" mismatch) keeps the
primes-(number theory) -> bayes-(probability) -> quantum-(physics)
domain-shift the original build note intended, without uprooting bayes
from primes by seven apps. A full `appMeta` entry was added (title,
description, listening guide, primary WAV label, `coin.gif`, secondary
WAVs `gaussian_audio.wav`/`model_audio.wav`, `listening_guide_note`
pointing to `bayes/LISTENING_GUIDE.md`, matching the `images` entry's
precedent for apps with a dedicated listening guide). Header/intro
app-count text updated "Sixteen"/"sixteen" -> "Seventeen"/"seventeen"
(this file's own `$appOrder` count, which still does not include
`hydrogen` — that remains a separate, still-open gap, item 20 above,
not touched by this fix) and the summary footer's pass-count comment
updated to "19 passes total, 18 unique apps" (matching `demo.wl`'s
actual current totals).

Verified, not assumed: ran the full `demo.wl` (19/19 passes, 18 unique
apps, 275.1s total) and then `demo_html.wl` (17/17 sections "OK — all
outputs present", zero `[WARNING]` lines, generated `demo/demo.html`
with `bayes` correctly numbered "6." in both the nav list and its own
section, all four of its audio/GIF references resolving to real files).

**Note:** Items 21 (docs/APPS.md) and 22 (root README.md) for bayes/
remain open above — this item covered only the demo integration.

### Items 1–2 resolved: demo/demo.html labels and "musical" framing

**Fixed:** Item 1 (per-app `primary_wav_label` fields replacing the generic
"Full narrative (recommended)" label on every app) and item 2 (replacing
"musical sonification" framing with precise, non-aesthetic language in
`demo_html.wl`'s header, intro section, and asteroids description) were
both already implemented by the time this v1.3.0 consolidation pass began
— confirmed by inspection of the shipped `demo_html.wl` (17
`primary_wav_label` entries, one per app; zero remaining "musical"
occurrences in the header/intro/asteroids text) rather than assumed. This
entry closes out the tracking for both, since neither had been formally
marked resolved despite being done.

### Item 3 resolved: demo_html.wl — images/ section

**Fixed:** Already implemented — the `images` entry's description mentions
the spectral colour-to-pitch mapping ("violet is the lowest pitch, red is
the highest") and the `scan_horizontal` pedagogical mode, a
`listening_guide_note` links to `images/LISTENING_GUIDE.md`, and the audio
label reads "Listen — Hilbert curve brightness scan (log scale)" exactly
as specified. Confirmed by inspection, not assumed.

### Item 4 resolved (kept as-is): demo.wl — scan_horizontal as a second images preset

**Decision:** `demo.wl` continues to run `images/` in `brightness` mode
only, per this item's own documented alternative. `scan_horizontal` remains
available via CLI and is covered by the recommended listening sequence in
`images/LISTENING_GUIDE.md`. Adding a second demo run would add runtime
without a commensurate benefit for the demo context specifically (as
opposed to the dedicated listening guide, where the pedagogical comparison
belongs).

### Items 6–7 resolved: dynamical/ demo_html.wl entry and full consolidation

**Fixed:** Already implemented — `demo_html.wl`'s `appMeta` has a complete
`dynamical` entry (title, description, listening guide, `sweep_audio.wav`
primary WAV, `sweep.gif`, CLI) positioned immediately after `lorenz` in
`$appOrder`; `docs/APPS.md` has a full `dynamical` entry with all config
keys and named presets; root `README.md` includes `dynamical` in the
repository layout, Quick Start, Projects section, and afplay examples.
Confirmed by inspection of all four locations, not assumed.

### Item 5 resolved: cellular/ note-holding enhancement

**Fixed:** `cellular/src/sonify.wl` now uses run-length articulation with relative threshold (default 15% — corrected here from this document's earlier "3%," which did not match the actual shipped `cellular/config.json` value). Stable periods produce sustained tones; population changes produce new notes. Both Game of Life and Rule 110 modes updated. EventLayer accent tones preserved. CSV gains `articulated` and `run_length` columns. Config keys added: `articulation_mode`, `articulation_threshold`, `articulation_threshold_abs`, `base_note_duration`.

**Note:** Implemented after the v1.2.0 tag; included in the v1.3.0 release notes and consolidation pass.

### Speech/audio mechanism consistency (v1.3.0, Part A)

**Fixed:** `signal/src/sonify.wl`'s `SpeakToBuffer` was the last app-audio
speech generator calling platform-native TTS (`say`/`espeak-ng`/PowerShell)
directly with no `SpeechSynthesize[]` attempt. It now follows the same
three-tier pattern already used by `images/`, `thermo/`, `montecarlo/`,
`dynamical/`, and `magnetic/`: `SpeechSynthesize[]` first, platform-native
TTS as fallback (old code preserved verbatim as `SpeakToBufferPlatform`),
silence if both fail. Also replaced an old upsample hack that only handled
an exact 2x sample-rate ratio with the general `ResampleLinear` used
elsewhere. Audited `pendulum/`, `lorenz/`, `asteroids/`, `cellular/`,
`quantum/`, `primes/`, and `relativity/`: none of them generate
audio-embedded speech at all (STEMSay console-only), so nothing to migrate
there. `stem-core/src/accessibility.wl`'s `STEMSay` was not touched.

### Item 8 resolved: docs/APPS.md — thermo/ entry

**Fixed:** Added a complete `## thermo` entry (four modes, all
`simulation.thermo.*` config keys, mode-prefixed output files, correctness
checks, paradigm note), sourced from `thermo/config.json` and
`thermo/src/model.wl`.

### Item 9 resolved: Root README.md — thermo/ entry

**Fixed:** Repository layout diagram, Quick Start CLI examples (all four
modes), a full Projects subsection, and afplay examples
(`distribution_audio.wav`, `cooling_audio.wav`) all added.

### Item 11 resolved: cellular/ note-holding — docs/APPS.md

**Fixed:** Added the four new `simulation.cellular.*` config keys
(`articulation_mode`, `articulation_threshold`, `articulation_threshold_abs`,
`base_note_duration`) to the `cellular/` entry in `docs/APPS.md`, sourced
from the actual `cellular/config.json` (the real default for
`articulation_threshold` is `0.15`, not the `0.03` this document previously
stated — see the correction on item 5, above). Also added the two output
files (`life_rpentomino_data.csv`, `rule110_data.csv`) the note-holding
enhancement produces, which were missing from the `docs/APPS.md` output
table entirely.

### Item 12 resolved: docs/APPS.md — montecarlo/ entry

**Fixed:** Added a complete `## montecarlo` entry (three modes, all
`simulation.montecarlo.*`/`sonification.montecarlo.*` config keys,
mode-prefixed output files, correctness checks, dual-paradigm note),
sourced from `montecarlo/config.json` and `montecarlo/src/model.wl`.

### Item 13 resolved: Root README.md — montecarlo/ entry

**Fixed:** Repository layout diagram, Quick Start CLI examples (all three
modes), a full Projects subsection (Ising model, Metropolis algorithm,
Onsager T_c, universality), and afplay examples (`sweep_audio.wav`,
`critical_audio.wav`) all added.

### Item 15 resolved: docs/APPS.md — magnetic/ entry

**Fixed:** Added a complete `## magnetic` entry (four modes, all
`simulation.magnetic.*` config keys, mode-prefixed output files,
correctness checks), sourced from `magnetic/config.json` and
`magnetic/src/model.wl`.

### Item 16 resolved: Root README.md — magnetic/ entry

**Fixed:** Repository layout diagram, Quick Start CLI examples (all four
modes), a full Projects subsection (Lorentz force, cyclotron frequency,
Van Allen belts, multi-particle chord), and afplay examples
(`mirror_audio.wav`, `cyclotron_audio.wav`) all added.

**Also fixed while updating root README.md/AGENTS.md (not separately
numbered above):** both documents' app counts were stale at "thirteen"/"13"/
"12" in various places; the actual count is **16** apps (confirmed by
listing app directories and cross-checked against `demo.wl`'s "16 unique
apps" run report), not the 17 this consolidation pass's brief assumed —
corrected throughout rather than propagated. Root `AGENTS.md` was also
missing `dynamical/` entirely from its per-project AGENTS list, repo
structure diagram, and "How to run"/"Tests" sections (a pre-existing gap
predating this pass, not one of the numbered items) — closed at the same
time since leaving a released app out of "the listing" while updating "the
listing" would be a strange result.

### Items 10, 14, 17 resolved: demo.wl and demo_html.wl — thermo/, montecarlo/, magnetic/

**Fixed:** The demo.wl side of all three items was already done in earlier
sessions (thermo, montecarlo, and magnetic were already present in
`$demoApps`, in that order, positioned after `quantum` and before `primes`
— confirmed by running each app's `--config-dump` cleanly and by a full
`demo.wl` run reporting 17/17 passes with 16 unique apps). The remaining
work — `demo_html.wl` — is now done: added `appMeta` entries for all
three apps and inserted them into `$appOrder` after `quantum`, before
`lorenz` (not "before primes" as this item's own text stated — the page's
listening order already has `primes` earlier, at position 5, ahead of
`quantum` at position 6; `demo.wl`'s *run* order and `demo_html.wl`'s
*page* order have never been identical, and the fix follows the page's
own established order rather than the run order). Also updated the
header/footer version strings (v1.2.0 → v1.3.0), the "thirteen" app-count
text (→ "sixteen"), and the "14 passes total" comment (→ "17 passes
total"). Ran `demo_html.wl`: all 16 apps report "OK — all outputs
present" with zero `[WARNING]` lines; the generated `demo/demo.html` has
16 correctly numbered sections (1–16) in the right order, verified by
grep and by rendering screenshots of the three new sections in a browser.

### v1.3.0 release notes and archival

**Fixed:** `RELEASE_NOTES_v1.3.0.md` written (thermo/, montecarlo/,
magnetic/ sections; speech-consistency and cellular note-holding
infrastructure sections; updated Getting Started with the montecarlo
quench crown jewel). `RELEASE_NOTES_v1.2.0.md` moved to
`docs/archive/RELEASE_NOTES_v1.2.0.md`, matching the v1.0.0/v1.1.0
archival pattern. Root README.md's version badge already pointed to
`RELEASE_NOTES_v1.3.0.md` from Part B, now valid since the file exists.

---

**v1.4.0 consolidation complete. v1.5.0 has since shipped (eleven new
apps, plus a full correctness audit that found and fixed five real
bugs) — see `RELEASE_NOTES_v1.5.0.md` for the full writeup. That
release did not go through this document's per-pass tracking workflow,
so no `v1.5.0 consolidation` entries appear above; nothing was left
open here that needed one. Project enters strategic pause phase again.
Next development phase: v1.6.0 (date TBD).**

*Last updated: 2026-08-12*
