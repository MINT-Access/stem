(* ========================================================
   src/model.wl — Lorenz system ODE definition and solver

   The Lorenz equations (Lorenz, 1963):
       x'(t) = sigma * (y - x)
       y'(t) = x * (rho - z) - y
       z'(t) = x * y - beta * z

   Classic chaotic parameters: sigma=10, rho=28, beta=8/3.
   The solution forms a strange attractor — bounded but
   never periodic, sensitive to initial conditions.
   ======================================================== *)


(* SolveLorenz
   Input:  params — Association with keys:
             Sigma, Rho, Beta,
             InitX, InitY, InitZ,
             TimeEnd, TimeStep
   Output: list of {t, x, y, z} quadruples *)

SolveLorenz[params_Association] := Module[
  {sigma, rho, beta, x0, y0, z0, tEnd, dt, sol, times},

  sigma = params["Sigma"];
  rho   = params["Rho"];
  beta  = params["Beta"];
  x0    = params["InitX"];
  y0    = params["InitY"];
  z0    = params["InitZ"];
  tEnd  = params["TimeEnd"];
  dt    = params["TimeStep"];

  sol = NDSolve[
    {
      x'[t] == sigma * (y[t] - x[t]),
      y'[t] == x[t] * (rho - z[t]) - y[t],
      z'[t] == x[t] * y[t] - beta * z[t],
      x[0]  == x0,
      y[0]  == y0,
      z[0]  == z0
    },
    {x, y, z},
    {t, 0, tEnd},
    MaxStepSize -> dt
  ];

  times = Range[0, tEnd, dt];

  {#,
   x[#] /. sol[[1]],
   y[#] /. sol[[1]],
   z[#] /. sol[[1]]
  } & /@ times
]


(* SolveRossler
   The Rössler system (Rössler, 1976):
       x'(t) = -y - z
       y'(t) = x + a·y
       z'(t) = b + z·(x - c)

   With classic parameters a=0.2, b=0.2, c=5.7 the system
   produces a strange attractor with a characteristic slow
   outward spiral in the x-y plane and a sharp return via
   z-excursions.  Not stiff, so no special solver method.

   Input:  params — Association with keys:
             A, B, C,
             InitX, InitY, InitZ,
             TimeEnd, TimeStep
   Output: list of {t, x, y, z} quadruples (same structure
           as SolveLorenz, so the rest of the pipeline is
           attractor-agnostic). *)

SolveRossler[params_Association] :=
  Module[{a, b, c, x0, y0, z0, tEnd, dt, sol, times},

    a    = params["A"];
    b    = params["B"];
    c    = params["C"];
    x0   = params["InitX"];
    y0   = params["InitY"];
    z0   = params["InitZ"];
    tEnd = params["TimeEnd"];
    dt   = params["TimeStep"];

    sol = NDSolve[
      {
        x'[t] == -y[t] - z[t],
        y'[t] == x[t] + a * y[t],
        z'[t] == b + z[t] * (x[t] - c),
        x[0]  == x0,
        y[0]  == y0,
        z[0]  == z0
      },
      {x, y, z},
      {t, 0, tEnd},
      MaxStepSize -> dt
    ];

    times = Range[0, tEnd, dt];

    {#,
     x[#] /. sol[[1]],
     y[#] /. sol[[1]],
     z[#] /. sol[[1]]
    } & /@ times
  ]


(* DiscardTransient
   Drops the first tTransient seconds of a {t, x, y, z} solution sampled
   every dt from t = 0, and restarts its time column at 0, so what
   remains is the retained part of the run with times 0, dt, 2 dt, ...
   main.wl integrates for transient + duration and calls this before
   sonification, animation and CSV export, the same way the Lyapunov
   checks discard their own transient before measuring. *)
DiscardTransient[solution_List, tTransient_?NumericQ] :=
  Module[{dt, n, kept},
    If[tTransient <= 0, Return[solution]];
    dt   = solution[[2, 1]] - solution[[1, 1]];
    n    = Round[tTransient / dt];
    kept = Drop[solution, n];
    MapThread[Prepend[Rest[#1], #2] &, {kept, (Range[Length[kept]] - 1) * dt}]
  ];

(* $lorenzPresets
   Named runs for lorenz mode, selected with simulation.lorenz.preset
   (main.wl) or the ACTIVE PRESET line of experiment.wl. TimeEnd is the
   retained duration; simulation.lorenz.transient_seconds is discarded
   before it. Outputs are lorenz_audio_<preset>.wav,
   lorenz_animation_<preset>.gif, lorenz_trajectory_<preset>.csv.
   "stable" uses rho = 20, not 24: at rho = 24 a chaotic set coexists
   with the stable fixed points (24.06 < rho < 24.74), and a 30 s run
   from (1,1,1) is all chaotic transient (measured: still at speed 75 at
   t = 30). At rho = 20 the fixed points' slowest eigenvalue has real
   part -0.155, and after the 5 s transient the state is within 0.5 of
   C+ or C- for the last 15 s of the 30 s (measured end distance 0.04,
   speed 0.4). rho = 15 or 13 settle faster (end distance 1e-4, 3e-6)
   but sit still for most of the 30 s; 20 keeps an audible spiral for
   half the run. *)
$lorenzPresets = <|
  "classic"   -> <|"Sigma" -> 10.0, "Rho" -> 28.0,  "Beta" -> 8/3, "TimeEnd" -> 40.0,  "Dual" -> False,
                   "desc" -> "classic chaotic attractor"|>,
  "butterfly" -> <|"Sigma" -> 10.0, "Rho" -> 28.0,  "Beta" -> 8/3, "TimeEnd" -> 30.0,  "Dual" -> True,
                   "desc" -> "two trajectories 0.001 apart, side by side in the animation"|>,
  "stable"    -> <|"Sigma" -> 10.0, "Rho" -> 20.0,  "Beta" -> 8/3, "TimeEnd" -> 30.0,  "Dual" -> False,
                   "desc" -> "rho = 20, a spiral settling onto a fixed point"|>,
  "wild"      -> <|"Sigma" -> 10.0, "Rho" -> 99.96, "Beta" -> 8/3, "TimeEnd" -> 20.0,  "Dual" -> False,
                   "desc" -> "rho = 99.96, a wilder chaotic regime"|>,
  "slow"      -> <|"Sigma" -> 4.0,  "Rho" -> 28.0,  "Beta" -> 8/3, "TimeEnd" -> 60.0,  "Dual" -> False,
                   "desc" -> "sigma = 4, slower mixing"|>,
  "rho9996"   -> <|"Sigma" -> 10.0, "Rho" -> 99.96, "Beta" -> 8/3, "TimeEnd" -> 120.0, "Dual" -> False,
                   "desc" -> "rho = 99.96 for 120 s, the GIF frame-rate stress test"|>
|>;

(* LorenzPresetParams — the SolveLorenz params of a preset, started
   from (1, 1, 1) with timestep 0.005 (TimeEnd is the retained part). *)
LorenzPresetParams[name_String] :=
  Join[KeyTake[$lorenzPresets[name], {"Sigma", "Rho", "Beta", "TimeEnd"}],
       <|"InitX" -> 1.0, "InitY" -> 1.0, "InitZ" -> 1.0, "TimeStep" -> 0.005|>];


(* SolveLorenzPair
   Solves two trajectories with nearly identical initial conditions.
   Used to demonstrate sensitive dependence (butterfly effect).
   epsilon — tiny perturbation added to InitX of the second trajectory.
   Returns {solution1, solution2}. *)

SolveLorenzPair[params_Association, epsilon_:0.001] := Module[
  {params2},
  params2 = ReplacePart[params,
    Key["InitX"] -> params["InitX"] + epsilon];
  {SolveLorenz[params], SolveLorenz[params2]}
]


(* LorenzDivergence
   Computes Euclidean distance between two trajectories at each time step.
   Input:  sol1, sol2 — outputs of SolveLorenz
   Output: list of {t, distance} pairs *)

LorenzDivergence[sol1_List, sol2_List] :=
  MapThread[
    {#1[[1]],
     Sqrt[
       (#1[[2]] - #2[[2]])^2 +
       (#1[[3]] - #2[[3]])^2 +
       (#1[[4]] - #2[[4]])^2
     ]
    } &,
    {sol1, sol2}
  ]


(* ────────────────────────────────────────────────────────────
   Correctness checks — diagnostic-only (print PASS/FAIL, never
   abort), per blackbody/AGENTS.md §3. `lorenz` and `rossler` have
   genuinely different mathematical structure (Lorenz's phase-space
   divergence is position-independent; Rossler's is not), so checks
   are NOT assumed to transfer between systems without verification
   — see AGENTS.md for what was actually checked before writing
   these.
   ──────────────────────────────────────────────────────────── *)

(* Check 1 (exact, but a DIFFERENT claim per system) — phase-space
   divergence nabla.f = d(fx)/dx + d(fy)/dy + d(fz)/dz. For Lorenz this
   is position-INDEPENDENT, equal to -(sigma+1+beta) everywhere; for
   Rossler it is NOT constant, equal to a+x-c (genuinely depends on
   x — verified symbolically before writing this check, see AGENTS.md).
   Both LorenzDivergenceCheck and RosslerDivergenceCheck redefine their
   system's fx,fy,fz symbolically (the same functional form
   SolveLorenz/SolveRossler's NDSolve equations use) and take the
   partial derivatives via D[], rather than hardcoding either closed
   form as the computation itself — an independent calculus check of
   the claimed formula, not a restatement of it. Evaluated at several
   ARBITRARY (x,y,z) points, not points on the attractor, since neither
   claim says anything special about the attractor itself. Do NOT
   write a "constant divergence" check for Rossler — that claim is
   simply false for it; RosslerDivergenceCheck instead verifies the
   position-DEPENDENT formula holds at each test point independently
   (not that the values agree with each other, which they should not). *)
LorenzDivergenceAt[a_?NumericQ, b_?NumericQ, c_?NumericQ,
                   sigma_?NumericQ, rho_?NumericQ, beta_?NumericQ] :=
  Module[{xs, ys, zs, fx, fy, fz},
    fx = sigma * (ys - xs);
    fy = xs * (rho - zs) - ys;
    fz = xs * ys - beta * zs;
    (D[fx, xs] + D[fy, ys] + D[fz, zs]) /. {xs -> a, ys -> b, zs -> c}
  ];

LorenzDivergenceCheck[sigma_?NumericQ, rho_?NumericQ, beta_?NumericQ,
                      nTest_Integer:6, tolerance_:10^-9] :=
  Module[{testPoints, divergences, expected, maxErr},
    testPoints = {{0.0, 0.0, 0.0}, {10.0, -10.0, 20.0}, {-15.0, 25.0, 5.0},
                  {1.0, 1.0, 1.0}, {-30.0, -30.0, 50.0}, {7.5, -12.3, 33.1}}[[1 ;; nTest]];
    divergences = Map[LorenzDivergenceAt[#[[1]], #[[2]], #[[3]], sigma, rho, beta] &, testPoints];
    expected = -(sigma + 1.0 + beta);
    maxErr = Max[Abs[divergences - expected]];
    <| "testPoints" -> testPoints, "divergences" -> divergences,
       "expected" -> expected, "maxError" -> maxErr, "pass" -> maxErr < tolerance |>
  ];

RosslerDivergenceAt[a_?NumericQ, b_?NumericQ, c_?NumericQ,
                    aP_?NumericQ, bP_?NumericQ, cP_?NumericQ] :=
  Module[{xs, ys, zs, gx, gy, gz},
    gx = -ys - zs;
    gy = xs + aP * ys;
    gz = bP + zs * (xs - cP);
    (D[gx, xs] + D[gy, ys] + D[gz, zs]) /. {xs -> a, ys -> b, zs -> c}
  ];

RosslerDivergenceCheck[aP_?NumericQ, bP_?NumericQ, cP_?NumericQ,
                       nTest_Integer:6, tolerance_:10^-9] :=
  Module[{testPoints, divergences, expectedPerPoint, maxErr},
    testPoints = {{0.0, 0.0, 0.0}, {10.0, -10.0, 20.0}, {-15.0, 25.0, 5.0},
                  {1.0, 1.0, 1.0}, {-30.0, -30.0, 50.0}, {7.5, -12.3, 33.1}}[[1 ;; nTest]];
    divergences = Map[RosslerDivergenceAt[#[[1]], #[[2]], #[[3]], aP, bP, cP] &, testPoints];
    expectedPerPoint = Map[aP + #[[1]] - cP &, testPoints];
    maxErr = Max[Abs[divergences - expectedPerPoint]];
    <| "testPoints" -> testPoints, "divergences" -> divergences,
       "expectedPerPoint" -> expectedPerPoint, "maxError" -> maxErr, "pass" -> maxErr < tolerance |>
  ];


(* Check 2 (both systems, exact) — known equilibria satisfy f=0. *)
LorenzRHSAt[{x_?NumericQ, y_?NumericQ, z_?NumericQ},
           sigma_?NumericQ, rho_?NumericQ, beta_?NumericQ] :=
  {sigma * (y - x), x * (rho - z) - y, x * y - beta * z};

(* LorenzEquilibriumCheck — origin (trivial) plus the nonzero pair
   C+/C- = (+-Sqrt[beta(rho-1)], +-Sqrt[beta(rho-1)], rho-1), the more
   informative equilibria (they exist only for rho>1, and are exactly
   the two points the strange attractor's two "wings" wind around for
   rho>24.74). *)
LorenzEquilibriumCheck[sigma_?NumericQ, rho_?NumericQ, beta_?NumericQ,
                       tolerance_:10^-8] :=
  Module[{originVal, r, cPlus, cMinus, cPlusVal, cMinusVal, maxErr},
    originVal = LorenzRHSAt[{0.0, 0.0, 0.0}, sigma, rho, beta];
    r      = Sqrt[beta * (rho - 1.0)];
    cPlus  = {r, r, rho - 1.0};
    cMinus = {-r, -r, rho - 1.0};
    cPlusVal  = LorenzRHSAt[cPlus, sigma, rho, beta];
    cMinusVal = LorenzRHSAt[cMinus, sigma, rho, beta];
    maxErr = Max[Abs[Join[originVal, cPlusVal, cMinusVal]]];
    <| "origin" -> originVal, "cPlus" -> cPlus, "cPlusVal" -> cPlusVal,
       "cMinus" -> cMinus, "cMinusVal" -> cMinusVal,
       "maxError" -> maxErr, "pass" -> maxErr < tolerance |>
  ];

RosslerRHSAt[{x_?NumericQ, y_?NumericQ, z_?NumericQ},
            a_?NumericQ, b_?NumericQ, c_?NumericQ] :=
  {-y - z, x + a * y, b + z * (x - c)};

(* RosslerEquilibriumCheck — derived (not assumed) from setting all
   three RHS components to zero: -y-z=0 => z=-y; x+a*y=0 => y=-x/a
   (so z=x/a); substituting into b+z(x-c)=0 gives a quadratic in x,
   a*x^2 - c*x + a*b == 0 (equivalently the y-quadratic
   a*y^2+c*y+b==0 falls out the same way — verified both forms agree
   via WL's own Solve before writing this closed form), with roots
   x = (c +- Sqrt[c^2-4ab])/2. *)
RosslerEquilibria[a_?NumericQ, b_?NumericQ, c_?NumericQ] :=
  Module[{disc, xPlus, xMinus},
    disc   = c^2 - 4.0 * a * b;
    xPlus  = (c + Sqrt[disc]) / 2.0;
    xMinus = (c - Sqrt[disc]) / 2.0;
    {{xPlus, -xPlus / a, xPlus / a}, {xMinus, -xMinus / a, xMinus / a}}
  ];

RosslerEquilibriumCheck[a_?NumericQ, b_?NumericQ, c_?NumericQ, tolerance_:10^-6] :=
  Module[{equilibria, vals, maxErr},
    equilibria = RosslerEquilibria[a, b, c];
    vals   = RosslerRHSAt[#, a, b, c] & /@ equilibria;
    maxErr = Max[Abs[Flatten[vals]]];
    <| "equilibria" -> equilibria, "vals" -> vals,
       "maxError" -> maxErr, "pass" -> maxErr < tolerance |>
  ];


(* Check 3 (both systems, empirical benchmark, generous tolerance) —
   largest Lyapunov exponent via Benettin's renormalization method:
   integrate a reference and a perturbed trajectory forward by a
   fixed short interval, measure the perturbation's growth factor,
   renormalize it back to the original small size (keeping its new
   direction), repeat, and average the log-growth rate over many
   renormalization steps. A NAIVE single-perturbation growth-rate fit
   (integrate once, measure once) is NOT reliable here — verified
   this empirically while building this check: an early attempt
   without periodic renormalization was sensitive to the initial
   transient before the perturbation aligns with the dominant
   Lyapunov direction, and underestimated lambda1 substantially.
   A FIXED (not random) initial perturbation direction converges
   just as reliably as a random one, since Benettin's method aligns
   any generic direction with the dominant Lyapunov direction within
   a handful of renormalization steps — verified across multiple
   random seeds and a fixed direction while calibrating dtRenorm/
   nSteps below; using a fixed direction makes this check fully
   deterministic (no SeedRandom needed). *)
BenettinLyapunov[stepFn_, state0_List, dtRenorm_?NumericQ, nSteps_Integer, d0_?NumericQ] :=
  Module[{ref, pert, sumLog = 0.0, refNext, pertNext, d1, dir},
    ref  = state0;
    pert = state0 + d0 * Normalize[{1.0, 0.0, 0.0}];
    Do[
      refNext  = stepFn[ref, dtRenorm];
      pertNext = stepFn[pert, dtRenorm];
      d1  = Norm[pertNext - refNext];
      sumLog += Log[d1 / d0];
      dir  = (pertNext - refNext) / d1;
      ref  = refNext;
      pert = refNext + d0 * dir,
      {nSteps}
    ];
    sumLog / (nSteps * dtRenorm)
  ];

(* Single-step integrators for BenettinLyapunov, dt-parametrised
   (independent of SolveLorenz/SolveRossler's own fixed-TimeEnd
   solvers — these integrate a short, caller-chosen dt each call). *)
LorenzStep[state_List, dt_?NumericQ, sigma_?NumericQ, rho_?NumericQ, beta_?NumericQ] :=
  Module[{x0, y0, z0, sol},
    {x0, y0, z0} = state;
    sol = NDSolve[
      {x'[t] == sigma * (y[t] - x[t]), y'[t] == x[t] * (rho - z[t]) - y[t],
       z'[t] == x[t] * y[t] - beta * z[t], x[0] == x0, y[0] == y0, z[0] == z0},
      {x, y, z}, {t, 0, dt}, MaxStepSize -> dt / 20.0];
    {x[dt], y[dt], z[dt]} /. First[sol]
  ];

RosslerStep[state_List, dt_?NumericQ, a_?NumericQ, b_?NumericQ, c_?NumericQ] :=
  Module[{x0, y0, z0, sol},
    {x0, y0, z0} = state;
    sol = NDSolve[
      {x'[t] == -y[t] - z[t], y'[t] == x[t] + a * y[t], z'[t] == b + z[t] * (x[t] - c),
       x[0] == x0, y[0] == y0, z[0] == z0},
      {x, y, z}, {t, 0, dt}, MaxStepSize -> dt / 20.0];
    {x[dt], y[dt], z[dt]} /. First[sol]
  ];

(* LorenzLyapunovCheck — settles onto the attractor (20 time-unit
   transient from (1,1,1)) before renormalizing, dtRenorm/nSteps
   calibrated across 3 fixed-direction and 3 random-direction trials
   to converge consistently to within ~3% of the commonly-cited
   lambda1~0.905 (sigma=10,rho=28,beta=8/3) — generous 30% tolerance
   deliberately, since this is an empirical literature comparison,
   not an exact relation (contrast with checks 1-2's tight
   tolerances). *)
LorenzLyapunovCheck[sigma_?NumericQ, rho_?NumericQ, beta_?NumericQ,
                    Optional[benchmark_?NumericQ, 0.905], Optional[tolerance_?NumericQ, 0.30]] :=
  Module[{start, lambda1, relErr},
    start   = LorenzStep[{1.0, 1.0, 1.0}, 20.0, sigma, rho, beta];
    lambda1 = BenettinLyapunov[LorenzStep[#1, #2, sigma, rho, beta] &, start, 0.2, 400, 10^-8];
    relErr  = Abs[lambda1 - benchmark] / benchmark;
    <| "lambda1" -> lambda1, "benchmark" -> benchmark, "relError" -> relErr,
       "pass" -> lambda1 > 0 && relErr < tolerance |>
  ];

(* RosslerLyapunovCheck — same method, different transient/renormal-
   ization timescale: Rossler's slow spiral-and-fold dynamics need a
   longer settle time (100 vs 20 time units) and a longer
   renormalization interval (dtRenorm=2.0 vs 0.2) to converge —
   verified empirically: dtRenorm=1.0 gave noisier, seed-dependent
   estimates (~0.065-0.094 spread), while dtRenorm=2.0 converged
   consistently to ~0.065-0.069 across both fixed and random initial
   perturbation directions, matching the commonly-cited lambda1~0.07
   (a=b=0.2,c=5.7) within the same generous tolerance. *)
RosslerLyapunovCheck[a_?NumericQ, b_?NumericQ, c_?NumericQ,
                     Optional[benchmark_?NumericQ, 0.07], Optional[tolerance_?NumericQ, 0.30]] :=
  Module[{start, lambda1, relErr},
    start   = RosslerStep[{1.0, 1.0, 1.0}, 100.0, a, b, c];
    lambda1 = BenettinLyapunov[RosslerStep[#1, #2, a, b, c] &, start, 2.0, 400, 10^-8];
    relErr  = Abs[lambda1 - benchmark] / benchmark;
    <| "lambda1" -> lambda1, "benchmark" -> benchmark, "relError" -> relErr,
       "pass" -> lambda1 > 0 && relErr < tolerance |>
  ];


(* Check 4 (both systems, sanity) — trajectory stays bounded: no
   Overflow[]/Underflow[]/Indeterminate/ComplexInfinity anywhere in
   the solution, and no coordinate exceeds a generous magnitude limit.
   NOTE: Overflow[] passes BOTH NumericQ and NumberQ as True in WL —
   a naive `Max[Abs[...]] < limit` comparison would silently fail to
   catch it (the comparison itself stays unevaluated rather than
   returning True/False), discovered and worked around in henon/'s
   own TrajectoryIsBounded. FreeQ against the literal head is what
   actually catches it, checked first. *)
TrajectoryBoundedCheck[solution_List, limit_:1000] :=
  Module[{allCoords = Flatten[solution[[All, 2 ;; 4]]]},
    <| "pass" ->
      FreeQ[allCoords, Overflow[] | Underflow[] | Indeterminate | ComplexInfinity | DirectedInfinity[___]] &&
      Max[Abs[allCoords]] < limit |>
  ];


(* ════════════════════════════════════════════════════════════════
   Chaos modes: divergence, lyapunov, maxima
   (Lorenz 1963; Strogatz, Nonlinear Dynamics and Chaos, chapter 9)

   The three modes use sigma = 10, beta = 8/3 and start from (1, 1, 1),
   with rho from the preset. They number their own correctness checks
   1-10 (1-2 divergence, 3-6 lyapunov, 7-10 maxima); these are not the
   four checks of lorenz mode above.
   ════════════════════════════════════════════════════════════════ *)

$lorenzChaosStart   = {1.0, 1.0, 1.0};
$lorenzChaosMaxStep = 0.005;     (* lorenz mode's simulation.timestep *)
$lorenzLambda1Reference = 0.9056;  (* the largest exponent at rho = 28 *)

(* LorenzChaosParams — sigma = 10, beta = 8/3 exactly, the given rho. *)
LorenzChaosParams[rho_?NumericQ] := <|"sigma" -> 10.0, "rho" -> N[rho], "beta" -> 8.0 / 3.0|>;

(* LorenzFlow — {x, y, z} as interpolating functions over 0..tEnd, with
   the integrator settings of lorenz mode (SolveLorenz): NDSolve's
   automatic method and tolerances, MaxStepSize 0.005. MaxSteps Infinity
   only lifts the step limit for the long runs. *)
LorenzFlow[p_Association, start_List, tEnd_?NumericQ] :=
  Module[{x, y, z, t, s = p["sigma"], r = p["rho"], b = p["beta"]},
    NDSolveValue[{
        x'[t] == s (y[t] - x[t]),
        y'[t] == x[t] (r - z[t]) - y[t],
        z'[t] == x[t] y[t] - b z[t],
        x[0] == start[[1]], y[0] == start[[2]], z[0] == start[[3]]},
      {x, y, z}, {t, 0, tEnd}, MaxStepSize -> $lorenzChaosMaxStep, MaxSteps -> Infinity]
  ];

(* LorenzSpeedAt — |velocity| from the right-hand side at lists x, y, z. *)
LorenzSpeedAt[p_Association, x_, y_, z_] :=
  Sqrt[(p["sigma"] (y - x))^2 + (x (p["rho"] - z) - y)^2 + (x y - p["beta"] z)^2];

(* LorenzFixedPoint — C+ = (Sqrt[b (rho - 1)], Sqrt[b (rho - 1)], rho - 1), for rho > 1. *)
LorenzFixedPoint[p_Association] :=
  With[{c = Sqrt[p["beta"] (p["rho"] - 1.0)]}, {c, c, p["rho"] - 1.0}];

(* LorenzHopfRho — rho_H = sigma (sigma + b + 3) / (sigma - b - 1), where
   C+ and C- lose stability (24.7368 for sigma = 10, b = 8/3). *)
LorenzHopfRho[p_Association] :=
  p["sigma"] (p["sigma"] + p["beta"] + 3.0) / (p["sigma"] - p["beta"] - 1.0);

(* LorenzOriginExponents — the eigenvalues at the origin, largest first:
   -b and the two roots of s^2 + (sigma + 1) s + sigma (1 - rho) = 0
   (real for rho >= 0). *)
LorenzOriginExponents[p_Association] :=
  Module[{s = p["sigma"], disc},
    disc = (s + 1.0)^2 - 4.0 s (1.0 - p["rho"]);
    Reverse[Sort[Re[{-p["beta"], (-(s + 1.0) + Sqrt[disc + 0.0 I]) / 2.0, (-(s + 1.0) - Sqrt[disc + 0.0 I]) / 2.0}]]]
  ];

(* LorenzLogSlope — least-squares slope of Log[y] against t for {t, y} pairs. *)
LorenzLogSlope[pts_List] :=
  LeastSquares[Transpose[{ConstantArray[1.0, Length[pts]], pts[[All, 1]]}], Log[pts[[All, 2]]]][[2]];

(* LorenzLocalPeaks — the {t, y} local maxima of y on a grid (grid values, no refinement). *)
LorenzLocalPeaks[ts_List, ys_List] :=
  Module[{i = Flatten[Position[Sign[Differences[ys]], 1, {1}]]},
    Transpose[{ts, ys}][[Select[i + 1, # < Length[ys] && ys[[#]] >= ys[[# + 1]] &]]]
  ];


(* ── Divergence mode ─────────────────────────────────────────────── *)

(* Two solutions delta apart in z. Both come from (1, 1, 1): one solution
   runs for the transient (20 time units) first, and the point it has
   reached is the start of solution A; solution B starts delta higher in
   z. t = 0 of the mode is the moment delta is applied. *)
$lorenzDivergencePresets = <|
  "classic" -> <|"rho" -> 28.0, "delta" -> 10^-6, "spoken" -> "classic",
                 "listen" -> "the two channels moving as one, then drifting apart until they move independently"|>,
  "close"   -> <|"rho" -> 28.0, "delta" -> 10^-9, "spoken" -> "close",
                 "listen" -> "how little longer the two channels stay together when they start a thousand times closer"|>,
  "stable"  -> <|"rho" -> 20.0, "delta" -> 10^-6, "spoken" -> "stable",
                 "listen" -> "the two channels staying together while both spiral onto the same fixed point"|>
|>;
$lorenzDivergenceTime = 40.0;
$lorenzDivergenceTransient = 20.0;   (* time units from (1, 1, 1) before delta is applied *)
$lorenzSeparationTop  = 20.0;   (* the separation at which the voice tops out and the marker sounds *)

(* LorenzTransientStart — the state reached from `start` after
   `transient` time units (LorenzFlow); `start` itself for a transient of
   0. Why the mode uses it: (1, 1, 1) is not on the attractor, and a z
   perturbation applied there first shrinks (sixfold growth in the first
   10 time units), so the pair played from (1, 1, 1) had an envelope
   slope of 0.54 (classic) and 0.66 (close), not lambda1 = 0.9056. After
   20 time units the solution is on the attractor (rho = 28) or 0.51
   from the fixed point C- (rho = 20). *)
LorenzTransientStart[p_Association, transient_?NumericQ, Optional[start_List, $lorenzChaosStart]] :=
  If[transient <= 0, N[start], Through[LorenzFlow[p, N[start], N[transient]][N[transient]]]];

(* LorenzPairRuns — the two flows from `start` and from delta higher in
   z (main.wl passes LorenzTransientStart's point as `start`). *)
LorenzPairRuns[p_Association, delta_?NumericQ, tEnd_?NumericQ, Optional[start_List, $lorenzChaosStart]] :=
  <|"a" -> LorenzFlow[p, N[start], tEnd], "b" -> LorenzFlow[p, N[start] + {0.0, 0.0, N[delta]}, tEnd],
    "delta" -> N[delta], "params" -> p, "tEnd" -> N[tEnd], "start" -> N[start]|>;

(* LorenzPairDistance — the Euclidean distance of the two solutions at times ts. *)
LorenzPairDistance[pair_Association, ts_List] :=
  Sqrt[Total[(Through[pair["a"][ts]] - Through[pair["b"][ts]])^2]];

(* LorenzPairAnalysis — the distance d on a grid of 0.005; the first time
   it exceeds 1 ("tExceed1") and `top` ("tTop", the saturation marker);
   the window peaks W_k (largest d in time unit k); the least-squares
   slope of ln d ("slope", per time unit): if d exceeds 1, at its local
   peaks from t = 0 to that time ("growth"); otherwise at the window peaks
   from the largest one to the last one above 1e-12 ("decay"); the plateau
   (median of the last 10 window peaks) and the levelling unit (the first
   window whose peak reaches half the plateau), the latter only when the
   plateau is at least 10 times the first window's peak. *)
LorenzPairAnalysis[pair_Association, Optional[top_?NumericQ, $lorenzSeparationTop]] :=
  Module[{tEnd = pair["tEnd"], h = $lorenzChaosMaxStep, ts, d, first, tEx, tTop, nU, perU, win, peaks, kind,
          slope, plateau, lev, im, il},
    ts = Range[0.0, tEnd, h];
    d  = LorenzPairDistance[pair, ts];
    first[c_] := With[{i = FirstPosition[d, v_ /; v > c, {Missing[]}, {1}][[1]]}, If[IntegerQ[i], ts[[i]], Missing["Never"]]];
    tEx = first[1.0]; tTop = first[N[top]];
    perU = Round[1.0 / h]; nU = Floor[(Length[ts] - 1) / perU];
    win = Table[Max[d[[perU (k - 1) + 1 ;; perU k + 1]]], {k, nU}];
    If[NumericQ[tEx],
      kind = "growth";
      peaks = Select[LorenzLocalPeaks[ts, d], #[[1]] <= tEx && #[[2]] > 0 &],
      kind = "decay";
      im = First[Ordering[win, -1]];
      il = Max[Append[Flatten[Position[win, v_ /; v > 10^-12]], im]];
      peaks = Select[Table[{k - 0.5, win[[k]]}, {k, im, il}], #[[2]] > 0 &]];
    slope = If[Length[peaks] >= 2, LorenzLogSlope[peaks], Missing["TooFewPeaks"]];
    plateau = Median[Take[win, -Min[10, nU]]];
    lev = If[plateau >= 10 win[[1]], FirstPosition[win, v_ /; v >= plateau / 2, {Missing[]}, {1}][[1]], Missing["NoLevelling"]];
    <|"ts" -> ts, "d" -> d, "tExceed1" -> tEx, "tTop" -> tTop, "top" -> N[top], "slopeKind" -> kind, "slope" -> slope,
      "nPeaks" -> Length[peaks], "windowPeaks" -> win, "plateau" -> plateau, "levelUnit" -> lev,
      "maxDistance" -> Max[d], "endDistance" -> Last[d]|>
  ];

(* Check 1: the growth rate of the separation at rho = 28 against
   Lorenz's largest exponent (0.9056): 0.90 +- 0.1 per time unit. One
   pair is too few: the slope of a single pair scatters by 0.10 (standard
   deviation over 50 pairs on the attractor), so the slope of the pair
   the run plays is printed against lambda1 and not judged. The check
   averages the slope over nPairs pairs started delta apart in z from
   points on the attractor: the trajectory from (1, 1, 1) at t = 50, 60,
   70, ... (the played pair starts from the same trajectory at t = 20). Each
   pair runs 40 time units, as in the mode, with the same slope
   (LorenzPairAnalysis, local peaks up to distance 1). *)
DivergenceRateCheck[Optional[nPairs_Integer, 20], Optional[delta_?NumericQ, 10^-6]] :=
  Module[{p = LorenzChaosParams[28.0], long, starts, an, slopes, mean},
    long   = LorenzFlow[p, $lorenzChaosStart, 50.0 + 10.0 (nPairs - 1)];
    starts = Table[Through[long[50.0 + 10.0 k]], {k, 0, nPairs - 1}];
    an     = LorenzPairAnalysis[LorenzPairRuns[p, delta, $lorenzDivergenceTime, #]] & /@ starts;
    slopes = Select[#["slope"] & /@ Select[an, #["slopeKind"] === "growth" &], NumericQ];
    mean   = If[slopes === {}, Missing["NoGrowth"], Mean[slopes]];
    <|"mean" -> mean, "sd" -> If[Length[slopes] > 1, StandardDeviation[slopes], Missing[]],
      "min" -> If[slopes === {}, Missing[], Min[slopes]], "max" -> If[slopes === {}, Missing[], Max[slopes]],
      "n" -> Length[slopes], "nPairs" -> nPairs, "delta" -> N[delta], "target" -> 0.90, "tolerance" -> 0.1,
      "reference" -> $lorenzLambda1Reference,
      "pass" -> Length[slopes] == nPairs && NumericQ[mean] && Abs[mean - 0.90] <= 0.1|>
  ];

(* Check 2: at rho = 20 the separation decays: for the pair of the
   stable preset (the point reached from (1, 1, 1) after the transient,
   and 1e-6 higher in z), the distance after 40 time units is below the
   starting distance and the window-peak slope is negative. *)
DivergenceDecayCheck[Optional[transient_?NumericQ, $lorenzDivergenceTransient]] :=
  Module[{p = LorenzChaosParams[20.0], an},
    an = LorenzPairAnalysis[LorenzPairRuns[p, 10^-6, $lorenzDivergenceTime, LorenzTransientStart[p, transient]]];
    <|"start" -> First[an["d"]], "end" -> an["endDistance"], "max" -> an["maxDistance"], "slope" -> an["slope"],
      "slopeKind" -> an["slopeKind"], "transient" -> N[transient],
      "pass" -> an["endDistance"] < First[an["d"]] && an["slopeKind"] === "decay" && NumericQ[an["slope"]] && an["slope"] < 0|>
  ];


(* ── Lyapunov mode ───────────────────────────────────────────────── *)

$lorenzLyapunovPresets = <|
  "sweep" -> <|"start" -> 0.0,  "end" -> 30.0, "step" -> 0.1,  "spoken" -> "full"|>,
  "talk"  -> <|"start" -> 20.0, "end" -> 30.0, "step" -> 0.05, "spoken" -> "talk"|>
|>;

(* LorenzRhoGrid — start, start + step, ..., end as exact decimals (as oscillator's SweepGrid). *)
LorenzRhoGrid[start_?NumericQ, end_?NumericQ, step_?NumericQ] :=
  N[Round[10^8 (start + step Range[0, Round[(end - start) / step]])] / 10^8];

(* $lorenzTangentStep — nSub classical Runge-Kutta steps of length h for
   the state p and the 3x3 variational matrix m (m' = A(p) m, A the
   Jacobian of the Lorenz equations). Returns {p, m[[1]], m[[2]], m[[3]]}.
   Compiled to the Wolfram virtual machine (no C compiler needed): 24
   microseconds for 20 substeps. A state that decays to the origin (rho <
   1) underflows to 0 without a message. *)
$lorenzTangentStep = Compile[{{s, _Real, 1}, {m0, _Real, 2}, {sigma, _Real}, {rho, _Real}, {beta, _Real},
                              {h, _Real}, {nSub, _Integer}},
  Module[{p = s, m = m0, k1, k2, k3, k4, l1, l2, l3, l4, q},
    Do[
      k1 = {sigma (p[[2]] - p[[1]]), p[[1]] (rho - p[[3]]) - p[[2]], p[[1]] p[[2]] - beta p[[3]]};
      l1 = {{-sigma, sigma, 0.}, {rho - p[[3]], -1., -p[[1]]}, {p[[2]], p[[1]], -beta}} . m;
      q  = p + 0.5 h k1;
      k2 = {sigma (q[[2]] - q[[1]]), q[[1]] (rho - q[[3]]) - q[[2]], q[[1]] q[[2]] - beta q[[3]]};
      l2 = {{-sigma, sigma, 0.}, {rho - q[[3]], -1., -q[[1]]}, {q[[2]], q[[1]], -beta}} . (m + 0.5 h l1);
      q  = p + 0.5 h k2;
      k3 = {sigma (q[[2]] - q[[1]]), q[[1]] (rho - q[[3]]) - q[[2]], q[[1]] q[[2]] - beta q[[3]]};
      l3 = {{-sigma, sigma, 0.}, {rho - q[[3]], -1., -q[[1]]}, {q[[2]], q[[1]], -beta}} . (m + 0.5 h l2);
      q  = p + h k3;
      k4 = {sigma (q[[2]] - q[[1]]), q[[1]] (rho - q[[3]]) - q[[2]], q[[1]] q[[2]] - beta q[[3]]};
      l4 = {{-sigma, sigma, 0.}, {rho - q[[3]], -1., -q[[1]]}, {q[[2]], q[[1]], -beta}} . (m + h l3);
      p = p + h / 6. (k1 + 2. k2 + 2. k3 + k4);
      m = m + h / 6. (l1 + 2. l2 + 2. l3 + l4),
      {nSub}];
    Join[{p}, m]],
  RuntimeOptions -> {"CatchMachineUnderflow" -> False}];

$lorenzIdentity3 = N[IdentityMatrix[3]];

(* LorenzTangentStep — the step function STEMLyapunovSpectrum takes:
   state -> {state after dt, variational matrix over dt}. *)
LorenzTangentStep[p_Association, dt_?NumericQ, nSub_Integer] :=
  With[{s = p["sigma"], r = p["rho"], b = p["beta"], h = N[dt / nSub]},
    Function[x, With[{u = $lorenzTangentStep[x, $lorenzIdentity3, s, r, b, h, nSub]}, {u[[1]], Rest[u]}]]];

(* LorenzSpectrum — the three Lyapunov exponents (largest first) by
   stem-core STEMLyapunovSpectrum: Benettin's method with three tangent
   vectors, QR every dt (0.1) time units. The transient is run with the
   tangent vectors too, and the averaging starts from their frame (option
   "Frame"), so the vectors have already turned into the expanding
   directions; from the identity the exponents at the origin (rho < 1)
   come out wrong (see STEMLyapunovSpectrum). *)
LorenzSpectrum[p_Association, start_List, transient_?NumericQ, average_?NumericQ,
               Optional[dt_?NumericQ, 0.1], Optional[nSub_Integer, 20]] :=
  Module[{st = LorenzTangentStep[p, dt, nSub], nT = Round[transient / dt], nA = Max[1, Round[average / dt]], warm, r},
    warm = If[nT > 0, STEMLyapunovSpectrum[st, N[start], nT, dt], <|"state" -> N[start], "frame" -> Automatic|>];
    r = STEMLyapunovSpectrum[st, warm["state"], nA, dt, "Frame" -> warm["frame"]];
    Join[r, <|"startState" -> warm["state"]|>]
  ];

(* LorenzSpectrumSweep — the exponents at every rho of the grid, each
   from `start`. Prints progress by tenths. Returns <|"rhos",
   "exponents" (n x 3), "lambda1", "lambda2", "lambda3", "seconds",
   "transient", "average", "dt", "nSub", "start"|>. *)
LorenzSpectrumSweep[rhos_List, start_List, transient_?NumericQ, average_?NumericQ,
                    Optional[dt_?NumericQ, 0.1], Optional[nSub_Integer, 20]] :=
  Module[{t0 = AbsoluteTime[], out = {}, m = Max[1, Ceiling[Length[rhos] / 10]]},
    Do[
      AppendTo[out, LorenzSpectrum[LorenzChaosParams[rhos[[i]]], start, transient, average, dt, nSub]["exponents"]];
      If[Mod[i, m] == 0 || i == Length[rhos],
        Print["  Computed the exponents at ", i, " of ", Length[rhos], " values of rho in ",
              FmtDec[AbsoluteTime[] - t0, 1], " s."]],
      {i, Length[rhos]}];
    <|"rhos" -> rhos, "exponents" -> out, "lambda1" -> out[[All, 1]], "lambda2" -> out[[All, 2]],
      "lambda3" -> out[[All, 3]], "seconds" -> AbsoluteTime[] - t0, "transient" -> transient,
      "average" -> average, "dt" -> dt, "nSub" -> nSub, "start" -> start|>
  ];

(* Check 3: lambda1 + lambda2 + lambda3 = -(sigma + 1 + b) = -13.6667 at
   every rho within 1e-3 (the divergence of the flow is constant). *)
LorenzSumCheck[sweep_Association] :=
  Module[{ref = -(10.0 + 1.0 + 8.0 / 3.0), err, i},
    err = Abs[(Total /@ sweep["exponents"]) - ref];
    i = First[Ordering[err, -1]];
    <|"worst" -> err[[i]], "worstRho" -> sweep["rhos"][[i]], "reference" -> ref, "pass" -> Max[err] <= 10^-3|>
  ];

(* Check 4: for rho < 1 the exponents equal the origin's eigenvalues
   within 1e-3, at every grid point below 1; a grid with none (talk)
   uses rho = 0, 0.5 and 0.9, computed with the sweep's settings. *)
LorenzOriginCheck[sweep_Association] :=
  Module[{idx = Flatten[Position[sweep["rhos"], r_ /; r < 1.0 - 10^-9, {1}]], pts, err, i},
    pts = If[idx =!= {},
      Table[{sweep["rhos"][[k]], sweep["exponents"][[k]]}, {k, idx}],
      Table[{r, LorenzSpectrum[LorenzChaosParams[r], sweep["start"], sweep["transient"], sweep["average"],
               sweep["dt"], sweep["nSub"]]["exponents"]}, {r, {0.0, 0.5, 0.9}}]];
    err = Max[Abs[#[[2]] - LorenzOriginExponents[LorenzChaosParams[#[[1]]]]]] & /@ pts;
    i = First[Ordering[err, -1]];
    <|"worst" -> err[[i]], "worstRho" -> pts[[i, 1]], "worstExponents" -> pts[[i, 2]],
      "worstReference" -> LorenzOriginExponents[LorenzChaosParams[pts[[i, 1]]]], "nPoints" -> Length[pts],
      "fromGrid" -> idx =!= {}, "pass" -> Max[err] <= 10^-3|>
  ];

(* Check 5: lambda1(28) = 0.9056 +- 0.01 and lambda2(28) = 0 +- 0.01.
   Averaged over checkAverage (10000) time units, not the sweep's 1000:
   over 1000 time units lambda1 scatters by 0.007 between starting points
   (0.895 to 0.916 over eight), so the sweep's own value would fail the
   0.01 tolerance about one time in six by chance. *)
LorenzClassicCheck[start_List, transient_?NumericQ, checkAverage_?NumericQ,
                   Optional[dt_?NumericQ, 0.1], Optional[nSub_Integer, 20]] :=
  Module[{e = LorenzSpectrum[LorenzChaosParams[28.0], start, transient, checkAverage, dt, nSub]["exponents"]},
    <|"lambda1" -> e[[1]], "lambda2" -> e[[2]], "lambda3" -> e[[3]], "average" -> checkAverage,
      "reference" -> $lorenzLambda1Reference,
      "pass" -> Abs[e[[1]] - $lorenzLambda1Reference] <= 0.01 && Abs[e[[2]]] <= 0.01|>
  ];

(* Check 6: lambda1 <= 0 for 1 < rho < 24.06, where C+ and C- are the
   only attractors, and lambda1 > 0 at rho = 28. Just below 24.06 a
   trajectory from (1, 1, 1) wanders chaotically for far longer than the
   run before it settles (measured: at rho = 23.8 it last changes wing at
   t = 6873; at 23.9, 24.0 and 24.05 it is still doing so at t = 20000),
   so the sweep's lambda1 is positive there although the fixed points are
   stable. For every such grid point the exponents are computed again
   from 0.01 above C+ in z, with the sweep's settings, and that value is
   judged: the claim is about the fixed points. Also reported, not
   judged: the first grid rho at which the sweep's lambda1 exceeds 0.01,
   against the Hopf value rho_H = 24.7368. *)
$lorenzHomoclinicChaosRho = 24.06;
$lorenzChaosThreshold = 0.01;   (* lambda1 above this counts as chaos: check 6's report and the spoken "chaos" *)

(* LorenzFirstChaosStep — the first grid index at which lambda1 exceeds
   the threshold (0.01), or Missing["Never"]. *)
LorenzFirstChaosStep[lambda1_List, Optional[threshold_?NumericQ, $lorenzChaosThreshold]] :=
  With[{i = FirstPosition[lambda1, v_ /; v > threshold, {Missing[]}, {1}][[1]]}, If[IntegerQ[i], i, Missing["Never"]]];

LorenzStabilityCheck[sweep_Association] :=
  Module[{rhos = sweep["rhos"], l1 = sweep["lambda1"], idx, bad, reruns, i28, l28, iFirst},
    idx = Flatten[Position[rhos, r_ /; 1.0 + 10^-9 < r < $lorenzHomoclinicChaosRho, {1}]];
    bad = Select[idx, l1[[#]] > 0 &];
    reruns = Table[
      With[{p = LorenzChaosParams[rhos[[k]]]},
        <|"rho" -> rhos[[k]], "sweep" -> l1[[k]],
          "fixedPoint" -> LorenzSpectrum[p, LorenzFixedPoint[p] + {0.0, 0.0, 0.01}, sweep["transient"],
            sweep["average"], sweep["dt"], sweep["nSub"]]["exponents"][[1]]|>], {k, bad}];
    i28 = FirstPosition[rhos, r_ /; Abs[r - 28.0] < 10^-9, {Missing[]}, {1}][[1]];
    l28 = If[IntegerQ[i28], l1[[i28]],
      LorenzSpectrum[LorenzChaosParams[28.0], sweep["start"], sweep["transient"], sweep["average"],
        sweep["dt"], sweep["nSub"]]["exponents"][[1]]];
    iFirst = LorenzFirstChaosStep[l1];
    <|"nPoints" -> Length[idx], "largest" -> If[idx === {}, Missing[], Max[l1[[Complement[idx, bad]]] /. {} -> {Missing[]}]],
      "transientChaos" -> reruns, "lambda28" -> l28, "from28Grid" -> IntegerQ[i28],
      "firstAbove" -> If[IntegerQ[iFirst], rhos[[iFirst]], Missing["Never"]],
      "hopf" -> LorenzHopfRho[LorenzChaosParams[28.0]],
      "pass" -> AllTrue[reruns, #["fixedPoint"] <= 0 &] && l28 > 0|>
  ];


(* ── Maxima mode (the Lorenz map) ────────────────────────────────── *)

(* LocalMaximaParabolic — the local maxima of samples ys on the uniform
   grid ts, each refined by the parabola through the grid maximum and its
   two neighbours. Returns {{t, y}, ...}; end points are never maxima. *)
LocalMaximaParabolic[ts_List, ys_List] :=
  Module[{idx, h = ts[[2]] - ts[[1]]},
    idx = Select[Flatten[Position[Sign[Differences[ys]], 1, {1}]] + 1, # < Length[ys] && ys[[#]] >= ys[[# + 1]] &];
    Table[
      With[{a = ys[[k - 1]], b = ys[[k]], c = ys[[k + 1]]},
        With[{den = a - 2.0 b + c},
          If[den == 0, {ts[[k]], b}, {ts[[k]] + 0.5 h (a - c) / den, b - (a - c)^2 / (8.0 den)}]]],
      {k, idx}]
  ];

(* LorenzMaxima — the successive maxima of z(t) over tRun time units
   after a transient, from the flow sampled every 0.005. Returns
   <|"times", "z", "tRun", "transient", "params"|>. *)
LorenzMaxima[p_Association, start_List, transient_?NumericQ, tRun_?NumericQ] :=
  Module[{f = LorenzFlow[p, N[start], transient + tRun], ts, m},
    ts = Range[N[transient], N[transient + tRun], $lorenzChaosMaxStep];
    m  = LocalMaximaParabolic[ts, f[[3]][ts]];
    <|"times" -> m[[All, 1]], "z" -> m[[All, 2]], "tRun" -> N[tRun], "transient" -> N[transient], "params" -> p|>
  ];

(* LorenzChordDeviations — for points sorted by their first coordinate,
   the distance of each interior point's second coordinate from the chord
   through its two neighbours. Returns {{z, deviation}, ...} (empty for
   fewer than 3 points). *)
LorenzChordDeviations[pts_List] :=
  If[Length[pts] < 3, {},
    Table[
      With[{a = pts[[k - 1]], b = pts[[k]], c = pts[[k + 1]]},
        {b[[1]], If[c[[1]] == a[[1]], Abs[b[[2]] - a[[2]]],
                   Abs[b[[2]] - (a[[2]] + (c[[2]] - a[[2]]) (b[[1]] - a[[1]]) / (c[[1]] - a[[1]]))]]}],
      {k, 2, Length[pts] - 1}]];

(* LorenzMapAnalysis — the map z_{n+1} against z_n from the maxima zm:
   the pairs; nBins equal bins of z_n between its smallest and largest
   value; per occupied bin the count, the raw spread of z_{n+1} (largest
   minus smallest) and the spread about the curve ("spreads"): with the
   pairs sorted by z_n, the distance of each z_{n+1} from the chord
   through its two neighbours in z_n, the largest in the bin (0 for a bin
   whose points have no such value). The chords are taken on each side of
   the cusp separately, since the curve has a corner there. Per occupied
   bin also the slope of a straight line through the 5 pairs nearest the
   bin's centre; the cusp is the z_n with the largest z_{n+1}. *)
LorenzMapAnalysis[zm_List, Optional[nBins_Integer, 50]] :=
  Module[{pairs = Partition[zm, 2, 1], sorted, lo, hi, w, binOf, groups, occ, cusp, cuspNext, dev, devBy,
          spreads, raw, slopes},
    {lo, hi} = MinMax[pairs[[All, 1]]];
    w = (hi - lo) / nBins;
    binOf[z_] := Clip[Floor[(z - lo) / w] + 1, {1, nBins}];
    groups = KeySort[GroupBy[pairs, binOf[#[[1]]] &]];
    occ = Keys[groups];
    {cusp, cuspNext} = First[MaximalBy[pairs, Last]];
    raw = (Max[#[[All, 2]]] - Min[#[[All, 2]]]) & /@ Values[groups];
    sorted = SortBy[pairs, First];
    dev = Join[LorenzChordDeviations[Select[sorted, #[[1]] <= cusp &]],
               LorenzChordDeviations[Select[sorted, #[[1]] > cusp &]]];
    devBy = GroupBy[dev, binOf[#[[1]]] &];
    spreads = If[KeyExistsQ[devBy, #], Max[devBy[#][[All, 2]]], 0.0] & /@ occ;
    slopes = Table[
      With[{nb = TakeSmallestBy[pairs, Abs[#[[1]] - (lo + (k - 0.5) w)] &, Min[5, Length[pairs]]]},
        LeastSquares[Transpose[{ConstantArray[1.0, Length[nb]], nb[[All, 1]]}], nb[[All, 2]]][[2]]], {k, occ}];
    <|"pairs" -> pairs, "lo" -> lo, "hi" -> hi, "width" -> w, "nBins" -> nBins, "occupied" -> occ,
      "counts" -> Length /@ Values[groups], "rawSpreads" -> raw, "spreads" -> spreads, "slopes" -> slopes,
      "cusp" -> cusp, "cuspNext" -> cuspNext, "cuspBin" -> binOf[cusp]|>
  ];

(* Check 7: maxima per time unit within 10 % of 1.3 (the attractor's mean turnover). *)
MaximaRateCheck[mx_Association] :=
  With[{rate = Length[mx["z"]] / mx["tRun"]},
    <|"rate" -> rate, "count" -> Length[mx["z"]], "tRun" -> mx["tRun"], "reference" -> 1.3,
      "pass" -> Abs[rate - 1.3] <= 0.13|>];

(* Check 8: the map is single-valued (Lorenz: "the points lie on a
   curve"): the spread of z_{n+1} about the curve (LorenzMapAnalysis,
   "spreads") is below 0.5 in every occupied bin except the one that
   holds the cusp. Two things differ from "the spread of z_{n+1} in every
   occupied bin", both measured:
   - The raw spread (largest minus smallest z_{n+1} in a bin) cannot be
     used: the curve itself rises or falls by its slope times the bin
     width, 0.34 x 1.1 to 0.34 x 12, so 12 of 48 bins exceed 0.5 although
     every point lies on the curve. The chord deviation removes the curve.
   - In the cusp's bin the curve's slope grows without bound towards the
     cusp, so even the chord deviation there is set by how close the
     nearest points happen to lie: 0.80, 0.14, 0.51 and 0.15 for runs of
     100, 200, 500 and 1000 time units. It is reported, not judged; the
     next largest bin has 0.05.
   A map with two branches fails: adding 1 to every second maximum gives
   a spread of 6.4. *)
MapSingleValuedCheck[an_Association] :=
  Module[{judged = Flatten[Position[an["occupied"], k_ /; k != an["cuspBin"], {1}]], i, j, ic},
    i = judged[[First[Ordering[an["spreads"][[judged]], -1]]]];
    j = First[Ordering[an["rawSpreads"], -1]];
    ic = FirstPosition[an["occupied"], an["cuspBin"], {Missing[]}, {1}][[1]];
    <|"worst" -> an["spreads"][[i]], "worstBin" -> an["occupied"][[i]],
      "worstBinCentre" -> an["lo"] + (an["occupied"][[i]] - 0.5) an["width"],
      "median" -> Median[an["spreads"]], "cuspBin" -> an["cuspBin"],
      "cuspBinSpread" -> If[IntegerQ[ic], an["spreads"][[ic]], Missing[]],
      "rawWorst" -> an["rawSpreads"][[j]], "rawAbove" -> Count[an["rawSpreads"], v_ /; v >= 0.5],
      "nOccupied" -> Length[an["occupied"]], "nJudged" -> Length[judged],
      "pass" -> Max[an["spreads"][[judged]]] < 0.5|>
  ];

(* Check 9: |slope| > 1 in at least 95 % of the occupied bins (Lorenz's
   argument for sensitive dependence). *)
MapSlopeCheck[an_Association] :=
  With[{n = Count[Abs[an["slopes"]], v_ /; v > 1.0], m = Length[an["slopes"]]},
    <|"count" -> n, "nOccupied" -> m, "fraction" -> N[n / m], "smallest" -> Min[Abs[an["slopes"]]],
      "largest" -> Max[Abs[an["slopes"]]], "pass" -> n / m >= 0.95|>];

(* Check 10: the cusp lies at z_n = 38.5 +- 1.0. *)
MapCuspCheck[an_Association] :=
  <|"cusp" -> an["cusp"], "cuspNext" -> an["cuspNext"], "reference" -> 38.5, "pass" -> Abs[an["cusp"] - 38.5] <= 1.0|>;
