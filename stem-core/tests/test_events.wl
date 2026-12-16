(* Exit 1 if this file stops before its Results line (syntax error, abort,
   uncaught Throw): stem-core/tests/harness.wl. *)
Get[FileNameJoin[{DirectoryName[$InputFileName], "harness.wl"}]];
STEMTestGuard[];

(* ========================================================
   stem-core/tests/test_events.wl -- EventLayer event detection:
   "approach" (local minima of the distance), "apex" (local maxima of
   |y|, and why an all-negative column finds none), placement of the
   marker audio (the trajectory's time span stretched over the audio,
   as SpatialLayer does), and the density cap
   (sonification.events.max_events, min_spacing_seconds).

   Run: wolframscript -file stem-core/tests/test_events.wl
   Exits 0 if every test passes, 1 otherwise.
   ======================================================== *)

$stemCoreRoot = FileNameJoin[{DirectoryName[$InputFileName], ".."}];
Get[FileNameJoin[{$stemCoreRoot, "init.wl"}]];

$passed = 0; $failed = 0;
check[name_String, cond_] :=
  If[TrueQ[cond],
    $passed++; Print["  PASS  ", name],
    $failed++; Print["  FAIL  ", name]];

sr = 8000;
cfgFor[dur_, extra_: <||>] := <|"sonification" -> Join[<|"sample_rate" -> sr, "duration" -> dur|>, extra]|>;
(* trajectory rows {t, x, y, z, speed} on t = 0, 0.1, ..., 10 *)
ts = N[Range[0, 10, 0.1]];
traj[xf_, yf_, zf_] := Transpose[{ts, xf /@ ts, yf /@ ts, zf /@ ts, ConstantArray[1., Length[ts]]}];
evs[tr_, types_, extra_: <||>] := EventLayer[tr, cfgFor[10., extra], types]["events"];

