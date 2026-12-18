(* ========================================================
   stem-core/src/bifurcation.wl — Periods, thresholds and spoken
   period changes for bifurcation sweeps

   Shared by dynamical/ (logistic map, sweep over r) and oscillator/
   (driven damped pendulum, sweep over gamma). Nothing here knows the
   model: a sweep is a list of parameter values and, at each, a list of
   samples on the attractor.

   Public:
     STEMSequencePeriod[samples, tol, maxPeriod, dist]
         smallest k with samples n and n + k within tol for every n
     STEMBisectThreshold[test, lo, hi, width]
         bisection on a test that is False below a threshold, True above
     STEMPeriodName[period]           "period 2", "no period"
     STEMStablePeriods[periods, minSteps]
         the period sequence with runs shorter than minSteps marked
         unsettled (Missing["Unsettled"])
     STEMPeriodIntervals[params, periods]
         consecutive steps of one period as <|"from", "to", "period", "steps"|>
     STEMPeriodAnnouncementPlan[periods, minSteps, maxWindowPeriod]
         where a sweep says "period two", "chaos", "window, period six"
     STEMAnchorAnnouncements[plan, params, anchors]
         the doubling words moved to known thresholds
     STEMMixAnnouncements[left, right, plan, stepTimes, sr, opts]
         those words spoken into the sweep's buffers
     STEMLyapunovSpectrum[step, x0, n, dt, "Frame" -> Q0]
         Lyapunov exponents by Benettin's method (QR renormalisation)

   Requires: narration.wl (SpeakNarration)
   ======================================================== *)


(* ── Period detection ─────────────────────────────────────────── *)

