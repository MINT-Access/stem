(* ========================================================
   oscillator/src/speech.wl — Spoken intro and outro

   Narration audio comes from stem-core's STEMSpeakToBuffer
   (SpeechSynthesize[] -> platform TTS with an explicit English voice ->
   nothing, after one warning sentence), one cached sentence at a time
   through stem-core's SpeakNarration (narration.wl); this file holds
   only the text.

   Conventions (dynamical's): every sentence starts with a capital letter
   and ends with a full stop (stem-core NarrationConventionIssues; the tests run it
   over every preset), and the outro is the audible end marker.
   ======================================================== *)

(* ── Spoken numbers ──────────────────────────────────────────────── *)

(* SpokenDec — at most d decimals, no trailing zeros, "minus" if negative. *)
SpokenDec[x_?NumericQ, d_Integer: 4] :=
  If[x < 0 && Round[Abs[x] * 10^d] != 0, "minus ", ""] <> FmtDec[Abs[x], d];

(* SpokenAngle — "zero", "minus pi over two", "pi over two", else
   radians with at most 4 decimals. *)
SpokenAngle[phi_?NumericQ] :=
  Which[
    Abs[phi] < 10^-12, "zero",
    Abs[phi + Pi / 2] < 10^-12, "minus pi over two",
    Abs[phi - Pi / 2] < 10^-12, "pi over two",
    True, SpokenDec[phi, 4] <> " radians"];

(* SpokenCycles — "every drive cycle", "every 2 drive cycles". *)
SpokenCycles[k_Integer] := If[k == 1, "every drive cycle", "every " <> ToString[k] <> " drive cycles"];


(* ── Iterate mode ────────────────────────────────────────────────── *)

(* BuildIterateIntroText — one sentence: preset, gamma, phi(0), what to
   listen for. A custom run (no preset) says so. *)
BuildIterateIntroText[presetName_String, gamma_?NumericQ, phi0_?NumericQ] :=
  If[KeyExistsQ[$oscillatorPresets, presetName],
    "The " <> $oscillatorPresets[presetName]["spoken"] <> " preset drives the pendulum with gamma " <>
      SpokenDec[gamma] <> " from a starting angle of " <> SpokenAngle[phi0] <> ", so listen for " <>
      $oscillatorPresets[presetName]["listen"] <> ".",
    "This run drives the pendulum with gamma " <> SpokenDec[gamma] <> " from a starting angle of " <>
      SpokenAngle[phi0] <> ", so listen for whether the pattern repeats from click to click."];

(* BuildIterateOutroText — one sentence with the detected period, or
   no period up to the largest period that could be tested. *)
BuildIterateOutroText[det_Association] :=
  If[IntegerQ[det["period"]],
    "End of the run: after the transient, the motion repeats " <> SpokenCycles[det["period"]] <> ".",
    "End of the run: no period up to " <> ToString[det["testedUpTo"]] <> " drive cycles was found."];


(* ── Sweep mode ──────────────────────────────────────────────────── *)

SpokenQuantity["phi"]     = "the angle";
SpokenQuantity["phi_dot"] = "the angular velocity";

(* BuildSweepIntroText — preset, gamma range, phi(0), what is played and
   what to listen for, in two sentences. A custom sweep (no preset)
   says so. *)
BuildSweepIntroText[presetName_String, g0_?NumericQ, g1_?NumericQ, phi0_?NumericQ, quantity_String] :=
  If[KeyExistsQ[$sweepPresets, presetName],
    "The " <> $sweepPresets[presetName]["spoken"] <> " sweep raises gamma from " <> SpokenDec[g0] <>
      " to " <> SpokenDec[g1] <> " with the pendulum started at " <> SpokenAngle[phi0] <>
      ", and plays " <> SpokenQuantity[quantity] <> " at each drive maximum as notes. " <>
      "Listen for " <> $sweepPresets[presetName]["listen"] <> ".",
    "This sweep raises gamma from " <> SpokenDec[g0] <> " to " <> SpokenDec[g1] <>
      " with the pendulum started at " <> SpokenAngle[phi0] <> ", and plays " <> SpokenQuantity[quantity] <>
      " at each drive maximum as notes. Listen for the number of notes in each repeating group."];

(* SweepThresholdsFound — the doublings before the first chaos and the
   chaos onset, from the announcement plan: {{"period two", gamma}, ...}. *)
SweepThresholdsFound[plan_List, gammas_List] :=
  Module[{pre = TakeWhile[plan, #["text"] =!= "chaos" &], chaos = SelectFirst[plan, #["text"] === "chaos" &, Missing[]]},
    <|"doublings" -> ({#["period"], gammas[[#["step"]]]} & /@ Select[pre, IntegerQ[#["period"]] &]),
      "chaos" -> If[MissingQ[chaos], Missing[], gammas[[chaos["step"]]]]|>];

(* BuildSweepOutroText — the thresholds found on the sweep's grid. *)
BuildSweepOutroText[th_Association] :=
  Module[{d = th["doublings"], dbl, ch},
    dbl = If[d === {}, "",
      "the period doubled at gamma " <> StringRiffle[SpokenDec[#[[2]]] & /@ d, {"", ", ", ""}] /.
        s_String :> StringReplace[s, RegularExpression[", ([^,]*)$"] -> " and $1"]];
    ch = If[MissingQ[th["chaos"]], "", "chaos began at " <> SpokenDec[th["chaos"]]];
    "End of the sweep: " <> Which[
      dbl =!= "" && ch =!= "", dbl <> ", and " <> ch <> ".",
      dbl =!= "", dbl <> ".",
      ch =!= "", ch <> ".",
      True, "the period did not change in this range."]
  ];
