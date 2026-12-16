(* Exit 1 if this file stops before its Results line (syntax error, abort,
   uncaught Throw): stem-core/tests/harness.wl. *)
Get[FileNameJoin[{DirectoryName[$InputFileName], "harness.wl"}]];
STEMTestGuard[];

(* ========================================================
   stem-core/tests/test_events.wl -- EventLayer event detection:
   "approach" (local minima of the distance), "apex" (local maxima of
   |y|, and why an all-negative column finds none), and placement of
   the marker audio.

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
Print["-- marker audio --"];
el = EventLayer[traj[0. &, (11. - #) &, 0. &], cfgFor[10.], {"approach"}];
a = el["audio"];
check["the audio is sonification.duration long", Length[a] == 10 sr];
(* the approach at t = 10 starts on the last sample: only its first sample fits *)
check["an event on the last sample writes only what fits", Count[a, x_ /; x != 0.] <= 1];
el = EventLayer[traj[(# - 4.) &, 1. &, 0.5 &], cfgFor[10.], {"approach"}];
a = el["audio"]; nz = Flatten[Position[a, x_ /; x != 0.]];
check["the approach marker at t = 4 occupies 40 ms from 4 s", First[nz] == Round[4. sr] && Last[nz] - First[nz] + 1 <= Round[0.04 sr]];
check["the marker peaks at 0.5 x intensity", Abs[Max[Abs[a]] - 0.5] < 10^-9];
(* an event after the end of the audio is skipped, not piled up *)
el = EventLayer[traj[(# - 8.) &, 1. &, 0.5 &], cfgFor[5.], {"approach"}];
check["an approach after the end of the audio is listed but writes no audio",
  Length[el["events"]] == 1 && Max[Abs[el["audio"]]] == 0.];

Print[""];
Print["Results: ", $passed, " passed, ", $failed, " failed."];
Exit[If[$failed > 0, 1, 0]];
