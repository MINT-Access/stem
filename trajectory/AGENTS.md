# Trajectory — Agent Guide

## Project overview

Sonifies a measured or simulated time series of a point moving in up to
three directions, read from a file: a CSV with a header, or an Abaqus XY
report (`.rpt`). It is the first app whose data comes from a file the
user supplies rather than from a model or a web service. Without a file
it runs on a built-in test signal, three damped oscillations that
resemble an earthquake response.

| Mode | Voices | Output |
|------|--------|--------|
| `voices` (default) | one tone per direction, pitch following displacement over two octaves around 220, 330 and 440 Hz, at stereo positions −0.8, 0, +0.8, equal loudness | Stereo WAV (spoken intro, tones, spoken outro); XY-plot GIF with a cursor; CSV |
| `point` | one tone: direction 1 → stereo position, direction 2 → pitch (two octaves around 330 Hz), direction 3 → loudness (amplitude 0.3 to 1.0); noise clicks at the extremes of each direction; a soft 330 Hz tone in the centre is the rest position | the same three files |

The audio length follows the data: `sonification.seconds_per_second`
(default 1.0; 2.0 plays the motion at half speed) seconds of sound per
unit of data time. Files: `output/<mode>_<name>_audio.wav`,
`<mode>_<name>.gif`, `<mode>_<name>_data.csv`, where `<name>` is the
input file's base name (`synthetic` for the test signal). Two runs on
the same file in the same mode write the same names.

### Input

`simulation.trajectory.file`: `"synthetic"` (default), or a path. A
relative path is looked for from the working directory, then from
`trajectory/`. `.rpt` is read as an Abaqus report, anything else as a
delimited table.

`simulation.trajectory.columns`: the time column and one to three value
columns, in order; default `["t", "x", "y", "z"]`. An entry is a column
name (exact, else without regard to case) or a whole number (position
from 1). On the command line: `--simulation.trajectory.columns=["X","U1","U2"]`
(quote it for the shell) or `--simulation.trajectory.columns=X,U1,U2`.
A name that is not in the file ends the run with exit code 1 and one
sentence listing the file's columns.

- **CSV**: the first non-empty line is the header. The delimiter is the
  one the header holds most of (comma, semicolon, tab); with semicolons
  a decimal comma is accepted; quotes around a field are dropped. Rows
  that are not one number per column are left out and counted.
- **Abaqus XY report**: whitespace-separated columns. A data row is a
  line of two or more numbers; a block is a run of data rows with the
  same number of columns, and its header is the last other line before
  it. Abaqus notation is read (`100.E-03`, `0.`, `1.2D+01`). Curve
  names may hold single blanks (`U:U1 PI: PART-1-1 N: 12`): the header
  is split at runs of two or more blanks first. Several blocks (several
  curves with their own X columns) are merged on time: joined as they
  are when their X columns agree; otherwise interpolated onto the union
  of their times inside the range all blocks cover. A curve name that
  occurs twice gets `_2`. The time column takes the first block's X
  name, usually `X`, so an `.rpt` needs `columns` set.
- Rows are sorted by time, and of rows with the same time the last is
  kept (Abaqus repeats an increment at a step boundary).
- `simulation.trajectory.units` (default `"m"`) and `time_units`
  (default `"s"`) are used in the narration, the console and the plot
  labels only; no value is converted.

### Test signal

`SyntheticTable[]` (`src/model.wl`): 0 to 33 s in steps of 0.01 s (3301
rows), columns `t, x, y, z`. One closed-form response `u` of a damped
oscillator (natural period 3.5 s, damping ratio 0.05) to a resonant base
excitation `w² G sin(w (t − tA))` from tA = 8 s to 13 s, G = 0.42, at
rest before and free afterwards. Direction k is `amplitude_k · u(t −
lag_k)` with amplitudes 1, 1.2, 0.6 and lags 0, a quarter and half a
period (0.875 s, 1.75 s), so direction 1 leads and the lags are exact by
construction. Peaks: 1.5696 at 13.2253 s, 1.8835 at 14.1003 s, 0.9417 at
14.9753 s. A default run writes it to `trajectory/data/synthetic.csv`
(time with 6, values with 10 decimals, no quotes) and reads that file
back, so the test signal goes through the same reader as any file;
`--simulation.trajectory.file=data/synthetic.csv` runs it as a file
(checks 1–4 then have no references).

