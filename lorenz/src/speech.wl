(* ========================================================
   lorenz/src/speech.wl — spoken intro and outro of the chaos modes
   (divergence, lyapunov, maxima)

   Narration audio comes from stem-core's STEMSpeakToBuffer, one cached
   sentence at a time through stem-core's SpeakNarration (narration.wl);
   this file holds only the text.

   Conventions (dynamical's): every sentence starts with a capital letter
   and ends with a full stop (stem-core NarrationConventionIssues; the
   tests run it over every preset). The intro says what is heard; the
   outro says what happened and then gives each of the mode's check
   results in one sentence.
   ======================================================== *)

(* SpokenDec — at most d decimals, no trailing zeros, "minus" if negative. *)
SpokenDec[x_?NumericQ, d_Integer: 2] :=
  If[x < 0 && Round[Abs[x] * 10^d] != 0, "minus ", ""] <> FmtDec[Abs[x], d];

(* SpokenSmall — 1e-6 as "one millionth", 1e-9 "one billionth", 1e-3 "one
   thousandth"; other values as "ten to the minus k" or decimals. *)
SpokenSmall[x_?NumericQ] :=
  Which[
    Abs[x - 10^-3] < 10^-15, "one thousandth",
    Abs[x - 10^-6] < 10^-18, "one millionth",
    Abs[x - 10^-9] < 10^-21, "one billionth",
    x > 0 && Abs[Log10[x] - Round[Log10[x]]] < 10^-9 && x < 10^-3, "ten to the minus " <> ToString[-Round[Log10[x]]],
    True, SpokenDec[x, 6]];

(* CheckSentence — "Check 3 passed: ..." or "Check 3 failed: ...". *)
CheckSentence[k_Integer, pass_, text_String] :=
  "Check " <> ToString[k] <> If[TrueQ[pass], " passed: ", " failed: "] <> text;

SpokenOrMissing[x_, d_Integer: 2] := If[NumericQ[x], SpokenDec[x, d], "no value"];


(* ── Divergence mode ─────────────────────────────────────────────── *)

(* With a transient the two solutions are one until t = 0 of the audio:
   the intro says so, and that the right one is then moved. *)
BuildLorenzDivergenceIntroText[presetName_String, rho_?NumericQ, delta_?NumericQ,
                               Optional[transient_?NumericQ, $lorenzDivergenceTransient]] :=
  "The " <> If[KeyExistsQ[$lorenzDivergencePresets, presetName], $lorenzDivergencePresets[presetName]["spoken"] <> " ", ""] <>
  "divergence run follows two solutions of the Lorenz equations at rho " <> SpokenDec[rho] <>
  If[transient > 0,
    ". Both start at one, one, one and run together for " <> SpokenDec[transient, 1] <>
      " time units; then the audio begins, with the right one moved " <> SpokenSmall[delta] <> " higher in z. Listen for ",
    ", the left one started at one, one, one and the right one " <> SpokenSmall[delta] <> " higher in z. Listen for "] <>
  If[KeyExistsQ[$lorenzDivergencePresets, presetName], $lorenzDivergencePresets[presetName]["listen"],
     "whether the two channels drift apart or stay together"] <>
  ", and for the centre tone, which rises as they separate.";

(* lambdaRef: the largest exponent the heard slope is compared with
   (0.9056 at rho = 28; main.wl passes Missing[] at any other rho). *)
BuildLorenzDivergenceOutroText[an_Association, c1_Association, c2_Association, Optional[lambdaRef_, Missing[]]] :=
  "End of the run: " <> Which[
    NumericQ[an["tExceed1"]],
      If[NumericQ[an["slope"]],
        "the separation grew at " <> SpokenDec[an["slope"]] <> " per time unit" <>
          If[NumericQ[lambdaRef], ", against the largest Lyapunov exponent, " <> SpokenDec[lambdaRef] <> ",", ","] <> " ", ""] <>
      If[NumericQ[an["slope"]], "passed one at time ", "the separation passed one at time "] <> SpokenDec[an["tExceed1"], 1] <>
      If[NumericQ[an["tTop"]], " and reached " <> SpokenDec[an["top"], 0] <> ", about the attractor's size, at time " <> SpokenDec[an["tTop"], 1], ""] <> ".",
    True,
      "the separation never reached one, and shrank by " <>
      ToString[Round[Log10[an["maxDistance"] / Max[an["endDistance"], 10^-300]]]] <> " orders of magnitude from its largest."] <>
  " " <> CheckSentence[1, c1["pass"], "at rho 28 the separation of " <> ToString[c1["nPairs"]] <>
    " pairs grows at " <> SpokenOrMissing[c1["mean"]] <> " per time unit on average, against Lorenz's 0.91."] <>
  " " <> CheckSentence[2, c2["pass"], "at rho 20 the separation " <>
    If[c2["end"] < c2["start"], "shrinks", "does not shrink"] <> "."];


(* ── Lyapunov mode ───────────────────────────────────────────────── *)

BuildLorenzLyapunovIntroText[presetName_String, r0_?NumericQ, r1_?NumericQ] :=
  "The " <> If[KeyExistsQ[$lorenzLyapunovPresets, presetName], $lorenzLyapunovPresets[presetName]["spoken"] <> " ", ""] <>
  "Lyapunov sweep raises rho from " <> SpokenDec[r0] <> " to " <> SpokenDec[r1] <>
  ". The steady tone is zero; the gliding tone is the largest Lyapunov exponent, an octave higher for every unit, " <>
  "so it stays below the steady tone while a fixed point attracts and rises above it in chaos.";

BuildLorenzLyapunovOutroText[c3_Association, c4_Association, c5_Association, c6_Association] :=
  "End of the Lyapunov sweep: " <>
  If[NumericQ[c6["firstAbove"]],
    "the largest exponent first rose above zero at rho " <> SpokenDec[c6["firstAbove"]] <>
      ", against the Hopf value " <> SpokenDec[c6["hopf"]] <> ".",
    "the largest exponent never rose above zero."] <>
  " " <> CheckSentence[3, c3["pass"], "the three exponents add up to " <> SpokenDec[c3["reference"], 3] <>
    " at every rho, within " <> If[c3["pass"], "one thousandth", SpokenDec[c3["worst"], 4]] <> "."] <>
  " " <> CheckSentence[4, c4["pass"], "below rho one the exponents " <>
    If[TrueQ[c4["pass"]], "equal", "differ from"] <> " the eigenvalues at the origin."] <>
  " " <> CheckSentence[5, c5["pass"], "at rho 28 the largest exponent is " <> SpokenDec[c5["lambda1"], 3] <>
    " and the second is " <> SpokenDec[c5["lambda2"], 3] <> "."] <>
  " " <> CheckSentence[6, c6["pass"], "the largest exponent is " <>
    If[AllTrue[c6["transientChaos"], #["fixedPoint"] <= 0 &], "not positive", "positive"] <>
    " at the stable fixed points and " <> If[c6["lambda28"] > 0, "positive", "not positive"] <> " at rho 28."];


(* ── Maxima mode ─────────────────────────────────────────────────── *)

BuildLorenzMaximaIntroText[rho_?NumericQ, notesPerSecond_?NumericQ, nNotes_Integer] :=
  "The Lorenz map at rho " <> SpokenDec[rho] <> ": each note is one maximum of z, " <> ToString[nNotes] <>
  " of them in the order they occur, a higher maximum higher in pitch and further right. " <>
  "A click marks every note that has crossed the cusp of the map.";

BuildLorenzMaximaOutroText[c7_Association, c8_Association, c9_Association, c10_Association] :=
  "End of the run: each maximum followed from the one before, as the points of the map lie on one curve." <>
  " " <> CheckSentence[7, c7["pass"], "there are " <> SpokenDec[c7["rate"], 2] <> " maxima per time unit, against 1.3."] <>
  " " <> CheckSentence[8, c8["pass"], "away from the cusp the points lie within " <> SpokenDec[c8["worst"], 2] <> " of one curve."] <>
  " " <> CheckSentence[9, c9["pass"], "the curve is steeper than one in " <> ToString[c9["count"]] <> " of " <>
    ToString[c9["nOccupied"]] <> " bins."] <>
  " " <> CheckSentence[10, c10["pass"], "the cusp lies at " <> SpokenDec[c10["cusp"], 1] <> "."];
