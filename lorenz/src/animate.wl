(* ========================================================
   src/animate.wl — Lorenz attractor animation export

   Renders the growing trajectory as an animated GIF.
   The path is drawn in 3D projection (x-z plane, the
   classic "butterfly" view), with a colour gradient from
   cool blue (early) to red (recent) so the direction of
   travel is immediately readable.

   Optionally renders TWO trajectories side by side to
   visualise the butterfly effect.
   ======================================================== *)


(* GIF timing: frame delay and frame count come from stem-core's
   GIFFramePlan, which clamps the requested rate to 2-30 fps, rounds the
   frame delay to whole centiseconds (what the GIF format stores) and
   derives the frame count from that delay; main.wl then measures both
   files with SyncWAVToGIF. *)


(* ProjectXZ
   Project a {t,x,y,z} point onto the x-z plane (classic view). *)

ProjectXZ[pt_] := {pt[[2]], pt[[4]]}


(* TrajectoryColour
   Maps a fractional position along the trajectory (0..1)
   to a colour: deep blue → cyan → orange → red. *)

TrajectoryColour[frac_?NumericQ] :=
  Blend[{RGBColor[0.1,0.2,0.8],
         RGBColor[0.1,0.7,0.9],
         RGBColor[1.0,0.6,0.1],
         RGBColor[0.9,0.1,0.1]}, frac]


(* RenderFrame
   Draws the trajectory up to index k, coloured by time.
   plotRange — fixed {{xmin,xmax},{zmin,zmax}} for stability. *)