## Key design decisions

### 1. The layers render; the app computes the mapping

stem-core's `SpatialLayer` rescales a column's own range linearly onto a
configured range. The mappings here are not of that form (pitch is
exponential in displacement and symmetric about a centre; the stereo
position must be 0 at rest), so the app computes, on the audio sample
grid, each voice's stereo position, pitch in Hz and level in dB, and
gives `SpatialLayer` the trajectory `{t, pan, Hz, 0, dB}` with the
config ranges set to those columns' own ranges
(`TrajectoryLayerConfig`). The layer's rescaling then returns the
columns unchanged (measured: 3e-13), and `MixLayers` makes the sine
carrier and the constant-power pan. There is no synthesis code in this
app.

- `MotionLayer` gets the measured motion itself, `{t, d, d, 0, |v|}` on
  the file's samples, and its periodicity and roughness figures are
  printed. Its tremolo and noise are switched off by config
  (`tremolo_depth`, `noise_depth` 0) and its envelope is replaced by 1
  (as pendulum replaces `"pan"`), because loudness is either equal
  (`voices`) or carries direction 3 (`point`). With noise depth 0 the
  output does not depend on random draws, so the app has no
  `simulation.seed`.
- `EventLayer` (`"apex"`) is run once per direction on the file's
  samples and places its noise clicks on the audio length. It marks
  local maxima of |d| above half the direction's largest |d| (the
  layer's own threshold), so the clicks stop once a decaying motion has
  fallen below half its peak. All three directions use the same click;
  which direction is at an extreme is heard from the voice (far left or
  right, highest or lowest, loudest or softest). The layer's
  `Events: n detected` line is replaced by one sentence per direction.
  `sonification.events.max_events` and `min_spacing_seconds` (stem-core)
  apply; set `max_events` for a noisy record.
- Several voices are several `MixLayers` results added (pendulum's two
  rods). The reference tone's three arrays are constant, so they go to
  `MixLayers` directly in `SpatialLayer`'s form.
- Cost: `SpatialLayer` builds three splines over the audio grid, about
  5 s per voice for 33 s at 44.1 kHz. `voices` takes about 45 s in all,
  `point` about 35 s.

### 2. The scale: one displacement for all directions

`f = centre · 2^(d / M)`, so ±M is one octave up or down. M is the
largest |displacement| of all directions
(`sonification.trajectory.scale: "common"`, default), so a direction
that moves half as far sounds half as far; `"each"` gives every
direction its own largest displacement, for columns with different
units. The interpolated curve passes its largest sample by a few 1e-7
between samples, so the octave is met to 1e-5, not exactly.

`point`: stereo position `d1 / M`, pitch `330 · 2^(d2 / M)`, amplitude
`0.65 + 0.35 d3 / M` (0.3 to 1.0 over the full range, 0.65 at rest).
When the tone passes 330 Hz it beats against the reference tone, which
marks direction 2 passing through rest.

### 3. Fewer than three directions

`voices` uses as many tones as there are directions. `point` with two
directions keeps the loudness constant and lets direction 1 also set
the brightness: harmonics 2 and 3 (two more `MixLayers` passes at 2f
and 3f) grow from silent at the far left to 0.5 and 0.3 of the tone at
the far right. The task named brightness for the two-direction case
without saying which direction drives it; direction 1 was chosen
because stereo position is the weakest cue and is lost on one
loudspeaker. With one direction the pitch stays at 330 Hz.

### 4. Equal loudness is A-weighted

