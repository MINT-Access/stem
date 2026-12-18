# Lorenz chaos modes — verification (task 2 of 2)

Four items: the divergence transient, the spoken words of the Lyapunov
sweep, a review of lorenz mode's apex markers and limiter, and three
presentation videos.
Measured on 2026-12-18.
Machine: macOS 26.7.3 (Tahoe) on ARM64.
Wolfram: 15.0.1 for Mac OS X ARM (64-bit).
Every kernel ran alone.
Nothing is committed.

## Summary

- **Divergence.** δ is now applied after a transient of 20 time units from (1, 1, 1).
  - The heard slope of `classic` is 0.8959 per time unit, 0.0097 below λ1 = 0.9056.
  - `close`: 0.973, 0.0674 above. `stable`: −0.1551, no growth.
  - The comparison is printed and spoken; it is not judged.
- **Lyapunov.** "chaos" is spoken at the first grid step where λ1 > 0.01, ρ = 23.8 in both presets.
  - "fixed points lose stability" is spoken at ρ_H: grid step 24.8 (sweep), 24.75 (talk).
- **lorenz mode.** Nothing changed; its WAV is byte-identical.
  - Apex clicks: 48, 48, 41, 41, 41, 86, 228 for default and the six presets; every detected apex is marked.
  - No click runs past the end and none is moved back.
  - The limiter rule fails for six of seven runs, as in task 1's table. Off is still right.
- **Videos.** Three 1920 × 1080 MP4s, 70.7 s, 109.5 s and 205.0 s, each at −17.00 LUFS, each title at 73 px.
- All six chaos runs: exit 0, checks 1–10 pass.
- Tests: `test_chaos.wl` 91 passed, `test_model.wl` 34 passed, `tools/tests/test_title_fit.wl` 17 passed.

## Decisions for you to confirm or change

1. **The heard slope is reported, not judged.**
   - One pair scatters by about 0.1 (task 1: 0.65 to 0.99 over 20 pairs).
   - Check 1 still judges the 20-pair mean, 0.8747.
2. **Check 2 now uses the stable preset's pair** (after the transient), not the pair from (1, 1, 1).
   - It measures 1e-6 → 1.97e-9, slope −0.1551. Before: 1e-6 → 2.12e-8, slope −0.1485.
3. **The comparison with λ1 is made only at ρ = 28.**
   - 0.9056 is that ρ's exponent. A custom ρ gets the slope without a reference.
4. **ρ_H has the 660 Hz marker**, the same as ρ = 1.
   - The task named the words, not the markers.
   - Reading: 660 Hz is a bifurcation of the fixed points, 440 Hz is chaos.
5. **The lyapunov outro is unchanged.**
   - It still says "the largest exponent first rose above zero at rho 23.8, against the Hopf value 24.74".
6. **The divergence narration is longer.**
   - `classic`: intro 21.86 s (was 18.19 s), outro 28.07 s (was 21.67 s), around 20 s of notes.
   - The intro names the transient; the outro gives the heard slope against λ1.
7. **The lyapunov video uses `sweep`** (ρ 0 to 30), not `talk`.
   - The title says "against ρ", and `sweep` shows all three words.
8. **The video tool decodes a UTF-8 title** (a change in `tools/`).
   - Without it "10⁻⁶" and "ρ" were drawn as their bytes.

## 1. Divergence: transient before δ

**Change.**
- New key `simulation.lorenz.divergence_transient`, default 20.0.
- One solution runs from (1, 1, 1) for that long (`LorenzTransientStart`).
- The point reached is solution A's start and t = 0; B starts δ higher in z.
- A transient of 0 gives task 1's pair and its intro wording.

**Start points after 20 time units.**
- ρ = 28: (13.7975, 12.958, 34.9057), on the attractor.
- ρ = 20: (−6.9144, −7.0723, 18.5405), 0.51 from the fixed point C−.

**Measured, with the transient (new) and without (task 1).**

| Preset | Exceeds 1 at | Exceeds 20 at | Slope | Peaks | Against λ1 = 0.9056 | Task 1 slope |
|---|---|---|---|---|---|---|
| classic (ρ 28, δ 1e-6) | t = 13.51 | t = 16.61 | 0.8959 | 17 | 0.0097 below (−1.1 %) | 0.5408 |
| close (ρ 28, δ 1e-9) | t = 19.8 | t = 23.485 | 0.973 | 46 | 0.0674 above (+7.4 %) | 0.6595 |
| stable (ρ 20, δ 1e-6) | never | never | −0.1551 | 40 | no growth | −0.1485 |

