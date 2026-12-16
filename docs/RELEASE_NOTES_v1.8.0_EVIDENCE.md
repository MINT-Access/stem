# Release notes v1.8.0: which verification file backs which section

- Loudness, the limiter on for images hsb, lagrange l4 and waves ripple, and off for relativity chirp and montecarlo sweep: docs/VERIFICATION_loudness_limiter_rollout.md (sections 1–5; the rule in "Method").
- Loudness, the lorenz limiter off: docs/VERIFICATION_polish_task4.md, section 5.
- Loudness, the gain correction (`NormalizeToLoudness` passes): docs/VERIFICATION_polish_task4.md, section 4.
- Loudness, the "aimed at" wording: docs/VERIFICATION_release_v1.8.0.md, section 2.
- One seed for every app, the removed keys, library streams, the speech tier's draw, 106 of 106 files: docs/VERIFICATION_determinism.md.
- Why montecarlo's loudness wandered: docs/VERIFICATION_loudness_limiter_rollout.md ("Corrections to the task's figures", section 2) and docs/VERIFICATION_determinism.md ("montecarlo sweep with the default seed").
- Markers, noise clicks and the pile-up at the end: docs/VERIFICATION_polish_markers.md, section 1.
- Markers, event timing (the counts never heard in v1.7.1): docs/VERIFICATION_event_timing.md, "Before and after" (task 5).
- Markers, the caps on henon and brownian, marked times, the other apps unchanged: docs/VERIFICATION_event_timing.md, "Revision: spread marks, per-app caps" (task 5b).
- Fixes, waves GIF size: docs/VERIFICATION_polish_markers.md, section 3.
- Fixes, asteroids' closest-approach tone: docs/VERIFICATION_polish_task4.md, section 1; its place at the end: docs/VERIFICATION_event_timing.md, "Change".
- Fixes, scattering's periapsis click: docs/VERIFICATION_polish_task4.md, section 2.
- Fixes, byte-stable PNGs: docs/VERIFICATION_polish_task4.md, section 3.
- WAVs that changed since v1.7.1: docs/VERIFICATION_release_v1.8.0.md, section 4.
- Checked for this release: docs/VERIFICATION_release_v1.8.0.md and docs/smoke_test_MacOSX-ARM64_2026-12-16_1637.txt.
- Supported platforms, Mac at v1.8.0: docs/smoke_test_MacOSX-ARM64_2026-12-16_1637.txt.
- Supported platforms, Windows and Linux at v1.7.0: docs/archive/RELEASE_NOTES_v1.7.0.md and docs/RELEASE_NOTES_v1.7.0_EVIDENCE.md; what changed since: docs/VERIFICATION_release_v1.8.0.md, section 6.