(* STEMSequencePeriod — samples is a list of numbers or of vectors
   (e.g. {phi, phi'}), all after the transient. The period is the smallest
   k for which dist[samples n + k, samples n] < tol for every n. dist acts
   on two equal-length lists of samples and returns the list of
   distances; the default is the largest absolute component difference.
   A k is tested only when there are at least k comparisons (2 k
   samples), so the largest k tested is Min[maxPeriod, Floor[m / 2]].
   Returns <|"period" (Integer or Missing["NoPeriod"]), "residual" (the
   largest distance for that k), "testedUpTo", "samples" (m),
   "deviations" (per k)|>. *)
STEMSequenceDistance[a_List, b_List] :=
  If[ArrayDepth[a] == 1, Abs[a - b], Max /@ Abs[a - b]];

STEMSequencePeriod[samples_List, tol_?NumericQ, maxPeriod_Integer,
                   Optional[dist_, STEMSequenceDistance]] :=
  Module[{m = Length[samples], kMax, devs, k},
    kMax = Min[maxPeriod, Floor[m / 2]];
    devs = Table[Max[dist[samples[[kk + 1 ;;]], samples[[;; m - kk]]]], {kk, 1, kMax}];
    k = SelectFirst[Range[kMax], devs[[#]] < tol &, Missing["NoPeriod"]];
    <|"period" -> k, "residual" -> If[IntegerQ[k], devs[[k]], Missing[]],
      "testedUpTo" -> kMax, "samples" -> m, "deviations" -> devs|>
  ];


(* ── Threshold bisection ──────────────────────────────────────── *)

(* STEMBisectThreshold — test[x] is False below the threshold, True
   above it, or a Missing[...] that stops the bisection (it is returned).
   test may keep state between calls (e.g. a Newton seed taken from the
   last False point): it is called on lo, then hi, then each midpoint in
   order. The bracket must give False at lo and True at hi, otherwise
   Missing["BadBracket", "lower end" | "upper end", x]. Bisects until
   hi - lo <= width. Returns <|"value" (the midpoint), "halfWidth",
   "bisections", "lo", "hi"|>. *)
STEMBisectThreshold[test_, lo0_?NumericQ, hi0_?NumericQ, width_?NumericQ] :=
  Module[{lo = N[lo0], hi = N[hi0], r, mid, n = 0},
    r = test[lo];
    If[MissingQ[r], Return[r]];
    If[r =!= False, Return[Missing["BadBracket", "lower end", lo]]];
    r = test[hi];
    If[MissingQ[r], Return[r]];
    If[r =!= True, Return[Missing["BadBracket", "upper end", hi]]];
    While[hi - lo > width,
      mid = (lo + hi) / 2.0;
      r = test[mid];
      If[MissingQ[r], Return[r]];
      If[TrueQ[r], hi = mid, lo = mid];
      n++];
    <|"value" -> (lo + hi) / 2.0, "halfWidth" -> (hi - lo) / 2.0, "bisections" -> n,
      "lo" -> lo, "hi" -> hi|>
  ];


(* ── Period sequences ─────────────────────────────────────────── *)

(* STEMPeriodName — "period 2" for an integer, "no period" otherwise. *)
STEMPeriodName[p_Integer] := "period " <> ToString[p];
STEMPeriodName[_] := "no period";

(* STEMPeriodKey — the period as an Integer, or "none" for any Missing,
   so that two steps without a period compare equal. *)
STEMPeriodKey[p_Integer] := p;
STEMPeriodKey[_] := "none";

(* STEMStablePeriods — the period at each step, with every run of equal
   periods shorter than minSteps replaced by Missing["Unsettled"]. A run
   that short is a step or two near a threshold where the transient has
   not died away, or a narrow window the grid barely touches. *)
STEMStablePeriods[periods_List, minSteps_Integer] :=
  Flatten[Map[If[Length[#] >= minSteps, #, ConstantArray[Missing["Unsettled"], Length[#]]] &,
    SplitBy[periods, STEMPeriodKey]], 1];

(* STEMPeriodIntervals — consecutive steps of the same period, in order:
   <|"from" (first parameter), "to" (last parameter), "period", "steps"|>.
   Missing["Unsettled"] steps form their own intervals. *)
STEMPeriodIntervals[params_List, periods_List] :=
  Module[{runs = SplitBy[Transpose[{params, periods}], Replace[#[[2]], {k_Integer :> k, Missing[w_, ___] :> w}] &]},
    Map[<|"from" -> #[[1, 1]], "to" -> #[[-1, 1]], "period" -> #[[1, 2]], "steps" -> Length[#]|> &, runs]
  ];


(* ── Spoken period changes ────────────────────────────────────── *)

(* STEMPeriodAnnouncementPlan — the spoken period changes of a sweep.
   periods holds the detected period at each step (Integer, or a Missing
   for none). A change is announced at the first step of every run of at
   least minSteps equal periods that differs from the period last
   announced (the sweep's first run is the starting point and is not
   announced; the intro describes it). The words: "chaos" for no period;
   "period two" for a period before the first chaos; "window, period
   six" for a period after it (a window of order inside the chaos).
   maxWindowPeriod (default Infinity): after the first chaos, a window of
   a longer period is not a change at all — it counts as part of the
   chaos, so neither it nor the "chaos" after it is spoken.
   Returns a list of <|"step", "period", "text"|>. *)
STEMPeriodAnnouncementPlan[periods_List, minSteps_Integer, Optional[maxWindowPeriod_, Infinity]] :=
  Module[{runs, start = 1, current, seenChaos = False, plan = {}, key, text},
    runs = SplitBy[periods, STEMPeriodKey];
    current = None;
    Do[
      key = STEMPeriodKey[First[run]];
      If[seenChaos && IntegerQ[key] && key > maxWindowPeriod, key = "none"];
      If[Length[run] >= minSteps && key =!= current,
        If[current =!= None,
          text = Which[
            key === "none", "chaos",
            seenChaos,      "window, period " <> IntegerName[key],
            True,           "period " <> IntegerName[key]];
          AppendTo[plan, <|"step" -> start, "period" -> First[run], "text" -> text|>]];
        current = key;
        If[key === "none", seenChaos = True]];
      start += Length[run],
      {run, runs}];
    plan
  ];

(* STEMAnchorAnnouncements — moves words of a plan to known thresholds.
   anchors maps a word to a parameter value, e.g. <|"period two" -> 3.0,
   "period four" -> 1 + Sqrt[6], "chaos" -> 3.5699|>: the first entry
   with that word moves to the first grid step at or past the value
   (params ascending). A word the plan does not hold is not added, and a
   value outside the grid moves nothing. Every entry gets "detectedStep"
   (where the grid first showed it) and "anchored" (True if moved by an
   anchor); the plan is returned in step order. Windows are never
   anchored: their place is wherever the grid finds them. *)
STEMAnchorAnnouncements[plan_List, params_List, anchors_Association] :=
  Module[{out = Map[Join[#, <|"detectedStep" -> #["step"], "anchored" -> False|>] &, plan], i, k},
    KeyValueMap[Function[{word, value},
      i = FirstPosition[out[[All, "text"]], word, {Missing[]}][[1]];
      k = FirstPosition[params, x_ /; x >= value, {Missing[]}, {1}][[1]];
      If[IntegerQ[i] && IntegerQ[k] && value >= First[params],
        out[[i]] = Join[out[[i]], <|"step" -> k, "anchored" -> True, "anchorValue" -> value|>]]], anchors];
    SortBy[out, #["step"] &]
  ];

(* STEMAnnouncementSentence — "window, period six" -> "Window, period six."
   (the narration convention: a capital letter and a full stop). *)
STEMAnnouncementSentence[text_String] := Capitalize[text] <> ".";

(* STEMMixAnnouncements — speaks each planned announcement into the
   sweep's stereo buffers, centred, at stepTimes[[step]] + "Delay" (s;
   after the step's accent tone). The notes are ducked to "Duck" (a gain)
   while a word is spoken, with "Ramp" s ramps. An announcement never
   starts before the previous one ends plus "Gap" s; it is moved later
   instead, and dropped when that would put it past the end of the
   buffers. Speech goes through SpeakNarration (one cached sentence each,
   normalised to 0.95 peak) and is mixed at "Gain".
   Returns <|"left", "right", "events" -> {<|"step", "text", "time",
   "duration", "moved"|>...}, "dropped" -> {texts}|>. *)
Options[STEMMixAnnouncements] = {"Delay" -> 0.15, "Gap" -> 0.15, "Gain" -> 1.0,
                                 "Duck" -> 0.35, "Ramp" -> 0.02};
STEMMixAnnouncements[left_List, right_List, plan_List, stepTimes_List, sr_Integer,
                     OptionsPattern[]] :=
  Module[{n = Length[left], env, l = left, r = right, free = 0.0, events = {}, dropped = {},
          buf, t, len, i0, i1, rampN, gain = OptionValue["Gain"], duck = OptionValue["Duck"]},
    env = ConstantArray[1.0, n];
    rampN = Max[1, Round[OptionValue["Ramp"] * sr]];
    Do[
      buf = SpeakNarration[STEMAnnouncementSentence[a["text"]], sr];
      If[Length[buf] == 0, AppendTo[dropped, a["text"]]; Continue[]];
      t = Max[stepTimes[[a["step"]]] + OptionValue["Delay"], free];
      len = Length[buf];
      i0 = Round[t * sr] + 1; i1 = i0 + len - 1;
      If[i1 > n, AppendTo[dropped, a["text"]]; Continue[]];
      (* duck: down over rampN samples before i0, back up over rampN after i1 *)
      env[[i0 ;; i1]] = duck;
      Do[With[{j = i0 - rampN + q - 1}, If[1 <= j < i0, env[[j]] = Min[env[[j]], 1.0 - (1.0 - duck) q / rampN]]], {q, rampN}];
      Do[With[{j = i1 + q}, If[j <= n, env[[j]] = Min[env[[j]], duck + (1.0 - duck) q / rampN]]], {q, rampN}];
      AppendTo[events, <|"step" -> a["step"], "text" -> a["text"], "time" -> t, "duration" -> N[len / sr],
                         "moved" -> t - (stepTimes[[a["step"]]] + OptionValue["Delay"])|>];
      free = t + len / sr + OptionValue["Gap"],
      {a, plan}];
    l = l * env; r = r * env;
    Scan[Function[e,
      With[{b = SpeakNarration[STEMAnnouncementSentence[e["text"]], sr], s = Round[e["time"] * sr] + 1},
        l[[s ;; s + Length[b] - 1]] += gain Sqrt[0.5] b;
        r[[s ;; s + Length[b] - 1]] += gain Sqrt[0.5] b]], events];
    <|"left" -> l, "right" -> r, "events" -> events, "dropped" -> dropped|>
  ];


(* ── Lyapunov spectrum (Benettin) ─────────────────────────────── *)

(* STEMLyapunovSpectrum — the Lyapunov exponents of a map or flow by the
   standard Benettin method. step[x] returns {xNext, J}: the state one
   step of length dt later and the Jacobian of that step (for a flow, the
   variational matrix integrated over dt). The tangent vectors start as
   the identity; after each step they are mapped by J and orthonormalised
   (QR, i.e. Gram-Schmidt), the logs of |R_ii| are accumulated, and the
   sums divided by n dt. Model-agnostic and for any dimension: the tests
   run it on constant 2x2 (oscillator) and 3x3 (lorenz) matrices. Returns
   <|"exponents" (largest first), "state" (the final x), "sumLogDet" (the
   accumulated Log|det J|, so exponents summing to sumLogDet / (n dt) is
   the Gram-Schmidt bookkeeping), "frame" (the final orthonormal tangent
   vectors, as columns)|>.

   Option "Frame" (default Automatic, the identity): the tangent vectors
   to start from, as the columns of an orthogonal matrix. Pass the
   "frame" of a first call over the transient, so the averaging starts
   from vectors that have already turned into the expanding directions.
   This matters where the identity is special: at the origin of the
   Lorenz system (rho < 1) the z axis and the x-y plane are both
   invariant, so the second vector stays in the plane (rate -10.9 at rho
   = 0.9) until rounding error lets it fall onto the z axis (-2.67), and
   the averages mix the two rates (measured: 0.012 off after 1000 time
   units at rho = 0.9, 0.2 off at rho = 0). With the default the result
   is what it was before the option existed. *)
Options[STEMLyapunovSpectrum] = {"Frame" -> Automatic};
STEMLyapunovSpectrum[step_, x0_List, n_Integer, dt_?NumericQ, OptionsPattern[]] :=
  Module[{x = N[x0], d, Q, s, sd = 0.0, xj, q, r, sg, frame = OptionValue["Frame"]},
    d = Length[x0]; s = ConstantArray[0.0, d];
    Q = If[MatrixQ[frame, NumericQ] && Dimensions[frame] === {d, d}, N[frame],
      IdentityMatrix[d, WorkingPrecision -> MachinePrecision]];
    Do[
      xj = step[x];
      {q, r} = QRDecomposition[xj[[2]] . Q];   (* q holds the orthonormal vectors as rows *)
      sg = Sign[Diagonal[r]] /. 0 -> 1;
      s += Log[Abs[Diagonal[r]]];
      sd += Log[Abs[Det[xj[[2]]]]];
      Q = Transpose[q] . DiagonalMatrix[sg];
      x = xj[[1]],
      {n}];
    <|"exponents" -> Reverse[Sort[s / (n dt)]], "state" -> x, "sumLogDet" -> sd / (n dt), "frame" -> Q|>
  ];
