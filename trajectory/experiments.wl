#!/usr/bin/env wolframscript
(* experiments.wl -- trajectory/ in both modes, from the test signal and
   from a file, in English and German
   Each run is loaded in this kernel with stem-core STEMRunApp (as
   demo.wl does) and followed by one sentence saying what it wrote.
   Run: wolframscript -file trajectory/experiments.wl

   5 runs, about 3 min in all, each writing one file set to
   trajectory/output/ (<mode>_<name>_audio.wav, <mode>_<name>.gif,
   <mode>_<name>_data.csv). Runs on the same file in the same mode
   write the same names, so the later run replaces the earlier one's
   files; the order below ends with the two default file sets.
*)

$CharacterEncoding = "UTF8";
$experimentsRoot = DirectoryName[$InputFileName];
Get[FileNameJoin[{$experimentsRoot, "..", "stem-core", "init.wl"}]];

$experimentRuns = {
  (* The CSV written by the default run, read as a file: two directions,
     so point mode maps direction 1 to brightness as well. *)
  {"point, file, x and y", {"--simulation.mode=point", "--simulation.trajectory.file=data/synthetic.csv",
                            "--simulation.trajectory.columns=[\"t\",\"x\",\"y\"]"}},
  (* German narration (Anna on macOS; English with one sentence elsewhere). *)
  {"voices, German",       {"--simulation.speech.language=de"}},
  (* Half speed: 66 s of sound for 33 s of data. *)
  {"voices, half speed",   {"--sonification.seconds_per_second=2"}},
  (* The two default file sets. *)
  {"point",                {"--simulation.mode=point"}},
  {"voices",               {}}
};

Exit[STEMRunExperiments[$experimentsRoot, $experimentRuns]];
