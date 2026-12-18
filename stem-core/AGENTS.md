# stem-core — Agent & API Reference

stem-core is a shared Wolfram Language library for all thirty-four STEM
sonification projects in this repository (see the root `README.md` for the
full list). It consolidates shared helpers into eight modules loaded through a
single entry point.

---

## Loading conventions

Every project loads stem-core once, at the top of its `main.wl`, before `Get`-ing
any of its own source files:

```wolfram
$projectRoot  = DirectoryName[$InputFileName];
$stemCoreRoot = FileNameJoin[{$projectRoot, "..", "stem-core"}];
Get[FileNameJoin[{$stemCoreRoot, "init.wl"}]];
```

`init.wl` resolves its own location from `$InputFileName`, sets `$stemCoreRoot`,
sets `$CharacterEncoding = "UTF8"`, and loads the fifteen modules in dependency order:

```
utils.wl  →  scales.wl  →  synth.wl  →  export.wl  →  accessibility.wl
  →  speech.wl  →  narration.wl  →  notes.wl  →  bifurcation.wl  →  tones.wl  →  runapp.wl  →  hilbert.wl  →  platform.wl  →  config.wl
  →  sonification.wl
```

`synth.wl` and `export.wl` both call `EnsureDir` from `utils.wl`;
`accessibility.wl` calls `FmtN`/`FmtDec` from `utils.wl`; `speech.wl` calls `STEMSay`
from `accessibility.wl` and `FmtDec`; `narration.wl` calls `STEMSpeakToBuffer` and the
voice and rate settings from `speech.wl`, `NormalizeBuffer`/`NormalizeToLoudness` and
`EnsureDir`; `notes.wl` calls `StemSynthNote` and `ScaleLookup`; `bifurcation.wl`
calls `SpeakNarration`; `runapp.wl` calls `FmtDec`. `config.wl` calls `DeepMerge`
internally. Nothing requires a later module, so the order is fixed and must not
be changed.

---

## Module API

### utils.wl — Filesystem utilities

#### `EnsureDir[filePath_String]`
Creates the parent directory of `filePath` if it does not already exist.
Safe to call repeatedly. Called internally by `ExportCSV`, `ExportGIF`,
`ExportAudioBuffer`, and `LogError`.

```wolfram
EnsureDir["output/results.csv"]   (* creates "output/" if absent *)
```

#### `FmtN[x_?NumericQ, spec_:4]`
Formats `x` as a single-line string for use in `Print` statements.
`spec` is passed directly to `NumberForm`: use an integer for significant
figures or `{total, decimals}` for fixed decimal places.

Use this instead of `ToString[NumberForm[x, spec], OutputForm]` — in headless
`wolframscript`, `OutputForm` renders scientific notation as multi-line
superscripts; `FmtN` produces inline `*^` notation instead (e.g. `3.498*^-7`).

```wolfram
Print["Period: ", FmtN[2.0060666, 4], " s"]    (* → "Period: 2.006 s" *)
Print["Drift:  ", FmtN[3.498*^-7, 4], " J"]    (* → "Drift:  3.498*^-7 J" *)
Print["Dist:   ", FmtN[1.234567, {5,2}], " LD"] (* → "Dist:   1.23 LD" *)
```

#### `FmtDec[x_?NumericQ, maxDecimals_Integer:3]`
Formats `x` with at most `maxDecimals` decimal places and no trailing zeros
(`4.6078` → `"4.608"`, `0.22` → `"0.22"`, `2.` → `"2"`). Used for frame
rates, frame delays and durations in console lines.

#### `LogError[message_String, logPath_String]`
Appends a timestamped `[ERROR] YYYY-MM-DD HH:MM:SS <message>` line to `logPath`.
Creates the log directory if it does not exist. Opens the file in append mode so
existing entries are preserved.

```wolfram
LogError["API request failed", "output/errors.log"]
```

---

### accessibility.wl — Screen-reader-friendly output

All functions in this module print exactly one complete line to stdout so
VoiceOver reads each chunk as a self-contained announcement.

#### Numeric formatting

##### `STEMPrintN[label_String, x_?NumericQ]`
##### `STEMPrintN[label_String, x_?NumericQ, unit_String]`
##### `STEMPrintN[label_String, x_?NumericQ, unit_String, spec_]`
Prints `  label: value unit` as one line. `spec` is passed to `FmtN` (integer
for significant figures, `{total, decimals}` for fixed decimal places). The
two-argument form uses the `FmtN` default of 4 significant figures.

Use this in `PrintSummary` functions for any line that carries exactly one
numeric value with a label and optional unit. Leave bare `Print` for lines that
mix two values on one line (e.g. `[min, max]` ranges) or that use
`IntegerString` formatting rather than `FmtN`.

**pendulum/src/output.wl** — all six `PrintSummary` lines converted:

```wolfram
STEMPrintN["Steps computed",  Length[solution]]
STEMPrintN["Max angle",       maxAngle,                              "deg", 4]
STEMPrintN["Min angle",       minAngle,                              "deg", 4]
STEMPrintN["Initial energy",  First[energies],                       "J",   4]
STEMPrintN["Final energy",    Last[energies],                        "J",   4]
STEMPrintN["Energy drift",    Abs[Last[energies] - First[energies]], "J",   4]
```

**lorenz/src/output.wl** — step count only; x/y/z range lines carry two values
each and remain as bare `Print`:

```wolfram
STEMPrintN["Steps", Length[solution]]
(* ranges kept: Print["  x range: [", FmtN[Min[xs],4], ", ", FmtN[Max[xs],4], "]"] *)
```

**asteroids/src/output.wl** — count lines and velocity block converted; miss
distance lines mix km and LD on one line and remain as bare `Print`:

```wolfram
STEMPrintN["Total asteroids tracked", distStats["count"]]
STEMPrintN["Potentially hazardous",  Length[hazardous]]
STEMPrintN["Min velocity",  velStats["minKmS"],  "km/s", 4]
STEMPrintN["Max velocity",  velStats["maxKmS"],  "km/s", 4]
STEMPrintN["Mean velocity", velStats["meanKmS"], "km/s", 4]
```

#### Structured announcements

##### `STEMHeading[text_String]`
Prints `=== text ===`. Used for major section titles; matches the heading style
already present in each project's `main.wl`.

##### `STEMSection[title_String]`
Prints `-- title --`. Used for sub-section markers within a heading block.

##### `STEMBullet[text_String]`
Prints `  * text`. Uses ASCII `*` rather than a Unicode bullet because some
terminal configurations cause VoiceOver to skip non-ASCII punctuation.

#### Export metadata descriptions

##### `STEMDescribeCSV[filePath_String]`
##### `STEMDescribeCSV[filePath_String, nRows_Integer, nCols_Integer]`
Prints a single line confirming a CSV export. `nRows` excludes the header row.

```wolfram
STEMDescribeCSV["output/results.csv", 1001, 5]
(* →  "  CSV: 1001 rows, 5 columns — output/results.csv" *)
```

