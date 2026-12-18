#!/usr/bin/env wolframscript
(* experiments.wl -- lorenz/ in its three chaos modes
   Each run is loaded in this kernel with stem-core STEMRunApp (as
   demo.wl does) and followed by one sentence saying what it wrote.
   Run: wolframscript -file lorenz/experiments.wl

   6 runs, about 8 min in all (483 s as six separate runs), each writing one file set to
   lorenz/output/ (<mode>_<preset>_audio.wav, <mode>_<preset>.gif,
   <mode>_<preset>_data.csv; maxima has no preset in its names):
     divergence: classic, close, stable, 42 to 50 s each;
     lyapunov:   sweep (rho 0..30, 301 values), 2.6 min,
                 and talk (rho 20..30, 201 values), 2 min;
     maxima:     the Lorenz map, 53 s.
   Every run also computes its mode's correctness checks (1-2, 3-6,
   7-10) and counts as failed if one of them fails.

   The presets of lorenz mode itself (classic, butterfly, stable, wild,
   slow, rho9996) are run one at a time with experiment.wl or with
   --simulation.lorenz.preset=<name>.
*)

$CharacterEncoding = "UTF8";
$experimentsRoot = DirectoryName[$InputFileName];
Get[FileNameJoin[{$experimentsRoot, "..", "stem-core", "init.wl"}]];

$experimentRuns = {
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
};

Exit[STEMRunExperiments[$experimentsRoot, $experimentRuns]];
