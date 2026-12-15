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
   880 Hz sine burst (40 ms, e^(-8 i / len) decay) that stem-core's
   EventLayer used for an apex until v1.8; EventLayer's markers are now
   noise clicks, and this one is kept as it was (the talk used it).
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
   "clicks", "speedMax"|>. "CarrierGain" scales the angle tone (not the
   clicks or the marker): a number, or a list of one gain per sample (the
   Poincare layer's ducking); 0 leaves only clicks and marker. With the
   default 1.0 the buffers are those of the angle layer alone, sample for
   sample. "MarkerPeriods" places the end-of-transient marker (default:
   transient). *)
Options[SonifyIterate] = {"CarrierGain" -> 1.0, "MarkerPeriods" -> Automatic};
SonifyIterate[run_Association, secondsPerPeriod_?NumericQ, transient_Integer,
              minHz_?NumericQ, maxHz_?NumericQ, sr_Integer, OptionsPattern[]] :=
  Module[{gain = OptionValue["CarrierGain"], markerPeriods = OptionValue["MarkerPeriods"], nP = run["periods"], T = run["T"], nS, tSim, phi, dphi, wrapped, freq, carrier,
          speed, speedMax, volDB, amp, pan, left, right, click, marker, clickTimes, markerTime},
    nS   = Round[nP * secondsPerPeriod * sr];
    tSim = N[Range[0, nS - 1]] / sr * (T / secondsPerPeriod);
    phi  = run["phi"][tSim];
    dphi = run["dphi"][tSim];
    wrapped = WrapAngle[phi];
    freq    = AnglePitchHz[wrapped, minHz, maxHz];
    carrier = Sin[2.0 Pi Accumulate[freq] / sr];
    If[gain =!= 1.0, carrier = gain carrier];            (* the angle layer's gain (ducking), or 0 *)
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
    If[markerPeriods === Automatic, markerPeriods = transient];
    markerTime = If[0 < markerPeriods < nP, N[markerPeriods * secondsPerPeriod], Missing[]];
    If[NumericQ[markerTime],
      AddBurst[left, marker, Round[markerTime sr] + 1]; AddBurst[right, marker, Round[markerTime sr] + 1]];

    <|"leftBuf" -> left, "rightBuf" -> right, "nSamples" -> nS, "pitchRange" -> MinMax[freq],
      "clickTimes" -> clickTimes, "markerTime" -> markerTime, "speedMax" -> speedMax|>
  ];


(* ── Iterate mode: Poincare note layer ───────────────────────────── *)

(* sonification.oscillator.layer: "angle" (the tone above alone),
   "poincare" (clicks, marker and one note per drive maximum), "both"
   (the angle tone ducked to duckGain while a note plays).

   One note of `seconds` at each drive maximum t = n T from the audible
   transient (simulation.oscillator.transient_periods_audio) to the
   last maximum before the end, pitch from the Poincare sample phi(n T),
   wrapped to (-Pi, Pi] as period detection compares it (mod 2 Pi), mapped
   linearly in pitch over one octave from lowHz: the attractor's smallest
   sample (n >= the detection transient) at lowHz, its largest at 2 lowHz.
   Notes between the audible and the detection transient that fall outside
   that range sit at the octave's edge ("clamped"). If the attractor's
   spread is below the period-detection tolerance, all notes sound at the
   octave's middle (lowHz Sqrt[2]): period 1 is one repeated pitch. The
   spec's 1e-6 for that threshold was raised to the tolerance (0.01 rad)
   because period1 (gamma 1.06) is still converging after 30 periods
   (spread 6e-5), which an octave stretch would play as two pitches. *)
$poincareNote = <|"seconds" -> 0.15, "amplitude" -> 0.3, "harmonics" -> {1.0, 0.35, 0.12},
                  "decayFrac" -> 0.5, "duckGain" -> 0.3, "rampSeconds" -> 0.01|>;
$iterateLayers = {"angle", "poincare", "both"};

(* PoincareNotes — the notes of one run. Returns <|"n" (drive maxima),
   "times" (s into the notes), "phi" (wrapped samples), "u" (0..1 in the
   octave), "freqs" (Hz), "min", "max", "spread", "unison", "clamped",
   "lowHz"|>. *)
PoincareNotes[samples_List, nPeriods_Integer, secondsPerPeriod_?NumericQ, audioTransient_Integer,
              detectTransient_Integer, tol_?NumericQ, lowHz_?NumericQ] :=
  Module[{wrapped = WrapAngle[samples[[All, 3]]], att, lo, hi, spread, unison, ns, phis, u, out},
    att = Drop[wrapped, Min[detectTransient, Length[wrapped] - 1]];
    {lo, hi} = MinMax[att];
    spread = hi - lo;
    unison = spread < tol;
    ns   = Range[Max[0, audioTransient], nPeriods - 1];
    phis = wrapped[[ns + 1]];
    u    = If[unison, ConstantArray[0.5, Length[ns]], (phis - lo) / spread];
    out  = Count[u, x_ /; x < 0 || x > 1];
    u    = Clip[u, {0.0, 1.0}];
    <|"n" -> ns, "times" -> N[ns secondsPerPeriod], "phi" -> phis, "u" -> u, "freqs" -> lowHz 2.0^u,
      "min" -> lo, "max" -> hi, "spread" -> spread, "unison" -> unison, "clamped" -> out, "lowHz" -> N[lowHz]|>
  ];

(* PoincareNoteBuffer — the notes as one mono buffer of nS samples. *)
PoincareNoteBuffer[notes_Association, nS_Integer, sr_Integer] :=
  Module[{buf = ConstantArray[0.0, nS], m = $poincareNote},
    MapThread[AddBurst[buf, StemSynthNote[#1, m["seconds"], m["amplitude"], m["harmonics"], m["decayFrac"], sr],
                       Round[#2 sr] + 1] &, {notes["freqs"], notes["times"]}];
    buf];

(* DuckEnvelope — gain 1 except duckGain from each start for `seconds`,
   with linear ramps of rampSeconds before the start and after the end. *)
DuckEnvelope[starts_List, seconds_?NumericQ, duckGain_?NumericQ, rampSeconds_?NumericQ, nS_Integer, sr_Integer] :=
  Module[{g = ConstantArray[1.0, nS], r = Max[1, Round[rampSeconds sr]], len = Round[seconds sr], a, b},
    Scan[Function[t0,
      a = Round[t0 sr] + 1; b = a + len - 1;
      Do[If[1 <= i <= nS, g[[i]] = Min[g[[i]], 1.0 - (1.0 - duckGain) (i - (a - r)) / r]], {i, a - r, a - 1}];
      g[[Max[1, a] ;; Min[nS, b]]] = duckGain;
      Do[If[1 <= i <= nS, g[[i]] = Min[g[[i]], duckGain + (1.0 - duckGain) (i - b) / r]], {i, b + 1, b + r}]],
      starts];
    g];

(* SonifyIterateLayers — the iterate WAV's notes for one layer. Returns
   SonifyIterate's association plus "layer", "notes" (PoincareNotes, or
   Missing for "angle") and "noteCount". *)
SonifyIterateLayers[run_Association, samples_List, secondsPerPeriod_?NumericQ, transient_Integer,
                    audioTransient_Integer, tol_?NumericQ, minHz_?NumericQ, maxHz_?NumericQ,
                    lowHz_?NumericQ, layer_String, sr_Integer] :=
  Module[{nS = Round[run["periods"] secondsPerPeriod sr], notes, noteBuf, gain, base},
    If[layer === "angle",
      Return[Join[SonifyIterate[run, secondsPerPeriod, transient, minHz, maxHz, sr],
                  <|"layer" -> "angle", "notes" -> Missing["NotPlayed"], "noteCount" -> 0|>], Module]];
    notes   = PoincareNotes[samples, run["periods"], secondsPerPeriod, audioTransient, transient, tol, lowHz];
    noteBuf = PoincareNoteBuffer[notes, nS, sr];
    gain = If[layer === "poincare", 0.0,
      DuckEnvelope[notes["times"], $poincareNote["seconds"], $poincareNote["duckGain"],
                   $poincareNote["rampSeconds"], nS, sr]];
    base = SonifyIterate[run, secondsPerPeriod, transient, minHz, maxHz, sr,
                         "CarrierGain" -> gain, "MarkerPeriods" -> audioTransient];
    Join[base, <|"leftBuf" -> base["leftBuf"] + noteBuf, "rightBuf" -> base["rightBuf"] + noteBuf,
                 "layer" -> layer, "notes" -> notes, "noteCount" -> Length[notes["n"]]|>]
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
   period six") of plan (SweepAnnouncementPlan), mixed by
   STEMMixAnnouncements. *)

(* SweepAnnouncementPlan — the words of a sweep over gammas with these
   detected periods: STEMPeriodAnnouncementPlan (a change counts after
   minSteps steps; inside the chaos only windows of period <= maxWindow),
   then the doubling words moved to the bisected thresholds (anchors,
   CascadeAnchors). Shared by sweep and lyapunov modes. *)
SweepAnnouncementPlan[gammas_List, periods_List, minSteps_Integer, maxWindow_, anchors_Association] :=
  STEMAnchorAnnouncements[STEMPeriodAnnouncementPlan[periods, minSteps, maxWindow], gammas, anchors];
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
               plan_List, announce_, sr_Integer] :=
  Module[{nSteps = Length[sweep["gammas"]], stepDur = notesPerStep noteDuration, vals, range, x, t, sp,
          left, right, markers, stepTimes, mixed},
    vals  = SweepQuantity[#, quantity] & /@ sweep["samples"];
    range = MinMax[vals];
    If[range[[2]] - range[[1]] < 10^-9, range = range + {-0.5, 0.5}];
    stepTimes = Table[(k - 1) stepDur, {k, nSteps}];
    x  = Flatten[Take[#, UpTo[notesPerStep]] & /@ vals];
    t  = Flatten[Table[stepTimes[[k]] + (j - 1) noteDuration, {k, nSteps}, {j, Min[notesPerStep, Length[vals[[k]]]]}]];
    sp = Flatten[With[{v = Take[#, UpTo[notesPerStep]]}, Abs[v - Prepend[Most[v], First[v]]]] & /@ vals];
    {left, right} = Most[SynthesizeDiscreteNotes[x, sp, t, noteDuration, sr, range]];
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


(* ── Divergence mode ─────────────────────────────────────────────── *)

(* As dynamical's divergence mode: the two pendulums in the two channels
   (hard left: started at -Pi/2; hard right: -Pi/2 + delta), the
   separation voice in the centre, a saturation marker once. Each
   pendulum is iterate mode's tone without the pan: pitch from its own
   wrapped angle (AnglePitchHz), volume from its speed over -24..0 dB,
   with the largest speed of the two runs shared, so the channels are
   identical while the pendulums are. The click at every drive maximum
   is in both channels. The separation voice is stem-core's
   STEMSeparationTone (dynamical's): delta at 220 Hz, |delta phi| = Pi two
   octaves higher, linear in Log10 between; it holds at the top once the
   pendulums are a half turn apart, which is where the curve levels off
   (Taylor's footnote: delta phi cannot grow without bound). The
   saturation marker is dynamical's 1320 Hz, 0.12 s, at the first time
   |delta phi| reaches Pi. Below delta the voice falls as far as it rises
   above it: separations below delta^2 / Pi (as many decades under delta
   as Pi is over it) hold at the bottom, 55 Hz, two octaves under 220 Hz
   — dynamical's span at its delta of 1e-6 (floor 1e-12). A fixed floor of
   1e-12 put delta = 1e-3 runs at 6 Hz, below hearing. *)
$divergenceSaturationMarker = <|"freq" -> 1320.0, "dur" -> 0.12|>;
DivergenceSeparationFloor[delta_?NumericQ] := N[delta^2 / Pi];

PendulumTone[run_Association, tSim_List, minHz_?NumericQ, maxHz_?NumericQ, speedMax_?NumericQ, sr_Integer] :=
  Module[{freq = AnglePitchHz[WrapAngle[run["phi"][tSim]], minHz, maxHz], volDB},
    volDB = Rescale[Abs[run["dphi"][tSim]], {0.0, speedMax}, $oscillatorVolumeRangeDB];
    0.6 Sin[2.0 Pi Accumulate[freq] / sr] 10.0^(volDB / 20.0)];

SonifyDivergenceDDP[dr_Association, an_Association, secondsPerPeriod_?NumericQ, minHz_?NumericQ,
                    maxHz_?NumericQ, sr_Integer] :=
  Module[{a = dr["a"], b = dr["b"], nP, T, nS, tSim, speedMax, left, right, click, sep, sepTone, markerTime,
          clickTimes},
    nP = a["periods"]; T = a["T"];
    nS   = Round[nP * secondsPerPeriod * sr];
    tSim = N[Range[0, nS - 1]] / sr * (T / secondsPerPeriod);
    speedMax = Max[Abs[a["dphi"][tSim]], Abs[b["dphi"][tSim]], 10^-12];
    left  = PendulumTone[a, tSim, minHz, maxHz, speedMax, sr];
    right = PendulumTone[b, tSim, minHz, maxHz, speedMax, sr];
    click = MarkerBurst[$oscillatorClick, sr];
    clickTimes = N[Range[0, nP - 1] * secondsPerPeriod];
    Scan[(AddBurst[left, click, Round[# sr] + 1]; AddBurst[right, click, Round[# sr] + 1]) &, clickTimes];
    (* one separation per grid point of DivergenceAnalysis (T / 1000) *)
    sep = an["d"];
    sepTone = STEMSeparationTone[sep, dr["delta"], N[Pi], DivergenceSeparationFloor[dr["delta"]],
      secondsPerPeriod (an["ts"][[2]] - an["ts"][[1]]) / T, nS, sr];
    left  += Sqrt[0.5] sepTone;
    right += Sqrt[0.5] sepTone;
    markerTime = If[NumericQ[an["tPi"]], an["tPi"] / T secondsPerPeriod, Missing[]];
    If[NumericQ[markerTime],
      {left, right} = OverlayEvent[left, right, $divergenceSaturationMarker["freq"], $divergenceSaturationMarker["dur"],
        0.7, markerTime, sr]];
    <|"leftBuf" -> left, "rightBuf" -> right, "nSamples" -> nS, "markerTime" -> markerTime,
      "clickTimes" -> clickTimes, "separationHz" -> MinMax[STEMSeparationHz[sep, dr["delta"], N[Pi], DivergenceSeparationFloor[dr["delta"]]]]|>
  ];


(* ── Lyapunov mode ───────────────────────────────────────────────── *)

(* Dynamical's lyapunov sound (stem-core STEMLyapunovTones): a reference
   tone at refHz (lambda = 0) and the lambda1 tone refHz *
   2^(lambda1 * octavesPerUnit), harmonics 1, 0.25, 0.12, gliding through
   the grid; lambda1 below `floor` sounds at the floor. One grid step
   lasts secondsPerStep (0.64 s, the sweep's 8 x 0.08 s), so a gamma is
   heard at the same time as in sweep mode, and the markers and words are
   sweep mode's (the same plan, the same SweepMarkerSteps). *)
SonifyLyapunovDDP[gammas_List, lambda1_List, floor_?NumericQ, secondsPerStep_?NumericQ, refHz_?NumericQ,
                  octavesPerUnit_?NumericQ, plan_List, announce_, sr_Integer] :=
  Module[{n = Length[gammas], durSec, tones, left, right, stepTimes, markers, mixed},
    durSec = (n - 1) secondsPerStep;
    tones = STEMLyapunovTones[Max[#, floor] & /@ lambda1, durSec, refHz, octavesPerUnit, sr];
    left = tones["mono"]; right = tones["mono"];
    stepTimes = Table[(k - 1) secondsPerStep, {k, n}];
    markers = SweepMarkerSteps[plan];
    KeyValueMap[({left, right} = OverlayEvent[left, right, $sweepMarkers[#1]["freq"], $sweepMarkers[#1]["dur"],
                   0.7, stepTimes[[#2]], sr]) &, markers];
    mixed = If[TrueQ[announce], STEMMixAnnouncements[left, right, plan, stepTimes, sr],
      <|"left" -> left, "right" -> right, "events" -> {}, "dropped" -> {}|>];
    <|"leftBuf" -> mixed["left"], "rightBuf" -> mixed["right"], "stepTimes" -> stepTimes, "stepDuration" -> secondsPerStep,
      "plan" -> plan, "markers" -> markers, "announcements" -> mixed["events"], "dropped" -> mixed["dropped"],
      "toneHzRange" -> MinMax[tones["freq"]], "gainRangeDB" -> 20.0 Log10[MinMax[tones["gain"]]],
      "clearance" -> LyapunovHarmonicClearance[floor, octavesPerUnit]|>
  ];
