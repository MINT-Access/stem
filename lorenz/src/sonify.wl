(* ========================================================
   src/sonify.wl — Sonification via stem-core SonifyTrajectory

   The {t, x, y, z} solution is augmented with an
   instantaneous speed column computed via finite differences.
   This approach is attractor-agnostic and works for both
   Lorenz and Rössler (dt=0.005 gives sub-0.01% error).

   Column layout for SonifyTrajectory: {t, x, y, z, speed}

   Event type: "apex"
     Local maxima of |y| correlate with the trajectory
     crossing between the two wings (Lorenz) or completing
     a spiral cycle (Rössler).
   ======================================================== *)

ExportSonification[solution_List, params_Association,
                   cfg_Association, filePath_String] :=
  Module[{dt, vx, vy, vz, speeds, trajectory, trajDuration, cfgWithDuration},

    (* Generic speed via finite differences — works for any 3D attractor *)
    dt     = solution[[2, 1]] - solution[[1, 1]];
    vx     = Differences[solution[[All, 2]]] / dt;
    vy     = Differences[solution[[All, 3]]] / dt;
    vz     = Differences[solution[[All, 4]]] / dt;
    speeds = Append[Sqrt[vx^2 + vy^2 + vz^2],
                    Last[Sqrt[vx^2 + vy^2 + vz^2]]];

    trajectory = N[MapThread[
      {#1[[1]], #1[[2]], #1[[3]], #1[[4]], #2} &,
      {solution, speeds}
    ]];

    trajDuration    = solution[[-1, 1]];
    cfgWithDuration = DeepMerge[cfg,
      <| "sonification" -> <| "duration" -> trajDuration |> |>];

    EnsureDir[filePath];
    Print["  Trajectory: ", Length[trajectory], " samples, ",
      FmtN[trajDuration, 4], " s"];

    SonifyTrajectory[trajectory, cfgWithDuration, filePath, {"apex"}]
  ]


(* ════════════════════════════════════════════════════════════════
   Chaos modes: divergence, lyapunov, maxima

   The sounds are the ones dynamical/ and oscillator/ use for their
   modes of the same names (stem-core tones.wl, notes.wl,
   bifurcation.wl), so the three apps speak one language.
   ════════════════════════════════════════════════════════════════ *)

(* ── Divergence mode ─────────────────────────────────────────────── *)

(* Trajectory A (from the point reached after the transient) hard left,
   trajectory B (delta higher in z) hard right, each with lorenz
   mode's pitch mapping (stem-core SpatialLayer as lorenz mode sets it):
   pitch linear in y between sonification.pitch.min_hz and max_hz (80 and
   1200 Hz), volume from the speed over -24..0 dB. The y range and the
   speed range are those of both trajectories together, so the channels
   are identical while the trajectories are. The separation voice in the
   centre is stem-core's STEMSeparationTone (dynamical's and
   oscillator's): the logarithm of the Euclidean distance, delta at 220
   Hz, `top` (20, about the attractor's size) two octaves higher at 880
   Hz, holding there; below delta it falls as far as it rises above it,
   to 55 Hz at delta^2 / top. The saturation marker is the other apps'
   1320 Hz, 0.12 s, at the first time the distance exceeds `top`. *)
$lorenzSaturationMarker = <|"freq" -> 1320.0, "dur" -> 0.12|>;
$lorenzVolumeRangeDB    = {-24.0, 0.0};

LorenzSeparationFloor[delta_?NumericQ, top_?NumericQ] := N[delta^2 / top];

(* LorenzVoice — one trajectory's tone at simulation times tSim. *)
LorenzVoice[xyz_List, speed_List, yRange_List, speedRange_List, minHz_?NumericQ, maxHz_?NumericQ, sr_Integer] :=
  Module[{freq, volDB},
    freq  = Clip[Rescale[xyz[[2]], yRange, {minHz, maxHz}], {minHz, maxHz}];
    volDB = Clip[Rescale[speed, speedRange, $lorenzVolumeRangeDB], $lorenzVolumeRangeDB];
    0.6 Sin[2.0 Pi Accumulate[freq] / sr] 10.0^(volDB / 20.0)];

SonifyLorenzDivergence[pair_Association, an_Association, secondsPerUnit_?NumericQ, minHz_?NumericQ,
                       maxHz_?NumericQ, sr_Integer] :=
  Module[{p = pair["params"], tEnd = pair["tEnd"], top = an["top"], nS, tSim, a, b, sa, sb, yRange, spRange,
          left, right, floor, sepTone, markerTime},
    nS   = Round[tEnd * secondsPerUnit * sr];
    tSim = N[Range[0, nS - 1]] / sr / secondsPerUnit;
    a = Through[pair["a"][tSim]]; b = Through[pair["b"][tSim]];
    sa = LorenzSpeedAt[p, a[[1]], a[[2]], a[[3]]]; sb = LorenzSpeedAt[p, b[[1]], b[[2]], b[[3]]];
    yRange  = MinMax[{a[[2]], b[[2]]}];
    If[yRange[[2]] - yRange[[1]] < 10^-9, yRange = yRange + {-0.5, 0.5}];
    spRange = MinMax[{sa, sb}];
    If[spRange[[2]] - spRange[[1]] < 10^-9, spRange = spRange + {-0.5, 0.5}];
    left  = LorenzVoice[a, sa, yRange, spRange, minHz, maxHz, sr];
    right = LorenzVoice[b, sb, yRange, spRange, minHz, maxHz, sr];
    floor = LorenzSeparationFloor[pair["delta"], top];
    (* one separation per grid point of LorenzPairAnalysis (0.005 time units) *)
    sepTone = STEMSeparationTone[an["d"], pair["delta"], top, floor,
      secondsPerUnit (an["ts"][[2]] - an["ts"][[1]]), nS, sr];
    left  += Sqrt[0.5] sepTone;
    right += Sqrt[0.5] sepTone;
    markerTime = If[NumericQ[an["tTop"]], an["tTop"] secondsPerUnit, Missing["NotReached"]];
    If[NumericQ[markerTime],
      {left, right} = OverlayEvent[left, right, $lorenzSaturationMarker["freq"], $lorenzSaturationMarker["dur"],
        0.7, markerTime, sr]];
    <|"leftBuf" -> left, "rightBuf" -> right, "nSamples" -> nS, "markerTime" -> markerTime,
      "yRange" -> yRange, "speedRange" -> spRange, "floor" -> floor,
      "separationHz" -> MinMax[STEMSeparationHz[an["d"], pair["delta"], top, floor]]|>
  ];


(* ── Lyapunov mode ───────────────────────────────────────────────── *)

(* dynamical's lyapunov sound (stem-core STEMLyapunovTones): a reference
   tone at refHz (lambda = 0) and the lambda1 tone refHz * 2^(lambda1 *
   octavesPerUnit), gliding through the grid; lambda1 below `floor`
   sounds at the floor. Three words, each with a marker:
   - the two bifurcations of the fixed points, at their exact values of
     rho (as dynamical places its markers), each at the first grid step
     at or past the value, both with the 660 Hz marker of the other apps'
     first bifurcation: rho = 1, the pitchfork ("fixed point exchange"),
     and rho_H = 24.7368, the Hopf bifurcation ("fixed points lose
     stability");
   - "chaos", with the other apps' 440 Hz chaos marker, where the tone
     itself says so: the first grid step at which the sweep's lambda1
     exceeds 0.01 (LorenzFirstChaosStep). From (1, 1, 1) that is rho =
     23.8, below rho_H, because the run is still in transient chaos
     there (check 6). Until task 2 the word sat at rho_H, 2 s (sweep) or
     3.8 s (talk) after the tone had jumped. *)
$lorenzSweepMarkers = <|
  "fixed_point_exchange" -> <|"freq" -> 660.0, "dur" -> 0.08, "text" -> "fixed point exchange"|>,
  "chaos_onset"          -> <|"freq" -> 440.0, "dur" -> 0.12, "text" -> "chaos"|>,
  "hopf"                 -> <|"freq" -> 660.0, "dur" -> 0.08, "text" -> "fixed points lose stability"|>|>;

(* LorenzAnnouncementPlan — the words of a sweep, in the order of their
   steps: <|"step", "text", "key", "value"|>. "value" is the rho the word
   belongs to: 1, the grid rho of the first step with lambda1 > 0.01,
   and rho_H. A bifurcation outside the grid has no word; neither has
   "chaos" when lambda1 never exceeds 0.01. *)
LorenzAnnouncementPlan[rhos_List, lambda1_List] :=
  Module[{atValue, iChaos = LorenzFirstChaosStep[lambda1], entries},
    atValue[key_, v_] :=
      If[First[rhos] - 10^-9 <= v <= Last[rhos] + 10^-9,
        <|"step" -> FirstPosition[rhos, r_ /; r >= v - 10^-9, {Length[rhos]}, {1}][[1]],
          "text" -> $lorenzSweepMarkers[key]["text"], "key" -> key, "value" -> v|>,
        Missing[]];
    entries = {atValue["fixed_point_exchange", 1.0],
      If[IntegerQ[iChaos],
        <|"step" -> iChaos, "text" -> $lorenzSweepMarkers["chaos_onset"]["text"], "key" -> "chaos_onset",
          "value" -> rhos[[iChaos]]|>, Missing[]],
      atValue["hopf", LorenzHopfRho[LorenzChaosParams[28.0]]]};
    SortBy[DeleteMissing[entries], {#["step"] &}]   (* list form: equal steps keep this order *)
  ];

SonifyLorenzLyapunov[rhos_List, lambda1_List, floor_?NumericQ, secondsPerStep_?NumericQ, refHz_?NumericQ,
                     octavesPerUnit_?NumericQ, plan_List, announce_, sr_Integer] :=
  Module[{n = Length[rhos], durSec, tones, left, right, stepTimes, mixed},
    durSec = (n - 1) secondsPerStep;
    tones = STEMLyapunovTones[Max[#, floor] & /@ lambda1, durSec, refHz, octavesPerUnit, sr];
    left = tones["mono"]; right = tones["mono"];
    stepTimes = Table[(k - 1) secondsPerStep, {k, n}];
    Scan[({left, right} = OverlayEvent[left, right, $lorenzSweepMarkers[#["key"]]["freq"],
            $lorenzSweepMarkers[#["key"]]["dur"], 0.7, stepTimes[[#["step"]]], sr]) &, plan];
    mixed = If[TrueQ[announce], STEMMixAnnouncements[left, right, plan, stepTimes, sr],
      <|"left" -> left, "right" -> right, "events" -> {}, "dropped" -> {}|>];
    <|"leftBuf" -> mixed["left"], "rightBuf" -> mixed["right"], "stepTimes" -> stepTimes,
      "stepDuration" -> secondsPerStep, "plan" -> plan, "announcements" -> mixed["events"],
      "dropped" -> mixed["dropped"], "toneHzRange" -> MinMax[tones["freq"]],
      "gainRangeDB" -> 20.0 Log10[MinMax[tones["gain"]]],
      "clearance" -> LyapunovHarmonicClearance[floor, octavesPerUnit]|>
  ];


(* ── Maxima mode (the Lorenz map) ────────────────────────────────── *)

(* dynamical's iterate convention, one note per maximum z_n at a fixed
   rate: the note of stem-core SynthesizeDiscreteNotes (harmonics 1 and
   0.25, decay 0.35, pan from the value, volume from the change since
   the previous note). The volume runs over 0.35..0.80 instead of that
   function's 0.25..0.95: with the wider range the loudest notes set the
   peak and the WAV stopped at -17.8 LUFS, short of the -17 target. The pitch is not that function's
   three-octave pentatonic scale but continuous over two octaves: the
   smallest maximum at lowHz, the largest at 4 lowHz, linear in pitch,
   so the map's curve is heard without steps. A click (2.5 kHz, 6 ms)
   starts every note whose z_n lies on the other side of the cusp from
   the note before: those are the changes of branch of the map. *)
$lorenzCuspClick = <|"freq" -> 2500.0, "seconds" -> 0.006, "amplitude" -> 0.35|>;

LorenzMapPitchHz[z_, {lo_, hi_}, lowHz_?NumericQ] := lowHz 2.0^(2.0 (z - lo) / (hi - lo));

SonifyLorenzMap[zm_List, cusp_?NumericQ, notesPerSecond_?NumericQ, lowHz_?NumericQ, sr_Integer] :=
  Module[{n = Length[zm], noteDur = 1.0 / notesPerSecond, range = MinMax[zm], times, freqs, change, cMax,
          crossed, nS, left, right, click, len, mono, start, pan, amp, m},
    If[range[[2]] - range[[1]] < 10^-9, range = range + {-0.5, 0.5}];
    times  = N[Range[0, n - 1]] noteDur;
    freqs  = LorenzMapPitchHz[zm, range, lowHz];
    change = Prepend[Abs[Differences[zm]], 0.0];
    cMax   = Max[change]; If[cMax <= 0, cMax = 1.0];
    crossed = Prepend[Table[Sign[zm[[k]] - cusp] != Sign[zm[[k - 1]] - cusp], {k, 2, n}], False];
    nS = Round[n noteDur sr] + 1;
    left = ConstantArray[0.0, nS]; right = ConstantArray[0.0, nS];
    len = Max[1, Round[$lorenzCuspClick["seconds"] sr]];
    click = $lorenzCuspClick["amplitude"] *
      Table[Sin[2.0 Pi $lorenzCuspClick["freq"] i / sr] Exp[-8.0 i / len], {i, 0, len - 1}];
    Do[
      pan  = Clip[Rescale[zm[[i]], range, {-1.0, 1.0}], {-1.0, 1.0}];
      amp  = Clip[0.35 + 0.45 change[[i]] / cMax, {0.35, 0.80}];
      mono = StemSynthNote[freqs[[i]], noteDur, amp, {1.0, 0.25}, 0.35, sr];
      start = Round[times[[i]] sr] + 1;
      m = Min[Length[mono], nS - start + 1];
      If[m > 0,
        left[[start ;; start + m - 1]]  += Sqrt[(1.0 - pan) / 2.0] mono[[1 ;; m]];
        right[[start ;; start + m - 1]] += Sqrt[(1.0 + pan) / 2.0] mono[[1 ;; m]]];
      If[crossed[[i]],
        m = Min[len, nS - start + 1];
        left[[start ;; start + m - 1]]  += Sqrt[0.5] click[[1 ;; m]];
        right[[start ;; start + m - 1]] += Sqrt[0.5] click[[1 ;; m]]],
      {i, n}];
    <|"leftBuf" -> left, "rightBuf" -> right, "nSamples" -> nS, "noteTimes" -> times, "noteDuration" -> noteDur,
      "freqs" -> freqs, "crossed" -> crossed, "range" -> range, "pitchRange" -> MinMax[freqs]|>
  ];
