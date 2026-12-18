(* ========================================================
   trajectory/src/model.wl — the data: test signal, file readers,
   resampling, and the four analyses

   A trajectory table is <|"names" -> {time name, value names...},
   "rows" -> n x (1 + k) real matrix, ...|>, time in the first column.

   Synthetic signal (file = "synthetic"): three copies of one closed-form
   response of a damped oscillator to a resonant base excitation,
       u'' + 2 zeta w u' + w^2 u = w^2 G Sin[w (t - tA)],  tA <= t <= tB,
   at rest before tA and free after tB. Direction k is
       amplitude_k * u(t - lag_k),
   so the lags between the directions are exact by construction.

   Public:
     $syntheticParameters, SyntheticUnitResponse, SyntheticDirection,
     SyntheticTable, SyntheticReferences, WriteTrajectoryCSV,
     WriteAbaqusRPT, TrajectoryNumber, ReadTrajectoryCSV, ReadAbaqusRPT,
     MergeBlocksOnTime, ReadTrajectoryFile, SelectTrajectoryColumns,
     CleanTrajectoryTimes, TrajectoryStepReport, TrajectoryInterpolants,
     AudioGridTimes, TrajectoryPeak, ZeroCrossingTimes,
     PeriodFromZeroCrossings, LocalExtremes, DampingFromDecrement,
     LagFromCrossCorrelation, TrajectoryAnalysis, ResampleCheck,
     RPTRoundTripCheck, TrajectoryChecks
   ======================================================== *)


(* ── Synthetic signal ────────────────────────────────────────────── *)

(* drive 0.42 gives peaks of 1.57 (direction 1), 1.88 (direction 2) and
   0.94 (direction 3) *)
$syntheticParameters = <|
  "tEnd" -> 33.0, "dt" -> 0.01, "period" -> 3.5, "zeta" -> 0.05,
  "exciteStart" -> 8.0, "exciteEnd" -> 13.0, "drive" -> 0.42,
  "amplitudes" -> {1.0, 1.2, 0.6}, "lagPeriods" -> {0, 1/4, 1/2},
  "names" -> {"t", "x", "y", "z"}|>;

(* SyntheticUnitResponse — u(tau) for amplitude 1, tau = t - tA (tau may
   be a list). During the excitation (0 <= tau <= d):
     u = G/(2 zeta) (Exp[-zeta w tau] (Cos[wd tau] + zeta/Sqrt[1-zeta^2] Sin[wd tau]) - Cos[w tau]),
   afterwards the free decay from the state at tau = d. *)
SyntheticUnitResponse[p_Association, tau_] :=
  Module[{w = 2 Pi / p["period"], z = p["zeta"], d = p["exciteEnd"] - p["exciteStart"], g = p["drive"],
          wd, r, a, forced, forcedV, xD, vD},
    wd = w Sqrt[1 - z^2]; r = z / Sqrt[1 - z^2]; a = g / (2 z);
    forced[s_]  := a (Exp[-z w s] (Cos[wd s] + r Sin[wd s]) - Cos[w s]);
    forcedV[s_] := a (Exp[-z w s] (-z w (Cos[wd s] + r Sin[wd s]) - wd Sin[wd s] + r wd Cos[wd s]) + w Sin[w s]);
    xD = forced[d]; vD = forcedV[d];
    UnitStep[tau] * (
      UnitStep[d - tau] * forced[Clip[tau, {0, d}]] +
      (1 - UnitStep[d - tau]) * With[{s = Clip[tau - d, {0, Infinity}]},
        Exp[-z w s] (xD Cos[wd s] + (vD + z w xD) / wd Sin[wd s])])
  ];

SyntheticDirection[p_Association, k_Integer, t_] :=
  p["amplitudes"][[k]] * SyntheticUnitResponse[p, t - p["exciteStart"] - p["lagPeriods"][[k]] p["period"]];

SyntheticTable[p_Association : $syntheticParameters] :=
  Module[{t = N[Range[0, Round[p["tEnd"] / p["dt"]]] * p["dt"]]},
    <|"names" -> p["names"],
      "rows" -> Transpose[Join[{t}, Table[SyntheticDirection[p, k, t], {k, 3}]]],
      "format" -> "synthetic"|>];

