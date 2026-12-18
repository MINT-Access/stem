(* ========================================================
   trajectory/src/speech.wl — narration text, English and German

   Narration audio comes from stem-core's STEMSpeakToBuffer through
   SpeakNarration (narration.wl), one cached sentence at a time; this
   file holds the text and the choice of language and voice.

   Conventions (dynamical's, in both languages): every sentence starts
   with a capital letter and ends with a full stop
   (NarrationConventionIssues), and the outro is the audible end marker.
   No sentence holds a full stop followed by a blank inside it (file
   and column names are spoken without their dots), since that is where
   NarrationSentences splits.

   German is stem's first narration that is not English, and is kept to
   this app: stem-core's speech tiers choose an English voice on
   purpose. TrajectoryNarrationVoice asks stem-core's own list of the
   macOS say voices for a German one (Anna, else the first de_ voice by
   name) and TrajectorySpeak then calls SpeakNarration with that voice
   as simulation.speech.voice and with SpeechSynthesize[] switched off,
   so the say tier speaks it. Anywhere else (Windows, Linux, no German
   say voice, STEM_SPEECH=synthesize) the narration falls back to the
   English sentences with one console sentence saying so.
   AGENTS.md, "German narration", lists what a general mechanism needs.

   Public:
     TrajectoryNarrationVoice, TrajectorySpeak, TrajectorySpokenNumber,
     TrajectorySpokenUnit, TrajectorySpokenName, TrajectorySpokenList,
     BuildTrajectoryIntroText, BuildTrajectoryOutroText
   ======================================================== *)

$trajectoryLanguages = {"en", "de"};
$trajectoryGermanVoices = {"Anna"};   (* preferred, in order *)


(* ── Language and voice ──────────────────────────────────────────── *)

(* TrajectoryGermanSayVoices — the names of say's de_ voices (stem-core
   STEMSayVoice fills $STEMSayVoiceList from say -v ?), {} off macOS or
   without say and afconvert. *)
TrajectoryGermanSayVoices[] :=
  Module[{say},
    If[$OperatingSystem =!= "MacOSX", Return[{}]];
    say = STEMFindTool["say"];
    If[MissingQ[say] || MissingQ[STEMFindTool["afconvert"]], Return[{}]];
    STEMSayVoice[say];
    Sort[Cases[Replace[$STEMSayVoiceList, Except[_List] -> {}], {n_String, l_String} /; StringStartsQ[l, "de_"] :> n]]];

