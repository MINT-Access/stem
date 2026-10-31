(* ========================================================
   oscillator/src/sonify.wl — iterate mode audio

   A continuous tone follows the pendulum, on the pendulum app's
   conventions (stem-core SpatialLayer): pitch linear in the angle
   between sonification.pitch.min_hz and max_hz (220 and 660 Hz), a
   phase-accumulated sine carrier, pan from the bob's horizontal position
   Sin[phi], volume from the speed |phi'| over -24 to 0 dB. One difference:
   the angle is the wrapped phi in (-Pi, Pi] mapped over its whole range
   (-Pi -> min_hz, 0 -> the middle, Pi -> max_hz), not rescaled to the
   run's own minimum and maximum, so a given angle has the same pitch in
   every preset and a roll over the top is heard as a jump between the
   top and bottom of the range.

   Markers: a short click at every drive maximum (t = n T), so a period-2
   motion repeats every second click; at the end of the transient the
   apex marker of stem-core's EventLayer (880 Hz, 40 ms, e^(-8 i / len)
   decay), the same marker the trajectory apps use for an apex.
   ======================================================== *)

$oscillatorClick = <|"freq" -> 2500.0, "seconds" -> 0.004, "amplitude" -> 0.3|>;
$oscillatorTransientMarker = <|"freq" -> 880.0, "seconds" -> 0.040, "amplitude" -> 0.5|>;
$oscillatorVolumeRangeDB = {-24.0, 0.0};

