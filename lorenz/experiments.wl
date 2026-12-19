#!/usr/bin/env wolframscript
(* experiments.wl -- lorenz/: the presets of lorenz mode and the chaos modes
   Each run is loaded in this kernel with stem-core STEMRunApp (as
   demo.wl does) and followed by one sentence saying what it wrote.
   Run: wolframscript -file lorenz/experiments.wl

   12 runs, each writing one file set to lorenz/output/.

   Lorenz mode, its six presets (--simulation.lorenz.preset=<name>;
   lorenz_audio_<preset>.wav, lorenz_animation_<preset>.gif,
   lorenz_trajectory_<preset>.csv):
     classic    rho = 28, 40 s, the classic chaotic attractor
     butterfly  rho = 28, 30 s, two trajectories 0.001 apart side by side
                (the WAV sonifies the first trajectory)
     stable     rho = 20, 30 s, a spiral settling onto a fixed point
     wild       rho = 99.96, 20 s, a wilder chaotic regime
     slow       sigma = 4, 60 s, slower mixing
     rho9996    rho = 99.96, 120 s, the GIF frame-rate stress test
   Every preset starts from (1, 1, 1) and discards the first
   simulation.lorenz.transient_seconds (default 5) before its duration.

   Chaos modes, six runs (<mode>_<preset>_audio.wav, <mode>_<preset>.gif,
   <mode>_<preset>_data.csv; maxima has no preset in its names):
     divergence: classic, close, stable;
     lyapunov:   sweep (rho 0..30, 301 values)
                 and talk (rho 20..30, 201 values);
     maxima:     the Lorenz map.
   Every chaos run also computes its mode's correctness checks (1-2, 3-6,
   7-10) and counts as failed if one of them fails.

   To run one of them alone, pass its arguments to main.wl, e.g.
     wolframscript -file lorenz/main.wl -- --simulation.lorenz.preset=butterfly
*)

$CharacterEncoding = "UTF8";
$experimentsRoot = DirectoryName[$InputFileName];
Get[FileNameJoin[{$experimentsRoot, "..", "stem-core", "init.wl"}]];

$experimentRuns = Join[
  (* lorenz mode: one run per preset of $lorenzPresets (src/model.wl) *)
  Map[{"lorenz " <> #, {"--simulation.lorenz.preset=" <> #}} &,
    {"classic", "butterfly", "stable", "wild", "slow", "rho9996"}],
  {
  (* divergence: two solutions delta apart in z (applied after a transient
     of 20 time units), one per channel, the separation voice in the centre. *)
  {"divergence classic", {"--simulation.mode=divergence", "--simulation.lorenz.divergence_preset=classic"}},
  {"divergence close",   {"--simulation.mode=divergence", "--simulation.lorenz.divergence_preset=close"}},
  {"divergence stable",  {"--simulation.mode=divergence", "--simulation.lorenz.divergence_preset=stable"}},
  (* lyapunov: the three exponents over rho, lambda1 as a tone against 220 Hz. *)
  {"lyapunov sweep",     {"--simulation.mode=lyapunov", "--simulation.lorenz.lyapunov_preset=sweep"}},
  {"lyapunov talk",      {"--simulation.mode=lyapunov", "--simulation.lorenz.lyapunov_preset=talk"}},
  (* maxima: the Lorenz map, one note per maximum of z. *)
  {"maxima",             {"--simulation.mode=maxima"}}
  }];

Exit[STEMRunExperiments[$experimentsRoot, $experimentRuns]];
