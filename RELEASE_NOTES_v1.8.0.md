# stem — Release Notes (v1.8.0)

v1.8.0 adds no app. It makes the 33 apps agree with each other on three
things a listener notices without being told: how loud a WAV is, whether
the same run gives the same file twice, and what the short clicks on top
of a trajectory mean and when they sound. The look-ahead peak limiter now
runs wherever it costs nothing and is off, with the reason printed,
wherever it would flatten the physics. Every app with random draws takes
one seed, `simulation.seed`, so the same seed gives byte-identical WAV,
GIF, CSV and now PNG files. And stem-core's event markers are noise clicks
placed where the event happens in the sound, so markers that were never
heard (728 of henon's 732, for one) are heard now.

As in v1.7.0, every number in these notes comes from a verification file
in the repository and names it; docs/RELEASE_NOTES_v1.8.0_EVIDENCE.md
lists which file backs which section.

One change breaks old command lines and configs: seven per-app seed keys
are gone (see "One seed for every app").

---

## Loudness

**The limiter where it costs nothing.** The look-ahead peak limiter
(`audio.limiter`: ceiling −1 dBFS, 5 ms attack, 50 ms release) was on for
lorenz only. Each candidate was measured on its default run against one
rule: it stays on if it takes at most 3 dB off any peak and changes the
contrast between the loudest and the quietest second by at most 1 dB
(docs/VERIFICATION_loudness_limiter_rollout.md). Three modes pass and
have it on:

- `images` hsb: from −18.00 to −17.01 LUFS. The 1.84 dB of reduction
  falls in the spoken intro; the sonified part is untouched.
- `lagrange` l4: no reduction; its loudness loop brings the file from
  −16.93 to −17.00 LUFS.
- `waves` ripple: no effect on this signal (−17.00 LUFS both ways).

**Off, with the reason printed.** Three modes keep their peaks, because
the peaks are the physics, and say so in one console sentence and a
README "Loudness" section:

- `relativity` chirp: `chirp.wav` measures −24.16 LUFS; the limiter would
  take 8.78 dB off the merger, the loudest part of the inspiral
  (`stellar.wav`: −24.57 LUFS, 9.02 dB)
  (docs/VERIFICATION_loudness_limiter_rollout.md, section 1).
- `montecarlo` sweep: over 20 seeded runs the limiter would take up to
  3.15 dB, more than 3 dB in 2 of them, off the 440 Hz and 660 Hz
  accents near the critical temperature (section 2). With its default seed the sweep now reaches
  −17.01 LUFS without it (docs/VERIFICATION_determinism.md).
- `lorenz`: the limiter, on since v1.6.0, is now off. On the default run
  it took 10.11 dB off the fast swings at the top of the pitch range and
  narrowed the contrast by 6.68 dB; six of the seven presets fail the rule
  (docs/VERIFICATION_polish_task4.md, section 5). The default run measures
  −21.92 LUFS. `--audio.limiter.enabled=true` turns it back on.

**The gain step corrected.** Integrated loudness (BS.1770) is not linear
in gain: the gate at −70 LUFS lets quiet blocks in or out as the level
changes. `NormalizeToLoudness` now measures again after its gain step and
corrects, up to three times, until the file is within 0.01 LU of the
target. `lagrange` l4 with the limiter off goes from −16.927 to −17.000
LUFS; a file already within 0.01 LU after the first step is byte-identical
to before (docs/VERIFICATION_polish_task4.md, section 4).

**The loudness line says what happened.** When the peak ceiling stops the
gain short, the console line now reads "the WAV was aimed at -17 LUFS and
measures -21.92 LUFS" instead of "was normalised to -17 LUFS"
(docs/VERIFICATION_release_v1.8.0.md, section 2).

---

## One seed for every app

**`simulation.seed`.** The 21 apps whose output depends on random draws
take one key, `simulation.seed` (`--simulation.seed=<n>`), print
"Random seed: n" right after their heading, and seed once at the start of
the run. The default is 1, or the seed the app already used (asteroids,
bayes, clt, montecarlo and scattering 42; qubit and brownian 7; bell 11;
cosmology 271828), so their documented results do not move. `0` draws a
seed, prints it and says how to repeat the run. Two runs with the same
seed gave byte-identical files: 106 of 106 WAV, GIF and CSV files
(docs/VERIFICATION_determinism.md).

**Breaking: seven keys removed.** These keys are no longer read; a config
file or command line that sets them now gets the app's default seed. Use
`simulation.seed` instead:

- `simulation.montecarlo.random_seed`
- `simulation.bayes.random_seed`
- `simulation.clt.random_seed`
- `simulation.scattering.random_seed`
- `simulation.qubit.seed`
- `simulation.bell.seed`
- `simulation.brownian.seed`

**Library code no longer resets the run's stream.** Functions that repeat
the same draws in several places (clt's samples, scattering's two
channels, bayes's data, and others) draw inside their own `BlockRandom`,
and so do the sanity checks with fixed test points. Before, each of them
reset the global stream partway through the run.

**The speech tier took a draw.** The platform speech tier (`say`,
`espeak-ng`, PowerShell) took one random number from the app's stream to
name its temporary file, so a run's sound depended on which speech tier
spoke. It now uses its own stream; `stem-core/tests/test_speech.wl`
asserts that it takes none (docs/VERIFICATION_determinism.md).

**Why montecarlo's loudness wandered.** The montecarlo sweep was not
seeded, so it continued from wherever the previous app had left the
random stream. Its smoke-test loudness therefore depended on the run
order: −19.66 LUFS on Linux and Windows, −19.47 on the Mac on
8 December, −17.39 and −18.10 in two runs while the limiter was measured
(docs/VERIFICATION_loudness_limiter_rollout.md, "Corrections"). With its
default seed, 42, it measures −17.01 LUFS in every run, byte-identical
whichever app ran before it (docs/VERIFICATION_determinism.md, "montecarlo
sweep with the default seed").

---

## Markers

**Noise clicks.** stem-core's `EventLayer` marked an apex with an 880 Hz
sine burst and a zero crossing with 440 Hz. Those are data pitches:
`quantum`'s apex marker sounded in unison with its own 880 Hz carrier, and
`dynamical`, `henon` and `oscillator` use 880 and 440 Hz for a
bifurcation, the onset of chaos or the end of a transient (backlog #47). The markers are now 40 ms
band-limited noise clicks: apex 2.8–5.6 kHz, crossing 0.7–1.4 kHz,
approach 1.4–2.8 kHz. Every data tone in the project is a sine, so a
click cannot be mistaken for data. The noise comes from a fixed stream of
its own, so outputs stay byte-identical per seed
(docs/VERIFICATION_polish_markers.md, section 1).

**The pile-up at the end.** An event later than the end of the audio was
moved onto the last sample. With sine bursts that sample was sin 0 = 0,
so nothing was heard. The first noise version stacked those bursts into
one full-scale spike, and the peak ceiling pulled the whole file down
(henon −39.49 LUFS, brownian −23.40, before it was released). Such events
were then skipped (docs/VERIFICATION_polish_markers.md, section 1), and
the timing fix below now places them inside the audio.

**Event timing.** `EventLayer` placed an event at its time divided by the
audio's length, while the pitch and volume layers stretch the
trajectory's own time span over the audio. Where the span is not in
seconds of audio, the markers came at the wrong moment, and most fell
after the end and were never heard (docs/VERIFICATION_event_timing.md):

| App (mode) | Span → audio | Events | Never heard in v1.7.1 |
|---|---|---|---|
| henon (attractor) | 0–2000 iterations → 10 s | 732 | 728 |
| brownian (walk) | 0–20 s → 10 s | 159 | 151 |
| lagrange (l4) | 0–37.70 → 18.85 s | 8 | 5 |
| qubit (gates) | 0–150 → 10 s | 4 | 4 (no gate marker at all) |

Events are now placed the way the other layers place the trajectory. A
click that would run past the end ends on the last sample, so an event at
the very end is heard whole.

**Caps on henon and brownian.** Marking all 732 of henon's apexes in 10 s
would be a rattle. `sonification.events.max_events` caps the marks (`0`,
no cap, is the default), and with a cap the marks are spread over the
whole sonified part: one window per mark, the strongest event in each, at
least `sonification.events.min_spacing_seconds` (0.25 s) apart. henon
sets 24 and brownian 12, chosen by listening. henon marks 24 of 732,
0.25 to 0.65 s apart over the whole 10 s; brownian marks 11 of 159,
because no twelfth event fits 0.25 s from the others. Brownian's first
6 s have one mark, at 0.94 s: its walk stays near the origin there, so
few apexes are detected. Every other app marks every event it detects, and
the console prints "Events: n detected, m marked."
(docs/VERIFICATION_event_timing.md, "Revision: spread marks, per-app
caps").

---

## Fixes

**`waves` GIFs at their intended size.** The ripple GIF was 60 × 60
pixels on every platform: an `ImageSize` on an image is only a display
hint, so the raster was exported at its own size. ripple.gif is now
280 × 280 and interference.gif 480 × 240 (was 80 × 40), scaled up by
whole factors so the pixels stay sharp (docs/VERIFICATION_polish_markers.md,
section 3).

**`asteroids`' closest-approach tone.** `asteroids/config.json` has had
`closest_approach_tone: true`, but `EventLayer` had no approach detector,
so the tone never sounded. It now detects local minima of the distance in
the closer half of its range; asteroids uses the miss distance, so the
closest asteroid, the last one, gets the click
(docs/VERIFICATION_polish_task4.md, section 1). It falls at the end of
the span and fills the last 40 ms: −24.05 dBFS there, against −45.11 dBFS
with the tone off (docs/VERIFICATION_event_timing.md, "Change").

**`scattering`'s periapsis click.** The scatter mode asks for an apex
click at closest approach, but its column was `Log[1/r]`, negative
everywhere, so the detector found nothing. It is now `Log[rMax/r]`, which
peaks at periapsis without changing the pitch; the click sounds at 9.98 s
of the 20 s sonification (docs/VERIFICATION_polish_task4.md, section 2).
The volume there is still near silence (backlog #50, open).

**Byte-stable PNGs.** Wolfram writes the time of writing into every PNG,
so two runs never gave the same file. `ExportPNG` now drops those two
chunks and keeps every other one, pixels included: cosmology's
`cmb_sky.png` is byte-identical across two runs, and its pixels equal
those of the old file (docs/VERIFICATION_polish_task4.md, section 3).

---

## WAVs that changed since v1.7.1

Every app's default mode was run at v1.7.1 and at v1.8.0, in the smoke
test's order, and the WAVs compared byte for byte
(docs/VERIFICATION_release_v1.8.0.md, section 4). Twenty apps give the
same files as in v1.7.1. In thirteen the sound changed on purpose, so a
smoke report compared with an earlier one shows these differences and
they are not regressions. v1.7.1 run twice gave identical files for all
thirteen, so none of the differences is chance. Loudness and peak are
v1.7.1 → v1.8.0:

- **lorenz:** the limiter is off: −17.02 → −21.92 LUFS, peak −1.00 →
  −0.26 dBFS; noise clicks.
- **montecarlo** (sweep): seeded with 42: −19.47 → −17.01 LUFS. The v1.7.1
  value depended on the app run before it.
- **lagrange** (l4): the limiter's loudness loop, −16.93 → −17.00 LUFS;
  noise clicks; the 5 markers that fell after the end now sound.
- **henon** (attractor) and **brownian** (walk): noise clicks, placed in
  time and capped. henon goes from 4 audible clicks to 24 (peak −1.62 →
  −1.76 dBFS), brownian from 8 to 11.
- **qubit** (gates): its 4 gate markers sound; in v1.7.1 there were none.
- **asteroids:** the closest-approach click in the last 40 ms. Its smoke
  figures also depend on the week's live data.
- **scattering** (scatter): the periapsis click.
- **pendulum**, **primes** and **quantum** (qho): noise clicks instead of
  sine bursts. The loudness stays at −17 LUFS and the peaks rise: −4.52 →
  −3.71, −1.13 → −0.71 and −11.09 → −10.56 dBFS.
- **signal** (chord): the added noise is drawn from `simulation.seed`, so
  it is another draw at the same level. `chord_clean.wav`, which has no
  noise, is identical.
- **waves** (ripple): the roughness noise is drawn from the seed, and the
  limiter path normalises it (0 dB of reduction); peak −9.01 → −9.06 dBFS.
  Its GIF is 280 × 280 px instead of 60 × 60.

Every app that uses the motion layer (all of the above except signal)
also draws its roughness noise from the run's seed now, not from
wherever the stream stood. Modes other than the defaults change for the
same reasons. Examples: images hsb (the limiter), hydrogen transitions,
thermo ensemble and cellular's random patterns (now seeded),
waves interference (its GIF is 480 × 240 px), and lorenz's presets.

---

## Checked for this release

On a Mac (macOS 26.7.3, Apple silicon, Wolfram 15.0.1), on 16 December
2026 (docs/VERIFICATION_release_v1.8.0.md):

- All 39 test files exit 0: 1171 tests passed, 0 failed.
- The full smoke test (`tools/smoke_test.sh`): 33 of 33 apps wrote a WAV,
  every GIF export succeeded, no Wolfram message, and demo.wl inside it
  passed 35 of 35 runs (docs/smoke_test_MacOSX-ARM64_2026-12-16_1637.txt).
  An earlier full run the same afternoon ended in a segmentation fault as
  demo.wl started, after all 33 apps had passed, while a second kernel
  was running a comparison. The run that is filed ran alone.
- demo.wl on its own: 35 of 35 runs in 658.8 s. demo_html.wl builds the
  page with all 33 apps.

## Supported platforms

- **macOS 26 on Apple silicon**, Wolfram Engine 15.0.1: verified at
  v1.8.0 with a full smoke test, 33 of 33 apps and demo.wl 35 of 35, no
  Wolfram message (docs/smoke_test_MacOSX-ARM64_2026-12-16_1637.txt).
- **Windows 11** (x86-64 Wolfram Engine 15.0.0) and **Ubuntu 26.04 LTS
  x86-64** (Wolfram Engine 15.0.0): verified at v1.7.0, each with a full
  smoke test, 33 of 33 apps and demo.wl 35 of 35
  (docs/archive/RELEASE_NOTES_v1.7.0.md, "Supported platforms"). They were
  not run again for v1.8.0.

No platform code changed since v1.7.0. `stem-core/src/platform.wl`,
`stem-core/src/runapp.wl`, each system's speech commands,
`tools/smoke_test.wl`, `.sh` and `.ps1`, `demo.wl` and `demo_html.wl`
are as they were. What changed is platform-neutral Wolfram Language:

- stem-core: `sonification.wl` (event markers), `src/synth.wl` (loudness
  passes), `src/export.wl` (PNG timestamps), `config.wl`
  (`simulation.seed`) and `src/accessibility.wl` (loudness sentences);
- one line of `src/speech.wl`: the temporary file's name no longer takes
  a draw from the app's stream;
- the apps' code and `config.json` files.

The list is in docs/VERIFICATION_release_v1.8.0.md, section 6.
