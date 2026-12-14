# stem — Release Notes (v1.7.1)

v1.7.1 is a patch release with two small changes since
[v1.7.0](RELEASE_NOTES_v1.7.0.md); no app's sound changes. First, the
`oscillator` sweep GIF has settings for its vertical axis:
`sonification.oscillator.sweep_plot_range` is `fit` (the default: all
samples of the sweep with a 5 % margin, or the full range if the pendulum
rolls) or `full` (the whole circle), and
`sonification.oscillator.sweep_plot_gamma_max` fits the axis only to the
samples up to a chosen γ, for a clip that ends before the sweep does.
Second, `tools/make_presentation_video.wl` shrinks a title that is too
wide for its band until it keeps 40 px on each side, where before it was
cut off without a message; it prints the size used, and warns if the
title reaches the smallest size, 48 px. The measurements and test runs
are in [docs/VERIFICATION_release_v1.7.1.md](docs/VERIFICATION_release_v1.7.1.md).