- **Other transients, classic:** 0.8603 (10), 0.8327 (15), 0.8959 (20), 0.9289 (25), 0.8394 (30), 0.8413 (40).
  - So 20 is not a tuned value: every one lies within 0.08 of λ1.
- **stable:** the largest distance is the starting 1e-6; it ends at 1.97e-9.
  - −0.1551 is the real part of the fixed point's slowest eigenvalue, −0.155.
- **Plateau:** 34.2 (classic), 35.9 (close); largest distance 49.2 and 47.9.
- A thousand times closer start delays the separation by 6.3 time units (was 9.6 off the attractor).

**Console line (classic).**

> The slope heard in this run, 0.8959 per time unit, is 0.0097 below the
> largest Lyapunov exponent lambda1 = 0.9056 (-1.1 percent).

**Spoken (classic).**
- Intro: "Both start at one, one, one and run together for 20 time units; then the audio begins, with the right one moved one millionth higher in z."
- Outro: "End of the run: the separation grew at 0.9 per time unit, against the largest Lyapunov exponent, 0.91, passed one at time 13.5 and reached 20, about the attractor's size, at time 16.6."
- The slope is spoken with two decimals, so 0.8959 is heard as "0.9".

**Outputs.**

| Preset | WAV | Intro / notes / outro | Marker at | Loudness, peak | GIF | Run time |
|---|---|---|---|---|---|---|
| classic | 70.73 s | 21.86 + 0.4 / 20 / 0.4 + 28.07 s | 30.57 s | −17.00 LUFS, −5.71 dBFS | 707 frames, 70.7 s, 0.035 s shorter | 50 s |
| close | 70.99 s | 21.86 + 0.4 / 20 / 0.4 + 28.33 s | 34.01 s | −17.00 LUFS, −5.42 dBFS | 710 frames, 71.0 s, 0.01 s longer | 49 s |
| stable | 61.54 s | 21.43 + 0.4 / 20 / 0.4 + 19.31 s | none | −17.00 LUFS, −4.94 dBFS | 615 frames, 61.5 s, 0.04 s shorter | 42 s |

- Separation tone: 213.9 to 880 Hz (classic), 215.6 to 880 Hz (close), 129.4 to 220 Hz (stable).
- CSV: 801 rows, 9 columns each; `t` counts from the moment δ is applied.

**Checks 1–2 (same in every divergence run).**
- Check 1 [PASS]: mean slope over 20 pairs 0.8747 (0.90 ± 0.1); unchanged.
- Check 2 [PASS]: at ρ = 20, after the transient, 1e-6 → 1.97e-9, slope −0.1551.

## 2. Lyapunov: three words

**Change.** `LorenzAnnouncementPlan[rhos, lambda1]` now takes the sweep's λ1.

| Word | Where | Marker |
|---|---|---|
| "fixed point exchange" | first grid step at or past ρ = 1 | 660 Hz |
| "chaos" | first grid step with λ1 > 0.01 | 440 Hz |
| "fixed points lose stability" | first grid step at or past ρ_H = 24.7368 | 660 Hz |

**Measured, seconds into the audio (marker, then word).**

| Preset | ρ = 1 | "chaos" | "fixed points lose stability" |
|---|---|---|---|
| sweep | step ρ = 1: 17.40 s, 17.55 s | step ρ = 23.8: 63.00 s, 63.15 s | step ρ = 24.8: 65.00 s, 65.15 s |
| talk | outside the range | step ρ = 23.8: 30.63 s, 30.78 s | step ρ = 24.75: 34.43 s, 34.58 s |

- In task 1 "chaos" came at 65.15 s (sweep) and 34.58 s (talk), 2.0 s and 3.8 s after the tone had jumped.
- It now comes 0.15 s after the jump, the word's fixed delay after its marker.
- No word was moved or dropped in either run.
- The GIF draws a dashed line at each of the three values.

**Edge cases (tested, not run as full sweeps).**
- λ1 never above 0.01: no "chaos". λ1 equal to 0.01 does not count.
- A grid that starts in chaos: "chaos" at its first step, nothing else.
- "chaos" and ρ_H on the same step: "chaos" first, the other word after it.

