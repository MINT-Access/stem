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
RenderSweepFrame[sweep_Association, vals_List, upToStep_Integer, yRange_List, markerGammas_List,
                 quantity_String] :=
  Module[{gs = sweep["gammas"], pts, cur, per, header},
    pts = Flatten[Table[Map[{gs[[k]], #} &, vals[[k]]], {k, upToStep}], 1];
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
             timing_Association, Optional[nFrames_Integer, 150]] :=
  Module[{plan, nSteps = Length[sweep["gammas"]], vals, yr, times, indices, frames, mg},
    vals = SweepQuantity[#, quantity] & /@ sweep["samples"];
    yr   = MinMax[vals] + {-1, 1} 0.04 Max[10^-6, Subtract @@ Reverse[MinMax[vals]]];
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
