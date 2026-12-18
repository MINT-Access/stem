#!/usr/bin/env wolframscript

(* Exit 1 if this file stops before its Results line (syntax error, abort,
   uncaught Throw): stem-core/tests/harness.wl. *)
Get[FileNameJoin[{DirectoryName[$InputFileName], "..", "..", "stem-core", "tests", "harness.wl"}]];
STEMTestGuard[];

(* henon/tests/test_model.wl — Unit tests for the Hénon map model *)

$projectRoot  = FileNameJoin[{DirectoryName[$InputFileName], ".."}];
$stemCoreRoot = FileNameJoin[{$projectRoot, "..", "stem-core"}];
Get[FileNameJoin[{$stemCoreRoot, "init.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "model.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "speech.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "output.wl"}]];

passed = 0; failed = 0;
AssertTrue[label_String, condition_] :=
  If[TrueQ[condition],
    Print["  PASS  ", label]; passed++,
    Print["  FAIL  ", label]; failed++
  ];

Print["=== henon/src/model.wl unit tests ==="];
Print[""];

(* ── HenonMap basics ─────────────────────────────────────────────── *)
Print["-- HenonMap --"];
AssertTrue["F[{0,0},1.4,0.3] = {1,0}", HenonMap[{0.0, 0.0}, 1.4, 0.3] === {1.0, 0.0}];
Module[{r = HenonMap[{0.5, 0.2}, 1.4, 0.3]},
  AssertTrue["F[{0.5,0.2},1.4,0.3] matches hand calc",
    Abs[r[[1]] - (1.0 - 1.4*0.25 + 0.2)] < 10^-12 && Abs[r[[2]] - 0.3*0.5] < 10^-12]
];
Print[""];

(* ── HenonMapInverse round trip ──────────────────────────────────── *)
Print["-- HenonMapInverse --"];
Module[{pt = {0.37, -0.21}, fwd, back},
  fwd  = HenonMap[pt, 1.4, 0.3];
  back = HenonMapInverse[fwd, 1.4, 0.3];
  AssertTrue["forward-then-inverse recovers the original point", Norm[pt - back] < 10^-9]
];
Print[""];

(* ── Jacobian: exact -b everywhere, including off-attractor points ── *)
Print["-- HenonJacobianDetAt --"];
AssertTrue["det = -b at the origin",       Abs[HenonJacobianDetAt[0.0, 0.0, 1.4, 0.3] - (-0.3)] < 10^-12];
AssertTrue["det = -b at an arbitrary point", Abs[HenonJacobianDetAt[3.7, -2.2, 1.4, 0.3] - (-0.3)] < 10^-12];
AssertTrue["det = -b for a different b too", Abs[HenonJacobianDetAt[1.0, 1.0, 1.4, 0.7] - (-0.7)] < 10^-12];
Print[""];

(* ── Fixed point: a x*^2 + (1-b) x* - 1 == 0 ─────────────────────── *)
Print["-- HenonFixedPointX --"];
Module[{a = 1.4, b = 0.3, xfp},
  xfp = HenonFixedPointX[a, b];
  AssertTrue["fixed point solves its defining quadratic",
    Abs[a*xfp^2 + (1.0 - b)*xfp - 1.0] < 10^-9];
  AssertTrue["fixed point is an actual fixed point of the map",
    Norm[HenonMap[{xfp, b*xfp}, a, b] - {xfp, b*xfp}] < 10^-9]
];
Print[""];

(* ── First flip bifurcation: closed form vs FindRoot agree ───────── *)
Print["-- FirstFlipBifurcationA --"];
Module[{b = 0.3, aRoot, aClosed},
  aRoot   = FirstFlipBifurcationA[b];
  aClosed = FirstFlipBifurcationAClosedForm[b];
  AssertTrue["FindRoot result matches the closed form 3(1-b)^2/4",
    Abs[aRoot - aClosed] < 10^-9];
  AssertTrue["just below a1: period 1", ClassifyPeriod[aRoot - 0.02, b] === 1];
  AssertTrue["just above a1: period 2", ClassifyPeriod[aRoot + 0.02, b] === 2]
];
Print[""];

(* ── ClassifyPeriod at known landmark points ─────────────────────── *)
Print["-- ClassifyPeriod --"];
AssertTrue["a=0.2 settles to period 1",  ClassifyPeriod[0.2, 0.3] === 1];
AssertTrue["a=0.6 settles to period 2",  ClassifyPeriod[0.6, 0.3] === 2];
AssertTrue["a=0.95 settles to period 4", ClassifyPeriod[0.95, 0.3] === 4];
AssertTrue["a=1.4 (canonical) is far from any low period (chaotic)",
  ClassifyPeriod[1.4, 0.3] > 20];
Print[""];

(* ── Sweep landmarks: ordering and plausibility ──────────────────── *)
Print["-- HenonSweepLandmarks --"];
Module[{lm = HenonSweepLandmarks[0.3]},
  AssertTrue["first_bifurcation < second_bifurcation",
    lm["first_bifurcation"] < lm["second_bifurcation"]];
  AssertTrue["second_bifurcation < third_bifurcation",
    lm["second_bifurcation"] < lm["third_bifurcation"]];
  AssertTrue["third_bifurcation < chaos_onset",
    lm["third_bifurcation"] < lm["chaos_onset"]];
  AssertTrue["chaos_onset < periodic_window",
    lm["chaos_onset"] < lm["periodic_window"]];
  AssertTrue["periodic_window has a low settled period (< 20)",
    lm["periodic_window_period"] < 20];
  AssertTrue["Feigenbaum-like ratio is within 10% of the universal 4.6692",
    Abs[lm["feigenbaum_ratio"] - 4.6692] / 4.6692 < 0.10]
];
Print[""];

(* ── Lyapunov exponents at canonical parameters ──────────────────── *)
Print["-- HenonLyapunovExponents --"];
Module[{lyaps = HenonLyapunovExponents[1.4, 0.3, 20000, 2000]},
  AssertTrue["two exponents returned", Length[lyaps] === 2];
  AssertTrue["largest exponent is positive (chaos signature)", First[lyaps] > 0];
  AssertTrue["sum equals log(b) to tight tolerance",
    Abs[Total[lyaps] - Log[0.3]] < 10^-6];
  AssertTrue["largest exponent within 20% of the ~0.42 literature benchmark",
    Abs[First[lyaps] - 0.42] / 0.42 < 0.20]
];
Print[""];

(* ── The four correctness checks, run directly ───────────────────── *)
Print["-- Correctness checks --"];
AssertTrue["JacobianCheck passes at canonical parameters", JacobianCheck[1.4, 0.3]["pass"]];
Module[{lyaps = HenonLyapunovExponents[1.4, 0.3, 50000, 2000]},
  AssertTrue["LyapunovSumCheck passes",       LyapunovSumCheck[lyaps, 0.3]["pass"]];
  AssertTrue["LyapunovBenchmarkCheck passes", LyapunovBenchmarkCheck[lyaps]["pass"]]
];
AssertTrue["InverseExactnessCheck passes", InverseExactnessCheck[1.4, 0.3]["pass"]];
Print[""];

(* ── Mode data-assembly shapes ────────────────────────────────────── *)
Print["-- HenonAttractorModel / HenonSweepModel / HenonReverseModel --"];
Module[{am = HenonAttractorModel[0.1, 0.1, 1.4, 0.3, 200, 500]},
  AssertTrue["attractor trajectory has nPoints+1 entries", Length[am["trajectory"]] === 501]
];
Module[{sm = HenonSweepModel[0.2, 1.4, 15, 0.3, 0.1, 0.1, 200, 20]},
  AssertTrue["aValues has 15 entries", Length[sm["aValues"]] === 15];
  AssertTrue["attractors has 15 entries", Length[sm["attractors"]] === 15];
  AssertTrue["each attractor step has 21 points (nAttractor+1)", Length[sm["attractors"][[1]]] === 21];
  AssertTrue["aValues starts at a_start", sm["aValues"][[1]] === 0.2];
  AssertTrue["aValues ends at a_end", Last[sm["aValues"]] === 1.4]
];
Module[{rm = HenonReverseModel[0.1, 0.1, 1.4, 0.3, 200, 30, 8]},
  AssertTrue["forwardSeg has nForward+1 entries", Length[rm["forwardSeg"]] === 31];
  AssertTrue["reversedSeg is the exact reverse of forwardSeg",
    rm["reversedSeg"] === Reverse[rm["forwardSeg"]]];
  AssertTrue["inverse-demo round-trip error is tiny", rm["inverseDemoMaxError"] < 10^-6]
];
Print[""];

(* ── Box-counting dimension: sanity range only (diagnostic estimate) ── *)
Print["-- BoxCountingDimension --"];
Module[{am = HenonAttractorModel[0.1, 0.1, 1.4, 0.3, 500, 4000], dim},
  dim = BoxCountingDimension[am["trajectory"]];
  AssertTrue["dimension estimate lands in a plausible range (1.0, 1.6)", 1.0 < dim < 1.6]
];
Print[""];

(* ── Narration: sweep intro names only in-range landmarks; outros ── *)
Print["-- Narration --"];
Module[{lm = HenonSweepLandmarks[0.3], full, chaosZoom, cascadeZoom},
  full        = BuildSweepIntroText[0.2, 1.4, lm];
  chaosZoom   = BuildSweepIntroText[1.05, 1.4, lm];
  cascadeZoom = BuildSweepIntroText[0.3, 1.1, lm];
  AssertTrue["full sweep intro is unchanged (doubling at 0.37, twice more, chaos 1.05, window 1.23)",
    StringEndsQ[full, "non map bifurcation sweep, a from 0.20 to 1.40. Listen for the rhythm doubling near a equals 0.37, doubling again twice more, before dissolving into chaos near a equals 1.05. A brief period-seven window near a equals 1.23 produces a surprising return to order."]];
  AssertTrue["sweep_chaos_zoom (1.05 to 1.4) no longer announces the doubling at 0.37",
    !StringContainsQ[chaosZoom, "0.37"] && StringContainsQ[chaosZoom, "period-seven window near a equals 1.23"]];
  AssertTrue["sweep_cascade_zoom (0.3 to 1.1) no longer promises the period-7 window at 1.23",
    !StringContainsQ[cascadeZoom, "period-seven"] && !StringContainsQ[cascadeZoom, "1.23"] &&
    StringContainsQ[cascadeZoom, "doubling near a equals 0.37, doubling again twice more"]];
  AssertTrue["a range with no landmark says so",
    StringContainsQ[BuildSweepIntroText[0.1, 0.3, lm], "No bifurcation landmark lies inside this range."]];
  AssertTrue["each mode has an outro ending in a full stop",
    AllTrue[{BuildAttractorOutroText[], BuildSweepOutroText[0.2, 1.4], BuildReverseOutroText[]},
      StringStartsQ[#, "This is the end of the"] && StringEndsQ[#, "."] &]];
];
Print[""];

(* ── Output file names (backlog #48) ─────────────────────────────── *)
Print["-- Output file names --"];
Module[{p = HenonOutputPaths["out", "sweep"], q = HenonOutputPaths["out", "sweep_cascade_zoom"], sources},
  AssertTrue["a mode's files are <mode>_audio.wav, <mode>.gif, <mode>.png, <mode>_data.csv",
    FileNameTake /@ Lookup[p, {"wav", "gif", "png", "csv"}] ===
      {"sweep_audio.wav", "sweep.gif", "sweep.png", "sweep_data.csv"}];
  AssertTrue["a preset's files are <mode>_<preset>_audio.wav and so on",
    FileNameTake /@ Lookup[q, {"wav", "gif", "png", "csv"}] ===
      {"sweep_cascade_zoom_audio.wav", "sweep_cascade_zoom.gif", "sweep_cascade_zoom.png",
       "sweep_cascade_zoom_data.csv"}];
  AssertTrue["the files are in the given directory", DirectoryName[p["wav"]] === DirectoryName[FileNameJoin[{"out", "x"}]]];
  sources = Import[FileNameJoin[{$projectRoot, #}], "Text"] & /@ {"main.wl", "experiments.wl"};
  AssertTrue["main.wl and experiments.wl both take their names from HenonOutputPaths",
    AllTrue[sources, StringContainsQ[#, "HenonOutputPaths["] &]];
  AssertTrue["neither builds a file name of its own (no henon_<mode> or _audio.wav literal)",
    NoneTrue[sources, StringContainsQ[#, "\"henon_" | "_audio.wav\"" | "_data.csv\""] &]];
];
Print[""];

Print["Results: ", passed, " passed, ", failed, " failed."];
If[failed > 0, Exit[1], Exit[0]];