RenderFrame[solution_List, k_Integer, plotRange_, title_String:""] :=
  Module[
    {pts, n, segSize, segments, lines, dot},

    pts    = ProjectXZ /@ solution[[1 ;; k]];
    n      = Length[pts];
    segSize = Max[1, Floor[n / 200]];   (* ~200 colour segments *)

    segments = Partition[pts, segSize + 1, segSize, {1,1}];

    lines = MapIndexed[
      {TrajectoryColour[#2[[1]] / Length[segments]],
       Thickness[0.003],
       Line[#1]
      } &,
      segments
    ];

    (* Current position marker *)
    dot = {White, PointSize[0.018], Point[Last[pts]]};

    Graphics[
      {lines, dot},
      PlotRange   -> plotRange,
      Background  -> GrayLevel[0.08],
      ImageSize   -> {500, 420},
      Frame       -> True,
      FrameStyle  -> Directive[White, Thin],
      FrameLabel  -> {
        Style["x", White, 11],
        Style["z", White, 11]
      },
      PlotLabel   -> Style[title, White, 10],
      FrameTicks  -> None
    ]
  ]


(* ComputePlotRange
   Computes a fixed plot range from the full solution
   so the view does not jump between frames. *)

ComputePlotRange[solution_List] :=
  Module[{xs, zs, xpad, zpad},
    xs   = solution[[All, 2]];
    zs   = solution[[All, 4]];
    xpad = 0.05 * (Max[xs] - Min[xs]);
    zpad = 0.05 * (Max[zs] - Min[zs]);
    {{Min[xs] - xpad, Max[xs] + xpad},
     {Min[zs] - zpad, Max[zs] + zpad}}
  ]


(* ExportAnimation
   Builds frames and writes an animated GIF whose PLAYBACK DURATION
   matches targetDuration — normally the same trajectory duration
   (solution[[-1,1]]) used to size the accompanying WAV, so the GIF and
   its sonification stay in sync instead of the GIF racing through the
   whole trajectory in a few seconds while the audio plays for the
   simulation's real length.

   nFrames is a RENDER BUDGET, not a literal frame count: frameRate is
   solved as nFrames/targetDuration and then clamped to
   [2, 30] fps (stem-core GIFFramePlan) (2-30 fps) so a very short
   trajectory doesn't demand a strobing frame rate and a very long one
   doesn't demand an implausibly slow one — the frame COUNT is what
   flexes at the clamp boundary (recomputed as Round[frameRate *
   targetDuration]) so the actual playback duration equals
   targetDuration to within half a frame delay,.

   solution      — output of SolveLorenz
   filePath      — destination, e.g. "output/lorenz_animation.gif"
   targetDuration — desired GIF playback length in seconds
   nFrames       — frame-count budget at the nominal rate (default 150)
   title         — optional label shown on the animation

   Returns {actualNFrames, frameRate} so callers can report what was
   actually rendered (STEMDescribeGIF wants both). *)

ExportAnimation[solution_List, filePath_String, targetDuration_?NumericQ,
                nFrames_:150, title_String:"Lorenz Attractor"] :=
  Module[
    {plan, plotRange, indices, frames, frameRate, actualNFrames},

    plan      = GIFFramePlan[targetDuration, nFrames / targetDuration];
    frameRate = plan["FrameRate"];
    actualNFrames = plan["FrameCount"];

    plotRange = ComputePlotRange[solution];

    (* Indices into solution, evenly spaced, always ending at last point *)
    indices = Round[Subdivide[1, Length[solution], actualNFrames - 1]];
    indices = Max[2, #] & /@ indices;   (* at least 2 points to draw *)

    Print["  Rendering ", Length[indices], " frames at ", FmtDec[frameRate],
          " fps (", FmtDec[plan["FrameDelay"]], " s per frame, ",
        FmtDec[plan["GIFDuration"]], " s in total)."];

    frames = RenderFrame[solution, #, plotRange, title] & /@ indices;

    ExportGIF[frames, filePath, plan];
    {actualNFrames, frameRate}
  ]


(* ExportDualAnimation
   Side-by-side animation of two trajectories (butterfly effect).
   sol1, sol2 — outputs of SolveLorenzPair.
   targetDuration, nFrames — same meaning and sync purpose as in
   ExportAnimation; the accompanying WAV is sonified from sol1, so
   callers should pass sol1[[-1,1]] as targetDuration. *)

ExportDualAnimation[sol1_List, sol2_List, filePath_String,
                    targetDuration_?NumericQ, nFrames_:150] :=
  Module[
    {plan, allPts, plotRange, indices, frames, frameRate, actualNFrames},

    plan      = GIFFramePlan[targetDuration, nFrames / targetDuration];
    frameRate = plan["FrameRate"];
    actualNFrames = plan["FrameCount"];

    (* Compute a shared plot range covering both trajectories *)
    allPts   = Join[sol1, sol2];
    plotRange = ComputePlotRange[allPts];

    indices = Round[Subdivide[1, Length[sol1], actualNFrames - 1]];
    indices = Max[2, #] & /@ indices;

    Print["  Rendering ", Length[indices], " dual frames at ", FmtDec[frameRate],
          " fps (", FmtDec[plan["FrameDelay"]], " s per frame, ",
        FmtDec[plan["GIFDuration"]], " s in total)."];

    frames = Map[
      Function[k,
        GraphicsGrid[
          {{
            RenderFrame[sol1, Min[k, Length[sol1]], plotRange,
              "Trajectory 1"],
            RenderFrame[sol2, Min[k, Length[sol2]], plotRange,
              "Trajectory 2 (+0.001)"]
          }},
          Background  -> GrayLevel[0.08],
          ImageSize   -> {900, 380},
          Spacings    -> {0, 0}
        ]
      ],
      indices
    ];

    ExportGIF[frames, filePath, plan];
    {actualNFrames, frameRate}
  ]


(* ════════════════════════════════════════════════════════════════
   Chaos modes: divergence, lyapunov, maxima

   Timing contract (as oscillator/): the GIF lasts as long as the WAV; it
   holds its first frame during the spoken intro and its last during the
   outro. The header line is a fixed-size, non-wrapping Pane, so every
   frame has the same pixel size.
   ════════════════════════════════════════════════════════════════ *)

$lorenzBlue   = RGBColor[0.35, 0.75, 1.0];
$lorenzOrange = RGBColor[1.0, 0.6, 0.15];

LorenzHeaderPane[text_String, width_Integer] :=
  Pane[Style[text, White, 11, LineBreakWithin -> False], ImageSize -> {width, 20}, Alignment -> Center,
       ImageSizeAction -> "Clip"];


(* ── Divergence mode ─────────────────────────────────────────────── *)

(* Left: the last `trail` time units of both trajectories in the x-z
   plane (blue: from (1, 1, 1); orange: delta higher in z, drawn first so
   the two look like one until they separate). Right: Log10 of the
   distance against t up to now, with delta and the top (20) as dashed
   lines. *)
RenderLorenzDivergenceFrame[pair_Association, an_Association, tNow_?NumericQ, xzRange_List, yRange_List,
                            Optional[trail_?NumericQ, 3.0]] :=
  Module[{tEnd = pair["tEnd"], tt, pa, pb, left, sel, plot, dNow, header},
    tt = Range[Max[0.0, tNow - trail], Max[tNow, 0.02], 0.02];
    pa = Transpose[{pair["a"][[1]][tt], pair["a"][[3]][tt]}];
    pb = Transpose[{pair["b"][[1]][tt], pair["b"][[3]][tt]}];
    left = Graphics[{
        {$lorenzOrange, AbsoluteThickness[2.5], Line[pb]},
        {$lorenzBlue, AbsoluteThickness[1.2], Line[pa]},
        {$lorenzOrange, PointSize[0.03], Point[Last[pb]]},
        {$lorenzBlue, PointSize[0.02], Point[Last[pa]]}},
      PlotRange -> xzRange, AspectRatio -> 1, ImageSize -> {300, 300}, Background -> Black, Frame -> True,
      FrameStyle -> Directive[White, Thin], FrameTicksStyle -> Directive[White, 9],
      FrameLabel -> {Style["x", White, 10], Style["z", White, 10]}];
    sel = Select[Transpose[{an["ts"], an["d"]}][[;; ;; 10]], #[[1]] <= tNow &];
    plot = Graphics[{
        {GrayLevel[0.45], Dashed, Line[{{0, Log10[pair["delta"]]}, {tEnd, Log10[pair["delta"]]}}],
                                  Line[{{0, Log10[an["top"]]}, {tEnd, Log10[an["top"]]}}]},
        {White, AbsoluteThickness[1.2], If[Length[sel] > 1, Line[{#[[1]], Log10[Max[#[[2]], 10^-16]]} & /@ sel], {}]}},
      PlotRange -> {{0, tEnd}, yRange}, AspectRatio -> 1, ImageSize -> {300, 300}, Background -> Black,
      Frame -> True, FrameStyle -> Directive[White, Thin], FrameTicksStyle -> Directive[White, 9],
      FrameLabel -> {Style["t", White, 10], Style["Log10 distance", White, 10]}];
    dNow = Norm[Through[pair["a"][tNow]] - Through[pair["b"][tNow]]];
    header = "\[Rho] = " <> FmtDec[pair["params"]["rho"], 2] <> "   \[Delta] = " <> LorenzSci[pair["delta"]] <>
      "   t = " <> LorenzFixed[tNow, 1] <> "   distance = " <> LorenzSci[dNow];
    Grid[{{LorenzHeaderPane[header, 600], SpanFromLeft}, {left, plot}}, Background -> Black, Spacings -> {1, 0.6}]
  ];

AnimateLorenzDivergence[pair_Association, an_Association, outGIF_String, timing_Association,
                        Optional[fps_?NumericQ, 10]] :=
  Module[{plan, tEnd = pair["tEnd"], times, tSims, ts, xs, zs, xzRange, yr, frames},
    plan  = GIFFramePlan[timing["total"], fps];
    times = (Range[plan["FrameCount"]] - 0.5) * plan["FrameDelay"];
    tSims = Clip[(times - timing["intro"]) / timing["secondsPerUnit"], {0.0, tEnd}];
    ts = Range[0.0, tEnd, 0.02];
    xs = Join[pair["a"][[1]][ts], pair["b"][[1]][ts]]; zs = Join[pair["a"][[3]][ts], pair["b"][[3]][ts]];
    xzRange = {MinMax[xs] + {-1.5, 1.5}, MinMax[zs] + {-1.5, 1.5}};
    yr = {Floor[Log10[Max[Min[an["d"]], 10^-16]]], Max[2, Ceiling[Log10[Max[an["d"]]]]]};
    Print["  Rendering ", plan["FrameCount"], " frames at ", FmtDec[plan["FrameRate"]], " fps (",
          FmtDec[plan["FrameDelay"]], " s per frame, ", FmtDec[plan["GIFDuration"]], " s in total)."];
    frames = RenderLorenzDivergenceFrame[pair, an, #, xzRange, yr] & /@ tSims;
    ExportGIF[frames, outGIF, plan];
    {plan["FrameCount"], plan["FrameRate"]}
  ];


(* ── Lyapunov mode ───────────────────────────────────────────────── *)

(* lambda1 (cyan), lambda2 (grey) and lambda3 (dark grey, where it lies
   inside the plot) against rho, drawn from left to right as the sweep
   advances; a white line at 0, the floor of the sound dashed, the two
   bifurcations (rho = 1 and rho_H) as dashed vertical lines, a red
   cursor. One grid step per secondsPerStep. *)
RenderLorenzLyapunovFrame[rhos_List, ex_List, upToStep_Integer, yRange_List, floor_?NumericQ, markerRhos_List] :=
  Module[{cur = rhos[[upToStep]], pts, inside},
    pts[j_] := Transpose[{rhos[[;; upToStep]], ex[[;; upToStep, j]]}];
    inside[p_] := Select[p, yRange[[1]] <= #[[2]] <= yRange[[2]] &];
    Graphics[{
        {GrayLevel[0.7], Line[{{First[rhos], 0}, {Last[rhos], 0}}]},
        {GrayLevel[0.45], Dashed, Line[{{First[rhos], floor}, {Last[rhos], floor}}]},
        Map[{Dashed, GrayLevel[0.55], Line[{{#, yRange[[1]]}, {#, yRange[[2]]}}]} &, markerRhos],
        {GrayLevel[0.35], PointSize[0.005], Point[inside[pts[3]]]},
        {GrayLevel[0.6], PointSize[0.005], Point[inside[pts[2]]]},
        {RGBColor[0.2, 0.9, 0.9], AbsoluteThickness[1.4], Line[pts[1]]},
        {Red, Thickness[0.004], Line[{{cur, yRange[[1]]}, {cur, yRange[[2]]}}]}},
      PlotRange -> {MinMax[rhos] + {-1, 1} 10^-9, yRange}, AspectRatio -> 0.7, Background -> Black,
      ImageSize -> {600, 420}, Frame -> True, FrameStyle -> Directive[White, Thin],
      FrameTicksStyle -> Directive[White, 9],
      FrameLabel -> {Style["\[Rho]", White, 11], Style["Lyapunov exponents (per time unit)", White, 11]},
      PlotLabel -> Style["Lorenz system: \[Rho] = " <> LorenzFixed[cur, 2] <>
        "   \[Lambda]1 = " <> LorenzFixed[ex[[upToStep, 1]], 3], White, 11],
      Axes -> False]
  ];

AnimateLorenzLyapunov[rhos_List, ex_List, floor_?NumericQ, markerRhos_List, outGIF_String,
                      timing_Association, Optional[nFrames_Integer, 150]] :=
  Module[{plan, n = Length[rhos], times, indices, yr, frames},
    yr = {Min[-3.0, floor - 0.2], Max[1.0, Max[ex[[All, 1]]]] + 0.2};
    plan = GIFFramePlan[timing["total"], nFrames / timing["total"]];
    times   = (Range[plan["FrameCount"]] - 0.5) * plan["FrameDelay"];
    indices = Clip[Floor[(times - timing["intro"]) / timing["stepDuration"]] + 1, {1, n}];
    Print["  Rendering ", Length[indices], " exponent-curve frames at ", FmtDec[plan["FrameRate"]], " fps (",
          FmtDec[plan["FrameDelay"]], " s per frame, ", FmtDec[plan["GIFDuration"]], " s in total)."];
    frames = RenderLorenzLyapunovFrame[rhos, ex, #, yr, floor, markerRhos] & /@ indices;
    ExportGIF[frames, outGIF, plan];
    {plan["FrameCount"], plan["FrameRate"]}
  ];


(* ── Maxima mode ─────────────────────────────────────────────────── *)

(* z_{n+1} against z_n, accumulating: the pairs whose second maximum has
   been played are white dots, the latest one orange; the diagonal
   z_{n+1} = z_n and the cusp (dashed) are drawn from the start. *)
RenderLorenzMapFrame[zm_List, upTo_Integer, range_List, cusp_?NumericQ] :=
  Module[{pairs = Partition[zm[[;; Max[upTo, 1]]], 2, 1], header},
    header = "Lorenz map, \[Rho] = 28   maximum " <> ToString[upTo] <> " of " <> ToString[Length[zm]] <>
      "   z = " <> LorenzFixed[zm[[Max[upTo, 1]]], 2];
    Grid[{{LorenzHeaderPane[header, 480]},
      {Graphics[{
          {GrayLevel[0.45], Line[{{range[[1]], range[[1]]}, {range[[2]], range[[2]]}}]},
          {GrayLevel[0.45], Dashed, Line[{{cusp, range[[1]]}, {cusp, range[[2]]}}]},
          {White, PointSize[0.008], If[pairs =!= {}, Point[pairs], {}]},
          {$lorenzOrange, PointSize[0.022], If[pairs =!= {}, Point[Last[pairs]], {}]}},
        PlotRange -> {range, range}, AspectRatio -> 1, ImageSize -> {480, 480}, Background -> Black,
        Frame -> True, FrameStyle -> Directive[White, Thin], FrameTicksStyle -> Directive[White, 9],
        FrameLabel -> {Style["z_n", White, 11], Style["z_{n+1}", White, 11]}]}},
      Background -> Black, Spacings -> {1, 0.6}]
  ];

AnimateLorenzMap[zm_List, cusp_?NumericQ, outGIF_String, timing_Association, Optional[fps_?NumericQ, 4]] :=
  Module[{plan, n = Length[zm], times, indices, range, frames},
    plan = GIFFramePlan[timing["total"], fps];
    times   = (Range[plan["FrameCount"]] - 0.5) * plan["FrameDelay"];
    indices = Clip[Floor[(times - timing["intro"]) / timing["noteDuration"]] + 1, {1, n}];
    range = With[{mm = MinMax[zm]}, mm + {-0.05, 0.05} (mm[[2]] - mm[[1]])];
    Print["  Rendering ", Length[indices], " map frames at ", FmtDec[plan["FrameRate"]], " fps (",
          FmtDec[plan["FrameDelay"]], " s per frame, ", FmtDec[plan["GIFDuration"]], " s in total)."];
    frames = RenderLorenzMapFrame[zm, #, range, cusp] & /@ indices;
    ExportGIF[frames, outGIF, plan];
    {plan["FrameCount"], plan["FrameRate"]}
  ];
