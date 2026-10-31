# oscillator/ — follow-up before task 2: verification

Measured on 2026-10-31, macOS 26.7.1 (Tahoe) on ARM64, Wolfram 15.0.1.
Nothing is committed. The scratch scripts named below are in the session
scratchpad, not in the repo.

## 1. `chaos`, `window` and `rolling` start from φ(0) = −π/2

Change: `$oscillatorPresets` in `src/model.wl` sets phi0 to −π/2 for `chaos` (γ = 1.105), `window` (1.13) and `rolling` (1.503). Checks 3, 7 and 8 take φ(0) from the presets, so they follow.

New check 9 (`RollingRotationCheck`) passes when `RotationCount` over the first 18 drive cycles is exactly −13, i.e. 13 clockwise.

Command (each of the ten runs prints all nine checks; the values are the same in every run):

```sh
wolframscript -file oscillator/main.wl -- --simulation.oscillator.preset=chaos
```

### Check 3: energy balance over the 100-cycle `chaos` run

- Reference: residual below 1e-6 of W_drive.
- ΔE: 127.693696 (it was 224.9199428 from φ(0) = 0).
- W_drive: 70990.78221.
- W_damp: −70863.08846.
- Residual: −4.64e-5.
- Residual / W_drive: −6.53e-10 (it was −5.23e-10).
- Halving the quadrature step changes the work by 5.24e-10.
- Result: PASS.

### Check 7: sensitivity in `chaos`, from −π/2 and −π/2 + 1e-4

- Reference: |Δφ| > 1 within 16 cycles. Taylor shows about 3.5 at t = 16.
- First time |Δφ| exceeds 1: t = 14.936 (it was 7.498 from φ(0) = 0).
- |Δφ| at t = 16: 2.74 (it was 2.3292).
- Peaks in the growth phase: 28.
- Least-squares slope of ln|Δφ| at those peaks: 0.7372 per drive period (it was 1.5363).
- Result: PASS, with 1.06 cycles to spare.

### Check 8: convergence in `window`, from −π/2 and −π/2 + 1e-3

- Reference: |Δφ| falls by at least 4 orders from cycle 8 to cycle 20. Taylor shows six.
- Peak |Δφ| in cycle 8: 0.0311.
- Peak |Δφ| in cycle 20: 2.779e-8.
- Decrease: 6.05 orders of magnitude (it was 5.74).
- Result: PASS.

### Check 9: `rolling` rotations in the first 18 cycles

- Reference: 13 clockwise rotations in the first 18 cycles (Taylor).
- Measured: 13 net clockwise rotations (RotationCount −13).
- φ(18): −83.39.
- Result: PASS.

Checks 1, 2, 4, 5 and 6 are unchanged; their values are in `VERIFICATION_iterate_mode.md`.
- Summary line in every run: `Checks: 1[PASS] 2[PASS] 3[PASS] 4[PASS] 5[PASS] 6[PASS] 7[PASS] 8[PASS] 9[PASS]`.

### The three presets

`chaos`:
- Detected period: none up to 32. The smallest disagreement was 11.3, at period 29.
- Net rotations over 100 cycles: 0.
- Energy residual / drive work: −6.53e-10.
- WAV: 115.187 s.
- GIF: 1152 frames, 115.20 s, 1226×656 px.
- GIF−WAV: +0.013 s.

`window`:
- Detected period: 3 (samples agree to 2.77e-7).
- Net rotations over 100 cycles: 1 anticlockwise (it was 1 clockwise from φ(0) = 0).
- Energy residual / drive work: −2.48e-9.
- WAV: 116.708 s.
- GIF: 1167 frames, 116.70 s, 1226×656 px.
- GIF−WAV: −0.008 s.

`rolling`:
- Detected period: none up to 32. The smallest disagreement was 17, at period 25.
- Net rotations in the first 18 cycles: 13 clockwise.
- Net rotations over 100 cycles: 15 clockwise (it was 15 anticlockwise from φ(0) = 0).
- Energy residual / drive work: −1.64e-11.
- WAV: 117.068 s.
- GIF: 1171 frames, 117.10 s, 1226×656 px.
- GIF−WAV: +0.032 s.

