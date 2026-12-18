# trajectory — a point moving in up to three directions, from a file

Give it a table of time and one to three displacements (a CSV with a
header, or an Abaqus XY report, `.rpt`) and it plays the motion: a
measured vibration, a node of a finite-element model, an earthquake
record. Without a file it plays a built-in test signal, three damped
oscillations that resemble an earthquake response.

## Listening

```sh
wolframscript -file trajectory/main.wl
afplay trajectory/output/voices_synthetic_audio.wav
```

**`voices`** (default): one tone per direction.

- Direction 1 is on the left around 220 Hz, direction 2 in the centre
  around 330 Hz, direction 3 on the right around 440 Hz. At rest you
  hear those three steady tones.
- **Pitch** follows displacement: the largest displacement in the file
  raises a tone by one octave, the same displacement the other way
  lowers it by one octave. A direction that moves half as far moves
  half as far in pitch.
- In the test signal the left tone starts to swing first, the centre
  tone follows a quarter period later and swings furthest, the right
  tone half a period later and least; then all three die away.

**`point`** (`--simulation.mode=point`): one tone that is the point.

- **Left and right** is direction 1.
- **Pitch** is direction 2, around 330 Hz.
- **Loudness** is direction 3 (with only two directions the loudness
  stays constant and the tone is brighter on the right).
- **A click** marks every extreme of a direction that is larger than
  half its largest displacement.
- **A soft steady tone** at 330 Hz in the centre is the rest position;
  the moving tone beats against it when direction 2 passes through rest.

A spoken introduction says the file, the directions, the duration, the
units and the largest displacement; a spoken sentence at the end says
the dominant period and how fast the motion decays.
`--simulation.speech.language=de` gives the narration in German (voice
Anna on macOS; English elsewhere).

## Your own file

```sh
wolframscript -file trajectory/main.wl -- --simulation.trajectory.file=/path/to/run.csv --simulation.trajectory.columns=t,ux,uy
wolframscript -file trajectory/main.wl -- --simulation.trajectory.file=/path/to/run.rpt '--simulation.trajectory.columns=["X","U1","U2","U3"]'
```

`columns` names the time column first, then one to three value columns
(names from the file's header, or positions counted from 1). If a name
is wrong, the run stops and lists the file's columns. Time steps need
not be uniform. An Abaqus report may hold several blocks; they are
merged on time. `--simulation.trajectory.units=mm` and
`--simulation.trajectory.time_units=ms` set the units spoken and shown.
`--sonification.seconds_per_second=2` plays the motion at half speed.

## Output

`trajectory/output/<mode>_<name>_audio.wav`, `<mode>_<name>.gif` (the
curves as an XY plot with a cursor that moves with the sound) and
`<mode>_<name>_data.csv`, where `<name>` is the input file's name.

Every run prints six correctness checks: largest displacement, dominant
period, damping ratio and the lag between directions (with reference
values for the test signal), the resampling, and a round trip through
the Abaqus report format. See `AGENTS.md` for the details.