(* MarkerBurst — a decaying sine burst, EventLayer's apex form. *)
MarkerBurst[m_Association, sr_Integer] :=
  Module[{len = Max[1, Round[m["seconds"] * sr]]},
    m["amplitude"] * Table[Sin[2.0 Pi m["freq"] i / sr] Exp[-8.0 i / len], {i, 0, len - 1}]];

(* AddBurst — adds burst into buf (a packed list) at sample start, in place. *)
SetAttributes[AddBurst, HoldFirst];
AddBurst[buf_, burst_List, start_Integer] :=
  Module[{n = Length[buf], last},
    If[1 <= start <= n,
      last = Min[start + Length[burst] - 1, n];
      buf[[start ;; last]] += burst[[1 ;; last - start + 1]]]];

(* AnglePitchHz — the pitch of a (wrapped) angle. *)
AnglePitchHz[phiWrapped_, minHz_?NumericQ, maxHz_?NumericQ] :=
  minHz + (phiWrapped + Pi) / (2.0 Pi) (maxHz - minHz);

(* SonifyIterate — the run's nPeriods drive periods at secondsPerPeriod
   seconds each. Returns <|"leftBuf", "rightBuf", "nSamples",
   "pitchRange" (Hz), "clickTimes" (s into the notes), "markerTime",
   "clicks", "speedMax"|>. *)
SonifyIterate[run_Association, secondsPerPeriod_?NumericQ, transient_Integer,
              minHz_?NumericQ, maxHz_?NumericQ, sr_Integer] :=
  Module[{nP = run["periods"], T = run["T"], nS, tSim, phi, dphi, wrapped, freq, carrier,
          speed, speedMax, volDB, amp, pan, left, right, click, marker, clickTimes, markerTime},
    nS   = Round[nP * secondsPerPeriod * sr];
    tSim = N[Range[0, nS - 1]] / sr * (T / secondsPerPeriod);
    phi  = run["phi"][tSim];
    dphi = run["dphi"][tSim];
    wrapped = WrapAngle[phi];
    freq    = AnglePitchHz[wrapped, minHz, maxHz];
    carrier = Sin[2.0 Pi Accumulate[freq] / sr];
    speed    = Abs[dphi];
    speedMax = Max[speed, 10^-12];
    volDB = Rescale[speed, {0.0, speedMax}, $oscillatorVolumeRangeDB];
    amp   = 10.0^(volDB / 20.0);
    pan   = Sin[phi];                                    (* bob x / L, -1 .. 1 *)
    left  = 0.6 carrier amp Cos[(pan + 1.0) Pi / 4.0];   (* constant-power pan *)
    right = 0.6 carrier amp Sin[(pan + 1.0) Pi / 4.0];

    click  = MarkerBurst[$oscillatorClick, sr];
    marker = MarkerBurst[$oscillatorTransientMarker, sr];
    clickTimes = N[Range[0, nP - 1] * secondsPerPeriod];
    Scan[(AddBurst[left, click, Round[# sr] + 1]; AddBurst[right, click, Round[# sr] + 1]) &, clickTimes];
    markerTime = If[0 < transient < nP, N[transient * secondsPerPeriod], Missing[]];
    If[NumericQ[markerTime],
      AddBurst[left, marker, Round[markerTime sr] + 1]; AddBurst[right, marker, Round[markerTime sr] + 1]];

    <|"leftBuf" -> left, "rightBuf" -> right, "nSamples" -> nS, "pitchRange" -> MinMax[freq],
      "clickTimes" -> clickTimes, "markerTime" -> markerTime, "speedMax" -> speedMax|>
  ];


(* ── Sweep mode ──────────────────────────────────────────────────── *)

(* Dynamical's sweep, so both apps speak one language (stem-core
   notes.wl and bifurcation.wl): at each gamma step the first
   notesPerStep Poincare samples of the attractor become notes of
   noteDuration s (period 1 one pitch, period 2 two alternating pitches,
   a dense cluster in chaos), on the 3-octave minor pentatonic scale over
   the quantity's range; pan from the value, volume from the change from
   the previous note. The markers are dynamical's: 660 Hz (0.08 s) where
   period 2 begins, 440 Hz (0.12 s) where chaos begins, 528 Hz (0.10 s)
   at the first window after it, each at the start of the step the
   sweep announces; here they are placed from the sweep's own detected
   periods (dynamical places its markers at literature values of r).
   Then the spoken period changes ("period two", "chaos", "window,
   period six") of STEMPeriodAnnouncementPlan, mixed by
   STEMMixAnnouncements. *)
$sweepMarkers = <|
  "first_bifurcation" -> <|"freq" -> 660.0, "dur" -> 0.08|>,
  "chaos_onset"       -> <|"freq" -> 440.0, "dur" -> 0.12|>,
  "window"            -> <|"freq" -> 528.0, "dur" -> 0.10|>|>;

(* SweepMarkerSteps — the step of each marker from the announcement plan:
   the first "period two", the first "chaos", the first "window, ...". *)
SweepMarkerSteps[plan_List] :=
  DeleteMissing[<|
    "first_bifurcation" -> SelectFirst[plan, #["text"] === "period two" &, <|"step" -> Missing[]|>]["step"],
    "chaos_onset"       -> SelectFirst[plan, #["text"] === "chaos" &, <|"step" -> Missing[]|>]["step"],
    "window"            -> SelectFirst[plan, StringStartsQ[#["text"], "window"] &, <|"step" -> Missing[]|>]["step"]|>];

SonifySweepDDP[sweep_Association, quantity_String, noteDuration_?NumericQ, notesPerStep_Integer,
               minSteps_Integer, announce_, sr_Integer] :=
  Module[{nSteps = Length[sweep["gammas"]], stepDur = notesPerStep noteDuration, vals, range, x, t, sp,
          left, right, plan, markers, stepTimes, mixed},
    vals  = SweepQuantity[#, quantity] & /@ sweep["samples"];
    range = MinMax[vals];
    If[range[[2]] - range[[1]] < 10^-9, range = range + {-0.5, 0.5}];
    stepTimes = Table[(k - 1) stepDur, {k, nSteps}];
    x  = Flatten[Take[#, UpTo[notesPerStep]] & /@ vals];
    t  = Flatten[Table[stepTimes[[k]] + (j - 1) noteDuration, {k, nSteps}, {j, Min[notesPerStep, Length[vals[[k]]]]}]];
    sp = Flatten[With[{v = Take[#, UpTo[notesPerStep]]}, Abs[v - Prepend[Most[v], First[v]]]] & /@ vals];
    {left, right} = Most[SynthesizeDiscreteNotes[x, sp, t, noteDuration, sr, range]];
    plan = STEMPeriodAnnouncementPlan[sweep["periods"], minSteps];
    markers = SweepMarkerSteps[plan];
    KeyValueMap[({left, right} = OverlayEvent[left, right, $sweepMarkers[#1]["freq"], $sweepMarkers[#1]["dur"],
                   0.7, stepTimes[[#2]], sr]) &, markers];
    mixed = If[TrueQ[announce],
      STEMMixAnnouncements[left, right, plan, stepTimes, sr],
      <|"left" -> left, "right" -> right, "events" -> {}, "dropped" -> {}|>];
    <|"leftBuf" -> mixed["left"], "rightBuf" -> mixed["right"], "range" -> range, "stepDuration" -> stepDur,
      "stepTimes" -> stepTimes, "noteValues" -> x, "noteTimes" -> t, "plan" -> plan,
      "markers" -> markers, "announcements" -> mixed["events"], "dropped" -> mixed["dropped"]|>
  ];