All three narrations now say "from a starting angle of minus pi over two".

GIF and WAV values were measured independently of Wolfram with Python (PIL, `wave`):

```sh
python3 -I measure.py oscillator/output chaos window rolling
```

The other seven presets are unchanged: their WAV durations and GIF frame counts equal the values in `VERIFICATION_iterate_mode.md` to the millisecond and the frame.

## 2. Speech: SpeechSynthesize on this Mac

### What the October file says

- `docs/VERIFICATION_speech_encoding.md` (2026-10-07) says the opposite of what step 2 assumed. Its line 5 reads: "SpeechSynthesize[] fails on this machine (SpeechSynthesize::interr), so every narration here comes from tier 2 (say)."
- That statement was corrected the same day:
  - `docs/PORTABILITY_AUDIT.md`, Corrections: "Narration on the Mac comes from SpeechSynthesize[], not from say (the SpeechSynthesize::interr probe below misled this audit)".
  - `docs/VERIFICATION_portability_mac.md`, "Speech tier order", shows it.
- `docs/VERIFICATION_windows_fixes.md` (Samantha chosen by name; "SpeechSynthesize[] fails intermittently on the Mac") is where Samantha and the intermittent failure are recorded.
- Item 38's sentence "SpeechSynthesize returns no audio on this machine" was too strong. It rested on one smoke-test probe.

### Probe in fresh kernels

Probe script `probe.wl`, run by `run_trials.sh <label> <n>`:
- One fresh `wolframscript -file probe.wl` per trial.
- Each trial calls `SpeechSynthesize["Test."]` twice with the default voice and once with `"Samantha"`.
- Messages are not quieted, and the environment is printed.

Claude Code shell:
- Command: `run_trials.sh claude 8`, after a first batch of 5 trials.
- First batch: 2 of 15 calls failed. Both default-voice calls of trial 1 failed; the Samantha call of that trial returned audio.
- Second batch: 2 of 24 calls failed (the Samantha call of trials 1 and 8).
- Message, every time: `SpeechSynthesize::interr: An internal error occurred: SpeechSynthesize.`
- What a failed call returns: `SpeechSynthesize["Test."]` unevaluated (Head SpeechSynthesize).
- What a successful call returns: Audio, 0.50195 s at 22050 Hz.

One kernel, 40 calls:
- Command: `wolframscript -file rate.wl`, alternating default voice and Samantha.
- Default voice: 0 of 20 failed.
- Samantha: 1 of 20 failed (call 26).
- Time per call: 0.21 s when it works, 0.20 s when it fails.

Terminal.app shell:
- Command: `run_trials.sh terminal 8`, started through `osascript -e 'tell application "Terminal" to do script ...'`.
- Failed: 3 of 24 calls (the Samantha call of trials 1, 2 and 3).
- Message: the same `SpeechSynthesize::interr`.

Totals:
- Claude Code shell: 5 failures in 79 calls.
- Terminal: 3 failures in 24 calls.
- Each failure is a single call. The next call in the same kernel usually works, and a fresh kernel always started cleanly.

### What differs between the shells

- The same wolframscript in both: `/Applications/Wolfram.app/Contents/MacOS/wolframscript`.
- The same `HOME`, `TMPDIR`, `LANG=C.UTF-8`, `TERM`, `__CF_USER_TEXT_ENCODING` and `PATH`.
- The only differences (`diff` of sorted `env`): Claude Code's own variables, namely `AI_AGENT`, `CLAUDECODE`, the `CLAUDE_CODE_*` variables, `CLAUDE_EFFORT`, `CLAUDE_PID`, `COREPACK_ENABLE_AUTO_PIN`, `GIT_EDITOR` and `NoDefaultCurrentDirectoryInExePath`.

### Cause

