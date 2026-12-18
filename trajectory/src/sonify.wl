(* ========================================================
   trajectory/src/sonify.wl — the two mappings, rendered by stem-core's
   layers (SpatialLayer, MotionLayer, EventLayer, MixLayers)

   No synthesis of its own. The app computes, on the audio sample grid,
   what each voice's stereo position, pitch and level are; SpatialLayer
   takes that as a trajectory {t, pan, Hz, 0, dB} whose config ranges
   are the columns' own ranges, so its rescaling returns the columns
   unchanged (to 1e-12), and MixLayers turns them into the sine carrier
   and pans it. MotionLayer is given the measured motion itself
   {t, d, d, 0, |v|} for its periodicity and roughness figures, which
   are printed; its tremolo and noise are switched off by config and
   its envelope set to 1, because loudness is either equal (voices) or
   carries direction 3 (point). EventLayer finds the extremes of each
   direction on the file's own samples and places its noise clicks.
   Several voices are several MixLayers results added, as pendulum adds
   its two rods.

   voices: one sine per direction, f = centre * 2^(d / M), so +-M is one
           octave up or down; fixed stereo position; equal loudness.
   point:  one sine. Direction 1 -> stereo position d1 / M, direction 2
           -> pitch 330 * 2^(d2 / M), direction 3 -> amplitude
           0.65 + 0.35 d3 / M (0.3 to 1.0, 0.65 at rest). With fewer
           than three directions the amplitude is 1 and direction 1 also
           sets the brightness: harmonics 2 and 3 (two more MixLayers
           passes at 2 f and 3 f) at (1 + d1 / M) / 2 times 0.5 and 0.3.
           A soft sine at 330 Hz in the centre is the rest position; a
           click marks every extreme EventLayer finds.
   M is the largest |displacement| of all directions (scale "common",
   so the directions are comparable) or of each direction ("each").

   "Equal loudness" is A-weighted (stem-core AWeightingResponse, as the
   Lyapunov tone): a sine's amplitude is multiplied by A(330) / A(f), so
   the 110 Hz end of voice 1 is not much quieter to the ear than the
   880 Hz end of voice 3. Key sonification.trajectory.equal_loudness.

   Public:
     TrajectoryScales, TrajectoryPitchHz, TrajectoryPointAmplitude,
     TrajectoryLoudnessDB, TrajectoryLayerConfig, TrajectoryVoice,
     TrajectoryMotion, TrajectoryEvents, SonifyVoices, SonifyPoint
   ======================================================== *)

$trajectoryReferenceHz = 330.0;
$trajectoryBrightness  = {0.5, 0.3};   (* harmonics 2 and 3 at full brightness *)

