#!/usr/bin/env wolframscript

(* ========================================================
   Trajectory -- Entry Point

   Sonifies a measured or simulated time series of a point moving in up
   to three directions, read from a file: a CSV with a header, or an
   Abaqus XY report (.rpt, one or several blocks, merged on time).
   Without a file the built-in test signal is used: three damped
   oscillations that resemble an earthquake response.

   Usage:
     wolframscript -file main.wl [-- [--key=value ...]]
     wolframscript -file main.wl -- --config-dump
     wolframscript -file main.wl -- --simulation.mode=point
     wolframscript -file main.wl -- --simulation.trajectory.file=data/synthetic.csv
     wolframscript -file main.wl -- --simulation.trajectory.file=run.rpt --simulation.trajectory.columns=["X","U1","U2"]
     wolframscript -file main.wl -- --simulation.speech.language=de
     wolframscript -file main.wl -- --sonification.seconds_per_second=2

   Modes:
     voices (default) -- one tone per direction, pitch following the
                         displacement over two octaves around 220, 330
                         and 440 Hz, left, centre and right
     point            -- one voice: direction 1 to stereo position,
                         direction 2 to pitch, direction 3 to loudness;
                         clicks at the extremes, a soft tone at rest

   Every run computes and prints six correctness checks. On the test
   signal checks 1-4 have references from the generator's parameters,
   and a failed check is printed as [FAIL]; the outputs are still
   written and the run exits with code 1. On a file checks 1-4 are
   reported without references.

   Outputs (trajectory/output/, <name> is the file's base name):
     <mode>_<name>_audio.wav / <mode>_<name>.gif / <mode>_<name>_data.csv
   The test signal is also written to trajectory/data/synthetic.csv.
   ======================================================== *)

$CharacterEncoding = "UTF8";   (* text I/O; keep literals ASCII, see AGENTS.md *)
$projectRoot  = DirectoryName[$InputFileName];
$stemCoreRoot = FileNameJoin[{$projectRoot, "..", "stem-core"}];
Get[FileNameJoin[{$stemCoreRoot, "init.wl"}]];

Get[FileNameJoin[{$projectRoot, "src", "model.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "sonify.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "animate.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "output.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "speech.wl"}]];

(* Pre-process CLI args: convert "--key value" pairs to "--key=value". *)
$rawArgs = Select[Rest[$ScriptCommandLine], # =!= "--" &];
$cliArgs = Module[{result = {}, i = 1, arg},
  While[i <= Length[$rawArgs],
    arg = $rawArgs[[i]];
    If[StringStartsQ[arg, "--"] && !StringContainsQ[arg, "="] &&
       arg =!= "--config-dump" &&
       i < Length[$rawArgs] &&
       !StringStartsQ[$rawArgs[[i + 1]], "--"],
      AppendTo[result, arg <> "=" <> $rawArgs[[i + 1]]];
      i += 2,
      AppendTo[result, arg];
      i += 1
    ]
  ];
  result
];

cfg  = LoadConfig["trajectory", $cliArgs];
mode = ToString @ GetCfg[cfg, {"simulation", "mode"}, "voices"];

tjCfg[key_, default_] := GetCfg[cfg, {"simulation", "trajectory", key}, default];
tjSon[keys_List, default_] := GetCfg[cfg, Join[{"sonification", "trajectory"}, keys], default];
tjFile     = ToString @ tjCfg["file", "synthetic"];
tjColumns  = Replace[tjCfg["columns", {"t", "x", "y", "z"}],
               s_String :> (StringTrim /@ StringSplit[s, ","])];   (* "t,x,y" on the command line *)
tjColumns  = Replace[tjColumns, s_String /; StringMatchQ[s, DigitCharacter ..] :> ToExpression[s], {1}];   (* "1,3" are positions *)
If[!ListQ[tjColumns], tjColumns = {tjColumns}];
tjUnits    = ToString @ tjCfg["units", "m"];
tjTimeUnits = ToString @ tjCfg["time_units", "s"];
tjFreeFrom = tjCfg["free_from", Null];
tjOrder    = Replace[tjCfg["interpolation_order", 3], Except[1 | 2 | 3] -> 3];
(* simulation.speech.language, beside simulation.speech.voice; the short
   form speech.language is read too *)
tjLanguage = ToString @ GetCfg[cfg, {"simulation", "speech", "language"}, GetCfg[cfg, {"speech", "language"}, "en"]];
tjSPS      = N @ GetCfg[cfg, {"sonification", "seconds_per_second"}, 1.0];
tjScale    = ToString @ tjSon[{"scale"}, "common"];
tjFps      = N @ GetCfg[cfg, {"animation", "fps"}, 5];
sr         = GetCfg[cfg, {"sonification", "sample_rate"}, 44100];

STEMHeading["Trajectory: A Point Moving in up to Three Directions"];
Print["  Mode: ", mode];
Print[""];

If[!MemberQ[{"voices", "point"}, mode],
  Print["Error: unknown simulation.mode \"", mode, "\" -- expected voices or point."];
  Exit[1]];
If[!(NumericQ[tjSPS] && tjSPS > 0),
  Print["  sonification.seconds_per_second must be a positive number; 1 is used."]; tjSPS = 1.0];
If[!MemberQ[{"common", "each"}, tjScale],
  Print["  The scale \"", tjScale, "\" is not common or each; common is used."]; tjScale = "common"];

(* ===== 1. The data ===== *)
Print["[1/5] Reading the data..."];
STEMSay["Reading the data."];
tjSynthetic = (tjFile === "synthetic");
If[tjSynthetic,
  tjPath = FileNameJoin[{$projectRoot, "data", "synthetic.csv"}];
  WriteTrajectoryCSV[SyntheticTable[], tjPath],
  (* a relative path is looked for from the working directory, then from
     the app's directory *)
  tjPath = SelectFirst[{tjFile, FileNameJoin[{Directory[], tjFile}], FileNameJoin[{$projectRoot, tjFile}]},
             FileType[#] === File &, None];
  If[tjPath === None,
    Print["Error: the file ", tjFile, " was not found, neither from the working directory ", Directory[],
          " nor from the app's directory ", $projectRoot, "."];
    Exit[1]]];
tjPath  = ExpandFileName[tjPath];
tjName  = FileBaseName[tjPath];
tjTable = ReadTrajectoryFile[tjPath, tjOrder];
If[FailureQ[tjTable],
  Print["Error: the file ", tjPath, " could not be read: ", tjTable["MessageTemplate"], "."]; Exit[1]];
tjAllNames = tjTable["names"];
tjTable = SelectTrajectoryColumns[tjTable, tjColumns];
If[FailureQ[tjTable],
  Print["Error: simulation.trajectory.columns does not fit the file ", tjPath, ": ", tjTable["MessageTemplate"], "."]; Exit[1]];
tjClean = CleanTrajectoryTimes[tjTable["rows"]];
rows    = tjClean["rows"];
names   = tjTable["names"];
If[Length[rows] < 4,
  Print["Error: the file ", tjPath, " holds ", Length[rows], " samples; at least 4 are needed."]; Exit[1]];
tjStep = TrajectoryStepReport[rows[[All, 1]]];
PrintTrajectorySource[<|"path" -> tjPath, "format" -> If[tjSynthetic, "synthetic", tjTable["format"]], "names" -> names,
  "allNames" -> tjAllNames, "step" -> tjStep, "units" -> tjUnits, "timeUnits" -> tjTimeUnits,
  "dropped" -> Lookup[tjTable, "dropped", 0], "removed" -> tjClean["removed"],
  "blocks" -> Lookup[tjTable, "blocks", 1], "merge" -> Lookup[tjTable, "merge", "same"]|>];
Print[""];

tjOutName = mode <> "_" <> tjName;
$outDir = FileNameJoin[{$projectRoot, "output"}];
outWAV = FileNameJoin[{$outDir, tjOutName <> "_audio.wav"}];
outGIF = FileNameJoin[{$outDir, tjOutName <> ".gif"}];
outCSV = FileNameJoin[{$outDir, tjOutName <> "_data.csv"}];

(* ===== 2. Analysis and checks ===== *)
Print["[2/5] Measuring the motion and running the correctness checks..."];
STEMSay["Running correctness checks"];
tjInterps = TrajectoryInterpolants[rows, tjOrder];
tjRefs    = If[tjSynthetic, SyntheticReferences[], None];
(* free decay: from the end of the excitation (test signal), from
   free_from when set, else from the latest of the directions' largest
   displacements *)
tjFree = Which[
  NumericQ[tjFreeFrom], N[tjFreeFrom],
  tjSynthetic, tjRefs["freeFrom"],
  True, Max[TrajectoryPeak[rows[[All, 1]], #]["time"] & /@ Transpose[rows[[All, 2 ;;]]]]];
tjAnalysis = TrajectoryAnalysis[rows, tjInterps, tjFree];
tjGrid     = TrajectoryAudioGrid[rows, tjInterps, tjSPS, sr, tjScale];
$checks = Join[TrajectoryChecks[tjAnalysis, tjRefs, tjStep["median"]], <|
  5 -> ResampleCheck[rows, tjInterps, tjGrid["series"]],
  6 -> RPTRoundTripCheck[<|"names" -> names, "rows" -> rows|>,
         FileNameJoin[{$TemporaryDirectory, "stem_trajectory_check6_" <> ToString[$ProcessID] <> ".rpt"}]]|>];
$failedChecks = PrintTrajectoryChecks[$checks, names, tjUnits, tjTimeUnits, tjFree, tjSynthetic];
Print[""];

(* ===== 3. Sound ===== *)
Print["[3/5] Sonifying the motion..."];
STEMSay["Sonifying the motion."];
tjOpts = <|"secondsPerSecond" -> tjSPS, "sr" -> sr, "scale" -> tjScale,
  "equalLoudness" -> TrueQ[tjSon[{"equal_loudness"}, True]],
  "centres" -> N @ tjSon[{"voices", "centres_hz"}, {220, 330, 440}],
  "pans" -> N @ tjSon[{"voices", "pans"}, {-0.8, 0.0, 0.8}],
  "referenceDB" -> N @ tjSon[{"point", "reference_db"}, -20]|>;
If[!(VectorQ[tjOpts["centres"], NumericQ] && Length[tjOpts["centres"]] >= 3 && Min[tjOpts["centres"]] > 0),
  Print["  sonification.trajectory.voices.centres_hz must hold three positive frequencies; 220, 330 and 440 Hz are used."];
  tjOpts["centres"] = {220., 330., 440.}];
If[!(VectorQ[tjOpts["pans"], NumericQ] && Length[tjOpts["pans"]] >= 3 && Max[Abs[tjOpts["pans"]]] <= 1),
  Print["  sonification.trajectory.voices.pans must hold three positions from -1 to 1; -0.8, 0 and 0.8 are used."];
  tjOpts["pans"] = {-0.8, 0.0, 0.8}];
tjSound = If[mode === "voices", SonifyVoices[rows, tjGrid, tjOpts, cfg], SonifyPoint[rows, tjGrid, tjOpts, cfg]];
PrintTrajectoryMapping[mode, tjSound, names, tjOpts, tjUnits];

tjVoice = TrajectoryNarrationVoice[tjLanguage, If[ToLowerCase[tjLanguage] === "de", TrajectoryGermanSayVoices[], {}],
            STEMSpeechMode[], STEMSpeechVoiceSetting[]];
If[StringQ[tjVoice["note"]], Print["  ", tjVoice["note"]]];
tjLead = tjAnalysis["lead"];
introText = BuildTrajectoryIntroText[tjVoice["language"], <|
  "file" -> tjName, "format" -> If[tjSynthetic, "synthetic", tjTable["format"]], "mode" -> mode,
  "names" -> Rest[names], "duration" -> rows[[-1, 1]] - rows[[1, 1]], "units" -> tjUnits, "timeUnits" -> tjTimeUnits,
  "peak" -> <|"value" -> tjAnalysis["peaks"][[tjLead]]["value"], "time" -> tjAnalysis["peaks"][[tjLead]]["time"],
              "direction" -> tjLead|>|>];
outroText = BuildTrajectoryOutroText[tjVoice["language"], tjAnalysis["dominantPeriod"],
  tjAnalysis["damping"][[tjLead]]["zeta"], Lookup[tjAnalysis["damping"][[tjLead]], "ratio", Missing[]], tjTimeUnits];
introBuffer = TrajectorySpeak[introText, sr, tjVoice["voice"]];
outroBuffer = TrajectorySpeak[outroText, sr, tjVoice["voice"]];
PrintTrajectoryNarration[introText, outroText];
timing = ExportNarratedWAV[outWAV, introBuffer, tjSound["leftBuf"], tjSound["rightBuf"], outroBuffer, sr];
totalDurSec = timing["total"];
STEMDescribeWAV[outWAV, totalDurSec];
PrintTrajectoryTiming[timing];
Print[""];

(* ===== 4. Picture ===== *)
Print["[4/5] Rendering the XY plot animation..."];
STEMSay["Rendering the animation."];
{$gifFrames, $gifFps} = AnimateTrajectory[rows, Rest[names], {tjUnits, tjTimeUnits},
  tjName <> ", " <> mode <> " mode", outGIF,
  <|"intro" -> timing["intro"], "secondsPerSecond" -> tjSPS, "total" -> totalDurSec|>, tjFps];
STEMDescribeGIF[outGIF, $gifFrames, $gifFps];
SyncWAVToGIF[outGIF, outWAV];
STEMLoudnessLine[outWAV, -17.0];
Print[""];

(* ===== 5. Table ===== *)
Print["[5/5] Exporting data table..."];
ExportTrajectoryCSV[rows, names, mode, tjSound, tjOpts, timing["intro"], outCSV];
Print[""];

STEMHeading["Done"];
STEMSay["Trajectory " <> tjName <> " complete in " <> mode <> " mode. The total duration is " <>
  FmtDec[totalDurSec, 1] <> " seconds. Play audio: " <> STEMPlayCmd[outWAV]];

(* Exit code 2 if a GIF export failed; does nothing otherwise (stem-core) *)
STEMExitStatus[];
(* Exit code 1 if a correctness check failed. The smoke test (stem-core
   STEMRunApp) records that as FAIL; inside demo.wl ($STEMInHostRun) the
   run goes on, as with STEMExitStatus. *)
If[$failedChecks =!= {} && !TrueQ[$STEMInHostRun], Exit[1]];