- Neither the environment, the paclets nor a permission explains it: both shells fail at about the same rate.
- Speech paclets installed: SpeechSynthesisTools, SpeechVocoderTools, SpeechServices, AudioFileStreamTools, AudioProcessingTools, WebAudioSearch.
- The failure happens inside `SpeechSynthesize` itself, an intermittent internal error of Wolfram 15.0.1 with the macOS speech service. A new `SpeechSynthesisServerXPC` process had started a few minutes before the first failing trial, but I did not kill the speech service to test this, because VoiceOver is running on this Mac.
- The smoke test's environment line makes two default-voice attempts. Its "no audio on either of two attempts" therefore happens in about 1–2 % of runs, plus the clustering seen in trial 1. In 4 of the 8 Mac smoke reports since 2026-10-15 the line says so.
- In the same smoke runs every app narrated through `SpeechSynthesize[]`, because `STEMSpeakToBuffer` retries once before falling back.

### Which voice the oscillator WAVs used

Console evidence:
- All ten runs of both batches print `Narration voice: Samantha (en-US, female) through SpeechSynthesize[], chosen automatically, at the voice's own rate.`
- None prints a `[WARNING]`.
- That line is printed once per app, so on its own it does not cover every later sentence. Hence the waveform check below.

Waveform check:
- Method: from `VERIFICATION_speech_encoding.md`, comparing waveform and intro length in samples, then Pearson correlation and largest sample difference.
- Command: `wolframscript -file voicecheck.wl -- oscillator/output <logs> linear period1 period2 period4 period8 subharmonic period3 chaos window rolling`.
- Each WAV's spoken intro and outro were compared with the same text rendered in three ways: `SpeechSynthesize[…, "Samantha"]`, stem-core's say tier (`say -v Samantha`), and `say` with the system default voice. Each rendering goes through the app's path: sentences joined with 0.2 s, normalised to 0.95.
- Each WAV part was compared after a least-squares gain, because the WAV is loudness-normalised as a whole.

Results:
- Against SpeechSynthesize Samantha, all 10 WAVs: intro and outro lengths equal to the sample (for example linear 411272 samples = 9.33 s, as the Timing line says), correlation 1.000000, largest residual 2.05e-5 to 2.32e-5, which is below one 16-bit step (3.05e-5).
- Against say -v Samantha: the same lengths and correlation 1.000000. The intro residuals are the same as for SpeechSynthesize; the outro residuals are 2.6e-5 to 3.2e-5, slightly worse in all 10.
- Against say with the system default voice: other lengths (linear 471620 samples) and correlation between −0.021 and 0.020, so a different voice.

Conclusion:
- The narration in all ten WAVs is Samantha (en-US).
- The outro residuals fit SpeechSynthesize[] better than say.
- The two tiers render Samantha almost identically, so the waveform cannot rule out that one sentence came from the fallback.

The fallback voice:
- The say tier prints `Narration voice: Samantha (en_US) through the macOS say command, chosen automatically, at the voice's own rate.`
- It passes `-v Samantha`, an English voice.
- The system default voice it avoids does not match the narration.

## 3. Item 38: the 3671 s run, rerun

Command, with each line prefixed by seconds since the run started:

```sh
for p in linear period1 period2 period4 period8 subharmonic period3 chaos window rolling; do
  wolframscript -file oscillator/main.wl -- --simulation.oscillator.preset=$p | <timestamp each line>
done
```

Start, end and wall-clock time of each run:
- linear: 07:08:22 to 07:09:14, 52 s.
- period1: 07:09:14 to 07:10:06, 52 s.
- period2: 07:10:06 to 07:10:58, 52 s.
- period4: 07:10:58 to 07:11:51, 53 s.
- period8: 07:11:51 to 07:12:44, 53 s.
- subharmonic: 07:12:44 to 07:13:37, 53 s.
- period3: 07:13:37 to 07:14:30, 53 s.
- chaos: 07:14:30 to 07:15:46, 76 s.
- window: 07:15:46 to 07:17:00, 74 s.
- rolling: 07:17:00 to 07:18:16, 76 s.

Batch results:
- Whole batch: 9 min 54 s.
- Exit codes: 0 in all ten.
- Wolfram messages: 0 in all ten.

Where the time goes in `rolling`:
- Checks done: 7 s.
- Integration done: 8 s.
- Narration done: 17 s.
- WAV written: 18 s.
- GIF done: 75 s.

