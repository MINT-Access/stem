(* ============================================================
   stem-core/sonification.wl
   Three-layer sonification API
   ============================================================ *)

BeginPackage["StemCore`Sonification`"]

(* Public symbols *)
SpatialLayer; MotionLayer; EventLayer;
MixLayers; RenderAudio; SonifyTrajectory;

Begin["`Private`"]

(* ------------------------------------------------------------
   CfgAt — safe nested key-path lookup with default

   Walks cfg["k1"]["k2"]...["kN"] and returns default if any
   level is absent or not an Association.  Replaces the broken
   pattern Lookup[cfg, {"k1","k2","k3"}, default], which returns
   a list of individual top-level lookups rather than a path walk.
   ------------------------------------------------------------ *)

CfgAt[cfg_Association, keys_List, default_] :=
  With[{inner = Fold[Lookup[#1, #2, <||>] &, cfg, Most[keys]]},
    Lookup[inner, Last[keys], default]
  ]


(* ------------------------------------------------------------
   LAYER 1 — Spatial
   Maps position/velocity to stereo pan, pitch, and volume.

   Input: time series of {t, x, y, z, speed} rows
   Output: Association of sample-rate audio arrays
   ------------------------------------------------------------ *)

SpatialLayer[trajectory_?MatrixQ, cfg_Association] := Module[
  {t, x, y, z, speed,
   panRange, pitchRange, volRange, sampleRate, duration,
   panAxis, pitchAxis,
   nSamples, times,
   panArr, pitchArr, volArr},

  (* Unpack trajectory columns: {t, x, y, z, speed} *)
  {t, x, y, z, speed} = Transpose[trajectory];

  panRange   = CfgAt[cfg, {"sonification","spatial","pan_range"},   {-1.0, 1.0}];
  pitchRange = {
    CfgAt[cfg, {"sonification","pitch","min_hz"}, 110],
    CfgAt[cfg, {"sonification","pitch","max_hz"}, 880]};
  volRange   = {
    CfgAt[cfg, {"sonification","volume","min_db"}, -24],
    CfgAt[cfg, {"sonification","volume","max_db"},   0]};
  sampleRate = CfgAt[cfg, {"sonification","sample_rate"}, 44100];
  duration   = CfgAt[cfg, {"sonification","duration"}, Last[t]];

  panAxis   = CfgAt[cfg, {"sonification","spatial","pan_axis"},  "x"];
  pitchAxis = CfgAt[cfg, {"sonification","pitch","axis"},        "y"];

  nSamples = Round[sampleRate * duration];
  times    = Rescale[Range[nSamples], {1, nSamples}, {First[t], Last[t]}];

  (* Interpolate the chosen axes onto the audio sample grid.
     Method->"Spline" (cubic) is not shape-preserving: it can overshoot
     beyond the source data's own min/max between nodes, especially for
     trajectories with sharp curvature changes relative to how densely
     they were sampled (a coarse random walk or a sparsely-recorded
     ODE segment, for instance -- confirmed empirically: a 6-point
     trajectory with one sharp feature overshot by 15-25% of its data
     range in a standalone test). panArr already clipped back to
     panRange for exactly this reason; pitchArr and volArr previously
     did not, meaning pitch could in principle be pushed outside
     [min_hz,max_hz] -- including negative, which Sin[Accumulate[...]]
     evaluates without erroring but which is physically meaningless and
     would sound like a brief, wrong pitch excursion at exactly the
     trajectory's most eventful (highest-curvature) moments. All three
     are now clipped consistently. In practice this rarely bites at the
     sampling densities every app in this repo currently uses (verified
     against lorenz/'s and brownian/'s real output data: sub-1% of
     range even for a rough random walk), but the guard is cheap and
     removes the failure mode entirely rather than relying on every
     caller happening to sample densely enough. *)
  With[
    {panSrc   = Switch[panAxis,   "x", x, "y", y, "z", z, _, x],
     pitchSrc = Switch[pitchAxis, "x", x, "y", y, "z", z, _, y]},

    panArr   = Clip[Rescale[
                 Interpolation[Transpose[{t, panSrc}],   Method -> "Spline"][times],
                 MinMax[panSrc], panRange], panRange];

    pitchArr = Clip[Rescale[
                 Interpolation[Transpose[{t, pitchSrc}], Method -> "Spline"][times],
                 MinMax[pitchSrc], pitchRange], pitchRange];

    (* Volume from speed: fast = louder *)
    volArr   = Clip[Rescale[
                 Interpolation[Transpose[{t, speed}],    Method -> "Spline"][times],
                 MinMax[speed], volRange], volRange]
  ];

  <| "pan"   -> panArr,    (* -1 left … +1 right *)
     "pitch" -> pitchArr,  (* Hz, per sample *)
     "vol"   -> volArr,    (* dB, per sample *)
     "times" -> times,
     "sr"    -> sampleRate |>
]


(* ------------------------------------------------------------
   LAYER 2 — Motion character
   Adds timbre modulations that encode the quality of motion.

   tremolo   — oscillatory / periodic motion
   roughness — chaotic / turbulent motion
   envelope  — damped (decaying amplitude) or driven (sustained)
   ------------------------------------------------------------ *)

MotionLayer[trajectory_?MatrixQ, cfg_Association] := Module[
  {t, x, y, z, speed,
   sr, nSamples, times,
   tremoloRate, tremoloDepth, roughnessDepth,
   lyapunovProxy,  (* local divergence as chaos indicator *)
   periodicity,    (* autocorrelation as periodicity indicator *)
   tremoloArr, roughnessArr, envelopeArr},

  {t, x, y, z, speed} = Transpose[trajectory];
  sr       = CfgAt[cfg, {"sonification","sample_rate"}, 44100];
  nSamples = Round[sr * CfgAt[cfg, {"sonification","duration"}, Last[t]]];
  times    = Rescale[Range[nSamples], {1, nSamples}, {First[t], Last[t]}];

  tremoloRate    = CfgAt[cfg, {"sonification","motion","tremolo_rate_hz"}, 6.0];
  tremoloDepth   = CfgAt[cfg, {"sonification","motion","tremolo_depth"},   0.4];
  roughnessDepth = CfgAt[cfg, {"sonification","motion","noise_depth"},     0.15];

  (* Periodicity: high autocorrelation → strong tremolo *)
  periodicity = With[
    {ac = CorrelationFunction[x, {0, Min[200, Length[x] - 1]}]},
    Abs[Mean[Rest[ac]]]   (* scalar ∈ [0,1] *)
  ];

  (* Chaos proxy: variance of successive speed differences *)
  lyapunovProxy = Clip[
    Variance[Differences[speed]] / (Variance[speed] + $MachineEpsilon),
    {0, 1}];

  (* Tremolo: sinusoidal AM at tremoloRate, scaled by periodicity *)
  tremoloArr = 1.0 - tremoloDepth * periodicity *
    (0.5 + 0.5 * Sin[2 Pi * tremoloRate * times]);

  (* Roughness: white noise scaled by chaos proxy. Draws from the run's
     random stream, which the app's main.wl seeds once from
     simulation.seed (STEMRunSeed); no SeedRandom here. *)
  roughnessArr = 1.0 + roughnessDepth * lyapunovProxy *
    RandomReal[{-1, 1}, nSamples];

  (* Amplitude envelope: shape follows interpolated speed *)
  With[
    {speedInterp = Interpolation[Transpose[{t, speed}], Method -> "Spline"][times]},
    envelopeArr = Rescale[speedInterp, MinMax[speedInterp]]
  ];

  <| "tremolo"     -> tremoloArr,    (* multiplicative AM ∈ (0,1] *)
     "roughness"   -> roughnessArr,  (* multiplicative noise ∈ ~(0.85,1.15) *)
     "envelope"    -> envelopeArr,   (* amplitude shape ∈ [0,1] *)
     "periodicity" -> periodicity,
     "chaosLevel"  -> lyapunovProxy |>
]


(* ------------------------------------------------------------
   LAYER 3 — Events
   Detects discrete moments and synthesises short markers.

   Each event is a {time, type, intensity} triple.
   Types: "apex", "crossing", "approach", "period_double"

   Markers are band-limited noise bursts, not sine tones: every data
   tone in the project is a sine (carriers, notes, partials), so a
   noise click cannot be heard as data, and the markers no longer
   share 880 / 440 Hz with dynamical's, oscillator's and henon's
   bifurcation markers (backlog #47). One octave band per type:
   apex 2.8-5.6 kHz (bright tick), approach 1.4-2.8 kHz, crossing
   0.7-1.4 kHz (duller tock); 40 ms, same decay and intensity as the
   sine bursts they replace (880 / 660 / 440 Hz, other 550 Hz).
   ------------------------------------------------------------ *)

$EventMarkerBands = <|"apex" -> {2800., 5600.}, "approach" -> {1400., 2800.},
                      "crossing" -> {700., 1400.}, "other" -> {1000., 2000.}|>;

(* EventNoiseBurst — one marker burst with the decay envelope,
   scaled to peak 1 (as the sine bursts were). The noise is drawn from a fixed local stream
   (BlockRandom), so it is the same burst every time and the run's
   seeded random stream is untouched. *)
EventNoiseBurst[type_String, burstLen_Integer, sr_Integer] :=
  Module[{band = Lookup[$EventMarkerBands, type, $EventMarkerBands["other"]], pad = 256, noise, shaped},
    (* 201-tap FIR band-pass; pad samples of run-in on each side are cut off *)
    noise  = BlockRandom[SeedRandom[1009]; RandomReal[{-1, 1}, burstLen + 2 pad]];
    shaped = BandpassFilter[noise, 2. Pi band / sr, 201][[pad + 1 ;; pad + burstLen]] *
             Table[Exp[-8. i / burstLen], {i, 0, burstLen - 1}];
    shaped / Max[Abs[shaped]]
  ];

(* EventSample -- the audio sample for trajectory time te: the span
   {t0, t1} stretched over samples 1..nSamples, the inverse of
   SpatialLayer's times = Rescale[Range[nSamples], {1, nSamples}, {t0, t1}].
   Clipped to 1..nSamples. *)
EventSample[te_?NumericQ, {t0_, t1_}, nSamples_Integer] :=
  If[t1 > t0,
    Clip[Round[1 + (te - t0) / (t1 - t0) * (nSamples - 1)], {1, nSamples}],
    1];

(* EventCap -- at most maxEvents events, spread over the sonified span.
   events are {t, type, intensity}; sec[t] gives an event's audio time
   in seconds and spanSec the audio length. Two passes:
   1. The span is cut into maxEvents equal windows; walking them in time
      order, each window keeps its strongest event that lies at least
      minSpacing seconds after the last event kept (equal intensities:
      the one nearest the window's centre).
   2. Windows with no event leave marks unused; each one goes to the
      event farthest from every mark kept so far, provided it is at
      least minSpacing from all of them (equal distances: the stronger).
   So no stretch of the span takes every mark, and fewer than maxEvents
   are kept only when no further event fits the spacing. maxEvents <= 0
   (or not an integer), or no more events than maxEvents, keeps every
   event and ignores minSpacing. Returns the kept events in time order. *)
EventCap[events_List, maxEvents_, minSpacing_, sec_, spanSec_?NumericQ] :=
  Module[{m, sorted, secs, n, win, kept = {}, last = -Infinity, cands, centre, best, gap},
    If[!IntegerQ[maxEvents] || maxEvents <= 0 || Length[events] <= maxEvents,
      Return[SortBy[events, First]]];
    m      = maxEvents;
    sorted = SortBy[events, First];
    secs   = N[sec /@ sorted[[All, 1]]];
    n      = Length[sorted];
    win    = If[spanSec > 0, Clip[Floor[secs / spanSec * m] + 1, {1, m}], ConstantArray[1, n]];
    (* 1. one window per mark, in time order *)
    Do[
      centre = (k - 0.5) spanSec / m;
      cands  = Select[Range[n], win[[#]] == k && secs[[#]] >= last + minSpacing &];
      If[cands =!= {},
        best = First[SortBy[cands, {-sorted[[#, 3]] &, Abs[secs[[#]] - centre] &}]];
        AppendTo[kept, best];
        last = secs[[best]]],
      {k, m}];
    (* 2. unused marks to the events farthest from the marks so far *)
    gap[i_] := If[kept === {}, Infinity, Min[Abs[secs[[i]] - secs[[kept]]]]];
    While[Length[kept] < m,
      cands = Select[Complement[Range[n], kept], gap[#] >= minSpacing &];
      If[cands === {}, Break[]];
      best = First[SortBy[cands, {-gap[#] &, -sorted[[#, 3]] &, # &}]];
      AppendTo[kept, best]];
    sorted[[Sort[kept]]]
  ];

EventLayer[trajectory_?MatrixQ, cfg_Association,
           eventTypes_List : {"apex", "crossing"}] := Module[
  {t, x, y, z, speed,
   sr, duration, nSamples,
   events = {},
   apexTimes, crossTimes,
   detected, maxEvents,
   eventAudio},

  {t, x, y, z, speed} = Transpose[trajectory];
  sr       = CfgAt[cfg, {"sonification","sample_rate"}, 44100];
  duration = CfgAt[cfg, {"sonification","duration"}, Last[t]];
  nSamples = Round[sr * duration];

  (* Apex detection: local maxima of |y| with minimum prominence.
     Table produces Length[t]-2 booleans for indices 2..n-1;
     Pick against t[[2;;-2]] so lengths match. *)
  If[MemberQ[eventTypes, "apex"],
    With[{yAbs = Abs[y]},
      apexTimes = Pick[t[[2 ;; -2]],
        Table[
          yAbs[[i]] > yAbs[[i - 1]] && yAbs[[i]] > yAbs[[i + 1]] &&
          yAbs[[i]] > 0.5 * Max[yAbs],
          {i, 2, Length[t] - 1}], True];
      events = Join[events,
        {#, "apex",
           Rescale[Abs[y[[Nearest[t -> "Index", #][[1]]]]],
                   MinMax[Abs[y]]]} & /@ apexTimes]
    ]
  ];

  (* Approach detection: local minima of the distance d to the origin,
     d = Norm[{x, y, z}] by default, or |column| when the config names
     one (sonification.events.approach_axis: "x", "y" or "z"; asteroids
     uses "y", the miss distance in km). A minimum counts when it is
     strict (lower than each neighbour), or an endpoint lower than its
     one neighbour (a trajectory that closes in until it ends has its
     closest approach at the end), and lies in the closer half of the
     range: d <= Min[d] + 0.5 (Max[d] - Min[d]). Intensity 1 at the
     closest point, falling to 0.5 at the half-range threshold. *)
  If[MemberQ[eventTypes, "approach"],
    Module[{axis = CfgAt[cfg, {"sonification", "events", "approach_axis"}, "xyz"],
            d, n = Length[t], lo, hi, isMin, idx},
      d = Switch[axis, "x", Abs[x], "y", Abs[y], "z", Abs[z],
                 _, Sqrt[x^2 + y^2 + z^2]];
      {lo, hi} = MinMax[d];
      isMin[i_] := Which[
        n == 1, True,
        i == 1, d[[1]] < d[[2]],
        i == n, d[[n]] < d[[n - 1]],
        True,   d[[i]] < d[[i - 1]] && d[[i]] < d[[i + 1]]];
      idx = Select[Range[n], isMin[#] && d[[#]] <= lo + 0.5 (hi - lo) &];
      events = Join[events,
        {t[[#]], "approach",
           If[hi > lo, 1.0 - (d[[#]] - lo) / (hi - lo), 1.0]} & /@ idx]
    ]
  ];

  (* Zero-crossing detection: x passes through origin *)
  If[MemberQ[eventTypes, "crossing"],
    crossTimes = Pick[t[[2 ;;]],
      Negative[x[[;; -2]] * x[[2 ;;]]], True];
    events = Join[events,
      {#, "crossing", 0.6} & /@ crossTimes]
  ];

  (* Density cap: sonification.events.max_events (default 0 = no cap;
     henon 24, brownian 12 in their config.json) and
     sonification.events.min_spacing_seconds (default 0.25): when there
     are more events than the cap, EventCap spreads the marks over the
     whole sonified span -- one window per mark, the strongest event in
     each that is far enough from the previous mark, then any marks left
     over to the events farthest from the rest -- instead of
     keeping the strongest overall, which bunched brownian's marks into
     its farthest excursion. *)
  detected  = events;
  maxEvents = CfgAt[cfg, {"sonification", "events", "max_events"}, 0];
  events    = EventCap[events, maxEvents,
                CfgAt[cfg, {"sonification", "events", "min_spacing_seconds"}, 0.25],
                (EventSample[#, {First[t], Last[t]}, nSamples] - 1) / sr &,
                (nSamples - 1) / sr];
  If[eventTypes =!= {},
    Print["  Events: ", Length[detected], " detected, ", Length[events], " marked."]];

  (* Synthesise marker: a short noise burst for each event, placed the
     way SpatialLayer and MotionLayer place the trajectory: its time
     span First[t]..Last[t] stretched over samples 1..nSamples. (Until
     2026-12-16 an event went to sample t / duration * nSamples, in the
     trajectory's own time, so where the span and the audio differed --
     henon 0..2000 over 10 s -- most events fell past the end and were
     skipped.) A burst that would run past the end is moved back to end
     on the last sample, so an event at the very end of the span (asteroids'
     closest approach, the last point) is heard whole rather than cut
     to one sample. *)
  eventAudio = ConstantArray[0.0, nSamples];
  Do[
    With[
      {evtSample = Max[1, Min[EventSample[ev[[1]], {First[t], Last[t]}, nSamples],
                              nSamples - Round[0.04 * sr] + 1]],
       evtIntens  = ev[[3]],
       burstLen   = Round[0.04 * sr]},   (* 40 ms click *)
      With[{burst = evtIntens * 0.5 * EventNoiseBurst[ev[[2]], burstLen, sr]},
        eventAudio[[
          evtSample ;; Min[evtSample + burstLen - 1, nSamples]]] +=
          burst[[;; Min[burstLen, nSamples - evtSample + 1]]]
      ]
    ],
    {ev, events}
  ];

  <| "audio"    -> eventAudio,
     "events"   -> events,     (* the marked events, in time order *)
     "detected" -> detected,   (* every event found, before the cap *)
     "sr"       -> sr |>
]


(* ------------------------------------------------------------
   MixLayers — combine all three into a stereo WAV-ready array
   Output: {nSamples × 2} matrix (left, right channels)
   ------------------------------------------------------------ *)

MixLayers[spatial_Association, motion_Association,
          events_Association, cfg_Association] := Module[
  {sr, nSamples, t,
   pan, pitch, vol, tremolo, roughness, envelope, evtAudio,
   amp, carrier, leftCh, rightCh},

  sr       = spatial["sr"];
  nSamples = Length[spatial["times"]];
  t        = spatial["times"];

  pan       = spatial["pan"];
  pitch     = spatial["pitch"];
  vol       = spatial["vol"];
  tremolo   = motion["tremolo"];
  roughness = motion["roughness"];
  envelope  = motion["envelope"];
  evtAudio  = events["audio"];

  (* Amplitude from dB volume *)
  amp = 10.0^(vol / 20.0);

  (* Phase-accumulation carrier: variable-pitch sine *)
  carrier = Sin[2 Pi * Accumulate[pitch] / sr];

  (* Apply all modulations *)
  With[{mono = amp * envelope * tremolo * roughness * carrier + evtAudio},

    (* Constant-power pan law *)
    leftCh  = mono * Sqrt[(1.0 - pan) / 2.0];
    rightCh = mono * Sqrt[(1.0 + pan) / 2.0];

    Transpose[{leftCh, rightCh}]   (* nSamples × 2 *)
  ]
]


(* ------------------------------------------------------------
   RenderAudio — write the final WAV file
   ------------------------------------------------------------ *)

RenderAudio[stereoData_?MatrixQ, cfg_Association, outPath_String] :=
  Module[{sr, chanPair, normalized, sound, limiter},
    sr         = CfgAt[cfg, {"sonification","sample_rate"}, 44100];
    (* Was: peak-normalize straight to 1.0 (0 dBFS, no headroom at
       all) -- see stem-core/src/synth.wl's NormalizeToLoudness for
       why target-peak normalization doesn't control perceived
       loudness, and why this codebase now targets integrated
       loudness (LUFS) with a peak ceiling as a safety backstop
       instead. Explicit Global` qualification is required here:
       BeginPackage removes Global` from $ContextPath for the
       duration of this package's body, so a bare reference to a
       Global-context symbol (NormalizeToLoudness, loaded from
       synth.wl as a plain script, not a package) would silently
       resolve to a brand-new, permanently-undefined symbol in this
       package's own Private` context instead -- caught by a real
       run: the bare-symbol version left the WAV unwritten
       (Export::nodta) with no visible error at the call site itself. *)
    chanPair   = Transpose[stereoData];   (* {left, right}, channel-major *)
    (* An app can opt in to the look-ahead peak limiter with the config
       block audio.limiter (enabled, ceiling_dbfs, attack_ms, release_ms,
       optional modes); see stem-core/src/synth.wl LimiterSettings. With
       it off this is exactly the previous call, so output is unchanged. *)
    limiter    = Global`LimiterSettings[cfg];
    normalized = If[limiter === None,
      Global`NormalizeToLoudness[chanPair, -17.0, 0.97, sr],
      Global`LimitedNormalizeToLoudness[chanPair, -17.0, 0.97, sr, limiter]];
    (* Export channel-major {left, right} directly -- NOT Transpose'd back
       to the interleaved {nSamples, 2} shape stereoData arrived in.
       Verified directly: SampledSoundList given the interleaved shape
       fails silently (Export::sndprm, no file written) for any real-
       length buffer (>~1s at 44100 Hz) in this environment, while the
       channel-major shape exports correctly at any length -- and it's
       the same shape ExportAudioBuffer already uses everywhere else in
       this codebase for stereo output, via NormalizeBuffer[{left,right}].
       This is a pre-existing SampledSoundList behavior, not introduced
       by the loudness-normalization change above. *)
    sound      = Sound[SampledSoundList[normalized, sr]];
    Export[outPath, sound, "WAV"];
    outPath
  ]


(* ------------------------------------------------------------
   SonifyTrajectory — single entry point for all apps
   trajectory: matrix with columns {t, x, y, z, speed}
   eventTypes: subset of {"apex","crossing","approach"}
   ------------------------------------------------------------ *)

SonifyTrajectory[trajectory_?MatrixQ, cfg_Association,
                 outPath_String,
                 eventTypes_List : {"apex", "crossing"}] :=
  Module[{sp, mo, ev, stereo},
    sp     = SpatialLayer[trajectory, cfg];
    mo     = MotionLayer[trajectory, cfg];
    ev     = EventLayer[trajectory, cfg, eventTypes];
    stereo = MixLayers[sp, mo, ev, cfg];
    RenderAudio[stereo, cfg, outPath]
  ]

End[]
EndPackage[]
