# Release v1.7.1 — verification

Measured on 14 December 2026, macOS 26.7.3 (Tahoe) on ARM64, Wolfram
15.0.1, 32 GB. Not run on Windows or Linux.

## Context

Two changes since v1.7.0: the vertical axis of the oscillator sweep GIF
(commit `ebdc22f`) and the presentation video tool's title shrink-to-fit
(commit `91a9421`, then the 48 px floor with a warning, added in this
pass; the commit stopped the run at 30 px instead).

## Commands

```sh
wolframscript -file oscillator/tests/test_oscillator.wl
wolframscript -file stem-core/tests/test_<gifsync|loudness|platform|speech>.wl
wolframscript -file tools/tests/test_title_fit.wl
wolframscript -file oscillator/main.wl -- --simulation.mode=sweep --simulation.oscillator.sweep.preset=talk [--sonification.oscillator.sweep_plot_gamma_max=1.0862]
wolframscript -file tools/make_presentation_video.wl -- --gif=... --wav=... --title="..." --profile=... --out=...
tools/smoke_test.sh --quick
```

## 1. Test files

| File | Passed | Failed | Exit |
|---|---|---|---|
| oscillator/tests/test_oscillator.wl | 108 | 0 | 0 |
| stem-core/tests/test_gifsync.wl | 54 | 0 | 0 |
| stem-core/tests/test_loudness.wl | 31 | 0 | 0 |
| stem-core/tests/test_platform.wl | 25 | 0 | 0 |
| stem-core/tests/test_speech.wl | 27 | 0 | 0 |
| tools/tests/test_title_fit.wl | 14 | 0 | 0 |

The other apps' test files were not run; their code has not changed.

## 2. Sweep GIF, vertical axis

Preset `talk`, 1200 × 840 px, 249 frames, 124.5 s; WAV 124.451 s,
−17 LUFS, peak −2.83 dBFS.

| Run | Axis (rad) |
|---|---|
| v1.7.0 (samples, 4 % margin) | −2.898 to 0.055 |
| `fit` (default) | −2.925 to 0.082 |
| `fit`, `sweep_plot_gamma_max=1.0862` | −0.703 to −0.034 |

- The WAV is byte-identical (`cmp`) to the v1.7.0 output in both runs,
  and the CSV in the default run (not compared in the other).
- v1.7.0's axis was already fitted to the samples, so `fit` alone changes
  `talk` very little: from γ = 1.0894 on its samples reach −2.79 rad, and
  the span, 2.73 rad, is less than half the circle. A clip that ends
  before those steps needs `sweep_plot_gamma_max`.
- `overview`: from its CSV on disk, the wrapped angles span 6.283 rad, so
  `fit` keeps the full range, −4.603 to 24.112 rad/s, as in v1.7.0. The
  `overview` and `cascade` sweeps were not run again.

## 3. Video tool, title size

Default 73 px, floor 48 px, at least 40 px kept on each side.

| Title | Profile (width) | Size | Margins left, right | Margins at 73 px |
|---|---|---|---|---|
| Hearing the Lyapunov exponent | workshop (1920) | 73 px | 449, 446 px | the same |
| Hearing the Lyapunov exponent | linkedin (1080) | 71 px | 43, 40 px | 29, 26 px |
| Driven pendulum: the same cascade | workshop (1920) | 73 px | 385, 384 px | the same |
| Driven pendulum: the same cascade | linkedin (1080) | 63 px | 44, 42 px | 0, 4 px (cut off) |

- Full runs of the tool: the first and last rows, both exit 0 (84.59 s,
  302 frames; 64.5 s, 129 frames), frame clearance PASS. The other two
  rows measure the title band only.
- "Hearing the Lyapunov exponent" was listed as a title that overflowed at
  the original width. It does not: at 1920 px it fits at 73 px and is not
  reduced.
- Floor: "Driven damped pendulum: the same cascade as the logistic map" in
  linkedin stops at 48 px. The video is written, exit 0, with "WARNING:
  the title reached the smallest size, 48 px, and still does not keep its
  margins; it is cut off at the band's edge. Use a shorter title."

## 4. Smoke test

`tools/smoke_test.sh --quick`, 16:28 to 16:35, exit 0: 7 of 7 apps wrote a
WAV, every GIF export succeeded, pendulum frame clipping PASS (500
frames), demo.wl --quick 4 of 4 runs, no Wolfram message. It runs the
oscillator in iterate mode only; section 2 covers the sweep.

## 5. Docs

docs/APPS.md and oscillator/README.md describe both new keys;
tools/README.md the title behaviour. README.md: badge 1.7.1, and the
release-notes sentence names v1.7.1 and v1.7.0. RELEASE_NOTES_v1.7.0.md
stays in the repository root, since v1.7.1 is a patch of it. The supported
platforms section still describes the v1.7.0 runs.