##### `STEMDescribeWAV[filePath_String]`
##### `STEMDescribeWAV[filePath_String, durationSec_?NumericQ]`
Prints a single line confirming a WAV export. Pass `durationSec` when the
simulation duration is known at the call site.

```wolfram
STEMDescribeWAV["output/audio.wav", 10.0]   (* →  "  Audio: 10.0 s — output/audio.wav" *)
```

##### `STEMDescribeGIF[filePath_String]`
##### `STEMDescribeGIF[filePath_String, nFrames_Integer, fps_?NumericQ]`
Prints a single line confirming a GIF export. `fps` is printed with at most
three decimals (`FmtDec`).

```wolfram
STEMDescribeGIF["output/anim.gif", 148, 4.5454545]
(* →  "  Animation: 148 frames at 4.545 fps — output/anim.gif" *)
```

##### `STEMLoudnessLine[wavPath_String, targetLUFS_?NumericQ]`
Measures the written WAV (`MeasureIntegratedLoudness`, EBU R128, and the
sample peak) and prints one sentence, the wording dynamical/ uses.
Returns `<|"lufs", "peakDB"|>`. Call it after the WAV is exported. When
the WAV measures more than 0.05 LU below the target (the peak ceiling
stopped the gain short), it says "was aimed at" instead of "was
normalised to" (since v1.8.0).

```wolfram
STEMLoudnessLine["output/rossler_audio.wav", -17.0]
(* →  "  Loudness: the WAV was normalised to -17 LUFS and measures -17 LUFS
       integrated, with a peak of -3.1 dBFS." *)
STEMLoudnessLine["output/lorenz_audio.wav", -17.0]
(* →  "  Loudness: the WAV was aimed at -17 LUFS and measures -21.92 LUFS
       integrated, with a peak of -0.26 dBFS." *)
```

##### `STEMLimiterLine[wavPath_String]`
One sentence on the peak limiter for the WAV just written, from
`$StemLastLimiter` (ceiling, attack, release, maximum gain reduction,
resulting LUFS), or "The peak limiter is off for this run
(audio.limiter)." Set `$StemLastLimiter = None` before the export.
Used by lorenz, lagrange, waves and images.

##### `STEMLoudnessShortfallLine[wavPath_String, targetLUFS_?NumericQ, what_String]`
For apps whose peaks carry the information, so the limiter stays off
(montecarlo sweep, relativity chirp): measures the written WAV and, only
when it is more than 0.05 LU below the target, prints one sentence
saying the target is not reached because the signal's own peaks carry the
information (`what` names them). Returns the measured LUFS. See
`docs/VERIFICATION_loudness_limiter_rollout.md`.

##### `STEMTimingLine[t_Association]`
Prints the structure of a WAV in one sentence: spoken intro, pause, notes,
pause, spoken outro and total, every part stated even when it is zero.
Keys `"intro"`, `"introPause"`, `"notes"`, `"outroPause"`, `"outro"`
(seconds; missing keys count as 0). Returns the total.

```wolfram
STEMTimingLine[<|"notes" -> 20.0|>]
(* →  "  Timing: the WAV holds 0 s of spoken intro and a 0 s pause, then 20 s of
       notes from 0 s, then a 0 s pause and 0 s of spoken outro, 20 s in total." *)
```

#### Speech integration

##### `$STEMSpeakEnabled`
Boolean flag. Set by reading the `STEM_SPEAK` environment variable at load time:
`True` when `STEM_SPEAK=1`, `False` otherwise. The flag is always defined after
`init.wl` loads; it must not be set before or after loading — use the env var instead.

##### `STEMSay[text_String]`
Always prints `text`. When `$STEMSpeakEnabled` is `True`, also invokes
`say "text"` via `Run`. Double-quote characters in `text` are escaped before
shell hand-off.

```sh
STEM_SPEAK=1 wolframscript -file main.wl   # printed + spoken
```

---

### speech.wl — Narration rendered into audio

The one tiered text-to-speech path for every narrated app (it replaced 22
per-app copies). Apps never shell out to `say`/`espeak-ng`/PowerShell
themselves.

#### `STEMSpeakToBuffer[text_String, sampleRate_Integer]`
Returns mono PCM samples (a list of reals, not normalised) of `text` spoken at
`sampleRate`, or `{}` when no tier produced audio. Tiers:

1. `SpeechSynthesize[text, voice]` (all platforms) with an English voice chosen
   by name from `VoiceStyleData[]` (cached per kernel): Samantha, then Daniel,
   then the first en-US/en-GB voice by name with female before male, then any
   English voice. Retried once when it fails (it fails now and then without a
   message we can act on). On the development Mac this tier produces every
   narration; Samantha is the voice `SpeechSynthesize[]` used before by
   default, so the output is byte-identical (22.05 kHz, resampled to 44.1 kHz).
2. The platform tool, given the text through a temporary UTF-8 file (never a
   command-line argument, so non-ASCII text survives every console code page):
   macOS `say -f <txt> -o <aiff>` then `afconvert -d LEI16 -f WAVE`; Linux
   `espeak-ng -b 1 -f <txt> -w <wav>`, then `espeak` with the same flags;
   Windows `powershell` with `System.Speech`, the text read by
   `Get-Content -Raw -Encoding UTF8`. The voice is always English, never the
   system default (which follows the system's language: German on the
   development Mac): `say -v` Samantha, then Daniel, then the first `en_`
   voice in `say -v ?` (no English voice: `say` is skipped, with one line
   saying so); PowerShell selects the first installed en-US voice by name,
   then en-GB (none: skipped); `espeak-ng -v en`.
3. Nothing: prints one warning sentence naming the app (`$projectRoot`'s
   directory), the tiers tried and why each failed, and the narration lost
   (words, and seconds at 175 words per minute); then `STEMSay[text]`; returns
   `{}`. Callers must build their WAV without the segment (most skip the
   intro and its pause; `signal` substitutes 0.5 s of silence).

The first narration of each app prints one line, `  Narration voice: <name>
(<language>, <gender>) through <tier>, <chosen automatically | set by
simulation.speech.voice>, <rate>.`

