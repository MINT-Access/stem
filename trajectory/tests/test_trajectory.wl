#!/usr/bin/env wolframscript

(* Exit 1 if this file stops before its Results line (syntax error, abort,
   uncaught Throw): stem-core/tests/harness.wl. *)
Get[FileNameJoin[{DirectoryName[$InputFileName], "..", "..", "stem-core", "tests", "harness.wl"}]];
STEMTestGuard[];

(* trajectory/tests/test_trajectory.wl -- unit tests: the number and file
   parsers (CSV; Abaqus .rpt with one and three blocks, the same and
   different time columns), column selection, resampling, the four
   analyses on the test signal and on a second damped oscillation, the
   checks with and without references, the two mappings at a reduced
   sample rate, the cursor timing, and the choice of narration language
   and the sentences in English and German. Exit 1 on any failure. *)

$CharacterEncoding = "UTF8";
$projectRoot  = FileNameJoin[{DirectoryName[$InputFileName], ".."}];
$stemCoreRoot = FileNameJoin[{$projectRoot, "..", "stem-core"}];
Get[FileNameJoin[{$stemCoreRoot, "init.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "model.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "sonify.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "animate.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "output.wl"}]];
Get[FileNameJoin[{$projectRoot, "src", "speech.wl"}]];

passed = 0; failed = 0;
AssertTrue[label_String, condition_] :=
  If[TrueQ[condition],
    Print["  PASS  ", label]; passed++,
    Print["  FAIL  ", label]; failed++
  ];

$tmp = FileNameJoin[{$TemporaryDirectory, "stem_trajectory_test_" <> ToString[$ProcessID]}];
tmpFile[name_String] := FileNameJoin[{$tmp, name}];
writeText[name_String, text_String] :=
  (EnsureDir[tmpFile[name]]; Export[tmpFile[name], text, "Text", CharacterEncoding -> "UTF8"]; tmpFile[name]);

Print["=== trajectory unit tests ==="];
Print[""];

(* -- Numbers ---------------------------------------------------------- *)
Print["-- TrajectoryNumber and AbaqusNumber --"];
AssertTrue["plain, signed and leading-point numbers parse",
  TrajectoryNumber /@ {"1.5", "-2", "+0.25", ".5", "3."} == {1.5, -2., 0.25, 0.5, 3.}];
AssertTrue["Abaqus notation parses: 100.E-03, -12.3456E-03, 1.E+03, 0.",
  TrajectoryNumber /@ {"100.E-03", "-12.3456E-03", "1.E+03", "0."} == {0.1, -0.0123456, 1000., 0.}];
AssertTrue["Fortran D exponents parse: 1.2D+01", TrajectoryNumber["1.2D+01"] == 12.];
AssertTrue["a decimal comma parses only when asked for",
  TrajectoryNumber["1,5", True] == 1.5 && MissingQ[TrajectoryNumber["1,5"]]];
