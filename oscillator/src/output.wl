(* ========================================================
   oscillator/src/output.wl — console sentences, CSV, narrated WAV

   Console rule: one self-contained sentence per line (VoiceOver reads a
   line at a time), numbers through FmtDec / FmtN.
   ======================================================== *)

PassFail[pass_] := If[TrueQ[pass], "[PASS]", "[FAIL]"];

(* Fixed[x, d] — exactly d decimals, for the Poincare table. *)
Fixed[x_?NumericQ, d_Integer] := ToString[NumberForm[N[x], {12, d}, NumberSigns -> {"-", ""}], OutputForm];

(* RotationPhrase — "1 net clockwise rotation over the top" (phi
   decreasing is clockwise), "no net rotation over the top". *)
RotationPhrase[r_Integer] :=
  If[r == 0, "no net rotation over the top",
    ToString[Abs[r]] <> " net " <> If[r < 0, "clockwise", "anticlockwise"] <> " rotation" <>
      If[Abs[r] == 1, "", "s"] <> " over the top"];

(* ConsoleAngle: "-Pi/2 (-1.5708)" or the number. *)
ConsoleAngle[phi_?NumericQ] :=
  Which[Abs[phi + Pi / 2] < 10^-12, "-Pi/2 (" <> FmtDec[phi, 4] <> ")",
        Abs[phi - Pi / 2] < 10^-12, "Pi/2 (" <> FmtDec[phi, 4] <> ")",
        True, FmtDec[phi, 6]];


(* ── Parameters ──────────────────────────────────────────────────── *)

PrintParameters[p_Association, s_Association] :=
  (
    Print["  The equation is phi'' + 2 beta phi' + omega0^2 Sin[phi] = gamma omega0^2 Cos[omega t]."];
    Print["  The drive frequency omega is ", FmtDec[p["omega"], 6], " rad/s, so the drive period T is ", FmtDec[p["T"], 4], " s."];
    Print["  The natural frequency omega0 is ", FmtDec[p["omega0"], 6], " rad/s, which is ", FmtDec[p["omega0"] / p["omega"], 4], " times omega."];
    Print["  The damping constant beta is ", FmtDec[p["beta"], 6], " 1/s, which is ", FmtDec[p["beta"] / p["omega0"], 4], " times omega0."];
    Print["  The drive strength gamma is ", FmtDec[s["gamma"], 6], If[s["preset"] =!= "", " (preset " <> s["preset"] <> ")", ""], "."];
    Print["  The initial angle phi(0) is ", ConsoleAngle[s["phi0"]], " rad and the initial angular velocity phi'(0) is ", FmtDec[s["dphi0"], 6], " rad/s."];
    Print["  The run lasts ", s["periods"], " drive periods, of which the first ", s["transient"], " are treated as the transient."];
    Print["  Two Poincare samples count as equal for period detection when they differ by less than ", FmtDec[s["tolerance"], 6], " in phi (mod 2 Pi) and in phi'."];
    Print["  Periods up to ", s["maxPeriod"], " drive cycles are tested, each only when the samples after the transient hold at least two of its cycles."];
    Print["  The integrator is ", $ddpMethodDescription, "."];
    Print["  The sound plays ", FmtDec[s["secondsPerPeriod"], 3], " s per drive period, with pitch from ", FmtDec[s["minHz"]], " Hz at phi = -Pi to ", FmtDec[s["maxHz"]], " Hz at phi = Pi."];
  );


(* ── Correctness checks ──────────────────────────────────────────── *)

(* PrintChecks — the summary line, then one sentence per value with its
   reference. Returns the list of failed check numbers. *)
