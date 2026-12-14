#!/usr/bin/env wolframscript

(* ========================================================
   Nonlinear Oscillators -- Entry Point

   The driven damped pendulum (DDP),
     phi'' + 2 beta phi' + omega0^2 Sin[phi] = gamma omega0^2 Cos[omega t],
   and its period-doubling route to chaos (Taylor, Classical Mechanics,
   chapter 12, sections 12.4-12.6). First of a planned set of modes:
   iterate now; sweep (bifurcation over gamma), divergence and lyapunov
   to follow.

   Usage:
     wolframscript -file main.wl [-- [--key=value ...]]
     wolframscript -file main.wl -- --config-dump
     wolframscript -file main.wl -- --simulation.oscillator.preset=period4
     wolframscript -file main.wl -- --simulation.oscillator.preset=chaos
     wolframscript -file main.wl -- --simulation.oscillator.preset=custom --simulation.oscillator.gamma=1.09
     wolframscript -file main.wl -- --sonification.seconds_per_period=0.5

   Presets (gamma, phi(0)): linear, period1, period2 (default), period4,
   period8, subharmonic, period3, chaos, window, rolling. A named preset
   sets gamma, phi(0) and the run length (60 drive periods, 100 for
   chaos, window and rolling); preset=custom uses the gamma, phi0, dphi0
   and n_periods keys.

   Modes:
     iterate (default) -- one run at fixed gamma: a tone follows the
                          wrapped angle, a click marks every drive
                          maximum t = n T, an 880 Hz marker the end of
                          the transient; spoken intro and outro
     sweep             -- the bifurcation diagram over gamma (presets
                          cascade, overview, talk): dynamical's sweep
                          sound, spoken period changes, a progressive
                          diagram; checks 10-14 (cascade) and 15
                          (overview)
       wolframscript -file main.wl -- --simulation.mode=sweep
       wolframscript -file main.wl -- --simulation.mode=sweep --simulation.oscillator.sweep.preset=overview

   Every run first computes and prints the nine correctness checks
   (decay rate, linear amplitude, energy balance, Taylor's tables, the
   cascade's periods, its thresholds, sensitivity in chaos, convergence
   in the window, the rolling preset's rotations in 18 cycles). A failed check is printed as [FAIL]; the outputs are
   still written and the run exits with code 1.

   Outputs (oscillator/output/):
     iterate_<preset>_audio.wav / iterate_<preset>.gif / iterate_<preset>_data.csv
     sweep_<preset>_audio.wav / sweep_<preset>.gif / sweep_<preset>_data.csv
     divergence_<preset>_audio.wav / divergence_<preset>.gif / divergence_<preset>_data.csv
     lyapunov_<preset>_audio.wav / lyapunov_<preset>.gif / lyapunov_<preset>_data.csv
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

cfg  = LoadConfig["oscillator", $cliArgs];
mode = GetCfg[cfg, {"simulation", "mode"}, "iterate"];

$outDir = FileNameJoin[{$projectRoot, "output"}];
If[!DirectoryQ[$outDir], CreateDirectory[$outDir]];

oscCfg[key_, default_] := GetCfg[cfg, {"simulation", "oscillator", key}, default];
preset      = ToString @ oscCfg["preset", "period2"];
gammaCfg    = N @ oscCfg["gamma", 1.078];
phi0Cfg     = N @ oscCfg["phi0", 0.0];
dphi0Cfg    = N @ oscCfg["dphi0", 0.0];
periodsCfg  = Round @ oscCfg["n_periods", 60];
transient   = Round @ oscCfg["transient_periods", 30];
tolerance   = N @ oscCfg["period_tolerance", 0.01];
maxPeriod   = Round @ oscCfg["max_period", 32];
ddpParams   = DDPParameters[N @ oscCfg["drive_period", 1.0], N @ oscCfg["omega0_over_omega", 1.5],
                            N @ oscCfg["beta_over_omega0", 0.25]];
secondsPerPeriod = N @ GetCfg[cfg, {"sonification", "seconds_per_period"}, 1.0];
minHz       = N @ GetCfg[cfg, {"sonification", "pitch", "min_hz"}, 220];
maxHz       = N @ GetCfg[cfg, {"sonification", "pitch", "max_hz"}, 660];
gifFps      = N @ GetCfg[cfg, {"animation", "fps"}, 10];
sr          = GetCfg[cfg, {"sonification", "sample_rate"}, 44100];
itLayer     = ToString @ RenamedCfg[cfg, {"sonification", "oscillator", "layer"},
                            {"sonification", "oscillator", "iterate", "layer"}, "both"];
itLowHz     = N @ RenamedCfg[cfg, {"sonification", "oscillator", "poincare_low_hz"},
                            {"sonification", "oscillator", "iterate", "poincare_low_hz"}, 440];
itAudioTransient = Round @ RenamedCfg[cfg, {"simulation", "oscillator", "transient_periods_audio"},
                            {"simulation", "oscillator", "iterate", "transient_periods_audio"}, 20];

STEMHeading["Nonlinear Oscillators: Driven Damped Pendulum"];
Print["  Mode: ", mode];
Print[""];

(* The checks use Taylor's parameters, whatever the config says, since
   their references are Taylor's numbers. *)
Print["[1/5] Correctness checks..."];
STEMSay["Running correctness checks"];
$checkParams = DDPParameters[];
$sys100 = DDPSystem[$checkParams, 100];
$sys60  = DDPSystem[$checkParams, 60];
$checks = <|
  1 -> DecayRateCheck[$checkParams],
  2 -> LinearAmplitudeCheck[$sys60, 30],
  3 -> EnergyBalanceCheck[$sys100],
  4 -> TaylorTableCheck[$sys60, 30, 0.01, 32],
  5 -> CascadeCheck[$sys60, 30, 0.01, 32],
  6 -> ThresholdCheck[$sys60],
  7 -> SensitivityCheck[$sys100],
  8 -> WindowCheck[$sys100],
  9 -> RollingRotationCheck[$sys100]
|>;
$failedChecks = PrintChecks[$checks];
Print[""];

Which[

  (* ===== Iterate mode ===== *)
  mode === "iterate",

    If[preset === "", preset = "custom"];
    If[preset =!= "custom" && !KeyExistsQ[$oscillatorPresets, preset],
      Print["  Preset \"", preset, "\" is not an iterate-mode preset; the presets are ",
            StringRiffle[Keys[$oscillatorPresets], ", "], ", or custom. The custom keys are used."];
      preset = "custom"];
    {itGamma, itPhi0, itPeriods} = If[preset === "custom",
      {gammaCfg, phi0Cfg, periodsCfg},
      Lookup[$oscillatorPresets[preset], {"gamma", "phi0", "periods"}]];
    itDphi0 = If[preset === "custom", dphi0Cfg, 0.0];
    itName  = "iterate_" <> preset;
    outWAV = FileNameJoin[{$outDir, itName <> "_audio.wav"}];
    outGIF = FileNameJoin[{$outDir, itName <> ".gif"}];
    outCSV = FileNameJoin[{$outDir, itName <> "_data.csv"}];

    PrintParameters[ddpParams, <|"gamma" -> itGamma, "preset" -> preset, "phi0" -> itPhi0, "dphi0" -> itDphi0,
      "periods" -> itPeriods, "transient" -> transient, "tolerance" -> tolerance, "maxPeriod" -> maxPeriod,
      "secondsPerPeriod" -> secondsPerPeriod, "minHz" -> minHz, "maxHz" -> maxHz|>];
    Print[""];

    Print["[2/5] Integrating the pendulum..."];
    STEMSay["Integrating the pendulum with gamma equal to " <> FmtDec[itGamma, 4] <> "."];
    itRun     = DDPRun[DDPSystem[ddpParams, itPeriods], itGamma, itPhi0, itDphi0];
    itSummary = RunSummary[itRun, transient, tolerance, maxPeriod];
    PrintPoincareSamples[itSummary["samples"], transient, 16];
    PrintRunSummary[itSummary, itRun, preset];
    Print[""];

    Print["[3/5] Sonifying the motion..."];
    STEMSay["Sonifying the motion."];
    If[!MemberQ[$iterateLayers, itLayer],
      Print["  Layer \"", itLayer, "\" is not an iterate layer; the layers are ", StringRiffle[$iterateLayers, ", "],
            ". The both layer is used."];
      itLayer = "both"];
    itSound = SonifyIterateLayers[itRun, itSummary["samples"], secondsPerPeriod, transient, itAudioTransient,
      tolerance, minHz, maxHz, itLowHz, itLayer, sr];
    PrintIterateLayer[itSound, itLayer, transient, itAudioTransient, secondsPerPeriod, tolerance];
    If[itLayer =!= "poincare",
      Print["  The tone ranges from ", FmtDec[itSound["pitchRange"][[1]], 1], " to ", FmtDec[itSound["pitchRange"][[2]], 1],
            " Hz", If[itLayer === "both", ", ducked to " <> FmtDec[$poincareNote["duckGain"], 2] <> " while a note plays", ""], "."]];
    Print["  ", Length[itSound["clickTimes"]], " clicks mark the drive maxima ", FmtDec[secondsPerPeriod, 3], " s apart."];
    introText = BuildIterateIntroText[preset, itGamma, itPhi0, itLayer];
    outroText = BuildIterateOutroText[itSummary["period"]];
    introBuffer = SpeakNarration[introText, sr];
    outroBuffer = SpeakNarration[outroText, sr];
    PrintNarration[introText, outroText];
    timing = ExportNarratedWAV[outWAV, introBuffer, itSound["leftBuf"], itSound["rightBuf"], outroBuffer, sr];
    If[NumericQ[itSound["markerTime"]],
      Print["  The end-of-transient marker (880 Hz) sounds at t = ", If[itLayer === "angle", transient, itAudioTransient], " T, ",
            FmtDec[timing["intro"] + itSound["markerTime"], 2], " s into the audio."]];
    totalDurSec = timing["total"];
    STEMDescribeWAV[outWAV, totalDurSec];
    PrintTiming[timing];
    Print[""];

    Print["[4/5] Rendering the pendulum and phase portrait animation..."];
    STEMSay["Rendering the animation."];
    {$gifFrames, $gifFps} = AnimateIterate[itRun, outGIF,
      <|"intro" -> timing["intro"], "secondsPerPeriod" -> secondsPerPeriod, "total" -> totalDurSec|>,
      transient, gifFps];
    STEMDescribeGIF[outGIF, $gifFrames, $gifFps];
    SyncWAVToGIF[outGIF, outWAV];
    STEMLoudnessLine[outWAV, -17.0];
    Print[""];

    Print["[5/5] Exporting data table..."];
    ExportIterateCSV[itRun, itSummary["samples"], transient, timing["intro"], secondsPerPeriod, minHz, maxHz, outCSV];
    Print[""];

    STEMHeading["Done"];
    STEMSay[
      "Iteration complete at gamma equals " <> FmtDec[itGamma, 4] <> ". " <>
      If[IntegerQ[itSummary["period"]["period"]],
        "The motion repeats " <> SpokenCycles[itSummary["period"]["period"]] <> ". ",
        "No period up to " <> ToString[itSummary["period"]["testedUpTo"]] <> " drive cycles was found. "] <>
      "Play audio: " <> STEMPlayCmd[outWAV]
    ],

  (* ===== Sweep mode ===== *)
  mode === "sweep",

    swCfg[key_, default_] := GetCfg[cfg, {"simulation", "oscillator", "sweep", key}, default];
    swPreset = ToString @ swCfg["preset", "cascade"];
    If[swPreset === "", swPreset = "custom"];
    If[swPreset =!= "custom" && !KeyExistsQ[$sweepPresets, swPreset],
      Print["  Preset \"", swPreset, "\" is not a sweep preset; the presets are ",
            StringRiffle[Keys[$sweepPresets], ", "], ", or custom. The custom keys are used."];
      swPreset = "custom"];
    {swStart, swEnd, swStep, swQuantity, swMinSteps} = If[swPreset === "custom",
      {N @ swCfg["gamma_start", 1.06], N @ swCfg["gamma_end", 1.087], N @ swCfg["gamma_step", 0.0001],
       ToString @ swCfg["quantity", "phi"], Round @ swCfg["announce_min_steps", 1]},
      Lookup[$sweepPresets[swPreset], {"start", "end", "step", "quantity", "minSteps"}]];
    If[!MemberQ[{"phi", "phi_dot"}, swQuantity],
      Print["  The quantity \"", swQuantity, "\" is not phi or phi_dot; phi is used."]; swQuantity = "phi"];
    swPhi0      = N @ swCfg["phi0", -Pi / 2];
    swDphi0     = N @ swCfg["dphi0", 0.0];
    swTransient = Round @ swCfg["transient_periods", 500];
    swSamples   = Round @ swCfg["samples", 100];
    swTol       = N @ swCfg["period_tolerance", 0.001];
    swMaxPeriod = Round @ swCfg["max_period", 50];
    swMaxWindow = swCfg["announce_max_window_period", 6];
    swNoteDur   = N @ GetCfg[cfg, {"sonification", "sweep", "note_duration"}, 0.08];
    swNotes     = Round @ GetCfg[cfg, {"sonification", "sweep", "notes_per_step"}, 8];
    swAnnounce  = TrueQ @ GetCfg[cfg, {"sonification", "sweep", "announcements"}, True];
    swPlotRange = ToString @ GetCfg[cfg, {"sonification", "oscillator", "sweep_plot_range"}, "fit"];
    If[!MemberQ[$sweepPlotRanges, swPlotRange],
      Print["  The sweep plot range \"", swPlotRange, "\" is not ", StringRiffle[$sweepPlotRanges, " or "], "; fit is used."];
      swPlotRange = "fit"];
    swGammas    = SweepGrid[swStart, swEnd, swStep];
    swPlotGammaMax = GetCfg[cfg, {"sonification", "oscillator", "sweep_plot_gamma_max"}, None];
    Which[
      !NumericQ[swPlotGammaMax], swPlotGammaMax = None,
      swPlotGammaMax < First[swGammas],
        Print["  sweep_plot_gamma_max ", FmtDec[swPlotGammaMax, 4], " lies below the sweep; the whole sweep sets the axis."];
        swPlotGammaMax = None];
    swName  = "sweep_" <> swPreset;
    outWAV = FileNameJoin[{$outDir, swName <> "_audio.wav"}];
    outGIF = FileNameJoin[{$outDir, swName <> ".gif"}];
    outCSV = FileNameJoin[{$outDir, swName <> "_data.csv"}];

    PrintSweepParameters[ddpParams, <|"preset" -> swPreset, "start" -> swStart, "end" -> swEnd, "step" -> swStep,
      "nSteps" -> Length[swGammas], "phi0" -> swPhi0, "dphi0" -> swDphi0, "transient" -> swTransient,
      "samples" -> swSamples, "tolerance" -> swTol, "maxPeriod" -> swMaxPeriod, "quantity" -> swQuantity,
      "notesPerStep" -> swNotes, "noteDuration" -> swNoteDur, "minSteps" -> swMinSteps, "maxWindow" -> swMaxWindow|>];
    Print[""];

    Print["[2/5] Sweeping gamma..."];
    STEMSay["Sweeping gamma from " <> FmtDec[swStart, 4] <> " to " <> FmtDec[swEnd, 4] <> "."];
    swRun = SweepRun[ddpParams, swGammas, swPhi0, swDphi0, swTransient, swSamples, swTol, swMaxPeriod];
    Print["  The sweep took ", FmtDec[swRun["seconds"], 1], " s for ", Length[swGammas], " values of gamma."];
    PrintSweepIntervals[swRun];
    Print[""];

    (* Checks 10-14 (cascade) and 15 (overview) use Taylor's parameters,
       as checks 1-9 do; they need the preset's own grid. *)
    $sweepChecks = Which[
      swPreset === "cascade",
        Module[{c10 = SweepThresholdCheck[DDPFlowSystem[$checkParams], swRun]},
          <|10 -> c10, 11 -> FeigenbaumRatioCheck[c10], 12 -> GammaCCheck[c10],
            13 -> WindowSixCheck[swRun], 14 -> IterateConsistencyCheck[$checkParams, swRun]|>],
      swPreset === "overview", <|15 -> OverviewCheck[swRun]|>,
      True, <||>];
    $failedChecks = Join[$failedChecks, PrintSweepChecks[$sweepChecks]];
    Print[""];

    Print["[3/5] Sonifying the sweep..."];
    STEMSay["Sonifying the sweep."];
    (* The doubling words are spoken at the bisected thresholds of the
       cascade from -Pi/2 (CascadeThresholds), windows where the grid
       finds them. *)
    swAnchors = If[Abs[swPhi0 + Pi / 2] < 10^-9 && Abs[swDphi0] < 10^-12,
      CascadeAnchors[CascadeThresholds[ddpParams], swPhi0, swDphi0], <||>];
    PrintAnchors[swAnchors, swStart, swEnd];
    swPlan  = SweepAnnouncementPlan[swGammas, swRun["periods"], swMinSteps, swMaxWindow, swAnchors];
    swSound = SonifySweepDDP[swRun, swQuantity, swNoteDur, swNotes, swPlan, swAnnounce, sr];
    Print["  The ", Length[swSound["noteValues"]], " notes map ", If[swQuantity === "phi", "phi", "phi'"], " from ",
          FmtN[swSound["range"][[1]], 5], " to ", FmtN[swSound["range"][[2]], 5], " onto three octaves of the minor pentatonic scale from 130.81 Hz."];
    introText = BuildSweepIntroText[swPreset, swStart, swEnd, swPhi0, swQuantity];
    outroText = BuildSweepOutroText[SweepThresholdsFound[swSound["plan"], swGammas]];
    introBuffer = SpeakNarration[introText, sr];
    outroBuffer = SpeakNarration[outroText, sr];
    PrintNarration[introText, outroText];
    timing = ExportNarratedWAV[outWAV, introBuffer, swSound["leftBuf"], swSound["rightBuf"], outroBuffer, sr];
    totalDurSec = timing["total"];
    STEMDescribeWAV[outWAV, totalDurSec];
    PrintTiming[timing];
    PrintSweepAnnouncements[swRun, swSound, timing["intro"]];
    PrintSweepThresholds[swRun, swSound["plan"]];
    Print[""];

    Print["[4/5] Rendering the bifurcation diagram animation..."];
    STEMSay["Rendering the bifurcation diagram."];
    swRange = SweepPlotRange[swRun, swQuantity, swPlotRange, swPlotGammaMax];
    PrintSweepPlotRange[swRange, swQuantity, swPlotRange, swPlotGammaMax];
    {$gifFrames, $gifFps} = AnimateSweep[swRun, swQuantity, swSound["markers"], outGIF,
      <|"intro" -> timing["intro"], "stepDuration" -> swSound["stepDuration"], "total" -> totalDurSec|>,
      swRange["range"]];
    STEMDescribeGIF[outGIF, $gifFrames, $gifFps];
    SyncWAVToGIF[outGIF, outWAV];
    STEMLoudnessLine[outWAV, -17.0];
    Print[""];

    Print["[5/5] Exporting data table..."];
    ExportSweepCSV[swRun, swQuantity, swNotes, swSound, timing["intro"], outCSV];
    Print[""];

    STEMHeading["Done"];
    STEMSay["Sweep complete, with gamma from " <> FmtDec[swStart, 4] <> " to " <> FmtDec[swEnd, 4] <>
      ". The total duration is " <> FmtDec[totalDurSec, 1] <> " seconds. Play audio: " <> STEMPlayCmd[outWAV]],

  (* ===== Divergence mode ===== *)
  mode === "divergence",

    dvCfg[key_, default_] := GetCfg[cfg, {"simulation", "oscillator", "divergence", key}, default];
    dvPreset = ToString @ dvCfg["preset", "chaos"];
    If[dvPreset === "", dvPreset = "custom"];
    If[dvPreset =!= "custom" && !KeyExistsQ[$divergencePresets, dvPreset],
      Print["  Preset \"", dvPreset, "\" is not a divergence preset; the presets are ",
            StringRiffle[Keys[$divergencePresets], ", "], ", or custom. The custom keys are used."];
      dvPreset = "custom"];
    {dvGamma, dvDelta} = If[dvPreset === "custom", {N @ dvCfg["gamma", 1.105], N @ dvCfg["delta", 10^-4]},
      N @ Lookup[$divergencePresets[dvPreset], {"gamma", "delta"}]];
    dvPeriods = Round @ dvCfg["n_periods", $divergencePeriods];
    dvName = "divergence_" <> dvPreset;
    outWAV = FileNameJoin[{$outDir, dvName <> "_audio.wav"}];
    outGIF = FileNameJoin[{$outDir, dvName <> ".gif"}];
    outCSV = FileNameJoin[{$outDir, dvName <> "_data.csv"}];

    Print["  The equation is phi'' + 2 beta phi' + omega0^2 Sin[phi] = gamma omega0^2 Cos[omega t], with omega = ",
          FmtDec[ddpParams["omega"], 6], " rad/s, omega0 = ", FmtDec[ddpParams["omega0"], 6], " rad/s and beta = ", FmtDec[ddpParams["beta"], 6], " 1/s."];
    Print["  Two pendulums are driven with gamma = ", FmtDec[dvGamma, 6], If[dvPreset =!= "custom", " (preset " <> dvPreset <> ")", ""],
          ", one from phi(0) = -Pi/2 and one from -Pi/2 + ", FmtN[dvDelta, 3], " rad, both with phi'(0) = 0, for ", dvPeriods, " drive periods."];
    Print["  The left channel follows the first pendulum, the right channel the second, and the centre tone their separation."];
    Print["  The integrator is ", $ddpMethodDescription, "."];
    Print[""];

    Print["[2/5] Integrating the two pendulums..."];
    STEMSay["Integrating the two pendulums."];
    dvSys  = DDPSystem[ddpParams, dvPeriods];
    dvRuns = DivergenceRuns[dvSys, dvGamma, dvDelta];
    dvAn   = DivergenceAnalysis[dvRuns];
    PrintDivergenceSummary[dvRuns, dvAn];
    (* Checks 16-17 use Taylor's parameters and the chaos and window presets. *)
    dvCheckSys = DDPSystem[$checkParams, $divergencePeriods];
    dvChecksAn = AssociationMap[DivergenceAnalysis[DivergenceRuns[dvCheckSys, $divergencePresets[#]["gamma"],
                   $divergencePresets[#]["delta"]]] &, {"chaos", "window"}];
    $failedChecks = Join[$failedChecks,
      PrintDivergenceChecks[DivergenceChaosCheck[dvChecksAn["chaos"]], DivergenceWindowCheck[dvChecksAn["window"]]]];
    Print[""];

    Print["[3/5] Sonifying the two pendulums and their separation..."];
    STEMSay["Sonifying the two pendulums."];
    dvSound = SonifyDivergenceDDP[dvRuns, dvAn, secondsPerPeriod, minHz, maxHz, sr];
    Print["  The separation tone runs from ", FmtDec[dvSound["separationHz"][[1]], 1], " to ", FmtDec[dvSound["separationHz"][[2]], 1],
          " Hz: ", FmtN[dvDelta, 3], " rad sounds at 220 Hz, Pi two octaves higher at 880 Hz, and ", FmtN[dvDelta^2 / Pi, 3],
          " rad or less two octaves lower at 55 Hz."];
    (* Spoken intro and outro, padded to the longest of this run's and the
       five presets' texts (as dynamical's divergence mode), so the presets
       render to the same length. *)
    introText = BuildDivergenceIntroText[dvPreset, dvGamma, dvDelta];
    outroText = BuildDivergenceOutroText[dvAn];
    dvTexts = Join[{{introText, outroText}}, KeyValueMap[
      {BuildDivergenceIntroText[#1, #2["gamma"], #2["delta"]],
       BuildDivergenceOutroText[DivergenceAnalysis[DivergenceRuns[DDPSystem[ddpParams, dvPeriods], #2["gamma"], #2["delta"]]]]} &,
      $divergencePresets]];
    introBuffer = SpeakNarration[introText, sr];
    outroBuffer = SpeakNarration[outroText, sr];
    dvIntroSlot = Max[Length[SpeakNarration[#[[1]], sr]] & /@ dvTexts];
    dvOutroSlot = Max[Length[SpeakNarration[#[[2]], sr]] & /@ dvTexts];
    PrintNarration[introText, outroText];
    Print["  Speech is padded to the longest intro (", FmtDec[dvIntroSlot / N[sr], 2], " s) and outro (",
          FmtDec[dvOutroSlot / N[sr], 2], " s) of this run and the five presets."];
    timing = ExportNarratedWAV[outWAV, introBuffer, dvSound["leftBuf"], dvSound["rightBuf"], outroBuffer, sr,
      dvIntroSlot, dvOutroSlot];
    If[NumericQ[dvSound["markerTime"]],
      Print["  The saturation marker (1320 Hz) sounds ", FmtDec[timing["intro"] + dvSound["markerTime"], 2], " s into the audio."]];
    totalDurSec = timing["total"];
    STEMDescribeWAV[outWAV, totalDurSec];
    PrintTiming[timing];
    Print[""];

    Print["[4/5] Rendering the pendulums and separation animation..."];
    STEMSay["Rendering the animation."];
    {$gifFrames, $gifFps} = AnimateDivergence[dvRuns, dvAn, outGIF,
      <|"intro" -> timing["intro"], "secondsPerPeriod" -> secondsPerPeriod, "total" -> totalDurSec|>, gifFps];
    STEMDescribeGIF[outGIF, $gifFrames, $gifFps];
    SyncWAVToGIF[outGIF, outWAV];
    STEMLoudnessLine[outWAV, -17.0];
    Print[""];

    Print["[5/5] Exporting data table..."];
    ExportDivergenceCSV[dvRuns, timing["intro"], secondsPerPeriod, outCSV];
    Print[""];

    STEMHeading["Done"];
    STEMSay["Divergence run complete at gamma equals " <> FmtDec[dvGamma, 4] <> ". The total duration is " <>
      FmtDec[totalDurSec, 1] <> " seconds. Play audio: " <> STEMPlayCmd[outWAV]],

  (* ===== Lyapunov mode ===== *)
  mode === "lyapunov",

    lyCfg[key_, default_] := GetCfg[cfg, {"simulation", "oscillator", "lyapunov", key}, default];
    swCfg[key_, default_] := GetCfg[cfg, {"simulation", "oscillator", "sweep", key}, default];
    lyPreset = ToString @ lyCfg["preset", "cascade"];
    If[lyPreset === "", lyPreset = "custom"];
    If[lyPreset =!= "custom" && !KeyExistsQ[$sweepPresets, lyPreset],
      Print["  Preset \"", lyPreset, "\" is not a lyapunov preset; the presets are ",
            StringRiffle[Keys[$sweepPresets], ", "], ", or custom. The custom keys are used."];
      lyPreset = "custom"];
    {lyStart, lyEnd, lyStep, lyMinSteps} = If[lyPreset === "custom",
      {N @ lyCfg["gamma_start", 1.06], N @ lyCfg["gamma_end", 1.087], N @ lyCfg["gamma_step", 0.0001],
       Round @ swCfg["announce_min_steps", 1]},
      Lookup[$sweepPresets[lyPreset], {"start", "end", "step", "minSteps"}]];
    lyTransient = Round @ swCfg["transient_periods", 500];
    lySamples   = Round @ swCfg["samples", 100];
    lyTol       = N @ swCfg["period_tolerance", 0.001];
    lyMaxPeriod = Round @ swCfg["max_period", 50];
    lyMaxWindow = swCfg["announce_max_window_period", 6];
    lyAvg       = Round @ lyCfg["average_periods", 200];
    lyCheckN    = Round @ lyCfg["check_periods", 1000];
    lyLinearN   = Round @ lyCfg["linear_periods", 3000];
    lySPS       = N @ GetCfg[cfg, {"sonification", "lyapunov", "seconds_per_step"}, 0.64];
    lyRefHz     = N @ GetCfg[cfg, {"sonification", "lyapunov", "reference_hz"}, 220];
    lyOPU       = N @ GetCfg[cfg, {"sonification", "lyapunov", "octaves_per_unit"}, 1.0];
    lyFloor     = N @ GetCfg[cfg, {"sonification", "lyapunov", "floor"}, -0.5];
    lyAnnounce  = TrueQ @ GetCfg[cfg, {"sonification", "lyapunov", "announcements"}, True];
    lyGammas    = SweepGrid[lyStart, lyEnd, lyStep];
    lyName = "lyapunov_" <> lyPreset;
    outWAV = FileNameJoin[{$outDir, lyName <> "_audio.wav"}];
    outGIF = FileNameJoin[{$outDir, lyName <> ".gif"}];
    outCSV = FileNameJoin[{$outDir, lyName <> "_data.csv"}];

    Print["  The equation is phi'' + 2 beta phi' + omega0^2 Sin[phi] = gamma omega0^2 Cos[omega t], with omega = ",
          FmtDec[ddpParams["omega"], 6], " rad/s, omega0 = ", FmtDec[ddpParams["omega0"], 6], " rad/s and beta = ", FmtDec[ddpParams["beta"], 6], " 1/s."];
    Print["  The Lyapunov sweep", If[lyPreset =!= "custom", " (preset " <> lyPreset <> ")", ""], " runs gamma from ",
          FmtDec[lyStart, 6], " to ", FmtDec[lyEnd, 6], " in steps of ", FmtDec[lyStep, 6], ", ", Length[lyGammas], " values, each from phi(0) = -Pi/2, phi'(0) = 0."];
    Print["  At each gamma the sweep mode's run gives the period and the words (transient ", lyTransient, " periods, ", lySamples,
          " samples, tolerance ", FmtN[lyTol, 3], "); lambda1 and lambda2 are then averaged over ", lyAvg,
          " drive periods from the first sample, by Benettin's method (variational equations, QR renormalisation every period)."];
    Print["  The exponents are per unit time, which is per drive period since T = 1 s."];
    Print["  The tone is ", FmtDec[lyRefHz], " Hz at lambda = 0 and rises ", FmtDec[lyOPU], " octave per unit of lambda1; lambda1 below ",
          FmtDec[lyFloor, 2], " sounds at that floor. Each gamma step lasts ", FmtDec[lySPS, 3], " s, as in sweep mode."];
    (* dynamical's check on the floor: a harmonic of the lambda tone that
       reaches the reference tone beats against it like a zero crossing *)
    KeyValueMap[If[#2 <= 0,
      Print["  [WARNING] With floor ", FmtDec[lyFloor, 2], " and ", FmtDec[lyOPU], " octave per unit, harmonic ", #1,
            " of the lambda tone passes through the reference tone at lambda = ", FmtDec[-Log2[N[#1]] / lyOPU, 3],
            ", so a beat there is not a zero crossing."]] &, LyapunovHarmonicClearance[lyFloor, lyOPU]];
    Print[""];

    Print["[2/5] Sweeping gamma and computing the exponents..."];
    STEMSay["Computing the Lyapunov exponents."];
    lyRun = SweepRun[ddpParams, lyGammas, -Pi / 2, 0.0, lyTransient, lySamples, lyTol, lyMaxPeriod];
    lyFS  = DDPFlowSystem[ddpParams];
    lyEx  = LyapunovSweepDDP[lyFS, lyRun, lyAvg];
    Print["  The sweep took ", FmtDec[lyRun["seconds"], 1], " s and the exponents ", FmtDec[lyEx["seconds"], 1], " s."];
    lyTh = CascadeThresholds[$checkParams];
    lyChecks = <|
      18 -> ExponentSumCheck[ddpParams, lyEx["lambda1"], lyEx["lambda2"], lyGammas],
      19 -> LinearExponentCheck[$checkParams, DDPFlowSystem[$checkParams], lyLinearN],
      20 -> ExponentPointsCheck[$checkParams, DDPFlowSystem[$checkParams], lyTh[[All, "gamma"]], lyTransient, lyCheckN]|>;
    lyChecks[21] = ChaosRateCheck[SelectFirst[lyChecks[20]["named"], #["gamma"] == 1.105 &]["lambda1"],
      DivergenceAnalysis[DivergenceRuns[DDPSystem[$checkParams, $divergencePeriods], 1.105, 10^-4]]["slope"]];
    PrintLyapunovPoints[lyChecks[20]];
    $failedChecks = Join[$failedChecks, PrintLyapunovChecks[lyChecks]];
    Print[""];

    Print["[3/5] Sonifying the exponents..."];
    STEMSay["Sonifying the exponents."];
    lyAnchors = CascadeAnchors[lyTh, -Pi / 2, 0.0];
    PrintAnchors[lyAnchors, lyStart, lyEnd];
    lyPlan  = SweepAnnouncementPlan[lyGammas, lyRun["periods"], lyMinSteps, lyMaxWindow, lyAnchors];
    lySound = SonifyLyapunovDDP[lyGammas, lyEx["lambda1"], lyFloor, lySPS, lyRefHz, lyOPU, lyPlan, lyAnnounce, sr];
    Print["  The lambda tone runs from ", FmtDec[lySound["toneHzRange"][[1]], 1], " to ", FmtDec[lySound["toneHzRange"][[2]], 1],
          " Hz, with an A-weighted level correction of ", FmtDec[lySound["gainRangeDB"][[1]], 1], " to ", FmtDec[lySound["gainRangeDB"][[2]], 1], " dB."];
    introText = BuildLyapunovIntroText[lyPreset, lyStart, lyEnd];
    outroText = BuildLyapunovOutroText[lyEx["lambda1"], lyGammas];
    introBuffer = SpeakNarration[introText, sr];
    outroBuffer = SpeakNarration[outroText, sr];
    PrintNarration[introText, outroText];
    timing = ExportNarratedWAV[outWAV, introBuffer, lySound["leftBuf"], lySound["rightBuf"], outroBuffer, sr];
    totalDurSec = timing["total"];
    STEMDescribeWAV[outWAV, totalDurSec];
    PrintTiming[timing];
    PrintSweepAnnouncements[lyRun, lySound, timing["intro"]];
    Print[""];

    Print["[4/5] Rendering the exponent curve animation..."];
    STEMSay["Rendering the exponent curve."];
    {$gifFrames, $gifFps} = AnimateLyapunovDDP[lyGammas, lyEx["lambda1"], lyEx["lambda2"], lyFloor, lySound["markers"], outGIF,
      <|"intro" -> timing["intro"], "stepDuration" -> lySPS, "total" -> totalDurSec|>];
    STEMDescribeGIF[outGIF, $gifFrames, $gifFps];
    SyncWAVToGIF[outGIF, outWAV];
    STEMLoudnessLine[outWAV, -17.0];
    Print[""];

    Print["[5/5] Exporting data table..."];
    ExportLyapunovCSV[lyGammas, lyEx["lambda1"], lyEx["lambda2"], lyRun["periods"], timing["intro"], lySPS, outCSV];
    Print[""];

    STEMHeading["Done"];
    STEMSay["Lyapunov sweep complete, with gamma from " <> FmtDec[lyStart, 4] <> " to " <> FmtDec[lyEnd, 4] <>
      ". The total duration is " <> FmtDec[totalDurSec, 1] <> " seconds. Play audio: " <> STEMPlayCmd[outWAV]],

  (* ===== Unknown mode ===== *)
  True,
    Print["Error: unknown simulation.mode \"", mode, "\" -- expected iterate, sweep, divergence or lyapunov."];
    Exit[1]
];

(* Exit code 2 if a GIF export failed; does nothing otherwise (stem-core) *)
STEMExitStatus[];
(* Exit code 1 if a correctness check failed. The smoke test (stem-core
   STEMRunApp) records that as FAIL; inside demo.wl ($STEMInHostRun) the
   run goes on, as with STEMExitStatus. *)
If[$failedChecks =!= {} && !TrueQ[$STEMInHostRun], Exit[1]];
