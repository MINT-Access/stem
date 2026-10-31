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
- **An 880 Hz marker** marks the end of the transient (30 drive
  periods); the period is detected from the samples after it.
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

## Outputs

`oscillator/output/iterate_<preset>_audio.wav`, `iterate_<preset>.gif`
(pendulum and phase portrait, with the drive-maximum samples as dots),
`iterate_<preset>_data.csv` (one row per drive maximum).

Every run first prints nine correctness checks against Taylor's values
and exits with code 1 if one fails. See `AGENTS.md` for the design and
`VERIFICATION_iterate_mode.md` for the measured values.