A sine's amplitude is multiplied by A(330 Hz) / A(f) (stem-core
`AWeightingResponse`, as the Lyapunov tone): +11.6 dB at 110 Hz,
+3.6 dB at 220 Hz, −2.2 dB at 440 Hz, −5.8 dB at 880 Hz. Without it voice 1's low end is much quieter to the
ear than voice 3's high end. `sonification.trajectory.equal_loudness:
false` gives equal amplitudes.

### 5. Resampling is the app's, and exact at the samples

`TrajectoryInterpolant`: `Interpolation` with `InterpolationOrder -> 3`
(`simulation.trajectory.interpolation_order`, 1 to 3): piecewise, local,
through every sample, so an outlier does not ring through the record.
The audio grid is `AudioGridTimes`, the span first..last time over
samples 1..n, as `SpatialLayer` places a trajectory. Check 5 tests the
interpolants at the file's own times, and the resampled series at the
file times that fall on an audio sample (for the test signal only the
first and the last do: the grid step is 33/(n−1) s, not 1/44100 s).

### 6. Analyses

- Peak: the largest |d|, refined by the parabola through the sample and
  its neighbours (unequal steps allowed).
- Period: twice the mean spacing of the zero crossings (linear
  interpolation) at or after `freeFrom`. Three crossings needed.
- Damping: the logarithmic decrement between successive extremes of the
  same sign, averaged; ζ = δ / √(4π² + δ²). Extremes below 1 % of the
  largest |d| are left out; they must alternate in sign.
- Lag: the shift that maximises Σ x1(t) x2(t + τ) on a uniform grid of
  the median step, searched within one dominant period either way,
  refined by a parabola. Positive: the later direction lags direction 1.
- `freeFrom`: 14.75 s for the test signal (where the last direction's
  excitation ends); for a file `simulation.trajectory.free_from`, else
  the latest of the directions' largest displacements.
- All of them take zero as the rest position. A record with an offset
  needs it removed first.

### 7. Narration: three sentences in, one out

Intro: the file (base name, with dots and underscores spoken as blanks,
so no full stop can split the sentence), its kind, the directions, the
duration and the units; the largest displacement, its direction and
time; the mapping. Outro: the dominant period (of the direction with
the largest displacement) and the decay, as the percentage by which
each swing is smaller than the one a period before, with the damping
ratio. Units are spoken as words for m, mm, cm, s, ms, rad, deg, in, g;
any other unit as written.

### 8. German narration (this app only)

`simulation.speech.language`: `"en"` (default) or `"de"` (the short form
`speech.language` is read too). For `"de"` the sentences are German
(decimal commas), and the voice is chosen as the English one is: by
name, from the platform's voices. `TrajectoryGermanSayVoices` reads
stem-core's list of the macOS `say` voices (`$STEMSayVoiceList`) for
`de_` voices; `TrajectoryNarrationVoice` takes Anna, else the first by
name, or a German voice set in `simulation.speech.voice`;
`TrajectorySpeak` calls `SpeakNarration` with that voice as
`$STEMSpeechConfig["voice"]` and `$STEMSpeechUseSynthesize = False`, so
stem-core's `say` tier speaks it. On Windows and Linux, without a German
`say` voice, or under `STEM_SPEECH=synthesize`, the narration falls back
to the English sentences and voice with one console sentence saying so.
stem-core prints its own voice line as well, which says "set by
simulation.speech.voice" for Anna.

This is stem's first narration that is not English. A general mechanism
in stem-core would need:

1. A language argument through `STEMSpeakToBuffer`, `SpeakSentence` and
   `SpeakNarration`, and the language in the sentence-cache key (today
   the key holds the voice, which is why this app's approach is safe).
2. Per-language voice choice in every tier: `STEMSynthVoice` and
   `STEMSayVoice` filter on `en`; PowerShell asks for `en-US` / `en-GB`;
   espeak-ng is given `-v en` (it has `de`). Each needs a preferred-name
   list per language and the "no voice of that language, skip the tier"
   rule that English has.
3. A fallback rule: which language is spoken when none of the tiers has
   a voice (here: English text and voice, one sentence).
4. Per-language words for numbers, units and lists (this app's
   `TrajectorySpokenNumber`, `$trajectoryUnits`, `TrajectorySpokenList`),
   and `NarrationSentences` / `NarrationConventionIssues` checked
   against the language's punctuation (German ordinals and
   abbreviations end in a full stop followed by a blank).
5. The words stem-core speaks itself (sweep announcements such as
   "period two", `STEMSay` console speech) and the voice line.
6. Windows and Linux test runs with a German voice installed; the
   bundled SLT voice of `SpeechSynthesize[]` is English only.

## The six correctness checks

Printed with every run. On the test signal checks 1–4 compare with
`SyntheticReferences[]`, which come from the closed form and the
parameters, not from the sampled table; a failed check is `[FAIL]`, the
outputs are still written and the run exits with code 1. On a file
checks 1–4 are `[INFO]` (values, no verdict); checks 5 and 6 are tested
on any input.

| # | What | Reference, tolerance | Measured (test signal) |
|---|------|----------------------|------------------------|
| 1 | Largest displacement per direction and its time | closed form maximised; 1e-3 relative, one time step | 1.569551, 1.883461, 0.941731 m at 13.2253, 14.1003, 14.9753 s; 3.7e-8, 3.3e-9, 3.7e-8; ≤ 3.0e-6 s |
| 2 | Dominant period per direction, zero crossings after 14.75 s | 3.5 s, 2 % | 3.50438 s each (the damped period), 0.125 % |
| 3 | Damping ratio per direction, logarithmic decrement after 14.75 s | 0.05, 10 % | 0.05 each, ≤ 1.4e-8 relative |
| 4 | Lag of directions 2 and 3 behind direction 1, cross-correlation peak | 0.875 s, 1.75 s, 5 % | 0.87418 s, 1.74929 s; 0.094 %, 0.041 % |
| 5 | Resampling reproduces the file's samples at their own times | 1e-9 | 0 (3301 samples; 2 on audio samples) |
| 6 | The table written as a three-block Abaqus report parses to the same table | 1e-9 | 0 (3301 rows, 12 significant digits) |

Check 6 writes the run's own table (one curve per block, each with its
own X column; with fewer than three directions the last is repeated) to
the temporary directory with 12 significant digits, which keeps every
decimal of the CSV; Abaqus itself writes 6, and the tests read a
6-digit report too.

## Project structure

```
trajectory/
  main.wl            — config, reading, checks, sound, GIF, CSV
  config.json        — defaults
  experiments.wl     — five runs via STEMRunExperiments (file, German, half speed, point, voices)
  AGENTS.md          — this file
  README.md          — user-facing summary
  VERIFICATION_trajectory.md — measured values
  data/
    synthetic.csv    — the test signal, written by every default run (the same bytes each time; not ignored)
  src/
    model.wl    — $syntheticParameters, SyntheticUnitResponse, SyntheticDirection,
                  SyntheticTable, SyntheticReferences, WriteTrajectoryCSV, AbaqusNumber,
                  WriteAbaqusRPT, TrajectoryNumber, ReadTrajectoryCSV, RPTHeaderNames,
                  ReadAbaqusRPT, MergeBlocksOnTime, ReadTrajectoryFile,
                  SelectTrajectoryColumns, CleanTrajectoryTimes, TrajectoryStepReport,
                  TrajectoryInterpolant(s), AudioGridTimes, ResampleCheck, ParabolaVertex,
                  TrajectoryPeak, ZeroCrossingTimes, PeriodFromZeroCrossings, LocalExtremes,
                  DampingFromDecrement, LagFromCrossCorrelation, TrajectoryAnalysis,
                  RPTRoundTripCheck, TrajectoryChecks
    sonify.wl   — TrajectoryScales, TrajectoryPitchHz, TrajectoryPointAmplitude,
                  TrajectoryLoudnessDB, TrajectoryLayerConfig, TrajectoryMotion,
                  TrajectoryVoice, TrajectoryEvents, TrajectoryAudioGrid, SonifyVoices, SonifyPoint
    speech.wl   — TrajectoryGermanSayVoices, TrajectoryNarrationVoice, TrajectorySpeak,
                  TrajectorySpokenNumber/Unit/Name/List, TrajectoryQuantity,
                  BuildTrajectoryIntroText, BuildTrajectoryOutroText
    animate.wl  — TrajectoryCursorTimes, TrajectoryPlotRange, RenderTrajectoryFrame, AnimateTrajectory
    output.wl   — PrintTrajectorySource, PrintTrajectoryChecks, PrintTrajectoryMapping,
                  PrintTrajectoryNarration, PrintTrajectoryTiming, ExportTrajectoryCSV
  tests/
    test_trajectory.wl — numbers, CSV and .rpt parsers (one and three blocks, same and
                         different time columns), columns, resampling, the test signal, the
                         four analyses, the checks, both mappings at 8 kHz, the cursor,
                         language and voice choice, English and German sentences, config (131 tests)
  .gitignore         — output/
  output/              — generated files (gitignored)
