# oscillator — the driven damped pendulum

A pendulum with friction, pushed by a periodic drive:

    phi'' + 2 beta phi' + omega0^2 sin(phi) = gamma omega0^2 cos(omega t)

Weak driving gives a steady swing in step with the drive. Stronger
driving makes the swing repeat only every 2, then 4, then 8 drive cycles
(period doubling), and then not at all (chaos), with windows of order
inside the chaos. All numbers follow Taylor, *Classical Mechanics*,
chapter 12.

## Listening

```sh
wolframscript -file oscillator/main.wl -- --simulation.oscillator.preset=period4
afplay oscillator/output/iterate_period4_audio.wav
```

- **Pitch** follows the pendulum's angle: low at −π, middle at the
  bottom, high at +π. When the pendulum rolls over the top the pitch
  jumps between high and low.
- **Pan** follows the bob left and right; **loudness** follows its speed.
- **A click** marks every push of the drive (one drive period, 1 s by
  default). Count the clicks between repeats of the melody: that is the
  period.
- **A short note** at each click after the transient (by default the
  angle tone and the notes play together, the tone quieter under each
  note): its pitch is the angle at that push, the attractor's lowest at
  440 Hz and its highest an octave up. Count the notes before the
  pattern repeats; for period 1 every note has the same pitch. Choose
  with `--sonification.oscillator.layer=angle`, `poincare` or
  `both`.
- **An 880 Hz marker** marks the end of the audible transient (20 drive
  periods), where the notes begin; the period is detected from the
  samples after 30 periods.
- A spoken sentence before says the preset, gamma, the starting angle and
  what to listen for; one after says the period that was found.

Suggested order: `linear`, `period1`, `period2`, `period4`, `period8`,
`chaos`, `window`; then `subharmonic`, `period3` and `rolling` for the
other attractors.

## Presets

| preset | gamma | phi(0) | periods | what happens |
|---|---|---|---|---|
| linear | 0.2 | 0 | 60 | small, steady swing |
| period1 | 1.06 | −π/2 | 60 | large swing, period 1 |
| period2 | 1.078 | −π/2 | 60 | period 2 (default) |
| period4 | 1.081 | −π/2 | 60 | period 4 |
| period8 | 1.0826 | −π/2 | 60 | period 8 |
| subharmonic | 1.073 | 0 | 60 | one roll over the top, then period 2 |
| period3 | 1.077 | 0 | 60 | period 3, rolling over and back |
| chaos | 1.105 | −π/2 | 100 | no period |
| window | 1.13 | −π/2 | 100 | period 3 inside the chaotic range |
| rolling | 1.503 | −π/2 | 100 | chaotic, rolling over the top |

`--simulation.oscillator.preset=custom` with `gamma`, `phi0`, `dphi0`,
`n_periods` runs any other value. `--sonification.seconds_per_period=0.5`
plays twice as fast.

## Sweep: the bifurcation diagram

```sh
wolframscript -file oscillator/main.wl -- --simulation.mode=sweep            # cascade
wolframscript -file oscillator/main.wl -- --simulation.mode=sweep --simulation.oscillator.sweep.preset=overview
afplay oscillator/output/sweep_cascade_audio.wav
```

The sweep raises the drive strength gamma step by step (Taylor 12.7).
At each step the pendulum starts from −π/2, runs 500 drive cycles to
settle, and the next 100 drive maxima are recorded.

- **Notes**: the first 8 of them at each step, 0.08 s each, as in the
  logistic map app's sweep: one repeated pitch for period 1, two
  alternating pitches for period 2, and so on; a dense cluster in chaos.
- **Words**: the sweep says "period two", "period four", "chaos",
  "window, period six" as it passes them (the logistic map app now does
  the same).
- **Markers**: 660 Hz where period 2 begins, 440 Hz where chaos begins,
  528 Hz at the first window after it.
- The picture draws the diagram from left to right, one column of dots
  per step, with a red line at the current gamma. The vertical axis fits
  the samples of the whole sweep; `--sonification.oscillator.sweep_plot_range=full`
  shows the whole circle, and
  `--sonification.oscillator.sweep_plot_gamma_max=1.0862` fits only the
  samples up to that gamma, for a clip that ends before the sweep does.

| preset | gamma | step | plotted | time |
|---|---|---|---|---|
| cascade | 1.0600 to 1.0870 | 0.0001 | φ | 3.4 min of audio, 2.5 min to run |
| overview | 1.030 to 1.530 | 0.001 | φ' | 5.8 min of audio, 7 min to run |
| talk | 1.060 to 1.090 | 0.0002 | φ | 2.1 min of audio, 1.5 min to run |

The cascade run also checks Taylor's thresholds (1.0663, 1.0793, 1.0821,
1.0827), the Feigenbaum constant, the onset of chaos and the period-6
window; the overview run checks the period-3 window at 1.13 and the
rolling period-1 motion at 1.4.

## Divergence: two pendulums, almost the same start

```sh
wolframscript -file oscillator/main.wl -- --simulation.mode=divergence      # chaos
wolframscript -file oscillator/main.wl -- --simulation.mode=divergence --simulation.oscillator.divergence.preset=window
```

Two pendulums start 0.0001 (chaos) or 0.001 rad apart and run for 40
drive cycles. The left channel follows one, the right channel the other,
each with iterate mode's tone; while they agree the sound is centred.
A hollow centre tone follows their separation: it rises as they drift
apart (chaos, rolling) and falls as they draw together (window,
period2, linear). A high 1320 Hz ping marks the moment they are half a
turn apart. Presets: chaos, window, rolling, period2, linear (Taylor's
figures 12.11–12.14).

## Lyapunov: how fast nearby motions separate

```sh
wolframscript -file oscillator/main.wl -- --simulation.mode=lyapunov        # cascade
wolframscript -file oscillator/main.wl -- --simulation.mode=lyapunov --simulation.oscillator.lyapunov.preset=talk
```

At each gamma of a sweep preset the largest Lyapunov exponent is heard
as a gliding tone against a steady 220 Hz tone (zero): below it the
motion is orderly, above it chaotic, and where they meet they beat. The
markers and words are the sweep's, at the same times, so the two modes
can be played side by side. Below −0.5 the tone holds at the floor
(155.6 Hz), so the only beat against the steady tone is at zero.

## Outputs

`oscillator/output/iterate_<preset>_audio.wav`, `iterate_<preset>.gif`
(pendulum and phase portrait, with the drive-maximum samples as dots),
`iterate_<preset>_data.csv` (one row per drive maximum);
`sweep_<preset>_audio.wav`, `sweep_<preset>.gif`, `sweep_<preset>_data.csv`
(one row per recorded sample); `divergence_<preset>_…` (CSV every T/20)
and `lyapunov_<preset>_…` (CSV: lambda1, lambda2 per gamma).

Every run first prints nine correctness checks against Taylor's values
(sweep runs add checks 10–15, divergence 16–17, lyapunov 18–21) and
exits with code 1 if one fails. See
`AGENTS.md` for the design and `VERIFICATION_iterate_mode.md`,
`VERIFICATION_followup.md`, `VERIFICATION_sweep_mode.md` and
`VERIFICATION_divergence_lyapunov.md` for the measured values.
