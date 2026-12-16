# stem — Release Notes (v1.7.0)

v1.7.0 adds one app, `oscillator/`: the driven damped pendulum of
Taylor's *Classical Mechanics*, chapter 12, in four modes. It is the
period-doubling route to chaos that `dynamical/` plays with the logistic
map, now in a differential equation for a real physical system, and it
checks itself against Taylor's numbers on every run. Building it moved
four pieces of `dynamical/` into `stem-core`, where both apps now share
them, and taught both sweeps to name the period changes they pass.
There are now 33 apps.

As in v1.6.0, every number in these notes comes from a verification
file in the repository and names it; docs/RELEASE_NOTES_v1.7.0_EVIDENCE.md
lists which file backs which section.

---

## `oscillator/`: the driven damped pendulum

**The model.** φ'' + 2β φ' + ω0² sin φ = γ ω0² cos ωt with Taylor's
values: drive period 1 s, ω0 = 1.5 ω, β = ω0/4. The free decay rate
comes out at 2.3561952 per second against β = 2.3561945, a relative
error of 3.15e-7 (oscillator/VERIFICATION_iterate_mode.md), and the
energy balance over 100 chaotic drive cycles closes to 6.53e-10 of the
drive's work (oscillator/VERIFICATION_followup.md). Nine checks run on every
call, among them Taylor's tables, the detected periods 1, 2, 4 and 8,
sensitivity in chaos, convergence in the period-3 window, and the
`rolling` preset's 13 clockwise rotations in its first 18 cycles,
exactly Taylor's figure (oscillator/VERIFICATION_followup.md).

**`iterate` mode** runs one drive strength γ; ten presets go from
`linear` (γ = 0.2) through `period1`, `period2`, `period4` and `period8`
to `chaos`, the period-3 `window` and `rolling`. The angle is a gliding
tone and a click marks every push of the drive. After the transient,
one short note per push sounds the angle at that push, spread over one
octave from the attractor's lowest sample to its highest, so period 4
is four notes that repeat; below a spread of 0.01 rad every note has one
pitch. With the notes added, all ten presets measure −17 LUFS, with
peaks from −1.57 to −4.07 dBFS, and `--sonification.oscillator.layer=angle`
gives back the tone alone, byte-identical to the WAV before the notes
existed (oscillator/VERIFICATION_poincare_layer.md).

**`sweep` mode** raises γ step by step and plays the bifurcation
diagram: eight notes per step, markers where period 2 and chaos begin,
and the period changes spoken as it passes them. The cascade run finds
the thresholds by bisection, γ1..γ4 = 1.066376, 1.079315, 1.082084 and
1.082680, each within 7.7e-5 of Taylor's 1.0663, 1.0793, 1.0821 and
1.0827 (the check allows 2e-4). The first Feigenbaum ratio between them is 4.6729, 0.08 % from
δ = 4.6692; the second, 4.6512, is reported with its range, 4.581 to
4.723, because the thresholds' bisection brackets allow that much. The
onset of chaos is estimated at 1.082839 against Taylor's 1.0829, and
the period-6 window at 1.0845 is found
(oscillator/VERIFICATION_sweep_mode.md). Three presets: `cascade`
(157 s to run), `talk` (92 s) and `overview` (431 s), which runs
from γ = 1.03 to 1.53 and finds the period-3 window at 1.13 and the
rolling motion at 1.4, one clockwise turn per drive cycle.

**`divergence` mode** starts two pendulums 0.0001 rad (chaos) or
0.001 rad apart and plays one in each ear, with their separation as a
centre tone. In chaos the separation passes 1 rad at t = 14.936, inside
Taylor's 16 cycles, and grows at 0.7246 per drive period; in the
period-3 window it falls by 6.1 orders of magnitude from cycle 9 to
cycle 21 (oscillator/VERIFICATION_divergence_lyapunov.md).

**`lyapunov` mode** sounds the largest Lyapunov exponent λ1 over γ as a
tone against a steady 220 Hz zero, with the sweep's markers and words
at the same times, so the two modes can be played side by side. λ1 + λ2
equals −2β at every grid point to 2.9e-11 (cascade); at the bisected
thresholds |λ1| is at most 5.4e-4; and at γ = 1.105, λ1 = 0.7002 per
period against the divergence mode's growth rate of 0.7246
(oscillator/VERIFICATION_divergence_lyapunov.md). The tone's floor is
−0.5, as in `dynamical/`: the `talk` tone runs from 155.6 to 303.9 Hz
and its A-weighting correction stays within −2.7 to +3.3 dB
(oscillator/VERIFICATION_divergence_lyapunov.md, addendum).

---

## Shared with `dynamical/`, now in `stem-core`

