(* ========================================================
   trajectory/src/animate.wl — the XY plot with a moving cursor

   The curves as an Abaqus XY plot shows them: white ground, a frame
   with a grid, time across and displacement up, a boxed legend with
   the column names. The curves differ in colour and in dashing, so
   they can be told apart without colour. A vertical cursor moves at
   the sound's pace.

   Timing contract (dynamical's and oscillator's): the GIF covers the
   whole WAV; the cursor waits at the first sample during the spoken
   intro, moves with the sound and rests at the last sample during the
   outro. Frame i shows the moment heard in the middle of its display
   interval.

   Public: TrajectoryCursorTimes, TrajectoryPlotRange,
           RenderTrajectoryFrame, AnimateTrajectory
   ======================================================== *)

(* red, blue, green as in Abaqus/CAE, in shades that also differ in
   lightness *)
$trajectoryCurveStyles = {
  {RGBColor[0.80, 0.10, 0.10], AbsoluteThickness[1.8]},
  {RGBColor[0.10, 0.30, 0.80], AbsoluteThickness[1.8], AbsoluteDashing[{7, 3}]},
  {RGBColor[0.05, 0.50, 0.25], AbsoluteThickness[1.8], AbsoluteDashing[{2, 3}]}};

$trajectoryPlotPoints = 1500;   (* at most this many points per drawn curve *)

(* TrajectoryCursorTimes — the data time shown by each frame.
   timing: "intro" (s before the motion starts), "secondsPerSecond",
   "total"; plan: a GIFFramePlan. *)
TrajectoryCursorTimes[plan_Association, timing_Association, {t0_?NumericQ, t1_?NumericQ}] :=
  Clip[t0 + ((Range[plan["FrameCount"]] - 0.5) * plan["FrameDelay"] - timing["intro"]) / timing["secondsPerSecond"],
       {t0, t1}];

(* the vertical range: every curve with a 6 % margin, at least 1e-6 high *)
TrajectoryPlotRange[rows_?MatrixQ] :=
  With[{mm = MinMax[rows[[All, 2 ;;]]]},
    mm + {-1, 1} Max[0.06 (mm[[2]] - mm[[1]]), 5.*^-7]];

(* the static part of every frame: curves (thinned to
   $trajectoryPlotPoints points), built once *)
TrajectoryCurves[rows_?MatrixQ] :=
  With[{step = Max[1, Ceiling[Length[rows] / $trajectoryPlotPoints]]},
    Table[Append[$trajectoryCurveStyles[[j - 1]], Line[rows[[1 ;; -1 ;; step, {1, j}]]]], {j, 2, Length[First[rows]]}]];

TrajectoryLegend[names_List] :=
  Framed[Grid[MapIndexed[
      {Graphics[Append[$trajectoryCurveStyles[[#2[[1]]]], Line[{{0, 0}, {1, 0}}]], ImageSize -> {36, 10},
         PlotRange -> {{0, 1}, {-1, 1}}, AspectRatio -> Full],
       Style[#1, Black, 11, FontFamily -> "Helvetica"]} &, names],
    Alignment -> Left, Spacings -> {0.6, 0.3}],
   Background -> White, FrameStyle -> GrayLevel[0.3], FrameMargins -> 5];

RenderTrajectoryFrame[curves_List, legend_, tNow_?NumericQ, {t0_, t1_}, yRange_List, labels_List, header_String] :=
  Graphics[{curves,
      {GrayLevel[0.1], AbsoluteThickness[1.5], Line[{{tNow, yRange[[1]]}, {tNow, yRange[[2]]}}]},
      Inset[legend, Scaled[{0.98, 0.97}], Scaled[{1, 1}]]},
    PlotRange -> {{t0, t1}, yRange}, PlotRangePadding -> None, PlotRangeClipping -> True,
    AspectRatio -> 0.56, ImageSize -> {600, 380}, ImagePadding -> {{62, 16}, {44, 28}},
    Background -> White, Frame -> True, FrameStyle -> Directive[Black, AbsoluteThickness[1]],
    FrameTicksStyle -> Directive[Black, 10, FontFamily -> "Helvetica"],
    GridLines -> Automatic, GridLinesStyle -> Directive[GrayLevel[0.8], AbsoluteThickness[0.6]],
    FrameLabel -> (Style[#, Black, 11, FontFamily -> "Helvetica"] & /@ labels),
    PlotLabel -> Style[header, Black, 11, FontFamily -> "Helvetica"]];

(* AnimateTrajectory — returns {frameCount, frameRate}.
   names: the value columns; units: {displacement unit, time unit}. *)
AnimateTrajectory[rows_?MatrixQ, names_List, units_List, title_String, outGIF_String, timing_Association,
                  fps_?NumericQ] :=
  Module[{plan, span = {rows[[1, 1]], rows[[-1, 1]]}, times, curves, legend, yRange, labels, frames},
    plan   = GIFFramePlan[timing["total"], fps];
    times  = TrajectoryCursorTimes[plan, timing, span];
    curves = TrajectoryCurves[rows];
    legend = TrajectoryLegend[names];
    yRange = TrajectoryPlotRange[rows];
    labels = {"Time [" <> units[[2]] <> "]", "Displacement [" <> units[[1]] <> "]"};
    Print["  Rendering ", plan["FrameCount"], " frames at ", FmtDec[plan["FrameRate"]], " fps (",
          FmtDec[plan["FrameDelay"]], " s per frame, ", FmtDec[plan["GIFDuration"]], " s in total)."];
    frames = Map[RenderTrajectoryFrame[curves, legend, #, span, yRange, labels,
        title <> "   t = " <> ToString[NumberForm[#, {8, 2}, ExponentFunction -> (Null &)], OutputForm] <> " " <> units[[2]]] &, times];
    ExportGIF[frames, outGIF, plan];
    {plan["FrameCount"], plan["FrameRate"]}
  ];
