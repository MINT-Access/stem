#!/usr/bin/env wolframscript

(* ========================================================
   Lorenz Attractor — Entry Point
   Usage: wolframscript -file main.wl [-- [--key=value ...]]
          wolframscript -file main.wl -- --config-dump
          wolframscript -file main.wl -- --simulation.mode rossler
          wolframscript -file main.wl -- --simulation.mode=rossler
          wolframscript -file main.wl -- --simulation.lorenz.preset=stable
          wolframscript -file main.wl -- --simulation.lorenz.transient_seconds=0
          Note: --key value (space) also accepted in addition to --key=value.

   Modes (simulation.mode):
     lorenz (default) -- the attractor: CSV, GIF, WAV (SonifyTrajectory)
     rossler          -- the Rossler attractor, same pipeline
     divergence       -- two solutions delta apart in z, applied after a
                         transient of 20 time units from (1, 1, 1): one per
                         channel, the separation voice in the centre
                         (presets classic, close, stable; checks 1-2)
       wolframscript -file main.wl -- --simulation.mode=divergence --simulation.lorenz.divergence_preset=close
     lyapunov         -- the three Lyapunov exponents over rho, lambda1 as a
                         tone against 220 Hz (presets sweep, talk; checks 3-6)
       wolframscript -file main.wl -- --simulation.mode=lyapunov --simulation.lorenz.lyapunov_preset=talk
     maxima           -- the Lorenz map: one note per maximum of z (checks 7-10)
       wolframscript -file main.wl -- --simulation.mode=maxima

   The three chaos modes write <mode>_<preset>_audio.wav, <mode>_<preset>.gif
   and <mode>_<preset>_data.csv (maxima: maxima_audio.wav, maxima.gif,
   maxima_data.csv) to lorenz/output/, speak an intro and an outro, and
   exit with code 1 if one of their checks fails.
   ======================================================== *)

