#!/usr/bin/env wolframscript

(* oscillator/tests/test_oscillator.wl -- unit tests for the driven damped
   pendulum model: the period detector on synthetic sequences, the wrap
   function, the rotation count, correctness checks 1-3 and 5 at reduced
   run length, the sonification's length and clicks, and the narration
   conventions. Exit 1 on any failure. *)

$CharacterEncoding = "UTF8";
$projectRoot  = FileNameJoin[{DirectoryName[$InputFileName], ".."}];
$stemCoreRoot = FileNameJoin[{$projectRoot, "..", "stem-core"}];
Get[FileNameJoin[{$stemCoreRoot, "init.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "model.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "sonify.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "speech.wl"}]];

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

Print["Results: ", passed, " passed, ", failed, " failed."];
If[failed > 0, Exit[1], Exit[0]];
