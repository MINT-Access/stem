(* ========================================================
   trajectory/src/output.wl — console sentences and the data CSV

   Console rule: one self-contained sentence per line (VoiceOver reads a
   line at a time), numbers through FmtDec / FmtN.

   Public:
     TrajectoryPassFail, PrintTrajectorySource, PrintTrajectoryChecks,
     PrintTrajectoryMapping, PrintTrajectoryNarration,
     PrintTrajectoryTiming, ExportTrajectoryCSV
   ======================================================== *)

TrajectoryPassFail[pass_] := Which[TrueQ[pass], "[PASS]", MissingQ[pass], "[INFO]", True, "[FAIL]"];

(* a number or "not measured" *)
TrajectoryValue[x_, d_Integer : 4] := If[NumericQ[x], FmtDec[x, d], "not measured"];


(* ── The source ──────────────────────────────────────────────────── *)

(* src: "path", "format", "names" (time column first), "step"
   (TrajectoryStepReport), "units", "timeUnits", "dropped", "removed",
   "blocks", "merge", "allNames". *)
PrintTrajectorySource[src_Association] :=
  Module[{st = src["step"], k = Length[src["names"]] - 1, tu = src["timeUnits"]},
    Print["  The file is ", src["path"], ", ", Switch[src["format"],
      "synthetic", "the built-in test signal, written there by this run and read back",
      "rpt", "an Abaqus XY report with " <> ToString[src["blocks"]] <> If[src["blocks"] == 1, " block", " blocks"],
      _, "a delimited table with a header"], "."];
    If[src["format"] === "rpt" && src["blocks"] > 1,
      Print["  The report's blocks ", If[src["merge"] === "same",
        "share one time column and are joined as they are.",
        "have different time columns, so they are merged on the union of their times inside the range all of them cover, each curve interpolated there."]]];
    Print["  The file's columns are ", StringRiffle[src["allNames"], ", "], "."];
    Print["  The time column is ", First[src["names"]], " and the ", If[k == 1, "one direction is ", ToString[k] <> " directions are "],
          StringRiffle[Rest[src["names"]], ", "], "."];
    If[src["dropped"] > 0,
      Print["  ", src["dropped"], " rows that do not hold one number per column were left out."]];
    If[src["removed"] > 0,
      Print["  ", src["removed"], " rows repeat the time of the row after them and were left out."]];
    Print["  The file holds ", st["n"], " samples from ", First[src["names"]], " = ", FmtDec[st["range"][[1]], 6], " to ",
          FmtDec[st["range"][[2]], 6], " ", tu, "."];
    If[st["uniform"],
      Print["  The time step is uniform, ", FmtN[st["median"], 6], " ", tu, "."],
      Print["  The time step is not uniform: it runs from ", FmtN[st["min"], 6], " to ", FmtN[st["max"], 6], " ", tu,
            ", with a median of ", FmtN[st["median"], 6], " ", tu, "."]];
    Print["  Displacements are in ", src["units"], " and time is in ", tu,
          "; the units are used in the narration and the plot labels only."];
  ];


(* ── Correctness checks ──────────────────────────────────────────── *)

(* PrintTrajectoryChecks — the summary line, then one sentence per
   value. c holds checks 1-4 (TrajectoryChecks), 5 (ResampleCheck) and
   6 (RPTRoundTripCheck). With references (the synthetic signal) each
   sentence names its reference and tolerance; without, checks 1-4 are
   [INFO]. Returns the list of failed check numbers. *)
