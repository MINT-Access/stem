(* waves/src/animate.wl — GIF and PNG rendering for wave propagation *)

(* GIF timing. AnimateRipple/AnimateInterference take a targetDuration (the
   same audio duration sonify.wl used to size the WAV) and a frame-count
   RENDER BUDGET (not a literal frame count). stem-core's GIFFramePlan clamps
   nFrames/targetDuration to 2-30 fps, rounds the frame delay to whole
   centiseconds (what the GIF format stores) and derives the frame count
   from that delay, so playback duration matches targetDuration to within
   half a frame delay. *)

(* Map scalar u in [-1,1] to RGB: negative -> blue, zero -> white, positive -> red *)
DispColor[u_?NumericQ] :=
  With[{v = Clip[N[u], {-1.0, 1.0}]},
    If[v >= 0.0,
      {1.0, 1.0 - v, 1.0 - v},
      {1.0 + v, 1.0 + v, 1.0}
    ]];

(* Render GIF and PNG for ripple mode.
   GIF: false-colour animation with listening-point dots, played back over
   targetDuration seconds (matching the sonification's WAV duration).
   PNG: Plot3D surface at final time.
   nFrames is a render budget, not a literal frame count -- see the
   GIF timing note above. *)
(* WavesFrame — one GIF frame from an RGB raster, scaled up by a whole
   factor with nearest-neighbour resampling (pixels and the LP dot stay
   sharp). ImageSize on an Image is only a display hint: ExportGIF writes
   an Image at its data size, so until v1.8 the ripple GIF was 60 x 60 px
   and the interference GIF 80 x 40 px instead of the 280 and 480 x 240
   the ImageSize values asked for. *)
WavesFrame[raster_List, factor_Integer] :=
  ImageResize[Image[raster, ColorSpace -> "RGB"], Scaled[factor], Resampling -> "Nearest"];

AnimateRipple[model_Association, outDir_String, targetDuration_?NumericQ,
              nFrames_:150] :=
  Module[{plan, solR, lpX, r, tEnd, maxR,
          frameRateR, nFramesR, frameTimesR, nPxR, maxAmpR,
          lpDotPx, framesR, raster, outGIFR, outPNGR},
    solR  = model["solR"];
    lpX   = model["lpX"];
    r     = model["r"];
    tEnd  = model["tEnd"];
    maxR  = model["maxR"];

    plan        = GIFFramePlan[targetDuration, nFrames / targetDuration];
    frameRateR  = plan["FrameRate"];
    nFramesR    = plan["FrameCount"];
    frameTimesR = N @ Rescale[Range[nFramesR], {1, nFramesR}, {0.1, tEnd}];
    nPxR        = 70;   (* x 4 = 280 px GIF frames, see WavesFrame *)
    maxAmpR     = Max[0.01, 0.8 * Max[Abs @ Table[
      solR[0.0, 0.0, t],
      {t, Rescale[Range[5], {1, 5}, {0.1, 0.4}]}]]];

    lpDotPx = Map[
      Function[xLP,
        {Round[nPxR / 2 + xLP / r * nPxR / 2],
         Round[nPxR / 2]}],
      lpX];

    framesR = Table[
      Module[{raster, img},
        raster = Table[
          With[{
            xv = N[r * (j - nPxR/2.0) / (nPxR / 2.0)],
            yv = N[r * (nPxR/2.0 - i) / (nPxR / 2.0)]
          },
            If[xv^2 + yv^2 <= (0.99 * r)^2,
              DispColor[solR[xv, yv, t] / maxAmpR],
              {0.08, 0.08, 0.08}
            ]],
          {i, 1, nPxR}, {j, 1, nPxR}];
        Do[
          With[{pj = lpDotPx[[k, 1]], pi = lpDotPx[[k, 2]]},
            If[1 <= pi <= nPxR && 1 <= pj <= nPxR,
              raster[[pi, pj]] = {1.0, 0.9, 0.0}]],
          {k, Length[lpX]}];
        WavesFrame[raster, 4]
      ],
      {t, frameTimesR}];

    outGIFR = FileNameJoin[{outDir, "ripple.gif"}];
    ExportGIF[framesR, outGIFR, plan];
    STEMDescribeGIF[outGIFR, nFramesR, frameRateR];

    outPNGR = FileNameJoin[{outDir, "ripple.png"}];
    ExportPNG[outPNGR,
      Plot3D[solR[x, y, tEnd],
        {x, -r, r}, {y, -r, r},
        RegionFunction -> Function[{xp, yp, z}, xp^2 + yp^2 <= (0.97*r)^2],
        PlotRange      -> {-maxAmpR, maxAmpR} * 0.6,
        ColorFunction  -> "TemperatureMap",
        Mesh -> None, Boxed -> False, Axes -> False,
        BoxRatios  -> {2, 2, 0.7},
        ImageSize  -> 400,
        Background -> Black,
        ViewPoint  -> {2.0, -3.0, 1.5}]];
    Print["  PNG: ", outPNGR]
  ];

(* Render GIF and PNG for interference mode.
   GIF: animation with moving LP dot and green source dots, played back
   over targetDuration seconds (matching the sonification's WAV duration).
   PNG: final frame showing the settled fringe pattern.
   nFrames is a render budget, not a literal frame count -- see the
   GIF timing note above. *)
AnimateInterference[model_Association, outDir_String, targetDuration_?NumericQ,
                    nFrames_:150] :=
  Module[{plan, solI, tankW, tankH, tEnd, xLPMin, xLPMax, yLP, x1s, x2s, maxI,
          frameRateI, nFramesI, frameTimesI, nPxW, nPxH, maxAmpI, framesI, outGIFI, outPNGI},
    solI   = model["solI"];
    tankW  = model["tankW"];
    tankH  = model["tankH"];
    tEnd   = model["tEnd"];
    xLPMin = model["xLPMin"];
    xLPMax = model["xLPMax"];
    yLP    = model["yLP"];
    x1s    = model["x1s"];
    x2s    = model["x2s"];
    maxI   = model["maxI"];

    plan        = GIFFramePlan[targetDuration, nFrames / targetDuration];
    frameRateI  = plan["FrameRate"];
    nFramesI    = plan["FrameCount"];
    frameTimesI = N @ Rescale[Range[nFramesI], {1, nFramesI}, {0.1, tEnd}];
    nPxW        = 80;
    nPxH        = 40;
    maxAmpI     = Max[0.01,
      Max[Abs @ Table[
        solI[0.0, 0.0, t],
        {t, Rescale[Range[4], {1, 4}, {tEnd * 0.7, tEnd}]}]]];

    framesI = Table[
      Module[{raster, lpXNow, lpPxCol, lpPxRow},
        raster = Table[
          DispColor[solI[
            N[tankW * (j - nPxW/2.0) / nPxW],
            N[tankH * (nPxH/2.0 - i) / nPxH],
            t] / maxAmpI],
          {i, 1, nPxH}, {j, 1, nPxW}];
        lpXNow  = If[t < tEnd/2.0, 0.0,
                     Rescale[t, {tEnd/2.0, tEnd}, {xLPMin, xLPMax}]];
        lpPxCol = Round[nPxW * (lpXNow / tankW + 0.5)];
        lpPxRow = Round[nPxH * (0.5 - yLP / tankH)];
        If[1 <= lpPxRow <= nPxH && 1 <= lpPxCol <= nPxW,
          raster[[lpPxRow, lpPxCol]] = {1.0, 0.95, 0.0}];
        Do[
          With[{
            sc = Round[nPxW * (xs / tankW + 0.5)],
            sr = Round[nPxH / 2]},
            If[1 <= sr <= nPxH && 1 <= sc <= nPxW,
              raster[[sr, sc]] = {0.3, 1.0, 0.3}]],
          {xs, {x1s, x2s}}];
        WavesFrame[raster, 6]
      ],
      {t, frameTimesI}];

    outGIFI = FileNameJoin[{outDir, "interference.gif"}];
    ExportGIF[framesI, outGIFI, plan];
    STEMDescribeGIF[outGIFI, nFramesI, frameRateI];

    outPNGI = FileNameJoin[{outDir, "interference.png"}];
    ExportPNG[outPNGI, Last[framesI]];
    Print["  PNG: ", outPNGI]
  ];