AssertTrue["words, empty strings and half numbers are not numbers",
  AllTrue[{"X", "", "1.5e", "U1", "--1", "1.2.3"}, MissingQ[TrajectoryNumber[#]] &]];
AssertTrue["AbaqusNumber writes engineering notation as Abaqus does",
  AbaqusNumber /@ {0, 0.1, -0.0123456, 1.5, 100, 12345.678, 1.*^-7} ===
    {"0.", "100.E-03", "-12.3456E-03", "1.5", "100.", "12.3457E+03", "100.E-09"}];
AssertTrue["a mantissa that rounds to 1000 moves to the next exponent", AbaqusNumber[999.9999996] === "1.E+03"];
AssertTrue["AbaqusNumber and TrajectoryNumber round-trip 200 random values to 12 digits",
  BlockRandom[SeedRandom[5]; With[{v = RandomReal[{-1, 1}, 200] 10.^RandomInteger[{-8, 6}, 200]},
    Max[Abs[(TrajectoryNumber[AbaqusNumber[#, 12]] & /@ v) - v] / Abs[v]] < 10^-11]]];
Print[""];

(* -- CSV -------------------------------------------------------------- *)
Print["-- ReadTrajectoryCSV --"];
Module[{a, b, c, d, e},
  a = ReadTrajectoryCSV[writeText["a.csv", "t,x,y\n0,1.5,-2\n0.1,1.25,-1.5\n0.3,1.0,-1.0\n"]];
  AssertTrue["a comma table with a header gives its names and rows",
    a["names"] === {"t", "x", "y"} && a["rows"] == {{0., 1.5, -2.}, {0.1, 1.25, -1.5}, {0.3, 1., -1.}} && a["dropped"] == 0];
  b = ReadTrajectoryCSV[writeText["b.csv", "Zeit;U1;U2\r\n0;1,5;-2\r\n0,1;1,25;-1,5\r\n"]];
  AssertTrue["a semicolon table with decimal commas and CRLF line ends is read",
    b["names"] === {"Zeit", "U1", "U2"} && b["rows"] == {{0., 1.5, -2.}, {0.1, 1.25, -1.5}}];
  c = ReadTrajectoryCSV[writeText["c.csv", "\"t\",\"x\"\n\"0.000000\",\"1.5000000000\"\n\"0.010000\",\"1.2500000000\"\n"]];
  AssertTrue["quoted fields (as stem-core ExportCSV writes them) are read",
    c["names"] === {"t", "x"} && c["rows"] == {{0., 1.5}, {0.01, 1.25}}];
  d = ReadTrajectoryCSV[writeText["d.csv", "t\tx\n0\t1\n\nbad\trow\n1\t2\n2\n3\t4\n"]];
  AssertTrue["a tab table drops the rows that are not one number per column and counts them",
    d["rows"] == {{0., 1.}, {1., 2.}, {3., 4.}} && d["dropped"] == 2];
  e = ReadTrajectoryCSV[writeText["e.csv", "t,x\n"]];
  AssertTrue["a table without data rows is a Failure, not an error", FailureQ[e]];
];
Print[""];

(* -- Abaqus reports --------------------------------------------------- *)
Print["-- ReadAbaqusRPT and MergeBlocksOnTime --"];
$rptOne = "\n              X               U1_N12            U2_N12      \n\n            0.                 0.                 0.         \n          100.E-03           12.3456E-03        -1.5         \n          200.E-03           24.6912E-03        -3.         \n          300.E-03           -1.E-03             4.5E+00     \n\n\n";
$rptThree = "\n              X               U:U1 PI: PART-1-1 N: 12  \n\n            0.                 0.         \n          100.E-03            1.         \n          200.E-03            2.         \n\n\n              X               U:U2 PI: PART-1-1 N: 12  \n\n            0.                10.         \n          100.E-03           11.         \n          200.E-03           12.         \n\n\n              X               U:U3 PI: PART-1-1 N: 12  \n\n            0.               -10.         \n          100.E-03          -11.         \n          200.E-03          -12.         \n\n\n";
Module[{one, three, merged, diff, m2, tab, back, f1, f2},
  one = ReadAbaqusRPT[writeText["one.rpt", $rptOne]];
  AssertTrue["a one-block report gives one block with the header's names",
    Length[one] == 1 && one[[1]]["names"] === {"X", "U1_N12", "U2_N12"}];
  AssertTrue["its rows are the numbers written, in Abaqus notation",
    one[[1]]["rows"] == {{0., 0., 0.}, {0.1, 0.0123456, -1.5}, {0.2, 0.0246912, -3.}, {0.3, -0.001, 4.5}}];
  three = ReadAbaqusRPT[writeText["three.rpt", $rptThree]];
  AssertTrue["a three-block report gives three blocks of two columns",
    Length[three] == 3 && (Dimensions[#["rows"]] & /@ three) === {{3, 2}, {3, 2}, {3, 2}}];
  AssertTrue["curve names that hold single blanks are kept whole",
    three[[2]]["names"] === {"X", "U:U2 PI: PART-1-1 N: 12"}];
  merged = MergeBlocksOnTime[three];
  AssertTrue["blocks with the same X column are joined into one table",
    merged["merge"] === "same" && merged["blocks"] == 3 &&
    merged["rows"] == {{0., 0., 10., -10.}, {0.1, 1., 11., -11.}, {0.2, 2., 12., -12.}}];
  AssertTrue["the merged table is named X and the three curve names", Length[merged["names"]] == 4 && First[merged["names"]] === "X"];
  AssertTrue["ReadTrajectoryFile takes the .rpt path and merges",
    ReadTrajectoryFile[tmpFile["three.rpt"]]["rows"] == merged["rows"]];
  (* different time columns: f1 = 2 t on 0, 0.1, .. 1; f2 = 1 - t on 0.05, 0.25, .. 1.25 *)
  f1 = Table[{t, 2. t}, {t, 0., 1., 0.1}]; f2 = Table[{t, 1. - t}, {t, 0.05, 1.25, 0.2}];
  diff = MergeBlocksOnTime[{<|"names" -> {"X", "a"}, "rows" -> f1|>, <|"names" -> {"X", "a"}, "rows" -> f2|>}];
  AssertTrue["blocks with different X columns are merged on the union of their times in the common range",
    diff["merge"] === "union" && diff["range"] == {0.05, 1.} &&
    diff["rows"][[All, 1]] == Union[Select[f1[[All, 1]], 0.05 <= # <= 1. &], Select[f2[[All, 1]], # <= 1. &]]];
  AssertTrue["each curve keeps its own values at its own times and is interpolated at the others (linear data: exact)",
    Max[Abs[diff["rows"][[All, 2]] - 2 diff["rows"][[All, 1]]]] < 10^-12 &&
    Max[Abs[diff["rows"][[All, 3]] - (1 - diff["rows"][[All, 1]])]] < 10^-12];
  AssertTrue["a repeated curve name gets a suffix", diff["names"] === {"X", "a", "a_2"}];
  AssertTrue["blocks that share no time range are a Failure",
    FailureQ[MergeBlocksOnTime[{<|"names" -> {"X", "a"}, "rows" -> {{0., 1.}, {1., 2.}}|>,
                                <|"names" -> {"X", "b"}, "rows" -> {{2., 1.}, {3., 2.}}|>}]]];
  AssertTrue["a report without number rows is a Failure", FailureQ[ReadAbaqusRPT[writeText["none.rpt", "\n  no data here\n"]]]];
  (* the test signal through a three-block report at Abaqus's own 6 digits *)
  tab = SyntheticTable[];
  WriteAbaqusRPT[Table[<|"names" -> {"X", tab["names"][[j]]}, "rows" -> tab["rows"][[All, {1, j}]]|>, {j, 2, 4}],
    tmpFile["syn6.rpt"], 6];
  back = ReadTrajectoryFile[tmpFile["syn6.rpt"]];
  AssertTrue["the test signal written as a three-block report with 6 digits reads back to 3301 rows within 6 digits",
    Dimensions[back["rows"]] === {3301, 4} && Max[Abs[back["rows"] - tab["rows"]]] < 10^-5];
  m2 = RPTRoundTripCheck[tab, tmpFile["rt.rpt"]];
  AssertTrue["check 6: the same table through a 12-digit three-block report is the same table to 1e-9",
    m2["pass"] && m2["maxError"] <= 10^-9 && m2["blocks"] == 3 && !FileExistsQ[tmpFile["rt.rpt"]]];
  AssertTrue["check 6 also runs for a table with one direction (the direction is repeated)",
    RPTRoundTripCheck[<|"names" -> {"t", "x"}, "rows" -> tab["rows"][[All, {1, 2}]]|>, tmpFile["rt1.rpt"]]["pass"]];
];
Print[""];

(* -- The CSV of the test signal --------------------------------------- *)
Print["-- WriteTrajectoryCSV --"];
Module[{tab = SyntheticTable[], rd, text},
  WriteTrajectoryCSV[tab, tmpFile["syn.csv"]];
  text = Import[tmpFile["syn.csv"], "Text", CharacterEncoding -> "UTF8"];
  rd = ReadTrajectoryCSV[tmpFile["syn.csv"]];
  AssertTrue["the CSV starts with the header t,x,y,z and holds no quotes or exponents",
    StringStartsQ[text, "t,x,y,z\n0.000000,0.0000000000,"] && StringFreeQ[text, "\"" | "e" | "E" | "*^"]];
  AssertTrue["it reads back to 3301 rows within the 10 decimals written",
    Dimensions[rd["rows"]] === {3301, 4} && Max[Abs[rd["rows"] - tab["rows"]]] <= 5.1*^-11];
  AssertTrue["trajectory/data/synthetic.csv, if a run has written it, is this file",
    !FileExistsQ[FileNameJoin[{$projectRoot, "data", "synthetic.csv"}]] ||
    Import[FileNameJoin[{$projectRoot, "data", "synthetic.csv"}], "Text", CharacterEncoding -> "UTF8"] === text];
];
Print[""];

(* -- Columns and times ------------------------------------------------ *)
Print["-- SelectTrajectoryColumns, CleanTrajectoryTimes, TrajectoryStepReport --"];
Module[{tab = <|"names" -> {"Time", "U1", "U2", "U3"}, "rows" -> {{0., 1., 2., 3.}, {1., 4., 5., 6.}}|>, s, cl, st},
  s = SelectTrajectoryColumns[tab, {"Time", "U3", "U1"}];
  AssertTrue["columns are taken by name in the order asked for",
    s["names"] === {"Time", "U3", "U1"} && s["rows"] == {{0., 3., 1.}, {1., 6., 4.}}];
  AssertTrue["a name matches without regard to case when there is no exact match",
    SelectTrajectoryColumns[tab, {"time", "u2"}]["names"] === {"Time", "U2"}];
  AssertTrue["a whole number is a column position",
    SelectTrajectoryColumns[tab, {1, 4}]["rows"] == {{0., 3.}, {1., 6.}}];
  AssertTrue["a missing column is a Failure that names it and the file's columns",
    With[{f = SelectTrajectoryColumns[tab, {"Time", "z"}]},
      FailureQ[f] && StringContainsQ[f["MessageTemplate"], "column z"] && StringContainsQ[f["MessageTemplate"], "Time, U1, U2, U3"]]];
  AssertTrue["one column, or five, is a Failure",
    FailureQ[SelectTrajectoryColumns[tab, {"Time"}]] && FailureQ[SelectTrajectoryColumns[tab, {1, 2, 3, 4, 1}]]];
  cl = CleanTrajectoryTimes[{{1., 10.}, {0., 5.}, {1., 11.}, {2., 12.}}];
  AssertTrue["rows are sorted by time and the last of a repeated time is kept",
    cl["rows"] == {{0., 5.}, {1., 11.}, {2., 12.}} && cl["removed"] == 1];
  st = TrajectoryStepReport[{0., 0.1, 0.2, 0.4}];
  AssertTrue["a non-uniform time column is reported with its smallest, largest and median step",
    !st["uniform"] && Abs[st["min"] - 0.1] < 10^-12 && Abs[st["max"] - 0.2] < 10^-12 && st["n"] == 4 && st["range"] == {0., 0.4}];
  AssertTrue["a uniform time column is reported as uniform", TrajectoryStepReport[N[Range[0, 100] / 100]]["uniform"]];
];
Print[""];

(* -- Resampling ------------------------------------------------------- *)
Print["-- Resampling --"];
Module[{t, rows, ints, n = 4000, grid, series, rc, bad},
  t = BlockRandom[SeedRandom[3]; Accumulate[RandomReal[{0.002, 0.03}, 300]]];   (* non-uniform steps *)
  rows = Transpose[{t, Sin[3 t], Cos[2 t] Exp[-0.2 t]}];
  ints = TrajectoryInterpolants[rows];
  grid = AudioGridTimes[{First[t], Last[t]}, n];
  series = #[grid] & /@ ints;
  AssertTrue["the audio grid has n samples from the first time to the last, as SpatialLayer places them",
    Length[grid] == n && First[grid] == First[t] && Last[grid] == Last[t] &&
    Max[Abs[Differences[grid] - (Last[t] - First[t]) / (n - 1)]] < 10^-12];
  rc = ResampleCheck[rows, ints, series];
  AssertTrue["check 5 passes: the interpolants reproduce the non-uniform samples at their own times to 1e-9",
    rc["pass"] && rc["maxError"] <= 10^-9 && rc["samples"] == 300];
  AssertTrue["the first and last samples fall on audio samples and agree there", rc["onGrid"] >= 2 && rc["gridError"] <= 10^-9];
  AssertTrue["between the samples the cubic interpolation follows Sin[3 t] to 1e-4",
    Max[Abs[series[[1]] - Sin[3 grid]]] < 10^-4];
  bad = ResampleCheck[rows, ints, 1.001 series];
  AssertTrue["check 5 fails when the resampled series is off by a tenth of a percent", !bad["pass"]];
  AssertTrue["order 1 is linear interpolation: the midpoint of two samples is their mean",
    Abs[TrajectoryInterpolant[{0., 1., 2.}, {0., 2., 0.}, 1][0.5] - 1.] < 10^-12];
  AssertTrue["two samples are interpolated linearly whatever the order asked for",
    Abs[TrajectoryInterpolant[{0., 1.}, {0., 2.}, 3][0.25] - 0.5] < 10^-12];
];
Print[""];

(* -- The test signal -------------------------------------------------- *)
Print["-- Synthetic signal --"];
$tab  = SyntheticTable[];
$rows = $tab["rows"];
$refs = SyntheticReferences[];
Module[{p = $syntheticParameters, sol, ts},
  AssertTrue["the table has 3301 rows from 0 to 33 s in steps of 0.01 s, named t, x, y, z",
    Dimensions[$rows] === {3301, 4} && $rows[[1, 1]] == 0. && $rows[[-1, 1]] == 33. && $tab["names"] === {"t", "x", "y", "z"}];
  AssertTrue["every direction is at rest until its excitation starts (8, 8.875 and 9.75 s)",
    Max[Abs[Select[$rows, #[[1]] <= 8. &][[All, 2 ;;]]]] == 0. &&
    Max[Abs[Select[$rows, #[[1]] <= 8.875 &][[All, 3]]]] == 0. && Max[Abs[Select[$rows, #[[1]] <= 9.75 &][[All, 4]]]] == 0.];
  ts = Range[0., 25., 0.05];
  sol = NDSolveValue[{x''[t] + 2 p["zeta"] (2 Pi / p["period"]) x'[t] + (2 Pi / p["period"])^2 x[t] ==
      (2 Pi / p["period"])^2 p["drive"] If[t <= 5., Sin[2 Pi t / p["period"]], 0.], x[0] == 0, x'[0] == 0}, x, {t, 0, 25},
    PrecisionGoal -> 11, AccuracyGoal -> 11, MaxStepSize -> 0.01];
  AssertTrue["the closed form solves the oscillator equation (against NDSolve, 1e-8)",
    Max[Abs[SyntheticUnitResponse[p, ts] - sol[ts]]] < 10^-8];
  AssertTrue["direction 2 is 1.2 times direction 1 a quarter period later, direction 3 is 0.6 times it half a period later",
    Max[Abs[SyntheticDirection[p, 2, ts + 0.875] - 1.2 SyntheticDirection[p, 1, ts]]] < 10^-12 &&
    Max[Abs[SyntheticDirection[p, 3, ts + 1.75] - 0.6 SyntheticDirection[p, 1, ts]]] < 10^-12];
  AssertTrue["the reference peaks are 1.5696, 1.8835 and 0.9417 (of order 1.5 to 1.9 for directions 1 and 2)",
    Max[Abs[$refs["peaks"][[All, "value"]] - {1.569551, 1.883461, 0.941731}]] < 10^-6];
  AssertTrue["the reference peak times are 0.875 s apart, the first at 13.2253 s",
    Abs[$refs["peaks"][[1]]["time"] - 13.22534] < 10^-4 &&
    Max[Abs[Differences[$refs["peaks"][[All, "time"]]] - 0.875]] < 10^-6];
  AssertTrue["the references hold period 3.5, zeta 0.05, lags 0, 0.875, 1.75 and free decay from 14.75 s",
    $refs["period"] == 3.5 && $refs["zeta"] == 0.05 && $refs["lags"] == {0., 0.875, 1.75} && $refs["freeFrom"] == 14.75];
];
Print[""];

(* -- The four analyses ------------------------------------------------ *)
Print["-- Analyses on the test signal --"];
$ints = TrajectoryInterpolants[$rows];
$an   = TrajectoryAnalysis[$rows, $ints, $refs["freeFrom"]];
$ch   = TrajectoryChecks[$an, $refs, 0.01];
AssertTrue["check 1: each direction's peak is the closed form's to 1e-3 and within one time step",
  $ch[1]["pass"] && Max[#["relError"] & /@ $ch[1]["entries"]] < 10^-3 && Max[#["timeError"] & /@ $ch[1]["entries"]] < 0.01];
AssertTrue["the parabola through the peak sample improves on the sample itself",
  AllTrue[Range[3], Abs[$an["peaks"][[#]]["value"] - $refs["peaks"][[#]]["value"]] <=
                    Abs[$an["peaks"][[#]]["sampleValue"] - $refs["peaks"][[#]]["value"]] &]];
AssertTrue["check 2: each direction's period from zero crossings is 3.5 s within 2 percent",
  $ch[2]["pass"] && Max[#["relError"] & /@ $ch[2]["entries"]] < 0.02];
AssertTrue["the measured period is the damped period 3.50438 s to 1e-5",
  Max[Abs[(#["period"] & /@ $an["periods"]) - $refs["dampedPeriod"]]] < 10^-5];
AssertTrue["check 3: each direction's damping ratio from the decrement is 0.05 within 10 percent",
  $ch[3]["pass"] && Max[#["relError"] & /@ $ch[3]["entries"]] < 0.10];
AssertTrue["the decrement gives each swing as 0.7301 of the one a period before",
  Max[Abs[(#["ratio"] & /@ $an["damping"]) - Exp[-2 Pi 0.05 / Sqrt[1 - 0.05^2]]]] < 10^-5];
AssertTrue["check 4: the lags are a quarter and half a period within 5 percent",
  $ch[4]["pass"] && Abs[$an["lags"][[1]]["lag"] - 0.875] < 0.05 * 0.875 && Abs[$an["lags"][[2]]["lag"] - 1.75] < 0.05 * 1.75];
AssertTrue["the direction with the largest displacement is direction 2, and its period is the dominant one",
  $an["lead"] == 2 && $an["dominantPeriod"] == $an["periods"][[2]]["period"]];
Module[{wrong, none},
  wrong = TrajectoryChecks[$an, Join[$refs, <|"period" -> 3.0, "zeta" -> 0.08, "lags" -> {0., 1.0, 1.75}|>], 0.01];
  AssertTrue["wrong references fail checks 2, 3 and 4 and leave check 1 passing",
    wrong[1]["pass"] && !wrong[2]["pass"] && !wrong[3]["pass"] && !wrong[4]["pass"]];
  none = TrajectoryChecks[$an, None, 0.01];
  AssertTrue["without references checks 1 to 4 carry the values and no verdict",
    AllTrue[Range[4], MissingQ[none[#]["pass"]] &] && none[2]["entries"][[1]]["period"] == $an["periods"][[1]]["period"] &&
    !KeyExistsQ[none[1]["entries"][[1]], "reference"]];
  AssertTrue["an [INFO] check is not counted as failed",
    Block[{Print}, PrintTrajectoryChecks[Join[none, <|5 -> <|"pass" -> True, "samples" -> 1, "maxError" -> 0., "onGrid" -> 0, "gridError" -> 0.|>,
      6 -> <|"pass" -> True, "blocks" -> 3, "digits" -> 12, "names" -> {"X"}, "rowsRead" -> 1, "maxError" -> 0.|>|>],
      {"t", "x", "y", "z"}, "m", "s", 14.75, False]] === {}];
  AssertTrue["a failed check is returned by its number",
    Block[{Print}, PrintTrajectoryChecks[Join[wrong, <|5 -> <|"pass" -> True, "samples" -> 1, "maxError" -> 0., "onGrid" -> 0, "gridError" -> 0.|>,
      6 -> <|"pass" -> False, "blocks" -> 2, "digits" -> 12, "names" -> {"X"}, "rowsRead" -> 1, "maxError" -> 1.|>|>],
      {"t", "x", "y", "z"}, "m", "s", 14.75, True]] === {2, 3, 4, 6}];
];
Print[""];

Print["-- Analyses on a second oscillation (period 2 s, damping ratio 0.02) --"];
Module[{t = N[Range[0, 4000] / 200], w = Pi, z = 0.02, wd, x, y, per, dmp, lag, fx, fy},
  wd = w Sqrt[1 - z^2];
  x = Exp[-z w t] Sin[wd t]; y = 0.5 Exp[-z w (t - 0.3)] Sin[wd (t - 0.3)] UnitStep[t - 0.3];
  per = PeriodFromZeroCrossings[t, x, 0.1];
  AssertTrue["the period from zero crossings is 2 Pi / wd to 1e-6", Abs[per["period"] - 2 Pi / wd] < 10^-6 && per["crossings"] >= 18];
  dmp = DampingFromDecrement[t, x, 0.];
  AssertTrue["the damping ratio from the decrement is 0.02 to 1e-6", Abs[dmp["zeta"] - 0.02] < 10^-6];
  AssertTrue["a growing oscillation has a negative damping ratio and a ratio above 1",
    With[{g = DampingFromDecrement[t, Exp[0.01 w t] Sin[w t], 0.]}, g["zeta"] < 0 && g["ratio"] > 1]];
  fx = TrajectoryInterpolant[t, x]; fy = TrajectoryInterpolant[t, y];
  lag = LagFromCrossCorrelation[fx, fy, {0., 20.}, 0.005, 2.0];
  AssertTrue["a copy delayed by 0.3 s has a cross-correlation lag of 0.3 s within 2 percent", Abs[lag["lag"] - 0.3] < 0.006 && !lag["atEdge"]];
  AssertTrue["with the two series exchanged the lag is -0.3 s",
    Abs[LagFromCrossCorrelation[fy, fx, {0., 20.}, 0.005, 2.0]["lag"] + 0.3] < 0.006];
  AssertTrue["fewer than three zero crossings give no period", MissingQ[PeriodFromZeroCrossings[t, x, 19.5]["period"]]];
  AssertTrue["fewer than three extremes give no damping ratio", MissingQ[DampingFromDecrement[t, x, 19.2]["zeta"]]];
  AssertTrue["zero crossings are found by linear interpolation: Sin[Pi t] crosses at 1, 2, 3",
    Max[Abs[ZeroCrossingTimes[N[Range[5, 345] / 100], Sin[Pi N[Range[5, 345] / 100]]] - {1., 2., 3.}]] < 10^-4];
  AssertTrue["TrajectoryPeak keeps the sign of a negative largest displacement",
    With[{pk = TrajectoryPeak[t, -x]}, pk["value"] < 0 && Abs[pk["time"] - ArcTan[wd / (z w)] / wd] < 10^-4]];
];
Print[""];

(* -- Mappings --------------------------------------------------------- *)
Print["-- Mappings (sample rate 8000 Hz, the test signal from 8 to 20 s) --"];
Module[{rows, ints, g, o, sv, sp, sp2, sp1, sr = 8000, cfg = <||>, g2},
  rows = Select[$rows, 8. <= #[[1]] <= 20. &];
  ints = TrajectoryInterpolants[rows];
  g = TrajectoryAudioGrid[rows, ints, 0.5, sr, "common"];
  o = <|"secondsPerSecond" -> 0.5, "sr" -> sr, "scale" -> "common", "equalLoudness" -> True,
        "centres" -> {220., 330., 440.}, "pans" -> {-0.8, 0., 0.8}, "referenceDB" -> -20.|>;
  AssertTrue["seconds_per_second 0.5 gives 6 s of sound for 12 s of data", g["duration"] == 6. && g["n"] == 48000];
  AssertTrue["the common scale is the largest displacement of all directions",
    g["scales"] == ConstantArray[Max[Abs[rows[[All, 2 ;;]]]], 3]];
  AssertTrue["scale each gives every direction its own largest displacement",
    TrajectoryAudioGrid[rows, ints, 0.5, sr, "each"]["scales"] == (Max[Abs[#]] & /@ Transpose[rows[[All, 2 ;;]]])];
  AssertTrue["a direction that never moves gets scale 1, not 0", TrajectoryScales[{{0., 0.}, {0., 0.}}, "each"] == {1., 1.}];
  AssertTrue["the pitch is the centre at rest, an octave up at +M and an octave down at -M",
    TrajectoryPitchHz[{0., 2., -2.}, 2., 330.] == {330., 660., 165.}];
  AssertTrue["the point's amplitude is 0.65 at rest, 1.0 at +M and 0.3 at -M",
    Max[Abs[TrajectoryPointAmplitude[{0., 2., -2.}, 2.] - {0.65, 1.0, 0.3}]] < 10^-12];
  AssertTrue["the equal-loudness correction is 0 dB at 330 Hz, positive below and negative above",
    Abs[TrajectoryLoudnessDB[330., True]] < 10^-12 && TrajectoryLoudnessDB[110., True] > 0 > TrajectoryLoudnessDB[880., True] &&
    TrajectoryLoudnessDB[{110., 880.}, False] == {0., 0.}];
  sv = SonifyVoices[rows, g, o, cfg];
  AssertTrue["voices: both channels have the audio length and are finite",
    Length[sv["leftBuf"]] == 48000 && Length[sv["rightBuf"]] == 48000 && VectorQ[sv["leftBuf"], NumericQ] && Max[Abs[sv["leftBuf"]]] > 0.1];
  (* between two samples the interpolated curve passes its largest sample
     by a few 1e-7, so the octave is met to 1e-5, not exactly *)
  AssertTrue["voices: the direction with the largest displacement spans a full octave on one side of its centre",
    Abs[Max[sv["pitchRanges"][[2]][[2]] / 330., 330. / sv["pitchRanges"][[2]][[1]]] - 2.] < 10^-5];
  AssertTrue["voices: every tone stays within one octave of its centre",
    And @@ MapThread[#2 / 2 (1 - 10^-5) <= #1[[1]] && #1[[2]] <= 2 #2 (1 + 10^-5) &, {sv["pitchRanges"], {220., 330., 440.}}]];
  AssertTrue["voices: the left voice is louder in the left channel, the right voice in the right",
    With[{l = SonifyVoices[rows[[All, {1, 2}]], TrajectoryAudioGrid[rows[[All, {1, 2}]], ints[[{1}]], 0.5, sr, "common"], o, cfg]},
      Total[l["leftBuf"]^2] > 5 Total[l["rightBuf"]^2]]];
  AssertTrue["voices: the sound fades in and out (first and last sample are 0)",
    sv["leftBuf"][[1]] == 0. && Abs[sv["leftBuf"][[-1]]] < 10^-3];
  sp = SonifyPoint[rows, g, o, cfg];
  AssertTrue["point: both channels have the audio length", Length[sp["leftBuf"]] == 48000 && Length[sp["rightBuf"]] == 48000];
  AssertTrue["point: three directions set stereo position, pitch and loudness, without brightness",
    !sp["brightness"] && sp["panRange"][[1]] < 0 < sp["panRange"][[2]] && Max[Abs[sp["panRange"]]] <= 1 &&
    165. - 10^-3 <= sp["pitchRange"][[1]] < 330. < sp["pitchRange"][[2]] <= 660. + 10^-3 &&
    0.3 - 10^-6 <= sp["amplitudeRange"][[1]] < 0.65 < sp["amplitudeRange"][[2]] <= 1. + 10^-6];
  AssertTrue["point: EventLayer marks extremes of every direction, each above half its largest displacement",
    Length[sp["events"]] == 3 && AllTrue[sp["events"], Length[#] >= 2 &] &&
    AllTrue[Flatten[sp["events"], 1], #[[2]] === "apex" && 8. <= #[[1]] <= 20. &]];
  AssertTrue["point: direction 1's clicks are at its extremes above half its largest displacement, to one time step",
    With[{ex = Select[LocalExtremes[rows[[All, 1]], rows[[All, 2]]], Abs[#[[2]]] > 0.5 Max[Abs[rows[[All, 2]]]] &][[All, 1]]},
      Length[ex] == Length[sp["events"][[1]]] && Max[Abs[ex - sp["events"][[1]][[All, 1]]]] <= 0.0101]];
  g2 = TrajectoryAudioGrid[rows[[All, {1, 2, 3}]], ints[[{1, 2}]], 0.5, sr, "common"];
  sp2 = SonifyPoint[rows[[All, {1, 2, 3}]], g2, o, cfg];
  AssertTrue["point with two directions: constant amplitude, direction 1 sets the brightness",
    sp2["brightness"] && sp2["amplitudeRange"] == {1., 1.} && Length[sp2["events"]] == 2];
  sp1 = SonifyPoint[rows[[All, {1, 2}]], TrajectoryAudioGrid[rows[[All, {1, 2}]], ints[[{1}]], 0.5, sr, "common"], o, cfg];
  AssertTrue["point with one direction: the pitch stays at 330 Hz", sp1["pitchRange"] == {330., 330.} && sp1["brightness"]];
  AssertTrue["a direction that does not move gets the neutral motion layer and no message",
    Check[TrajectoryMotion[{0., 1., 2.}, {0., 0., 0.}, {0., 0., 0.}, cfg, 10]["envelope"] === ConstantArray[1., 10], False]];
];
Print[""];

(* -- Cursor ----------------------------------------------------------- *)
Print["-- GIF cursor --"];
Module[{plan = GIFFramePlan[20., 5], tc},
  tc = TrajectoryCursorTimes[plan, <|"intro" -> 5., "secondsPerSecond" -> 2., "total" -> 20.|>, {10., 15.}];
  AssertTrue["one cursor time per frame", Length[tc] == plan["FrameCount"]];
  AssertTrue["the cursor waits at the first sample during the intro", AllTrue[tc[[;; 25]], # == 10. &]];
  AssertTrue["it moves at the sound's pace: frame 26 shows the middle of its interval, 0.05 data seconds in",
    Abs[tc[[26]] - 10.05] < 10^-9 && Abs[tc[[27]] - tc[[26]] - 0.1] < 10^-9];
  AssertTrue["it rests at the last sample after the motion", AllTrue[tc[[76 ;;]], # == 15. &]];
  AssertTrue["the plot range holds every curve with a margin",
    With[{r = TrajectoryPlotRange[{{0., -1., 2.}, {1., 3., 0.}}]}, r[[1]] < -1. && r[[2]] > 3.]];
];
Print[""];

(* -- Narration -------------------------------------------------------- *)
Print["-- Narration language and voice --"];
Module[{v},
  v = TrajectoryNarrationVoice["en", {"Anna"}];
  AssertTrue["en: English sentences, stem-core's English voice, no note", v === <|"language" -> "en", "voice" -> None, "note" -> None|>];
  v = TrajectoryNarrationVoice["de", {"Flo (German (Germany))", "Anna", "Eddy (German (Germany))"}];
  AssertTrue["de with Anna among the German voices: German sentences, Anna", v["language"] === "de" && v["voice"] === "Anna"];
  AssertTrue["the choice is said in one console sentence", StringQ[v["note"]] && StringContainsQ[v["note"], "Anna"] && StringEndsQ[v["note"], "."]];
  v = TrajectoryNarrationVoice["DE", {"Petra", "Markus"}];
  AssertTrue["DE without Anna: the first German voice by name", v["language"] === "de" && v["voice"] === "Markus"];
  v = TrajectoryNarrationVoice["de", {"Anna", "Petra"}, "all", "Petra"];
  AssertTrue["a configured German voice is used", v["voice"] === "Petra" && StringContainsQ[v["note"], "simulation.speech.voice"]];
  v = TrajectoryNarrationVoice["de", {"Anna", "Petra"}, "all", "Samantha"];
  AssertTrue["a configured English voice is not used for German", v["voice"] === "Anna"];
  v = TrajectoryNarrationVoice["de", {}];
  AssertTrue["de without a German voice (Windows, Linux): English sentences and voice, one sentence saying so",
    v["language"] === "en" && v["voice"] === None && StringContainsQ[v["note"], "falls back to the English"] && StringCount[v["note"], ". "] == 0];
  v = TrajectoryNarrationVoice["de", {"Anna"}, "synthesize"];
  AssertTrue["de with STEM_SPEECH=synthesize: English, since the say command is left out", v["language"] === "en" && StringContainsQ[v["note"], "STEM_SPEECH=synthesize"]];
  v = TrajectoryNarrationVoice["de", {}, "off"];
  AssertTrue["de with speech off: German sentences, printed only", v["language"] === "de" && v["voice"] === None];
  v = TrajectoryNarrationVoice["fr", {"Anna"}];
  AssertTrue["another language: English, with a sentence naming it", v["language"] === "en" && StringContainsQ[v["note"], "\"fr\""]];
  AssertTrue["TrajectoryGermanSayVoices returns a list of names (empty off macOS)",
    With[{g = TrajectoryGermanSayVoices[]}, VectorQ[g, StringQ] && ($OperatingSystem === "MacOSX" || g === {})]];
];
Print[""];

Print["-- Narration sentences --"];
Module[{info, en, de, texts, outro, v},
  info[mode_, k_, fmt_] := <|"file" -> "run_3.final", "format" -> fmt, "mode" -> mode,
    "names" -> Take[{"U1", "U:U2 PI: PART-1-1 N: 12", "z"}, k], "duration" -> 33., "units" -> "m", "timeUnits" -> "s",
    "peak" -> <|"value" -> -1.8835, "time" -> 14.1003, "direction" -> Min[k, 2]|>|>;
  en = BuildTrajectoryIntroText["en", info["voices", 3, "csv"]];
  de = BuildTrajectoryIntroText["de", info["voices", 3, "csv"]];
  AssertTrue["the English intro has three sentences: file, largest displacement, mapping", Length[NarrationSentences[en]] == 3];
  AssertTrue["the German intro has three sentences too", Length[NarrationSentences[de]] == 3];
  AssertTrue["the English intro says the file, the directions, the duration and the units",
    StringContainsQ[en, "The file run 3 final, a CSV table, holds 3 directions"] && StringContainsQ[en, "over 33 seconds, in metres."]];
  AssertTrue["the English intro says the largest displacement, its direction and its time",
    StringContainsQ[en, "The largest displacement is 1.88 metres in direction U U2 PI PART 1 1 N 12 at 14.1 seconds."]];
  AssertTrue["the German intro says the same in German, with decimal commas",
    StringContainsQ[de, "Die Datei run 3 final, eine CSV-Tabelle, enth\[ADoubleDot]lt 3 Richtungen"] &&
    StringContainsQ[de, "\[UDoubleDot]ber 33 Sekunden, in Metern."] &&
    StringContainsQ[de, "Die gr\[ODoubleDot]\[SZ]te Auslenkung betr\[ADoubleDot]gt 1,88 Meter in Richtung"] && StringContainsQ[de, "nach 14,1 Sekunden."]];
  AssertTrue["the German text holds no English sentence and the English no German one",
    StringFreeQ[de, "The " | "displacement" | "directions"] && StringFreeQ[en, "Die " | "Auslenkung" | "Richtung"]];
  AssertTrue["the format is named: an Abaqus report, the built-in test signal",
    StringContainsQ[BuildTrajectoryIntroText["en", info["point", 3, "rpt"]], "an Abaqus report"] &&
    StringContainsQ[BuildTrajectoryIntroText["de", info["point", 3, "rpt"]], "ein Abaqus-Bericht"] &&
    StringContainsQ[BuildTrajectoryIntroText["en", info["voices", 3, "synthetic"]], "the built-in test signal"] &&
    StringContainsQ[BuildTrajectoryIntroText["de", info["voices", 3, "synthetic"]], "das eingebaute Testsignal"]];
  AssertTrue["point mode with three directions names stereo position, pitch and loudness",
    StringContainsQ[BuildTrajectoryIntroText["en", info["point", 3, "csv"]], "its pitch follows U U2 PI PART 1 1 N 12 and its loudness z"] &&
    StringContainsQ[BuildTrajectoryIntroText["de", info["point", 3, "csv"]], "Lautst\[ADoubleDot]rke z"]];
  AssertTrue["point mode with two directions names the brightness instead of the loudness",
    StringContainsQ[BuildTrajectoryIntroText["en", info["point", 2, "csv"]], "brighter on the right"] &&
    StringFreeQ[BuildTrajectoryIntroText["en", info["point", 2, "csv"]], "loudness"] &&
    StringContainsQ[BuildTrajectoryIntroText["de", info["point", 2, "csv"]], "rechts heller"]];
  AssertTrue["one direction is said as one direction",
    StringContainsQ[BuildTrajectoryIntroText["en", info["voices", 1, "csv"]], "holds one direction, U1,"] &&
    StringContainsQ[BuildTrajectoryIntroText["de", info["voices", 1, "csv"]], "enth\[ADoubleDot]lt eine Richtung, U1,"]];
  outro = BuildTrajectoryOutroText["en", 3.50438, 0.05, 0.7301, "s"];
  AssertTrue["the English outro says the dominant period and the decay",
    outro === "End of the motion: the dominant period is 3.5 seconds, and each swing is 27 percent smaller than the one before, a damping ratio of 0.05."];
  AssertTrue["the German outro says the same",
    BuildTrajectoryOutroText["de", 3.50438, 0.05, 0.7301, "s"] ===
    "Ende der Bewegung: Die dominante Periode betr\[ADoubleDot]gt 3,5 Sekunden, und jeder Ausschlag ist 27 Prozent kleiner als der vorige, ein D\[ADoubleDot]mpfungsgrad von 0,05."];
  AssertTrue["a growing motion is said as larger",
    StringContainsQ[BuildTrajectoryOutroText["en", 2., -0.01, 1.07, "s"], "7 percent larger"] &&
    StringContainsQ[BuildTrajectoryOutroText["de", 2., -0.01, 1.07, "s"], "7 Prozent gr\[ODoubleDot]\[SZ]er"]];
  AssertTrue["without a period, or without a decay, the outro says so in one sentence",
    Length[NarrationSentences[BuildTrajectoryOutroText["en", Missing[], Missing[], Missing[], "s"]]] == 1 &&
    StringContainsQ[BuildTrajectoryOutroText["en", 2., Missing[], Missing[], "s"], "no decay could be measured"] &&
    StringContainsQ[BuildTrajectoryOutroText["de", Missing[], Missing[], Missing[], "s"], "keine dominante Periode"]];
  texts = Flatten[Table[{BuildTrajectoryIntroText[l, info[m, k, f]]}, {l, {"en", "de"}}, {m, {"voices", "point"}}, {k, 3},
    {f, {"csv", "rpt", "synthetic"}}]];
  texts = Join[texts, Flatten[Table[BuildTrajectoryOutroText[l, v[[1]], v[[2]], v[[3]], "s"], {l, {"en", "de"}},
    {v, {{3.5, 0.05, 0.73}, {3.5, Missing[], Missing[]}, {Missing[], Missing[], Missing[]}, {1., -0.02, 1.13}}}]]];
  AssertTrue["all " <> ToString[Length[texts]] <> " narration texts start every sentence with a capital and end it with a full stop",
    AllTrue[texts, NarrationConventionIssues[#] === {} &]];
  AssertTrue["a file or column name with dots cannot split a sentence", TrajectorySpokenName["run_3.final-b. c"] === "run 3 final b c"];
  AssertTrue["numbers are spoken with at most two decimals, a decimal comma in German, and minus",
    TrajectorySpokenNumber[1.8835, "en"] === "1.88" && TrajectorySpokenNumber[1.8835, "de"] === "1,88" &&
    TrajectorySpokenNumber[-0.5, "en"] === "minus 0.5" && TrajectorySpokenNumber[33., "de"] === "33"];
  AssertTrue["units are spoken as words, singular for 1, and an unknown unit as written",
    TrajectoryQuantity[1., "s", "en"] === "1 second" && TrajectoryQuantity[2., "mm", "en"] === "2 millimetres" &&
    TrajectoryQuantity[1., "s", "de"] === "1 Sekunde" && TrajectorySpokenUnit["m", "de", "dative"] === "Metern" &&
    TrajectorySpokenUnit["kN", "en"] === "kN"];
  AssertTrue["lists are joined with and / und", TrajectorySpokenList[{"x", "y", "z"}, "en"] === "x, y and z" &&
    TrajectorySpokenList[{"x", "y"}, "de"] === "x und y" && TrajectorySpokenList[{"x"}, "de"] === "x"];
];
Print[""];

(* -- Config ----------------------------------------------------------- *)
Print["-- Config --"];
Module[{c = LoadConfig["trajectory", {}], d},
  AssertTrue["the defaults are voices mode, the synthetic file, columns t, x, y, z, units m and s",
    c["simulation", "mode"] === "voices" && c["simulation", "trajectory", "file"] === "synthetic" &&
    c["simulation", "trajectory", "columns"] === {"t", "x", "y", "z"} &&
    c["simulation", "trajectory", "units"] === "m" && c["simulation", "trajectory", "time_units"] === "s"];
  AssertTrue["the defaults are 1 second per second, English narration, centres 220, 330, 440 Hz",
    c["sonification", "seconds_per_second"] == 1 && c["simulation", "speech", "language"] === "en" &&
    c["sonification", "trajectory", "voices", "centres_hz"] == {220, 330, 440}];
  d = LoadConfig["trajectory", {"--simulation.trajectory.columns=[\"X\",\"U1\"]", "--simulation.speech.language=de"}];
  AssertTrue["columns and language can be set on the command line",
    d["simulation", "trajectory", "columns"] === {"X", "U1"} && d["simulation", "speech", "language"] === "de"];
];
Print[""];

Quiet[DeleteDirectory[$tmp, DeleteContents -> True]];

Print["Results: ", passed, " passed, ", failed, " failed."];
If[failed > 0, Exit[1], Exit[0]];