PrintTrajectoryChecks[c_Association, names_List, units_String, tu_String, freeFrom_?NumericQ, hasRefs_] :=
  Module[{failed, e, nm},
    Print["  Checks: ", StringRiffle[Table[ToString[i] <> TrajectoryPassFail[c[i]["pass"]], {i, 6}], " "]];
    If[!TrueQ[hasRefs],
      Print["  Checks 1 to 4 have no reference values for a file, so their values are reported as information; checks 5 and 6 are tested."]];
    Print["  The motion is taken as free decay from ", First[names], " = ", FmtDec[freeFrom, 4], " ", tu,
          If[TrueQ[hasRefs], ", where the last direction's excitation ends.", "."]];

    Do[e = c[1]["entries"][[j]]; nm = names[[j + 1]];
      Print["    1. ", TrajectoryPassFail[Lookup[e, "pass", Missing[]]], " Direction ", nm, " has its largest displacement, ",
            FmtDec[e["value"], 6], " ", units, ", at ", First[names], " = ", FmtDec[e["time"], 4], " ", tu,
            If[KeyExistsQ[e, "reference"],
              " against " <> FmtDec[e["reference"]["value"], 6] <> " " <> units <> " at " <> FmtDec[e["reference"]["time"], 4] <> " " <> tu <>
              " from the closed form, a relative difference of " <> FmtN[e["relError"], 3] <> " (tolerance 1e-3) and a time difference of " <>
              FmtN[e["timeError"], 3] <> " " <> tu <> " (tolerance one time step)", ""], "."],
      {j, Length[c[1]["entries"]]}];

    Do[e = c[2]["entries"][[j]]; nm = names[[j + 1]];
      Print["    2. ", TrajectoryPassFail[Lookup[e, "pass", Missing[]]], " Direction ", nm, " has a dominant period of ",
            TrajectoryValue[e["period"], 5], If[NumericQ[e["period"]], " " <> tu, ""], " from ", e["crossings"], " zero crossings of the decaying part",
            If[KeyExistsQ[e, "reference"],
              " against the natural period " <> FmtDec[e["reference"], 4] <> " " <> tu <> ", a relative difference of " <>
              FmtN[e["relError"], 3] <> " (tolerance 2 percent; the damped period is " <> FmtDec[e["damped"], 5] <> " " <> tu <> ")", ""], "."],
      {j, Length[c[2]["entries"]]}];

    Do[e = c[3]["entries"][[j]]; nm = names[[j + 1]];
      Print["    3. ", TrajectoryPassFail[Lookup[e, "pass", Missing[]]], " Direction ", nm, " has a damping ratio of ",
            TrajectoryValue[e["zeta"], 6], " from the logarithmic decrement ", TrajectoryValue[Lookup[e, "decrement", Missing[]], 6],
            " of ", e["extremes"], " successive extremes of the decaying part",
            If[KeyExistsQ[e, "reference"],
              " against " <> FmtDec[e["reference"], 4] <> ", a relative difference of " <> FmtN[e["relError"], 3] <> " (tolerance 10 percent)", ""], "."],
      {j, Length[c[3]["entries"]]}];

    If[c[4]["entries"] === {},
      Print["    4. ", TrajectoryPassFail[c[4]["pass"]], " No lag between directions is measured, since ",
            If[Length[names] < 3, "the file has one direction.", "no dominant period was found to limit the search."]]];
    Do[e = c[4]["entries"][[j]]; nm = names[[e["direction"] + 1]];
      Print["    4. ", TrajectoryPassFail[Lookup[e, "pass", Missing[]]], " Direction ", nm, " lags direction ", names[[2]], " by ",
            FmtDec[e["lag"], 5], " ", tu, " at the peak of their cross-correlation, searched within one dominant period (",
            FmtDec[e["maxLag"], 4], " ", tu, ") either way",
            If[KeyExistsQ[e, "reference"],
              " against " <> FmtDec[e["reference"], 4] <> " " <> tu <> ", a relative difference of " <> FmtN[e["relError"], 3] <> " (tolerance 5 percent)", ""],
            If[TrueQ[e["atEdge"]], "; the peak lies at the edge of the search range, so the lag may be larger", ""], "."],
      {j, Length[c[4]["entries"]]}];

    Print["    5. ", TrajectoryPassFail[c[5]["pass"]], " The interpolation that fills the audio sample grid reproduces the file's ",
          c[5]["samples"], " samples at their own times to ", FmtN[c[5]["maxError"], 3], " (tolerance 1e-9)."];
    Print["    5. ", TrajectoryPassFail[c[5]["pass"]], " ", c[5]["onGrid"], " of the file's times fall on an audio sample, and there the resampled series differs from the file by at most ",
          FmtN[c[5]["gridError"], 3], " (tolerance 1e-9)."];

    If[KeyExistsQ[c[6], "error"],
      Print["    6. [FAIL] The three-block Abaqus report written from this table could not be read back: ", c[6]["error"], "."],
      Print["    6. ", TrajectoryPassFail[c[6]["pass"]], " The same table written as an Abaqus XY report of ", c[6]["blocks"],
            " blocks (", c[6]["digits"], " significant digits, columns ", StringRiffle[c[6]["names"], ", "], ") parses back to ",
            c[6]["rowsRead"], " rows that differ from it by at most ", FmtN[c[6]["maxError"], 3], " (tolerance 1e-9)."]];

    failed = Select[Range[6], c[#]["pass"] === False &];
    If[failed =!= {},
      Print["  [FAIL] Correctness checks failed: ", StringRiffle[ToString /@ failed, ", "],
            ". The outputs are still written, and the run exits with code 1."]];
    failed
  ];


(* ── The mapping ─────────────────────────────────────────────────── *)

PrintTrajectoryMapping[mode_String, snd_Association, names_List, o_Association, units_String] :=
  Module[{k = Length[names] - 1, m = snd["scales"]},
    Print["  The sound lasts ", FmtDec[snd["duration"], 3], " s, ", FmtDec[o["secondsPerSecond"], 3],
          " s of sound for each unit of data time."];
    Print["  The displacement that moves a voice by its full range is ",
          If[o["scale"] === "each", "each direction's own largest displacement: " <>
            StringRiffle[MapThread[#1 <> " " <> FmtDec[#2, 4] &, {Rest[names], m}], ", "] <> " " <> units,
            FmtDec[First[m], 4] <> " " <> units <> ", the largest displacement of all directions"], "."];
    If[mode === "voices",
      Do[Print["  Direction ", names[[j + 1]], " is a tone centred on ", FmtDec[o["centres"][[j]], 1], " Hz at stereo position ",
               FmtDec[o["pans"][[j]], 2], " (-1 left, 1 right), and it ranges from ", FmtDec[snd["pitchRanges"][[j]][[1]], 1], " to ",
               FmtDec[snd["pitchRanges"][[j]][[2]], 1], " Hz."], {j, k}];
      Print["  A displacement of one full range raises a tone by one octave, and the same displacement the other way lowers it by one octave."],
      Print["  Direction ", names[[2]], " sets the stereo position, which ranges from ", FmtDec[snd["panRange"][[1]], 3], " to ",
            FmtDec[snd["panRange"][[2]], 3], " (-1 left, 1 right)."];
      If[k >= 2,
        Print["  Direction ", names[[3]], " sets the pitch around 330 Hz, which ranges from ", FmtDec[snd["pitchRange"][[1]], 1], " to ",
              FmtDec[snd["pitchRange"][[2]], 1], " Hz."],
        Print["  The pitch stays at 330 Hz, since the file has one direction."]];
      If[k >= 3,
        Print["  Direction ", names[[4]], " sets the loudness, an amplitude from ", FmtDec[snd["amplitudeRange"][[1]], 3], " to ",
              FmtDec[snd["amplitudeRange"][[2]], 3], " (0.3 to 1.0 over the full range, 0.65 at rest)."],
        Print["  With fewer than three directions the loudness is constant, and direction ", names[[2]],
              " also sets the brightness: harmonics 2 and 3 grow from silent on the left to 0.5 and 0.3 of the tone on the right."]];
      Do[Print["  Direction ", names[[j + 1]], " has ", Length[snd["events"][[j]]],
               " extremes above half its largest displacement, each marked with a noise click (stem-core EventLayer)."], {j, k}];
      Print["  A soft 330 Hz tone in the centre, ", FmtDec[-o["referenceDB"], 1], " dB below full level, is the rest position."]];
    Print["  ", If[TrueQ[o["equalLoudness"]],
      "Tones are levelled for equal loudness with the A-weighting curve, relative to 330 Hz.",
      "Tones have the same amplitude at every pitch (equal_loudness is off)."]];
    Do[If[NumericQ[snd["motion"][[j, 1]]],
         Print["  stem-core MotionLayer rates direction ", names[[j + 1]], " at periodicity ", FmtDec[snd["motion"][[j, 1]], 3],
               " and roughness ", FmtDec[snd["motion"][[j, 2]], 3], " (0 to 1); its tremolo and noise are switched off here."]],
       {j, Length[snd["motion"]]}];
  ];


(* ── Narration and timing ────────────────────────────────────────── *)

PrintTrajectoryNarration[introText_String, outroText_String] :=
  Module[{issues = Join[NarrationConventionIssues[introText], NarrationConventionIssues[outroText]]},
    Scan[Print["  Spoken intro: ", #] &, NarrationSentences[introText]];
    Scan[Print["  Spoken outro: ", #] &, NarrationSentences[outroText]];
    Print["  Speech synthesis: ", $STEMSpeechRequests, " sentences requested in this run, ",
          $STEMSpeechCalls, " synthesised and ", $STEMSpeechRequests - $STEMSpeechCalls,
          " taken from the cache."];
    Scan[Print["  [WARNING] This narration sentence does not start with a capital letter ",
               "and end with a full stop: \"", #, "\""] &, issues];
  ];

(* stem-core's timing sentence for a narrated WAV (as oscillator's) *)
PrintTrajectoryTiming[t_Association] :=
  With[{pi = If[t["intro"] > 0, $STEMNarrationPause, 0.0], po = If[t["outro"] > 0, $STEMNarrationPause, 0.0]},
    STEMTimingLine[<|"intro" -> t["intro"] - pi, "introPause" -> pi, "notes" -> t["notes"],
                     "outroPause" -> po, "outro" -> t["outro"] - po|>]];


(* ── CSV ─────────────────────────────────────────────────────────── *)

(* ExportTrajectoryCSV — one row per file sample: the time, the
   directions, audio_time_s (seconds into the WAV), then
   voices: pitch_hz_<name> per direction;
   point:  pan, pitch_hz, amplitude. *)
ExportTrajectoryCSV[rows_?MatrixQ, names_List, mode_String, snd_Association, o_Association, introSec_?NumericQ, outCSV_String] :=
  Module[{f, t = rows[[All, 1]], k = Length[names] - 1, m = snd["scales"], audio, extra, extraNames, table},
    f[x_] := ToString[NumberForm[N[x], {16, 10}, ExponentFunction -> (Null &)], OutputForm];
    audio = introSec + (t - First[t]) * o["secondsPerSecond"];
    {extraNames, extra} = If[mode === "voices",
      {("pitch_hz_" <> #) & /@ Rest[names],
       Table[TrajectoryPitchHz[rows[[All, j + 1]], m[[j]], o["centres"][[j]]], {j, k}]},
      {{"pan", "pitch_hz", "amplitude"},
       {Clip[rows[[All, 2]] / m[[1]], {-1.0, 1.0}],
        If[k >= 2, TrajectoryPitchHz[rows[[All, 3]], m[[2]], $trajectoryReferenceHz], ConstantArray[$trajectoryReferenceHz, Length[t]]],
        If[k >= 3, TrajectoryPointAmplitude[rows[[All, 4]], m[[3]]], ConstantArray[1.0, Length[t]]]}}];
    table = Transpose[Join[{t}, Transpose[rows[[All, 2 ;;]]], {audio}, extra]];
    ExportCSV[Join[{Join[names, {"audio_time_s"}, extraNames]}, Map[f, table, {2}]], outCSV];
    STEMDescribeCSV[outCSV, Length[table], Length[First[table]]]
  ];