Conclusion:
- It did not recur. Item 38 is closed as not reproduced.
- The speech suspicion from the first report does not hold. Both the slow batch and this one narrated through `SpeechSynthesize[]` with Samantha. Its intermittent failure returns in 0.2 s and is followed by a retry or `say`, so it cannot account for an hour.
- The cause of the slow run remains unknown.

## 4. Item 35: narration helpers in stem-core

What moved:
- New file `stem-core/src/narration.wl`, loaded by `init.wl` after `speech.wl`.
- It holds `NarrationSentences`, `NarrationConventionIssues`, `SpeakSentence`, `SpeakNarration`, and `ExportNarratedWAV` with dynamical's signature: `introSlot` and `outroSlot` in samples, then `targetLUFS`.
- Globals: `$STEMSpeechCache`, `$STEMSpeechCalls`, `$STEMSpeechRequests`, `$STEMSentenceGap` (0.2 s), `$STEMNarrationPause` (0.4 s).
- The cache key now also holds the `simulation.speech` voice and rate, so apps run in one kernel never share a buffer across settings.
- The cache is reset whenever `init.wl` is loaded, so once per app run, as the app-local caches were.

Removed from the apps:
- From `dynamical/src/speech.wl`: the sentence cache section.
- From `dynamical/src/output.wl`: `$dynamicalSpeechPause` and `ExportNarratedWAV`.
- From `oscillator/src/speech.wl`: the cache section.
- From `oscillator/src/output.wl`: `$oscillatorSpeechPause` and `ExportNarratedWAV`.
- In both apps, `PrintNarration` and dynamical's `PrintTimingLine` now read the stem-core globals.

No copy remains. This grep finds nothing:

```sh
grep -rn "dynamicalSpeech\|oscillatorSpeech\|SentenceGap" --include="*.wl" dynamical oscillator
```

And this one finds only `stem-core/src/narration.wl`:

```sh
grep -rn "^SpeakNarration\|^SpeakSentence\|^NarrationSentences\|^NarrationConventionIssues\|^ExportNarratedWAV" --include="*.wl" .
```

### cmp: dynamical's four modes before and after

Command: `dyn_runs.sh <label>`, which runs `wolframscript -file dynamical/main.wl -- --simulation.mode=<m>` for sweep, iterate, lyapunov and divergence and copies the new WAVs.

Baseline:
- base1 and base2 were run one after the other on the code before the move.
- `cmp` base1 against base2: all four identical, so the runs are deterministic.

After the move:
- sweep_audio.wav: `cmp` identical.
- iterate_audio.wav: `cmp` identical.
- lyapunov_audio.wav: `cmp` identical.
- divergence_audio.wav: `cmp` identical. Divergence pads its speech with `introSlot`/`outroSlot`.
- Console logs, base1 against after (timing lines removed): 0 differing lines in each mode.
- Exit codes after: 0, 0, 0, 0.

### Tests, test files unchanged

- `wolframscript -file dynamical/tests/test_model.wl`: 114 passed, 0 failed, exit 0.
- `wolframscript -file oscillator/tests/test_oscillator.wl`: 50 passed, 0 failed, exit 0. This run already used the new presets.
- `wolframscript -file stem-core/tests/test_speech.wl`: 27 passed, 0 failed, exit 0.
- `git diff --stat dynamical/tests`: empty. `oscillator/tests` was not edited.

## Documentation updated

- `stem-core/AGENTS.md`: the narration.wl section, the load order and the dependency graph.
- Root `AGENTS.md`: the API table and the spoken-audio paragraph.
- `dynamical/AGENTS.md` and `dynamical/README.md`: where the cache and the narrated WAV now live.
- `oscillator/AGENTS.md`: the presets, decision 8, the nine-check table and the structure.
- `oscillator/README.md`: the presets table and "nine checks".
- `oscillator/VERIFICATION_iterate_mode.md`: a note pointing here.
- `docs/PRE_RELEASE_REFINEMENTS.md`: items 35 and 36 done, item 38 closed as not reproduced.
