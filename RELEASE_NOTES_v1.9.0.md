# stem — Release Notes (v1.9.0)

v1.9.0 adds the 34th app and three modes to an existing one. `trajectory`
is the first app whose data comes from a file instead of a model: a CSV
or an Abaqus XY report of a point moving in up to three directions.
`lorenz` gains the three chaos modes that `dynamical` and `oscillator`
already have, `divergence`, `lyapunov` and `maxima`, in the same sound
language, with ten checks against Lorenz (1963) and Strogatz, chapter 9.
Four smaller fixes close the items left open at v1.8.0.

As in v1.8.0, every number in these notes comes from a verification file
in the repository and names it; docs/RELEASE_NOTES_v1.9.0_EVIDENCE.md
lists which file backs which section.

Two changes break old command lines: `henon/main.wl` writes its files
under new names, and `lorenz/experiment.wl` is gone (see "Fixes" and
"The Lorenz chaos modes").

---

## The trajectory app

```sh
wolframscript -file trajectory/main.wl                                   # voices, built-in test signal
wolframscript -file trajectory/main.wl -- --simulation.mode=point
wolframscript -file trajectory/main.wl -- --simulation.trajectory.file=run.rpt '--simulation.trajectory.columns=["X","U1","U2","U3"]'
```

**File formats.** A CSV with a header, or an Abaqus XY report (`.rpt`).
`simulation.trajectory.columns` names the time column first, then one to
three value columns, by header name or by position counted from 1. Time
steps need not be uniform, and a report may hold several blocks, which
are merged on time: a report of three blocks of 1944, 1902 and 1922 rows
on three different time columns gave 5748 samples
(trajectory/VERIFICATION_trajectory.md, "File inputs"). Without a file
the app plays a built-in test signal, three damped oscillations of
3301 rows over 33 s that resemble an earthquake response; its closed
form agrees with `NDSolve` to 2.1e-11 ("Test signal").

**Two modes.**

- `voices` (default): one tone per direction, left, centre and right,
  resting on 220, 330 and 440 Hz. Pitch follows displacement; the largest
  displacement in the file moves a tone by one octave. On the test
  signal the WAV is 64.52 s (20.67 s of spoken intro, 33 s of tones,
  10.05 s of outro) at −17 LUFS ("voices mode, test signal").
- `point`: one tone that is the point. Direction 1 is left and right,
  direction 2 the pitch around 330 Hz, direction 3 the loudness; a click
  marks each extreme above half a direction's largest displacement, 18
  on the test signal ("point mode, test signal").

A spoken introduction says the file, the directions, the duration, the
units and the largest displacement; the outro says the dominant period
and the decay.

**German narration.** `--simulation.speech.language=de` gives German
sentences, spoken on macOS by the `say` voice Anna, chosen by name. On
Windows and Linux the narration is English, with one console sentence
saying so; that path is tested through its function and has not been run
on those systems ("German narration (macOS)", "Not run"). The mechanism
is kept to this app.

