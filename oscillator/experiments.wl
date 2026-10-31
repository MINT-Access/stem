#!/usr/bin/env wolframscript
(* experiments.wl -- every iterate-mode preset of oscillator/
   Each run is loaded in this kernel with stem-core STEMRunApp (as
   demo.wl does) and followed by one sentence saying what it wrote.
   Run: wolframscript -file oscillator/experiments.wl

   All runs write to oscillator/output/, one file set per preset:
   iterate_<preset>_audio.wav, iterate_<preset>.gif, iterate_<preset>_data.csv.
   Every run also computes the eight correctness checks (about 6 s).
   Estimated wall-clock per run: 50 s (60 drive periods) to 80 s (100).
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
  {"rolling",     {"--simulation.oscillator.preset=rolling"}}
};

Exit[STEMRunExperiments[$experimentsRoot, $experimentRuns]];