(* SyntheticReferences — what the checks compare with, from the closed
   form and the parameters, not from the sampled table: each direction's
   largest |displacement| and its time (the closed form maximised on a
   1 ms grid and then refined), the natural and the damped period, the
   damping ratio, the lags, and the time the last excitation ends. *)
SyntheticReferences[p_Association : $syntheticParameters] :=
  Module[{grid = N[Range[0, Round[p["tEnd"] * 1000]] / 1000], peak},
    peak[k_] := Module[{v = SyntheticDirection[p, k, grid], i, s, tt, res},
      i = First[Ordering[Abs[v], -1]]; s = Sign[v[[i]]];
      res = Quiet[FindMaximum[s SyntheticDirection[p, k, tt], {tt, grid[[i]], grid[[i]] - 0.002, grid[[i]] + 0.002},
              AccuracyGoal -> 12, PrecisionGoal -> 12]];
      <|"value" -> s res[[1]], "time" -> tt /. res[[2]]|>];
    <|"peaks" -> Table[peak[k], {k, 3}],
      "period" -> p["period"],
      "dampedPeriod" -> p["period"] / Sqrt[1 - p["zeta"]^2],
      "zeta" -> p["zeta"],
      "lags" -> N[p["lagPeriods"] p["period"]],
      "freeFrom" -> p["exciteEnd"] + Max[p["lagPeriods"]] p["period"]|>];


(* ── Writers ─────────────────────────────────────────────────────── *)

(* fixed notation, one line (AGENTS.md, "Numbers in CSV") *)
TrajectoryFixed[x_?NumericQ, d_Integer] :=
  ToString[NumberForm[N[x], {d + 8, d}, ExponentFunction -> (Null &)], OutputForm];

(* WriteTrajectoryCSV — header, then time with 6 and values with 10
   decimals. *)
