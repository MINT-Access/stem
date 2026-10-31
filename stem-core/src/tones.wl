(* ========================================================
   stem-core/src/tones.wl — Glide tones for divergence and Lyapunov modes

   Moved from dynamical/ (lyapunov and divergence modes) so oscillator/'s
   modes of the same names sound the same way. The design notes are in
   dynamical/src/sonify.wl and dynamical/AGENTS.md decisions 5-8.

   Lyapunov (after Grond & Berger, The Sonification Handbook, S15.4):
     STEMLyapunovTones[lams, durSec, refHz, octavesPerUnit, sr]
         the lambda tone (refHz * 2^(lambda * octavesPerUnit), harmonics
         1, 0.25, 0.12, A-weighted level, gliding) plus the reference sine
         at refHz, one mono buffer
     LyapunovToneHz, AWeightingResponse, LyapunovLoudnessGain,
     LyapunovHarmonicClearance, LyapunovPerSample, LyapunovEdgeFade
   Divergence:
     STEMSeparationHz[sep, delta, top, floor]
         the separation voice's pitch: delta at 220 Hz, top two octaves
         higher, linear in Log10[sep]
     STEMSeparationTone[seps, delta, top, floor, noteDuration, nSamples, sr]
         that voice as a gliding tone of odd harmonics, one separation per
         note, interpolated between note onsets

   Requires: nothing beyond the kernel
   ======================================================== *)


(* ── Lyapunov tones ──────────────────────────────────────────── *)

$lyapunovHarmonics = {1.0, 0.25, 0.12};   (* fundamental, 2nd, 3rd harmonic *)
$lyapunovToneAmp   = 0.3;                 (* both tones, before loudness normalisation *)
$lyapunovEdgeFade  = 0.02;                (* s, raised-cosine fade in/out of both tones *)

(* LyapunovToneHz — fundamental of the lambda tone. *)
LyapunovToneHz[lambda_, refHz_?NumericQ, octavesPerUnit_?NumericQ] :=
  refHz * 2.0^(lambda * octavesPerUnit);

(* AWeightingResponse
   Linear amplitude response of the A-weighting filter (IEC 61672-1),
   without the +2.00 dB that normalises it to 0 dB at 1 kHz (it cancels
   in the ratio below). Works element-wise on a list of frequencies. *)
AWeightingResponse[f_] :=
  (12194.0^2 * f^4) /
    ((f^2 + 20.6^2) * Sqrt[(f^2 + 107.7^2) * (f^2 + 737.9^2)] * (f^2 + 12194.0^2));

(* LyapunovLoudnessGain
   Equal-loudness compensation for the lambda tone, using A-weighting
   (IEC 61672-1), the standard closed-form approximation to the inverse
   of the 40-phon ISO 226 equal-loudness contour. The tone's A-weighted
   amplitude is the root-sum-square of its three partials, each weighted
   at its own frequency; the gain is the ratio of that amplitude at the
   reference frequency to its value at f, so the gain is exactly 1 when
   lambda = 0 (the lambda tone then matches the reference in level, which
   makes the beating near a crossing deepest) and rises as the tone falls
   in pitch. Over the default range (lambda from -0.5 to log 2, i.e. about
   156 to 356 Hz) it spans +3.3 dB to -3.9 dB. At listening levels
   well above 40 phon A-weighting slightly over-corrects the low end. *)
