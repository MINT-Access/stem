# trajectory/ — verification of the new app

Measured on 2026-12-17, macOS 26.7.3 on ARM64, Wolfram 15.0.1. Nothing is committed.

## Commands

```sh
wolframscript -file trajectory/main.wl                                   # voices, test signal
wolframscript -file trajectory/main.wl -- --simulation.mode=point
wolframscript -file trajectory/main.wl -- --simulation.trajectory.file=data/synthetic.csv --simulation.speech.language=de '--simulation.trajectory.columns=["t","y","x"]'
wolframscript -file trajectory/main.wl -- --simulation.mode=point --simulation.trajectory.file=<scratch>/frame_node12.rpt --simulation.trajectory.columns=1,2,3,4 --simulation.trajectory.units=mm
wolframscript -file trajectory/tests/test_trajectory.wl
wolframscript -file tools/smoke_test.wl -- --quick
```

WAV and GIF values were read back from the files with Python (`wave`, and the GIF's own frame blocks).

## Not run

- The full `demo.wl`. The `trajectory` entry was added to `$demoApps`, the listening guide and the play list, but `demo.wl --quick` (run by the smoke test) covers pendulum, dynamical, cellular and henon only, so the new entry has not been executed inside demo.wl.
- `trajectory/experiments.wl` as a whole. Four of its five argument sets were run singly (the German run with two columns rather than three); `--sonification.seconds_per_second=2` was run only at 8 kHz in the tests (0.5).
- Windows and Linux. The English fallback for German narration there is tested through `TrajectoryNarrationVoice` with an empty voice list, not on those systems.
- Listening. Pitches were measured from the WAVs; nobody has listened to them.

## Test signal

- Rows: 3301, t = 0 to 33 s, step 0.01 s, columns t, x, y, z.
- Closed form against NDSolve of the oscillator equation: largest difference 2.1e-11 (probe), below 1e-8 (test).
- Reference peak, direction x: 1.569551 m at 13.2253 s.
- Reference peak, direction y: 1.883461 m at 14.1003 s.
- Reference peak, direction z: 0.941731 m at 14.9753 s.
- `trajectory/data/synthetic.csv`: 164110 bytes, 3301 rows, the same SHA-1 after three default runs (c168c605…).
- CSV read back against the generated table: largest difference 5.0e-11 (10 decimals written).

## Checks on the test signal (voices and point runs, same values)

- Summary line: `Checks: 1[PASS] 2[PASS] 3[PASS] 4[PASS] 5[PASS] 6[PASS]`, exit code 0, both modes.
- Check 1, x: 1.569551 m at 13.2253 s; relative difference 3.73e-8 (tolerance 1e-3); time difference 1.06e-6 s (tolerance 0.01 s).
- Check 1, y: 1.883461 m at 14.1003 s; relative difference 3.27e-9; time difference 2.97e-6 s.
- Check 1, z: 0.941731 m at 14.9753 s; relative difference 3.74e-8; time difference 1.06e-6 s.
- Check 2, x: period 3.50438 s from 10 zero crossings; 0.125 % from 3.5 s (tolerance 2 %).
- Check 2, y: period 3.50438 s from 11 zero crossings; 0.125 %.
- Check 2, z: period 3.50438 s from 10 zero crossings; 0.125 %.
- Check 2: the measured value is the damped period 3.50438 s, to 1e-5 s.
- Check 3, x: damping ratio 0.05, decrement 0.314553, 11 extremes; relative difference 1.78e-9 (tolerance 10 %).
- Check 3, y: damping ratio 0.05, 10 extremes; relative difference 1.36e-8.
- Check 3, z: damping ratio 0.05, 11 extremes; relative difference 1.12e-9.
- Check 4, y behind x: 0.87418 s against 0.875 s; 0.094 % (tolerance 5 %).
- Check 4, z behind x: 1.74929 s against 1.75 s; 0.041 %.
- Check 5: 3301 samples reproduced at their own times to 0 (tolerance 1e-9).
- Check 5: 2 file times fall on an audio sample; difference there 0.
- Check 6: three-block report, 12 significant digits, 3301 rows read back; largest difference 0 (tolerance 1e-9).
- Free decay taken from t = 14.75 s.

## voices mode, test signal

- Run time: 45.8 s (first run), 40.1 s inside the smoke test.
- WAV: 2 channels, 44100 Hz, 16 bit, 2845466 frames, 64.523 s.
- WAV parts: 20.67 s intro, 0.4 s pause, 33 s of tones from 21.07 s, 0.4 s pause, 10.05 s outro.
- GIF: 323 frames of 0.20 s, 64.6 s, 1200 × 760 px, 20.1 MB.
- GIF minus WAV: +0.077 s.
- Loudness: −17 LUFS integrated, peak −8.3 dBFS.
- CSV: 3301 rows, 8 columns (t, x, y, z, audio_time_s, pitch_hz_x, pitch_hz_y, pitch_hz_z).
- Scale M: 1.8835 m (common).
- Tone x: 134.3 to 392 Hz around 220 Hz, position −0.8.
- Tone y: 182.5 to 660 Hz around 330 Hz, position 0.
- Tone z: 327.2 to 622.3 Hz around 440 Hz, position +0.8.
- Spectral peaks at data t = 4 s (rest): 220.7, 328.4, 441.4 Hz (FFT bins of 5.4 Hz; expected 220, 330, 440).
- Spectral peaks at data t = 14.0 to 14.2 s: 226.1, 446.8, 656.8 Hz (CSV at 14.1 s: 226.3, 450.7, 660.0).
- Frame 180 of the GIF shows the cursor at t = 14.83 s; (180 − 0.5) × 0.2 − 21.07 = 14.83 s.
- SpatialLayer returns the pitch column it is given to 3.4e-13 Hz (probe, 1455300 samples).

## point mode, test signal

- Run time: 33.9 s.
- WAV: 2 channels, 44100 Hz, 16 bit, 2917780 frames, 66.163 s.
- WAV parts: 22.31 s intro, 0.4 s pause, 33 s of tone from 22.71 s, 0.4 s pause, 10.05 s outro.
- GIF: 331 frames of 0.20 s, 66.2 s, 1200 × 760 px, 20.6 MB.
- GIF minus WAV: +0.037 s.
- Loudness: −17 LUFS integrated, peak −5.02 dBFS.
- CSV: 3301 rows, 8 columns (t, x, y, z, audio_time_s, pan, pitch_hz, amplitude).
- Stereo position (x): −0.712 to +0.833.
- Pitch (y): 182.5 to 660 Hz around 330 Hz.
- Amplitude (z): 0.5 to 0.825.
- Clicks: 6 per direction, 18 in all.
- Spectral peak at data t = 4 s: 328.4 Hz (the voice and the reference tone, both at 330 Hz).
- Spectral peaks at data t = 14.0 to 14.2 s: 328.4 Hz (reference) and 656.8 Hz (voice).

## File inputs

- `data/synthetic.csv`, columns t, y, x: checks `1[INFO] 2[INFO] 3[INFO] 4[INFO] 5[PASS] 6[PASS]`, exit code 0.
- Same run: x lags y by −0.87418 s (x leads).
- Same run: free decay taken from t = 14.1003 s (the latest largest displacement).
- Abaqus report, three blocks of 1944, 1902 and 1922 rows on three different non-uniform time columns, 6 digits, values in mm: merged on the union, 5748 samples, 0 to 32.9769 s.
- Same run: time step from 5e-6 s to 0.0248 s, median 0.0049 s.
- Same run: peaks 1569.555, 1883.459, 941.730 mm at 13.2253, 14.1003, 14.9753 s.
- Same run: periods 3.50438, 3.5044, 3.50439 s; damping ratio 0.05 in each direction.
- Same run: lags 0.87426 s and 1.74919 s.
- Same run: check 5 difference 0; check 6 largest difference 2.65e-12; exit code 0.
- Column positions `1,2,3,4` on the command line were accepted.

## German narration (macOS)

- Console: "The German narration is spoken by Anna, chosen by name from the say command's German voices."
- stem-core's line: "Narration voice: Anna (de_DE) through the macOS say command".
- Intro 22.65 s, outro 11.99 s, WAV 68.44 s, GIF 68.4 s (342 frames), GIF minus WAV −0.042 s.
- Sentences: "Die Datei synthetic, eine CSV-Tabelle, enthält 2 Richtungen, y und x, über 33 Sekunden, in Metern." / "Die größte Auslenkung beträgt 1,88 Meter in Richtung y nach 14,1 Sekunden." / "Jede Richtung ist ein Ton, y links und x in der Mitte, und die Tonhöhe folgt der Auslenkung." / "Ende der Bewegung: Die dominante Periode beträgt 3,5 Sekunden, und jeder Ausschlag ist 27 Prozent kleiner als der vorige, ein Dämpfungsgrad von 0,05."

## Repeatability

- Two default runs (one alone, one inside the smoke test): the WAV, the GIF, the data CSV and `data/synthetic.csv` have the same SHA-1 each (5a23fd67…, 6dacef67…, 920396e0…, c168c605…).
- The app draws no random numbers that reach its output (MotionLayer's noise depth is 0), so it has no `simulation.seed`.

## Tests

- `trajectory/tests/test_trajectory.wl`: 131 passed, 0 failed, exit code 0, 5.5 s.
- By group: numbers 8, CSV 5, Abaqus reports 15, test-signal CSV 3, columns and times 8, resampling 7, test signal 7, analyses on the test signal 12, second oscillation 9, mappings 19, cursor 5, language and voice 11, sentences 19, config 3.
- First run of the test file: 126 passed, 5 failed. All five were faults in the tests (a `Table` over a triple, a rounding case, three tolerances tighter than the interpolation between samples allows); no app code changed for them.

## Smoke test, `--quick`

- Report: `smoke_test_MacOSX-ARM64_2026-12-17_1253.txt`, exit code 0.
- Line: `trajectory | voices | OK | 40.1 | 64.52 | -17 | -8.3 | 64.6 | 0.077 | 1200x760 | yes | -`.
- Summary: 8 of 8 apps wrote a WAV; every GIF export succeeded; demo.wl OK, 4/4 runs passed, no step skipped.
- Messages section: none.

## Found and fixed on the way

- `MotionLayer` raised `General::munfl` on the test signal, which is exactly at rest until 8 s (its spline of the speed underflows). `TrajectoryMotion` silences that one message; the envelope it belongs to is not used.
- `ExportCSV` put the fixed-notation numbers of `data/synthetic.csv` in quotes, and the first reader rejected them. The file is now written as text without quotes, and the reader accepts quoted fields.
- The report writer cut curve names longer than its column width; the column now widens.

## Decisions taken without asking

- `speech.language` is read as `simulation.speech.language`, beside `simulation.speech.voice`; the short path `speech.language` is read too.
- `point` with two directions: the task names brightness but not the direction that drives it. Direction 1 drives it (as well as the stereo position), and the loudness is constant.
- Pitch scale: one displacement M, the largest of all directions, moves any voice by an octave (`scale: "common"`); `"each"` is available.
- "Equal loudness" is A-weighted relative to 330 Hz (`equal_loudness: false` gives equal amplitudes).
- Stereo positions of the three voices are −0.8, 0, +0.8, not hard left and right.
- The intro has a third sentence that says the mapping, beyond what the task lists; it adds about 7 s.
- Clicks come only at extremes above half a direction's largest displacement; that is EventLayer's own threshold.
- GIF at 5 fps.
- Not updated: the root `README.md`, `docs/APPS.md`, `demo_html.wl` (they still say 33 apps).