WriteTrajectoryCSV[table_Association, path_String] :=
  (EnsureDir[path];
   (* written as text: ExportCSV would put every fixed-notation number
      in quotes *)
   Export[path, StringRiffle[Join[{StringRiffle[table["names"], ","]},
       Map[StringRiffle[Join[{TrajectoryFixed[First[#], 6]}, TrajectoryFixed[#, 10] & /@ Rest[#]], ","] &, table["rows"]]],
     "\n"] <> "\n", "Text", CharacterEncoding -> "UTF8"];
   path);

(* AbaqusNumber — Abaqus/CAE report notation: engineering exponent
   (a multiple of 3), the mantissa ending in a point when it is whole:
   "0.", "100.E-03", "-12.3456E-03", "1.5". digits significant digits. *)
AbaqusNumber[x_?NumericQ, digits_Integer : 6] :=
  Module[{v = N[x], e, m, s},
    If[v == 0., Return["0."]];
    e = 3 Floor[Floor[Log10[Abs[v]]] / 3];
    m = v / 10.^e;
    s = ToString[NumberForm[m, digits, ExponentFunction -> (Null &)], OutputForm];
    (* 999.9999996 rounds to 1000.: move to the next exponent *)
    If[Abs[TrajectoryNumber[s]] >= 1000.,
      e += 3; s = ToString[NumberForm[m / 1000., digits, ExponentFunction -> (Null &)], OutputForm]];
    If[!StringContainsQ[s, "."], s = s <> "."];
    s <> If[e == 0, "", "E" <> If[e < 0, "-", "+"] <> IntegerString[Abs[e], 10, 2]]
  ];

(* WriteAbaqusRPT — an XY report as Abaqus/CAE writes it: for each block
   a blank line, the header (X and the curve names, right-aligned in
   wide columns), a blank line, the rows, and two blank lines.
   blocks: {<|"names" -> {"X", name...}, "rows" -> matrix|>, ...}. *)
WriteAbaqusRPT[blocks_List, path_String, digits_Integer : 6] :=
  Module[{w = Max[19, digits + 12], line, text},
    line[cells_List] := StringJoin[StringPadLeft[#, Max[w, StringLength[#] + 2]] & /@ cells];
    text = StringRiffle[Flatten[Map[Function[b,
      {"", line[b["names"]], "", line[AbaqusNumber[#, digits] & /@ #] & /@ b["rows"], "", ""}], blocks]], "\n"];
    EnsureDir[path];
    Export[path, text <> "\n", "Text", CharacterEncoding -> "UTF8"];
    path];


(* ── Readers ─────────────────────────────────────────────────────── *)

$trajectoryNumberPattern = RegularExpression["[+-]?(\\d+\\.?\\d*|\\.\\d+)([eEdD][+-]?\\d+)?"];

(* TrajectoryNumber — a real from "1.5", "100.E-03", "-1.2D+01", ".5";
   Missing[] for anything else. decimalComma: "1,5" is 1.5. *)
TrajectoryNumber[s_String, decimalComma_ : False] :=
  With[{u = StringReplace[StringTrim[If[TrueQ[decimalComma], StringReplace[s, "," -> "."], s]], {"D" -> "E", "d" -> "E"}]},
    If[StringMatchQ[u, $trajectoryNumberPattern],
      Replace[Quiet[Internal`StringToMReal[u]], Except[_?NumericQ] -> Missing["NotNumber"]],
      Missing["NotNumber"]]];

TrajectoryLines[path_String] :=
  StringSplit[StringReplace[Import[path, "Text", CharacterEncoding -> "UTF8"], {"\r\n" -> "\n", "\r" -> "\n"}], "\n", All];

(* ReadTrajectoryCSV — the first non-empty line is the header; the
   delimiter is the one the header holds most of (comma, semicolon or
   tab); with semicolons a decimal comma is accepted, and quotes around a
   field are dropped. Rows that are not
   all numbers, or of another length, are dropped and counted. *)
ReadTrajectoryCSV[path_String] :=
  Module[{lines, delim, names, cells, rows, good},
    lines = Select[TrajectoryLines[path], StringTrim[#] =!= "" &];
    If[Length[lines] < 2, Return[Failure["Empty", <|"MessageTemplate" -> "the file holds no header and data rows"|>]]];
    delim = First[MaximalBy[{",", ";", "\t"}, StringCount[First[lines], #] &]];
    names = StringTrim[StringTrim[#], "\""] & /@ StringSplit[First[lines], delim, All];
    cells = StringSplit[#, delim, All] & /@ Rest[lines];
    rows  = Map[TrajectoryNumber[StringTrim[StringTrim[#], "\""], delim === ";"] &, cells, {2}];
    good  = Select[rows, Length[#] == Length[names] && FreeQ[#, _Missing] &];
    If[good === {}, Return[Failure["NoRows", <|"MessageTemplate" -> "no row holds one number for each of the header's columns"|>]]];
    <|"names" -> names, "rows" -> N[good], "format" -> "csv", "dropped" -> Length[rows] - Length[good], "blocks" -> 1|>
  ];

(* RPTHeaderNames — the k column names of a report header line. Abaqus
   pads the names with several blanks, and a name may hold single
   blanks ("U:U1 PI: PART-1-1 N: 12"), so the line is first split at
   runs of two or more blanks, then at any blank; if neither gives k
   names the columns are named X, col2, col3, ... *)
RPTHeaderNames[line_String, k_Integer] :=
  Module[{wide = StringSplit[StringTrim[line], RegularExpression["\\s{2,}"]], narrow = StringSplit[line]},
    Which[Length[wide] == k, wide, Length[narrow] == k, narrow,
          True, Join[{"X"}, Table["col" <> ToString[j], {j, 2, k}]]]];

(* ReadAbaqusRPT — the blocks of an Abaqus XY report. A data row is a
   line of two or more whitespace-separated numbers; a block is a run of
   data rows with the same number of columns (blank lines inside it are
   skipped), and its header is the last other line before it. Returns
   {<|"names", "rows"|>, ...} or a Failure. *)
ReadAbaqusRPT[path_String] :=
  Module[{lines, blocks = {}, header = "", cur = {}, flush, toks, nums},
    lines = TrajectoryLines[path];
    flush[] := If[cur =!= {},
      AppendTo[blocks, <|"names" -> RPTHeaderNames[header, Length[First[cur]]], "rows" -> N[cur]|>];
      cur = {}; header = ""];
    Do[
      toks = StringSplit[line];
      nums = TrajectoryNumber /@ toks;
      Which[
        toks === {}, Null,
        Length[toks] >= 2 && FreeQ[nums, _Missing],
          If[cur =!= {} && Length[nums] =!= Length[First[cur]], flush[]];
          AppendTo[cur, nums],
        True, flush[]; header = line],
      {line, lines}];
    flush[];
    If[blocks === {}, Failure["NoBlocks", <|"MessageTemplate" -> "the report holds no rows of two or more numbers"|>], blocks]
  ];

(* UniqueNames — a repeated name gets _2, _3, ... *)
UniqueNames[names_List] :=
  Module[{seen = <||>},
    Map[Function[n, seen[n] = Lookup[seen, n, 0] + 1; If[seen[n] == 1, n, n <> "_" <> ToString[seen[n]]]], names]];

(* MergeBlocksOnTime — one table from the blocks of a report. Blocks
   whose X columns agree (same length, largest difference at most 1e-9
   of the time span) are joined as they are. Otherwise the table's
   times are every block's times inside the range all blocks cover, and
   each curve is interpolated there (order as given, at its own samples
   it keeps its own values). The time column takes the first block's
   X name. *)
MergeBlocksOnTime[blocks_List, order_Integer : 3] :=
  Module[{ts = #["rows"][[All, 1]] & /@ blocks, names, span, same, lo, hi, tU, cols, clean},
    names = UniqueNames[Flatten[Rest[#["names"]] & /@ blocks]];
    span  = Max[Max /@ ts] - Min[Min /@ ts];
    same  = Length[DeleteDuplicates[Length /@ ts]] == 1 &&
            Max[Abs[# - First[ts]] & /@ ts] <= 10^-9 Max[span, $MachineEpsilon];
    If[same,
      Return[<|"names" -> Join[{blocks[[1]]["names"][[1]]}, names],
               "rows" -> Transpose[Join[{First[ts]}, Flatten[Transpose[#["rows"]][[2 ;;]] & /@ blocks, 1]]],
               "format" -> "rpt", "blocks" -> Length[blocks], "merge" -> "same"|>]];
    lo = Max[Min /@ ts]; hi = Min[Max /@ ts];
    If[!(hi > lo), Return[Failure["NoOverlap", <|"MessageTemplate" -> "the report's blocks share no time range"|>]]];
    tU = Union[Select[Flatten[ts], lo <= # <= hi &], SameTest -> (Abs[#1 - #2] <= 10^-12 Max[span, 1] &)];
    cols = Flatten[Map[Function[b,
      clean = CleanTrajectoryTimes[b["rows"]]["rows"];
      Table[TrajectoryInterpolant[clean[[All, 1]], clean[[All, j]], order][tU], {j, 2, Length[First[clean]]}]], blocks], 1];
    <|"names" -> Join[{blocks[[1]]["names"][[1]]}, names], "rows" -> Transpose[Join[{tU}, cols]],
      "format" -> "rpt", "blocks" -> Length[blocks], "merge" -> "union", "range" -> {lo, hi}|>
  ];

(* ReadTrajectoryFile — by extension: .rpt is an Abaqus report, anything
   else a delimited table with a header. *)
ReadTrajectoryFile[path_String, order_Integer : 3] :=
  If[ToLowerCase[FileExtension[path]] === "rpt",
    With[{b = ReadAbaqusRPT[path]}, If[FailureQ[b], b, MergeBlocksOnTime[b, order]]],
    ReadTrajectoryCSV[path]];

(* SelectTrajectoryColumns — the time column and one to three value
   columns, in the order asked for. An entry is a name (exact, else
   without regard to case) or a whole number (the column's position,
   from 1). Returns the reduced table, or a Failure naming the entry
   that was not found and the names the file has. *)
SelectTrajectoryColumns[table_Association, columns_List] :=
  Module[{names = table["names"], pos},
    If[!(2 <= Length[columns] <= 4),
      Return[Failure["Count", <|"MessageTemplate" ->
        "columns must name the time column and one to three value columns, not " <> ToString[Length[columns]] <> " columns"|>]]];
    pos = Map[Function[c, Which[
      IntegerQ[c] && 1 <= c <= Length[names], c,
      StringQ[c] && MemberQ[names, c], First[FirstPosition[names, c]],
      StringQ[c] && MemberQ[ToLowerCase[names], ToLowerCase[c]], First[FirstPosition[ToLowerCase[names], ToLowerCase[c]]],
      True, Missing[c]]], columns];
    If[!FreeQ[pos, _Missing],
      Return[Failure["Column", <|"MessageTemplate" -> "the column " <> ToString[First[Cases[pos, Missing[c_] :> c]]] <>
        " was not found; the file's columns are " <> StringRiffle[names, ", "]|>]]];
    Join[table, <|"names" -> names[[pos]], "rows" -> table["rows"][[All, pos]]|>]
  ];

(* CleanTrajectoryTimes — rows sorted by time; of rows with the same
   time (Abaqus repeats the increment at a step boundary) the last is
   kept. Returns <|"rows", "removed"|>. *)
CleanTrajectoryTimes[rows_?MatrixQ] :=
  Module[{sorted = SortBy[rows, First], keep},
    keep = Last /@ SplitBy[sorted, First];
    <|"rows" -> keep, "removed" -> Length[rows] - Length[keep]|>];

(* TrajectoryStepReport — <|"n", "range", "min", "max", "median",
   "uniform"|> (uniform: the steps differ by less than 1e-6 of the
   median step). *)
TrajectoryStepReport[t_List] :=
  Module[{d = Differences[t]},
    <|"n" -> Length[t], "range" -> {First[t], Last[t]}, "min" -> Min[d], "max" -> Max[d],
      "median" -> Median[d], "uniform" -> (Max[d] - Min[d] < 10^-6 Median[d])|>];


(* ── Resampling ──────────────────────────────────────────────────── *)

(* TrajectoryInterpolant — piecewise polynomial through every sample
   (local, so one outlier does not ring through the whole series);
   order 3, or lower when there are too few samples. *)
TrajectoryInterpolant[t_List, x_List, order_Integer : 3] :=
  Interpolation[Transpose[{t, x}], InterpolationOrder -> Clip[Min[order, Length[t] - 1], {1, 3}]];

TrajectoryInterpolants[rows_?MatrixQ, order_Integer : 3] :=
  Table[TrajectoryInterpolant[rows[[All, 1]], rows[[All, j]], order], {j, 2, Length[First[rows]]}];

(* AudioGridTimes — the data time of each of the n audio samples: the
   span t0..t1 over samples 1..n, as stem-core's SpatialLayer places a
   trajectory. *)
AudioGridTimes[{t0_?NumericQ, t1_?NumericQ}, n_Integer] := Rescale[N[Range[n]], {1, n}, {t0, t1}];

(* ResampleCheck — check 5. The interpolants that fill the audio grid,
   evaluated at the file's own times, against the file's samples; and
   wherever a file time coincides with an audio sample (to 1e-9 of a
   sample), the resampled series itself against the file's sample.
   gridSeries: one list per direction on AudioGridTimes. *)
ResampleCheck[rows_?MatrixQ, interps_List, gridSeries_List, tolerance_ : 10^-9] :=
  Module[{t = rows[[All, 1]], n = Length[First[gridSeries]], atOwn, pos, onGrid, gridErr},
    atOwn = Max[Table[Max[Abs[interps[[k]][t] - rows[[All, k + 1]]]], {k, Length[interps]}]];
    pos = 1 + (t - First[t]) / (Last[t] - First[t]) * (n - 1);
    onGrid = Select[Range[Length[t]], Abs[pos[[#]] - Round[pos[[#]]]] < 10^-9 &];
    gridErr = If[onGrid === {}, 0.,
      Max[Table[Max[Abs[gridSeries[[k]][[Round[pos[[onGrid]]]]] - rows[[onGrid, k + 1]]]], {k, Length[interps]}]]];
    <|"maxError" -> atOwn, "onGrid" -> Length[onGrid], "gridError" -> gridErr, "samples" -> Length[t],
      "tolerance" -> tolerance, "pass" -> (atOwn <= tolerance && gridErr <= tolerance)|>
  ];


(* ── Analyses ────────────────────────────────────────────────────── *)

(* ParabolaVertex — the vertex {t, x} of the parabola through three
   points (unequal spacing allowed); the middle point if they are
   collinear or the vertex falls outside them. *)
ParabolaVertex[{t1_, x1_}, {t2_, x2_}, {t3_, x3_}] :=
  Module[{d1 = (x2 - x1) / (t2 - t1), d2 = (x3 - x2) / (t3 - t2), c, tv},
    c = (d2 - d1) / (t3 - t1);
    If[c == 0, Return[{t2, x2}]];
    tv = (t1 + t2) / 2 - d1 / (2 c);
    If[!(t1 <= tv <= t3), Return[{t2, x2}]];
    {tv, x1 + d1 (tv - t1) + c (tv - t1) (tv - t2)}];

(* TrajectoryPeak — the largest |x| and its time, refined by the
   parabola through the sample and its neighbours. value keeps its sign. *)
TrajectoryPeak[t_List, x_List] :=
  Module[{i = First[Ordering[Abs[x], -1]], v},
    v = If[1 < i < Length[x], ParabolaVertex @@ Transpose[{t[[i - 1 ;; i + 1]], x[[i - 1 ;; i + 1]]}], {t[[i]], x[[i]]}];
    <|"value" -> v[[2]], "time" -> v[[1]], "sampleValue" -> x[[i]], "sampleTime" -> t[[i]]|>];

(* ZeroCrossingTimes — times at or after tFrom where x changes sign,
   by linear interpolation between the two samples. *)
ZeroCrossingTimes[t_List, x_List, tFrom_ : -Infinity] :=
  Module[{idx = Select[Range[Length[x] - 1], t[[#]] >= tFrom && x[[#]] x[[# + 1]] < 0 &]},
    t[[idx]] + (t[[idx + 1]] - t[[idx]]) * x[[idx]] / (x[[idx]] - x[[idx + 1]])];

(* PeriodFromZeroCrossings — twice the mean spacing of the crossings at
   or after tFrom. Needs three crossings (one whole period). *)
PeriodFromZeroCrossings[t_List, x_List, tFrom_ : -Infinity] :=
  Module[{z = ZeroCrossingTimes[t, x, tFrom]},
    If[Length[z] < 3, <|"period" -> Missing["TooFewCrossings"], "crossings" -> Length[z]|>,
      <|"period" -> 2 (Last[z] - First[z]) / (Length[z] - 1), "crossings" -> Length[z]|>]];

(* LocalExtremes — strict local maxima of |x| at or after tFrom, where
   x keeps one sign across the three samples, each refined by a
   parabola: {{t, x}, ...} in time order. Extremes smaller than floor
   times the largest |x| of the whole series are left out (noise at the
   end of a record). *)
LocalExtremes[t_List, x_List, tFrom_ : -Infinity, floor_ : 0.01] :=
  Module[{a = Abs[x], lim = floor Max[Abs[x]], idx},
    idx = Select[Range[2, Length[x] - 1],
      t[[#]] >= tFrom && a[[#]] > a[[# - 1]] && a[[#]] >= a[[# + 1]] && a[[#]] > lim &&
      x[[# - 1]] x[[#]] > 0 && x[[#]] x[[# + 1]] > 0 &];
    ParabolaVertex @@ Transpose[{t[[# - 1 ;; # + 1]], x[[# - 1 ;; # + 1]]}] & /@ idx];

(* DampingFromDecrement — the logarithmic decrement delta between
   successive extremes of the same sign (one period apart), averaged,
   and the damping ratio zeta = delta / Sqrt[4 Pi^2 + delta^2]. The
   extremes must alternate in sign; needs three of them. *)
DampingFromDecrement[t_List, x_List, tFrom_ : -Infinity] :=
  Module[{e = LocalExtremes[t, x, tFrom], v, deltas, delta},
    v = e[[All, 2]];
    If[Length[v] < 3 || !AllTrue[Partition[Sign[v], 2, 1], #[[1]] =!= #[[2]] &],
      Return[<|"zeta" -> Missing[If[Length[v] < 3, "TooFewExtremes", "ExtremesDoNotAlternate"]], "extremes" -> Length[v]|>]];
    deltas = Log[Abs[v[[;; -3]] / v[[3 ;;]]]];
    delta  = Mean[deltas];
    <|"zeta" -> delta / Sqrt[4 Pi^2 + delta^2], "decrement" -> delta, "extremes" -> Length[v],
      "ratio" -> Exp[-delta]|>
  ];

(* LagFromCrossCorrelation — the shift tau in (-maxLag, maxLag) that
   maximises Sum x1(t) x2(t + tau), on a uniform grid of step dt (both
   series are zero outside the record), refined by a parabola through
   the peak and its neighbours. Positive: x2 does later what x1 does. *)
LagFromCrossCorrelation[f1_, f2_, {t0_?NumericQ, t1_?NumericQ}, dt_?NumericQ, maxLag_?NumericQ] :=
  Module[{grid = Range[t0, t1, dt], a, b, n, kMax, c, i, tau},
    a = f1[grid]; b = f2[grid]; n = Length[grid];
    kMax = Min[n - 2, Max[1, Ceiling[maxLag / dt] - 1]];
    c = Table[If[k >= 0, a[[;; n - k]] . b[[k + 1 ;;]], a[[1 - k ;;]] . b[[;; n + k]]], {k, -kMax, kMax}];
    i = First[Ordering[c, -1]];
    tau = If[1 < i < Length[c],
      First[ParabolaVertex @@ Transpose[{({i - 1, i, i + 1} - kMax - 1) dt, c[[i - 1 ;; i + 1]]}]],
      (i - kMax - 1) dt];
    <|"lag" -> tau, "atEdge" -> !(1 < i < Length[c]), "maxLag" -> maxLag|>
  ];

(* TrajectoryAnalysis — the four measurements of every direction.
   freeFrom is the time from which the motion is taken as free decay. *)
TrajectoryAnalysis[rows_?MatrixQ, interps_List, freeFrom_?NumericQ] :=
  Module[{t = rows[[All, 1]], k = Length[First[rows]] - 1, peaks, periods, damping, lead, tDom, lags, step},
    peaks   = Table[TrajectoryPeak[t, rows[[All, j + 1]]], {j, k}];
    periods = Table[PeriodFromZeroCrossings[t, rows[[All, j + 1]], freeFrom], {j, k}];
    damping = Table[DampingFromDecrement[t, rows[[All, j + 1]], freeFrom], {j, k}];
    lead    = First[Ordering[Abs[peaks[[All, "value"]]], -1]];
    tDom    = periods[[lead]]["period"];
    step    = Median[Differences[t]];
    lags    = If[k < 2 || !NumericQ[tDom], {},
      Table[LagFromCrossCorrelation[interps[[1]], interps[[j]], {First[t], Last[t]}, step, tDom], {j, 2, k}]];
    <|"peaks" -> peaks, "periods" -> periods, "damping" -> damping, "lags" -> lags,
      "lead" -> lead, "freeFrom" -> freeFrom, "dominantPeriod" -> tDom|>
  ];


(* ── Checks ──────────────────────────────────────────────────────── *)

(* RPTRoundTripCheck — check 6. The table is written as a three-block
   Abaqus report (one curve per block, each with its own X column; with
   fewer than three directions the last one is repeated), read back and
   merged; the result must equal the table. digits 12 keeps every
   decimal of the CSV, so the tolerance is 1e-9; Abaqus itself writes 6. *)
RPTRoundTripCheck[table_Association, path_String, digits_Integer : 12] :=
  Module[{rows = table["rows"], names = table["names"], cols, blocks, back, err},
    cols = PadRight[Range[2, Length[names]], 3, Length[names]];
    blocks = Table[<|"names" -> {"X", names[[j]]}, "rows" -> rows[[All, {1, j}]]|>, {j, cols}];
    WriteAbaqusRPT[blocks, path, digits];
    back = ReadTrajectoryFile[path];
    Quiet[DeleteFile[path]];
    If[FailureQ[back], Return[<|"pass" -> False, "error" -> back["MessageTemplate"]|>]];
    err = If[Dimensions[back["rows"]] === {Length[rows], 4},
      Max[Abs[back["rows"] - rows[[All, Join[{1}, cols]]]]], Infinity];
    err = err / Max[1.0, Max[Abs[rows]]];   (* relative to the table's largest number when that exceeds 1 *)
    <|"pass" -> (err <= 10^-9 && back["blocks"] == 3 && back["merge"] === "same"), "maxError" -> err,
      "blocks" -> back["blocks"], "names" -> back["names"], "rowsRead" -> Length[back["rows"]], "digits" -> digits,
      "tolerance" -> 10^-9|>
  ];

(* TrajectoryChecks — checks 1 to 4 with their references (synthetic
   signal), or without (refs = None: a file; the values are reported and
   nothing can fail). Returns <|1 -> <|"entries", "pass"|>, ...|>;
   pass is Missing["NoReference"] without references. *)
TrajectoryChecks[an_Association, refs_, step_?NumericQ] :=
  Module[{k = Length[an["peaks"]], rel, c1, c2, c3, c4, all},
    rel[v_, r_] := If[NumericQ[v], Abs[v - r] / Abs[r], Infinity];
    all[e_List] := If[refs === None, Missing["NoReference"], AllTrue[e, TrueQ[#["pass"]] &]];
    c1 = Table[Join[an["peaks"][[j]], If[refs === None, <||>,
      With[{r = refs["peaks"][[j]]},
        <|"reference" -> r, "relError" -> rel[an["peaks"][[j]]["value"], r["value"]],
          "timeError" -> Abs[an["peaks"][[j]]["time"] - r["time"]],
          "pass" -> (rel[an["peaks"][[j]]["value"], r["value"]] <= 10^-3 &&
                     Abs[an["peaks"][[j]]["time"] - r["time"]] <= step)|>]]], {j, k}];
    c2 = Table[Join[an["periods"][[j]], If[refs === None, <||>,
      <|"reference" -> refs["period"], "damped" -> refs["dampedPeriod"],
        "relError" -> rel[an["periods"][[j]]["period"], refs["period"]],
        "pass" -> (rel[an["periods"][[j]]["period"], refs["period"]] <= 0.02)|>]], {j, k}];
    c3 = Table[Join[an["damping"][[j]], If[refs === None, <||>,
      <|"reference" -> refs["zeta"], "relError" -> rel[an["damping"][[j]]["zeta"], refs["zeta"]],
        "pass" -> (rel[an["damping"][[j]]["zeta"], refs["zeta"]] <= 0.10)|>]], {j, k}];
    c4 = Table[Join[an["lags"][[j - 1]], <|"direction" -> j|>, If[refs === None, <||>,
      <|"reference" -> refs["lags"][[j]], "relError" -> rel[an["lags"][[j - 1]]["lag"], refs["lags"][[j]]],
        "pass" -> (rel[an["lags"][[j - 1]]["lag"], refs["lags"][[j]]] <= 0.05)|>]], {j, 2, Length[an["lags"]] + 1}];
    <|1 -> <|"entries" -> c1, "pass" -> all[c1]|>, 2 -> <|"entries" -> c2, "pass" -> all[c2]|>,
      3 -> <|"entries" -> c3, "pass" -> all[c3]|>, 4 -> <|"entries" -> c4, "pass" -> all[c4]|>|>
  ];
