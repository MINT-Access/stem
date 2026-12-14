(* ========================================================
   oscillator/src/output.wl — console sentences, CSV, narrated WAV

   Console rule: one self-contained sentence per line (VoiceOver reads a
   line at a time), numbers through FmtDec / FmtN.
   ======================================================== *)

PassFail[pass_] := If[TrueQ[pass], "[PASS]", "[FAIL]"];

(* RenamedCfg -- a config value read at its current path, or at the path
   it had before v1.7.0. The iterate keys of the Poincare layer moved from
   simulation.oscillator.iterate.* and sonification.oscillator.iterate.*
   to simulation.oscillator.* and sonification.oscillator.*. An old path
   that is set (in a config file or on the command line) still wins, with
   one line naming the new path; config.json holds only the new paths. *)
RenamedCfg[cfg_Association, newKeys_List, oldKeys_List, default_] :=
  Module[{old = Quiet[GetCfg[cfg, oldKeys, Missing["Unset"]]]},
    If[MissingQ[old] || AssociationQ[old],
      GetCfg[cfg, newKeys, default],
      Print["  Note: ", StringRiffle[oldKeys, "."], " is deprecated; it still works, but use ",
        StringRiffle[newKeys, "."], "."];
      old]];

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

(* PrintIterateLayer — the iterate layer and, for "poincare" and "both",
   the note layer: the attractor's smallest and largest Poincare sample
   (wrapped phi, n >= the detection transient), their spread, the octave,
   the note count and the clamped notes. *)
PrintIterateLayer[snd_Association, layer_String, transient_Integer, audioTransient_Integer,
                  secondsPerPeriod_?NumericQ, tol_?NumericQ] :=
  Module[{nt = snd["notes"]},
    Print["  Layer: ", layer, Switch[layer,
      "angle", " (the angle tone and clicks).",
      "poincare", " (one note per drive maximum after the transient, with the clicks; no angle tone).",
      _, " (the angle tone, ducked while a note plays, and one note per drive maximum after the transient)."]];
    If[layer =!= "angle",
      STEMPrintN["Smallest Poincare sample phi(nT), wrapped, n >= " <> ToString[transient], nt["min"], "rad", 6];
      STEMPrintN["Largest Poincare sample phi(nT), wrapped, n >= " <> ToString[transient], nt["max"], "rad", 6];
      STEMPrintN["Spread of the Poincare samples", nt["spread"], "rad", 4];
      Print["  ", If[nt["unison"],
        "The spread is below the period tolerance " <> FmtDec[tol, 4] <> " rad, so every note sounds at " <>
          FmtDec[nt["lowHz"] Sqrt[2.], 1] <> " Hz (period 1: one pitch).",
        "The smallest sample sounds at " <> FmtDec[nt["lowHz"], 1] <> " Hz and the largest at " <>
          FmtDec[2 nt["lowHz"], 1] <> " Hz, linear in pitch over the octave."]];
      Print["  ", Length[nt["n"]], " notes of ", FmtDec[$poincareNote["seconds"], 3], " s, one at each drive maximum from n = ",
            audioTransient, " to ", Last[nt["n"], audioTransient], " (", FmtDec[audioTransient secondsPerPeriod, 2],
            " s into the notes); the audible transient is ", audioTransient, " periods, the detection transient ",
            transient, "."];
      If[nt["clamped"] > 0,
        Print["  ", nt["clamped"], " of the notes before n = ", transient,
              " fall outside the attractor's range and sound at the octave's edge."]]]];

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
    f[x_] := ToString[NumberForm[N[x], {16, 10}, ExponentFunction -> (Null &)], OutputForm];   (* fixed notation: a value like -2.6e-23 would otherwise print on two lines *)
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