**Exponents and checks.** Unchanged: both CSVs are byte-identical to task 1's.
- Checks 3–6 pass in both presets, with task 1's values.
- sweep: 109.53 s WAV, −17.00 LUFS, peak −8.63 dBFS (was −8.80); GIF 219 frames, 109.5 s. Run time 159 s.
- talk: 89.55 s WAV, −17.00 LUFS, peak −7.15 dBFS (was −7.20); GIF 179 frames, 89.5 s. Run time 125 s.

**Maxima.** Not touched: WAV, GIF and CSV are byte-identical to task 1's. Run time 58 s.

## 3. lorenz mode: apex markers and the limiter rule

**Method.**
- A scratch script (not in the repo) repeated main.wl's lorenz branch for the default run and the six presets, seed 1.
- It called `SpatialLayer`, `MotionLayer`, `EventLayer` and `MixLayers`, then normalised the same buffer with and without the limiter.
- Both were written as 16-bit WAVs and those files were measured (stem-core meter).
- Cross-check: the script's unlimited default WAV has the same MD5 as `output/lorenz_audio.wav`.
- `EventLayer` has not changed since v1.8.0, so these are the v1.8.0 noise clicks.

**Apex clicks.** lorenz sets no `max_events`, so every detected apex is marked.

| Run | Length | Detected | Marked | First click | Last click ends | Smallest gap | Moved back | Past the end, old rule |
|---|---|---|---|---|---|---|---|---|
| default | 40 s | 48 | 48 | 5.45 s | 39.94 s | 0.595 s | 0 | 0 |
| classic | 40 s | 48 | 48 | 3.38 s | 38.84 s | 0.615 s | 0 | 0 |
| butterfly | 30 s | 41 | 41 | 0.22 s | 29.53 s | 0.630 s | 0 | 0 |
| stable | 30 s | 41 | 41 | 0.68 s | 29.66 s | 0.720 s | 0 | 0 |
| wild | 20 s | 41 | 41 | 0.31 s | 19.84 s | 0.110 s | 0 | 0 |
| slow | 60 s | 86 | 86 | 0.03 s | 59.38 s | 0.695 s | 0 | 0 |
| rho9996 | 120 s | 228 | 228 | 0.31 s | 119.68 s | 0.105 s | 0 | 0 |

- **Count against v1.8.0:** the default run has 48, the number in `docs/VERIFICATION_polish_markers.md` and the v1.8.0 release check. The presets had no recorded count before.
- **Past the end:** none. After the transient is discarded the trajectory's span equals the audio length, so the old placement (`t / duration × n`) and the new one agree.
- **Moved back:** none. The latest click (default) ends 0.06 s before the end.
- **Overlap:** no two clicks are closer than 40 ms, a click's length. The closest are 0.105 s apart (rho9996).
- **The peak is a click.** In all seven runs the sample that sets the WAV's peak lies inside an apex click.
  - That is what the console sentence says ("the apex clicks on them").

**Limiter rule** (task 1 of the v1.8.0 series): on only if the maximum gain reduction is ≤ 3 dB and the contrast changes by ≤ 1 dB.

| Run | Plain LUFS | Limited LUFS | Max reduction | Contrast plain → limited | Change | Rule |
|---|---|---|---|---|---|---|
| default | −21.92 | −17.01 | 10.13 dB | 41.57 → 34.87 dB | −6.70 | fails both |
| classic | −24.99 | −17.01 | 12.17 | 36.69 → 29.18 | −7.51 | fails both |
| butterfly | −21.30 | −17.01 | 6.67 | 28.51 → 25.62 | −2.89 | fails both |
| stable | −19.01 | −17.01 | 2.89 | 34.21 → 33.89 | −0.32 | passes |
| wild | −23.61 | −17.02 | 12.02 | 15.96 → 7.99 | −7.97 | fails both |
| slow | −26.42 | −17.01 | 13.74 | 34.04 → 26.18 | −7.85 | fails both |
| rho9996 | −26.86 | −17.04 | 16.59 | 19.49 → 10.75 | −8.74 | fails both |

- Every plain peak is −0.26 dBFS and every limited peak −1.00 dBFS.
- Against the table in `docs/VERIFICATION_polish_task4.md`: reductions within 0.05 dB, contrast changes within 0.03 dB.
- **Conclusion: off is still right.** Six of seven runs fail, the same six.
- The console sentence still fits: the default WAV measures −21.92 LUFS.

## 4. Presentation videos (`tools/make_presentation_video.wl`, profile `workshop`)

