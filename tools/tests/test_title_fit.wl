#!/usr/bin/env wolframscript

(* Exit 1 if this file stops before its Results line (syntax error, abort,
   uncaught Throw): stem-core/tests/harness.wl. *)
Get[FileNameJoin[{DirectoryName[$InputFileName], "..", "..", "stem-core", "tests", "harness.wl"}]];
STEMTestGuard[];

(* tools/tests/test_title_fit.wl -- the video tool's title band
   (tools/src/video_pipeline.wl): a long title shrinks until it fits, a
   title that fits keeps the default size, one that cannot fit is drawn
   at the 48 px floor and marked, so that the CLI warns. *)

$root = FileNameJoin[{DirectoryName[$InputFileName], "..", ".."}];
Get[FileNameJoin[{$root, "stem-core", "init.wl"}]];
Get[FileNameJoin[{$root, "tools", "src", "video_pipeline.wl"}]];

passed = 0; failed = 0;
AssertTrue[label_String, condition_] :=
  If[TrueQ[condition], Print["  PASS  ", label]; passed++, Print["  FAIL  ", label]; failed++];

band = Round[TitleBandFraction * 1080];
long = "Driven pendulum: the same cascade";
lyap = "Hearing the Lyapunov exponent";

Print["-- Title that fits --"];
With[{f = FitTitleBand["Double Pendulum", 1080, band]},
  AssertTrue["a short title keeps the default size", f["fits"] && f["fontSize"] === f["defaultFontSize"] === 73];
  AssertTrue["and is the same image as at that size",
    ImageData[f["image"]] === ImageData[RenderTitleBand["Double Pendulum", 1080, band, 73]]]];
With[{f = FitTitleBand[long, 1920, band]},
  AssertTrue["the long title keeps the default size in workshop", f["fits"] && f["fontSize"] === 73 && !f["atFloor"]]];
With[{f = FitTitleBand[lyap, 1920, band]},
  AssertTrue["\"" <> lyap <> "\" keeps the default size in workshop", f["fits"] && f["fontSize"] === 73]];

Print["-- Title that is too long --"];
With[{f = FitTitleBand[long, 1080, band], atDefault = TitleBandMargins[RenderTitleBand[long, 1080, band, 73]]},
  AssertTrue["at the default size it reaches the linkedin edges", Min[atDefault[[;; 2]]] < 10];
  AssertTrue["it is made smaller and fits", f["fits"] && 48 < f["fontSize"] < 73 && !f["atFloor"]];
  AssertTrue["with at least 40 px on each side", Min[f["margins"][[;; 2]]] >= 40];
  AssertTrue["and is no smaller than needed",
    Min[TitleBandMargins[RenderTitleBand[long, 1080, band, f["fontSize"] + 1]][[;; 2]]] < 40];
  AssertTrue["the band keeps its size", ImageDimensions[f["image"]] === {1080, band}];
  AssertTrue["BuildTitleBandImage returns the fitted band",
    ImageData[BuildTitleBandImage[long, 1080, band]] === ImageData[f["image"]]]];
With[{f = FitTitleBand[lyap, 1080, band]},
  AssertTrue["\"" <> lyap <> "\" fits linkedin with at least 40 px on each side",
    f["fits"] && 48 < f["fontSize"] < 73 && Min[f["margins"][[;; 2]]] >= 40]];
With[{f = FitTitleBand["Driven pendulum\nthe same cascade", 1080, band]},
  AssertTrue["a two-line title shrinks to the band's height", f["fits"] && Min[f["margins"][[3 ;;]]] >= 10]];

Print["-- Title that cannot fit, and none --"];
With[{f = FitTitleBand[StringRepeat["cascade ", 15], 1080, band]},
  AssertTrue["120 characters stop at the 48 px floor, marked as not fitting",
    !f["fits"] && f["atFloor"] && f["fontSize"] === 48 && ImageDimensions[f["image"]] === {1080, band}]];
AssertTrue["an empty title is accepted", FitTitleBand["", 1080, band]["fits"]];

Print["-- Non-ASCII title from the command line --"];
With[{rho = FromCharacterCode[961], sup = FromCharacterCode[{8315, 8310}]},
  AssertTrue["UTF-8 bytes (one character per byte) are decoded: rho, superscript minus six",
    DecodeCommandLineText[FromCharacterCode[{207, 129}]] === rho &&
    DecodeCommandLineText["10" <> FromCharacterCode[{226, 129, 187, 226, 129, 182}] <> " apart"] === "10" <> sup <> " apart"];
  AssertTrue["ASCII, text that is already Unicode, and Latin-1 that is not UTF-8 are left alone",
    DecodeCommandLineText["Double Pendulum"] === "Double Pendulum" && DecodeCommandLineText["a " <> rho] === "a " <> rho &&
    DecodeCommandLineText["caf" <> FromCharacterCode[233]] === "caf" <> FromCharacterCode[233] && DecodeCommandLineText[""] === ""];
  AssertTrue["the decoded title is one glyph per character: narrower than its undecoded bytes",
    With[{t = "Lorenz: the Lyapunov exponent against "},
      TitleBandMargins[RenderTitleBand[t <> rho, 1920, band, 73]][[1]] >
      TitleBandMargins[RenderTitleBand[t <> FromCharacterCode[{207, 129}], 1920, band, 73]][[1]]]]];

Print[""];
Print["Results: ", passed, " passed, ", failed, " failed."];
If[failed > 0, Exit[1], Exit[0]];