(* PrintTiming — stem-core's timing sentence for this WAV. The intro and
   outro parts include any padding to a speech slot (divergence mode), so
   the pauses are ExportNarratedWAV's $STEMNarrationPause. *)
PrintTiming[t_Association] :=
  With[{pi = If[t["intro"] > 0, $STEMNarrationPause, 0.0], po = If[t["outro"] > 0, $STEMNarrationPause, 0.0]},
    STEMTimingLine[<|"intro" -> t["intro"] - pi, "introPause" -> pi, "notes" -> t["notes"],
                     "outroPause" -> po, "outro" -> t["outro"] - po|>]];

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


(* ── Sweep mode ──────────────────────────────────────────────────── *)

PrintSweepParameters[p_Association, s_Association] :=
  (
    Print["  The equation is phi'' + 2 beta phi' + omega0^2 Sin[phi] = gamma omega0^2 Cos[omega t], with omega = ",
          FmtDec[p["omega"], 6], " rad/s, omega0 = ", FmtDec[p["omega0"], 6], " rad/s and beta = ", FmtDec[p["beta"], 6], " 1/s."];
    Print["  The sweep", If[s["preset"] =!= "custom", " (preset " <> s["preset"] <> ")", ""], " runs gamma from ",
          FmtDec[s["start"], 6], " to ", FmtDec[s["end"], 6], " in steps of ", FmtDec[s["step"], 6], ", ", s["nSteps"], " values."];
    Print["  Every gamma starts from phi(0) = ", ConsoleAngle[s["phi0"]], " rad and phi'(0) = ", FmtDec[s["dphi0"], 6], " rad/s."];
    Print["  Each run discards a transient of ", s["transient"], " drive periods and records the Poincare samples at t = ",
          s["transient"] + 1, " T to ", s["transient"] + s["samples"], " T."];
    Print["  The period is detected from those ", s["samples"], " samples with tolerance ", FmtN[s["tolerance"], 3],
          " in phi (mod 2 Pi) and in phi', testing periods up to ", Min[s["maxPeriod"], Floor[s["samples"] / 2]], "."];
    Print["  The plotted and played quantity is ", If[s["quantity"] === "phi", "phi, wrapped to (-Pi, Pi]", "phi'"], "."];
    Print["  Each gamma step plays ", s["notesPerStep"], " notes of ", FmtDec[s["noteDuration"], 3], " s, ",
          FmtDec[s["notesPerStep"] s["noteDuration"], 3], " s per step."];
    Print["  A period change is spoken once it holds for ", s["minSteps"], If[s["minSteps"] == 1, " step", " steps"],
          ", and inside the chaos only windows of period ", s["maxWindow"], " or less are spoken."];
    Print["  The integrator is ", $ddpMethodDescription, "."];
  );

(* PrintSweepPlotRange — the diagram's vertical range and why. *)
PrintSweepPlotRange[pr_Association, quantity_String, setting_String, gammaMax_: None] :=
  Print["  The vertical axis runs from ", FmtDec[pr["range"][[1]], 3], " to ", FmtDec[pr["range"][[2]], 3],
    If[quantity === "phi", " rad", " rad/s"], " in every frame (", pr["used"], " range",
    Which[
      pr["used"] === "fit", ": the samples" <>
        If[NumericQ[gammaMax], " up to gamma = " <> FmtDec[gammaMax, 4], ""] <> " with a 5 % margin on each side",
      setting === "fit", ": the wrapped angles span " <> FmtDec[pr["angleSpan"], 3] <> " rad, more than half the circle",
      True, ""], ")."];

(* PrintAnchors — where the doubling words are spoken. *)
PrintAnchors[anchors_Association, g0_?NumericQ, g1_?NumericQ] :=
  If[anchors === <||>,
    Print["  The doubling words are spoken where the grid first shows each period (the bisected thresholds belong to the cascade from phi(0) = -Pi/2, phi'(0) = 0)."],
    Print["  The doubling words are spoken at the bisected thresholds (Floquet multiplier through -1): ",
          StringRiffle[KeyValueMap[#1 <> " at gamma = " <> FmtDec[#2, 6] &, anchors], ", "],
          "; those outside gamma ", FmtDec[g0, 4], " to ", FmtDec[g1, 4], " are not spoken."]];

(* PrintSweepIntervals — every run of equal detected periods, in order. *)
PrintSweepIntervals[sweep_Association] :=
  Module[{iv = STEMPeriodIntervals[sweep["gammas"], sweep["periods"]]},
    Print["  The detected period falls into ", Length[iv], " intervals of gamma, in order:"];
    Scan[Print["  From gamma = ", FmtN[#["from"], {6, 4}], " to ", FmtN[#["to"], {6, 4}], " (", #["steps"],
               If[#["steps"] == 1, " step", " steps"], ") ",
               If[IntegerQ[#["period"]], "the period is " <> ToString[#["period"]],
                  "there is no period up to " <> ToString[sweep["testedUpTo"]]], "."] &, iv];
  ];

(* PrintSweepAnnouncements — the spoken changes and the markers, one
   sentence each, with their gamma and time in the audio. *)
PrintSweepAnnouncements[sweep_Association, snd_Association, introSec_?NumericQ] :=
  Module[{gs = sweep["gammas"], what},
    what = <|"first_bifurcation" -> "the first period doubling", "chaos_onset" -> "the onset of chaos",
             "window" -> "the first window of order after it"|>;
    KeyValueMap[Print["  The ", FmtDec[$sweepMarkers[#1]["freq"]], " Hz marker for ", what[#1], " sounds at gamma = ",
                      FmtN[gs[[#2]], {6, 4}], ", ", FmtDec[introSec + snd["stepTimes"][[#2]], 2], " s into the audio."] &,
      snd["markers"]];
    If[snd["markers"] === <||>, Print["  No marker falls inside this gamma range."]];
    If[snd["announcements"] === {} && snd["dropped"] === {}, Print["  No period change is spoken in this gamma range."]];
    Scan[Function[e, With[{pl = SelectFirst[snd["plan"], #["step"] === e["step"] && #["text"] === e["text"] &]},
      Print["  At gamma = ", FmtN[gs[[e["step"]]], {6, 4}], " the sweep says \"", e["text"], "\", ",
            FmtDec[introSec + e["time"], 2], " s into the audio",
            If[TrueQ[pl["anchored"]], ", at its threshold " <> FmtDec[pl["anchorValue"], 6] <>
              " (the grid first shows it at gamma = " <> FmtN[gs[[pl["detectedStep"]]], {6, 4}] <> ")", ""], "."]]],
      snd["announcements"]];
    Scan[Print["  The announcement \"", #, "\" was left out because it would have run past the end of the notes."] &,
      snd["dropped"]];
  ];

(* PrintSweepThresholds — the period changes before the first chaos, as
   brackets on the grid. *)
PrintSweepThresholds[sweep_Association, plan_List] :=
  Module[{gs = sweep["gammas"], pre = TakeWhile[plan, #["text"] =!= "chaos" &], ch},
    ch = SelectFirst[plan, #["text"] === "chaos" &, Missing[]];
    If[pre === {} && MissingQ[ch], Print["  The sweep finds no period change before chaos in this range."]];
    Scan[Print["  On the grid, ", STEMPeriodName[#["period"]], " begins between gamma = ", FmtN[gs[[#["detectedStep"] - 1]], {6, 4}],
               " and ", FmtN[gs[[#["detectedStep"]]], {6, 4}], "."] &, Select[pre, #["detectedStep"] > 1 &]];
    If[!MissingQ[ch] && ch["detectedStep"] > 1,
      Print["  On the grid, chaos (no period) begins between gamma = ", FmtN[gs[[ch["detectedStep"] - 1]], {6, 4}], " and ",
            FmtN[gs[[ch["detectedStep"]]], {6, 4}], "."]];
  ];

(* PrintSweepChecks — checks 10 to 15 that apply to this preset (10-14
   for cascade, 15 for overview); returns the failed numbers. *)
PrintSweepChecks[c_Association] :=
  Module[{failed = {}, fp, g},
    If[c === <||>, Print["  Checks 10 to 15 run only for the cascade (10-14) and overview (15) presets."]; Return[{}]];
    If[KeyExistsQ[c, 10],
      Scan[Function[e,
        If[AssociationQ[e["result"]],
          Print["    10. ", PassFail[e["pass"]], " gamma", Log2[e["k"]] + 1, " (period ", e["k"], " to ", 2 e["k"], ") = ",
                FmtDec[e["result"]["gamma"], 6], " (bracket half-width ", FmtN[e["result"]["halfWidth"], 2], ", ",
                e["result"]["bisections"], " bisections in [", FmtDec[e["bracket"][[1]], 4], ", ", FmtDec[e["bracket"][[2]], 4],
                "]) against Taylor's ", FmtN[e["reference"], {5, 4}], ", a difference of ", FmtN[e["result"]["gamma"] - e["reference"], 3],
                " (tolerance 2e-4)."],
          Print["    10. [FAIL] gamma", Log2[e["k"]] + 1, " (period ", e["k"], " to ", 2 e["k"], ") could not be located: ",
                ToString[e["result"]], "."]]], c[10]["entries"]];
      Print["    10. The thresholds are where a Floquet multiplier of the period-k orbit passes -1, found by bisection to a bracket of at most 1e-5."];
      If[!c[10]["pass"], AppendTo[failed, 10]]];
    If[KeyExistsQ[c, 11],
      fp = c[11];
      If[TrueQ[fp["missing"]], Print["    11. [FAIL] The Feigenbaum ratios need all four thresholds of check 10."],
        Print["    11. ", PassFail[fp["pass"]], " (gamma2 - gamma1) / (gamma3 - gamma2) = ", FmtDec[fp["ratio1"], 4],
              " (range ", FmtDec[fp["range1"][[1]], 4], " to ", FmtDec[fp["range1"][[2]], 4], " from the brackets) against delta = ",
              FmtDec[fp["delta"], 4], ", a relative difference of ", FmtDec[100 fp["relError1"], 2], " percent (tolerance 15 percent)."];
        Print["    11. (gamma3 - gamma2) / (gamma4 - gamma3) = ", FmtDec[fp["ratio2"], 4], ", known only to between ",
              FmtDec[fp["range2"][[1]], 4], " and ", FmtDec[fp["range2"][[2]], 4],
              " because its differences of about 3e-4 and 6e-4 rest on brackets of 1e-5 (reported, not a pass or fail)."]];
      If[!fp["pass"], AppendTo[failed, 11]]];
    If[KeyExistsQ[c, 12],
      g = c[12];
      If[TrueQ[g["missing"]], Print["    12. [FAIL] The gamma_c estimate needs the thresholds of check 10."],
        Print["    12. ", PassFail[g["pass"]], " gamma_c ~ gamma3 + (gamma3 - gamma2) / (delta - 1) = ", FmtDec[g["estimate"], 6],
              " against Taylor's ", FmtN[g["reference"], {5, 4}], ", a difference of ", FmtN[g["estimate"] - g["reference"], 3],
              " (tolerance 2e-4)."];
        Print["    12. From gamma4 the same estimate is ", FmtDec[g["estimate4"], 6], " (informational)."]];
      If[!g["pass"], AppendTo[failed, 12]]];
    If[KeyExistsQ[c, 13],
      Print["    13. ", PassFail[c[13]["pass"]], " At gamma = 1.0845 the detected period is ",
            If[IntegerQ[c[13]["period"]], ToString[c[13]["period"]], "none"], ", expected 6",
            If[NumericQ[c[13]["residual"]], ", with the samples agreeing to " <> FmtN[c[13]["residual"], 3], ""], "."];
      If[!c[13]["pass"], AppendTo[failed, 13]]];
    If[KeyExistsQ[c, 14],
      Scan[Function[e,
        If[TrueQ[e["missing"]], Print["    14. [FAIL] gamma of the ", e["preset"], " preset is not on the sweep's grid."],
          Print["    14. ", PassFail[e["pass"]], " At gamma = ", FmtDec[e["gamma"], 4], " the sweep's samples differ from the ",
                e["preset"], " iterate preset run for the same periods by at most ", FmtN[e["difference"], 3], " (tolerance 1e-6)."];
          Print["    14. The ", e["preset"], " preset's own 60-period samples after its 30-period transient are within ",
                FmtN[e["difference60"], 3], " of the sweep's period-", e["period"], " attractor (informational: not yet converged to 1e-6)."]]],
        c[14]["entries"]];
      If[!c[14]["pass"], AppendTo[failed, 14]]];
    If[KeyExistsQ[c, 15],
      Print["    15. ", PassFail[c[15]["pass"]], " At gamma = 1.13 the detected period is ",
            If[IntegerQ[c[15]["period3"]], ToString[c[15]["period3"]], "none"], " (expected 3), and at gamma = 1.4 it is ",
            If[IntegerQ[c[15]["period1"]], ToString[c[15]["period1"]], "none"], " (expected 1) with ",
            If[NumericQ[c[15]["rotationPerCycle"]], FmtN[c[15]["rotationPerCycle"], 10], "no"],
            " rotations per drive cycle (expected -1: phi falls by 2 Pi each cycle)."];
      If[!c[15]["pass"], AppendTo[failed, 15]]];
    If[failed =!= {},
      Print["  [FAIL] Sweep checks failed: ", StringRiffle[ToString /@ failed, ", "],
            ". The outputs are still written, and the run exits with code 1."]];
    failed
  ];

(* ExportSweepCSV — one row per Poincare sample: gamma, period (empty for
   none), n, t, phi (unwrapped), phi_wrapped, phi_dot, the plotted value,
   note (1 for the samples played), audio_time_s (when that note sounds,
   seconds into the WAV; empty if not played). *)
ExportSweepCSV[sweep_Association, quantity_String, notesPerStep_Integer, snd_Association, introSec_?NumericQ,
               outCSV_String] :=
  Module[{f, rows},
    f[x_] := ToString[NumberForm[N[x], {16, 10}, ExponentFunction -> (Null &)], OutputForm];   (* fixed notation: a value like -2.6e-23 would otherwise print on two lines *)
    rows = Flatten[Table[
      With[{s = sweep["samples"][[k]], per = sweep["periods"][[k]], q = SweepQuantity[sweep["samples"][[k]], quantity]},
        Table[{f[sweep["gammas"][[k]]], If[IntegerQ[per], per, ""], s[[j, 1]], f[s[[j, 2]]], f[s[[j, 3]]],
               f[WrapAngle[s[[j, 3]]]], f[s[[j, 4]]], f[q[[j]]], If[j <= notesPerStep, 1, 0],
               If[j <= notesPerStep, f[introSec + snd["stepTimes"][[k]] + (j - 1) snd["stepDuration"] / notesPerStep], ""]},
          {j, Length[s]}]],
      {k, Length[sweep["gammas"]]}], 1];
    ExportCSV[Join[{{"gamma", "period", "n", "t", "phi", "phi_wrapped", "phi_dot",
                     If[quantity === "phi", "plotted_phi_wrapped", "plotted_phi_dot"], "note", "audio_time_s"}}, rows], outCSV];
    STEMDescribeCSV[outCSV, Length[rows], 10]
  ];


(* ── Divergence mode ─────────────────────────────────────────────── *)

PrintDivergenceSummary[dr_Association, an_Association] :=
  Module[{c = an["cyclePeaks"]},
    Print["  The separation |delta phi| (difference of the unwrapped angles) starts at ", FmtN[dr["delta"], 3],
          " rad and reaches at most ", FmtN[an["maxDelta"], 4], " rad in ", Length[c], " drive periods."];
    Print["  " <> If[NumericQ[an["tExceed1"]],
      "|delta phi| first exceeds 1 rad at t = " <> FmtDec[an["tExceed1"], 3] <> " T, in drive cycle " <>
        ToString[Floor[an["tExceed1"]] + 1] <> ".",
      "|delta phi| never exceeds 1 rad."]];
    Print["  " <> If[NumericQ[an["tPi"]],
      "|delta phi| first reaches Pi at t = " <> FmtDec[an["tPi"], 3] <> " T, where the saturation marker sounds.",
      "|delta phi| never reaches Pi, so the saturation marker does not sound."]];
    Print["  " <> If[NumericQ[an["slope"]],
      If[an["slopeKind"] === "growth",
        "The least-squares slope of ln|delta phi| at its " <> ToString[an["nPeaks"]] <> " peaks over the growth phase is " <>
          FmtDec[an["slope"], 4] <> " per drive period.",
        "The least-squares slope of ln|delta phi| at its " <> ToString[an["nPeaks"]] <> " cycle peaks, from the largest down to the 1e-7 floor, is " <>
          FmtDec[an["slope"], 4] <> " per drive period."],
      "There are too few peaks for a slope."]];
    Print["  " <> If[IntegerQ[an["levelCycle"]],
      "The cycle peaks level off at about " <> FmtN[an["plateau"], 3] <> " rad (median of the last 10 cycles), first reached within half of that in cycle " <>
        ToString[an["levelCycle"] + 1] <> ", at t = " <> ToString[an["levelCycle"]] <> " to " <> ToString[an["levelCycle"] + 1] <> " T.",
      "The separation does not level off at a large value: its last 10 cycle peaks have a median of " <> FmtN[an["plateau"], 3] <> " rad."]];
    Print["  The cycle peaks are ", FmtN[c[[1]], 3], " in cycle 1, ", FmtN[c[[9]], 3], " in cycle 9 (t = 8 to 9 T), ",
          FmtN[c[[17]], 3], " in cycle 17, ", FmtN[c[[21]], 3], " in cycle 21 (t = 20 to 21 T) and ", FmtN[c[[-1]], 3], " in the last cycle."];
  ];

PrintDivergenceChecks[c16_Association, c17_Association] :=
  Module[{failed = {}},
    Print["    16. ", PassFail[c16["pass"]], " For the chaos preset (gamma 1.105, delta 1e-4), |delta phi| first exceeds 1 at t = ",
          If[NumericQ[c16["tExceed1"]], FmtDec[c16["tExceed1"], 3], "never"], " (limit 16; Taylor fig. 12.13: about 3.5 at t = 16) and the growth slope is ",
          If[NumericQ[c16["slope"]], FmtDec[c16["slope"], 4], "undefined"], " per drive period over ", c16["nPeaks"], " peaks (must be positive)."];
    Print["    17. ", PassFail[c17["pass"]], " For the window preset (gamma 1.13, delta 1e-3), the cycle peak falls from ", FmtN[c17["peak8"], 4],
          " in cycle 8 (t = 8 to 9 T) to ", FmtN[c17["peak20"], 4], " in cycle 20, ", FmtDec[c17["orders"], 2], " orders of magnitude (at least 4; Taylor: six)."];
    Print["    16-17. Checks 7 and 8 test the same with 100-period runs on every run of the app; these use the 40-period runs this mode plays."];
    If[!TrueQ[c16["pass"]], AppendTo[failed, 16]]; If[!TrueQ[c17["pass"]], AppendTo[failed, 17]];
    If[failed =!= {}, Print["  [FAIL] Divergence checks failed: ", StringRiffle[ToString /@ failed, ", "],
                            ". The outputs are still written, and the run exits with code 1."]];
    failed
  ];

(* ExportDivergenceCSV — one row per T / 20: t, both angles (unwrapped
   and wrapped), both phi', |delta phi|, cycle, audio_time_s. *)
ExportDivergenceCSV[dr_Association, introSec_?NumericQ, secondsPerPeriod_?NumericQ, outCSV_String] :=
  Module[{f, a = dr["a"], b = dr["b"], T = dr["a"]["T"], ts, rows},
    f[x_] := ToString[NumberForm[N[x], {16, 10}, ExponentFunction -> (Null &)], OutputForm];
    ts = Range[0.0, a["periods"] T, T / 20.0];
    rows = Table[{f[t], f[a["phi"][t]], f[WrapAngle[a["phi"][t]]], f[a["dphi"][t]], f[b["phi"][t]], f[WrapAngle[b["phi"][t]]],
                  f[b["dphi"][t]], f[Abs[b["phi"][t] - a["phi"][t]]], Min[Floor[t / T + 10^-9] + 1, a["periods"]],
                  f[introSec + t / T secondsPerPeriod]}, {t, ts}];
    ExportCSV[Join[{{"t", "phi_a", "phi_a_wrapped", "phi_dot_a", "phi_b", "phi_b_wrapped", "phi_dot_b", "abs_delta_phi",
                     "cycle", "audio_time_s"}}, rows], outCSV];
    STEMDescribeCSV[outCSV, Length[rows], 10]
  ];


(* ── Lyapunov mode ───────────────────────────────────────────────── *)

PrintLyapunovPoints[c20_Association] :=
  (
    Scan[Print["  At the bisected threshold gamma = ", FmtDec[#["gamma"], 6], " lambda1 is ",
               If[NumericQ[#["lambda1"]], FmtN[#["lambda1"], 3], "not available"], " per drive period."] &, c20["thresholds"]];
    Scan[Print["  At gamma = ", FmtDec[#["gamma"], 4], " lambda1 is ", FmtN[#["lambda1"], 4], " per drive period."] &, c20["named"]];
  );

PrintLyapunovChecks[c_Association] :=
  Module[{failed = {}},
    Print["    18. ", PassFail[c[18]["pass"]], " lambda1 + lambda2 differs from -2 beta = ", FmtDec[c[18]["reference"], 6],
          " by at most ", FmtN[c[18]["worst"], 3], " over the grid (at gamma = ", FmtDec[c[18]["worstGamma"], 4], "; tolerance 1e-3)."];
    Print["    19. ", PassFail[c[19]["pass"]], " For the linear preset (gamma = 0.2), lambda1 = ", FmtDec[c[19]["lambda1"], 6],
          " and lambda2 = ", FmtDec[c[19]["lambda2"], 6], " against -beta = ", FmtDec[c[19]["reference"], 6],
          " (tolerance 1e-3; averaged over ", c[19]["periods"], " periods)."];
    Print["    20. ", PassFail[c[20]["pass"]], " lambda1 at the four bisected thresholds is ",
          StringRiffle[If[NumericQ[#["lambda1"]], FmtN[#["lambda1"], 2], "missing"] & /@ c[20]["thresholds"], ", "],
          " (each must be within 0.02 of 0), averaged over ", c[20]["periods"], " periods."];
    Print["    20. lambda1 has the expected sign at ",
          StringRiffle[(FmtDec[#["gamma"], 4] <> " (" <> FmtN[#["lambda1"], 3] <> ", " <> If[#["sign"] > 0, "> 0", "< 0"] <> " expected)") & /@ c[20]["named"], ", "], "."];
    Print["    21. ", PassFail[c[21]["pass"]], " At gamma = 1.105, lambda1 = ", FmtDec[c[21]["lambda1"], 4],
          " per drive period, the divergence mode's growth slope is ", If[NumericQ[c[21]["slope"]], FmtDec[c[21]["slope"], 4], "undefined"],
          ", and Taylor's four orders in 16 cycles give ", FmtDec[c[21]["taylor"], 4], " (pass: all three positive; their agreement is not judged)."];
    Do[If[!TrueQ[c[k]["pass"]], AppendTo[failed, k]], {k, 18, 21}];
    If[failed =!= {}, Print["  [FAIL] Lyapunov checks failed: ", StringRiffle[ToString /@ failed, ", "],
                            ". The outputs are still written, and the run exits with code 1."]];
    failed
  ];

(* ExportLyapunovCSV — one row per gamma: gamma, lambda1, lambda2, their
   sum, the detected period, audio_time_s (when that gamma is heard). *)
ExportLyapunovCSV[gs_List, l1_List, l2_List, periods_List, introSec_?NumericQ, secondsPerStep_?NumericQ, outCSV_String] :=
  Module[{f, rows},
    f[x_] := ToString[NumberForm[N[x], {16, 10}, ExponentFunction -> (Null &)], OutputForm];
    rows = Table[{f[gs[[k]]], f[l1[[k]]], f[l2[[k]]], f[l1[[k]] + l2[[k]]], If[IntegerQ[periods[[k]]], periods[[k]], ""],
                  f[introSec + (k - 1) secondsPerStep]}, {k, Length[gs]}];
    ExportCSV[Join[{{"gamma", "lambda1", "lambda2", "lambda_sum", "period", "audio_time_s"}}, rows], outCSV];
    STEMDescribeCSV[outCSV, Length[rows], 6]
  ];