Optional config keys, read by `LoadConfig` into `$STEMSpeechConfig`:
`simulation.speech.voice` (a voice name; used by every tier that has it,
otherwise the automatic choice with one line saying so) and
`simulation.speech.rate_wpm` (`say -r`, `espeak-ng -s`; `SpeechSynthesize[]`
and PowerShell output is time-stretched by natural/target, where natural is
the voice's rate on a fixed calibration sentence, measured once per voice).

`STEM_SPEECH=platform` skips `SpeechSynthesize[]`, `STEM_SPEECH=synthesize`
skips the platform tool, `STEM_SPEECH=off` (or `STEM_SPEECH_OFF=1`) skips both.

The platform tier names its temporary files with a `RandomInteger[999999]`
drawn inside `BlockRandom` (reseeded from the clock), so it takes no draw
from the app's seeded stream: a run's output does not depend on which
speech tier spoke.
Callers normalise the buffer (usually `NormalizeBuffer[buf, 0.95]`).

#### `STEMSpeechAvailable[]`
`True` when a tier can speak: the platform tool is on `PATH` (macOS also needs
`afconvert`), or else a cached one-word `SpeechSynthesize[]` probe returns audio.
`False` when `STEM_SPEECH_OFF=1`. Starts no process and draws no random numbers
when the tool is found.

#### `STEMResampleLinear[data_List, rawSr_, targetSr_]`
Linear-interpolation resampler, any ratio; returns `data` unchanged when the
rates differ by less than 1 Hz.

#### Test hooks
`$STEMSpeechUseSynthesize = False` skips tier 1; `$STEMSpeechTools` maps each
tool name (`"say"`, `"afconvert"`, `"espeak-ng"`, `"espeak"`, `"powershell"`)
to its executable, so pointing one at a missing path forces it unavailable
(`Block` both). `STEM_SPEECH_OFF=1` in the environment skips every tier, for an
end-to-end run of the no-speech path. See `tests/test_speech.wl`.


---

### narration.wl — Narration sentences and the narrated WAV

The layer between an app's narration text and `STEMSpeakToBuffer`, moved
here from `dynamical/` and `oscillator/` (which each carried a copy).

| Symbol | Purpose |
|---|---|
| `NarrationSentences[text]` | Split after each full stop followed by white space (`"3.449"` does not split) |
| `NarrationConventionIssues[text]` | Sentences that do not start with a capital letter or end with a full stop; `{}` when clean |
| `SpeakSentence[sentence, sr]` | One sentence through `STEMSpeakToBuffer`, cached per app run; the key holds the sentence, the sample rate and the `simulation.speech` voice and rate |
| `SpeakNarration[text, sr]` | The sentences joined with `$STEMSentenceGap` (0.2 s) of silence, normalised to 0.95 peak; `{}` when nothing was synthesised |
| `ExportNarratedWAV[outWAV, introBuf, leftBuf, rightBuf, outroBuf, sr, introSlot, outroSlot, targetLUFS]` | intro, `$STEMNarrationPause` (0.4 s), notes, pause, outro, normalised to `targetLUFS` (default −17) and written; a speech buffer is padded with silence to its slot (in samples, default 0) when the slot is longer, so presets of one mode can share a length (dynamical's divergence mode); a missing buffer drops its pause. Returns `<\|"introSpeech", "intro", "notes", "outro", "outroSpeech", "total"\|>` in seconds (`"intro"` = time of the first note) |

`$STEMSpeechCache`, `$STEMSpeechCalls` (sentences sent to TTS) and
`$STEMSpeechRequests` (sentences asked for) are reset whenever `init.wl`
is loaded, so once per app run, also inside `demo.wl`. Apps print the
counts in their own narration line.

### notes.wl — Discrete note bursts and accent tones

dynamical/'s event-driven notes (one `StemSynthNote` per attractor point,
so a period-k orbit is a countable k-note rhythm), shared with
oscillator/'s sweep mode.

| Symbol | Purpose |
|---|---|
| `PitchScale3Octaves[]` | Minor pentatonic offsets 0..36 semitones |
| `$STEMNoteRootHz` | 130.81 Hz (C3) |
| `SynthesizeDiscreteNotes[xVals, speeds, times, noteDuration, sr, range, rootHz]` | Notes at their attack times: pitch `ScaleLookup` over `range` (default `{0, 1}`) on the scale above, pan from the value, volume 0.25–0.95 from the speed; harmonics `{1, 0.25}`, decay 0.35. Returns `{left, right, nSamples}` |
| `OverlayEvent[left, right, freq, dur, amp, startSec, sr]` | A centred accent burst (the sweep markers) |

### bifurcation.wl — Periods, thresholds and spoken period changes

Model-agnostic helpers for bifurcation sweeps (dynamical over r,
oscillator over gamma).

| Symbol | Purpose |
|---|---|
| `STEMSequencePeriod[samples, tol, maxPeriod, dist]` | Smallest k with samples n and n+k within tol for all n (k tested up to `Min[maxPeriod, Floor[m/2]]`); `dist` maps two lists of samples to distances (default: largest absolute component difference). Returns `<\|"period", "residual", "testedUpTo", "samples", "deviations"\|>` |
| `STEMBisectThreshold[test, lo, hi, width]` | Bisection on `test` (False below, True above, or a `Missing` that stops it; may keep state, called on lo, hi, then each midpoint) until `hi - lo <= width`; `Missing["BadBracket", ...]` if the ends do not straddle. Returns `<\|"value", "halfWidth", "bisections", "lo", "hi"\|>` |
| `STEMPeriodIntervals[params, periods]` | Runs of equal period: `<\|"from", "to", "period", "steps"\|>` |
| `STEMStablePeriods[periods, minSteps]` | Runs shorter than minSteps become `Missing["Unsettled"]` |
| `STEMPeriodAnnouncementPlan[periods, minSteps, maxWindowPeriod]` | Spoken changes: "period two" before the first chaos, "chaos", "window, period six" after it; a change counts once it holds minSteps steps; the starting period is not announced; after the first chaos a window longer than maxWindowPeriod (default Infinity; both apps use 6) counts as chaos |
| `STEMAnchorAnnouncements[plan, params, anchors]` | Moves the first entry of each word in `anchors` (word → parameter value, e.g. `"period two" -> 3.0`) to the first grid step at or past that value; adds `"detectedStep"`, `"anchored"`, `"anchorValue"`; never adds a word, never moves windows |
| `STEMLyapunovSpectrum[step, x0, n, dt, "Frame" -> Q0]` | Lyapunov exponents by Benettin's method: `step[x]` returns `{xNext, J}` for one step of length dt; tangent vectors mapped by J and re-orthonormalised by QR every step, logs of the R diagonal summed over n steps. Model-agnostic and for any dimension (tested on constant 2x2 and 3x3 matrices; oscillator uses it with 2 vectors, lorenz with 3). Returns `"exponents"`, `"state"`, `"sumLogDet"` and `"frame"` (the final tangent vectors as columns). Option `"Frame"` (default: the identity, the result before the option existed) starts from a given orthogonal matrix: pass the `"frame"` of a first call over the transient. Needed where the identity is special: at the Lorenz origin (rho < 1) the z axis and the x-y plane are invariant, and from the identity the averages were 0.012 (rho = 0.9) to 0.2 (rho = 0) off after 1000 time units |
| `STEMMixAnnouncements[left, right, plan, stepTimes, sr, opts]` | Speaks the plan into the buffers (centred, `"Delay"` 0.15 s after the step, notes ducked to `"Duck"` 0.35 with 20 ms ramps, never overlapping: a word waits for the previous one plus `"Gap"` 0.15 s, and is dropped if it would pass the end) |


---

### tones.wl — Glide tones for divergence and Lyapunov modes

dynamical/'s lyapunov and divergence tones, shared with oscillator/'s
modes of the same names (dynamical's WAVs are byte-identical after the
move).

| Symbol | Purpose |
|---|---|
| `STEMLyapunovTones[lams, durSec, refHz, octavesPerUnit, sr]` | The λ tone (refHz·2^(λ·octavesPerUnit), harmonics 1, 0.25, 0.12, A-weighted level via `LyapunovLoudnessGain`) gliding through `lams` at equal steps over durSec, plus the reference sine at refHz; `<\|"mono", "gain", "freq"\|>` |
| `LyapunovToneHz`, `AWeightingResponse`, `LyapunovLoudnessGain`, `LyapunovHarmonicClearance`, `LyapunovPerSample`, `LyapunovEdgeFade` | The pieces of it; `LyapunovHarmonicClearance[floor, octavesPerUnit]` gives each harmonic's distance in semitones from the reference at the floor (≤ 0: it passes through the reference and beats like a zero crossing) |
| `STEMSeparationHz[sep, delta, top, floor]` | The separation voice's pitch: delta at 220 Hz, `top` two octaves higher, linear in Log10 (dynamical: top 1; oscillator: top π) |
| `STEMSeparationTone[seps, delta, top, floor, noteDuration, nSamples, sr]` | That voice as a gliding tone of odd harmonics, one separation per note, interpolated between notes |


---

### runapp.wl — Run an app's main.wl in this kernel

The in-process pattern of `demo.wl`, for scripts that run several apps or
presets: experiments.wl files and `tools/smoke_test.wl`. No child
wolframscript is started, so there is no shell string to quote (paths with
spaces work) and no second kernel licence.

#### `STEMRunApp[appDir_String, args_List, opts]`
`Block`s the app's top-level globals, sets `$ScriptCommandLine` to
`{main.wl, "--", args...}`, catches `Exit[]`/`Quit[]`, and `Get`s the script.
Options: `"TimeLimit"` (seconds, default `Infinity`), `"Silent"` (`True` sends
the app's console to a temporary file returned as `"log"`), `"Script"`
(default `"main.wl"`; `"demo.wl"` for the demo), `"RequireWAV"` (default
`True`), `"LogFile"` (a path: the app's console output and its messages are
written there through the `"STEMFlushed"` stream method, one flush per write,
so the log is complete up to the last line even if the kernel dies; the file
is kept). Returns `<|"status", "seconds", "exitCode", "messages", "newFiles",
"wavs", "log", "gifFailures"|>`; `newFiles` are the files in `appDir/output` the run created
or rewrote (compared with a snapshot taken before it). Status: `"OK"`,
`"MESSAGES"` (audio written, Wolfram messages issued), `"FAIL"` (no new WAV,
aborted, or `Exit[n]` with n not 0), `"TIMEOUT"`, `"EXIT0"` (ended with
`Exit[0]` before writing audio, as `--config-dump` does).

#### `STEMRunExperiments[appDir_String, runs_List]`
`runs` is a list of `{label, args}`. Runs each with `STEMRunApp` (app output
stays on the console) and prints one self-contained sentence per run, then a
summary sentence. Returns 0 if every run is `OK`, `MESSAGES` or `EXIT0`,
else 1; experiments.wl files end with `Exit[STEMRunExperiments[...]]`.
---

### scales.wl — Musical pitch mapping

#### `$StemSampleRate`
Integer constant `44100`. Standard CD sample rate used as the default throughout
the library. Pass explicitly to `StemSynthNote` / `ExportAudioBuffer` only when
you need a different rate.

#### `$StemScales`
Association mapping scale names to two-octave semitone-offset lists:

| Key | Intervals |
|---|---|
| `"MinorPentatonic"` | 0 3 5 7 10 12 15 17 19 22 |
| `"MajorPentatonic"` | 0 2 4 7 9 12 14 16 19 21 |
| `"Major"` | 0 2 4 5 7 9 11 12 14 16 |
| `"Minor"` | 0 2 3 5 7 8 10 12 14 15 |
| `"WholeTone"` | 0 2 4 6 8 10 12 14 16 18 |
| `"Phrygian"` | 0 1 3 5 7 8 10 12 13 15 |

Access with `$StemScales["Minor"]`. Pass the resulting list to `ScaleLookup`.

#### `SemitoneToHz[semitones_?NumericQ, rootHz_?NumericQ]`
Converts a semitone offset above `rootHz` to a frequency using equal temperament.

```wolfram
SemitoneToHz[12, 261.63]   (* one octave above middle C → 523.26 Hz *)
```

#### `ScaleLookup[value, lo, hi, scale, rootHz]`
Maps a scalar data value in `[lo, hi]` to a frequency from `scale`.

| Argument | Type | Description |
|---|---|---|
| `value` | `NumericQ` | Data value to sonify |
| `lo` | `NumericQ` | Minimum expected value → scale degree 1 |
| `hi` | `NumericQ` | Maximum expected value → scale degree n |
| `scale` | `List` | Semitone-offset list, e.g. `$StemScales["Minor"]` |
| `rootHz` | `NumericQ` | Frequency of scale degree 1 in Hz |

Uses `Rescale → Round → Clip` internally; values outside `[lo, hi]` clamp to the
nearest endpoint rather than erroring.

```wolfram
ScaleLookup[0.3, -1.0, 1.0, $StemScales["MinorPentatonic"], 220.0]
```

---

### synth.wl — PCM waveform synthesis

#### `StemSynthNote[freq, dur, vol, harmonics, decayFrac, sr]`

| Argument | Default | Description |
|---|---|---|
| `freq` | — | Frequency in Hz |
| `dur` | — | Duration in seconds |
| `vol` | — | Peak amplitude 0.0–1.0 |
| `harmonics` | `{1.0}` | Relative amplitudes of partials 1, 2, 3, … |
| `decayFrac` | `0.5` | Envelope time constant as fraction of `dur` |
| `sr` | `44100` | Sample rate in Hz |

Generates exponential-decay additive-sine PCM. Returns a `List` of real samples
in roughly `[-vol, vol]`. Partial amplitudes are normalised so the sum of
`Abs[harmonics]` never exceeds `vol`.

Common `harmonics` presets used by the projects:

```wolfram
{1.0}                           (* pure sine — pendulum *)
{1.0, 0.35, 0.12}               (* warm bell — lorenz *)
{1.0, 0.35, 0.10}               (* warm bell — safe asteroids *)
{1.0, 0.30, 0.20, 0.25, 0.15}  (* bright/harsh — hazardous asteroids *)
```

#### `NormalizeBuffer[buffer_List, ceiling_:0.95]`
Scales `buffer` so its peak absolute value does not exceed `ceiling`. Returns
the buffer unchanged if it is already within range. Apply after mixing multiple
notes before passing to `ExportAudioBuffer`.

```wolfram
audio = NormalizeBuffer[Total[notes]];
```

#### `MeasureIntegratedLoudness[channels_List, sr_]` / `MeasureIntegratedLoudness[audio_Audio]`
Integrated loudness in LUFS per ITU-R BS.1770-4, written out step by step
(it does not use `AudioLoudness`): K-weighting re-derived for the sample
rate (`KWeightingCoefficients`, reproduces the published 48 kHz coefficients
to 1e-12; `KWeight` applies the two biquads), complete 400 ms blocks every
100 ms from the first sample (`BlockMeanSquares`), channel weight 1 for L/R,
absolute gate -70 LUFS, relative gate -10 LU below the mean power of the
absolute-gated blocks. `channels` is `{left, right}` or one sample list.
Returns `-Infinity` for silence or audio shorter than 400 ms.

Verified against analytic signals in `tests/test_loudness.wl` (full-scale
997 Hz stereo = +0.0028 LUFS at 44.1 kHz, 0.0000 at 48 kHz; gated on/off and
two-level signals to 1e-4). The previous version used
`AudioLoudness["EBUMomentary"]`, which adds zero-padded partial blocks at
both ends and was unstable on sparse files (0.6-2.1 LU off on several);
see `VERIFICATION_loudness_limiter.md`. pyloudnorm reads about 0.045 LU
lower than this meter on everything (its K-weighting uses rounded
parameters: at 48 kHz it reads -0.041 for the 0.000 calibration sine), and
up to 1.2 LU higher on short files whose loudest part is in the last
400 ms, because it counts one extra, incomplete block.

#### `NormalizeToLoudness[buffer, targetLUFS_:-17.0, peakCeiling_:0.97, sr_:44100]`
Scales `buffer` (`{left, right}` or one list) to `targetLUFS` by the meter
above, then scales down if the peak would exceed `peakCeiling` (a backstop:
a signal with a large crest factor ends up below the target). Used at every
app's final export.

#### Peak limiter (opt-in): `audio.limiter`
An app enables it in its `config.json`; `RenderAudio` (the
`SonifyTrajectory` path) reads it, and apps that call `NormalizeToLoudness`
themselves can call `LimitedNormalizeToLoudness` with
`LimiterSettings[cfg]`.

```json
"audio": { "limiter": { "enabled": true, "modes": ["l4"],
                         "ceiling_dbfs": -1.0, "attack_ms": 5, "release_ms": 50 } }
```

- `enabled` (default `false`): off means the exact previous code path,
  so output is byte-identical (verified with a fixed random seed).
- `ceiling_dbfs` (-1.0), `attack_ms` (5), `release_ms` (50).
- `modes` (optional): the `simulation.mode` values it applies to; without it,
  every mode.

`LimiterSettings[cfg]` returns the settings or `None`.
`PeakLimit[channels, sr, ceilingDB, attackMs, releaseMs]` is a linked
stereo look-ahead limiter: required gain = min(1, ceiling / peak), held at
its minimum over the next attack window, averaged over the attack window
(so the gain is fully reduced when the peak arrives and the output never
exceeds the ceiling), then a one-pole release. Returns `<|"data", "gain",
"maxReductionDB"|>`. `LimitedNormalizeToLoudness[buffer, target, peakCeiling,
sr, settings]` scales to the target, limits, re-measures and corrects the
gain until the limited result is within 0.02 LU of the target (at most 12
passes), and records `$StemLastLimiter` (`ceilingDB`, `attackMs`,
`releaseMs`, `maxReductionDB`, `passes`, `lufs`, `gain`) for the app to
report. Limiting reduces the prominence of whatever sits on the loudest
peaks relative to the rest of the file (lorenz's loudest apex events, measured
when they were 880 Hz sine bursts: 8-10 dB), while their level relative to the sound around them is kept
(linked gain).

#### `ExportAudioBuffer[buffer_List, filePath_String, sr_Integer:44100]`
Wraps `buffer` in `Sound[SampledSoundList[buffer, sr]]` and writes a WAV file.
Returns `filePath`. Creates the output directory if necessary.

`SampledSoundList` is used deliberately instead of `Audio[]` because it works
correctly in headless `wolframscript` sessions on all supported platforms — see
the **VoiceOver / terminal context** section below.

```wolfram
ExportAudioBuffer[audio, "output/audio.wav"]
```

---

### export.wl — CSV and GIF export

#### `ExportCSV[rows_List, filePath_String]`
Writes a list of lists (first element is the header row) to a CSV file.
Creates the output directory if needed. Returns `filePath`.

```wolfram
ExportCSV[
  {{"time", "angle"}, {0.0, 0.4}, {0.01, 0.39}},
  "output/results.csv"
]
```

#### GIF/WAV timing — why there is a plan

GIF frame delays are stored as **whole centiseconds**. A requested rate such as
4.6078 fps (0.217 s) is written as 0.22 s, so a frame count derived from the
requested rate plays for longer or shorter than the audio: before this helper
existed the drift was 0.4–1.4 % (dynamical iterate: GIF 33.000 s vs WAV
32.553 s; lorenz: GIF 40.5 s vs WAV 40.0 s). Every app therefore chooses its
frame delay and frame count through `GIFFramePlan` and exports with
`ExportGIF[frames, path, plan]`, and its `main.wl` calls `SyncWAVToGIF` once
both files exist.

#### `GIFFramePlan[audioDuration, desiredFps, opts]`
Clamps `desiredFps` (`"MinFps"`/`"MaxFps"`, default 2–30), rounds the frame
delay to whole centiseconds, then derives the frame count as
`Round[audioDuration / delay]`, so the GIF plays within half a frame delay of
the audio. `"MinFrames"`/`"MaxFrames"` (default 2 / ∞) bound the count; when a
bound applies the delay is recomputed from the bounded count instead.
`"FrameCount" -> n` fixes the count (for frames set by the data at a fixed rate,
e.g. pendulum's 25 fps sampling). Returns
`<|"FrameCount", "DelayCentiseconds", "FrameDelay", "FrameRate", "GIFDuration",
"AudioDuration", "Difference"|>`. Round rates (2 fps, 10 fps, 25 fps) give the
same count and delay as `Round[fps * duration]` always did.

```wolfram
plan = GIFFramePlan[32.5533, 150 / 32.5533];
(* <|"FrameCount" -> 148, "DelayCentiseconds" -> 22, "GIFDuration" -> 32.56, ...|> *)
```

#### `$STEMImageResolution`, `STEMRasterize[expr]`, `ExportPNG[filePath, expr]`
Every GIF frame and PNG is rasterised at an explicit `$STEMImageResolution`
(144 dpi), so a `Graphics` with `ImageSize -> w` is `2w` pixels wide on every
platform. Without it the pixel size follows the host's backing scale (2x on a
Retina Mac, typically 1x on Windows and Linux). On the Mac, 144 dpi gives
exactly the pixels `Export` produced before (identical pixel data).
`STEMRasterize` passes an `Image` through unchanged and rasterises anything
else; `ExportPNG` rasterises, creates the directory and returns `filePath`.
Apps must export PNGs with `ExportPNG`, never `Export[path, graphics, "PNG"]`.

#### `ExportGIF[frames_List, filePath_String, plan_Association]`
#### `ExportGIF[frames_List, filePath_String, frameRate_:25]`
Exports a list of `Graphics` (or `GraphicsGrid`, or `Image`) objects as a
looping animated GIF, each frame through `STEMRasterize`. Creates the output
directory if needed. Returns `filePath`, or `$Failed` if the GIF was not
written. `AnimationRepetitions -> Infinity` is always set.

**Chunked export.** Export holds every frame's quantised index data as
integer lists while it builds a GIF, so its memory grows with the frame
count: pendulum's 500-frame GIF peaked at 10.3 GB resident, dynamical
lyapunov's at 12.8 GB. `ExportGIF` therefore rasterises and exports the
frames in chunks of at most `$STEMGIFChunkPixels` pixels (24 million) and
splices the chunk files (header of the first, frame blocks of all, one
trailer). Every frame has its own colour table, so the result is
byte-identical to a single `Export`; peaks are now 0.6 to 0.8 GB
(docs/VERIFICATION_gif_memory.md). Frames of different sizes, or a header
that differs between chunks, fall back to the single `Export`, as do the
legacy numeric frame-rate form and lists that fit in one chunk.

**A failed export is reported, not fatal.** If `Export` returns `$Failed`,
writes no file, or writes a file without a GIF header (Wolfram Engine 15.0.0
on Linux has raised `Export::fmterr` "Invalid GIF format." intermittently),
`ExportGIF` prints one sentence (`[GIF FAILED]`, the app, the file, frame
count, pixel size and first Wolfram message), appends the path to
`$STEMGIFFailures` (and the messages to `$STEMGIFFailureMessages`) and
returns `$Failed`. Export reduces any failure of the GIF library to
`Export::fmterr`; while `ExportGIF` runs, a temporary rule on
`GIFTools`GIFWrite` records what the library returned, and the sentence adds
it ("The GIF library reported: ..."). For that path `STEMDescribeGIF` prints "not written" and
`SyncWAVToGIF` prints one "sync skipped" sentence and leaves the WAV alone,
so the app still writes its WAV and loudness line. `STEMExitStatus[]`, the
last line of every `main.wl`, then exits with code 2 (not inside demo.wl,
which sets `$STEMInHostRun` and reports the run as `NO GIF`). `STEMRunApp`
resets both lists per run and reports `GIF FAILED`, with the WAV listed.

**`STEM_GIF_DIAG=1`** prints one diagnostic line before every export (free
space in `$TemporaryDirectory` and in the output directory, `MemoryInUse`,
`MemoryAvailable`, frame count, `ByteCount` of the rasterised frame list,
the open-file limit) and, after a failure, retries once after a 2 s pause and
says whether the retry wrote the GIF. The retry is a diagnostic: the export
still counts as failed. See docs/VERIFICATION_linux_gif.md.

The plan form writes every frame with the plan's whole-centisecond delay and
prints a warning line if the frame list's length differs from the plan's count.
The legacy numeric form rounds `1/frameRate` to whole centiseconds explicitly;
no app uses it any more.

#### `GIFFrameDelays[gifPath_String]`
The frame delays (seconds) stored in a GIF file, read from its Graphic Control
Extension blocks. Same values as `Import[gifPath, "DisplayDurations"]`, in
milliseconds rather than seconds for long GIFs.

#### `WAVDuration[wavPath_String]`
Duration of a PCM WAV file in seconds, read from its header.

#### `PadWAVWithSilence[wavPath_String, targetSeconds_?NumericQ]`
Appends silence so the file lasts `targetSeconds`; never trims. Returns the
seconds added.

#### `SyncWAVToGIF[gifPath, wavPath, opts]`
Call once both files are written. Measures both files; if the GIF plays longer
than the audio by more than one frame delay, pads the WAV with silence to the
GIF's duration (this project pads audio, never trims it); then prints one
sentence with the values actually written:

```
  GIF/WAV sync: the GIF has 148 frames of 0.22 s each and plays for 32.56 s, the WAV plays for 32.553 s, and the GIF is 0.007 s longer than the WAV.
```

`"IntroSeconds"`/`"OutroSeconds"` (default 0) are for the apps whose GIF is
deliberately timed to the sonified section between a spoken intro and outro
(`clt`, `quantum_tunnelling`, `resonance`, `scattering`); the comparison then
uses that section, and padding is skipped (with a warning line) when there is an
outro. Returns an Association of the measured values.

---

### hilbert.wl — Hilbert curve spatial traversal

#### `HilbertTraversalOrder[n_Integer]`
Returns the list of `{col, row}` pixel coordinates (1-based) visited by the
Hilbert curve for a `2^n × 2^n` grid, in traversal order — the standard
`d2xy` bijection, the same one `HilbertCurve[n, 2]` represents geometrically.
Result has `4^n` pairs, each component in `1..2^n`, covering every cell
exactly once.

Used to turn a 2D field (an image, a lattice snapshot, a sky map) into a
1D sequence for sonification while preserving spatial locality — nearby
cells in the grid end up nearby in the traversal, so nearby cells sound
close together in time. Used by `images/`, `mandelbrot/`, `montecarlo/`,
`cosmology/`, and `hydrogen/`.

```wolfram
order = HilbertTraversalOrder[6];   (* 64x64 grid, 4096 cells *)
values = grid[[#[[2]], #[[1]]]] & /@ order   (* sample the grid in traversal order *)
```

---

### platform.wl — The operating system line in reports

#### `STEMPlatformDescription[]`
One human-readable string for the platform, computed once per kernel and
printed by `demo.wl` (System section) and `tools/smoke_test.wl` (environment
block). Never "Windows NT" and never a bare version number; the architecture
is `$ProcessorType`, the engine's. On Windows the host's architecture is
read as well; when it differs from the engine's, the line names both:
`Windows 11 25H2 (build 26200), host ARM64, Wolfram Engine x86-64 under
emulation`. That form, and the registry read behind it, are unit-tested
from fixed inputs only, not yet run on Windows.

| Platform | Source | Example |
|---|---|---|
| macOS | `sw_vers -productVersion`; major 26 Tahoe, 15 Sequoia, 14 Sonoma, others without a name | `macOS 26.7.1 (Tahoe) on ARM64` |
| Windows | registry `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion` (`CurrentBuildNumber`, `DisplayVersion`, else `ReleaseId`) and the host's `PROCESSOR_ARCHITECTURE` from the machine-wide environment key, via PowerShell, `cmd /c ver` for the build if that fails; build >= 22000 is Windows 11, 10240-19045 Windows 10 | `Windows 11 25H2 (build 26200) on x86-64` |
| Linux | `PRETTY_NAME` from `/etc/os-release`, `uname -r` | `Ubuntu 24.04.1 LTS, kernel 6.8.0-45-generic, on x86-64` |

The strings are built by pure helpers (`STEMMacPlatformString[version, arch]`,
`STEMWindowsProduct[build]`, `STEMWindowsArchName[name]`,
`STEMWindowsPlatformString[build, displayVersion, arch, hostArch]`, `STEMLinuxPlatformString[prettyName, kernel, arch]`,
`STEMOsReleasePrettyName[text]`), tested with fixed inputs in
`tests/test_platform.wl`.

---

### config.wl — 4-layer configuration merge

All projects call `LoadConfig` at startup to produce a single merged
`Association` that subsequent code reads via `GetCfg`.

Merge order (each layer wins over the previous):

```
$HardcodedDefaults
  → config/config.json      (root-level shared overrides)
  → <app>/config.json       (app-specific defaults)
  → CLI --key=value args    (runtime overrides)
```

#### `$HardcodedDefaults`
Base Association with safe values for every known key. Apps that want a key
to exist regardless of whether their config.json is present rely on this layer.

#### `LoadConfig[appName_String, cliArgs_List]`
Performs the four-layer merge. `appName` is used to resolve
`<app>/config.json`. `cliArgs` is typically `Rest[$ScriptCommandLine]` (drop
the script path). If `"--config-dump"` is in `cliArgs`, prints the merged
config as a JSON string and exits.

```wolfram
cfg = LoadConfig["pendulum", Rest[$ScriptCommandLine]];
```

#### `DeepMerge[base_Association, override_Association]`
Recursively merges two Associations. Nested keys in `override` replace the
corresponding keys in `base`; keys absent from `override` are kept from
`base`. Use this in experiments.wl to apply a preset config on top of the
default config.

```wolfram
cfg = DeepMerge[cfg, <|"simulation" -> <|"mode" -> "double"|>|>];
```

#### `GetCfg[cfg_Association, keyPath_List, default_]`
Safe nested lookup. `keyPath` is a list of string keys. Returns `default` if
any key in the path is absent.

```wolfram
nSteps = GetCfg[cfg, {"simulation", "simple", "steps"}, 1000];
scale  = GetCfg[cfg, {"sonification", "scale"}, "MinorPentatonic"];
```

#### `STEMRunSeed[cfg_Association, default_Integer:1]`
The run's random seed: `simulation.seed`, or `default` when the key is absent.
Prints `  Random seed: n` and returns `n`; it does not seed anything itself,
so stem-core keeps no global random state. `0` means unseeded: a seed is
drawn from the clock inside `BlockRandom`, printed with the option that
repeats the run (`--simulation.seed=<n>`), and returned. A value that is not
a whole number ≥ 0 prints a `[WARNING]` and gives `default`.

```wolfram
STEMHeading["Hydrogen Atom: " <> Capitalize[mode]];
runSeed = STEMRunSeed[cfg, 1];
SeedRandom[runSeed];          (* once, before the run's first draw *)
```

Apps whose library reads the seed from `cfg` (scattering, bell, fluid) merge
the returned value back (`cfg = DeepMerge[cfg, <|"simulation" -> <|"seed" ->
runSeed|>|>]`), so a drawn seed reaches them too. Library functions that need
the same draws more than once take the seed as an argument and draw inside
`BlockRandom[SeedRandom[seed]; ...]`. The only stem-core code that draws from
the run's stream is `MotionLayer` (the roughness noise).

#### `ParseCliOverrides[args_List]`
Converts `--key=value` and `--section.key=value` strings into a nested
Association ready for `DeepMerge`. Value coercion:
- `"true"` / `"false"` → `True` / `False`
- numeric strings (including negative, e.g. `"-30"`) → number via `ToExpression`
- a JSON array, e.g. `["H","X"]` or `[1,0.0,0.0]` → a real WL `List`, via
  `ImportString[..., "RawJSON"]` (same syntax `config.json`'s own
  array-valued keys use, so a value overriding a list-valued key round-trips
  through the same syntax whether it's set in the file or on the CLI).
  Anything between `[` and `]` that isn't valid JSON falls back to a plain
  string rather than erroring.
- everything else → string

Bare flags without `=` (other than `--config-dump`) print a `[WARNING]` line
but are otherwise ignored; apps that recognise bare flags should strip them
from `cliArgs` before calling `LoadConfig`.

Shell quoting note: `[` and `]` are glob characters in most shells, so a
list-valued override needs quoting, e.g.
`--simulation.qubit.gate_sequence='["H","X"]'` (single quotes prevent the
shell from expanding or eating the brackets before Wolfram ever sees them).

```wolfram
(* --simulation.simple.angle_deg=-30  →  <|"simulation"→<|"simple"→<|"angle_deg"→-30|>|>|> *)
overrides = ParseCliOverrides[Rest[$ScriptCommandLine]];
```

---

### sonification.wl — Three-layer audio pipeline

Converts any numeric trajectory into a stereo WAV file through three
independent mixing layers. Apps that need standard behavior call
`SonifyTrajectory`; apps that need custom mixing (e.g. pendulum, which mixes
two bobs) call the individual layer functions directly.

**Trajectory format**: `n × 5` real matrix with columns
`{t, x, y, z, speed}`. `t` is time, `x` controls pan, `speed` controls pitch.
`y` and `z` are available to event detectors.

#### `SonifyTrajectory[traj, cfg, outPath, eventTypes]`
Single entry point. Runs `SpatialLayer`, `MotionLayer`, `EventLayer`, and
`MixLayers`, then calls `RenderAudio` to write the WAV.

| Argument | Type | Description |
|---|---|---|
| `traj` | `MatrixQ` | `n × 5` trajectory matrix |
| `cfg` | `Association` | Merged config (must contain `"sonification"` key) |
| `outPath` | `String` | Output file path, e.g. `"output/audio.wav"` |
| `eventTypes` | `List` | Which events to accent, e.g. `{"apex", "crossing"}` |

```wolfram
SonifyTrajectory[traj, cfg, FileNameJoin[{$outDir, "audio.wav"}], {"apex"}];
```

#### `SpatialLayer[traj, cfg]`
Maps the `x` column of `traj` to stereo pan. Returns
`<|"left" → buffer, "right" → buffer|>`.

#### `MotionLayer[traj, cfg]`
Maps the `speed` column to musical pitch via `ScaleLookup`. Returns
`<|"buffer" → samples|>`.

#### `EventLayer[traj, cfg, eventTypes]`
Detects labelled events in the trajectory (apex, zero-crossing, etc.) and
inserts brief markers. Returns `<|"audio" → samples, "events" → {{t, type,
intensity}, …} (marked), "detected" → {…} (all), "sr" → sr|>`. Recognised event type strings:
- `"apex"`: local maxima of `|y|` above half its maximum; intensity
  rescaled from `|y|`.
- `"crossing"`: `x` changes sign; intensity 0.6.
- `"approach"` (since 2026-12-15; asteroids): local minima of the distance
  to the origin, `Norm[{x, y, z}]`, or `|column|` when
  `sonification.events.approach_axis` is `"x"`, `"y"` or `"z"`. A minimum
  is strict, or an endpoint lower than its one neighbour (a trajectory that
  closes in until it ends has its closest approach at the end), and must lie
  in the closer half of the range. Intensity 1 at the closest point, 0.5 at
  the half-range threshold. Before that date the type was accepted and
  never detected.

Each marker is a 40 ms band-limited noise click (decay
e^(-8 i / len), peak 0.5 × intensity): apex 2.8–5.6 kHz, crossing
0.7–1.4 kHz (approach 1.4–2.8 kHz). Noise, because every data tone in the
project is a sine, so a marker cannot be heard as data and does not share a
pitch with dynamical's, oscillator's or henon's bifurcation markers
(880/660/528/440 Hz). Until v1.8 they were sine bursts at 880 Hz (apex) and
440 Hz (crossing). The noise comes from a fixed local stream
(`BlockRandom`), so every burst of a type is identical and the run's seeded
stream is untouched.

**Timing.** Events are placed the way `SpatialLayer` and `MotionLayer`
place the trajectory: its time span `First[t]..Last[t]` is stretched over
samples 1..n of the audio (`sonification.duration`), whatever units `t` is
in (henon: iterations 0..2000 over 10 s).
- A burst that would run past the end is moved back so it ends on the last
  sample; an event at the very end of the span (asteroids' closest
  approach) is heard whole.
- Until 2026-12-16 an event went to `t / duration` in the trajectory's own
  time, so where span and audio differed most events fell past the end and
  were dropped (henon 728 of 732, brownian 151 of 159, lagrange l4 5 of 8,
  qubit 4 of 4; `docs/VERIFICATION_event_timing.md`).

**Density cap.** Every detected event is marked unless
`sonification.events.max_events` caps them (default 0 = no cap; henon and
brownian set it in their config.json, 24 and 12). With more events than
the cap, `EventCap` spreads the marks over the whole sonified span:
- The span is cut into `max_events` equal windows. Walking them in time
  order, each keeps its strongest event that is at least
  `sonification.events.min_spacing_seconds` (default 0.25) after the last
  mark (equal intensities: the one nearest the window's centre).
- Windows with no event leave marks over; each goes to the event farthest
  from all marks so far, if it is at least the spacing from every one
  (equal distances: the stronger). Fewer than `max_events` are marked only
  when no further event fits (brownian: 11 of 12).
- The first cap (2026-12-16, same day) kept the strongest overall, with a
  default of 24: brownian's marks all fell in the last 2.2 s, its farthest
  excursions, and lorenz, pendulum and primes lost marks. Both changed.
- `EventLayer` prints `  Events: n detected, m marked.` (not when
  `eventTypes` is `{}`), and returns `"events"` (the marked ones, in time
  order) and `"detected"` (all of them).

#### `MixLayers[spatial, motion, event, cfg]`
Combines the three layer outputs into a stereo matrix. Returns a
`2 × n_samples` matrix.

#### `RenderAudio[stereoData, cfg, outPath]`
Normalises `stereoData` and writes it as a WAV file via `ExportAudioBuffer`.
Returns `outPath`.

---

## Test harness (`tests/harness.wl`)

A test file run with `wolframscript -file` used to exit 0 whenever it
stopped before its footer (`If[failed > 0, Exit[1], Exit[0]]`): a syntax
error skips the rest of the file silently, and an `Abort[]` or an
uncaught `Throw` ends the script the same way. `$Epilog` is not run at
the end of a `-file` script, so no footer or exit hook can catch it.
Every test file (39) therefore starts with

```wolfram
Get[FileNameJoin[{DirectoryName[$InputFileName], "..", "..", "stem-core", "tests", "harness.wl"}]];
STEMTestGuard[];
```

(`"harness.wl"` alone for the files in `stem-core/tests/`).
`STEMTestGuard[]` reads the whole file again with `Get` inside
`CheckAbort` and `Catch`; the footer's `Exit` ends the run with its own
code (wolframscript's `Exit` is a tagged `Throw[wsExitCode[n]]`, which
the guard passes on). If `Get` returns instead, one `[FAIL]` sentence
names the cause (a syntax error, an abort, an uncaught `Throw[...]`, or
the end of the file without an `Exit`) and the run exits 1. Proven with
a deliberately broken copy of `oscillator/tests/test_oscillator.wl`
(exit 1; the same file without the guard: exit 0). New test files take
the same two lines first.

## VoiceOver / terminal context

All output is file-based (CSV, GIF, WAV). The library contains no calls to
`CreateDialog`, `NotebookOpen`, `SystemOpen`, `AudioPlay`, `Dynamic`, or any
other GUI primitive, so it runs correctly in fully headless environments.

**Audio**: `ExportAudioBuffer` uses `SampledSoundList` rather than `Audio[]`.
On macOS builds of `wolframscript`, `Audio[]` requires a display context and
silently produces a broken WAV in `--script` / non-interactive mode.
`SampledSoundList` inside a `Sound` object exports to WAV correctly regardless
of whether a display server is present.

**Accessibility**: the generated WAV files are plain PCM stereo/mono and play
correctly through VoiceOver-routed audio on macOS. No special AIFF or CoreAudio
metadata is embedded.

**Screen-reader output**: `accessibility.wl` provides `STEMHeading`, `STEMSection`,
`STEMBullet`, `STEMPrintN`, `STEMDescribeCSV`, `STEMDescribeWAV`, `STEMDescribeGIF`,
`STEMLoudnessLine`, `STEMTimingLine` and `STEMSay` — all guaranteed to emit exactly one complete stdout line, so
VoiceOver reads each item as a discrete unit. Set `STEM_SPEAK=1` in the shell
environment before running any project to also invoke `say` for `STEMSay` calls.
See `docs/voiceover-wolframscript-guide.md` for a full workflow walkthrough.

**Paths**: `EnsureDir` uses `CreateDirectory` (creates one level). If a project
nests outputs more than one directory deep below an existing root, each level
must exist or the project's `main.wl` must call `CreateDirectory` for the
intermediate levels before the first `Export*` call.

---

## Dependency graph

```
init.wl
 ├── utils.wl          (no deps)
 ├── scales.wl         (no deps)
 ├── synth.wl          ← utils.wl  (EnsureDir)
 ├── export.wl         ← utils.wl  (EnsureDir)
 ├── accessibility.wl  ← utils.wl  (FmtN)
 ├── speech.wl         ← accessibility.wl (STEMSay), utils.wl (FmtDec)
 ├── narration.wl      ← speech.wl (STEMSpeakToBuffer), synth.wl (NormalizeBuffer, NormalizeToLoudness), utils.wl (EnsureDir)
 ├── notes.wl          ← synth.wl (StemSynthNote), scales.wl (ScaleLookup)
 ├── bifurcation.wl    ← narration.wl (SpeakNarration)
 ├── tones.wl          (no deps)
 ├── runapp.wl         ← utils.wl (FmtDec)
 ├── hilbert.wl        (no deps)
 ├── platform.wl       (no deps)
 ├── config.wl         ← (self-contained; calls DeepMerge internally)
 └── sonification.wl   ← scales.wl (ScaleLookup), synth.wl (ExportAudioBuffer)
```

Projects may call any public symbol after loading `init.wl`. They must not
`Get` individual `src/` files directly, as load order is not guaranteed.