| Video | Title | Duration | Frames | Loudness, peak (MP4 audio) | Title size | Title margins left / right | Size |
|---|---|---|---|---|---|---|---|
| `divergence_classic_workshop.mp4` | Lorenz: two trajectories, 10⁻⁶ apart | 70.73 s | 707 at 10 fps | −17.00 LUFS, −5.72 dBFS | 73 px | 407 / 404 px | 7.5 MB |
| `lyapunov_sweep_workshop.mp4` | Lorenz: the Lyapunov exponent against ρ | 109.53 s | 219 at 2 fps | −17.00 LUFS, −8.63 dBFS | 73 px | 299 / 296 px | 4.5 MB |
| `maxima_workshop.mp4` | Lorenz: the map of successive maxima | 205.0 s | 820 at 4 fps | −17.00 LUFS, −1.08 dBFS | 73 px | 348 / 347 px | 10.4 MB |

- All three are 1920 × 1080, in `lorenz/output/` (not committed).
- **Title size:** 73 px is the default; no title was reduced.
- **Loudness:** measured from the MP4's decoded AAC audio. It differs from the source WAV by at most 0.001 LU and 0.006 dB in peak.
- **Sync:** GIF against WAV 0.05 %, 0.03 %, 0.01 %; muxed video against WAV at most 0.013 %.
- **Frame clearance:** PASS, 0 violations in 707, 219 and 820 frames.
  - Smallest margins: title to content 41, 30, 36 px; bottom 34, 28, 30 px.
- **Render time:** 69 s, 26 s, 83 s.
- One frame of each was looked at: the titles show "10⁻⁶" and "ρ" as single glyphs.

**Tool change.** wolframscript passes a command-line argument byte by byte on macOS.
- "ρ" arrived as the two characters 207, 129, and the title would have been drawn as such.
- `DecodeCommandLineText` (`tools/src/video_pipeline.wl`) decodes valid UTF-8 and leaves everything else alone.
- 3 new tests in `tools/tests/test_title_fit.wl`. Not tried on Windows or Linux.

## Tests

- `lorenz/tests/test_chaos.wl`: 91 passed, 0 failed (was 80).
  - 6 more for the transient: its default, the start points, the pair's start, the heard slope within 0.2 of λ1, the pair without a transient.
  - 3 more for the announcement plan: a grid that starts in chaos, a shared step with the marker frequencies, the markers in the buffer.
  - 2 more for the narration: the slope sentence with and without a reference, the intro with and without a transient.
  - The old tests of the classic and stable pairs and of the plan were rewritten for the new behaviour.
- `lorenz/tests/test_model.wl`: 34 passed, 0 failed.
- `tools/tests/test_title_fit.wl`: 17 passed, 0 failed (was 14).
- stem-core is unchanged, so oscillator's and dynamical's tests were not rerun.

## Not done

- `tools/smoke_test.wl` was not rerun; lorenz mode is unchanged and the chaos modes are not in it.
- `lorenz/experiments.wl` was not run as one kernel; the six runs were started one after another (483 s in all).
- One console sentence was reworded after the runs ("chaos where lambda1 first exceeds 0.01"); the sweeps were not rerun for it.

## Files changed

- `lorenz/src/model.wl`: `$lorenzDivergenceTransient`, `LorenzTransientStart`, `DivergenceDecayCheck[transient]`, `$lorenzChaosThreshold`, `LorenzFirstChaosStep`.
- `lorenz/src/sonify.wl`: the `hopf` marker; `LorenzAnnouncementPlan[rhos, lambda1]`.
- `lorenz/src/speech.wl`: intro with the transient; outro with the heard slope.
- `lorenz/src/output.wl`: `PrintLorenzHeardSlope`; check 2 and marker sentences.
- `lorenz/src/animate.wl`: one comment.
- `lorenz/main.wl`: the transient in the divergence branch; λ1 passed to the plan.
- `lorenz/config.json`: `divergence_transient`.
- `lorenz/tests/test_chaos.wl`, `lorenz/experiments.wl` (comments), `lorenz/README.md`, `lorenz/AGENTS.md`, `docs/APPS.md`.
- `tools/src/video_pipeline.wl`, `tools/make_presentation_video.wl`, `tools/tests/test_title_fit.wl`, `tools/README.md`.
- `lorenz/VERIFICATION_chaos_modes.md` (task 1) is left as written.