```

Every function name starts with `Trajectory`, `Synthetic`, `Sonify…` or
names its format, so nothing collides with another app's symbols when
demo.wl or the smoke test loads several apps into one kernel.

## How to run

```sh
wolframscript -file trajectory/main.wl                                   # voices, test signal (45 s)
wolframscript -file trajectory/main.wl -- --simulation.mode=point        # 35 s
wolframscript -file trajectory/main.wl -- --simulation.trajectory.file=data/synthetic.csv
wolframscript -file trajectory/main.wl -- --simulation.trajectory.file=run.rpt '--simulation.trajectory.columns=["X","U1","U2","U3"]'
wolframscript -file trajectory/main.wl -- --simulation.trajectory.units=mm --simulation.trajectory.time_units=ms
wolframscript -file trajectory/main.wl -- --simulation.speech.language=de
wolframscript -file trajectory/main.wl -- --sonification.seconds_per_second=2
wolframscript -file trajectory/main.wl -- --sonification.trajectory.scale=each
wolframscript -file trajectory/main.wl -- --config-dump
wolframscript -file trajectory/tests/test_trajectory.wl
wolframscript -file trajectory/experiments.wl                            # five runs, about 3 min
```

## Data flow

```
config.json + CLI args -> LoadConfig (stem-core)
   |
   file = synthetic: SyntheticTable -> WriteTrajectoryCSV (data/synthetic.csv)
   ReadTrajectoryFile (CSV | .rpt -> MergeBlocksOnTime) -> SelectTrajectoryColumns -> CleanTrajectoryTimes
   |
   TrajectoryInterpolants -> TrajectoryAnalysis (peak, period, damping, lag)
   TrajectoryAudioGrid (the directions on the audio sample grid)
   TrajectoryChecks 1-4, ResampleCheck 5, RPTRoundTripCheck 6
   |
   SonifyVoices | SonifyPoint -> SpatialLayer, MotionLayer, EventLayer, MixLayers -> {leftBuf, rightBuf}
   TrajectoryNarrationVoice; BuildTrajectoryIntroText/OutroText -> TrajectorySpeak (SpeakNarration)
   ExportNarratedWAV: [intro, 0.4 s, tones, 0.4 s, outro] -> -17 LUFS -> WAV
   |
   AnimateTrajectory -> GIF (whole WAV; cursor holds during intro and outro); SyncWAVToGIF; STEMLoudnessLine
   ExportTrajectoryCSV -> one row per file sample
