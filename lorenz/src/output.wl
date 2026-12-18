(* ========================================================
   src/output.wl — CSV export and console summary
   ======================================================== *)


(* ExportResults
   Writes trajectory data to a CSV file.
   Columns: time, x, y, z, speed (magnitude of velocity vector) *)

ExportResults[solution_List, params_Association, filePath_String] :=
  Module[{header, dt, vx, vy, vz, speeds, rows, allRows},

    header = {{"time_s", "x", "y", "z", "speed"}};

    (* Generic speed via finite differences — works for any 3D attractor *)
    dt     = solution[[2, 1]] - solution[[1, 1]];
    vx     = Differences[solution[[All, 2]]] / dt;
    vy     = Differences[solution[[All, 3]]] / dt;
    vz     = Differences[solution[[All, 4]]] / dt;
    speeds = Append[Sqrt[vx^2 + vy^2 + vz^2],
                    Last[Sqrt[vx^2 + vy^2 + vz^2]]];

    rows = MapThread[
      {#1[[1]], #1[[2]], #1[[3]], #1[[4]], #2} &,
      {solution, speeds}
    ];

    allRows = Join[header, rows];

    ExportCSV[allRows, filePath]
  ]


(* ExportDivergence
   Writes divergence data for the butterfly-effect experiment. *)

ExportDivergence[divergence_List, filePath_String] :=
  Module[{header, allRows},
    header  = {{"time_s", "distance"}};
    allRows = Join[header, divergence];
    ExportCSV[allRows, filePath]
  ]


(* PrintSummary — console statistics *)

PrintSummary[solution_List, params_Association] :=
  Module[{xs, ys, zs},
    xs = solution[[All, 2]];
    ys = solution[[All, 3]];
    zs = solution[[All, 4]];
    STEMSection["Trajectory Summary"];
    STEMPrintN["Steps", Length[solution]];
    Print["  x range: [", FmtN[Min[xs],4], ", ", FmtN[Max[xs],4], "]"];
    Print["  y range: [", FmtN[Min[ys],4], ", ", FmtN[Max[ys],4], "]"];
    Print["  z range: [", FmtN[Min[zs],4], ", ", FmtN[Max[zs],4], "]"];
  ]


(* PrintCorrectnessChecks -- "Checks: 1[PASS] 2[FAIL] ..." line,
   consistent with the style used across the v1.5.0 apps. *)
PrintCorrectnessChecks[divChk_Association, eqChk_Association,
                       lyapChk_Association, boundChk_Association] :=
  Print["  Checks: ",
    If[divChk["pass"],   "1[PASS]", "1[FAIL]"], " ",
    If[eqChk["pass"],    "2[PASS]", "2[FAIL]"], " ",
    If[lyapChk["pass"],  "3[PASS]", "3[FAIL]"], " ",
    If[boundChk["pass"], "4[PASS]", "4[FAIL]"]
  ];


(* ════════════════════════════════════════════════════════════════
   Chaos modes: divergence, lyapunov, maxima — console sentences and CSV

   Console rule (as oscillator/): one self-contained sentence per line,
   numbers through FmtDec / FmtN. The Print...Checks functions return the
   numbers of the failed checks.
   ════════════════════════════════════════════════════════════════ *)

ChaosPassFail[pass_] := If[TrueQ[pass], "[PASS]", "[FAIL]"];

(* LorenzFixed[x, d] — exactly d decimals, one line, never scientific. *)
LorenzFixed[x_?NumericQ, d_Integer] :=
  ToString[NumberForm[N[x], {16, d}, NumberSigns -> {"-", ""}, ExponentFunction -> (Null &)], OutputForm];

(* LorenzCSVNumber — 10 decimals, one line (repo convention for CSV fields). *)
LorenzCSVNumber[x_] := ToString[NumberForm[N[x], {16, 10}, ExponentFunction -> (Null &)], OutputForm];
(* LorenzCSVSmall — 15 significant digits in E notation, for distances down to 1e-12. *)
LorenzCSVSmall[x_] := ToString[CForm[N[x]]];

(* LorenzSci — a small or large number on one line as "1e-6", "2.17e-6",
   "5e-14" (FmtN prints these as 1.*^-6); values from 0.001 to 99999 as
   FmtN with 3 significant figures. *)
LorenzSci[x_?NumericQ] :=
  Which[
    x == 0, "0",
    10^-3 <= Abs[x] < 10^5, FmtN[x, 3],
    True, Module[{e = Floor[Log10[Abs[x]]], m},
      m = Round[x / 10.0^e, 0.01];
      If[Abs[m] >= 10, m = m / 10; e = e + 1];
      FmtDec[m, 2] <> "e" <> ToString[e]]];

OrNever[x_, d_Integer: 3] := If[NumericQ[x], FmtDec[x, d], "never"];

(* LorenzPrintTiming — stem-core's timing sentence for a narrated WAV. *)
LorenzPrintTiming[t_Association] :=
  With[{pi = If[t["intro"] > 0, $STEMNarrationPause, 0.0], po = If[t["outro"] > 0, $STEMNarrationPause, 0.0]},
    STEMTimingLine[<|"intro" -> t["intro"] - pi, "introPause" -> pi, "notes" -> t["notes"],
                     "outroPause" -> po, "outro" -> t["outro"] - po|>]];

LorenzPrintNarration[introText_String, outroText_String] :=
  Module[{issues = Join[NarrationConventionIssues[introText], NarrationConventionIssues[outroText]]},
    Print["  Spoken intro: ", introText];
    Print["  Spoken outro: ", outroText];
    Print["  Speech synthesis: ", $STEMSpeechRequests, " sentences requested in this run, ",
          $STEMSpeechCalls, " synthesised and ", $STEMSpeechRequests - $STEMSpeechCalls,
          " taken from the cache."];
    Scan[Print["  [WARNING] This narration sentence does not start with a capital letter ",
               "and end with a full stop: \"", #, "\""] &, issues];
  ];

ReportFailedChecks[failed_List, what_String] :=
  If[failed =!= {}, Print["  [FAIL] ", what, " checks failed: ", StringRiffle[ToString /@ failed, ", "],
                          ". The outputs are still written, and the run exits with code 1."]];


(* ── Divergence mode ─────────────────────────────────────────────── *)

PrintLorenzDivergenceSummary[pair_Association, an_Association] :=
  Module[{w = an["windowPeaks"]},
    Print["  The distance between the two solutions starts at ", LorenzSci[pair["delta"]], " and reaches at most ",
          LorenzSci[an["maxDistance"]], " in ", FmtDec[pair["tEnd"], 1], " time units."];
    Print["  " <> If[NumericQ[an["tExceed1"]],
      "The distance first exceeds 1 at t = " <> FmtDec[an["tExceed1"], 3] <> ".",
      "The distance never exceeds 1."]];
    Print["  " <> If[NumericQ[an["tTop"]],
      "The distance first exceeds " <> FmtDec[an["top"], 1] <> " at t = " <> FmtDec[an["tTop"], 3] <> ", where the saturation marker sounds.",
      "The distance never exceeds " <> FmtDec[an["top"], 1] <> ", so the saturation marker does not sound."]];
    Print["  " <> If[NumericQ[an["slope"]],
      If[an["slopeKind"] === "growth",
        "The envelope slope, the least-squares slope of ln(distance) at its " <> ToString[an["nPeaks"]] <>
          " local peaks up to that time, is " <> FmtDec[an["slope"], 4] <> " per time unit.",
        "The envelope slope, the least-squares slope of ln(distance) at its " <> ToString[an["nPeaks"]] <>
          " window peaks from the largest on, is " <> FmtDec[an["slope"], 4] <> " per time unit."],
      "There are too few peaks for an envelope slope."]];
    Print["  " <> If[IntegerQ[an["levelUnit"]],
      "The plateau, the median of the last 10 window peaks, is " <> LorenzSci[an["plateau"]] <>
        "; a window peak first reaches half of it in time unit " <> ToString[an["levelUnit"]] <> " (t = " <>
        ToString[an["levelUnit"] - 1] <> " to " <> ToString[an["levelUnit"]] <> ").",
      "The distance does not level off at a large value: the median of its last 10 window peaks is " <> LorenzSci[an["plateau"]] <> "."]];
    Print["  The largest distance in time unit 1 is ", LorenzSci[w[[1]]], ", in time unit 10 ", LorenzSci[w[[Min[10, Length[w]]]]],
          ", in time unit 20 ", LorenzSci[w[[Min[20, Length[w]]]]], ", in time unit 30 ", LorenzSci[w[[Min[30, Length[w]]]]],
          " and in the last one ", LorenzSci[w[[-1]]], "."];
  ];

(* PrintLorenzHeardSlope — the played pair's envelope slope against
   lambda1 (rho = 28 only): reported, not judged. *)
PrintLorenzHeardSlope[an_Association, lambdaRef_?NumericQ] :=
  If[an["slopeKind"] === "growth" && NumericQ[an["slope"]],
    Print["  The slope heard in this run, ", FmtDec[an["slope"], 4], " per time unit, is ",
          FmtDec[Abs[an["slope"] - lambdaRef], 4], If[an["slope"] >= lambdaRef, " above", " below"],
          " the largest Lyapunov exponent lambda1 = ", FmtDec[lambdaRef, 4], " (",
          FmtDec[100 (an["slope"] - lambdaRef) / lambdaRef, 1], " percent)."],
    Print["  The separation does not grow in this run, so there is no slope to compare with lambda1 = ",
          FmtDec[lambdaRef, 4], "."]];

PrintLorenzDivergenceChecks[c1_Association, c2_Association, playedSlope_] :=
  Module[{failed = {}},
    Print["  Checks: 1", ChaosPassFail[c1["pass"]], " 2", ChaosPassFail[c2["pass"]]];
    Print["    1. ", ChaosPassFail[c1["pass"]], " At rho = 28 the slope of ln(distance) at its peaks, averaged over ", c1["nPairs"],
          " pairs started ", LorenzSci[c1["delta"]], " apart on the attractor, is ", If[NumericQ[c1["mean"]], FmtDec[c1["mean"], 4], "undefined"],
          " per time unit (0.90 +- 0.1; Lorenz's lambda1 is ", FmtDec[c1["reference"], 4], ")."];
    If[NumericQ[c1["sd"]],
      Print["    1. The ", c1["n"], " single-pair slopes range from ", FmtDec[c1["min"], 4], " to ", FmtDec[c1["max"], 4],
            " with a standard deviation of ", FmtDec[c1["sd"], 4], "."]];
    If[NumericQ[playedSlope],
      Print["    1. The pair this run plays has a slope of ", FmtDec[playedSlope, 4],
            " per time unit; one pair is not judged, since single pairs scatter by about 0.1."]];
    Print["    2. ", ChaosPassFail[c2["pass"]], " At rho = 20, ", If[c2["transient"] > 0, "after a transient of " <> FmtDec[c2["transient"], 1] <> " time units, ", ""],
          "the distance goes from ", LorenzSci[c2["start"]], " to ", LorenzSci[c2["end"]],
          " in 40 time units (largest ", LorenzSci[c2["max"]], "), with a window-peak slope of ",
          If[NumericQ[c2["slope"]], FmtDec[c2["slope"], 4], "undefined"], " per time unit (must end below its start, slope negative)."];
    If[!TrueQ[c1["pass"]], AppendTo[failed, 1]]; If[!TrueQ[c2["pass"]], AppendTo[failed, 2]];
    ReportFailedChecks[failed, "Divergence"];
    failed
  ];

(* ExportLorenzDivergenceCSV — one row per 0.05 time units. *)
ExportLorenzDivergenceCSV[pair_Association, introSec_?NumericQ, secondsPerUnit_?NumericQ, outCSV_String] :=
  Module[{ts = Range[0.0, pair["tEnd"], 0.05], a, b, d, rows, f = LorenzCSVNumber},
    a = Transpose[Through[pair["a"][ts]]]; b = Transpose[Through[pair["b"][ts]]];
    d = Norm /@ (a - b);
    rows = Table[Join[{f[ts[[k]]]}, f /@ a[[k]], f /@ b[[k]], {LorenzCSVSmall[d[[k]]], f[introSec + ts[[k]] secondsPerUnit]}],
      {k, Length[ts]}];
    ExportCSV[Join[{{"t", "x_a", "y_a", "z_a", "x_b", "y_b", "z_b", "distance", "audio_time_s"}}, rows], outCSV];
    STEMDescribeCSV[outCSV, Length[rows], 9]
  ];


(* ── Lyapunov mode ───────────────────────────────────────────────── *)

PrintLorenzLyapunovChecks[c_Association] :=
  Module[{failed = {}, c3 = c[3], c4 = c[4], c5 = c[5], c6 = c[6]},
    Print["  Checks: ", StringRiffle[Table[ToString[k] <> ChaosPassFail[c[k]["pass"]], {k, 3, 6}], " "]];
    Print["    3. ", ChaosPassFail[c3["pass"]], " lambda1 + lambda2 + lambda3 differs from -(sigma + 1 + b) = ", FmtDec[c3["reference"], 4],
          " by at most ", LorenzSci[c3["worst"]], " over the grid (at rho = ", FmtDec[c3["worstRho"], 2], "; tolerance 1e-3)."];
    Print["    4. ", ChaosPassFail[c4["pass"]], " Below rho = 1 the exponents differ from the origin's eigenvalues by at most ", LorenzSci[c4["worst"]],
          " over ", c4["nPoints"], If[c4["fromGrid"], " grid points", " values of rho (0, 0.5, 0.9; the grid has none below 1)"],
          " (at rho = ", FmtDec[c4["worstRho"], 2], "; tolerance 1e-3)."];
    Print["    4. At rho = ", FmtDec[c4["worstRho"], 2], " the exponents are ", StringRiffle[FmtDec[#, 6] & /@ c4["worstExponents"], ", "],
          " against the eigenvalues ", StringRiffle[FmtDec[#, 6] & /@ c4["worstReference"], ", "], "."];
    Print["    5. ", ChaosPassFail[c5["pass"]], " At rho = 28, averaged over ", FmtDec[c5["average"], 0], " time units, lambda1 = ", FmtDec[c5["lambda1"], 4],
          " (", FmtDec[c5["reference"], 4], " +- 0.01) and lambda2 = ", FmtDec[c5["lambda2"], 4], " (0 +- 0.01); lambda3 = ", FmtDec[c5["lambda3"], 4], "."];
    Print["    6. ", ChaosPassFail[c6["pass"]], " At the ", c6["nPoints"], " grid points with 1 < rho < 24.06, lambda1 is at most 0 at ",
          c6["nPoints"] - Length[c6["transientChaos"]], " in the sweep",
          If[NumericQ[c6["largest"]], " (largest " <> FmtDec[c6["largest"], 4] <> ")", ""], "; lambda1 at rho = 28 is ", FmtDec[c6["lambda28"], 4], " (must be positive)."];
    Scan[Print["    6. At rho = ", FmtDec[#["rho"], 2], " the sweep's trajectory from (1, 1, 1) is still in transient chaos (lambda1 = ", FmtDec[#["sweep"], 4],
               "); started 0.01 above the fixed point C+, lambda1 = ", FmtDec[#["fixedPoint"], 4], " (must be at most 0)."] &, c6["transientChaos"]];
    Print["    6. ", If[NumericQ[c6["firstAbove"]],
      "The sweep's lambda1 first exceeds 0.01 at rho = " <> FmtDec[c6["firstAbove"], 2] <> "; the Hopf value is rho_H = " <> FmtDec[c6["hopf"], 4] <>
        ", " <> FmtDec[c6["hopf"] - c6["firstAbove"], 2] <> " higher (not judged).",
      "The sweep's lambda1 never exceeds 0.01; the Hopf value is rho_H = " <> FmtDec[c6["hopf"], 4] <> " (not judged)."]];
    Do[If[!TrueQ[c[k]["pass"]], AppendTo[failed, k]], {k, 3, 6}];
    ReportFailedChecks[failed, "Lyapunov"];
    failed
  ];

(* PrintLorenzAnnouncements — markers and words, one sentence each. *)
PrintLorenzAnnouncements[rhos_List, snd_Association, introSec_?NumericQ] :=
  Module[{what = <|"fixed_point_exchange" -> "the pitchfork bifurcation at rho = 1",
                   "chaos_onset" -> "chaos where lambda1 first exceeds " <> FmtDec[$lorenzChaosThreshold, 3],
                   "hopf" -> "the Hopf bifurcation at rho_H"|>},
    Scan[Print["  The ", FmtDec[$lorenzSweepMarkers[#["key"]]["freq"]], " Hz marker for ", what[#["key"]], " (", FmtDec[#["value"], 4],
               ") sounds at the grid step rho = ", FmtDec[rhos[[#["step"]]], 2], ", ", FmtDec[introSec + snd["stepTimes"][[#["step"]]], 2],
               " s into the audio."] &, snd["plan"]];
    If[snd["plan"] === {}, Print["  Neither rho = 1 nor rho_H lies inside this range and lambda1 never exceeds ",
                                 FmtDec[$lorenzChaosThreshold, 3], ", so there is no marker and no word."]];
    Scan[Print["  At rho = ", FmtDec[rhos[[#["step"]]], 2], " the sweep says \"", #["text"], "\", ", FmtDec[introSec + #["time"], 2],
               " s into the audio."] &, snd["announcements"]];
    Scan[Print["  The announcement \"", #, "\" was left out (no speech, or it would have run past the end)."] &, snd["dropped"]];
  ];

(* ExportLorenzLyapunovCSV — one row per rho. *)
ExportLorenzLyapunovCSV[sweep_Association, introSec_?NumericQ, secondsPerStep_?NumericQ, outCSV_String] :=
  Module[{f = LorenzCSVNumber, rows},
    rows = Table[Join[{f[sweep["rhos"][[k]]]}, f /@ sweep["exponents"][[k]],
                      {f[Total[sweep["exponents"][[k]]]], f[introSec + (k - 1) secondsPerStep]}], {k, Length[sweep["rhos"]]}];
    ExportCSV[Join[{{"rho", "lambda1", "lambda2", "lambda3", "lambda_sum", "audio_time_s"}}, rows], outCSV];
    STEMDescribeCSV[outCSV, Length[rows], 6]
  ];


(* ── Maxima mode ─────────────────────────────────────────────────── *)

PrintLorenzMapSummary[mx_Association, an_Association] :=
  (
    Print["  z(t) has ", Length[mx["z"]], " maxima in ", FmtDec[mx["tRun"], 1], " time units after a transient of ",
          FmtDec[mx["transient"], 1], ", between ", FmtDec[an["lo"], 3], " and ", FmtDec[Max[mx["z"]], 3], "."];
    Print["  The map z_{n+1} against z_n has ", Length[an["pairs"]], " points in ", Length[an["occupied"]], " of ", an["nBins"],
          " bins of width ", FmtDec[an["width"], 3], "."];
    Print["  The first eight maxima are ", StringRiffle[FmtDec[#, 3] & /@ Take[mx["z"], UpTo[8]], ", "], "."];
  );

PrintLorenzMapChecks[c_Association] :=
  Module[{failed = {}, c7 = c[7], c8 = c[8], c9 = c[9], c10 = c[10]},
    Print["  Checks: ", StringRiffle[Table[ToString[k] <> ChaosPassFail[c[k]["pass"]], {k, 7, 10}], " "]];
    Print["    7. ", ChaosPassFail[c7["pass"]], " There are ", c7["count"], " maxima in ", FmtDec[c7["tRun"], 1], " time units, ", FmtDec[c7["rate"], 4],
          " per time unit (within 10 percent of 1.3)."];
    Print["    8. ", ChaosPassFail[c8["pass"]], " The spread of z_{n+1} about the curve is at most ", FmtDec[c8["worst"], 4], " over the ", c8["nJudged"],
          " occupied bins away from the cusp (in the bin at z_n = ", FmtDec[c8["worstBinCentre"], 2], "; limit 0.5; median over all bins ", FmtDec[c8["median"], 4], ")."];
    Print["    8. In the bin that holds the cusp the spread about the curve is ", If[NumericQ[c8["cuspBinSpread"]], FmtDec[c8["cuspBinSpread"], 4], "undefined"],
          "; it is not judged, because the curve's slope grows without bound there."];
    Print["    8. The raw spread (largest minus smallest z_{n+1} in a bin) is 0.5 or more in ", c8["rawAbove"], " of ", c8["nOccupied"],
          " bins (largest ", FmtDec[c8["rawWorst"], 3], "), because it includes the curve's own rise across the bin."];
    Print["    9. ", ChaosPassFail[c9["pass"]], " The local slope (5 nearest points) has magnitude above 1 in ", c9["count"], " of ", c9["nOccupied"],
          " occupied bins, ", FmtDec[100 c9["fraction"], 1], " percent (at least 95); the magnitudes range from ", FmtDec[c9["smallest"], 3], " to ", FmtDec[c9["largest"], 2], "."];
    Print["    10. ", ChaosPassFail[c10["pass"]], " The largest z_{n+1}, ", FmtDec[c10["cuspNext"], 3], ", follows z_n = ", FmtDec[c10["cusp"], 3],
          ", the cusp (38.5 +- 1.0)."];
    Do[If[!TrueQ[c[k]["pass"]], AppendTo[failed, k]], {k, 7, 10}];
    ReportFailedChecks[failed, "Maxima"];
    failed
  ];

(* ExportLorenzMapCSV — one row per maximum; the note columns are empty
   for maxima that are not played. *)
ExportLorenzMapCSV[mx_Association, snd_Association, cusp_?NumericQ, introSec_?NumericQ, outCSV_String] :=
  Module[{f = LorenzCSVNumber, z = mx["z"], n, nPlayed = Length[snd["noteTimes"]], rows},
    n = Length[z];
    rows = Table[{k, f[mx["times"][[k]]], f[z[[k]]], If[k < n, f[z[[k + 1]]], ""], If[z[[k]] > cusp, 1, 0],
                  If[k <= nPlayed, f[snd["freqs"][[k]]], ""], If[k <= nPlayed, Boole[snd["crossed"][[k]]], ""],
                  If[k <= nPlayed, f[introSec + snd["noteTimes"][[k]]], ""]}, {k, n}];
    ExportCSV[Join[{{"n", "t", "z_n", "z_next", "above_cusp", "pitch_hz", "crossed_cusp", "audio_time_s"}}, rows], outCSV];
    STEMDescribeCSV[outCSV, Length[rows], 8]
  ];
