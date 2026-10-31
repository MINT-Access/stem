(* ========================================================
   stem-core/src/narration.wl — Narration sentences and the narrated WAV

   The layer between an app's narration text and STEMSpeakToBuffer, and
   the WAV that holds it. Moved here from dynamical/ and oscillator/,
   which carried the same code.

   Sentence cache: narration is synthesised one sentence at a time, and
   each distinct sentence only once per app run (the cache is reset when
   init.wl is loaded, which every main.wl does). A sentence shared by
   several texts, such as the opening sentence of dynamical's four
   divergence presets, is synthesised once. Sentences are joined with
   $STEMSentenceGap of silence, about the pause `say` leaves between
   sentences of one text (measured: two sentences 8.07 s apart, 8.29 s
   together), and the joined narration is normalised to 0.95 peak.

   Narration conventions: every sentence starts with a capital letter
   and ends with a full stop (NarrationConventionIssues), and the outro
   is the audible end marker.

   Public:
     NarrationSentences[text]           — the sentences of a text
     NarrationConventionIssues[text]    — sentences that break the rule
     SpeakSentence[sentence, sr]        — one sentence, cached
     SpeakNarration[text, sr]           — the whole text as one buffer
     ExportNarratedWAV[outWAV, introBuf, leftBuf, rightBuf, outroBuf, sr,
                       introSlot, outroSlot, targetLUFS]
     $STEMSpeechCache, $STEMSpeechCalls, $STEMSpeechRequests,
     $STEMSentenceGap, $STEMNarrationPause

   Requires: speech.wl (STEMSpeakToBuffer), synth.wl (NormalizeBuffer,
   NormalizeToLoudness), utils.wl (EnsureDir)
   ======================================================== *)


(* ── Sentence cache ───────────────────────────────────────────── *)

$STEMSpeechCache    = <||>;
$STEMSpeechCalls    = 0;    (* sentences sent to TTS this run *)
$STEMSpeechRequests = 0;    (* sentences asked for, cached or not *)
$STEMSentenceGap    = 0.2;  (* s between sentences of one text *)

(* NarrationSentences — split after each full stop that ends a sentence
   (a full stop followed by white space; "3.449" does not split). *)
NarrationSentences[text_String] :=
  Select[StringTrim /@ StringSplit[text, RegularExpression["(?<=\\.)\\s+"]], # =!= "" &];

(* NarrationConventionIssues — sentences that do not start with a capital
   letter or do not end with a full stop. {} when the text is clean. *)
NarrationConventionIssues[text_String] :=
  Select[NarrationSentences[text],
    !(UpperCaseQ[StringTake[#, 1]] && StringEndsQ[#, "."]) &];

(* SpeakSentence — the key holds the voice and rate settings as well, so
   apps run in one kernel (demo.wl) with different simulation.speech
   settings never share a buffer. *)
SpeakSentence[sentence_String, sr_Integer] :=
  With[{key = {sentence, sr, STEMSpeechVoiceSetting[], STEMSpeechRateSetting[]}},
    $STEMSpeechRequests++;
    If[KeyExistsQ[$STEMSpeechCache, key],
      $STEMSpeechCache[key],
      $STEMSpeechCalls++;
      $STEMSpeechCache[key] = STEMSpeakToBuffer[sentence, sr]]
  ];

(* SpeakNarration — the whole text as one buffer, {} if nothing could be
   synthesised. *)
SpeakNarration[text_String, sr_Integer] :=
  Module[{bufs, gap},
    bufs = Select[SpeakSentence[#, sr] & /@ NarrationSentences[text], Length[#] > 0 &];
    If[bufs === {}, Return[{}]];
    gap = ConstantArray[0.0, Round[$STEMSentenceGap * sr]];
    NormalizeBuffer[Join @@ Riffle[bufs, {gap}], 0.95]
  ];


(* ── Narrated WAV ─────────────────────────────────────────────── *)

$STEMNarrationPause = 0.4;   (* s of silence between speech and notes *)

(* ExportNarratedWAV
   Joins intro speech, a pause, the notes, a pause and outro speech,
   normalises to targetLUFS and writes the WAV. Speech buffers are padded
   with silence to introSlot / outroSlot samples when those are larger
   (dynamical's divergence mode pads its presets to the same length); a
   missing speech buffer drops its pause too. Returns the timing of the
   parts in seconds: <|"introSpeech", "intro" (speech slot + pause, i.e.
   the time of the first note), "notes", "outro" (pause + speech slot),
   "outroSpeech", "total"|>. *)
ExportNarratedWAV[outWAV_String, introBuf_List, leftBuf_List, rightBuf_List, outroBuf_List,
                  sr_Integer, Optional[introSlot_Integer, 0], Optional[outroSlot_Integer, 0],
                  Optional[targetLUFS_?NumericQ, -17.0]] :=
  Module[{pause = ConstantArray[0.0, Round[sr * $STEMNarrationPause]], introPart, outroPart,
          left, right},
    introPart = If[Length[introBuf] > 0,
      Join[PadRight[introBuf, Max[introSlot, Length[introBuf]], 0.0], pause], {}];
    outroPart = If[Length[outroBuf] > 0,
      Join[pause, PadRight[outroBuf, Max[outroSlot, Length[outroBuf]], 0.0]], {}];
    left  = Join[introPart, leftBuf,  outroPart];
    right = Join[introPart, rightBuf, outroPart];
    EnsureDir[outWAV];
    Export[outWAV, Sound[SampledSoundList[NormalizeToLoudness[{left, right}, targetLUFS, 0.97, sr], sr]], "WAV"];
    <|"introSpeech" -> N[Length[introBuf]] / sr, "intro" -> N[Length[introPart]] / sr,
      "notes" -> N[Length[leftBuf]] / sr, "outro" -> N[Length[outroPart]] / sr,
      "outroSpeech" -> N[Length[outroBuf]] / sr, "total" -> N[Length[left]] / sr|>
  ];