(* TrajectoryNarrationVoice — what will be spoken for the language asked
   for. germanVoices: the German voices on offer (an argument so the
   choice can be tested without a Mac). Returns <|"language" (of the
   sentences), "voice" (a name, or None for stem-core's English choice),
   "note" (a console sentence, or None)|>. *)
TrajectoryNarrationVoice[requested_String, germanVoices_List, speechMode_String : "all",
                         configured_ : None] :=
  Module[{lang = ToLowerCase[requested], pick},
    Which[
      lang === "en", <|"language" -> "en", "voice" -> None, "note" -> None|>,
      lang =!= "de",
        <|"language" -> "en", "voice" -> None, "note" ->
          "The narration language \"" <> requested <> "\" is not en or de, so the narration is in English."|>,
      speechMode === "off",
        <|"language" -> "de", "voice" -> None, "note" ->
          "The narration sentences are German; speech is switched off, so they are printed and not spoken."|>,
      speechMode === "synthesize" || germanVoices === {},
        <|"language" -> "en", "voice" -> None, "note" ->
          "German narration was asked for, but " <> Which[
            speechMode === "synthesize", "STEM_SPEECH=synthesize leaves out the say command, which has the German voice",
            $OperatingSystem === "MacOSX", "the macOS say command has no German voice installed",
            True, "a German voice is chosen only on macOS (the voice on " <>
                  If[$OperatingSystem === "Windows", "Windows", "Linux"] <> " is English)"] <>
          ", so the narration falls back to the English sentences and voice."|>,
      True,
        pick = Which[
          StringQ[configured] && MemberQ[germanVoices, configured], configured,
          True, SelectFirst[$trajectoryGermanVoices, MemberQ[germanVoices, #] &, First[Sort[germanVoices]]]];
        <|"language" -> "de", "voice" -> pick, "note" ->
          "The German narration is spoken by " <> pick <> ", " <>
          If[pick === configured, "the voice set by simulation.speech.voice", "chosen by name from the say command's German voices"] <> "."|>]
  ];

(* TrajectorySpeak — SpeakNarration with the chosen voice. For a German
   voice the say tier is the only one used. *)
TrajectorySpeak[text_String, sr_Integer, voice_] :=
  If[StringQ[voice],
    Block[{$STEMSpeechUseSynthesize = False,
           $STEMSpeechConfig = Append[Replace[$STEMSpeechConfig, Except[_Association] -> <||>], "voice" -> voice]},
      SpeakNarration[text, sr]],
    SpeakNarration[text, sr]];


(* ── Spoken numbers, units, names ────────────────────────────────── *)

(* at most d decimals, no trailing zeros, "minus"; a decimal comma in
   German *)
TrajectorySpokenNumber[x_?NumericQ, lang_String, d_Integer : 2] :=
  With[{s = If[x < 0 && Round[Abs[x] * 10^d] != 0, "minus ", ""] <> FmtDec[Abs[x], d]},
    If[lang === "de", StringReplace[s, "." -> ","], s]];

(* unit -> {singular, plural} in English; {singular, plural, dative
   plural} in German. An unknown unit is spoken as written. *)
$trajectoryUnits = <|
  "en" -> <|"m" -> {"metre", "metres"}, "mm" -> {"millimetre", "millimetres"}, "cm" -> {"centimetre", "centimetres"},
            "s" -> {"second", "seconds"}, "ms" -> {"millisecond", "milliseconds"}, "rad" -> {"radian", "radians"},
            "deg" -> {"degree", "degrees"}, "in" -> {"inch", "inches"}, "g" -> {"g", "g"}|>,
  "de" -> <|"m" -> {"Meter", "Meter", "Metern"}, "mm" -> {"Millimeter", "Millimeter", "Millimetern"},
            "cm" -> {"Zentimeter", "Zentimeter", "Zentimetern"}, "s" -> {"Sekunde", "Sekunden", "Sekunden"},
            "ms" -> {"Millisekunde", "Millisekunden", "Millisekunden"}, "rad" -> {"Radiant", "Radiant", "Radiant"},
            "deg" -> {"Grad", "Grad", "Grad"}, "in" -> {"Zoll", "Zoll", "Zoll"}, "g" -> {"g", "g", "g"}|>|>;

(* form: "singular", "plural" or "dative" (German "in Metern"; the same
   as plural in English) *)
TrajectorySpokenUnit[unit_String, lang_String, form_String : "plural"] :=
  With[{w = Lookup[$trajectoryUnits[lang], unit, None]},
    If[w === None, TrajectorySpokenName[unit],
      w[[Switch[form, "singular", 1, "dative", Length[w], _, 2]]]]];

(* "1 second", "33 seconds" *)
TrajectoryQuantity[x_?NumericQ, unit_String, lang_String, d_Integer : 2] :=
  With[{s = TrajectorySpokenNumber[x, lang, d]},
    s <> " " <> TrajectorySpokenUnit[unit, lang, If[s === "1", "singular", "plural"]]];

(* a file or column name as speech: dots, underscores and hyphens become
   blanks, so no full stop can end the sentence early *)
TrajectorySpokenName[name_String] :=
  StringTrim[StringReplace[StringReplace[name, "." | "_" | "-" | ":" | WhitespaceCharacter -> " "], " " .. -> " "]];

(* "x", "x and y", "x, y and z" *)
TrajectorySpokenList[items_List, lang_String] :=
  With[{and = If[lang === "de", " und ", " and "]},
    Switch[Length[items], 0, "", 1, First[items], _, StringRiffle[Most[items], ", "] <> and <> Last[items]]];


(* ── Intro and outro ─────────────────────────────────────────────── *)

(* info: "file" (base name), "format" ("csv", "rpt", "synthetic"),
   "mode", "names" (value column names), "duration" (data time),
   "units", "timeUnits", "peak" (<|"value", "time", "direction"|>),
   "brightness" (point mode with fewer than three directions).
   Three sentences: the file, the largest displacement, the mapping. *)
BuildTrajectoryIntroText[lang_String, info_Association] :=
  Module[{names = TrajectorySpokenName /@ info["names"], k = Length[info["names"]], file, kind, dirs, peak, map},
    file = TrajectorySpokenName[info["file"]];
    peak = info["peak"];
    If[lang === "de",
      kind = Switch[info["format"], "rpt", "ein Abaqus-Bericht", "synthetic", "das eingebaute Testsignal", _, "eine CSV-Tabelle"];
      dirs = If[k == 1, "eine Richtung, ", ToString[k] <> " Richtungen, "] <> TrajectorySpokenList[names, lang];
      map = If[info["mode"] === "voices",
        If[k == 1, "Die Richtung ist ein Ton, dessen Tonh\[ODoubleDot]he der Auslenkung folgt.",
          "Jede Richtung ist ein Ton, " <> TrajectorySpokenList[
            MapThread[#1 <> " " <> #2 &, {names, Take[{"links", "in der Mitte", "rechts"}, k]}], lang] <>
          ", und die Tonh\[ODoubleDot]he folgt der Auslenkung."],
        "Der Punkt wandert mit " <> names[[1]] <> " nach links und rechts" <>
          Which[k >= 3, ", die Tonh\[ODoubleDot]he folgt " <> names[[2]] <> " und die Lautst\[ADoubleDot]rke " <> names[[3]],
                k == 2, " und klingt rechts heller, und die Tonh\[ODoubleDot]he folgt " <> names[[2]],
                True, " und klingt rechts heller"] <>
          "; Klicks markieren die Umkehrpunkte, und der leise Ton ist die Ruhelage."];
      "Die Datei " <> file <> ", " <> kind <> ", enth\[ADoubleDot]lt " <> dirs <> ", \[UDoubleDot]ber " <>
        TrajectoryQuantity[info["duration"], info["timeUnits"], lang] <> ", in " <>
        TrajectorySpokenUnit[info["units"], lang, "dative"] <> ". " <>
        "Die gr\[ODoubleDot]\[SZ]te Auslenkung betr\[ADoubleDot]gt " <> TrajectoryQuantity[Abs[peak["value"]], info["units"], lang] <>
        " in Richtung " <> names[[peak["direction"]]] <> " nach " <>
        TrajectoryQuantity[peak["time"], info["timeUnits"], lang, 1] <> ". " <> map,
      kind = Switch[info["format"], "rpt", "an Abaqus report", "synthetic", "the built-in test signal", _, "a CSV table"];
      dirs = If[k == 1, "one direction, ", ToString[k] <> " directions, "] <> TrajectorySpokenList[names, lang];
      map = If[info["mode"] === "voices",
        If[k == 1, "The direction is one tone, whose pitch follows the displacement.",
          "Each direction is one tone, " <> TrajectorySpokenList[
            MapThread[#1 <> " " <> #2 &, {names, Take[{"on the left", "in the centre", "on the right"}, k]}], lang] <>
          ", and the pitch follows the displacement."],
        "The point moves left and right with " <> names[[1]] <>
          Which[k >= 3, ", its pitch follows " <> names[[2]] <> " and its loudness " <> names[[3]],
                k == 2, " and sounds brighter on the right, and its pitch follows " <> names[[2]],
                True, " and sounds brighter on the right"] <>
          "; clicks mark the extremes, and the soft tone is the rest position."];
      "The file " <> file <> ", " <> kind <> ", holds " <> dirs <> ", over " <>
        TrajectoryQuantity[info["duration"], info["timeUnits"], lang] <> ", in " <>
        TrajectorySpokenUnit[info["units"], lang, "plural"] <> ". " <>
        "The largest displacement is " <> TrajectoryQuantity[Abs[peak["value"]], info["units"], lang] <>
        " in direction " <> names[[peak["direction"]]] <> " at " <>
        TrajectoryQuantity[peak["time"], info["timeUnits"], lang, 1] <> ". " <> map]
  ];

(* BuildTrajectoryOutroText — one sentence: the dominant period (of the
   direction with the largest displacement) and the decay, as the share
   by which each swing is smaller than the one a period before, with the
   damping ratio. period and zeta may be Missing[]. *)
BuildTrajectoryOutroText[lang_String, period_, zeta_, ratio_, timeUnits_String] :=
  Module[{pct, grow},
    If[NumericQ[ratio], pct = Round[100 Abs[1 - ratio]]; grow = ratio > 1];
    If[lang === "de",
      "Ende der Bewegung: " <> Which[
        !NumericQ[period], "Aus den Nulldurchg\[ADoubleDot]ngen lie\[SZ] sich keine dominante Periode bestimmen.",
        !NumericQ[zeta], "Die dominante Periode betr\[ADoubleDot]gt " <> TrajectoryQuantity[period, timeUnits, lang] <>
          ", und ein Abklingen lie\[SZ] sich nicht bestimmen.",
        True, "Die dominante Periode betr\[ADoubleDot]gt " <> TrajectoryQuantity[period, timeUnits, lang] <>
          ", und jeder Ausschlag ist " <> ToString[pct] <> " Prozent " <> If[grow, "gr\[ODoubleDot]\[SZ]er", "kleiner"] <>
          " als der vorige, ein D\[ADoubleDot]mpfungsgrad von " <> TrajectorySpokenNumber[zeta, lang, 3] <> "."],
      "End of the motion: " <> Which[
        !NumericQ[period], "no dominant period could be measured from the zero crossings.",
        !NumericQ[zeta], "the dominant period is " <> TrajectoryQuantity[period, timeUnits, lang] <>
          ", and no decay could be measured.",
        True, "the dominant period is " <> TrajectoryQuantity[period, timeUnits, lang] <>
          ", and each swing is " <> ToString[pct] <> " percent " <> If[grow, "larger", "smaller"] <>
          " than the one before, a damping ratio of " <> TrajectorySpokenNumber[zeta, lang, 3] <> "."]]
  ];
