#!/usr/bin/env wolframscript

(* Exit 1 if this file stops before its Results line (syntax error, abort,
   uncaught Throw): stem-core/tests/harness.wl. *)
Get[FileNameJoin[{DirectoryName[$InputFileName], "..", "..", "stem-core", "tests", "harness.wl"}]];
STEMTestGuard[];

(* oscillator/tests/test_oscillator.wl -- unit tests for the driven damped
   pendulum model: the period detector on synthetic sequences, the wrap
   function, the rotation count, correctness checks 1-3 and 5 at reduced
   run length, the sonification's length and clicks, and the narration
   conventions; for sweep mode the period-interval listing and the
   announcements on synthetic data, the threshold bisection on the
   logistic map (r1 = 3), and checks 13-15 at reduced resolution; the
   Benettin exponent routine on constant matrices, the exponent sum of the
   unforced damped pendulum, and checks 16-20 at reduced resolution.
   Exit 1 on any failure. *)

$CharacterEncoding = "UTF8";
$projectRoot  = FileNameJoin[{DirectoryName[$InputFileName], ".."}];
$stemCoreRoot = FileNameJoin[{$projectRoot, "..", "stem-core"}];
Get[FileNameJoin[{$stemCoreRoot, "init.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "model.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "sonify.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "speech.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "animate.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "output.wl"}]];

passed = 0; failed = 0;
AssertTrue[label_String, condition_] :=
  If[TrueQ[condition],
    Print["  PASS  ", label]; passed++,
    Print["  FAIL  ", label]; failed++
  ];

Print["=== oscillator/src/model.wl unit tests ==="];
Print[""];

(* -- WrapAngle and AngleDifference ----------------------------------- *)
Print["-- WrapAngle --"];
AssertTrue["Pi stays Pi", WrapAngle[N[Pi]] == N[Pi]];
AssertTrue["-Pi wraps to Pi (the range is (-Pi, Pi])", WrapAngle[-N[Pi]] == N[Pi]];
AssertTrue["3 Pi and -3 Pi wrap to Pi", WrapAngle[3 N[Pi]] == N[Pi] && WrapAngle[-3 N[Pi]] == N[Pi]];
AssertTrue["0.1 and -0.1 are unchanged", WrapAngle[0.1] == 0.1 && WrapAngle[-0.1] == -0.1];
AssertTrue["0.1 + 2 Pi k wraps to 0.1 for k = -5 .. 5",
  Max[Abs[WrapAngle[0.1 + 2 N[Pi] Range[-5, 5]] - 0.1]] < 10^-12];
AssertTrue["-6.6438 (Taylor's subharmonic) wraps to -0.3606",
  Abs[WrapAngle[-6.6438] - (-6.6438 + 2 Pi)] < 10^-12];
AssertTrue["every wrapped value of a dense list lies in (-Pi, Pi]",
  With[{w = WrapAngle[Range[-20.0, 20.0, 0.001]]}, Min[w] > -N[Pi] && Max[w] <= N[Pi]]];
AssertTrue["AngleDifference treats Pi - 1e-6 and -Pi + 1e-6 as 2e-6 apart",
  Abs[AngleDifference[N[Pi] - 10^-6, -N[Pi] + 10^-6] - (-2*10^-6)] < 10^-12];
Print[""];

(* -- RotationCount --------------------------------------------------- *)
Print["-- RotationCount --"];
AssertTrue["no rotation for a swing below the top (0 -> 3.0)", RotationCount[0.0, 3.0] === 0];
AssertTrue["one anticlockwise rotation once phi passes Pi (0 -> 3.2)", RotationCount[0.0, 3.2] === 1];
AssertTrue["five clockwise rotations for phi stepping by -2 Pi five times",
  RotationCount[0.3, 0.3 - 5 * 2 Pi] === -5];
AssertTrue["the count is the same from -Pi/2 (Taylor's cascade start)",
  RotationCount[-Pi/2., -Pi/2. - 13 * 2 Pi] === -13];
AssertTrue["Taylor's period-3 phi(30) = 13.81 is 2 rotations from 0", RotationCount[0.0, 13.81225] === 2];
Print[""];

(* -- DetectPeriod on synthetic sequences ----------------------------- *)
Print["-- DetectPeriod (synthetic) --"];
Module[{seq, cyc, det},
  cyc[pattern_List, n_] := Flatten[ConstantArray[pattern, Ceiling[n / Length[pattern]]], 1][[;; n]];

  det = DetectPeriod[cyc[{{0.2, 3.0}}, 61], 30, 0.01, 32];
  AssertTrue["a constant sequence has period 1", det["period"] === 1];
  AssertTrue["61 samples with a transient of 30 leave 31 and test periods up to 15",
    det["samples"] === 31 && det["testedUpTo"] === 15];

  det = DetectPeriod[cyc[{{-0.1, 17.9}, {-0.4, 18.9}}, 61], 30, 0.01, 32];
  AssertTrue["an alternating sequence has period 2", det["period"] === 2];

  det = DetectPeriod[cyc[{{1.0, 1.0}, {2.0, 2.0}, {3.0, 3.0}}, 61], 30, 0.01, 32];
  AssertTrue["a three-value cycle has period 3", det["period"] === 3];

  det = DetectPeriod[cyc[{{0.1, 1.0}, {0.2, 2.0}, {0.1, 3.0}, {0.2, 4.0}}, 61], 30, 0.01, 32];
  AssertTrue["phi repeating every 2 but phi' every 4 has period 4 (both must agree)", det["period"] === 4];

  seq = Table[{0.7 - 2 Pi n, 5.0}, {n, 0, 60}];
  det = DetectPeriod[seq, 30, 0.01, 32];
  AssertTrue["a rolling period-1 sequence (phi steps by -2 Pi each cycle) has period 1", det["period"] === 1];
  AssertTrue["the rolling sequence's residual is at rounding level", det["residual"] < 10^-9];

  seq = Table[{If[EvenQ[n], N[Pi] - 10^-6, -N[Pi] + 10^-6], 0.0}, {n, 0, 60}];
  AssertTrue["samples on either side of +-Pi count as equal (period 1)",
    DetectPeriod[seq, 30, 0.01, 32]["period"] === 1];

  seq = Table[{{0.1, 1.0}, {0.5, 2.0}}[[Mod[n, 2] + 1]] + {0.009 Boole[Mod[n, 4] < 2], 0.0}, {n, 0, 60}];
  AssertTrue["a 2-cycle whose repeats differ by 0.009 (inside the tolerance) has period 2",
    DetectPeriod[seq, 30, 0.01, 32]["period"] === 2];

  seq = Table[{0.1 + 0.02 Mod[n, 2], 1.0}, {n, 0, 60}];
  det = DetectPeriod[seq, 30, 0.01, 32];
  AssertTrue["a difference of 0.02 is above the tolerance, so period 2, not 1", det["period"] === 2];

  SeedRandom[7];
  seq = Table[{RandomReal[{-Pi, Pi}], RandomReal[{-20, 20}]}, {n, 0, 100}];
  det = DetectPeriod[seq, 30, 0.01, 32];
  AssertTrue["a random sequence has no period", MissingQ[det["period"]]];
  AssertTrue["101 samples with a transient of 30 test all periods up to 32", det["testedUpTo"] === 32];

  seq = Join[Table[{RandomReal[], RandomReal[]}, {30}], cyc[{{0.3, 2.0}, {0.6, 2.5}}, 31]];
  AssertTrue["a random transient followed by a 2-cycle has period 2",
    DetectPeriod[seq, 30, 0.01, 32]["period"] === 2];
  AssertTrue["the same with too short a transient window has no period",
    MissingQ[DetectPeriod[seq, 10, 0.01, 32]["period"]]];
];
Print[""];

(* -- Correctness checks at reduced run length ------------------------ *)
Print["-- Correctness checks 1, 2, 3, 5 (reduced run length) --"];
Module[{p = DDPParameters[], c1, c2, c3, c5, sys40, sys50, sys30},
  c1 = DecayRateCheck[p];
  AssertTrue["check 1: decay rate within 1 % of beta (" <> FmtN[c1["relError"], 3] <> ")", c1["pass"]];
  AssertTrue["check 1: at least 6 peaks are fitted", c1["nPeaks"] >= 6];

  sys40 = DDPSystem[p, 40];
  c2 = LinearAmplitudeCheck[sys40, 20];
  AssertTrue["check 2 (40 periods, transient 20): amplitude within 2 % of the linear response (" <>
    FmtDec[100 c2["relError"], 3] <> " %)", c2["pass"]];
  AssertTrue["check 2: the amplitude is above the linear one (sin phi < phi softens the spring)",
    c2["relError"] > 0];

  sys30 = DDPSystem[p, 30];
  c3 = EnergyBalanceCheck[sys30];
  AssertTrue["check 3 (30 periods of chaos): residual below 1e-6 of the drive work (" <>
    FmtN[c3["relative"], 3] <> ")", c3["pass"]];
  AssertTrue["check 3: the drive does positive work and the damping negative work",
    c3["wDrive"] > 0 && c3["wDamp"] < 0];

  sys50 = DDPSystem[p, 50];
  c5 = CascadeCheck[sys50, 30, 0.01, 32];
  Scan[AssertTrue["check 5 (50 periods): " <> #["preset"] <> " has period " <> ToString[#["expected"]] <>
    " (detected " <> ToString[#["period"]] <> ")", #["pass"]] &, c5["entries"]];
];
Print[""];

(* -- Model structure ------------------------------------------------- *)
Print["-- DDPSystem / PoincareSweep --"];
Module[{p = DDPParameters[], sys, sweep, run},
  sys = DDPSystem[p, 4];
  run = DDPRun[sys, 0.0, 0.0];
  AssertTrue["gamma = 0 from rest stays at rest", Max[Abs[PoincareSamples[run][[All, 3]]]] < 10^-12];
  sweep = PoincareSweep[sys, {1.06, 1.078}, -Pi/2.];
  AssertTrue["PoincareSweep returns one entry of periods + 1 samples per gamma",
    Length[sweep] === 2 && AllTrue[sweep, Length[#["samples"]] === 5 &]];
  AssertTrue["PoincareSweep with continuation starts the second gamma where the first ended",
    With[{s = PoincareSweep[sys, {1.06, 1.078}, -Pi/2., "Continuation" -> True]},
      Abs[AngleDifference[s[[2, "samples", 1, 3]], s[[1, "samples", -1, 3]]]] < 10^-12]];
  AssertTrue["the DDP energy at rest is 0 and at the top 2 omega0^2",
    DDPEnergy[p, 0.0, 0.0] == 0 && Abs[DDPEnergy[p, N[Pi], 0.0] - 2 p["omega0"]^2] < 10^-9];
];
Print[""];

(* -- Sonification ---------------------------------------------------- *)
Print["-- SonifyIterate --"];
Module[{p = DDPParameters[], run, s, srT = 8000},
  run = DDPRun[DDPSystem[p, 4], 1.078, -Pi/2.];
  s = SonifyIterate[run, 0.5, 2, 220.0, 660.0, srT];
  AssertTrue["4 periods at 0.5 s each give 2 s of samples", s["nSamples"] === 2 srT &&
    Length[s["leftBuf"]] === 2 srT && Length[s["rightBuf"]] === 2 srT];
  AssertTrue["one click per drive maximum, 0.5 s apart", s["clickTimes"] === {0., 0.5, 1., 1.5}];
  AssertTrue["the end-of-transient marker sits at 2 periods (1 s)", s["markerTime"] === 1.];
  AssertTrue["the pitch stays within 220 to 660 Hz", 220 <= s["pitchRange"][[1]] && s["pitchRange"][[2]] <= 660];
  AssertTrue["AnglePitchHz maps -Pi, 0, Pi to 220, 440, 660",
    AnglePitchHz[{-N[Pi], 0.0, N[Pi]}, 220.0, 660.0] == {220.0, 440.0, 660.0}];
];
Print[""];

(* -- Poincare note layer ---------------------------------------------- *)
Print["-- Poincare note layer --"];
Module[{mk, s2, s1, n2, n1, g, srT = 8000, p = DDPParameters[], run, sm, la, an, po, bo, quiet},
  (* synthetic samples {n, t, phi, phi'}: n = 0 .. 10, period 2 after n = 4 *)
  mk[f_] := Table[{n, n, f[n], 0.0}, {n, 0, 10}];
  s2 = mk[If[# < 4, 2.0, If[EvenQ[#], 0.1, 0.5]] &];
  s1 = mk[If[# < 4, 2.0, 0.3 + 10^-4 (-1)^#] &];
  n2 = PoincareNotes[s2, 10, 0.5, 3, 4, 0.01, 440.0];
  n1 = PoincareNotes[s1, 10, 0.5, 3, 4, 0.01, 440.0];
  AssertTrue["notes from the audible transient (3) to the last maximum before the end (9)", n2["n"] === Range[3, 9]];
  AssertTrue["note times are n times the seconds per period", n2["times"] == 0.5 Range[3, 9]];
  AssertTrue["the attractor's range is taken from n >= the detection transient (4)",
    n2["min"] == 0.1 && n2["max"] == 0.5 && Abs[n2["spread"] - 0.4] < 10^-12];
  AssertTrue["period 2 alternates between the octave's ends, 440 and 880 Hz",
    Max[Abs[n2["freqs"][[2 ;;]] - {440., 880., 440., 880., 440., 880.}]] < 10^-9];
  AssertTrue["the note at n = 3 (phi = 2, outside the range) is clamped to the top", n2["clamped"] === 1 && n2["freqs"][[1]] == 880.];
  AssertTrue["a spread below the tolerance gives one pitch, 440 Sqrt[2] Hz",
    n1["unison"] && Max[Abs[n1["freqs"] - 440. Sqrt[2.]]] < 10^-9];
  AssertTrue["wrapped samples: phi and phi + 2 Pi give the same note",
    Max[Abs[PoincareNotes[mk[0.2 + 0.1 Mod[#, 2] + 2 Pi # &], 10, 1.0, 4, 4, 0.01, 440.0]["freqs"] -
            PoincareNotes[mk[0.2 + 0.1 Mod[#, 2] &], 10, 1.0, 4, 4, 0.01, 440.0]["freqs"]]] < 10^-9];
  g = DuckEnvelope[{0.5}, 0.15, 0.3, 0.01, srT, srT];
  AssertTrue["the duck envelope is 0.3 during the note, 1 well away from it, and ramps in between",
    g[[Round[0.55 srT]]] == 0.3 && g[[Round[0.2 srT]]] == 1.0 && g[[Round[0.9 srT]]] == 1.0 &&
    0.3 < g[[Round[0.495 srT]]] < 1.0 && Min[g] == 0.3];
  run = DDPRun[DDPSystem[p, 6], 1.078, -Pi/2.];
  sm  = PoincareSamples[run];
  la = SonifyIterate[run, 0.5, 4, 220.0, 660.0, srT];
  an = SonifyIterateLayers[run, sm, 0.5, 4, 2, 0.01, 220.0, 660.0, 440.0, "angle", srT];
  po = SonifyIterateLayers[run, sm, 0.5, 4, 2, 0.01, 220.0, 660.0, 440.0, "poincare", srT];
  bo = SonifyIterateLayers[run, sm, 0.5, 4, 2, 0.01, 220.0, 660.0, 440.0, "both", srT];
  AssertTrue["the angle layer is SonifyIterate sample for sample, with no notes",
    an["leftBuf"] === la["leftBuf"] && an["rightBuf"] === la["rightBuf"] && an["noteCount"] === 0];
  AssertTrue["poincare and both play 4 notes (n = 2 .. 5) and move the marker to the audible transient",
    po["noteCount"] === 4 && bo["noteCount"] === 4 && po["markerTime"] === 1. && bo["markerTime"] === 1.];
  quiet = Round[0.3 srT] ;; Round[0.45 srT];   (* between the first two clicks, before any note *)
  AssertTrue["the poincare layer has no angle tone: silence between clicks before the first note",
    Max[Abs[po["leftBuf"][[quiet]]]] == 0.];
  AssertTrue["in both, the angle tone is unchanged away from the notes and smaller under them",
    bo["leftBuf"][[quiet]] == la["leftBuf"][[quiet]] &&
    Max[Abs[(bo["leftBuf"] - po["leftBuf"])[[Round[1.02 srT] ;; Round[1.14 srT]]]]] <
      0.31 Max[Abs[la["leftBuf"][[Round[1.02 srT] ;; Round[1.14 srT]]]]] + 10^-12];
  AssertTrue["the poincare and both intros add the note sentence; angle stays one sentence",
    Length[NarrationSentences[BuildIterateIntroText["period2", 1.078, -Pi/2., "both"]]] === 2 &&
    StringContainsQ[BuildIterateIntroText["period2", 1.078, -Pi/2., "poincare"],
      "After the transient, one note per drive cycle; listen for how many notes before the pattern repeats."] &&
    BuildIterateIntroText["period2", 1.078, -Pi/2., "angle"] === BuildIterateIntroText["period2", 1.078, -Pi/2.] &&
    NarrationConventionIssues[BuildIterateIntroText["chaos", 1.105, -Pi/2., "both"]] === {}];
];
Print[""];

(* -- Narration ------------------------------------------------------- *)
Print["-- Narration --"];
Module[{texts},
  texts = Join[
    KeyValueMap[BuildIterateIntroText[#1, #2["gamma"], #2["phi0"]] &, $oscillatorPresets],
    {BuildIterateIntroText["custom", 1.09, 0.25],
     BuildIterateOutroText[<|"period" -> 1, "testedUpTo" -> 15|>],
     BuildIterateOutroText[<|"period" -> 2, "testedUpTo" -> 15|>],
     BuildIterateOutroText[<|"period" -> Missing["NoPeriod"], "testedUpTo" -> 32|>]}];
  AssertTrue["every intro and outro sentence starts with a capital and ends with a full stop",
    AllTrue[texts, NarrationConventionIssues[#] === {} &]];
  AssertTrue["every intro is one sentence", AllTrue[Most[Most[Most[texts]]], Length[NarrationSentences[#]] === 1 &]];
  AssertTrue["the period-2 intro says gamma, minus pi over two and every second click",
    StringContainsQ[texts[[3]], "gamma 1.078"] && StringContainsQ[texts[[3]], "minus pi over two"] &&
    StringContainsQ[texts[[3]], "every second click"]];
  AssertTrue["the outro says the period or no period up to the tested limit",
    StringContainsQ[texts[[-2]], "every 2 drive cycles"] && StringContainsQ[texts[[-1]], "no period up to 32"] &&
    StringContainsQ[texts[[-3]], "every drive cycle"]];
];
Print[""];

(* -- Sweep mode: period intervals on synthetic data ------------------- *)
Print["-- Period intervals and announcements (synthetic) --"];
Module[{gs = {1.0, 1.1, 1.2, 1.3, 1.4, 1.5, 1.6, 1.7, 1.8},
        per = {1, 1, 2, 2, 2, Missing["NoPeriod"], Missing["NoPeriod"], 6, Missing["NoPeriod"]}, iv, plan},
  iv = STEMPeriodIntervals[gs, per];
  AssertTrue["five intervals: 1, 2, none, 6, none", Length[iv] == 5 &&
    (STEMPeriodKey /@ iv[[All, "period"]]) === {1, 2, "none", 6, "none"}];
  AssertTrue["each interval has its first and last parameter and its step count",
    iv[[1]] === <|"from" -> 1.0, "to" -> 1.1, "period" -> 1, "steps" -> 2|> &&
    iv[[3, "from"]] == 1.5 && iv[[3, "to"]] == 1.6 && iv[[4, "steps"]] == 1];
  plan = STEMPeriodAnnouncementPlan[per, 1];
  AssertTrue["minSteps 1 announces period two, chaos, window period six, chaos at steps 3, 6, 8, 9",
    plan[[All, "text"]] === {"period two", "chaos", "window, period six", "chaos"} && plan[[All, "step"]] === {3, 6, 8, 9}];
  AssertTrue["minSteps 2 skips the one-step window and does not repeat chaos",
    STEMPeriodAnnouncementPlan[per, 2][[All, "text"]] === {"period two", "chaos"}];
  AssertTrue["the sweep's own starting period is not announced",
    STEMPeriodAnnouncementPlan[{3, 3, 3}, 1] === {}];
  AssertTrue["announcements are spoken as sentences (capital, full stop)",
    STEMAnnouncementSentence["window, period six"] === "Window, period six." &&
    NarrationConventionIssues[STEMAnnouncementSentence["chaos"]] === {}];
  AssertTrue["STEMStablePeriods marks runs shorter than minSteps unsettled",
    STEMStablePeriods[per, 2][[8]] === Missing["Unsettled"] && STEMStablePeriods[per, 2][[3]] === 2];
  AssertTrue["inside chaos, windows above maxWindowPeriod count as chaos (period 12 is not spoken)",
    STEMPeriodAnnouncementPlan[{1, 1, Missing["NoPeriod"], 12, Missing["NoPeriod"], 3, 3}, 1, 6][[All, "text"]] ===
      {"chaos", "window, period three"}];
  AssertTrue["maxWindowPeriod does not touch the cascade before the first chaos (period sixteen stays)",
    STEMPeriodAnnouncementPlan[{1, 2, 4, 8, 16, Missing["NoPeriod"]}, 1, 6][[All, "text"]] ===
      {"period two", "period four", "period eight", "period sixteen", "chaos"}];
  With[{pl = STEMAnchorAnnouncements[STEMPeriodAnnouncementPlan[per, 1], gs, <|"period two" -> 1.25, "chaos" -> 9.9|>]},
    AssertTrue["an anchor moves its word to the first step at or past its value, keeping where the grid saw it",
      pl[[1, "text"]] === "period two" && pl[[1, "step"]] == 4 && pl[[1, "detectedStep"]] == 3 && pl[[1, "anchorValue"]] == 1.25];
    AssertTrue["an anchor outside the grid moves nothing, and windows are not anchored",
      pl[[2, "step"]] == 6 && !pl[[2, "anchored"]] && pl[[3, "text"]] === "window, period six" && pl[[3, "step"]] == 8]];
  AssertTrue["SweepGrid gives the literal decimals (1.081 is 1.081)",
    With[{g = SweepGrid[1.06, 1.087, 0.0001]}, Length[g] == 271 && g[[211]] === 1.081 && g[[-1]] === 1.087]];
];
Print[""];

(* -- Threshold bisection on the logistic map (model-agnostic) --------- *)
Print["-- SweepPlotRange (synthetic) --"];
Module[{mk, narrow, wide, close, f},
  (* rows {n, t, phi, phi'}, two gammas *)
  mk[phis_, dphis_] := <|"gammas" -> {1.06, 1.07}, "samples" -> Partition[MapThread[{0, 0., #1, #2} &, {phis, dphis}], 2]|>;
  close[a_, b_] := Max[Abs[a - b]] < 10^-12;
  narrow = mk[{-0.2, -0.4, -1.2, -0.3}, {17., 18., 19., 17.5}];
  wide   = mk[{-3.0, 0.5, 3.0, 1.0}, {0., 5., 10., 20.}];
  f = SweepPlotRange[narrow, "phi", "fit"];
  AssertTrue["fit: all samples of the sweep with 5 % of their span on each side",
    f["used"] === "fit" && close[f["range"], {-1.25, -0.15}]];
  AssertTrue["fit on a wrapped angle (turns do not widen the range)",
    close[SweepPlotRange[mk[{-0.2, -0.4 - 4 Pi, -1.2 + 2 Pi, -0.3}, {17., 18., 19., 17.5}], "phi", "fit"]["range"], {-1.25, -0.15}]];
  AssertTrue["full: the whole circle", SweepPlotRange[narrow, "phi", "full"]["range"] === N[{-Pi, Pi}]];
  AssertTrue["fit keeps the full range when the angles span more than half the circle",
    With[{r = SweepPlotRange[wide, "phi", "fit"]}, r["used"] === "full" && r["range"] === N[{-Pi, Pi}]]];
  AssertTrue["phi': 5 % margin when fitted, the earlier 4 % when the pendulum rolls",
    close[SweepPlotRange[narrow, "phi_dot", "fit"]["range"], {16.9, 19.1}] &&
    close[SweepPlotRange[wide, "phi_dot", "fit"]["range"], {-0.8, 20.8}]];
  AssertTrue["sweep_plot_gamma_max: only the samples up to that gamma set the range",
    close[SweepPlotRange[narrow, "phi", "fit", 1.06]["range"], {-0.41, -0.19}] &&
    SweepPlotRange[narrow, "phi", "fit", 1.07] === f];
  AssertTrue["config.json: sweep_plot_range is fit, sweep_plot_gamma_max is not set",
    With[{c = LoadConfig["oscillator", {}]},
      GetCfg[c, {"sonification", "oscillator", "sweep_plot_range"}, ""] === "fit" &&
      !NumericQ[GetCfg[c, {"sonification", "oscillator", "sweep_plot_gamma_max"}, None]]]];
];
Print[""];

Print["-- STEMBisectThreshold on the logistic map --"];
Module[{slopeTest, periodTest, r1, r1p, calls = 0},
  (* the fixed point 1 - 1/r has slope 2 - r there: unstable when |2 - r| > 1 *)
  slopeTest = Function[r, calls++; Abs[2 - r] > 1];
  r1 = STEMBisectThreshold[slopeTest, 2.5, 3.4, 10^-10];
  AssertTrue["r1 = 3 from the fixed point's slope, to 1e-10", Abs[r1["value"] - 3] < 10^-10 && r1["halfWidth"] <= 5*10^-11];
  AssertTrue["the bracket is tested at both ends before bisecting", calls == r1["bisections"] + 2];
  (* the same threshold from the detected period of an iterated orbit *)
  periodTest = Function[r,
    With[{orbit = NestList[r # (1 - #) &, Nest[r # (1 - #) &, 0.3, 20000], 99]},
      STEMSequencePeriod[orbit, 10^-6, 50]["period"] =!= 1]];
  r1p = STEMBisectThreshold[periodTest, 2.5, 3.4, 10^-4];
  AssertTrue["r1 = 3 from the detected period (20000 transient iterations), within 2e-3",
    AssociationQ[r1p] && Abs[r1p["value"] - 3] < 2*10^-3];
  AssertTrue["a bracket on one side of the threshold is refused",
    MatchQ[STEMBisectThreshold[slopeTest, 3.1, 3.4, 10^-6], Missing["BadBracket", "lower end", _]]];
  AssertTrue["a Missing from the test stops the bisection and is returned",
    STEMBisectThreshold[Function[r, If[r > 2.9, Missing["Lost", r], False]], 2.5, 3.4, 10^-6] === Missing["Lost", 3.4]];
];
Print[""];

(* -- Checks 13-15 at reduced resolution ------------------------------- *)
(* A 300-period transient and 60 samples instead of 500 and 100, on a
   three-point grid around each gamma. *)
Print["-- Checks 13-15 (reduced resolution) --"];
Module[{p = DDPParameters[], sw},
  sw[gs_] := SweepRun[p, gs, -Pi / 2, 0.0, 300, 60, 10^-3, 30];
  With[{s = Block[{Print}, sw[{1.0844, 1.0845, 1.0846}]]},
    AssertTrue["check 13: period 6 at gamma = 1.0845", WindowSixCheck[s]["pass"]]];
  With[{s = Block[{Print}, sw[{1.129, 1.13, 1.131, 1.399, 1.4, 1.401}]]},
    With[{c = OverviewCheck[s]},
      AssertTrue["check 15: period 3 at 1.13", c["period3"] === 3];
      AssertTrue["check 15: period 1 at 1.4, phi falling by 2 Pi per cycle", c["period1"] === 1 && Abs[c["rotationPerCycle"] + 1] < 10^-6]]];
  With[{s = Block[{Print}, sw[{1.0779, 1.078, 1.0781}]]},
    AssertTrue["check 14: period 2 at 1.078, and its samples equal the iterate path's at the same n",
      With[{c = IterateConsistencyCheck[p, Join[s, <|"periods" -> s["periods"]|>]]}, c["entries"][[1, "pass"]] && c["entries"][[1, "period"]] === 2]]];
];
Print[""];

(* -- Lyapunov exponents: the renormalised routine ---------------------- *)
Print["-- STEMLyapunovSpectrum (Benettin) --"];
Module[{a1 = {{-1.0, 2.0}, {0.0, -3.0}}, a2 = {{0.5, 1.0}, {-1.0, 0.5}}, e1, e2, r1, r2},
  e1 = MatrixExp[a1 0.1]; e2 = MatrixExp[a2 0.1];
  r1 = STEMLyapunovSpectrum[Function[x, {e1 . x, e1}], {1.0, 0.0}, 2000, 0.1];
  r2 = STEMLyapunovSpectrum[Function[x, {e2 . x, e2}], {1.0, 0.0}, 2000, 0.1];
  AssertTrue["a constant matrix with eigenvalues -1 and -3 gives exponents -1 and -3 (to 1e-10)",
    Max[Abs[r1["exponents"] - {-1, -3}]] < 10^-10];
  AssertTrue["a complex pair 0.5 +- i gives 0.5 and 0.5 (to 1e-10)", Max[Abs[r2["exponents"] - {0.5, 0.5}]] < 10^-10];
  AssertTrue["the exponents add up to the trace (Log det per unit time)", Abs[Total[r1["exponents"]] + 4] < 10^-10];
];
Module[{p = DDPParameters[], fs, r},
  fs = DDPFlowSystem[p];
  r = DDPLyapunov[fs, 0.0, {0.1, 0.0}, 50];
  AssertTrue["damped unforced pendulum (gamma = 0): lambda1 + lambda2 = -2 beta to 1e-9",
    Abs[Total[r["exponents"]] + 2 p["beta"]] < 10^-9];
  AssertTrue["damped unforced pendulum: both exponents within 0.05 of -beta (a decaying spiral)",
    Max[Abs[r["exponents"] + p["beta"]]] < 0.05];
];
Print[""];

(* -- Checks 16-20 at reduced resolution -------------------------------- *)
(* Divergence runs of 22 periods instead of 40; exponents averaged over 300
   periods after a 300-period transient instead of 1000 after 500; check
   18 on a three-point grid. Check 19 keeps its 3000 periods: the
   linear exponents converge only as 1/N (1000 periods leave 2e-3). *)
Print["-- Checks 16-20 (reduced resolution) --"];
Module[{p = DDPParameters[], sys, fs, ch, wi, sw, ex, c18, c19, c20},
  sys = DDPSystem[p, 22]; fs = DDPFlowSystem[p];
  ch = DivergenceAnalysis[DivergenceRuns[sys, 1.105, 10^-4]];
  wi = DivergenceAnalysis[DivergenceRuns[sys, 1.13, 10^-3]];
  AssertTrue["check 16: chaos exceeds 1 by cycle 16 with a positive growth slope", DivergenceChaosCheck[ch]["pass"]];
  AssertTrue["check 17: window falls at least 4 orders from cycle 8 to 20", DivergenceWindowCheck[wi]["pass"]];
  sw = Block[{Print}, SweepRun[p, {1.07, 1.105, 1.13}, -Pi / 2, 0.0, 300, 20, 10^-3, 10]];
  ex = Block[{Print}, LyapunovSweepDDP[fs, sw, 100]];
  c18 = ExponentSumCheck[p, ex["lambda1"], ex["lambda2"], sw["gammas"]];
  AssertTrue["check 18: lambda1 + lambda2 = -2 beta at every grid point within 1e-3", c18["pass"]];
  c19 = LinearExponentCheck[p, fs, 3000];
  AssertTrue["check 19: linear lambda1 = lambda2 = -beta within 1e-3", c19["pass"]];
  c20 = ExponentPointsCheck[p, fs, {1.066376, 1.079315, 1.082084, 1.08268}, 300, 300];
  AssertTrue["check 20: lambda1 within 0.02 of 0 at the thresholds and of the expected sign at Taylor's values", c20["pass"]];
];
Print[""];

(* -- Iterate keys: flat paths, old paths still accepted ------------------ *)
Print["-- Iterate config keys (v1.7.0 flat paths) --"];
Module[{read, base, old, both},
  (* read: the value and the lines printed, for one key of the three *)
  read[cfg_, which_] := Module[{lines = {}, v},
    v = Block[{Print = (AppendTo[lines, StringJoin[ToString /@ {##}]] &)},
      Switch[which,
        "layer", RenamedCfg[cfg, {"sonification", "oscillator", "layer"}, {"sonification", "oscillator", "iterate", "layer"}, "both"],
        "low", RenamedCfg[cfg, {"sonification", "oscillator", "poincare_low_hz"}, {"sonification", "oscillator", "iterate", "poincare_low_hz"}, 440],
        "transient", RenamedCfg[cfg, {"simulation", "oscillator", "transient_periods_audio"}, {"simulation", "oscillator", "iterate", "transient_periods_audio"}, 20]]];
    {v, lines}];
  base = LoadConfig["oscillator", {}];
  AssertTrue["config.json holds the flat keys: layer both, poincare_low_hz 440, transient_periods_audio 20, no notice",
    {read[base, "layer"], read[base, "low"], read[base, "transient"]} === {{"both", {}}, {440, {}}, {20, {}}}];
  AssertTrue["config.json no longer holds simulation.oscillator.iterate or sonification.oscillator.iterate",
    !KeyExistsQ[base["simulation", "oscillator"], "iterate"] && !KeyExistsQ[base["sonification", "oscillator"], "iterate"]];
  AssertTrue["a new path on the command line is read without a notice",
    read[LoadConfig["oscillator", {"--sonification.oscillator.layer=angle"}], "layer"] === {"angle", {}}];
  old = LoadConfig["oscillator", {"--sonification.oscillator.iterate.layer=poincare",
    "--sonification.oscillator.iterate.poincare_low_hz=330", "--simulation.oscillator.iterate.transient_periods_audio=25"}];
  AssertTrue["old paths on the command line still set the three values",
    {read[old, "layer"][[1]], read[old, "low"][[1]], read[old, "transient"][[1]]} === {"poincare", 330, 25}];
  AssertTrue["each old path prints exactly one line naming the new path",
    read[old, "layer"][[2]] === {"  Note: sonification.oscillator.iterate.layer is deprecated; it still works, but use sonification.oscillator.layer."} &&
    Length[read[old, "low"][[2]]] == 1 && StringContainsQ[read[old, "transient"][[2, 1]], "use simulation.oscillator.transient_periods_audio."]];
  both = LoadConfig["oscillator", {"--sonification.oscillator.layer=angle", "--sonification.oscillator.iterate.layer=poincare"}];
  AssertTrue["an old path that is set wins over the new one, with the notice", read[both, "layer"][[1]] === "poincare"];
  AssertTrue["with neither path the default is used", read[<||>, "low"] === {440, {}}];
];
Print[""];

Print["Results: ", passed, " passed, ", failed, " failed."];
If[failed > 0, Exit[1], Exit[0]];
