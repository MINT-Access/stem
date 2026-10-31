(* ========================================================
   oscillator/src/model.wl — Driven damped pendulum (DDP)

   phi'' + 2 beta phi' + omega0^2 Sin[phi] = gamma omega0^2 Cos[omega t]

   Taylor, Classical Mechanics, chapter 12 (sections 12.4-12.6) is the
   reference for every default and preset: omega = 2 Pi (drive period
   T = 1), omega0 = 1.5 omega, beta = omega0 / 4, phi'(0) = 0.

   Structure for later modes: DDPSystem builds the integrator once (a
   ParametricNDSolveValue in gamma, phi(0) and phi'(0)); DDPRun evaluates
   it for one gamma, and PoincareSweep asks for the Poincare samples over a
   list of gamma values without building it again. DDPFlowSystem is the
   same equation with its variational equations, for Floquet multipliers
   (check 6; a later sweep mode can use it to locate bifurcations).

   Angles: phi is kept unwrapped (Taylor's tables reach +-14 because the
   pendulum rolls over the top) and wrapped to (-Pi, Pi] for sound and
   period detection.
   ======================================================== *)


(* ── Integrator settings ─────────────────────────────────────────────
   NDSolve's automatic method (LSODA) with PrecisionGoal 12 and
   AccuracyGoal 12: Taylor's subharmonic and period-3 tables are matched
   to 1e-5 and the energy balance of a 100-cycle chaotic run closes to
   well below 1e-6 of the drive work. Goals of 8 already reproduce the
   tables; 12 leaves margin for the chaotic runs, whose differences grow
   by e^(lambda t). An explicit Runge-Kutta method of order 8 reaches the
   same subharmonic and period-3 attractors (values agree to 1e-9), and
   two window runs 1e-3 apart converge to a 4e-11 floor. Goals of 14 are
   not reachable in machine precision (NDSolve::ndtol). Check 1 alone uses AccuracyGoal 16, because it fits
   peaks down to 1e-8 rad. *)

$ddpPrecisionGoal = 12;
$ddpAccuracyGoal  = 12;
$ddpMethodDescription = "NDSolve's automatic method (LSODA), PrecisionGoal 12, AccuracyGoal 12, MaxSteps Infinity";


(* ── Parameters and presets ──────────────────────────────────────── *)

(* DDPParameters — omega from the drive period, omega0 and beta as
   ratios (config keys drive_period, omega0_over_omega, beta_over_omega0). *)
DDPParameters[drivePeriod_?NumericQ, omega0OverOmega_?NumericQ, betaOverOmega0_?NumericQ] :=
  Module[{omega = 2.0 Pi / drivePeriod},
    <|"T" -> N[drivePeriod], "omega" -> omega, "omega0" -> omega0OverOmega * omega,
      "beta" -> betaOverOmega0 * omega0OverOmega * omega|>
  ];

DDPParameters[] := DDPParameters[1.0, 1.5, 0.25];

(* Presets: gamma, phi(0) and run length in drive periods. phi(0) is
   set per preset because the DDP has several attractors and the initial
   angle decides which one is reached (Taylor 12.5). chaos, window and
   rolling start from the cascade's phi(0) = -Pi/2, as Taylor's figures
   12.14 and 12.15 do. "spoken" is the name
   the narration uses; "listen" completes "listen for ...". *)
$oscillatorPresets = <|
  "linear"      -> <|"gamma" -> 0.2,    "phi0" -> 0.0,       "periods" -> 60,
                     "spoken" -> "linear",
                     "listen" -> "one smooth swing per click, the same in every cycle"|>,
  "period1"     -> <|"gamma" -> 1.06,   "phi0" -> -Pi / 2.0, "periods" -> 60,
                     "spoken" -> "period-1",
                     "listen" -> "a pattern that repeats at every click"|>,
  "period2"     -> <|"gamma" -> 1.078,  "phi0" -> -Pi / 2.0, "periods" -> 60,
                     "spoken" -> "period-2",
                     "listen" -> "a pattern that repeats at every second click"|>,
  "period4"     -> <|"gamma" -> 1.081,  "phi0" -> -Pi / 2.0, "periods" -> 60,
                     "spoken" -> "period-4",
                     "listen" -> "a pattern that repeats at every fourth click"|>,
  "period8"     -> <|"gamma" -> 1.0826, "phi0" -> -Pi / 2.0, "periods" -> 60,
                     "spoken" -> "period-8",
                     "listen" -> "a pattern that repeats at every eighth click"|>,
  "subharmonic" -> <|"gamma" -> 1.073,  "phi0" -> 0.0,       "periods" -> 60,
                     "spoken" -> "subharmonic",
                     "listen" -> "a roll over the top, then a swing that repeats at every second click"|>,
  "period3"     -> <|"gamma" -> 1.077,  "phi0" -> 0.0,       "periods" -> 60,
                     "spoken" -> "period-3",
                     "listen" -> "a wild start that settles into a pattern repeating at every third click"|>,
  "chaos"       -> <|"gamma" -> 1.105,  "phi0" -> -Pi / 2.0, "periods" -> 100,
                     "spoken" -> "chaos",
                     "listen" -> "a swing that never settles into a repeating pattern"|>,
  "window"      -> <|"gamma" -> 1.13,   "phi0" -> -Pi / 2.0, "periods" -> 100,
                     "spoken" -> "window",
                     "listen" -> "a restless start that gives way to a pattern repeating at every third click"|>,
  "rolling"     -> <|"gamma" -> 1.503,  "phi0" -> -Pi / 2.0, "periods" -> 100,
                     "spoken" -> "rolling",
                     "listen" -> "the pitch jumping each time the pendulum rolls over the top, with no repeating pattern"|>
|>;

(* Taylor's tables (12.5): unwrapped phi at t = 30, 31, 32. *)
$taylorTables = <|
  "subharmonic" -> {-6.6438, -6.4090, -6.6438},
  "period3"     -> {13.81225, 7.75854, 6.87265}
|>;

$taylorTableDecimals = <|"subharmonic" -> 4, "period3" -> 5|>;

(* Taylor's thresholds of the cascade from phi(0) = -Pi/2 (12.5). *)
$taylorThresholds = <|"gamma1" -> 1.0663, "gamma2" -> 1.0793|>;


(* ── Angles ──────────────────────────────────────────────────────── *)

(* WrapAngle — phi wrapped to (-Pi, Pi]: Pi stays Pi and -Pi becomes Pi. *)
WrapAngle[phi_] := phi - 2.0 Pi Ceiling[(phi - Pi) / (2.0 Pi)];

(* AngleDifference — a - b wrapped to [-Pi, Pi], so 0.1 and 0.1 - 2 Pi
   differ by 0. *)
AngleDifference[a_, b_] := With[{d = a - b}, d - 2.0 Pi Round[d / (2.0 Pi)]];

(* RotationCount — net number of passes over the top (phi through an
   odd multiple of Pi) between two unwrapped angles of a continuous
   motion; positive anticlockwise (phi increasing), negative clockwise. *)
RotationCount[phiStart_?NumericQ, phiEnd_?NumericQ] :=
  Floor[(phiEnd + Pi) / (2.0 Pi)] - Floor[(phiStart + Pi) / (2.0 Pi)];


(* ── Integration ─────────────────────────────────────────────────── *)

(* DDPSystem — the integrator for runs of nPeriods drive periods, built
   once. It integrates phi and phi' only: integrating the work done by
   the drive and the damping alongside (they grow to ~7e4 in a chaotic
   run) coarsened phi, measured as a 2e-8 floor on the difference of two
   converging window runs instead of 4e-11. EnergyBalance integrates the
   work along the run instead. *)
DDPSystem[p_Association, nPeriods_Integer] :=
  Module[{t, ph, v, g, a0, v0, w = p["omega"], w0 = p["omega0"], b = p["beta"], tMax},
    tMax = nPeriods * p["T"];
    <|"params" -> p, "periods" -> nPeriods, "tMax" -> tMax,
      "solve" -> ParametricNDSolveValue[{
          ph'[t] == v[t],
          v'[t]  == -2 b v[t] - w0^2 Sin[ph[t]] + g w0^2 Cos[w t],
          ph[0] == a0, v[0] == v0},
        {ph, v}, {t, 0, tMax}, {g, a0, v0},
        PrecisionGoal -> $ddpPrecisionGoal, AccuracyGoal -> $ddpAccuracyGoal, MaxSteps -> Infinity]|>
  ];

(* DDPRun — one run: the interpolating functions and what produced them. *)
DDPRun[sys_Association, gamma_?NumericQ, phi0_?NumericQ, Optional[dphi0_?NumericQ, 0.0]] :=
  Module[{f = sys["solve"][N[gamma], N[phi0], N[dphi0]]},
    <|"gamma" -> N[gamma], "phi0" -> N[phi0], "dphi0" -> N[dphi0],
      "params" -> sys["params"], "periods" -> sys["periods"], "T" -> sys["params"]["T"],
      "phi" -> f[[1]], "dphi" -> f[[2]]|>
  ];

(* PoincareSamples — {n, t, phi (unwrapped), phi'} at t = n T, n = 0 .. periods. *)
PoincareSamples[run_Association] :=
  Table[With[{t = n * run["T"]}, {n, t, run["phi"][t], run["dphi"][t]}], {n, 0, run["periods"]}];

(* PoincareSweep — the Poincare samples for each gamma in gammas, from
   one system. "Continuation" -> True starts each gamma from the final
   state of the previous one (t = periods T is a drive maximum, so the
   drive phase matches); False starts every gamma from phi0, dphi0. *)
Options[PoincareSweep] = {"Continuation" -> False};
PoincareSweep[sys_Association, gammas_List, phi0_?NumericQ, Optional[dphi0_?NumericQ, 0.0],
              OptionsPattern[]] :=
  Module[{state = {N[phi0], N[dphi0]}, samples},
    Map[Function[g,
      samples = PoincareSamples[DDPRun[sys, g, state[[1]], state[[2]]]];
      If[TrueQ[OptionValue["Continuation"]], state = {WrapAngle[samples[[-1, 3]]], samples[[-1, 4]]}];
      <|"gamma" -> g, "samples" -> samples|>], gammas]
  ];


(* ── Period detection and energy ─────────────────────────────────── *)

(* DetectPeriod — samples is the list of {phi, phi'} at t = n T,
   n = 0, 1, ...; the first `transient` are dropped. The period is the
   smallest k such that samples n and n + k agree within tol for every
   n after the transient: |AngleDifference| for phi (so phi mod 2 Pi is
   compared and a rolling period-1 motion, phi stepping by 2 Pi, has
   period 1) and |difference| for phi'. A k is only tested when there are
   at least k comparisons (2 k samples after the transient), so every
   sample of one cycle is compared with its successor at least once; the
   largest k tested is Min[maxPeriod, Floor[m / 2]] for m samples.
   The search itself is stem-core's STEMSequencePeriod (bifurcation.wl).
   Returns <|"period" (Integer or Missing["NoPeriod"]), "residual" (the
   largest disagreement for that k), "testedUpTo", "samples" (m),
   "deviations" (per k)|>. *)
DetectPeriod[samples_List, transient_Integer, tol_?NumericQ, maxPeriod_Integer] :=
  STEMSequencePeriod[Drop[samples, Min[transient, Length[samples]]], tol, maxPeriod, DDPSampleDistance];

(* DDPSampleDistance — for two lists of {phi, phi'} samples, the larger
   of |AngleDifference| in phi and |difference| in phi', sample by sample
   (the distance STEMSequencePeriod compares with the tolerance). *)
DDPSampleDistance[a_List, b_List] :=
  MapThread[Max, {Abs[AngleDifference[a[[All, 1]], b[[All, 1]]]], Abs[a[[All, 2]] - b[[All, 2]]]}];

(* DDPEnergy — energy per unit m L^2: phi'^2 / 2 + omega0^2 (1 - Cos[phi]). *)
DDPEnergy[p_Association, phi_, dphi_] := 0.5 dphi^2 + p["omega0"]^2 (1.0 - Cos[phi]);

(* SimpsonWork — the work done by the drive and by the damping from 0 to
   tEnd, Integral[gamma omega0^2 Cos[omega t] phi' dt] and
   -Integral[2 beta phi'^2 dt], by Simpson's rule on the interpolated phi'
   with nSteps steps per drive period (nSteps even). *)
SimpsonWork[run_Association, tEnd_?NumericQ, nSteps_Integer] :=
  Module[{p = run["params"], h = run["T"] / nSteps, ts, vs, simpson},
    ts = Range[0.0, tEnd, h];
    vs = run["dphi"][ts];
    simpson[y_] := h / 3.0 (y[[1]] + y[[-1]] + 4.0 Total[y[[2 ;; -2 ;; 2]]] + 2.0 Total[y[[3 ;; -3 ;; 2]]]);
    {simpson[run["gamma"] p["omega0"]^2 Cos[p["omega"] ts] vs], simpson[-2.0 p["beta"] vs^2]}
  ];

(* EnergyBalance — E(end) - E(0) against the work done by the drive and
   the damping over the whole run, both along the run's own trajectory:
   E from phi and phi' at the ends, the work by SimpsonWork with
   T / 5000 steps. "quadrature" is how much the total work changes when
   the step is doubled (T / 2500), so a residual well above it comes from
   the trajectory, not from the quadrature. "relative" is the residual
   over |W_drive|. *)
EnergyBalance[run_Association] :=
  Module[{p = run["params"], tEnd = run["periods"] * run["T"], dE, w, w2, resid},
    dE = DDPEnergy[p, run["phi"][tEnd], run["dphi"][tEnd]] - DDPEnergy[p, run["phi"][0.0], run["dphi"][0.0]];
    w  = SimpsonWork[run, tEnd, 5000];
    w2 = SimpsonWork[run, tEnd, 2500];
    resid = dE - Total[w];
    <|"dE" -> dE, "wDrive" -> w[[1]], "wDamp" -> w[[2]], "residual" -> resid,
      "relative" -> resid / Abs[w[[1]]], "quadrature" -> Abs[Total[w2] - Total[w]]|>
  ];

(* RunSummary — what main.wl and the checks need from one run. *)
RunSummary[run_Association, transient_Integer, tol_?NumericQ, maxPeriod_Integer] :=
  Module[{samples = PoincareSamples[run], tEnd = run["periods"] * run["T"]},
    <|"samples" -> samples,
      "period" -> DetectPeriod[samples[[All, {3, 4}]], transient, tol, maxPeriod],
      "rotations" -> RotationCount[run["phi0"], run["phi"][tEnd]],
      "energy" -> EnergyBalance[run]|>
  ];


(* ── Floquet multipliers (check 6) ───────────────────────────────── *)

(* DDPFlowSystem — the flow over a time tk with the variational matrix
   M (d state(tk) / d state(0)), built once. *)
DDPFlowSystem[p_Association] :=
  Module[{t, x, v, m, g, x0, v0, tk, w = p["omega"], w0 = p["omega0"], b = p["beta"]},
    <|"params" -> p,
      "flow" -> ParametricNDSolveValue[{
          x'[t] == v[t],
          v'[t] == -2 b v[t] - w0^2 Sin[x[t]] + g w0^2 Cos[w t],
          m'[t] == {{0, 1}, {-w0^2 Cos[x[t]], -2 b}} . m[t],
          x[0] == x0, v[0] == v0, m[0] == IdentityMatrix[2]},
        {x[tk], v[tk], m[tk]}, {t, 0, tk}, {g, x0, v0, tk},
        PrecisionGoal -> $ddpPrecisionGoal, AccuracyGoal -> $ddpAccuracyGoal, MaxSteps -> Infinity]|>
  ];

(* CycleNewton — a period-k orbit of the Poincare map P (P^k(x) = x with
   phi compared mod 2 Pi) by Newton's method from seed {phi, phi'}.
   Stops when the residual is below 1e-10 or the step stagnates.
   Returns <|"x", "residual", "iterations", "multipliers" (eigenvalues of
   the monodromy matrix of P^k), "converged"|>. *)
CycleNewton[fs_Association, gamma_?NumericQ, seed_List, k_Integer] :=
  Module[{x = N[seed], r, F, it = 0, res = Infinity, prevRes = Infinity, tk},
    tk = N[k * fs["params"]["T"]];
    While[it < 40,
      r = fs["flow"][N[gamma], x[[1]], x[[2]], tk];
      F = {AngleDifference[r[[1]], x[[1]]], r[[2]] - x[[2]]};
      res = Norm[F];
      If[res < 10^-10 || (it > 3 && res >= prevRes), Break[]];
      prevRes = res;
      x = x + LinearSolve[r[[3]] - IdentityMatrix[2], -F];
      it++];
    r = fs["flow"][N[gamma], x[[1]], x[[2]], tk];
    res = Norm[{AngleDifference[r[[1]], x[[1]]], r[[2]] - x[[2]]}];
    <|"x" -> x, "residual" -> res, "iterations" -> it, "multipliers" -> Eigenvalues[r[[3]]],
      "converged" -> res < 10^-8|>
  ];

(* GenuinePeriodQ — the orbit through x is not of period k/2 (for even k):
   P^(k/2)(x) differs from x by more than 1e-4. *)
GenuinePeriodQ[fs_Association, gamma_?NumericQ, x_List, k_Integer] :=
  If[k == 1, True,
    With[{r = fs["flow"][N[gamma], x[[1]], x[[2]], N[k / 2 * fs["params"]["T"]]]},
      Norm[{AngleDifference[r[[1]], x[[1]]], r[[2]] - x[[2]]}] > 10^-4]];

(* UnstableByFlipQ — a multiplier has crossed -1 (period doubling).
   A complex pair has modulus Sqrt[det M] = e^(-beta k T) << 1, so only a
   real multiplier can get there. *)
UnstableByFlipQ[mu_List] := Min[Re[mu]] < -1;

(* FloquetFlipTest — the test for stem-core STEMBisectThreshold: at gamma,
   Newton finds the period-k orbit from the orbit at the last stable
   gamma tested (seed at first), so it stays on the same branch. False:
   stable; True: a multiplier is below -1 (period 2k born);
   Missing["LostOrbit", gamma] when Newton does not converge or finds an
   orbit of period k/2. *)
FloquetFlipTest[fs_Association, seed_List, k_Integer] :=
  Module[{sd = N[seed]},
    Function[g,
      Module[{c = CycleNewton[fs, g, sd, k]},
        Which[
          !c["converged"] || !GenuinePeriodQ[fs, g, c["x"], k], Missing["LostOrbit", g],
          UnstableByFlipQ[c["multipliers"]], True,
          True, sd = c["x"]; False]]]];

(* ThresholdBisection — the gamma in [lo, hi] at which the period-k
   orbit loses stability by a multiplier through -1, i.e. where period k
   gives way to period 2k: STEMBisectThreshold on FloquetFlipTest, until
   the bracket is no wider than width. A bracket that is not stable at
   lo and flipped at hi gives Missing["BadBracket", ...]. Returns
   <|"gamma", "halfWidth", "bisections"|>. *)
ThresholdBisection[fs_Association, lo_?NumericQ, hi_?NumericQ, seed_List, k_Integer,
                   Optional[width_?NumericQ, 10^-6]] :=
  With[{r = STEMBisectThreshold[FloquetFlipTest[fs, seed, k], lo, hi, width]},
    If[MissingQ[r], r, <|"gamma" -> r["value"], "halfWidth" -> r["halfWidth"], "bisections" -> r["bisections"]|>]];


(* ── Correctness checks ──────────────────────────────────────────── *)

(* LogSlope — least-squares slope of Log[y] against t for {t, y} pairs. *)
LogSlope[pts_List] :=
  LeastSquares[Transpose[{ConstantArray[1.0, Length[pts]], pts[[All, 1]]}], Log[pts[[All, 2]]]][[2]];

(* Check 1: gamma = 0, phi(0) = 0.1. The envelope of the free damped
   oscillation decays as e^(-beta t); the rate is the least-squares slope
   of Log[peak] against t over the positive peaks (phi' = 0, phi > 0) down
   to 1e-8 rad. Tolerance 1 %. *)
DecayRateCheck[p_Association] :=
  Module[{t, ph, b = p["beta"], w0 = p["omega0"], tEnd, peaks, rate},
    tEnd = Log[0.1 / 10^-8] / b + p["T"];
    peaks = Reap[NDSolve[{ph''[t] + 2 b ph'[t] + w0^2 Sin[ph[t]] == 0, ph[0] == 0.1, ph'[0] == 0,
        WhenEvent[ph'[t] == 0 && ph[t] > 0, Sow[{t, ph[t]}]]}, {}, {t, 0, tEnd},
        PrecisionGoal -> 12, AccuracyGoal -> 16, MaxSteps -> Infinity]][[2]];
    peaks = Select[If[peaks === {}, {}, First[peaks]], #[[2]] > 10^-8 &];
    rate = -LogSlope[peaks];
    <|"rate" -> rate, "beta" -> b, "relError" -> rate / b - 1.0, "nPeaks" -> Length[peaks],
      "peakRange" -> MinMax[peaks[[All, 2]]], "pass" -> Abs[rate / b - 1.0] < 0.01|>
  ];

(* Check 2: the linear preset's steady-state amplitude, half the range of
   phi over the cycles after the transient to the end of sys's run
   (sampled every T / 4000),
   against the linear-response amplitude
   gamma omega0^2 / Sqrt[(omega0^2 - omega^2)^2 + 4 beta^2 omega^2]. 2 %. *)
LinearAmplitudeCheck[sys_Association, transient_Integer] :=
  Module[{p = sys["params"], pr = $oscillatorPresets["linear"], run, ts, ph, amp, ref},
    run = DDPRun[sys, pr["gamma"], pr["phi0"]];
    ts  = Range[transient * p["T"], sys["periods"] * p["T"], p["T"] / 4000.0];
    ph  = run["phi"][ts];
    amp = (Max[ph] - Min[ph]) / 2.0;
    ref = pr["gamma"] p["omega0"]^2 / Sqrt[(p["omega0"]^2 - p["omega"]^2)^2 + 4 p["beta"]^2 p["omega"]^2];
    <|"amplitude" -> amp, "reference" -> ref, "relError" -> amp / ref - 1.0,
      "pass" -> Abs[amp / ref - 1.0] < 0.02|>
  ];

(* Check 3: the energy balance over the whole chaos run. Residual below
   1e-6 of the drive work. *)
EnergyBalanceCheck[sys_Association] :=
  Module[{pr = $oscillatorPresets["chaos"], eb},
    eb = EnergyBalance[DDPRun[sys, pr["gamma"], pr["phi0"]]];
    Append[eb, "pass" -> Abs[eb["relative"]] < 10^-6]
  ];

(* Check 4: subharmonic and period3 against Taylor's tables at t = 30,
   31, 32 within 1e-3. Each entry also says which attractor was reached
   (detected period, net rotations), so a mismatch reports where the run
   went instead of being hidden. *)
TaylorTableCheck[sys_Association, transient_Integer, tol_?NumericQ, maxPeriod_Integer] :=
  Module[{entries},
    entries = KeyValueMap[Function[{name, ref},
      Module[{pr = $oscillatorPresets[name], run, vals, summary},
        run  = DDPRun[sys, pr["gamma"], pr["phi0"]];
        vals = run["phi"][# * run["T"]] & /@ {30.0, 31.0, 32.0};
        summary = RunSummary[run, transient, tol, maxPeriod];
        <|"preset" -> name, "values" -> vals, "reference" -> ref,
          "maxError" -> Max[Abs[vals - ref]], "pass" -> Max[Abs[vals - ref]] < 10^-3,
          "period" -> summary["period"]["period"], "rotations" -> summary["rotations"]|>]],
      $taylorTables];
    <|"entries" -> entries, "pass" -> AllTrue[entries, #["pass"] &]|>
  ];

(* Check 5: detected periods 1, 2, 4, 8 for the cascade presets. *)
CascadeCheck[sys_Association, transient_Integer, tol_?NumericQ, maxPeriod_Integer] :=
  Module[{entries},
    entries = Map[Function[{name, expected},
      Module[{pr = $oscillatorPresets[name], det},
        det = RunSummary[DDPRun[sys, pr["gamma"], pr["phi0"]], transient, tol, maxPeriod]["period"];
        <|"preset" -> name, "gamma" -> pr["gamma"], "expected" -> expected, "period" -> det["period"],
          "residual" -> det["residual"], "pass" -> det["period"] === expected|>]] @@ # &,
      {{"period1", 1}, {"period2", 2}, {"period4", 4}, {"period8", 8}}];
    <|"entries" -> entries, "pass" -> AllTrue[entries, #["pass"] &]|>
  ];

(* Check 6: thresholds of the cascade from phi(0) = -Pi/2. gamma1 in
   [1.06, 1.078] (period 1 -> 2) and gamma2 in [1.078, 1.081] (2 -> 4) by
   bisection on the Floquet multiplier of the period-1 and period-2 orbit
   through -1, to a bracket narrower than 1e-6; seeds are the attractor at
   the lower end after the full run. gamma3 in [1.081, 1.0826] (4 -> 8)
   is computed too, for the Feigenbaum ratio (gamma2 - gamma1) /
   (gamma3 - gamma2) (informational; 4.669 in the limit). Pass: gamma1
   and gamma2 within 1e-4 of Taylor's 1.0663 and 1.0793. *)
ThresholdCheck[sys_Association] :=
  Module[{fs = DDPFlowSystem[sys["params"]], seed, t1, t2, t3, ok},
    seed[name_] := Module[{pr = $oscillatorPresets[name], run, tEnd},
      run = DDPRun[sys, pr["gamma"], pr["phi0"]]; tEnd = sys["periods"] * sys["params"]["T"];
      {WrapAngle[run["phi"][tEnd]], run["dphi"][tEnd]}];
    t1 = ThresholdBisection[fs, 1.06, 1.078, seed["period1"], 1];
    t2 = ThresholdBisection[fs, 1.078, 1.081, seed["period2"], 2];
    t3 = ThresholdBisection[fs, 1.081, 1.0826, seed["period4"], 4];
    ok = AssociationQ[t1] && AssociationQ[t2];
    <|"gamma1" -> t1, "gamma2" -> t2, "gamma3" -> t3,
      "ref1" -> $taylorThresholds["gamma1"], "ref2" -> $taylorThresholds["gamma2"],
      "difference" -> If[ok, t2["gamma"] - t1["gamma"], Missing[]],
      "feigenbaum" -> If[ok && AssociationQ[t3], (t2["gamma"] - t1["gamma"]) / (t3["gamma"] - t2["gamma"]), Missing[]],
      "pass" -> ok && Abs[t1["gamma"] - $taylorThresholds["gamma1"]] < 10^-4 &&
                      Abs[t2["gamma"] - $taylorThresholds["gamma2"]] < 10^-4|>
  ];

(* DeltaPhi — |phi_2(t) - phi_1(t)| for two runs, on a grid of step
   T / 1000 from 0 to tEnd. Returns {ts, |dphi|}. *)
DeltaPhi[run1_Association, run2_Association, tEnd_?NumericQ] :=
  Module[{ts = Range[0.0, tEnd, run1["T"] / 1000.0]},
    {ts, Abs[run2["phi"][ts] - run1["phi"][ts]]}];

(* LocalPeaks — the {t, y} local maxima of y on a grid. *)
LocalPeaks[ts_List, ys_List] :=
  Module[{i = Flatten[Position[Sign[Differences[ys]], 1, {1}]]},
    Transpose[{ts, ys}][[Select[i + 1, # < Length[ys] && ys[[#]] >= ys[[# + 1]] &]]]
  ];

(* Check 7: chaos, from its preset phi(0) and phi(0) + 1e-4. |delta phi| must exceed 1 within
   16 drive cycles (Taylor: about 3.5 at t = 16). The growth rate is the
   least-squares slope of Log|delta phi| at its local peaks from t = 0 to
   the first time |delta phi| exceeds 1 (the growth phase); it must be
   positive. *)
SensitivityCheck[sys_Association] :=
  Module[{pr = $oscillatorPresets["chaos"], T = sys["params"]["T"], r1, r2, ts, d, iExceed,
          tExceed, peaks, slope},
    r1 = DDPRun[sys, pr["gamma"], pr["phi0"]];
    r2 = DDPRun[sys, pr["gamma"], pr["phi0"] + 10^-4];
    {ts, d} = DeltaPhi[r1, r2, 16.0 T];
    iExceed = FirstPosition[d, x_ /; x > 1.0, {Missing[]}, {1}][[1]];
    tExceed = If[IntegerQ[iExceed], ts[[iExceed]], Missing[]];
    peaks = Select[LocalPeaks[ts, d], NumericQ[tExceed] && #[[1]] <= tExceed &];
    slope = If[Length[peaks] >= 2, LogSlope[peaks], Missing[]];
    <|"tExceed" -> tExceed, "at16" -> Last[d], "slope" -> slope, "nPeaks" -> Length[peaks],
      "pass" -> NumericQ[tExceed] && NumericQ[slope] && slope > 0|>
  ];

(* Check 8: window, from its preset phi(0) and phi(0) + 1e-3. The peak |delta phi| in cycle 8
   (8 T to 9 T) against cycle 20 (20 T to 21 T): it must fall by at least
   four orders of magnitude (Taylor: six). *)
WindowCheck[sys_Association] :=
  Module[{pr = $oscillatorPresets["window"], T = sys["params"]["T"], r1, r2, ts, d, pk, p8, p20},
    r1 = DDPRun[sys, pr["gamma"], pr["phi0"]];
    r2 = DDPRun[sys, pr["gamma"], pr["phi0"] + 10^-3];
    {ts, d} = DeltaPhi[r1, r2, 21.0 T];
    pk[a_] := Max[Pick[d, UnitStep[ts - a T] UnitStep[(a + 1) T - ts], 1]];
    p8 = pk[8]; p20 = pk[20];
    <|"peak8" -> p8, "peak20" -> p20, "orders" -> Log10[p8 / p20],
      "pass" -> Log10[p8 / p20] >= 4|>
  ];

(* Check 9: rolling, net rotations over the first 18 drive cycles
   against Taylor's 13 clockwise (RotationCount -13). *)
$taylorRolling18 = -13;

RollingRotationCheck[sys_Association] :=
  Module[{pr = $oscillatorPresets["rolling"], run, r18},
    run = DDPRun[sys, pr["gamma"], pr["phi0"]];
    r18 = RotationCount[run["phi0"], run["phi"][18.0 run["T"]]];
    <|"rotations" -> r18, "reference" -> $taylorRolling18, "phi18" -> run["phi"][18.0 run["T"]],
      "pass" -> r18 == $taylorRolling18|>
  ];


(* ── Sweep mode ──────────────────────────────────────────────────── *)

(* Sweep presets (Taylor 12.7): gamma grid, the plotted quantity
   ("phi", wrapped to (-Pi, Pi], or "phi_dot") and how many steps a
   period must hold before the sweep announces it (minSteps). The
   cascade's step resolves single-step windows (period 6 at 1.0845), so
   it announces every change; the overview's windows of one or two steps
   would crowd the words, so it waits for three. "spoken" is the name
   the narration uses; "listen" completes "listen for ...". *)
$sweepPresets = <|
  "cascade"  -> <|"start" -> 1.06, "end" -> 1.087, "step" -> 0.0001, "quantity" -> "phi", "minSteps" -> 1,
                  "spoken" -> "cascade",
                  "listen" -> "one note becoming two, four and eight, then a dense cluster of notes in chaos"|>,
  "overview" -> <|"start" -> 1.03, "end" -> 1.53, "step" -> 0.001, "quantity" -> "phi_dot", "minSteps" -> 3,
                  "spoken" -> "overview",
                  "listen" -> "the cascade into chaos, the period-3 window, and a second cascade after a long stretch of period one"|>,
  "talk"     -> <|"start" -> 1.06, "end" -> 1.09, "step" -> 0.0002, "quantity" -> "phi", "minSteps" -> 1,
                  "spoken" -> "talk",
                  "listen" -> "one note becoming two, four and eight, then chaos"|>
|>;

(* Taylor's threshold table (12.6): gamma_n where period 2^(n-1) gives
   way to 2^n, and the onset of chaos. *)
$taylorCascade = <|"gamma1" -> 1.0663, "gamma2" -> 1.0793, "gamma3" -> 1.0821, "gamma4" -> 1.0827,
                   "gammaC" -> 1.0829|>;
$feigenbaumDelta = 4.669201609;

(* SweepGrid — start, start + step, ..., end, each the machine number
   nearest its decimal value (rounded to 1e-8 as an exact rational), so
   the grid's 1.081 is the literal 1.081 and not 1.0810000000000002: the
   integrator then takes exactly the steps it takes for the iterate
   preset (check 14). *)
SweepGrid[start_?NumericQ, end_?NumericQ, step_?NumericQ] :=
  N[Round[10^8 (start + step Range[0, Round[(end - start) / step]])] / 10^8];

(* SweepRun — the Poincare samples at n = transient + 1 .. transient +
   nSamples for every gamma, all from (phi0, dphi0), with one DDPSystem
   of transient + nSamples periods (PoincareSweep, no continuation), and
   the period detected from them (DetectPeriod, as in iterate mode).
   Prints one progress sentence per tenth of the grid. Returns
   <|"gammas", "samples" ({n, t, phi, phi'} per gamma), "periods",
   "residuals", "testedUpTo", "seconds", "transient", "nSamples", "tol",
   "phi0", "dphi0"|>. *)
SweepRun[p_Association, gammas_List, phi0_?NumericQ, dphi0_?NumericQ, transient_Integer,
         nSamples_Integer, tol_?NumericQ, maxPeriod_Integer] :=
  Module[{sys = DDPSystem[p, transient + nSamples], chunks, done = 0, t0 = AbsoluteTime[], out, dets},
    chunks = Partition[gammas, UpTo[Max[1, Ceiling[Length[gammas] / 10]]]];
    out = Flatten[Map[Function[c,
      With[{r = PoincareSweep[sys, c, phi0, dphi0]},
        done += Length[c];
        Print["  Swept ", done, " of ", Length[gammas], " gamma values in ",
              FmtDec[AbsoluteTime[] - t0, 1], " s."];
        r]], chunks], 1];
    out = Map[Take[#["samples"], {transient + 2, transient + 1 + nSamples}] &, out];
    dets = DetectPeriod[#[[All, {3, 4}]], 0, tol, maxPeriod] & /@ out;
    <|"gammas" -> gammas, "samples" -> out, "periods" -> dets[[All, "period"]],
      "residuals" -> dets[[All, "residual"]], "testedUpTo" -> dets[[1, "testedUpTo"]],
      "seconds" -> AbsoluteTime[] - t0, "transient" -> transient, "nSamples" -> nSamples,
      "tol" -> tol, "phi0" -> N[phi0], "dphi0" -> N[dphi0]|>
  ];

(* SweepQuantity — the plotted and played value of each sample. *)
SweepQuantity[samples_List, "phi"]     := WrapAngle[samples[[All, 3]]];
SweepQuantity[samples_List, "phi_dot"] := samples[[All, 4]];

(* SweepIndex — the grid index of gamma (within half a step), or Missing. *)
SweepIndex[sweep_Association, gamma_?NumericQ] :=
  Module[{i = First[Nearest[sweep["gammas"] -> "Index", gamma]]},
    If[Abs[sweep["gammas"][[i]] - gamma] < 10^-9 + Min[Abs[Differences[sweep["gammas"]]]] / 2, i, Missing["NotOnGrid", gamma]]];

(* Check 10: the cascade's four thresholds from the sweep's own data:
   ThresholdBisection (Floquet multiplier through -1) to a bracket of at
   most 1e-5, in [1.06, 1.078], [1.078, 1.081], [1.081, 1.0826] and
   [1.0826, 1.0829] for the period-1, 2, 4 and 8 orbits, each seeded with
   the sweep's last sample at the lower end. Pass: all four found, each
   within 2e-4 of Taylor's 1.0663, 1.0793, 1.0821, 1.0827 (he gives four
   decimals). *)
$sweepThresholdBrackets = {{1, 1.06, 1.078}, {2, 1.078, 1.081}, {4, 1.081, 1.0826}, {8, 1.0826, 1.0829}};

SweepThresholdCheck[fs_Association, sweep_Association, Optional[width_?NumericQ, 10^-5]] :=
  Module[{refs = Lookup[$taylorCascade, {"gamma1", "gamma2", "gamma3", "gamma4"}], res, seedAt},
    seedAt[g_] := With[{i = SweepIndex[sweep, g]},
      If[MissingQ[i], i, With[{s = sweep["samples"][[i, -1]]}, {WrapAngle[s[[3]]], s[[4]]}]]];
    res = MapThread[Function[{b, ref},
      With[{sd = seedAt[b[[2]]]},
        With[{t = If[MissingQ[sd], sd, ThresholdBisection[fs, b[[2]], b[[3]], sd, b[[1]], width]]},
          <|"k" -> b[[1]], "bracket" -> b[[2 ;; 3]], "reference" -> ref, "result" -> t,
            "pass" -> AssociationQ[t] && Abs[t["gamma"] - ref] <= 2*^-4|>]]],
      {$sweepThresholdBrackets, refs}];
    <|"entries" -> res, "gammas" -> If[AllTrue[res, AssociationQ[#["result"]] &], #["result"]["gamma"] & /@ res, Missing[]],
      "halfWidths" -> If[AllTrue[res, AssociationQ[#["result"]] &], #["result"]["halfWidth"] & /@ res, Missing[]],
      "pass" -> AllTrue[res, #["pass"] &]|>
  ];

(* CascadeThresholds — gamma1..gamma4 for the cascade from phi(0) = -Pi/2,
   phi'(0) = 0, independent of any sweep grid: ThresholdBisection in the
   brackets of check 10, each seeded with the state after a run of
   nPeriods at the bracket's lower end. Sweep and lyapunov modes speak
   their doubling words here. Returns {<|"k", "gamma" or Missing, ...|>}. *)
CascadeThresholds[p_Association, Optional[nPeriods_Integer, 600], Optional[width_?NumericQ, 10^-5]] :=
  Module[{sys = DDPSystem[p, nPeriods], fs = DDPFlowSystem[p]},
    Map[Function[b,
      Module[{run = DDPRun[sys, b[[2]], -Pi / 2.0], tEnd = nPeriods * p["T"], t},
        t = ThresholdBisection[fs, b[[2]], b[[3]], {WrapAngle[run["phi"][tEnd]], run["dphi"][tEnd]}, b[[1]], width];
        <|"k" -> b[[1]], "bracket" -> b[[2 ;; 3]], "result" -> t,
          "gamma" -> If[AssociationQ[t], t["gamma"], Missing["NotFound"]]|>]],
      $sweepThresholdBrackets]
  ];

(* CascadeAnchors — the words those thresholds move ("period two" to
   gamma1, ... "period sixteen" to gamma4); <||> unless the sweep starts
   from the cascade's initial condition, whose thresholds they are. *)
CascadeAnchors[th_List, phi0_?NumericQ, dphi0_?NumericQ] :=
  If[Abs[phi0 + Pi / 2] > 10^-9 || Abs[dphi0] > 10^-12, <||>,
    Association[Cases[Transpose[{{"period two", "period four", "period eight", "period sixteen"}, th[[All, "gamma"]]}],
      {w_, g_?NumericQ} :> (w -> g)]]];

(* Check 11: the Feigenbaum ratios (g2 - g1)/(g3 - g2) and
   (g3 - g2)/(g4 - g3) against delta = 4.6692. Each ratio's range is
   taken over every combination of g_i +- its bracket half-width. Pass:
   the first ratio within 15 % of delta; the second is reported with its
   range only (differences of about 3e-4 and 6e-4 known to 1e-5). *)
FeigenbaumRatioCheck[c10_Association] :=
  Module[{g = c10["gammas"], h = c10["halfWidths"], ratio, range, r1, r2},
    If[MissingQ[g], Return[<|"pass" -> False, "missing" -> True|>]];
    ratio[x_, i_] := (x[[i + 1]] - x[[i]]) / (x[[i + 2]] - x[[i + 1]]);
    range[i_] := MinMax[Table[ratio[g + s h, i], {s, Tuples[{-1, 1}, 4]}]];
    r1 = ratio[g, 1]; r2 = ratio[g, 2];
    <|"ratio1" -> r1, "range1" -> range[1], "ratio2" -> r2, "range2" -> range[2],
      "delta" -> $feigenbaumDelta, "relError1" -> r1 / $feigenbaumDelta - 1,
      "pass" -> Abs[r1 / $feigenbaumDelta - 1] <= 0.15|>
  ];

(* Check 12: gamma_c ~ g3 + (g3 - g2) / (delta - 1), against Taylor's
   1.0829; tolerance 2e-4, as for check 10. The same estimate from g4
   is printed as well (informational). *)
GammaCCheck[c10_Association] :=
  Module[{g = c10["gammas"], est, est4},
    If[MissingQ[g], Return[<|"pass" -> False, "missing" -> True|>]];
    est  = g[[3]] + (g[[3]] - g[[2]]) / ($feigenbaumDelta - 1);
    est4 = g[[4]] + (g[[4]] - g[[3]]) / ($feigenbaumDelta - 1);
    <|"estimate" -> est, "estimate4" -> est4, "reference" -> $taylorCascade["gammaC"],
      "pass" -> Abs[est - $taylorCascade["gammaC"]] <= 2*^-4|>
  ];

(* Check 13: the period-6 window, detected period 6 at gamma = 1.0845. *)
WindowSixCheck[sweep_Association] :=
  Module[{i = SweepIndex[sweep, 1.0845]},
    <|"gamma" -> 1.0845, "period" -> If[MissingQ[i], i, sweep["periods"][[i]]],
      "residual" -> If[MissingQ[i], i, sweep["residuals"][[i]]],
      "pass" -> !MissingQ[i] && sweep["periods"][[i]] === 6|>];

(* Check 14: at gamma = 1.078 and 1.081 the sweep's samples against the
   iterate mode's code path (DDPRun of the period2 and period4 presets
   from their phi(0)) run for the sweep's transient + samples periods,
   at the same n: largest |difference| in phi and phi' below 1e-6. Also
   (informational) how far the iterate presets' own 60-period samples
   after their 30-period transient are from the sweep's attractor at the
   same phase of the cycle. *)
IterateConsistencyCheck[p_Association, sweep_Association] :=
  Module[{entries, nTot = sweep["transient"] + sweep["nSamples"], sysLong, sys60},
    sysLong = DDPSystem[p, nTot];
    sys60 = DDPSystem[p, $oscillatorPresets["period2"]["periods"]];
    entries = Map[Function[name,
      Module[{pr = $oscillatorPresets[name], i, sw, it, d, k, it60, d60},
        i = SweepIndex[sweep, pr["gamma"]];
        If[MissingQ[i], <|"preset" -> name, "pass" -> False, "missing" -> True|>,
          sw = sweep["samples"][[i]];
          it = Take[PoincareSamples[DDPRun[sysLong, pr["gamma"], pr["phi0"]]], {sweep["transient"] + 2, nTot + 1}];
          d  = Max[Abs[sw[[All, 3 ;; 4]] - it[[All, 3 ;; 4]]]];
          k  = sweep["periods"][[i]];
          it60 = Drop[PoincareSamples[DDPRun[sys60, pr["gamma"], pr["phi0"]]], 30];
          d60 = If[IntegerQ[k], Max[Map[Function[s,
            With[{j = First[FirstPosition[Mod[sw[[All, 1]] - s[[1]], k], 0]]},
              Max[Abs[AngleDifference[sw[[j, 3]], s[[3]]]], Abs[sw[[j, 4]] - s[[4]]]]]], it60]], Missing[]];
          <|"preset" -> name, "gamma" -> pr["gamma"], "period" -> k, "difference" -> d, "difference60" -> d60,
            "pass" -> d <= 10^-6|>]]],
      {"period2", "period4"}];
    <|"entries" -> entries, "pass" -> AllTrue[entries, TrueQ[#["pass"]] &]|>
  ];

(* Check 15 (overview): period 3 at gamma = 1.13, and period 1 at 1.4
   with phi falling by 2 Pi per drive cycle (Taylor fig. 12.19): the
   rotation per cycle is (phi(last) - phi(first)) / (2 Pi (samples - 1))
   and must be -1 within 1e-6. *)
OverviewCheck[sweep_Association] :=
  Module[{i3 = SweepIndex[sweep, 1.13], i1 = SweepIndex[sweep, 1.4], p3, p1, rot},
    p3 = If[MissingQ[i3], i3, sweep["periods"][[i3]]];
    p1 = If[MissingQ[i1], i1, sweep["periods"][[i1]]];
    rot = If[MissingQ[i1], Missing[],
      With[{s = sweep["samples"][[i1]]}, (s[[-1, 3]] - s[[1, 3]]) / (2.0 Pi (Length[s] - 1))]];
    <|"period3" -> p3, "period1" -> p1, "rotationPerCycle" -> rot,
      "pass" -> p3 === 3 && p1 === 1 && NumericQ[rot] && Abs[rot + 1] < 10^-6|>
  ];


(* ── Divergence mode ─────────────────────────────────────────────── *)

(* Two pendulums from phi(0) = -Pi/2 and -Pi/2 + delta, phi'(0) = 0
   (Taylor 12.4-12.6, figures 12.11-12.14). |delta phi| is the difference
   of the unwrapped angles, as in Taylor's figures and checks 7-8. *)
$divergencePresets = <|
  "chaos"   -> <|"gamma" -> 1.105, "delta" -> 10^-4, "spoken" -> "chaos",
                 "listen" -> "the two channels drifting apart until they move independently"|>,
  "window"  -> <|"gamma" -> 1.13,  "delta" -> 10^-3, "spoken" -> "window",
                 "listen" -> "the two channels drawing together until they move as one"|>,
  "rolling" -> <|"gamma" -> 1.503, "delta" -> 10^-3, "spoken" -> "rolling",
                 "listen" -> "the two channels drifting apart while both roll over the top"|>,
  "period2" -> <|"gamma" -> 1.078, "delta" -> 10^-3, "spoken" -> "period-2",
                 "listen" -> "the two channels drawing together on the same period-2 swing"|>,
  "linear"  -> <|"gamma" -> 0.2,   "delta" -> 10^-3, "spoken" -> "linear",
                 "listen" -> "the two channels drawing together on one small, steady swing"|>
|>;
$divergencePeriods = 40;

(* DivergenceRuns — the two runs of a preset (or any gamma, delta). *)
DivergenceRuns[sys_Association, gamma_?NumericQ, delta_?NumericQ] :=
  <|"a" -> DDPRun[sys, gamma, -Pi / 2.0], "b" -> DDPRun[sys, gamma, -Pi / 2.0 + delta], "delta" -> N[delta],
    "gamma" -> N[gamma]|>;

(* DivergenceAnalysis — |delta phi| on a grid of T / 1000; the first time
   it exceeds 1 and pi; the cycle peaks E_n (largest |delta phi| in cycle
   n); the least-squares slope of ln|delta phi| ("slope", per period): if
   it exceeds 1, at its local peaks over the growth phase (t = 0 to that
   time, as check 7); otherwise at the cycle peaks from the largest one
   to the last one above the numerical floor 1e-7 (a decay rate; the
   local peaks of a converging run are mostly the noise floor); the
   plateau (median of the last 10 cycle peaks) and the levelling cycle
   (the first cycle whose peak reaches half the plateau), the latter only
   when the plateau is at least 10 times the first cycle's peak. *)
DivergenceAnalysis[dr_Association] :=
  Module[{T = dr["a"]["T"], nP = dr["a"]["periods"], ts, d, first, peaks, tEx, tPi, cyc, plateau, lev, slope},
    {ts, d} = DeltaPhi[dr["a"], dr["b"], nP T];
    first[c_] := With[{i = FirstPosition[d, x_ /; x > c, {Missing[]}, {1}][[1]]}, If[IntegerQ[i], ts[[i]], Missing["Never"]]];
    tEx = first[1.0]; tPi = first[N[Pi]];
    cyc = Table[Max[Pick[d, UnitStep[ts - n T] UnitStep[(n + 1) T - ts], 1]], {n, 0, nP - 1}];
    peaks = If[NumericQ[tEx], Select[LocalPeaks[ts, d], #[[1]] <= tEx &],
      With[{im = First[Ordering[cyc, -1]], il = Max[Flatten[Position[cyc, x_ /; x > 10^-7]]]},
        Table[{n - 1 + 0.5, cyc[[n]]}, {n, im, Max[im, il]}]]];
    slope = If[Length[peaks] >= 2, LogSlope[peaks], Missing[]];
    plateau = Median[Take[cyc, -10]];
    lev = If[plateau >= 10 cyc[[1]], FirstPosition[cyc, x_ /; x >= plateau / 2, {Missing[]}, {1}][[1]] - 1, Missing["NoLevelling"]];
    <|"ts" -> ts, "d" -> d, "tExceed1" -> tEx, "slopeKind" -> If[NumericQ[tEx], "growth", "decay"], "tPi" -> tPi, "cyclePeaks" -> cyc, "slope" -> slope,
      "nPeaks" -> Length[peaks], "plateau" -> plateau, "levelCycle" -> lev, "maxDelta" -> Max[d]|>
  ];

(* Check 16: chaos (gamma 1.105, delta 1e-4): |delta phi| exceeds 1 by
   cycle 16 and the peak slope is positive (Taylor fig. 12.13: about 3.5
   at t = 16). Check 17: window (1.13, 1e-3): the cycle peak falls by at
   least four orders from cycle 8 to cycle 20 (Taylor: six). Both are
   computed from the 40-period runs divergence mode plays; checks 7 and 8
   test the same with 100-period runs on every run of the app. *)
DivergenceChaosCheck[an_Association] :=
  <|"tExceed1" -> an["tExceed1"], "at16" -> Missing[], "slope" -> an["slope"], "nPeaks" -> an["nPeaks"],
    "pass" -> NumericQ[an["tExceed1"]] && an["tExceed1"] <= 16 && NumericQ[an["slope"]] && an["slope"] > 0|>;

DivergenceWindowCheck[an_Association] :=
  With[{p8 = an["cyclePeaks"][[9]], p20 = an["cyclePeaks"][[21]]},
    <|"peak8" -> p8, "peak20" -> p20, "orders" -> Log10[p8 / p20], "pass" -> Log10[p8 / p20] >= 4|>];


(* ── Lyapunov mode ───────────────────────────────────────────────── *)

(* DDPLyapunov — lambda1 and lambda2 (per unit time; T = 1, so per drive
   period too) by stem-core STEMLyapunovSpectrum: one step is one drive
   period of DDPFlowSystem (state and variational matrix), from the state
   x0 at a drive maximum, averaged over nPeriods. *)
DDPLyapunov[fs_Association, gamma_?NumericQ, x0_List, nPeriods_Integer] :=
  Module[{T = fs["params"]["T"], step},
    step = Function[x, With[{f = fs["flow"][N[gamma], x[[1]], x[[2]], T]}, {{f[[1]], f[[2]]}, f[[3]]}]];
    STEMLyapunovSpectrum[step, x0, nPeriods, T]
  ];

(* DDPLyapunovAt — the same after a transient of `transient` periods
   from phi(0) = -Pi/2 (one DDPRun). *)
DDPLyapunovAt[p_Association, fs_Association, gamma_?NumericQ, transient_Integer, nPeriods_Integer] :=
  Module[{run = DDPRun[DDPSystem[p, transient], gamma, -Pi / 2.0], t = transient * p["T"]},
    DDPLyapunov[fs, gamma, {run["phi"][t], run["dphi"][t]}, nPeriods]];

(* LyapunovSweepDDP — lambda1, lambda2 at every gamma of a sweep
   (SweepRun output), each from the sweep's first recorded sample (the
   state after its transient), averaged over nPeriods. Prints progress
   by tenths. *)
LyapunovSweepDDP[fs_Association, sweep_Association, nPeriods_Integer] :=
  Module[{gs = sweep["gammas"], t0 = AbsoluteTime[], out = {}, k, m},
    m = Max[1, Ceiling[Length[gs] / 10]];
    Do[
      With[{s = sweep["samples"][[i, 1]]},
        AppendTo[out, DDPLyapunov[fs, gs[[i]], {s[[3]], s[[4]]}, nPeriods]["exponents"]]];
      If[Mod[i, m] == 0 || i == Length[gs],
        Print["  Computed the exponents at ", i, " of ", Length[gs], " gamma values in ",
              FmtDec[AbsoluteTime[] - t0, 1], " s."]],
      {i, Length[gs]}];
    <|"lambda1" -> out[[All, 1]], "lambda2" -> out[[All, 2]], "seconds" -> AbsoluteTime[] - t0|>
  ];

(* Check 18: lambda1 + lambda2 = -2 beta at every grid point within 1e-3
   (the phase-space volume shrinks at the damping rate). *)
ExponentSumCheck[p_Association, l1_List, l2_List, gammas_List] :=
  Module[{err = Abs[l1 + l2 + 2 p["beta"]], i},
    i = First[Ordering[err, -1]];
    <|"worst" -> err[[i]], "worstGamma" -> gammas[[i]], "reference" -> -2 p["beta"], "pass" -> Max[err] <= 10^-3|>];

(* Check 19: linear, gamma = 0.2: lambda1 = lambda2 = -beta within 1e-3.
   The period-1 orbit's multipliers are a complex pair of modulus
   e^(-beta T), so the finite-time exponents approach -beta only as 1/N;
   3000 periods get within 1e-4 (1000 leave 2e-3). *)
LinearExponentCheck[p_Association, fs_Association, Optional[nPeriods_Integer, 3000]] :=
  Module[{e = DDPLyapunovAt[p, fs, $oscillatorPresets["linear"]["gamma"], 100, nPeriods]["exponents"]},
    <|"lambda1" -> e[[1]], "lambda2" -> e[[2]], "reference" -> -p["beta"], "periods" -> nPeriods,
      "pass" -> Max[Abs[e + p["beta"]]] <= 10^-3|>];

(* Check 20: lambda1 = 0 within 0.02 at gamma1..gamma4; the sign of
   lambda1 at Taylor's named values: < 0 at 1.065, 1.078, 1.081 (periodic),
   > 0 at 1.105 (chaos), < 0 at 1.13 (window), > 0 at 1.503 (rolling
   chaos). Each from -Pi/2 after the sweep's transient, over nPeriods. *)
$lyapunovNamedSigns = {{1.065, -1}, {1.078, -1}, {1.081, -1}, {1.105, 1}, {1.13, -1}, {1.503, 1}};

ExponentPointsCheck[p_Association, fs_Association, thresholds_List, transient_Integer, nPeriods_Integer] :=
  Module[{th, named},
    th = Map[If[NumericQ[#], <|"gamma" -> #, "lambda1" -> DDPLyapunovAt[p, fs, #, transient, nPeriods]["exponents"][[1]]|>,
                <|"gamma" -> #, "lambda1" -> Missing[]|>] &, thresholds];
    named = Map[<|"gamma" -> #[[1]], "sign" -> #[[2]],
                  "lambda1" -> DDPLyapunovAt[p, fs, #[[1]], transient, nPeriods]["exponents"][[1]]|> &, $lyapunovNamedSigns];
    <|"thresholds" -> th, "named" -> named, "periods" -> nPeriods,
      "pass" -> AllTrue[th, NumericQ[#["lambda1"]] && Abs[#["lambda1"]] <= 0.02 &] &&
                AllTrue[named, Sign[#["lambda1"]] == #["sign"] &]|>
  ];

(* Check 21: lambda1 at 1.105 against divergence mode's peak-envelope
   slope for the chaos preset and against Taylor's "four orders of
   magnitude in 16 cycles", ln(10^4)/16 = 0.576 per period. Pass: all
   three positive (the same sign); their sizes are printed, not judged. *)
ChaosRateCheck[lambda1_?NumericQ, slope_, Optional[taylor_?NumericQ, N[Log[10^4] / 16]]] :=
  <|"lambda1" -> lambda1, "slope" -> slope, "taylor" -> taylor,
    "pass" -> lambda1 > 0 && NumericQ[slope] && slope > 0 && taylor > 0|>;