Print["-- approach --"];
(* distance falling all the way to the end: one event, at the end *)
e = evs[traj[0. &, (11. - #) &, 0. &], {"approach"}];
check["a distance that falls until the end gives one approach, at the last point, intensity 1",
  Length[e] == 1 && Abs[e[[1, 1]] - 10.] < 10^-9 && e[[1, 2]] === "approach" && Abs[e[[1, 3]] - 1.] < 10^-9];
(* rising from the start: the start is the closest point *)
e = evs[traj[0. &, (1. + #) &, 0. &], {"approach"}];
check["a distance that rises from the start gives one approach, at t = 0", Length[e] == 1 && Abs[e[[1, 1]]] < 10^-9];
(* one interior minimum in 3D *)
e = evs[traj[(# - 4.) &, 1. &, 0.5 &], {"approach"}];
check["a 3D pass by the origin gives one approach at the closest point (t = 4)",
  Length[e] == 1 && Abs[e[[1, 1]] - 4.] < 10^-9];
(* two minima, one in the far half of the range: only the near one counts *)
e = evs[traj[0. &, (3. + 2. Cos[2. Pi # / 10.] + If[# < 5, 4., 0.]) &, 0. &], {"approach"}];
check["a minimum in the far half of the range is not an approach (only the near one, t = 5)",
  Length[e] == 1 && Abs[e[[1, 1]] - 5.] < 10^-9];
(* approach_axis picks one column *)
e = evs[traj[(# - 2.) &, (8. - #) &, 0. &], {"approach"}, <|"events" -> <|"approach_axis" -> "y"|>|>];
check["approach_axis \"y\" measures |y| only (minimum at t = 8, not the 3D distance's)",
  Length[e] == 1 && Abs[e[[1, 1]] - 8.] < 10^-9];
check["no approach events unless asked for", evs[traj[0. &, (11. - #) &, 0. &], {"apex"}] === {} ||
  FreeQ[evs[traj[0. &, (11. - #) &, 0. &], {"apex"}], "approach"]];

Print[""];
Print["-- apex --"];
(* scattering's case: Log[1/r] with r >= 2.41 is negative everywhere, so
   |y| is smallest at periapsis and no apex is found; Log[rMax/r] peaks there *)
rOf[t_] := Sqrt[2.41^2 + (3. (t - 5.))^2];
e = evs[traj[0. &, Log[1. / rOf[#]] &, 0. &], {"apex"}];
check["an all-negative Log[1/r] column gives no apex (scattering before 2026-12-15)", e === {}];
rMax = Max[rOf /@ ts];
e = evs[traj[0. &, Log[rMax / rOf[#]] &, 0. &], {"apex"}];
check["the shifted Log[rMax/r] column gives one apex, at periapsis (t = 5), intensity 1",
  Length[e] == 1 && Abs[e[[1, 1]] - 5.] < 10^-9 && Abs[e[[1, 3]] - 1.] < 10^-9];

Print[""];
Print["-- marker audio: the span stretched over the audio --"];
eventSample = StemCore`Sonification`Private`EventSample;
eventCap    = StemCore`Sonification`Private`EventCap;
burst = Round[0.04 sr];
el = EventLayer[traj[(# - 4.) &, 1. &, 0.5 &], cfgFor[10.], {"approach"}];
a = el["audio"]; nz = Flatten[Position[a, x_ /; x != 0.]];
check["the audio is sonification.duration long", Length[a] == 10 sr];
check["an approach at t = 4 of span 0..10 starts at sample 1 + 0.4 (n - 1), the inverse of SpatialLayer's times",
  First[nz] == Round[1 + 0.4 (10 sr - 1)] && Last[nz] - First[nz] + 1 <= burst];
check["the marker peaks at 0.5 x intensity", Abs[Max[Abs[a]] - 0.5] < 10^-9];
(* a long span on a short audio: henon's case, 0..2000 over 10 s *)
tsLong = N[Range[0, 2000, 2]];
trLong = Transpose[{tsLong, ConstantArray[0., Length[tsLong]], (1000. - Abs[# - 1000.]) & /@ tsLong + 0. tsLong,
  ConstantArray[0., Length[tsLong]], ConstantArray[1., Length[tsLong]]}];
el = EventLayer[Transpose[{tsLong, 0. tsLong, (Abs[# - 1000.] + 1.) & /@ tsLong, 0. tsLong, 1. + 0. tsLong}],
  cfgFor[10.], {"approach"}];
nz = Flatten[Position[el["audio"], x_ /; x != 0.]];
check["span 0..2000 over 10 s audio: the approach at t = 1000 sounds at 5 s, not after the end",
  Length[el["events"]] == 1 && Abs[First[nz] / sr - 5.] < 0.001];
check["a span that starts at t = 5 maps t = 5 to sample 1 and t = 15 to the last sample",
  eventSample[5., {5., 15.}, 80000] == 1 && eventSample[15., {5., 15.}, 80000] == 80000 &&
  eventSample[10., {5., 15.}, 80000] == Round[1 + 0.5 79999]];
check["times outside the span are clipped to the audio", eventSample[-3., {0., 10.}, 100] == 1 && eventSample[99., {0., 10.}, 100] == 100];
(* an event at the very end of the span (asteroids' closest approach) *)
el = EventLayer[traj[0. &, (11. - #) &, 0. &], cfgFor[10.], {"approach"}];
nz = Flatten[Position[el["audio"], x_ /; x != 0.]];
check["an event at the end of the span ends on the last sample and is heard whole (40 ms, not one sample)",
  Last[nz] == 10 sr && Last[nz] - First[nz] + 1 >= burst - 2];

Print[""];
Print["-- density cap: sonification.events.max_events, min_spacing_seconds --"];
(* eventCap[events, maxEvents, minSpacing, sec, spanSec]; here event times are audio seconds *)
cap[evs_, m_, sp_: 0.25, span_: 30.] := eventCap[evs, m, sp, Identity, span];
evList = Table[{N[k], "apex", N[k / 30]}, {k, 30}];   (* intensity rises with time *)
check["no cap needed: 20 events with a cap of 24 are all kept", Length[cap[Take[evList, 20], 24]] == 20];
check["cap 0 (and a non-integer cap) keeps every event, spacing ignored",
  Length[cap[evList, 0, 5.]] == 30 && Length[cap[evList, "none", 5.]] == 30];
check["30 events rising in strength, cap 6 over 30 s: one per 5 s window (t = 4, 9, ..., 24, and 30 at the end), not the last 6",
  cap[evList, 6][[All, 1]] == {4., 9., 14., 19., 24., 30.}];
ties = Table[{k + 0.5, "crossing", 0.6}, {k, 0, 20}];
check["21 tied crossings, cap 7 over 21 s: the one nearest each window's centre (t = 1.5, 4.5, ..., 19.5)",
  cap[ties, 7, 0.25, 21.][[All, 1]] == N[Range[1.5, 19.5, 3]]];
mixed = Join[Table[{N[k], "crossing", 0.6}, {k, 1, 20}], {{2.5, "apex", 0.9}, {12.5, "apex", 0.95}}];
check["within a window the strongest wins: cap 4 over 21 s keeps both apexes and the crossings at 8 and 18",
  cap[mixed, 4, 0.25, 21.] == {{2.5, "apex", 0.9}, {8., "crossing", 0.6}, {12.5, "apex", 0.95}, {18., "crossing", 0.6}}];
close = {{4.9, "apex", 1.}, {5.1, "apex", 1.}, {5.8, "apex", 0.5}};
check["min_spacing: 5.1 s is 0.2 s after the mark at 4.9 s, so the next window takes 5.8 s",
  cap[close, 2, 0.25, 10.][[All, 1]] == {4.9, 5.8} && cap[close, 2, 0., 10.][[All, 1]] == {4.9, 5.1}];
late = Table[{5. + 0.1 k + 0.001 Sin[k], "apex", 0.5 + 0.01 Mod[7 k, 11]}, {k, 0, 49}];   (* only in 5..10 s *)
kl = cap[late, 4, 0.25, 10.];
check["empty windows pass their marks on: events only in 5..10 s, cap 4: 4 marks, at least 0.25 s apart",
  Length[kl] == 4 && Min[Differences[kl[[All, 1]]]] >= 0.25 && Min[kl[[All, 1]]] < 7.5 <= Max[kl[[All, 1]]]];
few = Table[{5. + 0.1 k, "apex", 0.5}, {k, 0, 4}];   (* 5.0 .. 5.4 s *)
check["fewer marks than the cap only when nothing else fits the spacing: 5.0..5.4 s, cap 4 -> 5.0 and 5.4",
  cap[few, 4, 0.25, 10.][[All, 1]] == {5., 5.4}];
(* 40 peaks of y, every one above half the maximum: 40 apexes detected *)
tsDense = N[Range[0, 10, 0.005]];
trDense = Transpose[{tsDense, 0. tsDense, (1.5 + Sin[2. Pi 4. #] + 0.01 #) & /@ tsDense, 0. tsDense, 1. + 0. tsDense}];
elDense = EventLayer[trDense, cfgFor[10.], {"apex"}];
check["no cap by default: 40 apexes detected, 40 marked", Length[elDense["detected"]] == 40 && Length[elDense["events"]] == 40];
elDense = EventLayer[trDense, cfgFor[10., <|"events" -> <|"max_events" -> 24, "min_spacing_seconds" -> 1.|>|>], {"apex"}];
check["max_events 24 with min_spacing_seconds 1: at most 10 marks over 10 s, at least 1 s apart",
  0 < Length[elDense["events"]] <= 10 && Min[Differences[elDense["events"][[All, 1]]]] >= 0.999];
{res, printed} = Reap[Block[{Print = Sow[StringJoin[ToString /@ {##}]] &},
  EventLayer[traj[0. &, (3. + Cos[2. Pi # / 2.]) &, 0. &], cfgFor[10., <|"events" -> <|"max_events" -> 2|>|>], {"approach"}]]];
check["with max_events 2: five minima detected, two marked, \"detected\" lists all five",
  Length[res["detected"]] == 5 && Length[res["events"]] == 2];
check["the console line reads \"Events: 5 detected, 2 marked.\"",
  MemberQ[Flatten[printed], "  Events: 5 detected, 2 marked."]];
check["no console line when no event types are asked for",
  Flatten[Reap[Block[{Print = Sow[StringJoin[ToString /@ {##}]] &}, EventLayer[trLong, cfgFor[10.], {}]]][[2]]] === {}];

Print[""];
Print["Results: ", $passed, " passed, ", $failed, " failed."];
Exit[If[$failed > 0, 1, 0]];
