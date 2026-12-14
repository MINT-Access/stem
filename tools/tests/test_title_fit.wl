#!/usr/bin/env wolframscript

(* Exit 1 if this file stops before its Results line (syntax error, abort,
   uncaught Throw): stem-core/tests/harness.wl. *)
Get[FileNameJoin[{DirectoryName[$InputFileName], "..", "..", "stem-core", "tests", "harness.wl"}]];
STEMTestGuard[];

(* tools/tests/test_title_fit.wl -- the video tool's title band
   (tools/src/video_pipeline.wl): a long title shrinks until it fits, a
   title that fits keeps the default size, one that cannot fit stops the
   run before a file is written. *)

$root = FileNameJoin[{DirectoryName[$InputFileName], "..", ".."}];
Get[FileNameJoin[{$root, "stem-core", "init.wl"}]];
Get[FileNameJoin[{$root, "tools", "src", "video_pipeline.wl"}]];

passed = 0; failed = 0;
AssertTrue[label_String, condition_] :=
  If[TrueQ[condition], Print["  PASS  ", label]; passed++, Print["  FAIL  ", label]; failed++];

band = Round[TitleBandFraction * 1080];
long = "Driven pendulum: the same cascade";

Print["-- Title that fits --"];
With[{f = FitTitleBand["Double Pendulum", 1080, band]},
  AssertTrue["a short title keeps the default size", f["fits"] && f["fontSize"] === f["defaultFontSize"] === 73];
  AssertTrue["and is the same image as at that size",
    ImageData[f["image"]] === ImageData[RenderTitleBand["Double Pendulum", 1080, band, 73]]]];
With[{f = FitTitleBand[long, 1920, band]},
  AssertTrue["the long title keeps the default size in workshop", f["fits"] && f["fontSize"] === 73]];

Print["-- Title that is too long --"];
With[{f = FitTitleBand[long, 1080, band], atDefault = TitleBandMargins[RenderTitleBand[long, 1080, band, 73]]},
  AssertTrue["at the default size it reaches the linkedin edges", Min[atDefault[[;; 2]]] < 10];
  AssertTrue["it is made smaller and fits", f["fits"] && 30 <= f["fontSize"] < 73];
  AssertTrue["with at least 40 px on each side", Min[f["margins"][[;; 2]]] >= 40];
  AssertTrue["and is no smaller than needed",
    Min[TitleBandMargins[RenderTitleBand[long, 1080, band, f["fontSize"] + 1]][[;; 2]]] < 40];
  AssertTrue["the band keeps its size", ImageDimensions[f["image"]] === {1080, band}];
  AssertTrue["BuildTitleBandImage returns the fitted band",
    ImageData[BuildTitleBandImage[long, 1080, band]] === ImageData[f["image"]]]];
With[{f = FitTitleBand["Driven pendulum\nthe same cascade", 1080, band]},
  AssertTrue["a two-line title shrinks to the band's height", f["fits"] && Min[f["margins"][[3 ;;]]] >= 10]];

Print["-- Title that cannot fit, and none --"];
AssertTrue["120 characters do not fit", !FitTitleBand[StringRepeat["cascade ", 15], 1080, band]["fits"]];
With[{out = FileNameJoin[{$TemporaryDirectory, "stem_title_fit_test.mp4"}]},
  Quiet[DeleteFile[out]];
  With[{r = MakePresentationVideo["none.gif", "none.wav", StringRepeat["cascade ", 15], "linkedin", out]},
    AssertTrue["the run stops with a reason and writes nothing",
      r["aborted"] && StringContainsQ[r["reason"], "shorter title"] && !FileExistsQ[out]]]];
AssertTrue["an empty title is accepted", FitTitleBand["", 1080, band]["fits"]];

Print[""];
Print["Results: ", passed, " passed, ", failed, " failed."];
If[failed > 0, Exit[1], Exit[0]];