PrintChecks[c_Association] :=
  Module[{passes, failed, c4, c5, c6, g},
    passes = {c[1]["pass"], c[2]["pass"], c[3]["pass"], c[4]["pass"],
              c[5]["pass"], c[6]["pass"], c[7]["pass"], c[8]["pass"], c[9]["pass"]};
    Print["  Checks: ", StringRiffle[Table[ToString[i] <> PassFail[passes[[i]]], {i, 9}], " "]];

    Print["    1. ", PassFail[c[1]["pass"]], " With gamma = 0 and phi(0) = 0.1, the fitted envelope decay rate is ",
          FmtN[c[1]["rate"], 8], " 1/s against beta = ", FmtN[c[1]["beta"], 8], ", a relative error of ",
          FmtN[c[1]["relError"], 3], " (tolerance 1 percent, ", c[1]["nPeaks"], " peaks from ",
          FmtN[c[1]["peakRange"][[2]], 3], " down to ", FmtN[c[1]["peakRange"][[1]], 3], " rad)."];

    Print["    2. ", PassFail[c[2]["pass"]], " The linear preset's steady-state amplitude is ", FmtN[c[2]["amplitude"], 7],
          " rad against the linear-response amplitude ", FmtN[c[2]["reference"], 7], " rad, a relative difference of ",
          FmtDec[100 c[2]["relError"], 3], " percent (tolerance 2 percent)."];

    Print["    3. ", PassFail[c[3]["pass"]], " Over the 100-cycle chaos run the energy changes by ", FmtN[c[3]["dE"], 10],
          " while the drive does ", FmtN[c[3]["wDrive"], 10], " and the damping ", FmtN[c[3]["wDamp"], 10],
          " of work (per unit m L^2)."];
    Print["    3. ", PassFail[c[3]["pass"]], " The energy balance residual is ", FmtN[c[3]["residual"], 3], ", which is ",
          FmtN[c[3]["relative"], 3], " of the drive work (tolerance 1e-6); halving the quadrature step changes the work by ",
          FmtN[c[3]["quadrature"], 3], "."];

    Scan[Function[e,
      Print["    4. ", PassFail[e["pass"]], " The ", e["preset"], " preset gives phi(30), phi(31), phi(32) = ",
            StringRiffle[Fixed[#, 5] & /@ e["values"], ", "], " against Taylor's ",
            StringRiffle[Fixed[#, $taylorTableDecimals[e["preset"]]] & /@ e["reference"], ", "],
            ", a largest difference of ", FmtN[e["maxError"], 3],
            " (tolerance 1e-3)."];
      Print["    4. The ", e["preset"], " run reached an attractor of ",
            If[IntegerQ[e["period"]], "period " <> ToString[e["period"]], "no detected period"],
            " after ", RotationPhrase[e["rotations"]], "."]],
      c[4]["entries"]];

    Scan[Print["    5. ", PassFail[#["pass"]], " The ", #["preset"], " preset (gamma = ", FmtDec[#["gamma"], 4],
               ") has detected period ", If[IntegerQ[#["period"]], ToString[#["period"]], "none"], ", expected ",
               #["expected"], If[NumericQ[#["residual"]], ", with the samples agreeing to " <> FmtN[#["residual"], 3], ""], "."] &,
      c[5]["entries"]];

    c6 = c[6];
    g[t_, label_, ref_] := If[AssociationQ[t],
      Print["    6. ", label, " = ", FmtDec[t["gamma"], 6], " (bracket half-width ", FmtN[t["halfWidth"], 2], ", ",
            t["bisections"], " bisections)", If[NumericQ[ref], " against Taylor's " <> ToString[ref] <> ", a difference of " <>
            FmtN[t["gamma"] - ref, 3] <> " (tolerance 1e-4)", ""], "."],
      Print["    6. [FAIL] ", label, " could not be located: ", ToString[t], "."]];
    Print["    6. ", PassFail[c6["pass"]], " The thresholds are where a Floquet multiplier of the period-1 and period-2 orbit from phi(0) = -Pi/2 passes -1."];
    g[c6["gamma1"], "gamma1 (period 1 to 2)", c6["ref1"]];
    g[c6["gamma2"], "gamma2 (period 2 to 4)", c6["ref2"]];
    If[NumericQ[c6["difference"]], Print["    6. The difference gamma2 - gamma1 is ", FmtDec[c6["difference"], 6], "."]];
    g[c6["gamma3"], "gamma3 (period 4 to 8, informational)", Missing[]];
    If[NumericQ[c6["feigenbaum"]],
      Print["    6. The ratio (gamma2 - gamma1) / (gamma3 - gamma2) is ", FmtDec[c6["feigenbaum"], 4],
            ", against the Feigenbaum constant 4.6692 (informational)."]];

    Print["    7. ", PassFail[c[7]["pass"]], " For chaos started at phi(0) = ", ConsoleAngle[$oscillatorPresets["chaos"]["phi0"]],
          " and 1e-4 more, |delta phi| first exceeds 1 at t = ",
          If[NumericQ[c[7]["tExceed"]], FmtDec[c[7]["tExceed"], 3], "never"], " (limit 16) and is ",
          FmtDec[c[7]["at16"], 4], " at t = 16 (Taylor: about 3.5)."];
    Print["    7. ", PassFail[c[7]["pass"]], " The least-squares slope of ln|delta phi| at its ", c[7]["nPeaks"],
          " peaks over the growth phase is ", If[NumericQ[c[7]["slope"]], FmtDec[c[7]["slope"], 4], "undefined"],
          " per drive period (must be positive)."];

    Print["    8. ", PassFail[c[8]["pass"]], " For the window started at phi(0) = ", ConsoleAngle[$oscillatorPresets["window"]["phi0"]],
          " and 1e-3 more, the peak |delta phi| falls from ",
          FmtN[c[8]["peak8"], 4], " in cycle 8 to ", FmtN[c[8]["peak20"], 4], " in cycle 20, ",
          FmtDec[c[8]["orders"], 2], " orders of magnitude (at least 4; Taylor: six)."];

    Print["    9. ", PassFail[c[9]["pass"]], " The rolling preset from phi(0) = ", ConsoleAngle[$oscillatorPresets["rolling"]["phi0"]],
          " makes ", RotationPhrase[c[9]["rotations"]], " in the first 18 drive cycles (phi(18) = ",
          Fixed[c[9]["phi18"], 2], ") against Taylor's 13 clockwise."];

    failed = Select[Range[9], !TrueQ[passes[[#]]] &];
    If[failed =!= {},
      Print["  [FAIL] Correctness checks failed: ", StringRiffle[ToString /@ failed, ", "],
            ". The outputs are still written, and the run exits with code 1."]];
    failed
  ];


(* ── Run summary ─────────────────────────────────────────────────── *)

(* PrintPoincareSamples — the first nShow samples after the transient,
   unwrapped phi with five decimals, phi' with four. *)
PrintPoincareSamples[samples_List, transient_Integer, nShow_Integer] :=
  Module[{post = Take[Drop[samples, Min[transient, Length[samples]]], UpTo[nShow]]},
    Print["  The first ", Length[post], " Poincare samples after the transient follow, one per drive maximum t = n T."];
    Scan[Print["  At t = ", #[[1]], " T the angle phi is ", Fixed[#[[3]], 5], " rad and phi' is ",
               Fixed[#[[4]], 4], " rad/s."] &, post]
  ];

PrintRunSummary[summary_Association, run_Association, presetName_String] :=
  Module[{det = summary["period"], eb = summary["energy"], r = summary["rotations"]},
    If[IntegerQ[det["period"]],
      Print["  The detected period is ", det["period"], " drive cycle", If[det["period"] == 1, "", "s"],
            ", with the ", det["samples"], " samples after the transient agreeing to ", FmtN[det["residual"], 3], "."],
      Print["  No period up to ", det["testedUpTo"], " drive cycles was found in the ", det["samples"],
            " samples after the transient; the smallest disagreement was ", FmtN[Min[det["deviations"]], 3],
            " at a period of ", First[Ordering[det["deviations"], 1]], "."]];
    Print["  The pendulum made ", RotationPhrase[r], " in ", run["periods"], " drive periods."];
    If[presetName === "rolling",
      With[{r18 = RotationCount[run["phi0"], run["phi"][18.0 run["T"]]]},
        Print["  In the first 18 drive cycles it made ", RotationPhrase[r18],
              "; Taylor reports 13 clockwise (check 9)."]]];
    Print["  The energy balance residual of this run is ", FmtN[eb["residual"], 3], ", which is ",
          FmtN[eb["relative"], 3], " of the drive work ", FmtN[eb["wDrive"], 8], "."];
  ];


(* ── CSV ─────────────────────────────────────────────────────────── *)

(* ExportIterateCSV — one row per Poincare sample: n, t, phi (unwrapped),
   phi_wrapped, phi_dot, net_rotations (since t = 0), energy,
   after_transient, pitch_hz, audio_time_s (seconds into the WAV). *)
ExportIterateCSV[run_Association, samples_List, transient_Integer, introSec_?NumericQ,
                 secondsPerPeriod_?NumericQ, minHz_?NumericQ, maxHz_?NumericQ, outCSV_String] :=
  Module[{f, rows},
    f[x_] := ToString[NumberForm[N[x], {16, 10}], OutputForm];
    rows = Map[Function[s, {s[[1]], f[s[[2]]], f[s[[3]]], f[WrapAngle[s[[3]]]], f[s[[4]]],
        RotationCount[run["phi0"], s[[3]]], f[DDPEnergy[run["params"], s[[3]], s[[4]]]],
        If[s[[1]] >= transient, 1, 0], f[AnglePitchHz[WrapAngle[s[[3]]], minHz, maxHz]],
        f[introSec + s[[1]] * secondsPerPeriod]}], samples];
    ExportCSV[Join[{{"n", "t", "phi", "phi_wrapped", "phi_dot", "net_rotations", "energy",
                     "after_transient", "pitch_hz", "audio_time_s"}}, rows], outCSV];
    STEMDescribeCSV[outCSV, Length[rows], 10]
  ];


(* ── Narrated WAV ────────────────────────────────────────────────── *)

(* ExportNarratedWAV (intro, 0.4 s, notes, 0.4 s, outro, -17 LUFS) is
   stem-core's (narration.wl). *)

(* PrintTiming — stem-core's timing sentence for this WAV. *)
PrintTiming[t_Association] :=
  STEMTimingLine[<|"intro" -> t["introSpeech"], "introPause" -> t["intro"] - t["introSpeech"],
                   "notes" -> t["notes"], "outroPause" -> t["outro"] - t["outroSpeech"],
                   "outro" -> t["outroSpeech"]|>];

PrintNarration[introText_String, outroText_String] :=
  Module[{issues = Join[NarrationConventionIssues[introText], NarrationConventionIssues[outroText]]},
    Print["  Spoken intro: ", introText];
    Print["  Spoken outro: ", outroText];
    Print["  Speech synthesis: ", $STEMSpeechRequests, " sentences requested in this run, ",
          $STEMSpeechCalls, " synthesised and ", $STEMSpeechRequests - $STEMSpeechCalls,
          " taken from the cache."];
    Scan[Print["  [WARNING] This narration sentence does not start with a capital letter ",
               "and end with a full stop: \"", #, "\""] &, issues];
  ];