LyapunovLoudnessGain[f_, refHz_?NumericQ, Optional[harmonics_List, $lyapunovHarmonics]] :=
  Module[{weighted},
    weighted[g_] := Sqrt[Total[MapIndexed[(#1 * AWeightingResponse[#2[[1]] * g])^2 &, harmonics]]];
    weighted[refHz] / weighted[f]
  ];

(* LyapunovHarmonicClearance
   For each harmonic k >= 2 of the lambda tone, the smallest distance in
   semitones between that harmonic and the reference frequency over every
   lambda the sweep can produce (lambda >= floor, since LyapunovExponent
   clips there). Harmonic k sits at k * refHz * 2^(lambda * octavesPerUnit),
   lowest at lambda = floor, so the clearance is
   12 (log2 k + floor * octavesPerUnit). A value <= 0 means the harmonic
   passes through the reference: a false unison, heard as beating as if
   lambda were crossing zero. With floor -0.5 and 1 octave per unit the
   2nd harmonic stays 6 semitones (a tritone) above the reference.
   Returns <|k -> semitones, ...|>. *)
LyapunovHarmonicClearance[floor_?NumericQ, octavesPerUnit_?Positive,
                          Optional[harmonics_List, $lyapunovHarmonics]] :=
  AssociationMap[12.0 * (Log2[N[#]] + floor * octavesPerUnit) &, Range[2, Length[harmonics]]];

(* LyapunovPerSample
   lambda at every sample, linearly interpolated between the sweep's
   control points, which sit at t_k = (k-1) * durSec / (steps - 1). *)
LyapunovPerSample[lams_List, nS_Integer, durSec_?NumericQ, sr_Integer] :=
  Module[{dt, pos, i0, fr},
    dt  = durSec / (Length[lams] - 1);
    pos = N[Range[0, nS - 1] / sr] / dt;
    i0  = Clip[Floor[pos], {0, Length[lams] - 2}];
    fr  = pos - i0;
    lams[[i0 + 1]] * (1.0 - fr) + lams[[i0 + 2]] * fr
  ];

LyapunovEdgeFade[nS_Integer, sr_Integer] :=
  Module[{nF = Round[$lyapunovEdgeFade * sr], ramp},
    ramp = 0.5 * (1.0 - Cos[Pi * Range[0, nF - 1] / nF]);
    Join[ramp, ConstantArray[1.0, nS - 2 nF], Reverse[ramp]]
  ];

(* STEMLyapunovTones — the lambda tone and the reference tone over durSec,
   lambda gliding linearly between the lams, which sit at equal steps
   from 0 to durSec. Returns <|"mono", "gain" (per sample), "freq" (the
   lambda tone's fundamental per sample)|>. *)
STEMLyapunovTones[lams_List, durSec_?NumericQ, refHz_?NumericQ, octavesPerUnit_?NumericQ, sr_Integer] :=
  Module[{nS = Round[durSec * sr], lamS, freqS, phase, fade, gainS, lamTone, refTone},
    lamS  = LyapunovPerSample[lams, nS, durSec, sr];
    freqS = LyapunovToneHz[lamS, refHz, octavesPerUnit];
    phase = 2.0 Pi * Accumulate[freqS] / sr;
    fade  = LyapunovEdgeFade[nS, sr];
    gainS = LyapunovLoudnessGain[freqS, refHz];
    lamTone = $lyapunovToneAmp * fade * gainS *
      Total[MapIndexed[#1 * Sin[#2[[1]] * phase] &, $lyapunovHarmonics]];
    refTone = $lyapunovToneAmp * fade * Sin[2.0 Pi * refHz * N[Range[0, nS - 1] / sr]];
    <|"mono" -> lamTone + refTone, "gain" -> gainS, "freq" -> freqS|>
  ];


(* ── Separation voice ────────────────────────────────────────── *)

$STEMSeparationLowHz     = 220.0;
$STEMSeparationOctaves   = 2.0;
$STEMSeparationHarmonics = {1.0, 0.0, 0.2, 0.0, 0.08};   (* odd harmonics: hollow, clarinet-like *)
$STEMSeparationAmp       = 0.3;

STEMSeparationHz[sep_, delta_?NumericQ, top_?NumericQ, floor_?NumericQ] :=
  Module[{ld = Log10[N[delta]]},
    $STEMSeparationLowHz * 2.0^($STEMSeparationOctaves *
      (Log10[Clip[sep, {N[floor], N[top]}]] - ld) / (Log10[N[top]] - ld))
  ];

STEMSeparationTone[seps_List, delta_?NumericQ, top_?NumericQ, floor_?NumericQ, noteDuration_?NumericQ,
                   nSamples_Integer, sr_Integer] :=
  Module[{n = Length[seps], logSep, pos, i0, fr, lsS, freqS, phase, fade},
    (* Log10 of the clamped separation, linear between note onsets. *)
    logSep = Log10[Clip[seps, {N[floor], N[top]}]];
    pos = N[Range[0, nSamples - 1] / sr] / noteDuration;
    i0  = Clip[Floor[pos], {0, n - 2}];
    fr  = Clip[pos - i0, {0.0, 1.0}];
    lsS = logSep[[i0 + 1]] * (1.0 - fr) + logSep[[i0 + 2]] * fr;
    freqS = STEMSeparationHz[10.0^lsS, delta, top, floor];
    phase = 2.0 Pi * Accumulate[freqS] / sr;
    fade  = LyapunovEdgeFade[nSamples, sr];
    $STEMSeparationAmp * fade *
      Total[MapIndexed[#1 * Sin[#2[[1]] * phase] &, $STEMSeparationHarmonics]] / Total[$STEMSeparationHarmonics]
  ];
