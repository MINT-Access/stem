#!/usr/bin/env wolframscript

(* Exit 1 if this file stops before its Results line (syntax error, abort,
   uncaught Throw): stem-core/tests/harness.wl. *)
Get[FileNameJoin[{DirectoryName[$InputFileName], "..", "..", "stem-core", "tests", "harness.wl"}]];
STEMTestGuard[];

(* lorenz/tests/test_chaos.wl -- unit tests for the chaos modes
   (divergence, lyapunov, maxima): stem-core's STEMLyapunovSpectrum with
   its "Frame" option on linear 3D systems with known eigenvalues, the
   Lorenz tangent step against NDSolve and finite differences, the maxima
   detector on synthetic signals, the Lorenz map analysis on synthetic
   maps, correctness checks 1-10 at reduced length, the sonification's
   lengths and markers, the narration conventions and the config keys.
   Exit 1 on any failure. *)

$CharacterEncoding = "UTF8";
$projectRoot  = FileNameJoin[{DirectoryName[$InputFileName], ".."}];
$stemCoreRoot = FileNameJoin[{$projectRoot, "..", "stem-core"}];
Get[FileNameJoin[{$stemCoreRoot, "init.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "model.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "output.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "animate.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "sonify.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "speech.wl"}]];

passed = 0; failed = 0;
AssertTrue[label_String, condition_] :=
  If[TrueQ[condition],
    Print["  PASS  ", label]; passed++,
    Print["  FAIL  ", label]; failed++
  ];

Print["=== lorenz chaos modes: unit tests ==="];
Print[""];

(* -- STEMLyapunovSpectrum on linear 3D systems ------------------------ *)
Print["-- STEMLyapunovSpectrum on linear 3D systems --"];
Module[{d = DiagonalMatrix[{0.5, -1.0, -3.0}], pm, a, e, st, plain, warm, r, idr},
  (* a generic (non-normal) matrix with eigenvalues 0.5, -1, -3 *)
  pm = {{1.0, 0.4, -0.3}, {0.2, 1.0, 0.5}, {-0.6, 0.1, 1.0}};
  a = pm . d . Inverse[pm];
  e = MatrixExp[0.1 a];
  st = Function[x, {e . x, e}];
  plain = STEMLyapunovSpectrum[st, {1.0, 0.0, 0.0}, 2000, 0.1];
  warm  = STEMLyapunovSpectrum[st, plain["state"], 2000, 0.1, "Frame" -> plain["frame"]];
  AssertTrue["3x3 matrix with eigenvalues 0.5, -1, -3: exponents within 0.02 from the identity frame (200 time units)",
    Max[Abs[plain["exponents"] - {0.5, -1.0, -3.0}]] < 0.02];
  AssertTrue["the same from the frame of a first call: exponents to 1e-9",
    Max[Abs[warm["exponents"] - {0.5, -1.0, -3.0}]] < 10^-9];
  AssertTrue["the exponents add up to the trace -3.5 (to 1e-9), with or without the frame",
    Abs[Total[plain["exponents"]] + 3.5] < 10^-9 && Abs[Total[warm["exponents"]] + 3.5] < 10^-9];
  AssertTrue["sumLogDet is the trace too", Abs[warm["sumLogDet"] + 3.5] < 10^-9];
  AssertTrue["the returned frame is a 3x3 orthogonal matrix",
    Dimensions[warm["frame"]] === {3, 3} && Max[Abs[Transpose[warm["frame"]] . warm["frame"] - IdentityMatrix[3]]] < 10^-12];
  idr = STEMLyapunovSpectrum[st, {1.0, 0.0, 0.0}, 2000, 0.1, "Frame" -> N[IdentityMatrix[3]]];
  AssertTrue["\"Frame\" -> the identity gives exactly the default result",
    idr["exponents"] === plain["exponents"] && idr["state"] === plain["state"]];
  AssertTrue["a frame of the wrong size is ignored (the identity is used)",
    STEMLyapunovSpectrum[st, {1.0, 0.0, 0.0}, 50, 0.1, "Frame" -> {{1.0, 0.0}, {0.0, 1.0}}]["exponents"] ===
      STEMLyapunovSpectrum[st, {1.0, 0.0, 0.0}, 50, 0.1]["exponents"]];
];
Module[{a = {{-0.2, 2.0, 0.0}, {-2.0, -0.2, 0.0}, {0.0, 0.0, -1.0}}, e, st, w, r},
  e = MatrixExp[0.1 a]; st = Function[x, {e . x, e}];
  w = STEMLyapunovSpectrum[st, {1.0, 0.0, 1.0}, 1000, 0.1];
  r = STEMLyapunovSpectrum[st, w["state"], 10000, 0.1, "Frame" -> w["frame"]];
  AssertTrue["a complex pair -0.2 +- 2i with a real -1: exponents -0.2, -0.2, -1 within 5e-3 (1000 time units)",
    Max[Abs[r["exponents"] - {-0.2, -0.2, -1.0}]] < 5 10^-3];
];
Module[{p = LorenzChaosParams[0.9], a, e, st, w, r},
  (* the Lorenz system linearised at the origin, rho = 0.9: the z axis and the x-y plane are invariant *)
  a = {{-10.0, 10.0, 0.0}, {0.9, -1.0, 0.0}, {0.0, 0.0, -8.0 / 3.0}};
  e = MatrixExp[0.1 a]; st = Function[x, {e . x, e}];
  w = STEMLyapunovSpectrum[st, {1.0, 1.0, 1.0}, 1000, 0.1, "Frame" -> RotationMatrix[0.7, {1.0, 2.0, 3.0}]];
  r = STEMLyapunovSpectrum[st, w["state"], 2000, 0.1, "Frame" -> w["frame"]];
  AssertTrue["the origin's matrix at rho = 0.9 from a rotated frame: the eigenvalues to 1e-8",
    Max[Abs[r["exponents"] - LorenzOriginExponents[p]]] < 10^-8];
  AssertTrue["LorenzOriginExponents agrees with Eigenvalues of that matrix",
    Max[Abs[LorenzOriginExponents[p] - Reverse[Sort[Re[Eigenvalues[a]]]]]] < 10^-12];
];
AssertTrue["LorenzOriginExponents at rho = 0 is -1, -8/3, -10",
  Max[Abs[LorenzOriginExponents[LorenzChaosParams[0.0]] - {-1.0, -8.0 / 3.0, -10.0}]] < 10^-12];
Print[""];

(* -- The Lorenz tangent step ------------------------------------------ *)
Print["-- Lorenz tangent step --"];
Module[{p = LorenzChaosParams[28.0], st, x0 = {2.0, 3.0, 20.0}, r, f, fd, eps = 10^-6},
  st = LorenzTangentStep[p, 0.1, 20];
  r = st[x0];
  f = Through[NDSolveValue[{x'[t] == 10 (y[t] - x[t]), y'[t] == x[t] (28 - z[t]) - y[t], z'[t] == x[t] y[t] - 8/3 z[t],
        x[0] == 2, y[0] == 3, z[0] == 20}, {x, y, z}, {t, 0, 0.1}, PrecisionGoal -> 12, AccuracyGoal -> 12][0.1]];
  AssertTrue["the state after 0.1 time units agrees with NDSolve to 1e-7", Max[Abs[r[[1]] - f]] < 10^-7];
  fd = Transpose[Table[(st[x0 + eps UnitVector[3, j]][[1]] - st[x0 - eps UnitVector[3, j]][[1]]) / (2 eps), {j, 3}]];
  AssertTrue["the variational matrix agrees with central differences of the flow to 1e-6", Max[Abs[r[[2]] - fd]] < 10^-6];
  AssertTrue["its determinant is Exp[-(sigma + 1 + b) 0.1] to 1e-6", Abs[Det[r[[2]]] - Exp[-(41.0 / 3.0) 0.1]] < 10^-6];
  AssertTrue["a state at the origin for rho < 1 stays there without a message",
    Check[LorenzTangentStep[LorenzChaosParams[0.5], 0.1, 20][{0.0, 0.0, 0.0}][[1]] === {0.0, 0.0, 0.0}, False]];
  (* at rho = 0 the state decays as Exp[-t] and underflows after about 750 time units *)
  AssertTrue["a state that decays past the smallest machine number (rho = 0, 850 time units) gives the eigenvalues without a message",
    Check[Max[Abs[LorenzSpectrum[LorenzChaosParams[0.0], $lorenzChaosStart, 800.0, 50.0]["exponents"] - {-1.0, -8.0 / 3.0, -10.0}]] < 10^-5, False]];
];
AssertTrue["the Hopf value is 24.7368 for sigma = 10, b = 8/3", Abs[LorenzHopfRho[LorenzChaosParams[28.0]] - 470.0 / 19.0] < 10^-12];
AssertTrue["C+ at rho = 28 is (Sqrt[72], Sqrt[72], 27)", Max[Abs[LorenzFixedPoint[LorenzChaosParams[28.0]] - {Sqrt[72.0], Sqrt[72.0], 27.0}]] < 10^-12];
AssertTrue["the sweep grid is 301 exact decimals from 0 to 30, with 28 on it",
  With[{g = LorenzRhoGrid[0.0, 30.0, 0.1]}, Length[g] === 301 && g[[11]] === 1.0 && g[[281]] === 28.0 && Last[g] === 30.0]];
AssertTrue["the presets are sweep (0..30 by 0.1) and talk (20..30 by 0.05)",
  Keys[$lorenzLyapunovPresets] === {"sweep", "talk"} &&
  Lookup[$lorenzLyapunovPresets["talk"], {"start", "end", "step"}] == {20.0, 30.0, 0.05}];
Print[""];

(* -- Maxima detector --------------------------------------------------- *)
Print["-- LocalMaximaParabolic --"];
Module[{ts = Range[0.0, 20.0, 0.005], m},
  m = LocalMaximaParabolic[ts, Sin[ts]];
  AssertTrue["Sin on 0..20 has 3 maxima", Length[m] === 3];
  AssertTrue["at Pi/2, 5 Pi/2, 9 Pi/2 to 1e-6", Max[Abs[m[[All, 1]] - {Pi / 2, 5 Pi / 2, 9 Pi / 2}]] < 10^-6];
  AssertTrue["with value 1 to 1e-10", Max[Abs[m[[All, 2]] - 1.0]] < 10^-10];
];
Module[{ts = Range[0.0, 12.0, 0.005], pk = {{2.003, 30.5}, {5.5012, 47.25}, {9.7507, 38.5}}, ys, m},
  ys = Total[Table[q[[2]] Exp[-(ts - q[[1]])^2 / (2 0.3^2)], {q, pk}]];
  m = LocalMaximaParabolic[ts, ys];
  AssertTrue["three Gaussian peaks between grid points: times to 1e-5", Length[m] === 3 && Max[Abs[m[[All, 1]] - pk[[All, 1]]]] < 10^-5];
  AssertTrue["and heights to 1e-6", Length[m] === 3 && Max[Abs[m[[All, 2]] - pk[[All, 2]]]] < 10^-6];
];
AssertTrue["a rising signal has no maximum (end points never count)", LocalMaximaParabolic[Range[0.0, 1.0, 0.1], Range[0.0, 1.0, 0.1]] === {}];
AssertTrue["a flat top of two equal samples is one maximum", Length[LocalMaximaParabolic[{0.0, 1.0, 2.0, 3.0, 4.0}, {0.0, 1.0, 1.0, 0.0, -1.0}]] === 1];
AssertTrue["a maximum exactly on a grid point is returned unchanged",
  LocalMaximaParabolic[{0.0, 1.0, 2.0}, {0.0, 1.0, 0.0}] == {{1.0, 1.0}}];
Print[""];

(* -- Map analysis on synthetic maps ------------------------------------ *)
Print["-- LorenzMapAnalysis (synthetic) --"];
Module[{tent, zs, an, two},
  (* a tent map on [30, 48] with slope 1.9 and its peak at 39: single-valued by construction *)
  tent[z_] := If[z <= 39.0, 30.9 + 1.9 (z - 30.0), 30.9 + 1.9 (48.0 - z)];
  zs = NestList[tent, 33.1234, 600];
  an = LorenzMapAnalysis[zs];
  AssertTrue["tent map: every bin's spread about the curve is below 1e-9 away from the peak", MapSingleValuedCheck[an]["worst"] < 10^-9];
  AssertTrue["tent map: |slope| is 1.9 in every bin away from the peak",
    Max[Abs[Abs[Delete[an["slopes"], Position[an["occupied"], an["cuspBin"]]]] - 1.9]] < 10^-6];
  AssertTrue["tent map: the cusp is found within one bin of 39", Abs[an["cusp"] - 39.0] < an["width"]];
  AssertTrue["tent map: the raw spread exceeds 0.5 in most bins although the map is single-valued",
    MapSingleValuedCheck[an]["rawAbove"] > 25];
  two = MapIndexed[If[EvenQ[#2[[1]]], #1 + 1.0, #1] &, zs];
  AssertTrue["a two-valued map (every second value moved by 1) fails check 8", !MapSingleValuedCheck[LorenzMapAnalysis[two]]["pass"]];
  AssertTrue["a map of slope 0.5 fails check 9",
    !MapSlopeCheck[LorenzMapAnalysis[NestList[30.0 + 0.5 (# - 30.0) + 5.0 Sin[#]^2 &, 33.0, 300]]]["pass"]];
];
Print[""];

(* -- Checks 1-2 at reduced length -------------------------------------- *)
Print["-- Divergence (checks 1-2) --"];
Module[{c1 = DivergenceRateCheck[8], c2 = DivergenceDecayCheck[], pair, an, st, p28 = LorenzChaosParams[28.0], p20 = LorenzChaosParams[20.0], s28, s20, off},
  AssertTrue["check 1 with 8 pairs: every pair grows, mean slope between 0.7 and 1.1", c1["n"] === 8 && 0.7 < c1["mean"] < 1.1];
  AssertTrue["check 2: at rho = 20, after the transient of 20, the distance ends below its start with a negative slope",
    c2["pass"] && c2["end"] < 10^-7 && c2["transient"] == 20.0];
  AssertTrue["check 2 without a transient is the pair from (1, 1, 1) and also decays",
    With[{c = DivergenceDecayCheck[0.0]}, c["pass"] && c["transient"] == 0.0 && c["max"] > 2 10^-6]];
  s28 = LorenzTransientStart[p28, 20.0]; s20 = LorenzTransientStart[p20, 20.0];
  AssertTrue["the transient is 20 time units by default; a transient of 0 gives the start itself",
    $lorenzDivergenceTransient == 20.0 && LorenzTransientStart[p28, 0.0] === {1.0, 1.0, 1.0} && LorenzTransientStart[p28, 0.0, {2, 3, 4}] === {2.0, 3.0, 4.0}];
  AssertTrue["after 20 time units the solution is the flow from (1, 1, 1) at t = 20, on the attractor at rho = 28 and within 0.6 of C+ or C- at rho = 20",
    Max[Abs[s28 - Through[LorenzFlow[p28, {1.0, 1.0, 1.0}, 25.0][20.0]]]] < 10^-3 && 5 < s28[[3]] < 48 && Abs[s28[[1]]] < 20 &&
    Min[Norm[s20 - LorenzFixedPoint[p20]], Norm[s20 - {-1, -1, 1} LorenzFixedPoint[p20]]] < 0.6];
  pair = LorenzPairRuns[p28, 10^-6, 40.0, s28];
  an = LorenzPairAnalysis[pair];
  AssertTrue["classic pair: the two solutions start at the transient's point and 1e-6 higher in z",
    pair["start"] === s28 && Max[Abs[Through[pair["b"][0.0]] - s28 - {0.0, 0.0, 10^-6}]] < 10^-12];
  AssertTrue["classic pair: the distance starts at 1e-6, exceeds 1 between t = 8 and 22 and 20 after that",
    Abs[First[an["d"]] - 10^-6] < 10^-12 && 8 < an["tExceed1"] < 22 && an["tTop"] > an["tExceed1"]];
  AssertTrue["classic pair: 40 window peaks, the plateau above 10, a growth slope", Length[an["windowPeaks"]] === 40 && an["plateau"] > 10 && an["slopeKind"] === "growth"];
  AssertTrue["classic pair: the heard slope is within 0.2 of lambda1 = 0.9056 (single pairs scatter by 0.1)", Abs[an["slope"] - $lorenzLambda1Reference] < 0.2];
  off = LorenzPairAnalysis[LorenzPairRuns[p28, 10^-6, 40.0]];
  AssertTrue["without the transient the pair from (1, 1, 1) has a slope below 0.7 and separates later", off["slope"] < 0.7 && off["tExceed1"] > an["tExceed1"] + 3];
  st = LorenzPairAnalysis[LorenzPairRuns[p20, 10^-6, 40.0, s20]];
  AssertTrue["stable pair: never exceeds 1, decay slope within 0.03 of the fixed point's -0.155, no levelling",
    MissingQ[st["tExceed1"]] && st["slopeKind"] === "decay" && Abs[st["slope"] + 0.155] < 0.03 && MissingQ[st["levelUnit"]]];
  AssertTrue["the presets are classic (28, 1e-6), close (28, 1e-9), stable (20, 1e-6)",
    Keys[$lorenzDivergencePresets] === {"classic", "close", "stable"} &&
    N[Lookup[#, {"rho", "delta"}] & /@ Values[$lorenzDivergencePresets]] == {{28.0, 10^-6}, {28.0, 10^-9}, {20.0, 10^-6}}];
];
Print[""];

(* -- Checks 3-6 at reduced length -------------------------------------- *)
Print["-- Lyapunov (checks 3-6) --"];
Module[{sw, c3, c4, c5, c6, sw6, plain},
  sw = Block[{Print}, LorenzSpectrumSweep[{0.0, 0.5, 0.9, 10.0, 28.0}, $lorenzChaosStart, 100.0, 200.0]];
  c3 = LorenzSumCheck[sw];
  AssertTrue["check 3: the exponents add up to -13.6667 within 1e-3 at rho = 0, 0.5, 0.9, 10, 28", c3["pass"] && Abs[c3["reference"] + 41.0 / 3.0] < 10^-12];
  c4 = LorenzOriginCheck[sw];
  AssertTrue["check 4: at rho = 0, 0.5, 0.9 the exponents equal the origin's eigenvalues within 1e-3 (average 200)",
    c4["pass"] && c4["nPoints"] === 3 && c4["fromGrid"]];
  AssertTrue["check 4 on a grid without rho < 1 uses 0, 0.5 and 0.9",
    With[{c = LorenzOriginCheck[Join[sw, <|"rhos" -> {10.0, 28.0}, "exponents" -> sw["exponents"][[4 ;; 5]]|>]]},
      c["pass"] && !c["fromGrid"] && c["nPoints"] === 3]];
  c5 = LorenzClassicCheck[$lorenzChaosStart, 100.0, 2000.0];
  AssertTrue["check 5 over 2000 time units: lambda1 within 0.03 of 0.9056, lambda2 within 0.01 of 0",
    Abs[c5["lambda1"] - 0.9056] < 0.03 && Abs[c5["lambda2"]] < 0.01];
  AssertTrue["at rho = 28 lambda3 is near -14.57", Abs[c5["lambda3"] + 14.57] < 0.05];
  sw6 = Block[{Print}, LorenzSpectrumSweep[{5.0, 15.0, 23.0, 23.9, 28.0}, $lorenzChaosStart, 100.0, 200.0]];
  c6 = LorenzStabilityCheck[sw6];
  AssertTrue["check 6: lambda1 <= 0 at rho = 5, 15, 23 and > 0 at 28", c6["pass"] && Max[sw6["lambda1"][[1 ;; 3]]] <= 0 && c6["lambda28"] > 0.5];
  AssertTrue["check 6: at rho = 23.9 the run from (1, 1, 1) is in transient chaos, and from near C+ lambda1 is negative",
    Length[c6["transientChaos"]] === 1 && c6["transientChaos"][[1]]["rho"] == 23.9 && c6["transientChaos"][[1]]["sweep"] > 0.3 &&
    c6["transientChaos"][[1]]["fixedPoint"] < 0];
  AssertTrue["check 6: lambda1 first exceeds 0.01 at 23.9 on this grid; the Hopf value 24.7368 is reported",
    c6["firstAbove"] == 23.9 && Abs[c6["hopf"] - 24.7368] < 10^-4];
  AssertTrue["check 6 fails when lambda1 at rho = 28 is not positive",
    !LorenzStabilityCheck[Join[sw6, <|"lambda1" -> ReplacePart[sw6["lambda1"], 5 -> -0.1]|>]]["pass"]];
  plain = LorenzSpectrum[LorenzChaosParams[10.0], $lorenzChaosStart, 0.0, 50.0];
  AssertTrue["LorenzSpectrum with no transient still returns three exponents", Length[plain["exponents"]] === 3 && VectorQ[plain["exponents"], NumericQ]];
];
Print[""];

(* -- Checks 7-10 at reduced length ------------------------------------- *)
Print["-- Maxima (checks 7-10) --"];
Module[{mx, an},
  mx = LorenzMaxima[LorenzChaosParams[28.0], $lorenzChaosStart, 50.0, 200.0];
  an = LorenzMapAnalysis[mx["z"]];
  AssertTrue["check 7 over 200 time units: the rate is within 10 percent of 1.3", MaximaRateCheck[mx]["pass"]];
  AssertTrue["the maxima lie between 29 and 48.5 and their times increase", 29 < Min[mx["z"]] && Max[mx["z"]] < 48.5 && Min[Differences[mx["times"]]] > 0.3];
  AssertTrue["check 8: the spread about the curve is below 0.5 in every bin away from the cusp", MapSingleValuedCheck[an]["pass"]];
  AssertTrue["check 9: |slope| > 1 in at least 95 percent of the occupied bins", MapSlopeCheck[an]["pass"]];
  AssertTrue["check 10: the cusp lies within 1.0 of 38.5", MapCuspCheck[an]["pass"]];
  (* z'' is a few hundred at a maximum, so |z'| < 0.5 puts the refined time within about 2e-3 of the true one *)
  AssertTrue["at every refined maximum z' = x y - b z is below 0.5 in magnitude (z'' is a few hundred)",
    Module[{f = LorenzFlow[LorenzChaosParams[28.0], $lorenzChaosStart, 60.0], m},
      m = LocalMaximaParabolic[Range[50.0, 60.0, 0.005], f[[3]][Range[50.0, 60.0, 0.005]]];
      Max[Abs[f[[1]][#] f[[2]][#] - 8.0 / 3.0 f[[3]][#]] & /@ m[[All, 1]]] < 0.5]];
];
Print[""];

(* -- Sonification ------------------------------------------------------ *)
Print["-- Sonification --"];
Module[{srT = 8000, pair, an, s, plan, ly, zm, mp},
  pair = LorenzPairRuns[LorenzChaosParams[28.0], 10^-6, 4.0];
  an = LorenzPairAnalysis[pair];
  s = SonifyLorenzDivergence[pair, an, 0.5, 80.0, 1200.0, srT];
  AssertTrue["divergence: both buffers hold 4 time units x 0.5 s x 8000 samples", Length[s["leftBuf"]] === 16000 && Length[s["rightBuf"]] === 16000];
  AssertTrue["divergence: while the solutions are 1e-5 apart the channels agree to 1e-3", Max[Abs[s["leftBuf"] - s["rightBuf"]]] < 10^-3];
  AssertTrue["divergence: no saturation marker in 4 time units", MissingQ[s["markerTime"]]];
  AssertTrue["divergence: the separation voice starts at 220 Hz and its floor is delta^2 / 20",
    Abs[STEMSeparationHz[10^-6, 10^-6, 20.0, s["floor"]] - 220.0] < 10^-9 && Abs[s["floor"] - 5 10^-14] < 10^-20 &&
    Abs[STEMSeparationHz[20.0, 10^-6, 20.0, s["floor"]] - 880.0] < 10^-9 && Abs[STEMSeparationHz[10^-20, 10^-6, 20.0, s["floor"]] - 55.0] < 10^-9];
  (* lambda1 as the sweep finds it from (1, 1, 1): negative up to 23.7, 0.75 from 23.8 on *)
  l1[g_] := If[# >= 23.8 - 10^-9, 0.75, -0.03] & /@ g;
  plan = With[{g = LorenzRhoGrid[0.0, 30.0, 0.1]}, LorenzAnnouncementPlan[g, l1[g]]];
  AssertTrue["sweep: \"fixed point exchange\" at rho = 1 (step 11), \"chaos\" at the first step with lambda1 > 0.01 (rho = 23.8, step 239), \"fixed points lose stability\" at the first step past 24.7368 (rho = 24.8, step 249)",
    plan[[All, "text"]] === {"fixed point exchange", "chaos", "fixed points lose stability"} && plan[[All, "step"]] === {11, 239, 249} &&
    plan[[All, "key"]] === {"fixed_point_exchange", "chaos_onset", "hopf"} && plan[[2, "value"]] == 23.8 && Abs[plan[[3, "value"]] - 24.7368] < 10^-4];
  AssertTrue["talk: \"chaos\" at rho = 23.8 and \"fixed points lose stability\" at rho = 24.75", With[{g = LorenzRhoGrid[20.0, 30.0, 0.05]},
    With[{pl = LorenzAnnouncementPlan[g, l1[g]]}, pl[[All, "text"]] === {"chaos", "fixed points lose stability"} && g[[pl[[All, "step"]]]] == {23.8, 24.75}]]];
  AssertTrue["a grid from 2 to 10 with lambda1 below 0.01 has no word; lambda1 = 0.01 exactly is not chaos",
    With[{g = LorenzRhoGrid[2.0, 10.0, 0.5]}, LorenzAnnouncementPlan[g, ConstantArray[0.01, Length[g]]] === {}] && MissingQ[LorenzFirstChaosStep[{-1.0, 0.0, 0.01}]] &&
    LorenzFirstChaosStep[{-1.0, 0.011, 0.5}] === 2];
  AssertTrue["a grid that starts in chaos says \"chaos\" at its first step and nothing else",
    With[{g = LorenzRhoGrid[26.0, 30.0, 0.5]}, With[{pl = LorenzAnnouncementPlan[g, ConstantArray[0.8, Length[g]]]}, pl[[All, "text"]] === {"chaos"} && pl[[1, "step"]] === 1]]];
  AssertTrue["when chaos and rho_H fall on the same step, \"chaos\" comes first; both bifurcations of the fixed points have the 660 Hz marker, chaos 440 Hz",
    With[{pl = LorenzAnnouncementPlan[{20.0, 25.0, 30.0}, {-0.1, 0.8, 0.9}]}, pl[[All, "key"]] === {"chaos_onset", "hopf"} && pl[[All, "step"]] === {2, 2}] &&
    $lorenzSweepMarkers[#]["freq"] & /@ {"fixed_point_exchange", "chaos_onset", "hopf"} === {660.0, 440.0, 660.0}];
  With[{g = LorenzRhoGrid[20.0, 30.0, 0.5]},
    ly = SonifyLorenzLyapunov[g, l1[g], -0.5, 0.2, 220.0, 1.0, LorenzAnnouncementPlan[g, l1[g]], False, srT];
    AssertTrue["lyapunov with the plan and no words: the markers change the buffer at the steps of rho = 24 (first above 0.01 on this grid) and 25",
      ly["plan"][[All, "step"]] === {9, 11} && Length[ly["leftBuf"]] === 20 * 1600 && ly["announcements"] === {}]];
  ly = SonifyLorenzLyapunov[{0.0, 1.0, 2.0}, {-1.0, 0.0, 0.5}, -0.5, 0.2, 220.0, 1.0, {}, False, srT];
  AssertTrue["lyapunov: (n - 1) steps of 0.2 s, both channels equal, tone from the floor (155.6 Hz) to 311.1 Hz",
    Length[ly["leftBuf"]] === 3200 && ly["leftBuf"] === ly["rightBuf"] &&
    Abs[ly["toneHzRange"][[1]] - 220.0 2^-0.5] < 0.5 && Abs[ly["toneHzRange"][[2]] - 220.0 2^0.5] < 0.5];
  zm = {30.0, 39.0, 48.0, 38.0, 37.0, 40.0};
  mp = SonifyLorenzMap[zm, 38.5, 4, 220.0, srT];
  AssertTrue["maxima: 6 notes of 0.25 s", Length[mp["leftBuf"]] === 12001 && mp["noteTimes"] == {0.0, 0.25, 0.5, 0.75, 1.0, 1.25}];
  AssertTrue["maxima: the smallest maximum sounds at 220 Hz, the largest two octaves higher, the middle one an octave higher",
    Abs[mp["freqs"][[1]] - 220.0] < 10^-9 && Abs[mp["freqs"][[3]] - 880.0] < 10^-9 && Abs[mp["freqs"][[2]] - 440.0] < 10^-9];
  AssertTrue["maxima: clicks on the notes that changed side of the cusp (2, 4 and 6), never on the first",
    mp["crossed"] === {False, True, False, True, False, True}];
  AssertTrue["maxima: the lowest note is hard left and the highest hard right",
    Max[Abs[mp["rightBuf"][[1 ;; 1990]]]] < 10^-9 && Max[Abs[mp["leftBuf"][[4050 ;; 5990]]]] < 10^-9];
];
Print[""];

(* -- Narration and console formatting ---------------------------------- *)
Print["-- Narration --"];
Module[{an, anS, c1, c2, c, texts, f},
  an  = <|"tExceed1" -> 13.51, "tTop" -> 16.61, "top" -> 20.0, "maxDistance" -> 49.2, "endDistance" -> 19.7, "slope" -> 0.8959, "slopeKind" -> "growth"|>;
  anS = <|"tExceed1" -> Missing["Never"], "tTop" -> Missing["Never"], "top" -> 20.0, "maxDistance" -> 3.4 10^-6, "endDistance" -> 2.1 10^-8|>;
  c1 = <|"pass" -> True, "nPairs" -> 20, "mean" -> 0.8747|>; c2 = <|"pass" -> True, "start" -> 10^-6, "end" -> 2.1 10^-8|>;
  c = <|3 -> <|"pass" -> True, "reference" -> -41.0 / 3.0, "worst" -> 6.0 10^-6|>, 4 -> <|"pass" -> True|>,
        5 -> <|"pass" -> True, "lambda1" -> 0.9046, "lambda2" -> 0.00003|>,
        6 -> <|"pass" -> True, "firstAbove" -> 23.8, "hopf" -> 24.7368, "transientChaos" -> {<|"fixedPoint" -> -0.02|>}, "lambda28" -> 0.91|>,
        7 -> <|"pass" -> True, "rate" -> 1.332|>, 8 -> <|"pass" -> True, "worst" -> 0.0513|>,
        9 -> <|"pass" -> True, "count" -> 48, "nOccupied" -> 48|>, 10 -> <|"pass" -> True, "cusp" -> 38.552|>|>;
  f = Join[c, <|3 -> Join[c[3], <|"pass" -> False, "worst" -> 0.02|>], 6 -> Join[c[6], <|"pass" -> False, "firstAbove" -> Missing["Never"]|>]|>];
  texts = Join[
    KeyValueMap[BuildLorenzDivergenceIntroText[#1, #2["rho"], #2["delta"]] &, $lorenzDivergencePresets],
    {BuildLorenzDivergenceIntroText["custom", 26.5, 2.5 10^-5], BuildLorenzDivergenceIntroText["classic", 28.0, 10^-6, 0.0],
     BuildLorenzDivergenceOutroText[an, c1, c2], BuildLorenzDivergenceOutroText[an, c1, c2, 0.9056], BuildLorenzDivergenceOutroText[KeyDrop[an, "slope"], c1, c2],
     BuildLorenzDivergenceOutroText[anS, Join[c1, <|"pass" -> False, "mean" -> Missing[]|>], Join[c2, <|"pass" -> False, "end" -> 1.0|>]],
     BuildLorenzLyapunovIntroText["sweep", 0.0, 30.0], BuildLorenzLyapunovIntroText["talk", 20.0, 30.0], BuildLorenzLyapunovIntroText["custom", 1.5, 2.25],
     BuildLorenzLyapunovOutroText[c[3], c[4], c[5], c[6]], BuildLorenzLyapunovOutroText[f[3], f[4], f[5], f[6]],
     BuildLorenzMaximaIntroText[28.0, 4, 666], BuildLorenzMaximaOutroText[c[7], c[8], c[9], c[10]]}];
  AssertTrue["every intro and outro sentence starts with a capital letter and ends with a full stop",
    AllTrue[texts, StringQ[#] && NarrationConventionIssues[#] === {} &]];
  AssertTrue["the divergence outro is one sentence for the run and one per check",
    Length[NarrationSentences[BuildLorenzDivergenceOutroText[an, c1, c2]]] === 3 && Length[NarrationSentences[BuildLorenzDivergenceOutroText[an, c1, c2, 0.9056]]] === 3];
  AssertTrue["the divergence outro gives the heard slope against lambda1 when a reference is passed, and only the slope without one",
    StringContainsQ[BuildLorenzDivergenceOutroText[an, c1, c2, 0.9056], "grew at 0.9 per time unit, against the largest Lyapunov exponent, 0.91, passed one at time 13.5"] &&
    StringContainsQ[BuildLorenzDivergenceOutroText[an, c1, c2], "grew at 0.9 per time unit, passed one at time 13.5"] &&
    StringContainsQ[BuildLorenzDivergenceOutroText[anS, c1, c2, 0.9056], "never reached one"]];
  AssertTrue["the divergence intro names the transient, and reads as before without one",
    StringContainsQ[BuildLorenzDivergenceIntroText["classic", 28.0, 10^-6], "run together for 20 time units; then the audio begins, with the right one moved one millionth higher in z"] &&
    StringContainsQ[BuildLorenzDivergenceIntroText["classic", 28.0, 10^-6, 0.0], "the left one started at one, one, one and the right one one millionth higher in z"]];
  AssertTrue["the lyapunov outro is one sentence for the sweep and one per check (3 to 6)",
    Length[NarrationSentences[BuildLorenzLyapunovOutroText[c[3], c[4], c[5], c[6]]]] === 5];
  AssertTrue["the maxima outro is one sentence for the run and one per check (7 to 10)",
    Length[NarrationSentences[BuildLorenzMaximaOutroText[c[7], c[8], c[9], c[10]]]] === 5];
  AssertTrue["a failed check is spoken as failed",
    StringContainsQ[BuildLorenzLyapunovOutroText[f[3], f[4], f[5], f[6]], "Check 3 failed"] &&
    StringContainsQ[BuildLorenzLyapunovOutroText[f[3], f[4], f[5], f[6]], "Check 6 failed"]];
  AssertTrue["deltas are spoken as one millionth and one billionth", SpokenSmall[10^-6] === "one millionth" && SpokenSmall[10^-9] === "one billionth"];
  AssertTrue["LorenzSci writes 1e-6, 2.17e-6, 5e-14 and leaves 0.0142 and 46.6 as decimals",
    {LorenzSci[10^-6], LorenzSci[2.17 10^-6], LorenzSci[5 10^-14], LorenzSci[0.0142], LorenzSci[46.6]} === {"1e-6", "2.17e-6", "5e-14", "0.0142", "46.6"}];
  AssertTrue["LorenzFixed and LorenzCSVNumber are one line of plain decimals",
    LorenzFixed[-0.5, 3] === "-0.500" && !StringContainsQ[LorenzCSVNumber[1.234 10^-7], "\n"] && !StringContainsQ[LorenzCSVNumber[1.234 10^-7], "^"]];
];
Print[""];

(* -- Config ------------------------------------------------------------- *)
Print["-- Config --"];
Module[{c = LoadConfig["lorenz", {}], g},
  g[k_, d_] := GetCfg[c, k, d];
  AssertTrue["simulation.lorenz holds the flat keys of the three modes with their defaults",
    g[{"simulation", "lorenz", "divergence_preset"}, ""] === "classic" && g[{"simulation", "lorenz", "divergence_delta"}, 0] == 10^-6 &&
    g[{"simulation", "lorenz", "divergence_time"}, 0] == 40 && g[{"simulation", "lorenz", "divergence_transient"}, 0] == 20 &&
    g[{"simulation", "lorenz", "lyapunov_preset"}, ""] === "sweep" &&
    g[{"simulation", "lorenz", "lyapunov_transient"}, 0] == 100 && g[{"simulation", "lorenz", "lyapunov_average"}, 0] == 1000 &&
    g[{"simulation", "lorenz", "lyapunov_renormalise_every"}, 0] == 0.1 && g[{"simulation", "lorenz", "maxima_transient"}, 0] == 50 &&
    g[{"simulation", "lorenz", "maxima_time"}, 0] == 500];
  AssertTrue["sonification.lorenz holds seconds_per_time_unit 0.5, notes_per_second 4, reference 220 Hz, floor -0.5",
    g[{"sonification", "lorenz", "seconds_per_time_unit"}, 0] == 0.5 && g[{"sonification", "lorenz", "notes_per_second"}, 0] == 4 &&
    g[{"sonification", "lorenz", "lyapunov_reference_hz"}, 0] == 220 && g[{"sonification", "lorenz", "lyapunov_floor"}, 0] == -0.5 &&
    g[{"sonification", "lorenz", "lyapunov_octaves_per_unit"}, 0] == 1];
  AssertTrue["the default mode is still lorenz", g[{"simulation", "mode"}, ""] === "lorenz"];
  AssertTrue["a preset is set on the command line",
    GetCfg[LoadConfig["lorenz", {"--simulation.lorenz.divergence_preset=close"}], {"simulation", "lorenz", "divergence_preset"}, ""] === "close"];
];
Print[""];

Print["Results: ", passed, " passed, ", failed, " failed."];
If[failed > 0, Exit[1], Exit[0]];