**Six checks.** On the test signal all six pass in both modes; on a file
of your own, checks 1 to 4 are reported as `[INFO]`, because there is no
reference, and 5 and 6 are judged ("Checks on the test signal", "File
inputs"):

1. Largest displacement and its time, per direction: within 3.74e-8
   (relative) and 2.97e-6 s of the closed form.
2. Dominant period from zero crossings: 3.50438 s, 0.125 % from 3.5 s.
3. Damping ratio from the logarithmic decrement: 0.05, within 1.36e-8.
4. Lag between directions: 0.87418 s and 1.74929 s against 0.875 s and
   1.75 s.
5. Resampling: the 3301 samples are reproduced at their own times to 0.
6. A round trip through the Abaqus report format at 12 significant
   digits: largest difference 0.

The app draws no random numbers that reach its output, so it has no
`simulation.seed`; two default runs gave the same WAV, GIF and CSV
("Repeatability"). Its tests: 131 passed ("Tests").

---

## The Lorenz chaos modes

```sh
wolframscript -file lorenz/main.wl -- --simulation.mode=divergence   # presets classic, close, stable
wolframscript -file lorenz/main.wl -- --simulation.mode=lyapunov     # presets sweep, talk
wolframscript -file lorenz/main.wl -- --simulation.mode=maxima
```

All three use σ = 10, b = 8/3 and start from (1, 1, 1), speak an intro
and an outro, and sound like the modes of the same names in `dynamical`
and `oscillator`. lorenz and rossler modes are unchanged: their WAV, GIF
and CSV are byte-identical to before
(lorenz/VERIFICATION_chaos_modes.md, "Regression").

**`divergence`.** Two solutions δ apart in z, one per channel, and in
the centre a tone for the logarithm of their distance, 220 Hz at δ and
880 Hz at 20. One solution first runs for 20 time units, so that the
pair starts on the attractor. With that transient the slope heard in
`classic` (ρ = 28, δ = 1e-6) is 0.8959 per time unit, 0.0097 below the
largest Lyapunov exponent 0.9056; started at (1, 1, 1), off the
attractor, it was 0.5408 (lorenz/VERIFICATION_chaos_modes_2.md,
section 1). In `stable` (ρ = 20) the distance falls from 1e-6 to 1.97e-9.

**`lyapunov`.** The three exponents over ρ by Benettin's method; a
steady 220 Hz tone is λ = 0 and the gliding tone is λ1, an octave per
unit. The sweep says "fixed point exchange" at ρ = 1, "chaos" at the
first grid step where λ1 exceeds 0.01, and "fixed points lose stability"
at the Hopf value ρ_H = 24.74 (lorenz/VERIFICATION_chaos_modes_2.md,
section 2).

**`maxima`.** The Lorenz map: the 666 successive maxima of z over 500
time units at ρ = 28, one note each, with a click when a note falls on
the other side of the cusp from the one before
(lorenz/VERIFICATION_chaos_modes.md, "Maxima").

**Ten checks.** References: Lorenz 1963; Strogatz, *Nonlinear Dynamics
and Chaos*, chapter 9 (lorenz/AGENTS.md, "Chaos modes"). A failed check
prints `[FAIL]` and the run exits with code 1. Measured values from
lorenz/VERIFICATION_chaos_modes.md, and for check 2 from
lorenz/VERIFICATION_chaos_modes_2.md, section 1:

| # | Mode | Check | Reference | Measured |
|---|---|---|---|---|
| 1 | divergence | growth rate of ln(distance), mean over 20 pairs on the attractor | 0.90 ± 0.1 (λ1 = 0.9056) | 0.8747 |
| 2 | divergence | at ρ = 20 the distance decays | below its start | 1e-6 → 1.97e-9, slope −0.1551 |
| 3 | lyapunov | λ1 + λ2 + λ3 at every ρ | −(σ + 1 + b) = −13.6667, within 1e-3 | at most 6.4e-6 off |
| 4 | lyapunov | ρ < 1: the three exponents | the origin's eigenvalues, within 1e-3 | at most 8.42e-7 off |
| 5 | lyapunov | λ1 and λ2 at ρ = 28, over 10000 time units | 0.9056 ± 0.01 and 0 ± 0.01 | 0.9046, 0.0000 |
| 6 | lyapunov | λ1 ≤ 0 at the stable fixed points, 1 < ρ < 24.06; λ1 > 0 at 28 | the sign | at most −0.0210; 0.9116 |
| 7 | maxima | maxima of z per time unit | 1.3 ± 10 % | 1.332 |
| 8 | maxima | spread about the curve, every bin away from the cusp | below 0.5 (a one-dimensional map) | at most 0.0513 |
| 9 | maxima | \|slope\| > 1 | in at least 95 % of the bins | 48 of 48 |
| 10 | maxima | the cusp | z_n = 38.5 ± 1.0 | 38.552 |

Three checks differ from their one-line description, each for a measured
reason (lorenz/VERIFICATION_chaos_modes.md, "Four places where the
result differs from the task text"): check 1 averages 20 pairs because
single pairs scatter with a standard deviation of 0.088; check 6 is the
finding below; check 8 measures the spread about the curve and leaves
out the cusp's own bin (0.5113).

**Transient chaos below 24.06.** For 1 < ρ < 24.06 the two fixed points
are the only attractors, so λ1 should be negative there. In the sweep,
started from (1, 1, 1), λ1 is positive from ρ = 23.8: 0.7559, 0.7398 and
0.7895 at 23.8, 23.9 and 24.0. The trajectory does settle, but late: at
ρ = 23.8 it last changes wing at t = 6873, and at 23.9, 24.0 and 24.05
it is still changing wing at t = 20000, while the sweep measures 1100
time units per ρ. Up to ρ = 23.7 it settles within t = 0.6. So those
grid points are measured in transient chaos. For them check 6 judges a
second run started 0.01 above the fixed point C+, which gives −0.0286 to
−0.0210 (lorenz/VERIFICATION_chaos_modes.md, item 2 and "Lyapunov").
The sweep is left as measured: the tone jumps at 23.8, the word "chaos"
is spoken there, 0.15 s after its marker, and the outro says "the
largest exponent first rose above zero at rho 23.8, against the Hopf
value 24.74" (lorenz/VERIFICATION_chaos_modes_2.md, section 2 and
decision 5).

**The Benettin frame (stem-core).** `STEMLyapunovSpectrum` takes an
option `"Frame"`, a set of tangent vectors to start from, and returns
the frame it ends with. From the identity frame the exponents at the
Lorenz origin were wrong, 0.012 off at ρ = 0.9 over 1000 time units and
0.20 off at ρ = 0, although their sum was right to 5e-7: the z axis and
the x-y plane are invariant there, so the second vector stays in the
plane until rounding moves it. lorenz now runs the transient with the
tangent vectors and starts the average from that frame; at ρ = 0.9 the
exponents are then 8.42e-7 off. The default is unchanged, and
oscillator's 108 tests pass (lorenz/VERIFICATION_chaos_modes.md,
"stem-core change").