$CharacterEncoding = "UTF8";   (* text I/O; keep literals ASCII, see AGENTS.md *)
$projectRoot  = DirectoryName[$InputFileName];
$stemCoreRoot = FileNameJoin[{$projectRoot, "..", "stem-core"}];
Get[FileNameJoin[{$stemCoreRoot, "init.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "model.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "output.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "animate.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "sonify.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "speech.wl"}]];

(* Pre-process CLI args: convert "--key value" pairs to "--key=value"
   so both conventions work (ParseCliOverrides in stem-core requires =). *)
$rawArgs = Select[Rest[$ScriptCommandLine], # =!= "--" &];
$cliArgs = Module[{result = {}, i = 1, arg, next},
  While[i <= Length[$rawArgs],
    arg = $rawArgs[[i]];
    If[StringStartsQ[arg, "--"] && !StringContainsQ[arg, "="] &&
       arg =!= "--config-dump" &&
       i < Length[$rawArgs] &&
       !StringStartsQ[$rawArgs[[i + 1]], "--"],
      next = $rawArgs[[i + 1]];
      AppendTo[result, arg <> "=" <> next];
      i += 2,
      AppendTo[result, arg];
      i++
    ]
  ];
  result
];

(* --- Load config (exits here if --config-dump is present) --- *)
cfg  = LoadConfig["lorenz", $cliArgs];
mode = GetCfg[cfg, {"simulation","mode"}, "lorenz"];

(* Shared by the chaos modes (divergence, lyapunov, maxima): flat keys
   under simulation.lorenz.* and sonification.lorenz.*. *)
lzCfg[key_, default_] := GetCfg[cfg, {"simulation", "lorenz", key}, default];
lzSon[key_, default_] := GetCfg[cfg, {"sonification", "lorenz", key}, default];
$outDir = FileNameJoin[{$projectRoot, "output"}];
minHz   = N @ GetCfg[cfg, {"sonification", "pitch", "min_hz"}, 80];
maxHz   = N @ GetCfg[cfg, {"sonification", "pitch", "max_hz"}, 1200];
gifFps  = N @ GetCfg[cfg, {"animation", "fps"}, 10];
sr      = GetCfg[cfg, {"sonification", "sample_rate"}, 44100];
$failedChecks = {};

Which[

  (* ===== Lorenz attractor (default) ===== *)
  mode === "lorenz",

    (* A named preset (simulation.lorenz.preset, see $lorenzPresets) sets
       sigma, rho, beta, duration and start (1, 1, 1) and writes
       lorenz_*_<preset> files; without one the config values are used. *)
    preset    = GetCfg[cfg, {"simulation","lorenz","preset"}, ""];
    transient = N @ GetCfg[cfg, {"simulation","lorenz","transient_seconds"}, 5.0];
    If[preset =!= "" && !KeyExistsQ[$lorenzPresets, preset],
      Print["  Preset \"", preset, "\" is not a lorenz preset and is ignored; the presets are ",
            StringRiffle[Keys[$lorenzPresets], ", "], "."]; preset = ""];
    params = If[preset =!= "", LorenzPresetParams[preset],
      With[{ic = GetCfg[cfg, {"simulation","initial_conditions"}, {0.1, 0.0, 0.0}]},
        <|
          "Sigma"    -> GetCfg[cfg, {"simulation","lorenz","sigma"}, 10.0],
          "Rho"      -> GetCfg[cfg, {"simulation","lorenz","rho"},   28.0],
          "Beta"     -> GetCfg[cfg, {"simulation","lorenz","beta"},  8/3],
          "InitX"    -> N[ic[[1]]],
          "InitY"    -> N[ic[[2]]],
          "InitZ"    -> N[ic[[3]]],
          "TimeEnd"  -> GetCfg[cfg, {"simulation","duration"},       40.0],
          "TimeStep" -> GetCfg[cfg, {"simulation","timestep"},       0.005]
        |>]];
    suffix = If[preset =!= "", "_" <> preset, ""];

    STEMHeading["Lorenz Attractor"];
    runSeed = STEMRunSeed[cfg, 1];   (* simulation.seed; prints the seed line *)
    SeedRandom[runSeed];
    Print["  sigma = ", params["Sigma"],
          "   rho = ", params["Rho"],
          "   beta = ", FmtN[N[params["Beta"]], 4],
          If[preset =!= "", "   (preset " <> preset <> ": " <> $lorenzPresets[preset]["desc"] <> ")", ""]];
    Print["  Initial: (",
      params["InitX"], ", ",
      params["InitY"], ", ",
      params["InitZ"], ")"];
    Print["  The first ", FmtDec[transient], " s of the trajectory are discarded as transient; the next ",
          FmtDec[params["TimeEnd"]], " s are sonified, animated and exported."];
    Print[""];

    Print["[1/5] Solving Lorenz ODE..."];
    STEMSay["Solving Lorenz ODE"];
    solveParams = Append[params, "TimeEnd" -> transient + params["TimeEnd"]];
    If[preset =!= "" && TrueQ[$lorenzPresets[preset]["Dual"]],
      {solution, solution2} = DiscardTransient[#, transient] & /@ SolveLorenzPair[solveParams, 0.001],
      solution = DiscardTransient[SolveLorenz[solveParams], transient]];
    Print["  Computed ", Length[solution], " steps after the transient."];
    PrintSummary[solution, params];
    Print[""];

    Print["[2/5] Correctness checks..."];
    STEMSay["Running correctness checks"];
    (* Checks 1-3 use the run's sigma/rho/beta, except for a preset, where
       they use the canonical (10, 28, 8/3): check 3's benchmark is the
       rho = 28 exponent, and the stable preset (rho = 20) has none. *)
    chkP = If[preset =!= "", <|"Sigma" -> 10.0, "Rho" -> 28.0, "Beta" -> 8/3|>, params];
    If[preset =!= "", Print["  Checks 1 to 3 run at the canonical sigma = 10, rho = 28, beta = 8/3, ",
                            "not at the preset's parameters; check 4 uses this run's trajectory."]];
    $divChk   = LorenzDivergenceCheck[chkP["Sigma"], chkP["Rho"], N[chkP["Beta"]]];
    $eqChk    = LorenzEquilibriumCheck[chkP["Sigma"], chkP["Rho"], N[chkP["Beta"]]];
    $lyapChk  = LorenzLyapunovCheck[chkP["Sigma"], chkP["Rho"], N[chkP["Beta"]]];
    $boundChk = TrajectoryBoundedCheck[solution];
    PrintCorrectnessChecks[$divChk, $eqChk, $lyapChk, $boundChk];
    Print["    1. Constant phase-space divergence: ", FmtN[$divChk["expected"], 4],
          " everywhere (max deviation ", FmtN[$divChk["maxError"], 6], ")  (exact, tight tolerance)"];
    Print["    2. Equilibria satisfy f=0: origin + C+/C- = (",
          FmtN[$eqChk["cPlus"][[1]], 4], ",", FmtN[$eqChk["cPlus"][[2]], 4], ",",
          FmtN[$eqChk["cPlus"][[3]], 4], ") and its mirror (max residual ",
          FmtN[$eqChk["maxError"], 6], ")  (exact, tight tolerance)"];
    Print["    3. Largest Lyapunov exponent: ", FmtN[$lyapChk["lambda1"], 4],
          " vs benchmark ", FmtN[$lyapChk["benchmark"], 4],
          "  (empirical comparison, generous tolerance)"];
    Print["    4. Trajectory boundedness: no overflow/NaN, all coordinates finite  (sanity)"];
    Print[""];

    Print["[3/5] Exporting trajectory data..."];
    outCSV = FileNameJoin[{$projectRoot, "output", "lorenz_trajectory" <> suffix <> ".csv"}];
    ExportResults[solution, params, outCSV];
    STEMDescribeCSV[outCSV, Length[solution], 5];
    Print[""];

    Print["[4/5] Rendering animation..."];
    STEMSay["Rendering animation"];
    outGIF = FileNameJoin[{$projectRoot, "output", "lorenz_animation" <> suffix <> ".gif"}];
    {$gifFrames, $gifFps} = If[preset =!= "" && TrueQ[$lorenzPresets[preset]["Dual"]],
      ExportDualAnimation[solution, solution2, outGIF, solution[[-1, 1]], 150],
      ExportAnimation[solution, outGIF, solution[[-1, 1]], 150,
        If[preset =!= "", "Lorenz rho=" <> FmtN[params["Rho"], 4], "Lorenz Attractor"]]];
    STEMDescribeGIF[outGIF, $gifFrames, $gifFps];
    Print[""];

    Print["[5/5] Synthesising audio..."];
    STEMSay["Synthesising audio"];
    outWAV = FileNameJoin[{$projectRoot, "output", "lorenz_audio" <> suffix <> ".wav"}];
    $StemLastLimiter = None;
    ExportSonification[solution, params, cfg, outWAV];
    STEMDescribeWAV[outWAV, solution[[-1, 1]]];
    (* No peak limiter by default: on the default run it took 10.1 dB off
       the fast swings at the top of the pitch range and narrowed the
       loudest-to-quietest-second contrast by 6.7 dB, past the project's
       3 dB / 1 dB rule (docs/VERIFICATION_polish_task4.md). The WAV stays
       below -17 LUFS and says why. --audio.limiter.enabled=true turns it
       back on for lorenz mode. *)
    If[AssociationQ[$StemLastLimiter], STEMLimiterLine[outWAV]];
    SyncWAVToGIF[outGIF, outWAV];
    STEMLoudnessLine[outWAV, -17.0];
    If[!AssociationQ[$StemLastLimiter],
      STEMLoudnessShortfallLine[outWAV, -17.0,
        "the fast swings at the top of the pitch range and the apex clicks on them"]];
    STEMTimingLine[<|"notes" -> WAVDuration[outWAV]|>];
    Print[""],

  (* ===== Rossler attractor ===== *)
  mode === "rossler",

    ic        = GetCfg[cfg, {"simulation","initial_conditions"}, {0.1, 0.0, 0.0}];
    rBlock    = GetCfg[cfg, {"simulation","rossler"}, <|"a"->0.2,"b"->0.2,"c"->5.7|>];
    transient = N @ GetCfg[cfg, {"simulation","rossler","transient_seconds"}, 50.0];
    params = <|
      "A"       -> rBlock["a"],
      "B"       -> rBlock["b"],
      "C"       -> rBlock["c"],
      "InitX"   -> N[ic[[1]]],
      "InitY"   -> N[ic[[2]]],
      "InitZ"   -> N[ic[[3]]],
      "TimeEnd" -> GetCfg[cfg, {"simulation","duration"},  40.0],
      "TimeStep"-> GetCfg[cfg, {"simulation","timestep"}, 0.005]
    |>;

    STEMHeading["Rossler Attractor"];
    runSeed = STEMRunSeed[cfg, 1];   (* simulation.seed; prints the seed line *)
    SeedRandom[runSeed];
    Print["  a = ", params["A"],
          "   b = ", params["B"],
          "   c = ", params["C"]];
    Print["  Initial: (",
      params["InitX"], ", ",
      params["InitY"], ", ",
      params["InitZ"], ")"];
    Print["  The first ", FmtDec[transient], " s of the trajectory are discarded as transient; the next ",
          FmtDec[params["TimeEnd"]], " s are sonified, animated and exported."];
    Print[""];

    Print["[1/5] Solving Rossler ODE..."];
    STEMSay["Solving Rossler ODE"];
    solution = DiscardTransient[SolveRossler[Append[params, "TimeEnd" -> transient + params["TimeEnd"]]], transient];
    Print["  Computed ", Length[solution], " steps after the transient."];
    PrintSummary[solution, params];
    Print[""];

    Print["[2/5] Correctness checks..."];
    STEMSay["Running correctness checks"];
    $divChk   = RosslerDivergenceCheck[params["A"], params["B"], params["C"]];
    $eqChk    = RosslerEquilibriumCheck[params["A"], params["B"], params["C"]];
    $lyapChk  = RosslerLyapunovCheck[params["A"], params["B"], params["C"]];
    $boundChk = TrajectoryBoundedCheck[solution];
    PrintCorrectnessChecks[$divChk, $eqChk, $lyapChk, $boundChk];
    Print["    1. Divergence formula nabla.f = a+x-c (NOT constant, unlike Lorenz): ",
          "max deviation ", FmtN[$divChk["maxError"], 6], "  (exact, tight tolerance)"];
    Print["    2. Both equilibria satisfy f=0 (max residual ",
          FmtN[$eqChk["maxError"], 6], ")  (exact, tight tolerance)"];
    Print["    3. Largest Lyapunov exponent: ", FmtN[$lyapChk["lambda1"], 4],
          " vs benchmark ", FmtN[$lyapChk["benchmark"], 4],
          "  (empirical comparison, generous tolerance)"];
    Print["    4. Trajectory boundedness: no overflow/NaN, all coordinates finite  (sanity)"];
    Print[""];

    Print["[3/5] Exporting trajectory data..."];
    outCSV = FileNameJoin[{$projectRoot, "output", "rossler_trajectory.csv"}];
    ExportResults[solution, params, outCSV];
    STEMDescribeCSV[outCSV, Length[solution], 5];
    Print[""];

    Print["[4/5] Rendering animation..."];
    STEMSay["Rendering animation"];
    outGIF = FileNameJoin[{$projectRoot, "output", "rossler_animation.gif"}];
    {$gifFrames, $gifFps} = ExportAnimation[solution, outGIF, solution[[-1, 1]], 150, "Rossler Attractor"];
    STEMDescribeGIF[outGIF, $gifFrames, $gifFps];
    Print[""];

    Print["[5/5] Synthesising audio..."];
    STEMSay["Synthesising audio"];
    outWAV = FileNameJoin[{$projectRoot, "output", "rossler_audio.wav"}];
    ExportSonification[solution, params, cfg, outWAV];
    STEMDescribeWAV[outWAV, solution[[-1, 1]]];
    SyncWAVToGIF[outGIF, outWAV];
    STEMLoudnessLine[outWAV, -17.0];
    STEMTimingLine[<|"notes" -> WAVDuration[outWAV]|>];
    Print[""],

  (* ===== Divergence: two solutions delta apart ===== *)
  mode === "divergence",

    dvPreset = ToString @ lzCfg["divergence_preset", "classic"];
    If[dvPreset === "", dvPreset = "custom"];
    If[dvPreset =!= "custom" && !KeyExistsQ[$lorenzDivergencePresets, dvPreset],
      Print["  Preset \"", dvPreset, "\" is not a divergence preset; the presets are ",
            StringRiffle[Keys[$lorenzDivergencePresets], ", "], ", or custom. The custom keys are used."];
      dvPreset = "custom"];
    {dvRho, dvDelta} = If[dvPreset === "custom",
      {N @ lzCfg["divergence_rho", 28.0], N @ lzCfg["divergence_delta", 10^-6]},
      N @ Lookup[$lorenzDivergencePresets[dvPreset], {"rho", "delta"}]];
    dvTime  = N @ lzCfg["divergence_time", $lorenzDivergenceTime];
    dvTransient = Max[0.0, N @ lzCfg["divergence_transient", $lorenzDivergenceTransient]];
    dvTop   = N @ lzSon["separation_top", $lorenzSeparationTop];
    dvPairs = Round @ lzCfg["divergence_check_pairs", 20];
    dvSPU   = N @ lzSon["seconds_per_time_unit", 0.5];
    dvName  = "divergence_" <> dvPreset;
    outWAV = FileNameJoin[{$outDir, dvName <> "_audio.wav"}];
    outGIF = FileNameJoin[{$outDir, dvName <> ".gif"}];
    outCSV = FileNameJoin[{$outDir, dvName <> "_data.csv"}];

    STEMHeading["Lorenz System: Divergence of Two Solutions"];
    Print["  Mode: divergence", If[dvPreset =!= "custom", " (preset " <> dvPreset <> ")", ""]];
    Print["  The equations are x' = sigma (y - x), y' = x (rho - z) - y, z' = x y - b z, with sigma = 10, rho = ",
          FmtDec[dvRho, 4], " and b = 8/3."];
    dvParams = LorenzChaosParams[dvRho];
    dvStart  = LorenzTransientStart[dvParams, dvTransient];
    If[dvTransient > 0,
      Print["  One solution runs from (1, 1, 1) for a transient of ", FmtDec[dvTransient, 1], " time units and reaches (",
            StringRiffle[FmtDec[#, 4] & /@ dvStart, ", "], "); that is t = 0."];
      Print["  From there two solutions run for ", FmtDec[dvTime, 1], " time units: A from that point and B from ",
            LorenzSci[dvDelta], " higher in z."],
      Print["  Two solutions start at (1, 1, 1) and (1, 1, 1 + ", LorenzSci[dvDelta], ") and run for ", FmtDec[dvTime, 1],
            " time units; there is no transient."]];
    Print["  The integrator is lorenz mode's: NDSolve's automatic method with a largest step of ", FmtDec[$lorenzChaosMaxStep, 3], "."];
    Print["  The left channel follows the first solution, the right channel the second, and the centre tone their distance; one time unit lasts ",
          FmtDec[dvSPU, 3], " s."];
    Print[""];

    Print["[1/5] Integrating the two solutions..."];
    STEMSay["Integrating the two solutions."];
    dvPair = LorenzPairRuns[dvParams, dvDelta, dvTime, dvStart];
    dvAn   = LorenzPairAnalysis[dvPair, dvTop];
    PrintLorenzDivergenceSummary[dvPair, dvAn];
    (* the heard slope against lambda1: the reference value is rho = 28's *)
    dvLambdaRef = If[dvRho == 28.0, $lorenzLambda1Reference, Missing["NoReference"]];
    If[NumericQ[dvLambdaRef], PrintLorenzHeardSlope[dvAn, dvLambdaRef]];
    Print[""];

    Print["[2/5] Correctness checks..."];
    STEMSay["Running correctness checks"];
    dvC1 = DivergenceRateCheck[dvPairs];
    dvC2 = DivergenceDecayCheck[dvTransient];
    $failedChecks = PrintLorenzDivergenceChecks[dvC1, dvC2,
      If[dvAn["slopeKind"] === "growth" && dvRho == 28.0, dvAn["slope"], Missing[]]];
    Print[""];

    Print["[3/5] Sonifying the two solutions and their distance..."];
    STEMSay["Sonifying the two solutions."];
    dvSound = SonifyLorenzDivergence[dvPair, dvAn, dvSPU, minHz, maxHz, sr];
    Print["  Each channel's pitch follows y from ", FmtDec[dvSound["yRange"][[1]], 2], " to ", FmtDec[dvSound["yRange"][[2]], 2],
          " over ", FmtDec[minHz, 1], " to ", FmtDec[maxHz, 1], " Hz, lorenz mode's mapping."];
    Print["  The separation tone runs from ", FmtDec[dvSound["separationHz"][[1]], 1], " to ", FmtDec[dvSound["separationHz"][[2]], 1],
          " Hz: ", LorenzSci[dvDelta], " sounds at 220 Hz, ", FmtDec[dvTop, 1], " two octaves higher at 880 Hz, and ",
          LorenzSci[dvSound["floor"]], " or less two octaves lower at 55 Hz."];
    introText = BuildLorenzDivergenceIntroText[dvPreset, dvRho, dvDelta, dvTransient];
    outroText = BuildLorenzDivergenceOutroText[dvAn, dvC1, dvC2, dvLambdaRef];
    introBuffer = SpeakNarration[introText, sr];
    outroBuffer = SpeakNarration[outroText, sr];
    LorenzPrintNarration[introText, outroText];
    timing = ExportNarratedWAV[outWAV, introBuffer, dvSound["leftBuf"], dvSound["rightBuf"], outroBuffer, sr];
    If[NumericQ[dvSound["markerTime"]],
      Print["  The saturation marker (1320 Hz) sounds ", FmtDec[timing["intro"] + dvSound["markerTime"], 2], " s into the audio."]];
    totalDurSec = timing["total"];
    STEMDescribeWAV[outWAV, totalDurSec];
    LorenzPrintTiming[timing];
    Print[""];

    Print["[4/5] Rendering the trajectories and distance animation..."];
    STEMSay["Rendering the animation."];
    {$gifFrames, $gifFps} = AnimateLorenzDivergence[dvPair, dvAn, outGIF,
      <|"intro" -> timing["intro"], "secondsPerUnit" -> dvSPU, "total" -> totalDurSec|>, gifFps];
    STEMDescribeGIF[outGIF, $gifFrames, $gifFps];
    SyncWAVToGIF[outGIF, outWAV];
    STEMLoudnessLine[outWAV, -17.0];
    Print[""];

    Print["[5/5] Exporting data table..."];
    ExportLorenzDivergenceCSV[dvPair, timing["intro"], dvSPU, outCSV];
    Print[""],

  (* ===== Lyapunov: the three exponents over rho ===== *)
  mode === "lyapunov",

    lyPreset = ToString @ lzCfg["lyapunov_preset", "sweep"];
    If[lyPreset === "", lyPreset = "custom"];
    If[lyPreset =!= "custom" && !KeyExistsQ[$lorenzLyapunovPresets, lyPreset],
      Print["  Preset \"", lyPreset, "\" is not a lyapunov preset; the presets are ",
            StringRiffle[Keys[$lorenzLyapunovPresets], ", "], ", or custom. The custom keys are used."];
      lyPreset = "custom"];
    {lyStart, lyEnd, lyStep} = If[lyPreset === "custom",
      {N @ lzCfg["lyapunov_rho_start", 0.0], N @ lzCfg["lyapunov_rho_end", 30.0], N @ lzCfg["lyapunov_rho_step", 0.1]},
      Lookup[$lorenzLyapunovPresets[lyPreset], {"start", "end", "step"}]];
    lyTransient = N @ lzCfg["lyapunov_transient", 100.0];
    lyAverage   = N @ lzCfg["lyapunov_average", 1000.0];
    lyDt        = N @ lzCfg["lyapunov_renormalise_every", 0.1];
    lySub       = Round @ lzCfg["lyapunov_substeps", 20];
    lyCheckAvg  = N @ lzCfg["lyapunov_check_average", 10000.0];
    lySPS       = N @ lzSon["lyapunov_seconds_per_step", 0.2];
    lyRefHz     = N @ lzSon["lyapunov_reference_hz", 220];
    lyOPU       = N @ lzSon["lyapunov_octaves_per_unit", 1.0];
    lyFloor     = N @ lzSon["lyapunov_floor", -0.5];
    lyAnnounce  = TrueQ @ lzSon["lyapunov_announcements", True];
    lyRhos      = LorenzRhoGrid[lyStart, lyEnd, lyStep];
    lyName = "lyapunov_" <> lyPreset;
    outWAV = FileNameJoin[{$outDir, lyName <> "_audio.wav"}];
    outGIF = FileNameJoin[{$outDir, lyName <> ".gif"}];
    outCSV = FileNameJoin[{$outDir, lyName <> "_data.csv"}];

    STEMHeading["Lorenz System: Lyapunov Exponents over rho"];
    Print["  Mode: lyapunov", If[lyPreset =!= "custom", " (preset " <> lyPreset <> ")", ""]];
    Print["  The equations are x' = sigma (y - x), y' = x (rho - z) - y, z' = x y - b z, with sigma = 10 and b = 8/3."];
    Print["  rho runs from ", FmtDec[lyStart, 4], " to ", FmtDec[lyEnd, 4], " in steps of ", FmtDec[lyStep, 4], ", ", Length[lyRhos],
          " values, each from (1, 1, 1)."];
    Print["  At each rho the three exponents come from Benettin's method: three tangent vectors, QR every ", FmtDec[lyDt, 3],
          " time units, a transient of ", FmtDec[lyTransient, 1], " and an average over ", FmtDec[lyAverage, 1], " time units."];
    Print["  The state and the variational equations are advanced by the classical Runge-Kutta method with steps of ",
          FmtDec[lyDt / lySub, 4], " time units."];
    Print["  The tone is ", FmtDec[lyRefHz], " Hz at lambda = 0 and rises ", FmtDec[lyOPU], " octave per unit of lambda1; lambda1 below ",
          FmtDec[lyFloor, 2], " sounds at that floor. Each step of rho lasts ", FmtDec[lySPS, 3], " s."];
    KeyValueMap[If[#2 <= 0,
      Print["  [WARNING] With floor ", FmtDec[lyFloor, 2], " and ", FmtDec[lyOPU], " octave per unit, harmonic ", #1,
            " of the lambda tone passes through the reference tone at lambda = ", FmtDec[-Log2[N[#1]] / lyOPU, 3],
            ", so a beat there is not a zero crossing."]] &, LyapunovHarmonicClearance[lyFloor, lyOPU]];
    Print[""];

    Print["[1/5] Computing the exponents..."];
    STEMSay["Computing the Lyapunov exponents."];
    lySweep = LorenzSpectrumSweep[lyRhos, $lorenzChaosStart, lyTransient, lyAverage, lyDt, lySub];
    Print["  The exponents took ", FmtDec[lySweep["seconds"], 1], " s for ", Length[lyRhos], " values of rho."];
    Print["  lambda1 ranges from ", FmtDec[Min[lySweep["lambda1"]], 4], " to ", FmtDec[Max[lySweep["lambda1"]], 4],
          " and is positive at ", Count[lySweep["lambda1"], v_ /; v > 0], " of ", Length[lyRhos], " values of rho."];
    Print[""];

    Print["[2/5] Correctness checks..."];
    STEMSay["Running correctness checks"];
    lyChecks = <|3 -> LorenzSumCheck[lySweep], 4 -> LorenzOriginCheck[lySweep],
                 5 -> LorenzClassicCheck[$lorenzChaosStart, lyTransient, lyCheckAvg, lyDt, lySub],
                 6 -> LorenzStabilityCheck[lySweep]|>;
    $failedChecks = PrintLorenzLyapunovChecks[lyChecks];
    Print[""];

    Print["[3/5] Sonifying the largest exponent..."];
    STEMSay["Sonifying the exponents."];
    lyPlan  = LorenzAnnouncementPlan[lyRhos, lySweep["lambda1"]];
    lySound = SonifyLorenzLyapunov[lyRhos, lySweep["lambda1"], lyFloor, lySPS, lyRefHz, lyOPU, lyPlan, lyAnnounce, sr];
    Print["  The lambda tone runs from ", FmtDec[lySound["toneHzRange"][[1]], 1], " to ", FmtDec[lySound["toneHzRange"][[2]], 1],
          " Hz, with an A-weighted level correction of ", FmtDec[lySound["gainRangeDB"][[1]], 1], " to ", FmtDec[lySound["gainRangeDB"][[2]], 1], " dB."];
    introText = BuildLorenzLyapunovIntroText[lyPreset, lyStart, lyEnd];
    outroText = BuildLorenzLyapunovOutroText[lyChecks[3], lyChecks[4], lyChecks[5], lyChecks[6]];
    introBuffer = SpeakNarration[introText, sr];
    outroBuffer = SpeakNarration[outroText, sr];
    LorenzPrintNarration[introText, outroText];
    timing = ExportNarratedWAV[outWAV, introBuffer, lySound["leftBuf"], lySound["rightBuf"], outroBuffer, sr];
    totalDurSec = timing["total"];
    STEMDescribeWAV[outWAV, totalDurSec];
    LorenzPrintTiming[timing];
    PrintLorenzAnnouncements[lyRhos, lySound, timing["intro"]];
    Print[""];

    Print["[4/5] Rendering the exponent curve animation..."];
    STEMSay["Rendering the exponent curve."];
    {$gifFrames, $gifFps} = AnimateLorenzLyapunov[lyRhos, lySweep["exponents"], lyFloor, #["value"] & /@ lyPlan, outGIF,
      <|"intro" -> timing["intro"], "stepDuration" -> lySPS, "total" -> totalDurSec|>];
    STEMDescribeGIF[outGIF, $gifFrames, $gifFps];
    SyncWAVToGIF[outGIF, outWAV];
    STEMLoudnessLine[outWAV, -17.0];
    Print[""];

    Print["[5/5] Exporting data table..."];
    ExportLorenzLyapunovCSV[lySweep, timing["intro"], lySPS, outCSV];
    Print[""],

  (* ===== Maxima: the Lorenz map ===== *)
  mode === "maxima",

    mxRho       = N @ lzCfg["maxima_rho", 28.0];
    mxTransient = N @ lzCfg["maxima_transient", 50.0];
    mxTime      = N @ lzCfg["maxima_time", 500.0];
    mxBins      = Round @ lzCfg["maxima_bins", 50];
    mxNPS       = N @ lzSon["notes_per_second", 4];
    mxLowHz     = N @ lzSon["maxima_low_hz", 220];
    mxMaxNotes  = Round @ lzSon["maxima_max_notes", 0];
    outWAV = FileNameJoin[{$outDir, "maxima_audio.wav"}];
    outGIF = FileNameJoin[{$outDir, "maxima.gif"}];
    outCSV = FileNameJoin[{$outDir, "maxima_data.csv"}];

    STEMHeading["Lorenz System: the Lorenz Map"];
    Print["  Mode: maxima"];
    Print["  The equations are x' = sigma (y - x), y' = x (rho - z) - y, z' = x y - b z, with sigma = 10, rho = ",
          FmtDec[mxRho, 4], " and b = 8/3, from (1, 1, 1)."];
    Print["  After a transient of ", FmtDec[mxTransient, 1], " time units, the successive maxima z_1, z_2, ... of z(t) are taken over ",
          FmtDec[mxTime, 1], " time units; the Lorenz map is z_{n+1} against z_n."];
    Print["  The integrator is lorenz mode's: NDSolve's automatic method with a largest step of ", FmtDec[$lorenzChaosMaxStep, 3],
          "; each maximum is refined by a parabola through three samples."];
    Print[""];

    Print["[1/5] Integrating and finding the maxima of z..."];
    STEMSay["Finding the maxima."];
    mxRun = LorenzMaxima[LorenzChaosParams[mxRho], $lorenzChaosStart, mxTransient, mxTime];
    If[Length[mxRun["z"]] < 10,
      Print["Error: z(t) has only ", Length[mxRun["z"]], " maxima at rho = ", FmtDec[mxRho, 4],
            ", too few for a map (the solution settles on a fixed point); use a rho with a chaotic attractor, such as 28."];
      Exit[1]];
    mxAn = LorenzMapAnalysis[mxRun["z"], mxBins];
    PrintLorenzMapSummary[mxRun, mxAn];
    Print[""];

    Print["[2/5] Correctness checks..."];
    STEMSay["Running correctness checks"];
    mxChecks = <|7 -> MaximaRateCheck[mxRun], 8 -> MapSingleValuedCheck[mxAn], 9 -> MapSlopeCheck[mxAn], 10 -> MapCuspCheck[mxAn]|>;
    $failedChecks = PrintLorenzMapChecks[mxChecks];
    Print[""];

    Print["[3/5] Sonifying the maxima..."];
    STEMSay["Sonifying the maxima."];
    mxPlayed = If[mxMaxNotes > 0, Take[mxRun["z"], UpTo[mxMaxNotes]], mxRun["z"]];
    mxSound = SonifyLorenzMap[mxPlayed, mxAn["cusp"], mxNPS, mxLowHz, sr];
    Print["  ", Length[mxPlayed], " of the ", Length[mxRun["z"]], " maxima are played, ", FmtDec[mxNPS, 2], " notes per second."];
    Print["  The pitch runs over two octaves, from ", FmtDec[mxSound["pitchRange"][[1]], 1], " Hz at z = ", FmtDec[mxSound["range"][[1]], 2],
          " to ", FmtDec[mxSound["pitchRange"][[2]], 1], " Hz at z = ", FmtDec[mxSound["range"][[2]], 2], "."];
    Print["  A click marks ", Count[mxSound["crossed"], True], " notes whose maximum lies on the other side of the cusp, z = ",
          FmtDec[mxAn["cusp"], 3], ", from the one before."];
    introText = BuildLorenzMaximaIntroText[mxRho, mxNPS, Length[mxPlayed]];
    outroText = BuildLorenzMaximaOutroText[mxChecks[7], mxChecks[8], mxChecks[9], mxChecks[10]];
    introBuffer = SpeakNarration[introText, sr];
    outroBuffer = SpeakNarration[outroText, sr];
    LorenzPrintNarration[introText, outroText];
    timing = ExportNarratedWAV[outWAV, introBuffer, mxSound["leftBuf"], mxSound["rightBuf"], outroBuffer, sr];
    totalDurSec = timing["total"];
    STEMDescribeWAV[outWAV, totalDurSec];
    LorenzPrintTiming[timing];
    Print[""];

    Print["[4/5] Rendering the map animation..."];
    STEMSay["Rendering the map."];
    {$gifFrames, $gifFps} = AnimateLorenzMap[mxPlayed, mxAn["cusp"], outGIF,
      <|"intro" -> timing["intro"], "noteDuration" -> mxSound["noteDuration"], "total" -> totalDurSec|>, mxNPS];
    STEMDescribeGIF[outGIF, $gifFrames, $gifFps];
    SyncWAVToGIF[outGIF, outWAV];
    STEMLoudnessLine[outWAV, -17.0];
    Print[""];

    Print["[5/5] Exporting data table..."];
    ExportLorenzMapCSV[mxRun, mxSound, mxAn["cusp"], timing["intro"], outCSV];
    Print[""],

  (* ===== Unknown mode ===== *)
  True,
    Print["Error: unknown simulation.mode \"", mode, "\" \[LongDash] expected lorenz, rossler, divergence, lyapunov or maxima."];
    Exit[1]

];

STEMHeading["Done"];
STEMSay["Complete. Play audio: " <> STEMPlayCmd[outWAV]];

(* Exit code 2 if a GIF export failed; does nothing otherwise (stem-core) *)
STEMExitStatus[];
(* Exit code 1 if a correctness check of a chaos mode (divergence,
   lyapunov, maxima) failed, as in oscillator/. The smoke test (stem-core
   STEMRunApp) records that as FAIL; inside demo.wl ($STEMInHostRun) the
   run goes on. lorenz and rossler modes keep their diagnostic-only
   checks. *)
If[$failedChecks =!= {} && !TrueQ[$STEMInHostRun], Exit[1]];
