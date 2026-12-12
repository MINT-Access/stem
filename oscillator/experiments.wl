#!/usr/bin/env wolframscript
(* experiments.wl -- oscillator/ in all four modes
   Each run is loaded in this kernel with stem-core STEMRunApp (as
   demo.wl does) and followed by one sentence saying what it wrote.
   Run: wolframscript -file oscillator/experiments.wl

   17 runs, about 17 min in all, each writing one file set to
   oscillator/output/ (<mode>_<preset>_audio.wav, <mode>_<preset>.gif,
   <mode>_<preset>_data.csv):
     iterate:    the ten presets, 50 s (60 drive periods) to 80 s (100);
     sweep:      talk (gamma 1.06..1.09, 151 values), 1.5 min;
     divergence: the five presets, about 1 min each;
     lyapunov:   talk, 3.3 min.
   The sweep presets cascade (2.5 min) and overview (7-11 min) and the
   lyapunov presets cascade and overview are left out for time; run them
   with --simulation.oscillator.sweep.preset=... or
   --simulation.oscillator.lyapunov.preset=...
   Every run also computes the mode's correctness checks.
*)

$CharacterEncoding = "UTF8";
$experimentsRoot = DirectoryName[$InputFileName];
Get[FileNameJoin[{$experimentsRoot, "..", "stem-core", "init.wl"}]];

$experimentRuns = {
  (* Steady sinusoidal response (gamma = 0.2): one smooth swing per click. *)
  {"linear",      {"--simulation.oscillator.preset=linear"}},
  (* Taylor's period-doubling cascade from phi(0) = -Pi/2. *)
  {"period1",     {"--simulation.oscillator.preset=period1"}},
  {"period2",     {"--simulation.oscillator.preset=period2"}},
  {"period4",     {"--simulation.oscillator.preset=period4"}},
  {"period8",     {"--simulation.oscillator.preset=period8"}},
  (* Other attractors from phi(0) = 0: period 2 around a rolled-over
     position, and period 3. *)
  {"subharmonic", {"--simulation.oscillator.preset=subharmonic"}},
  {"period3",     {"--simulation.oscillator.preset=period3"}},
  (* 100 drive periods each: chaos, the period-3 window, rolling chaos. *)
  {"chaos",       {"--simulation.oscillator.preset=chaos"}},
  {"window",      {"--simulation.oscillator.preset=window"}},
  {"rolling",     {"--simulation.oscillator.preset=rolling"}},
  (* sweep: the bifurcation diagram over gamma, one step per 0.64 s, the
     period changes spoken; talk is the cascade in 1.5 min. *)
  {"sweep talk",          {"--simulation.mode=sweep", "--simulation.oscillator.sweep.preset=talk"}},
  (* divergence: two pendulums delta apart, one per channel. *)
  {"divergence chaos",    {"--simulation.mode=divergence", "--simulation.oscillator.divergence.preset=chaos"}},
  {"divergence window",   {"--simulation.mode=divergence", "--simulation.oscillator.divergence.preset=window"}},
  {"divergence rolling",  {"--simulation.mode=divergence", "--simulation.oscillator.divergence.preset=rolling"}},
  {"divergence period2",  {"--simulation.mode=divergence", "--simulation.oscillator.divergence.preset=period2"}},
  {"divergence linear",   {"--simulation.mode=divergence", "--simulation.oscillator.divergence.preset=linear"}},
  (* lyapunov: lambda1 as a tone against 220 Hz over the talk range. *)
  {"lyapunov talk",       {"--simulation.mode=lyapunov", "--simulation.oscillator.lyapunov.preset=talk"}}
};

Exit[STEMRunExperiments[$experimentsRoot, $experimentRuns]];
