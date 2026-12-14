(* ========================================================
   oscillator/src/animate.wl — iterate mode GIF

   Two panels: the pendulum (rod and bob at the current angle, with a bar
   at the top showing the drive cos(omega t)), and the phase portrait
   (wrapped phi against phi') with the last drive period as a trail and
   the Poincare samples so far as dots, grey during the transient and
   orange after it.

   Timing contract (dynamical's): the GIF covers the whole WAV; the
   picture waits at t = 0 during the spoken intro, moves with the sound
   (secondsPerPeriod seconds per drive period) and rests at the end
   during the outro. Frame i shows the moment heard in the middle of its
   display interval.
   ======================================================== *)

$oscillatorOrange = RGBColor[1.0, 0.6, 0.15];

(* PhasePortraitLines — {phi wrapped, phi'} points split where the wrapped
   angle jumps across +-Pi, so a roll over the top leaves no line across
   the panel. *)
PhasePortraitLines[pts_List] :=
  Line /@ Select[Split[pts, Abs[#1[[1]] - #2[[1]]] < Pi &], Length[#] > 1 &];

RenderOscillatorFrame[run_Association, tNow_?NumericQ, vMax_?NumericQ, transient_Integer,
                      rotationsNow_Integer] :=
  Module[{T = run["T"], p = run["params"], phi, trailT, trail, nNow, poin, pend, phase, cycle, header},
    phi = run["phi"][tNow];
    trailT = Range[Max[0.0, tNow - T], tNow, T / 240.0];
    trail = Transpose[{WrapAngle[run["phi"][trailT]], run["dphi"][trailT]}];
    nNow  = Floor[tNow / T + 10^-9];
    poin  = Table[{WrapAngle[run["phi"][n T]], run["dphi"][n T], n}, {n, 0, nNow}];
    cycle = Min[nNow + 1, run["periods"]];

    pend = Graphics[{
        {GrayLevel[0.35], Dashed, Circle[{0, 0}, 1.0]},
        {GrayLevel[0.5], Line[{{-0.5, 1.22}, {0.5, 1.22}}]},
        {$oscillatorOrange, AbsoluteThickness[5],
         Line[{{0, 1.22}, {0.5 Cos[p["omega"] tNow], 1.22}}]},
        {White, AbsoluteThickness[3], Line[{{0, 0}, {Sin[phi], -Cos[phi]}}]},
        {White, Disk[{0, 0}, 0.04]},
        {RGBColor[0.35, 0.75, 1.0], Disk[{Sin[phi], -Cos[phi]}, 0.11]},
        Text[Style["drive", GrayLevel[0.7], 10], {-0.75, 1.22}]},
      PlotRange -> {{-1.35, 1.35}, {-1.3, 1.4}}, ImageSize -> {300, 300}, Background -> Black];

    phase = Graphics[{
        {GrayLevel[0.3], Line[{{-Pi, 0}, {Pi, 0}}], Line[{{0, -vMax}, {0, vMax}}]},
        {RGBColor[0.35, 0.75, 1.0], AbsoluteThickness[1.5], PhasePortraitLines[trail]},
        {GrayLevel[0.55], PointSize[0.018], Point[Cases[poin, {a_, b_, n_} /; n < transient :> {a, b}]]},
        {$oscillatorOrange, PointSize[0.022], Point[Cases[poin, {a_, b_, n_} /; n >= transient :> {a, b}]]},
        {White, PointSize[0.03], Point[Last[trail]]}},
      PlotRange -> {{-Pi, Pi}, {-vMax, vMax}}, AspectRatio -> 1, ImageSize -> {300, 300},
      Background -> Black, Frame -> True, FrameStyle -> Directive[White, Thin],
      FrameTicksStyle -> Directive[White, 9],
      FrameLabel -> {Style["\[Phi] wrapped (rad)", White, 10], Style["\[Phi]' (rad/s)", White, 10]}];

    header = Style[
      "\[Gamma] = " <> FmtDec[run["gamma"], 4] <> "   t = " <> FmtDec[tNow / T, 1] <> " T   cycle " <>
        ToString[cycle] <> "/" <> ToString[run["periods"]] <> "   net rotations " <> ToString[rotationsNow] <>
        If[nNow >= transient, "   after the transient", "   transient"],
      White, 11];
    (* fixed-size, non-wrapping header, so a longer line (more rotations)
       cannot change the frame's pixel size or wrap out of view *)
    Grid[{{Pane[Style[header, LineBreakWithin -> False], ImageSize -> {600, 20}, Alignment -> Center,
                ImageSizeAction -> "Clip"], SpanFromLeft}, {pend, phase}},
      Background -> Black, Spacings -> {1, 0.6}]
  ];

(* AnimateIterate — timing holds "intro", "secondsPerPeriod", "total".
   Returns {frameCount, frameRate}. *)
AnimateIterate[run_Association, outGIF_String, timing_Association, transient_Integer,
               Optional[fps_?NumericQ, 10]] :=
  Module[{plan, T = run["T"], nP = run["periods"], times, tSims, vMax, frames},
    plan  = GIFFramePlan[timing["total"], fps];
    times = (Range[plan["FrameCount"]] - 0.5) * plan["FrameDelay"];
    tSims = Clip[(times - timing["intro"]) / timing["secondsPerPeriod"], {0.0, N[nP]}] * T;
    vMax  = 1.08 Max[Abs[run["dphi"][Range[0.0, nP T, T / 200.0]]]];
    Print["  Rendering ", plan["FrameCount"], " frames at ", FmtDec[plan["FrameRate"]], " fps (",
          FmtDec[plan["FrameDelay"]], " s per frame, ", FmtDec[plan["GIFDuration"]], " s in total)."];
    frames = Map[RenderOscillatorFrame[run, #, vMax, transient, RotationCount[run["phi0"], run["phi"][#]]] &, tSims];
    ExportGIF[frames, outGIF, plan];
    {plan["FrameCount"], plan["FrameRate"]}
  ];


(* ── Sweep mode: progressive bifurcation diagram ─────────────────── *)

(* Dynamical's sweep picture and timing contract: gamma across, the
   plotted quantity up; the Poincare samples of each step appear as dots
   when its notes are heard, a red cursor marks the current gamma, dashed
   grey lines the markers (first period doubling, chaos onset, first
   window). The diagram waits at the first step during the intro and
   rests complete during the outro; a 150-frame budget, so GIFFramePlan's
   2 fps floor sets the rate for these long sweeps, as in dynamical. *)
(* SweepPlotRange — the diagram's vertical range, computed once from every
   sample of the sweep, so the axis stands still between frames.
   setting "fit": the plotted samples with a 5 % margin of their span on
   each side. "full", and "fit" when the wrapped angles span more than
   half the circle (the pendulum rolls; overview): the whole circle for
   phi; phi' has no circle, so there it is all samples with the 4 %
   margin used before this setting existed.
   gammaMax (a number, or None for the whole sweep) leaves the samples of
   larger gammas out of the range, for a clip that ends before the sweep
   does; RenderSweepFrame then draws no dots outside the axis.
   Returns <|"range", "used" ("fit" | "full"), "angleSpan"|>. *)
$sweepPlotRanges = {"fit", "full"};

SweepPlotRange[sweep_Association, quantity_String, setting_String, gammaMax_: None] :=
  Module[{samples, mm, span, angleSpan, used},
    samples = If[NumericQ[gammaMax],
      Pick[sweep["samples"], # <= gammaMax + 10^-9 & /@ sweep["gammas"]], sweep["samples"]];
    mm   = MinMax[SweepQuantity[#, quantity] & /@ samples];
    span = Max[10^-6, mm[[2]] - mm[[1]]];
    angleSpan = Subtract @@ Reverse[MinMax[SweepQuantity[#, "phi"] & /@ samples]];
    used = If[setting === "full" || angleSpan > Pi, "full", "fit"];
    <|"range" -> Which[
        used === "fit",     mm + {-1, 1} 0.05 span,
        quantity === "phi", N[{-Pi, Pi}],
        True,               mm + {-1, 1} 0.04 span],
      "used" -> used, "angleSpan" -> angleSpan|>
  ];

RenderSweepFrame[sweep_Association, vals_List, upToStep_Integer, yRange_List, markerGammas_List,
                 quantity_String] :=
  Module[{gs = sweep["gammas"], pts, cur, per, header},
    pts = Select[Flatten[Table[Map[{gs[[k]], #} &, vals[[k]]], {k, upToStep}], 1],
      yRange[[1]] <= #[[2]] <= yRange[[2]] &];
    cur = gs[[upToStep]];
    per = sweep["periods"][[upToStep]];
    header = "\[Gamma] = " <> FmtDec[cur, 4] <> "   " <>
      If[IntegerQ[per], "period " <> ToString[per], "no period up to " <> ToString[sweep["testedUpTo"]]];
    Graphics[{
        {PointSize[0.0025], RGBColor[0.2, 0.9, 0.9], Point[pts]},
        Map[{Dashed, GrayLevel[0.55], Line[{{#, yRange[[1]]}, {#, yRange[[2]]}}]} &, markerGammas],
        {Red, Thickness[0.004], Line[{{cur, yRange[[1]]}, {cur, yRange[[2]]}}]}},
      PlotRange  -> {MinMax[gs] + {-1, 1} 10^-9, yRange},
      Background -> Black, ImageSize -> {600, 420}, AspectRatio -> 0.7, Frame -> True,
      FrameStyle -> Directive[White, Thin],
      FrameLabel -> {Style["\[Gamma]", White, 11],
                     Style[If[quantity === "phi", "\[Phi] (wrapped) at t = n T", "\[Phi]' at t = n T"], White, 11]},
      PlotLabel  -> Style["Driven damped pendulum: " <> header, White, 11],
      Axes -> False]
  ];

AnimateSweep[sweep_Association, quantity_String, markerSteps_Association, outGIF_String,
             timing_Association, yr_List, Optional[nFrames_Integer, 150]] :=
  Module[{plan, nSteps = Length[sweep["gammas"]], vals, times, indices, frames, mg},
    vals = SweepQuantity[#, quantity] & /@ sweep["samples"];
    mg   = sweep["gammas"][[Values[markerSteps]]];
    plan = GIFFramePlan[timing["total"], nFrames / timing["total"]];
    times   = (Range[plan["FrameCount"]] - 0.5) * plan["FrameDelay"];
    indices = Clip[Floor[(times - timing["intro"]) / timing["stepDuration"]] + 1, {1, nSteps}];
    Print["  Rendering ", Length[indices], " bifurcation-diagram frames at ", FmtDec[plan["FrameRate"]],
          " fps (", FmtDec[plan["FrameDelay"]], " s per frame, ", FmtDec[plan["GIFDuration"]], " s in total)."];
    frames = RenderSweepFrame[sweep, vals, #, yr, mg, quantity] & /@ indices;
    ExportGIF[frames, outGIF, plan];
    {plan["FrameCount"], plan["FrameRate"]}
  ];


(* ── Divergence mode ─────────────────────────────────────────────── *)

(* Left: both pendulums (blue: from -Pi/2, orange: from -Pi/2 + delta),
   drawn one over the other, so they look like one until they separate.
   Right: Log10|delta phi| against t up to now, with the start separation
   and |delta phi| = Pi as dashed lines. The header has the same fixed
   size as iterate mode's. Same timing contract: still during the intro,
   secondsPerPeriod per drive period, still during the outro. *)
$divergenceBlue = RGBColor[0.35, 0.75, 1.0];

RenderDivergenceFrame[dr_Association, an_Association, tNow_?NumericQ, yRange_List] :=
  Module[{a = dr["a"], b = dr["b"], T = dr["a"]["T"], p = dr["a"]["params"], pa, pb, pend, plot, sel, header},
    pa = a["phi"][tNow]; pb = b["phi"][tNow];
    pend = Graphics[{
        {GrayLevel[0.35], Dashed, Circle[{0, 0}, 1.0]},
        {GrayLevel[0.5], Line[{{-0.5, 1.22}, {0.5, 1.22}}]},
        {$oscillatorOrange, AbsoluteThickness[5], Line[{{0, 1.22}, {0.5 Cos[p["omega"] tNow], 1.22}}]},
        {$oscillatorOrange, AbsoluteThickness[3], Line[{{0, 0}, {Sin[pb], -Cos[pb]}}]},
        {$oscillatorOrange, Disk[{Sin[pb], -Cos[pb]}, 0.11]},
        {$divergenceBlue, AbsoluteThickness[3], Line[{{0, 0}, {Sin[pa], -Cos[pa]}}]},
        {$divergenceBlue, Disk[{Sin[pa], -Cos[pa]}, 0.08]},
        {White, Disk[{0, 0}, 0.04]},
        Text[Style["drive", GrayLevel[0.7], 10], {-0.75, 1.22}]},
      PlotRange -> {{-1.35, 1.35}, {-1.3, 1.4}}, ImageSize -> {300, 300}, Background -> Black];
    sel = Select[Transpose[{an["ts"], an["d"]}][[;; ;; 20]], #[[1]] <= tNow &];
    plot = Graphics[{
        {GrayLevel[0.45], Dashed, Line[{{0, Log10[dr["delta"]]}, {a["periods"] T, Log10[dr["delta"]]}}],
                                  Line[{{0, Log10[N[Pi]]}, {a["periods"] T, Log10[N[Pi]]}}]},
        {White, AbsoluteThickness[1.2], If[Length[sel] > 1, Line[{#[[1]], Log10[Max[#[[2]], 10^-12]]} & /@ sel], {}]}},
      PlotRange -> {{0, a["periods"] T}, yRange}, AspectRatio -> 1, ImageSize -> {300, 300},
      Background -> Black, Frame -> True, FrameStyle -> Directive[White, Thin], FrameTicksStyle -> Directive[White, 9],
      FrameLabel -> {Style["t (drive periods)", White, 10], Style["Log10 |\[CapitalDelta]\[Phi]|", White, 10]}];
    header = Style["\[Gamma] = " <> FmtDec[dr["gamma"], 4] <> "   \[CapitalDelta] = " <> FmtN[dr["delta"], 2] <>
      "   t = " <> FmtDec[tNow / T, 1] <> " T   |\[CapitalDelta]\[Phi]| = " <> FmtN[Abs[pb - pa], 3], White, 11];
    Grid[{{Pane[Style[header, LineBreakWithin -> False], ImageSize -> {600, 20}, Alignment -> Center,
                ImageSizeAction -> "Clip"], SpanFromLeft}, {pend, plot}},
      Background -> Black, Spacings -> {1, 0.6}]
  ];

AnimateDivergence[dr_Association, an_Association, outGIF_String, timing_Association, Optional[fps_?NumericQ, 10]] :=
  Module[{plan, nP = dr["a"]["periods"], T = dr["a"]["T"], times, tSims, yr, frames},
    plan  = GIFFramePlan[timing["total"], fps];
    times = (Range[plan["FrameCount"]] - 0.5) * plan["FrameDelay"];
    tSims = Clip[(times - timing["intro"]) / timing["secondsPerPeriod"], {0.0, N[nP]}] * T;
    yr = {Max[-12, Floor[Log10[Max[Min[an["d"]], 10^-12]]]], 1};
    Print["  Rendering ", plan["FrameCount"], " frames at ", FmtDec[plan["FrameRate"]], " fps (",
          FmtDec[plan["FrameDelay"]], " s per frame, ", FmtDec[plan["GIFDuration"]], " s in total)."];
    frames = RenderDivergenceFrame[dr, an, #, yr] & /@ tSims;
    ExportGIF[frames, outGIF, plan];
    {plan["FrameCount"], plan["FrameRate"]}
  ];


(* ── Lyapunov mode ───────────────────────────────────────────────── *)

(* lambda1 (cyan) and lambda2 (grey) against gamma, drawn from left to
   right as the sweep advances, a white line at lambda = 0, the floor of
   the sound as a dashed line, the markers as dashed grey lines and a
   red cursor; sweep mode's timing (one grid step per secondsPerStep).
   lambda2 is drawn only when it lies within the plot range. *)
RenderLyapunovFrame[gs_List, l1_List, l2_List, upToStep_Integer, yRange_List, floor_?NumericQ,
                    markerGammas_List] :=
  Module[{cur = gs[[upToStep]], pts1, pts2},
    pts1 = Transpose[{gs[[;; upToStep]], l1[[;; upToStep]]}];
    pts2 = Select[Transpose[{gs[[;; upToStep]], l2[[;; upToStep]]}], yRange[[1]] <= #[[2]] <= yRange[[2]] &];
    Graphics[{
        {GrayLevel[0.7], Line[{{First[gs], 0}, {Last[gs], 0}}]},
        {GrayLevel[0.45], Dashed, Line[{{First[gs], floor}, {Last[gs], floor}}]},
        Map[{Dashed, GrayLevel[0.55], Line[{{#, yRange[[1]]}, {#, yRange[[2]]}}]} &, markerGammas],
        {GrayLevel[0.5], PointSize[0.004], Point[pts2]},
        {RGBColor[0.2, 0.9, 0.9], AbsoluteThickness[1.2], Line[pts1]},
        {Red, Thickness[0.004], Line[{{cur, yRange[[1]]}, {cur, yRange[[2]]}}]}},
      PlotRange -> {MinMax[gs] + {-1, 1} 10^-9, yRange}, AspectRatio -> 0.7,
      Background -> Black, ImageSize -> {600, 420}, Frame -> True, FrameStyle -> Directive[White, Thin],
      FrameLabel -> {Style["\[Gamma]", White, 11], Style["Lyapunov exponent (per drive period)", White, 11]},
      PlotLabel -> Style["Driven damped pendulum: \[Gamma] = " <> FmtDec[cur, 4] <> "   \[Lambda]1 = " <>
        FmtN[l1[[upToStep]], 3], White, 11],
      Axes -> False]
  ];

AnimateLyapunovDDP[gs_List, l1_List, l2_List, floor_?NumericQ, markerSteps_Association, outGIF_String,
                   timing_Association, Optional[nFrames_Integer, 150]] :=
  Module[{plan, n = Length[gs], times, indices, yr, frames},
    yr = {Min[floor, Min[l1]] - 0.2, Max[0.5, Max[l1]] + 0.2};
    plan = GIFFramePlan[timing["total"], nFrames / timing["total"]];
    times   = (Range[plan["FrameCount"]] - 0.5) * plan["FrameDelay"];
    indices = Clip[Floor[(times - timing["intro"]) / timing["stepDuration"]] + 1, {1, n}];
    Print["  Rendering ", Length[indices], " exponent-curve frames at ", FmtDec[plan["FrameRate"]], " fps (",
          FmtDec[plan["FrameDelay"]], " s per frame, ", FmtDec[plan["GIFDuration"]], " s in total)."];
    frames = RenderLyapunovFrame[gs, l1, l2, #, yr, floor, gs[[Values[markerSteps]]]] & /@ indices;
    ExportGIF[frames, outGIF, plan];
    {plan["FrameCount"], plan["FrameRate"]}
  ];