**Narration.** The sentence-by-sentence narration cache and the narrated
WAV export existed as two copies, one in each app. They are now one
copy in `stem-core/src/narration.wl`; `dynamical/`'s four modes give
byte-identical WAVs before and after the move
(oscillator/VERIFICATION_followup.md).

**Periods, thresholds and exponents.** Period detection, threshold
bisection, the spoken period-change plan and the Lyapunov spectrum by
Benettin's method are in `stem-core/src/bifurcation.wl`, and the
Lyapunov tone and the separation voice in `stem-core/src/tones.wl`;
`dynamical/`'s lyapunov WAV is identical after the move
(oscillator/VERIFICATION_sweep_mode.md,
oscillator/VERIFICATION_divergence_lyapunov.md).

**Spoken period changes in both sweeps.** The doubling words are now
spoken at the known thresholds rather than where the grid first detects
the change: `dynamical/`'s "period two" moved from r = 2.981, 4 s
before the 660 Hz marker at r = 3, to r = 3.002. Inside the chaos only
windows of period 6 or less are named, so the words no longer queue up:
the oscillator cascade speaks 7 words instead of 15, none of them late
(oscillator/VERIFICATION_divergence_lyapunov.md).

---

## Tests that cannot pass by stopping

`wolframscript -file` exits 0 when a script stops early, so a test file
with a syntax error used to stop before its failures were counted and
still report success. All 37 test files now start with a guard
(`stem-core/tests/harness.wl`) that exits 1 unless the file reaches its
own last line; a deliberately broken copy of the oscillator tests exits
1 with the guard and 0 without it, and the guard changed no test result
(oscillator/VERIFICATION_divergence_lyapunov.md).

---

## Fixes

**`asteroids/` CSVs.** Miss distances of ten million km or more were
written in scientific notation, which prints on two lines, so the rows
did not parse: every asteroids CSV on disk was affected. The writer
now uses a number form that is always one line, AGENTS.md states that
form as the rule for every CSV, and the files on disk were written again
(docs/VERIFICATION_release_v1.7.0.md).

---

## Checked for this release

On a Mac (macOS 26.7.3, Apple silicon, Wolfram 15.0.1), on 8–9 December
2026 (docs/VERIFICATION_release_v1.7.0.md):

- All 37 test files exit 0: 1095 tests passed, 0 failed (run again on
  12 December, with four new tests of the Windows platform line).
- The full smoke test (`tools/smoke_test.sh`): 33 of 33 apps wrote a WAV,
  every GIF export succeeded, no Wolfram message, and demo.wl inside it
  passed 35 of 35 runs (docs/smoke_test_MacOSX-ARM64_2026-12-08_2327.txt).
- demo.wl on its own: 35 of 35 runs in 655.8 s; demo_html.wl builds the
  page with the oscillator section and its two recordings.
- oscillator/experiments.wl: 17 of 17 runs across the four modes, in
  17 min 12 s.
- Every CSV in the repository outside demo/ parses: 0 broken files, down
  from 25.

## Supported platforms

All three platforms passed a full smoke test at v1.7.0: 33 of 33 apps,
demo.wl 35 of 35 runs, no Wolfram message. Speeds are against the Mac
run, over the 32 apps other than `asteroids/`, whose live data differ
(docs/VERIFICATION_release_v1.7.0.md, section 10).

- **macOS 26 on Apple silicon**, Wolfram Engine 15.0.1
  (docs/smoke_test_MacOSX-ARM64_2026-12-08_2327.txt).
- **Windows 11**, x86-64 Wolfram Engine 15.0.0, two full runs
  (docs/smoke_test_Windows-x86-64_2026-12-10_2221.txt,
  docs/smoke_test_Windows-ARM64_2026-12-11_0756.txt,
  docs/demo_report_Windows-x86-64_2026-12-11.md). Tested on Windows 11 on
  ARM64 (Parallels on Apple silicon) with the engine under emulation:
  3.8 to 3.9 times the Mac's time for the apps, 3.3 to 3.4 times for
  demo.wl. A native x86-64 PC has not been tested; it runs the same
  engine build.
- **Ubuntu 26.04 LTS x86-64**, Wolfram Engine 15.0.0, one full run, after
  two at v1.6.0 (docs/smoke_test_Linux-x86-64_2026-12-11_2329.txt,
  docs/demo_report_Linux-x86-64_2026-12-12.md): 4.0 times the Mac's time
  for the apps, 4.2 times for demo.wl.

After these runs the Windows wrapper (`tools/smoke_test.ps1`) was changed
to name its report from Wolfram's `$SystemID`, and the reports'
operating-system line to name the host as well as the engine when they
differ. Neither change has been run on Windows yet
(docs/VERIFICATION_release_v1.7.0.md, section 10).