(* TrajectoryScales — M for each direction. *)
TrajectoryScales[series_List, scale_String] :=
  With[{m = Max[Abs[#]] & /@ series},
    Replace[If[scale === "each", m, ConstantArray[Max[m], Length[m]]], x_ /; x == 0 -> 1.0, {1}]];

TrajectoryPitchHz[d_, m_?NumericQ, centreHz_?NumericQ] := centreHz * 2.0^(d / m);

TrajectoryPointAmplitude[d_, m_?NumericQ] := 0.65 + 0.35 d / m;

(* TrajectoryLoudnessDB — the level correction in dB for a sine at f. *)
TrajectoryLoudnessDB[f_, equalLoudness_] :=
  If[TrueQ[equalLoudness],
    20.0 Log10[AWeightingResponse[$trajectoryReferenceHz] / AWeightingResponse[f]], 0.0 f];

(* TrajectoryLayerConfig — cfg with the layers' keys set for one voice:
   the audio length, ranges equal to the columns' own ranges, MotionLayer's
   tremolo and noise off. *)
TrajectoryLayerConfig[cfg_Association, durSec_?NumericQ, sr_Integer, pan_List, hz_List, db_List] :=
  DeepMerge[cfg, <|"sonification" -> <|
    "duration" -> durSec, "sample_rate" -> sr,
    "spatial" -> <|"pan_range" -> MinMax[pan], "pan_axis" -> "x"|>,
    "pitch"   -> <|"min_hz" -> Min[hz], "max_hz" -> Max[hz], "axis" -> "y"|>,
    "volume"  -> <|"min_db" -> Min[db], "max_db" -> Max[db]|>,
    "motion"  -> <|"tremolo_depth" -> 0.0, "noise_depth" -> 0.0|>|>|>];

(* TrajectoryMotion — MotionLayer on the measured motion of one
   direction (file samples; the layer fills the audio length), with the
   envelope set to 1. A direction that does not move has no periodicity
   to measure and gets the neutral layer. *)
TrajectoryMotion[t_List, d_List, v_List, cfg_Association, n_Integer] :=
  Module[{mo, ones = ConstantArray[1.0, n]},
    If[Max[d] == Min[d] || Max[v] == Min[v],
      Return[<|"tremolo" -> ones, "roughness" -> ones, "envelope" -> ones,
               "periodicity" -> Missing["NoMotion"], "chaosLevel" -> Missing["NoMotion"]|>]];
    (* A record that is exactly at rest for a while (the test signal
       before 8 s, an Abaqus step before the load) makes the layer's
       spline of the speed underflow towards that stretch
       (General::munfl). It is harmless, and the envelope it belongs to
       is replaced below, so that one message is silenced. *)
    mo = Quiet[MotionLayer[N[Transpose[{t, d, d, 0.0 d, Abs[v]}]], cfg], General::munfl];
    Append[mo, "envelope" -> ones]];

(* TrajectoryVoice — one sine through SpatialLayer and MixLayers.
   grid, pan, hz, db: per audio sample. events: per-sample click audio
   or None. Returns the n x 2 stereo matrix. *)
TrajectoryVoice[grid_List, pan_List, hz_List, db_List, motion_Association, events_, cfg_Association,
                durSec_?NumericQ, sr_Integer] :=
  Module[{n = Length[grid], lcfg, sp},
    lcfg = TrajectoryLayerConfig[cfg, durSec, sr, pan, hz, db];
    sp   = SpatialLayer[Transpose[{grid, pan, hz, ConstantArray[0.0, n], db}], lcfg];
    MixLayers[sp, motion, <|"audio" -> If[ListQ[events], events, ConstantArray[0.0, n]]|>, lcfg]];

(* TrajectoryEvents — EventLayer's apex clicks for one direction, found
   on the file's samples and placed on the audio length. Its own console
   line is replaced by the caller's sentence. Returns the layer. *)
TrajectoryEvents[t_List, d_List, v_List, cfg_Association] :=
  Block[{Print}, EventLayer[N[Transpose[{t, d, d, 0.0 d, Abs[v]}]], cfg, {"apex"}]];

TrajectoryFade[n_Integer, sr_Integer] := LyapunovEdgeFade[n, sr];   (* 20 ms in and out *)

(* TrajectoryAudioGrid — the shared set-up: audio length, the audio
   sample grid in data time, the directions resampled onto it, their
   velocities on the file's samples, the scales. main.wl builds it once;
   check 5 reads "series" from it. *)
TrajectoryAudioGrid[rows_?MatrixQ, interps_List, secondsPerSecond_?NumericQ, sr_Integer, scale_String] :=
  Module[{t = rows[[All, 1]], dur, n, grid, series},
    dur    = (Last[t] - First[t]) * secondsPerSecond;
    n      = Round[sr * dur];
    grid   = AudioGridTimes[{First[t], Last[t]}, n];
    series = #[grid] & /@ interps;
    <|"t" -> t, "duration" -> N[n] / sr, "n" -> n, "grid" -> grid, "series" -> series,
      "velocity" -> (Derivative[1][#][t] & /@ interps),
      "scales" -> TrajectoryScales[rows[[All, 2 ;;]] // Transpose, scale]|>
  ];

(* SonifyVoices
   g: TrajectoryAudioGrid's result. o: "sr", "centres" (Hz), "pans",
      "equalLoudness". Returns <|"leftBuf", "rightBuf", "duration",
      "series" (the directions on the audio grid), "scales",
      "pitchRanges", "motion" ({periodicity, chaosLevel} per direction)|>. *)
SonifyVoices[rows_?MatrixQ, g_Association, o_Association, cfg_Association] :=
  Module[{k = Length[g["series"]], sr = o["sr"], base, stereo, hz, db, mo, motion = {}, ranges = {}, fade},
    base = TrajectoryLayerConfig[cfg, g["duration"], sr, {0.0}, {1.0}, {0.0}];
    stereo = ConstantArray[0.0, {g["n"], 2}];
    Do[
      hz = TrajectoryPitchHz[g["series"][[j]], g["scales"][[j]], o["centres"][[j]]];
      db = TrajectoryLoudnessDB[hz, o["equalLoudness"]];
      mo = TrajectoryMotion[g["t"], rows[[All, j + 1]], g["velocity"][[j]], base, g["n"]];
      AppendTo[motion, {mo["periodicity"], mo["chaosLevel"]}];
      AppendTo[ranges, MinMax[hz]];
      stereo += TrajectoryVoice[g["grid"], ConstantArray[N[o["pans"][[j]]], g["n"]], hz, db, mo, None, cfg,
                  g["duration"], sr],
      {j, k}];
    fade = TrajectoryFade[g["n"], sr];
    <|"leftBuf" -> fade stereo[[All, 1]], "rightBuf" -> fade stereo[[All, 2]], "duration" -> g["duration"],
      "series" -> g["series"], "scales" -> g["scales"], "pitchRanges" -> ranges, "motion" -> motion|>
  ];

(* SonifyPoint
   g: TrajectoryAudioGrid's result. o: "sr", "equalLoudness", "referenceDB".
   Returns <|"leftBuf", "rightBuf", "duration", "series", "scales",
   "panRange", "pitchRange", "amplitudeRange", "brightness" (True when
   direction 1 sets it), "events" ({{t, "apex", intensity}, ...} per
   direction, data time), "motion"|>. *)
SonifyPoint[rows_?MatrixQ, g_Association, o_Association, cfg_Association] :=
  Module[{k = Length[g["series"]], sr = o["sr"], n, base, pan, hz, amp, db, mo, ev, clicks, stereo, bright, b, sp, fade,
          refCfg, ones},
    n = g["n"]; ones = ConstantArray[1.0, n];
    base = TrajectoryLayerConfig[cfg, g["duration"], sr, {0.0}, {1.0}, {0.0}];
    pan  = Clip[g["series"][[1]] / g["scales"][[1]], {-1.0, 1.0}];
    hz   = If[k >= 2, TrajectoryPitchHz[g["series"][[2]], g["scales"][[2]], $trajectoryReferenceHz],
              $trajectoryReferenceHz ones];
    amp  = If[k >= 3, TrajectoryPointAmplitude[g["series"][[3]], g["scales"][[3]]], ones];
    db   = 20.0 Log10[amp] + TrajectoryLoudnessDB[hz, o["equalLoudness"]];
    mo   = TrajectoryMotion[g["t"], rows[[All, 2]], g["velocity"][[1]], base, n];
    ev   = Table[TrajectoryEvents[g["t"], rows[[All, j + 1]], g["velocity"][[j]], base], {j, k}];
    clicks = Total[#["audio"] & /@ ev];
    stereo = TrajectoryVoice[g["grid"], pan, hz, db, mo, clicks, cfg, g["duration"], sr];
    (* brightness: harmonics 2 and 3 of the same voice, without clicks *)
    bright = k < 3;
    If[bright,
      b = (1.0 + pan) / 2.0;
      Do[stereo += TrajectoryVoice[g["grid"], pan, h hz,
           db + 20.0 Log10[Clip[b $trajectoryBrightness[[h - 1]], {10.^-4, 1.0}]], mo, None, cfg, g["duration"], sr],
        {h, {2, 3}}]];
    (* the rest position: a soft sine at the centre pitch, in the centre.
       Its three arrays are constant, so they are given to MixLayers in
       SpatialLayer's form directly; SpatialLayer would return the same
       constants after three more interpolations. *)
    refCfg = TrajectoryLayerConfig[cfg, g["duration"], sr, {0.0}, {$trajectoryReferenceHz}, {o["referenceDB"]}];
    sp = <|"pan" -> 0.0 ones, "pitch" -> $trajectoryReferenceHz ones, "vol" -> N[o["referenceDB"]] ones,
           "times" -> g["grid"], "sr" -> sr|>;
    stereo += MixLayers[sp, Append[mo, {"tremolo" -> ones, "roughness" -> ones}], <|"audio" -> 0.0 ones|>, refCfg];
    fade = TrajectoryFade[n, sr];
    <|"leftBuf" -> fade stereo[[All, 1]], "rightBuf" -> fade stereo[[All, 2]], "duration" -> g["duration"],
      "series" -> g["series"], "scales" -> g["scales"], "panRange" -> MinMax[pan], "pitchRange" -> MinMax[hz],
      "amplitudeRange" -> MinMax[amp], "brightness" -> bright, "events" -> (#["events"] & /@ ev),
      "motion" -> {{mo["periodicity"], mo["chaosLevel"]}}|>
  ];