```

## CSV columns

One row per file sample: the time column and the directions under their
own names, `audio_time_s` (seconds into the WAV, intro included), then
`voices`: `pitch_hz_<name>` per direction; `point`: `pan`, `pitch_hz`,
`amplitude`. Numbers are written with `NumberForm[x, {16, 10},
ExponentFunction -> (Null &)]`.

## Common pitfalls

1. **`MotionLayer` on a record that is exactly at rest for a while**
   (the test signal before 8 s, an Abaqus step before the load) raises
   `General::munfl` from its spline of the speed. `TrajectoryMotion`
   silences that one message; the envelope it belongs to is not used.
2. **A direction that never moves** has no periodicity to measure:
   `TrajectoryMotion` returns the neutral layer instead of calling
   `MotionLayer`, and `TrajectoryScales` gives it scale 1, not 0.
3. **`ExportCSV` puts fixed-notation numbers in quotes.** The input
   file `data/synthetic.csv` is therefore written as text; the reader
   accepts quoted fields.
4. **GIF frames must all have the same pixel size** (1200 × 760): the
   plot has a fixed `ImageSize` and `ImagePadding`, and the header is
   the `PlotLabel`, so a longer time does not resize the frame.
5. **`main.wl`, `experiments.wl` and `tests/*.wl` are run with
   `-file`**, so their string literals are ASCII (the German test
   strings use `\[ADoubleDot]` and so on); `src/speech.wl` uses the same
   named characters.
6. **Do not `Table` over `{p, z, r}` triples**; iterate over the triple
   and take its parts.