**One experiments file.** `lorenz/experiment.wl`, which ran one preset
chosen by editing a line, is merged into `lorenz/experiments.wl`: the six
presets of lorenz mode and the six chaos runs, 12 runs in one kernel.
Run once for this release: 12 of 12 runs finished as expected, in 810 s
(docs/VERIFICATION_release_v1.9.0.md, section 1). A
single preset is run with
`lorenz/main.wl -- --simulation.lorenz.preset=<name>`, as before.

---

## Fixes

**`henon` file names (backlog #48). Breaking.** `henon/main.wl` wrote
`henon_<mode>.wav`, `.gif`, `.png` and `.csv`, while its experiments
file and the other chaos apps write `<mode>_audio.wav`, `<mode>.gif`,
`<mode>.png` and `<mode>_data.csv`. main.wl now uses that form; 11 files
are renamed, e.g. `henon_attractor.wav` to `attractor_audio.wav`. The
contents are the same: 9 of the 11 were compared byte for byte with the
old-named files and are identical; the other two are PNGs whose
old-named copies predate v1.8.0's timestamp change. `demo.wl
--check-only` and `demo_html.wl` still accept a `demo/` folder with the
old names (docs/VERIFICATION_open_items_dec.md, section 1).

**`scattering` scatter: loudness from the force (backlog #50).** The
intro promised rising volume towards the nucleus, but the volume
followed the speed, and a repelled particle is slowest at closest
approach. The loudness now follows the repelling force 1/r², over the
mode's 21 dB range, so closest approach is the loudest moment: the
100 ms just before the click go from −85.7 to −14.2 dBFS, and the first
quarter second of the path from −15.3 to −35.1 dBFS. Pitch and stereo
position are identical to before, sample for sample. The intro says
"the loudness follows the repelling force" and calls the marker a
click; it is 23.80 s instead of 20.55 s, so the WAV is 43.80 s
(docs/VERIFICATION_open_items_dec.md, section 2).

**The demo's scatter recording.** `demo.wl` ran scattering in
`discovery` mode only, so the scatter recording on the demo page was a
file left over from 7 October (docs/VERIFICATION_open_items_dec.md,
section 6). demo.wl now runs scattering twice, `discovery` and
`scatter`: 37 runs for 34 apps
(docs/VERIFICATION_release_v1.9.0.md, section 2).

**A full smoke run should be the only kernel (backlog #51).** On
16 December two full runs ended with a segmentation fault while a second
Wolfram kernel was running, and none has without one
(docs/VERIFICATION_release_v1.8.0.md, section 7). `tools/README.md` and
the headers of `tools/smoke_test.sh` and `.ps1` now say so. The crash was
not reproduced and its cause is not known
(docs/VERIFICATION_open_items_dec.md, section 3).

**UTF-8 titles in presentation videos.** On macOS wolframscript passes a
command-line argument byte by byte, so a title with "ρ" or "10⁻⁶"
arrived as its UTF-8 bytes and would have been drawn as such.
`tools/make_presentation_video.wl` now decodes a valid UTF-8 title and
leaves anything else alone; 3 new tests. It has not been tried on
Windows or Linux (lorenz/VERIFICATION_chaos_modes_2.md, section 4).

**The quick smoke test includes a chaos mode.** `tools/smoke_test.wl
-- --quick` runs nine apps instead of eight: lorenz is added, in its
`maxima` mode. The full run covers lorenz's default mode as before
(docs/VERIFICATION_release_v1.9.0.md, section 3).

---

## WAVs that changed since v1.8.0

Every app's default mode was run at v1.8.0 and at v1.9.0, with the same
seeds, and the WAVs compared byte for byte
(docs/VERIFICATION_release_v1.9.0.md, section 5). Of the 33 apps that
v1.8.0 has, 31 give the same files under the same names, 37 WAVs in
all, lorenz's default mode among them. One changed on purpose, one is
the same sound under a new name, and one app is new:

- **scattering** (scatter): the loudness follows the force and the intro
  is reworded. 40.55 s → 43.80 s; −17.00 LUFS both; peak −7.71 → −4.56
  dBFS.
- **henon** (attractor): `henon_attractor.wav` is now
  `attractor_audio.wav`. The two files are byte-identical.
- **trajectory** (voices): new, 64.52 s at −17.00 LUFS, peak −8.30 dBFS.

A smoke report compared with a v1.8.0 one therefore differs in the
scattering line, in henon's file name and in the added trajectory line.
The other scatter presets of scattering change for the same reason as
its default; they were not run again
(docs/VERIFICATION_open_items_dec.md, section 2, "Not rerun").

---

## Checked for this release

On a Mac (macOS 26.7.3, Apple silicon, Wolfram 15.0.1), on 19 December
2026 (docs/VERIFICATION_release_v1.9.0.md):

- All 41 test files exit 0: 1408 tests passed, 0 failed. Two files are
  new since v1.8.0, `trajectory/tests/test_trajectory.wl` (131) and
  `lorenz/tests/test_chaos.wl` (91).
- The full smoke test (`tools/smoke_test.sh`), the only kernel running:
  34 of 34 apps wrote a WAV, every GIF export succeeded, no Wolfram
  message, and demo.wl inside it passed 37 of 37 runs
  (docs/smoke_test_MacOSX-ARM64_2026-12-19_1018.txt).
- demo.wl on its own: 37 of 37 runs in 718.3 s. demo_html.wl builds the
  page with all 34 apps.
- `lorenz/experiments.wl`: 12 of 12 runs in one kernel.

## Supported platforms

All three platforms are verified at v1.9.0, each with a full smoke test
(34 of 34 apps, demo.wl 37 of 37, no Wolfram message) and
`lorenz/experiments.wl` (12 of 12 runs)
(docs/VERIFICATION_release_v1.9.0.md, section 11):

- **macOS 26 on Apple silicon**, Wolfram Engine 15.0.1
  (docs/smoke_test_MacOSX-ARM64_2026-12-19_1018.txt).
- **Windows 11 on an ARM64 host, Wolfram Engine x86-64 under emulation
  (Parallels)**, Wolfram Engine 15.0.0: a median of 3.5 times the Mac's
  time per app, over the 33 apps other than asteroids
  (docs/smoke_test_Windows-x86-64_2026-12-19_2000.txt,
  docs/demo_report_Windows-x86-64_2026-12-19.md,
  docs/lorenz_experiments_Windows-x86-64_2026-12-19.txt).
- **Ubuntu 26.04 LTS x86-64**, Wolfram Engine 15.0.0: a median of 3.9
  times the Mac's time per app, over the same 33 apps
  (docs/smoke_test_Linux-x86-64_2026-12-19_1355.txt,
  docs/demo_report_Linux-x86-64_2026-12-19.md,
  docs/lorenz_experiments_Linux-x86-64_2026-12-19.txt).

lorenz, montecarlo and henon measure slightly differently on the Mac
(Wolfram 15.0.1, ARM64) than on Linux and Windows (15.0.0, x86-64),
which agree with each other, as expected for chaotic runs: lorenz
−21.92 against −21.99 LUFS, montecarlo −17.01 against −17.20 LUFS,
henon's peak −1.76 against −1.08 dBFS. Every correctness check has the
same result on all three: all ten Lorenz checks pass in every one of the
12 runs, 30 `[PASS]` lines and no `[FAIL]` on each platform. The values
the checks measure are the same on Linux and Windows and differ a little
on the Mac for checks 1, 2 and 7 to 10 (check 1: 0.8747 on the Mac,
0.8907 on the other two; 666 maxima against 663); the figures in "The
Lorenz chaos modes" above are the Mac's. The demo page's secondary
recordings (36 files) predate v1.8.0 and will be regenerated.
