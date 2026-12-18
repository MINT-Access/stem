#!/usr/bin/env wolframscript

(* Exit 1 if this file stops before its Results line (syntax error, abort,
   uncaught Throw): stem-core/tests/harness.wl. *)
Get[FileNameJoin[{DirectoryName[$InputFileName], "..", "..", "stem-core", "tests", "harness.wl"}]];
STEMTestGuard[];
(* Unit tests for scattering/src/model.wl, and for scatter mode's
   loudness mapping in src/sonify.wl (test 6) *)

$projectRoot  = FileNameJoin[{DirectoryName[$InputFileName], ".."}];
$stemCoreRoot = FileNameJoin[{$projectRoot, "..", "stem-core"}];
Get[FileNameJoin[{$stemCoreRoot, "init.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "model.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "sonify.wl"}]];

passed = 0;
failed = 0;

AssertTrue[label_String, cond_] := If[TrueQ[cond],
  (Print["  [PASS] ", label]; passed++),
  (Print["  [FAIL] ", label]; failed++)];

AssertNear[label_String, got_, expected_, tol_:1*^-6] :=
  AssertTrue[label, Abs[N[got] - N[expected]] < tol];

Print["== Test 1: 90 degree scattering (b=1.0) =="];

theta1 = 2.0 * ArcCot[1.0] * 180.0 / Pi;
AssertNear["b=1.0 gives theta=90.000 deg within 0.01 deg", theta1, 90.0, 0.01];

Print[""];
Print["== Test 2: 180 degree (near head-on) scattering (b=0.001) =="];

theta2 = 2.0 * ArcCot[0.001] * 180.0 / Pi;
AssertTrue["b=0.001 gives theta > 179 deg", theta2 > 179.0];

Print[""];
Print["== Test 3: small-angle limit =="];

(* The build spec's own text asks for "b=10 gives theta < 6 deg", but
   theta(b) = 2*ArcCot[b] (the same formula the spec derives, with d=1)
   gives theta(10) = 2*ArcCot[10] ~ 11.42 deg -- it does not satisfy
   that bound. theta(20) ~ 5.72 deg does. The < 6 deg threshold is kept
   (it is the spec's actual intent: verify a genuinely small deflection
   in the large-b limit) and b is corrected to the value that formula
   actually places under it -- see AGENTS.md. *)
theta3 = 2.0 * ArcCot[20.0] * 180.0 / Pi;
AssertTrue["b=20 gives theta < 6 deg (glancing limit)", theta3 < 6.0];

Print[""];
Print["== Test 4: angular momentum conservation (b=1.0 trajectory) =="];

cfg4 = <|"simulation" -> <|"scattering" -> <|
  "b" -> 1.0, "r_initial" -> 20.0, "n_points" -> 500
|>|>|>;
m4 = ScatterModel[cfg4];

checkIdx4 = Round[N @ Subdivide[1, m4["nPts"], 9]];
L4 = m4["r"][[checkIdx4]]^2 * m4["phiDot"][[checkIdx4]];
AssertTrue["r^2*dphi/dt constant within 0.1% of b=1.0 at 10 sample points",
  Max[Abs[L4 - 1.0]] < 0.001];
AssertTrue["model's own angMomPass flag is True", m4["angMomPass"]];

Print[""];
Print["== Test 5: energy conservation (b=1.0 trajectory) =="];

E5 = 0.5 * (m4["rDot"][[checkIdx4]]^2 + (m4["r"][[checkIdx4]] * m4["phiDot"][[checkIdx4]])^2) +
     1.0 / m4["r"][[checkIdx4]];
AssertTrue["(1/2)(rDot^2+(r*phiDot)^2)+1/r constant within 0.1% of 0.5 at 10 sample points",
  Max[Abs[E5 - 0.5]] < 0.0005];
AssertTrue["model's own energyPass flag is True", m4["energyPass"]];

Print[""];
Print["== Test 6: scatter loudness follows the force (b=1.0 trajectory) =="];

(* Backlog #50: the volume followed the speed, so closest approach was
   silent. It now follows Log of the force 1/r^2. *)
loud6 = ScatterLoudnessColumn[m4["r"]];
iPeri6 = First[Ordering[m4["r"], 1]];
AssertTrue["loudness column is largest at the smallest r",
  First[Ordering[loud6, -1]] === iPeri6];
AssertNear["loudness column is 0 at the largest r", Min[loud6], 0.0, 1*^-12];
AssertNear["loudness column is Log[F/Fmin] with F = 1/r^2",
  Max[loud6], Log[(1.0 / Min[m4["r"]]^2) / (1.0 / Max[m4["r"]]^2)], 1*^-9];

SeedRandom[42];
stereo6 = ScatterStereoBuffer[m4, <|"sonification" -> <|"sample_rate" -> 44100|>|>];
sr6 = 44100;
win6 = Round[0.25 * sr6];
(* level of each quarter second, both channels together, in dB *)
power6 = Total[stereo6^2, {2}];
levels6 = 10.0 * Log10[(Mean /@ Partition[power6, win6]) + 1.*^-30];
(* the quarter second around closest approach: its trajectory time
   stretched over the audio, as the stem-core layers do *)
sPeri6 = Round[Rescale[m4["t"][[iPeri6]], MinMax[m4["t"]], {1, Length[power6]}]];
periLevel6 = 10.0 * Log10[Mean[power6[[Max[1, sPeri6 - Floor[win6/2]] ;; Min[Length[power6], sPeri6 + Floor[win6/2]]]]]];
Print["  level at closest approach: ", FmtN[periLevel6, {6, 1}], " dB re full scale; first quarter second: ",
      FmtN[First[levels6], {6, 1}], " dB; last: ", FmtN[Last[levels6], {6, 1}], " dB"];
AssertTrue["sonified section is 20 s of stereo", Dimensions[stereo6] === {20 * sr6, 2}];
AssertTrue["closest approach is within 0.5 dB of the loudest quarter second",
  periLevel6 > Max[levels6] - 0.5];
AssertTrue["closest approach is 15 to 24 dB above the first quarter second",
  15.0 < periLevel6 - First[levels6] < 24.0];
AssertTrue["closest approach is 15 to 24 dB above the last quarter second",
  15.0 < periLevel6 - Last[levels6] < 24.0];
AssertTrue["the level rises through the approach (every 2 s up to closest approach)",
  With[{l = levels6[[1 ;; Floor[sPeri6 / win6] ;; 8]]}, AllTrue[Differences[l], # > 0 &]]];
AssertTrue["intro text names the force and no longer the accent tone",
  StringContainsQ[ScatterIntroText[m4], "loudness follows the repelling force"] &&
  !StringContainsQ[ScatterIntroText[m4], "accent tone"]];

Print[""];
Print["================="];
Print["Passed: ", passed];
Print["Failed: ", failed];
If[failed > 0, Exit[1], Exit[0]];
