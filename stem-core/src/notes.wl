(* ========================================================
   stem-core/src/notes.wl — Discrete note bursts and accent tones

   The event-driven note synthesis of dynamical/ (one StemSynthNote per
   attractor point, mixed into stereo buffers at its attack time), moved
   here so oscillator/'s sweep mode sounds the same way. The rationale
   (period doubling must be audibly countable as a rhythm, which a
   continuous glide would smear) is in dynamical/src/sonify.wl and
   dynamical/AGENTS.md.

   Public:
     PitchScale3Octaves[]         minor pentatonic, 0..36 semitones
     $STEMNoteRootHz              130.81 (C3)
     SynthesizeDiscreteNotes[xVals, speeds, times, noteDuration, sr, range, rootHz]
     OverlayEvent[leftBuf, rightBuf, freq, dur, amp, startTimeSec, sr]

   Requires: synth.wl (StemSynthNote), scales.wl (ScaleLookup)
   ======================================================== *)


(* PitchScale3Octaves
   Minor pentatonic semitone offsets spanning 3 octaves (0 to 36
   semitones): 5 notes/octave x 3 octaves, plus the top octave's root. *)
PitchScale3Octaves[] :=
  Join[Flatten[Table[{0, 3, 5, 7, 10} + 12 * k, {k, 0, 2}]], {36}];

$STEMNoteRootHz = 130.81;  (* C3, consistent with other stem apps *)


(* SynthesizeDiscreteNotes
   xVals, speeds, times are parallel lists (same length): the value,
   |change from previous point|, and attack time (seconds) for each note.
   range = {lo, hi} is the value range mapped to pitch and pan (default
   {0, 1}, the logistic map's x).
   Pitch: ScaleLookup on xVals over the 3-octave minor pentatonic scale.
   Pan: xVals rescaled from range to [-1,1] (low = left, high = right).
   Volume: speeds rescaled to [0.25, 0.95] (floor keeps period-1's
   zero-change notes audible rather than silent).
   Returns {leftBuffer, rightBuffer, nSamples}. *)
SynthesizeDiscreteNotes[xVals_List, speeds_List, times_List,
                        noteDuration_?NumericQ, sr_Integer,
                        Optional[range_List, {0.0, 1.0}], Optional[rootHz_?NumericQ, $STEMNoteRootHz]] :=
  Module[{n, pitchScale, speedMax, nSamples, toneSamples,
          leftBuf, rightBuf, freq, pan, amp, mono, start, len, lo = N[range[[1]]], hi = N[range[[2]]]},
    n           = Length[xVals];
    pitchScale  = PitchScale3Octaves[];
    speedMax    = Max[speeds];
    If[speedMax <= 0, speedMax = 1.0];
    toneSamples = Round[noteDuration * sr];
    nSamples    = Round[(Last[times] + noteDuration) * sr] + 1;
    leftBuf     = ConstantArray[0.0, nSamples];
    rightBuf    = ConstantArray[0.0, nSamples];

    Do[
      freq  = ScaleLookup[xVals[[i]], lo, hi, pitchScale, rootHz];
      pan   = Clip[Rescale[xVals[[i]], {lo, hi}, {-1.0, 1.0}], {-1.0, 1.0}];
      amp   = Clip[0.25 + 0.70 * (speeds[[i]] / speedMax), {0.25, 0.95}];
      mono  = StemSynthNote[freq, noteDuration, amp, {1.0, 0.25}, 0.35, sr];
      start = Clip[Round[times[[i]] * sr] + 1, {1, nSamples}];
      len   = Min[toneSamples, nSamples - start + 1, Length[mono]];
      If[len > 0,
        leftBuf[[start ;; start + len - 1]]  += Sqrt[(1.0 - pan) / 2.0] * mono[[1 ;; len]];
        rightBuf[[start ;; start + len - 1]] += Sqrt[(1.0 + pan) / 2.0] * mono[[1 ;; len]]
      ],
      {i, n}
    ];

    {leftBuf, rightBuf, nSamples}
  ];


(* OverlayEvent
   Mixes a centred (pan=0) accent burst into leftBuf/rightBuf at
   startTimeSec. Returns the updated {leftBuf, rightBuf} — only called
   a handful of times (the sweep markers), so the whole-buffer
   pass-by-value here is negligible, unlike the per-note hot loop above. *)
OverlayEvent[leftBuf_List, rightBuf_List, freq_?NumericQ, dur_?NumericQ,
            amp_?NumericQ, startTimeSec_?NumericQ, sr_Integer] :=
  Module[{burst, start, len, n = Length[leftBuf], lb = leftBuf, rb = rightBuf},
    burst = StemSynthNote[freq, dur, amp, {1.0}, 0.3, sr];
    start = Clip[Round[startTimeSec * sr] + 1, {1, n}];
    len   = Min[Length[burst], n - start + 1];
    If[len > 0,
      lb[[start ;; start + len - 1]] += Sqrt[0.5] * burst[[1 ;; len]];
      rb[[start ;; start + len - 1]] += Sqrt[0.5] * burst[[1 ;; len]]
    ];
    {lb, rb}
  ];
