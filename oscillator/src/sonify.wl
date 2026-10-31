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
