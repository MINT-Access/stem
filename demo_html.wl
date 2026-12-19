#!/usr/bin/env wolframscript

(* ================================================================
   demo_html.wl  —  Accessible HTML demo page generator

   Standalone generator: reads the outputs of a completed `demo.wl`
   run from demo/<app>/output/ and writes a single self-contained,
   offline-capable page: demo/demo.html. Runs no simulations — only
   reads existing files and writes HTML.

   Usage:
     wolframscript -file demo.wl                 run the full demo first
     wolframscript -file demo_html.wl             then generate the page
     open demo/demo.html                          (macOS; xdg-open on
                                                    Linux, start on Windows)

   If outputs for an app are missing or incomplete, a warning is
   printed and the page is generated anyway with a placeholder note
   for that app's content rather than aborting.
   ================================================================ *)

(* ── Load stem-core (for STEMHeading / STEMSection / STEMPrintN etc.) *)
$demoHtmlRoot = DirectoryName[$InputFileName];
$stemCoreRoot = FileNameJoin[{$demoHtmlRoot, "stem-core"}];
Get[FileNameJoin[{$stemCoreRoot, "init.wl"}]];

$demoDir     = FileNameJoin[{$demoHtmlRoot, "demo"}];
$demoHtmlOut = FileNameJoin[{$demoDir, "demo.html"}];
$genDate     = DateString[];

(* The release string shown in the page header and footer: the highest
   version among the RELEASE_NOTES_v<x.y.z>.md files in the repository
   root, which every release writes, so the page follows the release
   without a separate number to bump (a hard-coded "v1.5.0" here was
   still shown after v1.5.1 and v1.6.0). *)
$stemVersion = Module[{versions},
  versions = StringCases[FileNameTake /@ FileNames["RELEASE_NOTES_v*.md", $demoHtmlRoot],
    "RELEASE_NOTES_v" ~~ v : (DigitCharacter .. ~~ ("." ~~ DigitCharacter ..) ...) ~~ ".md" :>
      ToExpression /@ StringSplit[v, "."]];
  versions = Flatten[versions, 1];
  If[versions === {},
    Print["  [WARNING] no RELEASE_NOTES_v*.md in ", $demoHtmlRoot, ", so the page shows no version number."]; "",
    "v" <> StringRiffle[ToString /@ Last[SortBy[versions, PadRight[#, 3] &]], "."]]];

(* ── Demo listening order (mirrors demo.wl / demo/README.md) ─── *)
(* "bayes" is inserted immediately after "primes", before "quantum" —
   not literally "before images" as its own build-note text says,
   for the same reason thermo/montecarlo/magnetic were placed after
   quantum rather than "before primes": this page's listening order
   and demo.wl's run order have never been identical, and primes is
   already immediately followed by quantum here (images sits much
   later, at position 14) — following the page's own established
   order keeps the primes (number theory) -> bayes (probability) ->
   quantum (physics) domain-shift the original note intended, without
   uprooting bayes from primes by seven apps.

   Four more v1.4.0 apps follow the same "honour the part of the
   instruction that already holds in this array, not the part that
   would require reordering everything before it" pattern:
   - "fluid" after "waves", before "pendulum" — both hold literally
     here (waves already immediately precedes pendulum).
   - "scattering" after "magnetic" — but not "before primes" (primes
     already precedes magnetic here), so it lands before "lorenz",
     the app that already immediately follows magnetic.
   - "resonance" after "lagrange" — but not "before asteroids"
     (asteroids already precedes lagrange here), so it lands before
     "images", the app that already immediately follows lagrange.
   - "hydrogen" after "quantum" — but not "before primes" (primes
     already precedes quantum here), so it lands before "thermo", the
     app that already immediately follows quantum.

   v1.5.0 adds "blackbody" immediately after "hydrogen", before
   "thermo" — one atom's discrete spectral lines (hydrogen) to the
   continuous glow every hot object emits (blackbody) to the
   statistics of many classical particles (thermo); it does not
   displace hydrogen's own position relative to quantum/thermo, just
   inserts between them. "compton" follows immediately after
   "blackbody", before "thermo" -- from a star's continuous glow to a
   single photon-electron collision to the statistics of many
   classical particles, the same "insert between, don't displace"
   pattern. "quantum_tunnelling" follows immediately after "compton",
   before "thermo" -- from a photon-electron collision to a particle
   crossing a barrier it classically cannot cross, still one step
   before the statistics of many classical particles; same pattern
   again. "clt" follows immediately after "quantum_tunnelling", before
   "thermo" -- from one particle's barrier crossing to the statistics
   of many dice, still one step before the statistics of many gas
   particles; same pattern once more.

   "henon" follows immediately after "dynamical", before "asteroids" --
   from the logistic map's 1D period-doubling route to chaos to a
   genuinely 2D, invertible chaotic map literally derived from a
   Poincare section of the Lorenz attractor heard two entries earlier;
   it does not displace dynamical's own position relative to
   lorenz/asteroids, just inserts between them, the same "insert
   between, don't displace" pattern as every v1.4.0/v1.5.0 addition
   above.

   "brownian" follows immediately after "clt", before "thermo" -- from
   an abstract sum of dice (clt) to a physical embodiment of the same
   running-sum-of-random-steps law (a pollen grain's random walk), still
   one step before the statistics of many classical gas particles
   (thermo) -- the same "insert between, don't displace" pattern once
   more; clt already immediately precedes thermo here, so this is a
   pure insertion.

   v1.5.0 adds "qubit" immediately after "quantum", before "hydrogen" --
   from a coherent-state wave packet in a harmonic potential to the
   simplest quantum system of all, a single driven qubit, one step
   before hydrogen's exact atomic spectrum; "quantum" already
   immediately precedes "hydrogen" here, so this is a pure insertion,
   the same "insert between, don't displace" pattern as every prior
   addition above.

   "bell" follows immediately after "qubit", before "hydrogen" -- from
   one driven qubit to two entangled ones, still one step before
   hydrogen's exact atomic spectrum; "qubit" already immediately
   precedes "hydrogen" here (it was itself a pure insertion moments
   ago), so this is a pure insertion too, the same pattern once more.

   "grover" follows immediately after "bell", before "hydrogen" -- from
   two entangled qubits to a genuine quantum algorithm built from the
   same machinery, completing the v1.5.0 batch, still one step before
   hydrogen's exact atomic spectrum; "bell" already immediately
   precedes "hydrogen" here, so this is a pure insertion too, the same
   pattern once more.

   "quantum_statistics" follows immediately after "thermo", before
   "montecarlo" -- from thermo/'s classical Maxwell-Boltzmann gas to
   the deeper quantum statistics it is a limiting case of, still one
   step before montecarlo's own statistical-mechanics territory;
   "thermo" already immediately precedes "montecarlo" here, so this is
   a pure insertion too, the same pattern once more.

   "mandelbrot" follows immediately after "images", before "relativity" --
   from one Hilbert-traversal consumer to another, sonifying escape-
   iteration count instead of brightness, still one step before
   relativity's own binary-inspiral chirp; "images" already immediately
   precedes "relativity" here, so this is a pure insertion too, the
   same pattern once more.

   "oscillator" follows immediately after "henon", before "asteroids" --
   from the two maps to a real physical system, the driven damped
   pendulum, whose period-doubling cascade the logistic map's sweep has
   already played, as in demo.wl's order; a pure insertion again.

   "trajectory" comes last, after "cosmology", as in demo.wl's order: it
   is the one app that plays a file the listener supplies rather than a
   model, so it closes the page as "and now your own data". *)
$appOrder = {
  "signal", "waves", "fluid", "pendulum", "cellular", "primes", "bayes", "quantum",
  "qubit", "bell", "grover", "hydrogen", "blackbody", "compton", "quantum_tunnelling", "clt", "brownian", "thermo", "quantum_statistics", "montecarlo", "magnetic", "scattering",
  "lorenz", "dynamical", "henon", "oscillator", "asteroids", "lagrange", "resonance", "images", "mandelbrot", "relativity", "cosmology",
  "trajectory"
};

(* Spelled-out app count for the intro prose, derived from $appOrder
   itself so the page can never drift out of sync with the actual list
   the way the old hardcoded "Twenty-seven" text did once the app count
   grew to 32. IntegerName uses U+2010 (a typographic hyphen); swapped
   for a plain ASCII "-" to match the rest of the page's punctuation. *)
$appCountWordsLower = StringReplace[IntegerName[Length[$appOrder]], "\[Hyphen]" -> "-"];
$appCountWords = ToUpperCase[StringTake[$appCountWordsLower, 1]] <>
  StringDrop[$appCountWordsLower, 1];

(* ── App metadata ─────────────────────────────────────────────
   "primary_wav" / "gif" are literal filenames for every app except
   "asteroids", where output filenames are date-stamped and vary
   from run to run — those are resolved dynamically below by
   picking the most recently modified asteroids_*.wav/.gif pair
   in demo/asteroids/output/ (see $asteroidsPrimary).
   "gif_static" marks apps (cosmology) whose primary visual on disk
   is a static PNG rather than an animated GIF. *)

appMeta = <|

  "signal" -> <|
    "title" -> "Signal \[LongDash] Fourier Analysis",
    "description" ->
      "The discrete Fourier transform decomposes any signal \[LongDash] sound, " <>
      "light, a radio wave \[LongDash] into a sum of pure frequencies. This app " <>
      "builds a chord from three pure tones, buries it in random noise, then " <>
      "uses the Fourier transform to find and recover the original notes. Unlike " <>
      "every other app in this project, the audio is the phenomenon itself: you " <>
      "are not hearing a translation of something else, you are hearing the " <>
      "actual signal being analysed.",
    "listening_guide" ->
      "Press play and listen for four stages, introduced by a spoken guide: " <>
      "first the clean chord (three notes ringing together), then the same " <>
      "chord swallowed by noise, then the moment the Fourier transform sweeps " <>
      "the noise away and the three notes ring out clearly again. The " <>
      "improvement is dramatic and immediate \[LongDash] no prior knowledge of " <>
      "Fourier analysis is needed to hear it happen.",
    "primary_wav" -> "chord_narrative_full.wav",
    "primary_wav_label" -> "Full narrative (recommended)",
    "secondary_wavs" -> {
      <| "file" -> "chord_clean.wav",     "label" -> "Clean chord (no noise)" |>,
      <| "file" -> "chord_noisy.wav",     "label" -> "Noisy chord (signal buried in noise)" |>,
      <| "file" -> "chord_recovered.wav", "label" -> "Recovered chord (after Fourier filtering)" |>
    },
    "gif" -> "chord_animation.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "Animated frequency spectrum for a C major chord: three sharp peaks at " <>
      "261.63, 329.63, and 392.00 Hz emerge from a noisy broadband spectrum as " <>
      "a comb filter isolates them.",
    "cli" -> "wolframscript -file signal/main.wl -- --simulation.mode=chord",
    "github_path" -> "signal"
  |>,

  "waves" -> <|
    "title" -> "Waves \[LongDash] 2D Wave Propagation",
    "description" ->
      "The wave equation describes every ripple on a pond, every sound wave " <>
      "in air, every tremor moving through rock. This app drops a single " <>
      "pulse at the centre of a circular drum membrane and solves, " <>
      "numerically, how the resulting ripple spreads outward and reflects " <>
      "off the rim.",
    "listening_guide" ->
      "Six listening points are arranged left-to-right in the stereo field, " <>
      "from nearest the source (hard left) to farthest (hard right). Listen " <>
      "for a wave of short bursts sweeping left to right as the ripple's " <>
      "leading edge passes each point in turn \[LongDash] then, after a " <>
      "pause, the reflected wave sweeping back right to left off the " <>
      "boundary.",
    "primary_wav" -> "ripple_audio.wav",
    "primary_wav_label" -> "Listen \[LongDash] ripple propagation",
    "secondary_wavs" -> {},
    "gif" -> "ripple.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "Top-down view of a circular drum membrane with a Gaussian pulse at " <>
      "the centre: a ring-shaped wavefront expands outward, reflects off " <>
      "the circular boundary, and converges back toward the centre.",
    "cli" -> "wolframscript -file waves/main.wl -- --simulation.mode=ripple",
    "github_path" -> "waves"
  |>,

  "fluid" -> <|
    "title" -> "Fluid \[LongDash] K\[AAcute]rm\[AAcute]n Vortex Street and Aeolian Tones",
    "description" ->
      "When a fluid flows past a cylindrical obstacle at intermediate " <>
      "speeds, it sheds alternating vortices from each side \[LongDash] " <>
      "the K\[AAcute]rm\[AAcute]n vortex street, named after Theodore von " <>
      "K\[AAcute]rm\[AAcute]n who analysed its stability in 1911. The " <>
      "alternating vortices produce an oscillating lift force on the " <>
      "cylinder at a characteristic frequency: the Strouhal frequency, " <>
      "approximately 20% of the flow speed divided by the cylinder " <>
      "diameter. This frequency is directly mapped to audio pitch " <>
      "\[LongDash] the sound you hear in karman mode is the tone the " <>
      "cylinder sings in the flow. The same physics makes flags flap, " <>
      "power lines hum in the wind, and caused the Tacoma Narrows Bridge " <>
      "to oscillate destructively in 1940. The strouhal mode sweeps " <>
      "Reynolds number from steady flow through the onset of vortex " <>
      "shedding \[LongDash] listen for the pure tone appearing from " <>
      "silence at Re\[TildeTilde]47.",
    "listening_guide" ->
      "In karman mode, listen for the steady periodic tone (the Strouhal " <>
      "frequency) and the alternating clicks marking each vortex shed " <>
      "from the top and bottom of the cylinder. In strouhal mode, listen " <>
      "for the silence at low Reynolds numbers followed by the sudden " <>
      "onset of a pure tone near Re=47 \[LongDash] that moment is a fluid " <>
      "bifurcation, the same mathematical phenomenon as the logistic " <>
      "map's first period-doubling. In flag mode, the panning tone is " <>
      "the flag tip sweeping left and right across the stereo field with " <>
      "each flap.",
    "primary_wav" -> "karman_audio.wav",
    "primary_wav_label" ->
      "Listen \[LongDash] K\[AAcute]rm\[AAcute]n vortex street, Re=150, Strouhal tone with alternating vortex clicks",
    "secondary_wavs" -> {
      <| "file" -> "strouhal_audio.wav",
         "label" -> "Listen \[LongDash] Reynolds sweep: silence to onset to turbulent wake" |>,
      <| "file" -> "flag_audio.wav",
         "label" -> "Listen \[LongDash] flag flutter, panning at the flutter frequency" |>
    },
    "gif" -> "karman.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "A K\[AAcute]rm\[AAcute]n vortex street animation: alternating " <>
      "vortices shed from the top and bottom of a cylinder, drifting " <>
      "downstream in a staggered zig-zag pattern as the centroid of the " <>
      "wake advances.",
    "cli" -> "wolframscript -file fluid/main.wl",
    "github_path" -> "fluid",
    "listening_guide_note" ->
      "New to this app? See fluid/LISTENING_GUIDE.md for the " <>
      "recommended listening sequence."
  |>,

  "pendulum" -> <|
    "title" -> "Pendulum \[LongDash] Chaotic Double Pendulum",
    "description" ->
      "A single pendulum is one of the first equations students learn to " <>
      "solve. Attach a second rod to the end of the first and the motion " <>
      "becomes chaotic: two starting angles that differ by a fraction of a " <>
      "degree eventually produce completely different swings. This app " <>
      "simulates a double pendulum and gives each bob its own stereo " <>
      "channel \[LongDash] the upper bob on the left, the lower bob on the " <>
      "right.",
    "listening_guide" ->
      "Each half-swing produces one note; louder, higher notes come from " <>
      "wider, faster swings. At first the two channels swing together, " <>
      "roughly in rhythm. Listen for the moment the left and right channels " <>
      "drift out of sync with each other \[LongDash] that drift, impossible " <>
      "to predict in advance, is chaos becoming audible.",
    "primary_wav" -> "double_audio.wav",
    "primary_wav_label" -> "Listen \[LongDash] double pendulum (binaural stereo)",
    "secondary_wavs" -> {},
    "gif" -> "double_animation.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "A double pendulum swinging chaotically: two connected rods and " <>
      "bobs, the lower bob tracing a rapidly changing, unpredictable path " <>
      "beneath the upper one.",
    "cli" -> "wolframscript -file pendulum/main.wl -- --simulation.mode=double",
    "github_path" -> "pendulum"
  |>,

  "cellular" -> <|
    "title" -> "Cellular \[LongDash] Conway's Game of Life",
    "description" ->
      "Conway's Game of Life is a grid of cells that live or die each " <>
      "generation according to one simple rule: a dead cell with exactly " <>
      "three living neighbours is born, a living cell with two or three " <>
      "neighbours survives, and all others die. From that single rule, " <>
      "complex behaviour emerges. This app starts from a five-cell seed " <>
      "called the R-pentomino, which grows chaotically for hundreds of " <>
      "generations before settling down.",
    "listening_guide" ->
      "Population size controls pitch, the left/right balance of living " <>
      "cells controls stereo pan, and sudden jumps in population trigger " <>
      "short high or low accent tones. Listen for the colony's population " <>
      "rising in a rush of activity, briefly stabilising, then erupting " <>
      "again \[LongDash] population explosions and collapses are audible as " <>
      "distinct bursts.",
    "primary_wav" -> "life_rpentomino_audio.wav",
    "primary_wav_label" -> "Listen \[LongDash] Game of Life, R-pentomino",
    "secondary_wavs" -> {},
    "gif" -> "life_rpentomino_animation.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "The R-pentomino, a five-cell seed on a black-and-white grid, " <>
      "exploding into a chaotic sprawl of cells over 300 generations " <>
      "before settling into stable, oscillating patterns.",
    "cli" ->
      "wolframscript -file cellular/main.wl -- " <>
      "--simulation.life.starting_pattern=rpentomino",
    "github_path" -> "cellular"
  |>,

  "primes" -> <|
    "title" -> "Primes \[LongDash] Prime Gap Rhythm",
    "description" ->
      "Prime numbers (2, 3, 5, 7, 11, \[Ellipsis]) become more spread out as " <>
      "numbers grow larger, but the gaps between them are irregular \[LongDash] " <>
      "sometimes two primes sit right next to each other (twin primes), " <>
      "sometimes a gap stretches on for thirty numbers or more. This app " <>
      "turns the first 5000 prime gaps into a percussive rhythm, played at " <>
      "quarter speed so individual gaps are easy to count by ear.",
    "listening_guide" ->
      "Each prime triggers a short tone. Listen for pairs of " <>
      "near-simultaneous double-taps \[LongDash] those are twin primes, " <>
      "gap = 2 \[LongDash] and for stretches of silence, which are the " <>
      "larger gaps. The rhythm is irregular but never random: it is " <>
      "arithmetic, made audible.",
    "primary_wav" -> "gaps_slow.wav",
    "primary_wav_label" -> "Listen \[LongDash] prime gap rhythm (quarter speed)",
    "secondary_wavs" -> {
      <| "file" -> "gaps_audio.wav", "label" -> "Full-speed rhythm (gaps_audio.wav)" |>
    },
    "gif" -> "gaps_animation.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "A bar-chart-style animation of consecutive prime gaps for the first " <>
      "5000 primes, showing frequent small gaps and occasional tall spikes " <>
      "for larger gaps.",
    "cli" -> "wolframscript -file primes/main.wl -- --simulation.mode=gaps",
    "github_path" -> "primes"
  |>,

  "bayes" -> <|
    "title" -> "Bayesian Inference \[LongDash] Coin Bias, Gaussian Mean, and Model Comparison",
    "description" ->
      "Bayes' theorem describes how a probability distribution should update as " <>
      "evidence arrives: a prior belief, combined with new data, produces a " <>
      "posterior belief. This app sonifies that updating process directly, with " <>
      "no differential equations, orbital mechanics, or wave functions involved " <>
      "\[LongDash] the most conceptually distinct app in the project. In coin " <>
      "mode, an unknown coin bias starts from a uniform prior (every bias " <>
      "equally plausible) and is updated flip by flip via the exact Beta-Binomial " <>
      "conjugate rule; a Gaussian mode and a Bayes-factor model-comparison mode " <>
      "sonify two further kinds of Bayesian updating.",
    "listening_guide" ->
      "Listen for the sound beginning broad and noisy \[LongDash] many biases " <>
      "remain plausible \[LongDash] and narrowing to a focused tone as 100 " <>
      "simulated coin flips accumulate. A soft accent marks the first meaningful " <>
      "update (flip 10), another marks the convergence milestone, and a final " <>
      "accent marks the last flip. The narrowing itself is the inference: " <>
      "uncertainty collapsing to near-certainty as data arrives.",
    "primary_wav" -> "coin_audio.wav",
    "primary_wav_label" -> "Listen \[LongDash] Bayesian coin inference, posterior narrowing over 100 flips",
    "secondary_wavs" -> {
      <| "file" -> "gaussian_audio.wav",
         "label" -> "Listen \[LongDash] Gaussian mean estimation (pitch shifts toward the true mean)" |>,
      <| "file" -> "model_audio.wav",
         "label" -> "Listen \[LongDash] Bayes factor model comparison (stereo drift toward the favoured hypothesis)" |>
    },
    "gif" -> "coin.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "An animated Beta distribution curve over coin bias theta, starting flat " <>
      "(uniform prior) and progressively narrowing into a sharp peak near the " <>
      "true bias as simulated coin flips accumulate, coloured from blue (broad, " <>
      "uncertain) to orange (narrow, confident).",
    "cli" -> "wolframscript -file bayes/main.wl",
    "github_path" -> "bayes",
    "listening_guide_note" ->
      "New to Bayesian sonification? See bayes/LISTENING_GUIDE.md for the " <>
      "recommended listening sequence across all three modes."
  |>,

  "quantum" -> <|
    "title" -> "Quantum \[LongDash] Quantum Harmonic Oscillator",
    "description" ->
      "In quantum mechanics, a particle doesn't have one definite position " <>
      "\[LongDash] it is spread across a cloud of probability. A \"coherent " <>
      "state\" is a special quantum state whose probability cloud sloshes " <>
      "back and forth as smoothly and predictably as a classical pendulum. " <>
      "This app solves the Schr\[ODoubleDot]dinger equation exactly for a " <>
      "large-amplitude coherent state and sonifies the result.",
    "listening_guide" ->
      "Pitch tracks how spread out the probability cloud is, and stereo " <>
      "position tracks its average location as it oscillates back and " <>
      "forth. Listen for an almost perfectly smooth, periodic tone " <>
      "drifting left and right \[LongDash] that smoothness is precisely " <>
      "what makes this quantum state behave \"as classically as quantum " <>
      "mechanics allows.\"",
    "primary_wav" -> "qho_audio.wav",
    "primary_wav_label" -> "Listen \[LongDash] quantum harmonic oscillator",
    "secondary_wavs" -> {},
    "gif" -> "qho_density.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "A smooth, bell-shaped probability density curve for a quantum " <>
      "harmonic oscillator coherent state, oscillating rhythmically back " <>
      "and forth along the position axis without spreading or distorting.",
    "cli" -> "wolframscript -file quantum/main.wl -- --simulation.qho.alpha=3.0",
    "github_path" -> "quantum"
  |>,

  "qubit" -> <|
    "title" -> "Qubit \[LongDash] A Single Qubit",
    "description" ->
      "From a coherent-state wave packet in a harmonic potential to the " <>
      "simplest quantum system of all: a single qubit, `|psi> = " <>
      "\[Alpha]|0> + \[Beta]|1>`, whose state lives on the surface of the " <>
      "Bloch sphere. Driven on resonance by a classical field, it obeys " <>
      "an exact closed-form solution \[LongDash] the same Rabi oscillation " <>
      "used to flip real physical qubits in quantum-computing hardware, " <>
      "and the foundational piece of a small quantum-computing batch " <>
      "this app introduces.",
    "listening_guide" ->
      "Listen for a smoothly bending pitch, rising and falling in a " <>
      "repeating pattern \[LongDash] the rate of that rise and fall IS the " <>
      "drive frequency \[CapitalOmega], made directly audible as " <>
      "P(1)(t) = sin^2(\[CapitalOmega]t/2). Then try gates mode (a " <>
      "sequence of gates rotating the Bloch vector, sonified as a " <>
      "continuous pan/pitch glide with an accent tone at each new gate) " <>
      "and measurement mode (2000 repeated Born-rule measurements, the " <>
      "empirical frequency audibly settling toward the true probability).",
    "primary_wav" -> "qubit_rabi.wav",
    "primary_wav_label" -> "Listen \[LongDash] continuous Rabi oscillation, \[CapitalOmega]=1.5",
    "secondary_wavs" -> {
      <| "file" -> "qubit_gates.wav",
         "label" -> "Listen \[LongDash] gate sequence H, T, H, S, X applied to |0>" |>,
      <| "file" -> "qubit_measurement.wav",
         "label" -> "Listen \[LongDash] 2000 Born-rule measurements, equal superposition" |>
    },
    (* rabi mode produces a static P(1)(t) curve, not an animated GIF --
       the animated Bloch-sphere path is only produced by gates mode;
       see "gif_static", same pattern as brownian's ensemble/walk split. *)
    "gif" -> "qubit_rabi.png",
    "gif_static" -> True,
    "gif_alt" ->
      "A smooth sin-squared curve, P(1) versus time, oscillating " <>
      "cleanly between 0 and 1 with perfectly regular period \[LongDash] " <>
      "the qubit's exact Rabi oscillation probability.",
    "cli" -> "wolframscript -file qubit/main.wl -- --simulation.mode=rabi",
    "github_path" -> "qubit",
    "listening_guide_note" ->
      "New to this app? See qubit/LISTENING_GUIDE.md for the " <>
      "recommended listening sequence across all three modes."
  |>,

  "bell" -> <|
    "title" -> "Bell \[LongDash] Entanglement and the CHSH Inequality",
    "description" ->
      "From one driven qubit to two entangled ones. Einstein, Podolsky, and " <>
      "Rosen argued in 1935 that quantum mechanics must be incomplete; John " <>
      "Bell showed in 1964 that this was an experimentally testable " <>
      "question. Alain Aspect's experiments in the 1980s, and decades of " <>
      "rigorous follow-ups, found that nature violates Bell's inequality " <>
      "exactly as quantum mechanics predicts \[LongDash] Clauser, Aspect, " <>
      "and Zeilinger shared the 2022 Nobel Prize in Physics for this work. " <>
      "chsh mode turns the actual inequality-violating number into a gauge " <>
      "reading you can hear.",
    "listening_guide" ->
      "Four short notes build up the CHSH value term by term, then a " <>
      "sustained two-tone verdict: the left channel holds the classical " <>
      "limit (S=2, the most any local hidden-variable theory could ever " <>
      "produce), the right channel holds the actual measured S (2.83). The " <>
      "audible gap between the two held tones is Bell's theorem. Then try " <>
      "correlations mode (a continuous binaural sweep, quantum vs a " <>
      "genuinely derived classical prediction) and measurement mode " <>
      "(thousands of paired measurements, each side individually " <>
      "unpredictable, converging to an unmistakable correlation).",
    "primary_wav" -> "bell_chsh.wav",
    "primary_wav_label" -> "Listen \[LongDash] CHSH gauge, derived-optimal angles, S=2.83",
    "secondary_wavs" -> {
      <| "file" -> "bell_correlations.wav",
         "label" -> "Listen \[LongDash] binaural correlation sweep, quantum vs classical" |>,
      <| "file" -> "bell_measurement.wav",
         "label" -> "Listen \[LongDash] 2000 paired Bell measurements" |>
    },
    "gif" -> "bell_chsh.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "A horizontal gauge with a needle building up in four steps toward a " <>
      "final position well past the classical limit marker but at the " <>
      "quantum (Tsirelson) limit marker \[LongDash] the CHSH value S " <>
      "landing outside what any local hidden-variable theory permits.",
    "cli" -> "wolframscript -file bell/main.wl -- --simulation.mode=chsh",
    "github_path" -> "bell",
    "listening_guide_note" ->
      "New to this app? See bell/LISTENING_GUIDE.md for the " <>
      "recommended listening sequence across all three modes."
  |>,

  "grover" -> <|
    "title" -> "Grover \[LongDash] Search Algorithm",
    "description" ->
      "From two entangled qubits to a genuine quantum algorithm, and the " <>
      "third and final app in this project's quantum-computing batch. " <>
      "Grover's algorithm searches an unsorted database of N items for one " <>
      "marked item in about Sqrt[N] queries, versus the N queries any " <>
      "classical algorithm needs on average \[LongDash] a real, proven " <>
      "speedup, not just a faster constant factor. Each iteration is " <>
      "provably a rotation by a fixed angle within a two-dimensional " <>
      "subspace, verified here by explicit matrix construction rather than " <>
      "simply cited.",
    "listening_guide" ->
      "Two channels tick at once: left is a classical linear search, right " <>
      "is Grover's algorithm. Listen for which channel's \"found\" chime " <>
      "rings out first \[LongDash] the right channel should finish " <>
      "dramatically sooner, the speedup made audible as a literal " <>
      "difference in time. Then try search mode (a rising sequence of " <>
      "notes peaking at the optimal iteration, then falling again \[LongDash] " <>
      "more iterations is not always better) and geometry mode (the exact " <>
      "same rise and fall, heard as a continuously rotating pan and pitch).",
    "primary_wav" -> "grover_compare.wav",
    "primary_wav_label" -> "Listen \[LongDash] binaural race, classical vs quantum search",
    "secondary_wavs" -> {
      <| "file" -> "grover_search.wav",
         "label" -> "Listen \[LongDash] P(marked) rises, then falls past the optimum" |>,
      <| "file" -> "grover_geometry.wav",
         "label" -> "Listen \[LongDash] the literal 2D rotation, continuous" |>
    },
    "gif" -> "grover_compare.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "Two lines on a log-log plot, both rising with N: a steep straight " <>
      "line for classical search, a much shallower curve for quantum " <>
      "search, the gap between them growing wider as N increases.",
    "cli" -> "wolframscript -file grover/main.wl -- --simulation.mode=compare",
    "github_path" -> "grover",
    "listening_guide_note" ->
      "New to this app? See grover/LISTENING_GUIDE.md for the " <>
      "recommended listening sequence across all three modes."
  |>,

  "hydrogen" -> <|
    "title" -> "Hydrogen \[LongDash] Atomic Spectrum and Quantum Transitions",
    "description" ->
      "The hydrogen atom is the only atom with an exact analytic solution " <>
      "to the Schr\[ODoubleDot]dinger equation. Its electron can occupy " <>
      "discrete energy levels, and when it drops from a higher to a lower " <>
      "level it emits a photon of light at a precise frequency. The " <>
      "spectrum mode sonifies all hydrogen emission lines from the Lyman " <>
      "series through the Paschen series as a chord and a sweep \[LongDash] " <>
      "the four Balmer lines (the visible hydrogen spectrum, appearing as " <>
      "dark lines in every stellar spectrum ever observed) are marked with " <>
      "a soft bell tone. The transitions mode follows a single electron " <>
      "cascading down through random quantum jumps from an excited state " <>
      "to the ground state, producing a different quantum melody each time.",
    "listening_guide" ->
      "In spectrum mode, listen first to the chord (all lines " <>
      "simultaneously) then the sweep (each line in sequence from UV to " <>
      "IR). The four bell tones mark the Balmer series \[LongDash] the " <>
      "visible light lines of hydrogen that appear in the spectrum of " <>
      "every star. In transitions mode, listen for 20 different " <>
      "descending melodies, each a different random path through the " <>
      "energy levels, all ending on the same low final note (the ground " <>
      "state).",
    "primary_wav" -> "spectrum_audio.wav",
    "primary_wav_label" -> "Listen \[LongDash] hydrogen emission spectrum, Balmer series chord and sweep",
    "secondary_wavs" -> {
      <| "file" -> "transitions_audio.wav",
         "label" -> "Listen \[LongDash] quantum cascade, 20 realisations from n=5" |>,
      <| "file" -> "orbitals_audio.wav",
         "label" -> "Listen \[LongDash] 2p orbital Hilbert scan" |>
    },
    "gif" -> "spectrum.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "A growing stem plot of hydrogen emission-line frequencies with a " <>
      "sweeping cursor moving from ultraviolet through the visible Balmer " <>
      "lines to infrared, each line's height proportional to its Einstein " <>
      "A coefficient.",
    "cli" -> "wolframscript -file hydrogen/main.wl -- --simulation.mode=spectrum",
    "github_path" -> "hydrogen",
    "listening_guide_note" ->
      "New to hydrogen sonification? See hydrogen/LISTENING_GUIDE.md for the " <>
      "recommended listening sequence across all three modes."
  |>,

  "blackbody" -> <|
    "title" -> "Blackbody \[LongDash] Planck Black Body Radiation",
    "description" ->
      "Every object with a temperature radiates a continuous spectrum of " <>
      "light shaped only by that temperature \[LongDash] Planck's law, the " <>
      "formula whose exact fit to both the low- and high-frequency limits " <>
      "forced quantum mechanics into existence in 1900. The spectrum mode " <>
      "sweeps photon frequency from radio through microwave, infrared, " <>
      "visible, ultraviolet, to X-ray at the Sun's own temperature (5778K), " <>
      "sonified as a spectral envelope the same way thermo's Maxwell-" <>
      "Boltzmann curve is sonified \[LongDash] many simultaneous partials " <>
      "tracing the physics directly. Two soft taps mark the edges of the " <>
      "400-700nm visible band, which happens to sit almost exactly on the " <>
      "solar curve's peak \[LongDash] not a coincidence: human colour " <>
      "vision evolved around precisely this spectrum.",
    "listening_guide" ->
      "Listen first to the chord (the whole curve at once) then the sweep " <>
      "(the same curve, bin by bin, low frequency to high). The two soft " <>
      "taps mark the visible-light window \[LongDash] notice how briefly " <>
      "they land relative to the whole radio-to-X-ray sweep. That gap is " <>
      "literally all the light a human eye can see; every star emits far " <>
      "more that no eye can detect.",
    "primary_wav" -> "spectrum_audio.wav",
    "primary_wav_label" -> "Listen \[LongDash] Planck spectrum, solar T=5778K, chord and sweep",
    "secondary_wavs" -> {
      <| "file" -> "temperature_audio.wav",
         "label" -> "Listen \[LongDash] temperature sweep, 2500K red dwarf to 40000K blue giant" |>,
      <| "file" -> "star_audio.wav",
         "label" -> "Listen \[LongDash] star tour, red dwarf to white dwarf" |>
    },
    "gif" -> "spectrum.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "A Planck radiance curve plotted against log frequency, with a " <>
      "marker sweeping from left to right tracing out the radio-to-X-ray " <>
      "spectrum, the narrow visible-light band shaded and the Wien's-law " <>
      "peak marked with a red dot.",
    "cli" -> "wolframscript -file blackbody/main.wl",
    "github_path" -> "blackbody",
    "listening_guide_note" ->
      "New to this app? See blackbody/LISTENING_GUIDE.md for the " <>
      "recommended listening sequence across all three modes."
  |>,

  "compton" -> <|
    "title" -> "Compton \[LongDash] Compton Scattering",
    "description" ->
      "In 1923, Arthur Compton fired X-rays at electrons and found the " <>
      "scattered light came back at a longer wavelength \[LongDash] " <>
      "measurably lower energy \[LongDash] by an amount that depended only " <>
      "on the scattering angle. Only a particle carrying discrete " <>
      "momentum can lose energy to a recoiling electron this way; a wave " <>
      "alone cannot. The discovery mode recreates the historical test in " <>
      "binaural stereo: the left channel plays the classical (Thomson) " <>
      "prediction \[LongDash] flat, no shift at any angle \[LongDash] while " <>
      "the right channel plays the real, quantum result, its pitch " <>
      "dropping measurably as the angle increases. J.J. Thomson appears " <>
      "twice in this project: wrongly, as the plum-pudding atomic model " <>
      "scattering/ discredits, and rightly, here, as the correct " <>
      "low-energy limit of the very effect that helped confirm the photon.",
    "listening_guide" ->
      "Listen for the two channels starting in unison at theta=0 and " <>
      "pulling apart as the sweep proceeds toward theta=180 \[LongDash] " <>
      "that widening gap between the flat left channel and the falling " <>
      "right channel is the actual 1923 measurement that won Compton the " <>
      "1927 Nobel Prize in Physics.",
    "primary_wav" -> "discovery_audio.wav",
    "primary_wav_label" -> "Listen \[LongDash] Thomson vs Compton, binaural",
    "secondary_wavs" -> {
      <| "file" -> "scatter_audio.wav",
         "label" -> "Listen \[LongDash] single collision, Compton's own 1923 values" |>,
      <| "file" -> "sweep_audio.wav",
         "label" -> "Listen \[LongDash] angle sweep, the formula as a glissando" |>,
      <| "file" -> "energy_audio.wav",
         "label" -> "Listen \[LongDash] incident-energy sweep, 1 keV to 5 MeV" |>
    },
    "gif" -> "scatter.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "A collision diagram: an incoming photon arrow travels toward a " <>
      "central point, then splits into an outgoing photon arrow at the " <>
      "scattering angle and a recoiling electron arrow on the opposite " <>
      "side, each labelled with its energy.",
    "cli" -> "wolframscript -file compton/main.wl -- --simulation.mode=discovery",
    "github_path" -> "compton",
    "listening_guide_note" ->
      "New to this app? See compton/LISTENING_GUIDE.md for the " <>
      "recommended listening sequence across all four modes."
  |>,

  "quantum_tunnelling" -> <|
    "title" -> "Quantum Tunnelling \[LongDash] Barrier Crossing",
    "description" ->
      "Classically, a particle without enough energy to climb over a " <>
      "barrier is reflected with certainty. Quantum mechanically, " <>
      "there is always some nonzero chance it appears on the far side " <>
      "anyway \[LongDash] tunnelling, the effect behind alpha decay " <>
      "(Gamow, 1928), the scanning tunnelling microscope (Binnig & " <>
      "Rohrer, 1981, Nobel Prize 1986), and the tunnel diode. The " <>
      "barrier mode plays a single event as a narrated sequence: an " <>
      "incoming tone, a marker click, then a reflected tone and a " <>
      "transmitted tone sounding SIMULTANEOUSLY, loud in proportion to " <>
      "probability \[LongDash] both genuinely happen in the same " <>
      "measurement statistics, not a coin flip on any one run. Three " <>
      "presets span twelve orders of magnitude in energy, from a " <>
      "textbook electron to an illustrative (not quantitative) " <>
      "alpha-decay barrier.",
    "listening_guide" ->
      "Listen for the incoming tone, the click at the barrier, then " <>
      "the reflected and transmitted tones together \[LongDash] loud " <>
      "in proportion to their probability, at the SAME pitch (crossing " <>
      "the barrier does not change the particle's energy, only which " <>
      "side it ends up on). Try the stm and alpha_decay presets and " <>
      "notice the transmitted tone growing almost inaudibly quiet.",
    "primary_wav" -> "barrier_audio.wav",
    "primary_wav_label" -> "Listen \[LongDash] single tunnelling event, default preset",
    "secondary_wavs" -> {
      <| "file" -> "sweep_audio.wav",
         "label" -> "Listen \[LongDash] barrier-width sweep, fading toward silence" |>,
      <| "file" -> "energy_audio.wav",
         "label" -> "Listen \[LongDash] energy sweep, crossing the barrier into resonance" |>
    },
    "gif" -> "barrier.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "A barrier diagram: an incoming particle arrow travels toward a " <>
      "rectangular barrier, then splits into a reflected arrow bouncing " <>
      "back and a transmitted arrow continuing through, each arrow's " <>
      "thickness proportional to its probability.",
    "cli" -> "wolframscript -file quantum_tunnelling/main.wl",
    "github_path" -> "quantum_tunnelling",
    "listening_guide_note" ->
      "New to this app? See quantum_tunnelling/LISTENING_GUIDE.md for the " <>
      "recommended listening sequence across all three modes."
  |>,

  "clt" -> <|
    "title" -> "CLT \[LongDash] Central Limit Theorem",
    "description" ->
      "Sums and means of independent random variables become " <>
      "approximately Gaussian as more of them are combined, regardless " <>
      "of the source distribution's own shape \[LongDash] the most " <>
      "accessible statistics app in this project, no physics background " <>
      "required. The dice mode sonifies the single most recognisable " <>
      "illustration: the sum of up to ten fair six-sided dice. A single " <>
      "die is flat \[LongDash] six equally likely outcomes. Summed dice " <>
      "smooth into an unmistakable bell shape, purely from adding more " <>
      "of them together, honestly framed around SHAPE SMOOTHING rather " <>
      "than narrowing, since a sum's spread actually grows with N.",
    "listening_guide" ->
      "Listen for the flat, jagged N=1 sound smoothing into a symmetric, " <>
      "peaked bell shape by N=10 \[LongDash] purely from summing more " <>
      "dice, nothing else changing. Then try sweep mode (one source " <>
      "distribution narrowing AND smoothing at once) and compare mode " <>
      "(two very different distributions, standardized, converging to " <>
      "the identical shape in binaural stereo).",
    "primary_wav" -> "dice_audio.wav",
    "primary_wav_label" -> "Listen \[LongDash] sum of up to 10 fair dice, flat to bell-shaped",
    "secondary_wavs" -> {
      <| "file" -> "sweep_audio.wav",
         "label" -> "Listen \[LongDash] sample-mean sweep, narrowing and smoothing" |>,
      <| "file" -> "compare_audio.wav",
         "label" -> "Listen \[LongDash] uniform vs exponential, standardized, binaural" |>
    },
    "gif" -> "dice.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "A bar chart of the probability of each possible dice-sum value, " <>
      "flat and six-barred at N=1, becoming progressively smoother and " <>
      "more bell-shaped as more dice are summed together.",
    "cli" -> "wolframscript -file clt/main.wl -- --simulation.mode=dice",
    "github_path" -> "clt",
    "listening_guide_note" ->
      "New to this app? See clt/LISTENING_GUIDE.md for the " <>
      "recommended listening sequence across all three modes."
  |>,

  "brownian" -> <|
    "title" -> "Brownian Motion \[LongDash] The Random Walk",
    "description" ->
      "In 1827, Robert Brown watched pollen grains jiggle erratically " <>
      "in water, and ruled out life as the cause by seeing the same " <>
      "jiggling in inorganic dust. Einstein showed in 1905 that the " <>
      "motion was the visible signature of countless collisions with " <>
      "individual water molecules \[LongDash] direct evidence for the " <>
      "physical reality of atoms, quantitatively confirmed by Jean " <>
      "Perrin (1908-1909, Nobel Prize 1926). Ensemble mode tracks 150 " <>
      "independent walkers and sonifies their averaged distance from " <>
      "the origin: a single rising tone whose climb visibly slows over " <>
      "time \[LongDash] displacement growing as the square root of " <>
      "time, not linearly, unlike ordinary ballistic motion.",
    "listening_guide" ->
      "Listen for the tone's climb slowing down rather than staying " <>
      "steady \[LongDash] that slowing IS the square-root-of-time law. " <>
      "Then try walk mode (a single random walk, volume tracking " <>
      "distance from the start rather than speed) and temperature mode " <>
      "(the same walk, hotter or colder, via the Stokes-Einstein " <>
      "relation).",
    "primary_wav" -> "brownian_ensemble.wav",
    "primary_wav_label" -> "Listen \[LongDash] 150-walker ensemble, the square-root-of-time law",
    "secondary_wavs" -> {
      <| "file" -> "brownian_walk.wav",
         "label" -> "Listen \[LongDash] a single random walk" |>,
      <| "file" -> "brownian_temperature.wav",
         "label" -> "Listen \[LongDash] Stokes-Einstein temperature sweep, 275K-350K" |>
    },
    (* No animated GIF is produced in ensemble mode — brownian_ensemble.png
       is the static plot; see "gif_static". *)
    "gif" -> "brownian_ensemble.png",
    "gif_static" -> True,
    "gif_alt" ->
      "A plot of distance from the origin versus time: several " <>
      "individual random walkers trace noisy, wandering grey curves, " <>
      "while a clean blue curve \[LongDash] their average \[LongDash] " <>
      "rises smoothly with a visibly slowing, concave, square-root " <>
      "shape, closely tracking a dashed theoretical curve.",
    "cli" -> "wolframscript -file brownian/main.wl -- --simulation.mode=ensemble",
    "github_path" -> "brownian",
    "listening_guide_note" ->
      "New to this app? See brownian/LISTENING_GUIDE.md for the " <>
      "recommended listening sequence across all three modes."
  |>,

  "thermo" -> <|
    "title" -> "Thermo \[LongDash] Maxwell-Boltzmann Speed Distribution",
    "description" ->
      "At thermal equilibrium, the speeds of gas molecules follow the " <>
      "Maxwell-Boltzmann distribution \[LongDash] a precise curve whose " <>
      "shape depends only on temperature and molecular mass. This app " <>
      "sweeps temperature from 100 K to 1000 K for helium gas, " <>
      "synthesising audio whose spectral shape literally matches the " <>
      "distribution at each temperature: the sound broadens and " <>
      "brightens as the gas heats up and molecules move faster. Three " <>
      "soft taps at each temperature step mark the most probable speed, " <>
      "the mean speed, and the RMS speed \[LongDash] the three " <>
      "characteristic speeds of the distribution.",
    "listening_guide" ->
      "Listen for the sound broadening and rising in pitch as " <>
      "temperature increases from cold (a narrow, dark cluster of " <>
      "tones) to hot (a wide, bright spread). The soft triple-tap at " <>
      "each step marks the three characteristic speeds.",
    "primary_wav" -> "distribution_audio.wav",
    "primary_wav_label" ->
      "Listen \[LongDash] Maxwell-Boltzmann sweep, helium 100 K \[RightArrow] 1000 K",
    "secondary_wavs" -> {
      <| "file" -> "cooling_audio.wav",
         "label" -> "Listen \[LongDash] thermal cooling, 1000 K \[RightArrow] 50 K" |>
    },
    "gif" -> "distribution.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "An animated Maxwell-Boltzmann speed distribution curve for " <>
      "helium gas, broadening and shifting toward higher speeds as " <>
      "temperature rises from 100 K to 1000 K, coloured from blue " <>
      "(cold) to red (hot).",
    "cli" -> "wolframscript -file thermo/main.wl",
    "github_path" -> "thermo"
  |>,

  "quantum_statistics" -> <|
    "title" -> "Quantum Statistics \[LongDash] Bose-Einstein, Fermi-Dirac, Maxwell-Boltzmann",
    "description" ->
      "From thermo/'s classical gas to the deeper quantum statistics it is " <>
      "a limiting case of. Three occupation-number distributions describe " <>
      "how many particles sit in a single-particle state of energy " <>
      "epsilon: Bose-Einstein (bosons, no cap), Fermi-Dirac (fermions, " <>
      "capped at exactly one per state by the Pauli exclusion principle), " <>
      "and Maxwell-Boltzmann (the classical limit both quantum " <>
      "distributions reduce to when energy far exceeds the thermal " <>
      "scale kT). fermi_sea mode shows the textbook zero-temperature " <>
      "limit: a sharp step function, exactly filled below the Fermi " <>
      "energy and exactly empty above it, blurring into a smooth " <>
      "exponential tail as temperature rises.",
    "listening_guide" ->
      "One chord per temperature step, coldest to warmest. Listen for a " <>
      "bright, sharply-defined texture at the coldest step \[LongDash] " <>
      "the step function \[LongDash] softening into a duller, more even " <>
      "wash of sound as temperature rises and the step blurs. Then try " <>
      "spectrum mode (all three distributions at once, as three " <>
      "differently-panned voices) and temperature mode (the same three " <>
      "voices swept over temperature instead of energy).",
    "primary_wav" -> "quantum_statistics_fermi_sea.wav",
    "primary_wav_label" -> "Listen \[LongDash] Fermi sea, T-0 step sharpening to blurring",
    "secondary_wavs" -> {
      <| "file" -> "quantum_statistics_spectrum.wav",
         "label" -> "Listen \[LongDash] three distributions at once, T=300K" |>,
      <| "file" -> "quantum_statistics_temperature.wav",
         "label" -> "Listen \[LongDash] three distributions swept over temperature" |>
    },
    "gif" -> "quantum_statistics_fermi_sea.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "A curve that starts as a sharp step \[LongDash] flat near 1 then " <>
      "dropping suddenly to flat near 0 \[LongDash] and gradually smooths " <>
      "into a gentle, gradual slope as temperature rises through several " <>
      "animated frames.",
    "cli" -> "wolframscript -file quantum_statistics/main.wl -- --simulation.mode=fermi_sea",
    "github_path" -> "quantum_statistics",
    "listening_guide_note" ->
      "New to this app? See quantum_statistics/LISTENING_GUIDE.md for " <>
      "the recommended listening sequence across all three modes."
  |>,

  "montecarlo" -> <|
    "title" -> "Monte Carlo \[LongDash] Ising Model Phase Transition",
    "description" ->
      "The 2D Ising model is the simplest physical system that shows a " <>
      "genuine phase transition: a square lattice of magnetic spins " <>
      "that spontaneously orders below a critical temperature T_c " <>
      "\[TildeEqual] 2.269 (in units of J/k) and disorders above it. " <>
      "The Metropolis algorithm updates the lattice stochastically, " <>
      "accepting energy-raising moves with a temperature-dependent " <>
      "probability \[LongDash] the correct way to sample thermal " <>
      "equilibrium. This app sweeps temperature from disorder (T=4) " <>
      "through the critical point down into ferromagnetic order " <>
      "(T=0.5). The critical point is the loudest, most turbulent " <>
      "moment: maximum fluctuations, correlated domains at all scales " <>
      "simultaneously.",
    "listening_guide" ->
      "Listen for three distinct phases: a quiet noisy opening " <>
      "(disordered spins at T=4), a loud turbulent middle (the phase " <>
      "transition near T=2.27 \[LongDash] the loudest moment), and a " <>
      "settling into a steady high-pitched tone (ferromagnetic order " <>
      "at T=0.5). A quieter background layer scans the spin grid in " <>
      "Hilbert curve order \[LongDash] rapid pitch alternation means " <>
      "disorder, long held tones mean large aligned domains.",
    "primary_wav" -> "sweep_audio.wav",
    "primary_wav_label" ->
      "Listen \[LongDash] Metropolis sweep, T = 4.0 \[RightArrow] 0.5 through T_c",
    "secondary_wavs" -> {
      <| "file" -> "critical_audio.wav",
         "label" -> "Listen \[LongDash] at the critical point T_c (scale-free fluctuations)" |>,
      <| "file" -> "quench_audio.wav",
         "label" -> "Listen \[LongDash] instantaneous quench from disorder to order" |>
    },
    "gif" -> "sweep.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "A two-panel animation: a 32\[Times]32 grid of black-and-white " <>
      "spins coarsening from random noise into large aligned domains, " <>
      "alongside a magnetisation curve descending through the critical " <>
      "temperature.",
    "cli" -> "wolframscript -file montecarlo/main.wl",
    "github_path" -> "montecarlo"
  |>,

  "magnetic" -> <|
    "title" -> "Magnetic \[LongDash] Charged Particles in a Magnetic Field",
    "description" ->
      "A charged particle moving in a magnetic field experiences the " <>
      "Lorentz force, causing it to spiral in circles \[LongDash] or " <>
      "helices, or cycloids, or mirror-bouncing trajectories " <>
      "\[LongDash] depending on the field geometry. The cyclotron " <>
      "frequency (the orbital rate) depends only on the charge-to-mass " <>
      "ratio and field strength, not on the particle's speed. This app " <>
      "simulates four phenomena: simple cyclotron orbits, E\[Times]B " <>
      "drift (a cycloid caused by crossed electric and magnetic " <>
      "fields), magnetic mirror trapping (the principle behind the Van " <>
      "Allen radiation belts), and a chord of three simultaneous " <>
      "cyclotron frequencies for a proton, an alpha particle, and an " <>
      "electron.",
    "listening_guide" ->
      "In mirror mode, listen for the pitch rising as the particle " <>
      "approaches the mirror point and falling as it retreats " <>
      "\[LongDash] repeated bouncing between the two ends of the " <>
      "magnetic bottle. The accent tones mark each reflection. The Van " <>
      "Allen radiation belts work exactly this way: solar wind " <>
      "particles trapped between the polar mirror points of Earth's " <>
      "magnetic field, bouncing back and forth.",
    "primary_wav" -> "mirror_audio.wav",
    "primary_wav_label" -> "Listen \[LongDash] magnetic mirror, Van Allen belt trapping",
    "secondary_wavs" -> {
      <| "file" -> "cyclotron_audio.wav",
         "label" -> "Listen \[LongDash] cyclotron orbit (pure circular motion)" |>,
      <| "file" -> "multi_audio.wav",
         "label" -> "Listen \[LongDash] proton, alpha, electron chord" |>
    },
    "gif" -> "mirror.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "A 3D trajectory of a charged particle spiralling along a " <>
      "magnetic field line, bouncing back from a mirror point near " <>
      "each end and returning toward the midplane, coloured by local " <>
      "field strength.",
    "cli" -> "wolframscript -file magnetic/main.wl -- --simulation.mode=mirror",
    "github_path" -> "magnetic"
  |>,

  "scattering" -> <|
    "title" -> "Scattering \[LongDash] Rutherford Alpha Particle Scattering",
    "description" ->
      "In 1909, Hans Geiger and Ernest Marsden fired alpha particles at " <>
      "gold foil and found that some bounced nearly straight back " <>
      "\[LongDash] completely impossible if the atom's positive charge " <>
      "were spread uniformly, as Thomson's plum-pudding model assumed. " <>
      "Ernest Rutherford proposed the atomic nucleus in 1911 to explain " <>
      "it: a tiny, dense concentration of positive charge that could " <>
      "deflect alpha particles through large angles. This app sonifies " <>
      "that discovery. In discovery mode, the left stereo channel plays " <>
      "the Thomson model prediction (all small angles, uniform quiet " <>
      "sound) while the right plays the Rutherford model (same " <>
      "background plus occasional loud large-angle events). The " <>
      "large-angle events present in the right channel and completely " <>
      "absent in the left are what changed physics.",
    "listening_guide" ->
      "Use headphones for discovery mode. Focus on the left channel " <>
      "first (Thomson \[LongDash] quiet, uniform), then the right channel " <>
      "(Rutherford \[LongDash] same background plus sudden loud " <>
      "high-pitched events). Those sudden events in the right channel " <>
      "are the backscatter that Rutherford called as surprising as " <>
      "artillery shells bouncing off tissue paper. In scatter mode, " <>
      "listen for pitch and loudness rising as the particle approaches " <>
      "the nucleus (the loudness follows the repelling force), the click " <>
      "at closest approach, and the departure at the scattering angle.",
    "primary_wav" -> "discovery_audio.wav",
    "primary_wav_label" ->
      "Listen \[LongDash] Thomson vs Rutherford: the experiment that discovered the nucleus (stereo)",
    "secondary_wavs" -> {
      <| "file" -> "scatter_audio.wav",
         "label" -> "Listen \[LongDash] single trajectory, b=1.0 (90\[Degree] scattering)" |>,
      <| "file" -> "distribution_audio.wav",
         "label" -> "Listen \[LongDash] beam of 200 particles, Rutherford cross-section" |>
    },
    "gif" -> "discovery.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "Side-by-side growing angular-distribution histograms for the " <>
      "Thomson and Rutherford models: the Thomson histogram stays " <>
      "confined to a narrow band near zero degrees, while the Rutherford " <>
      "histogram shows a long tail reaching to large angles.",
    "cli" -> "wolframscript -file scattering/main.wl -- --simulation.mode=discovery",
    "github_path" -> "scattering",
    "listening_guide_note" ->
      "New to this app? See scattering/LISTENING_GUIDE.md for the " <>
      "recommended listening sequence."
  |>,

  "lorenz" -> <|
    "title" -> "Lorenz \[LongDash] Strange Attractors",
    "description" ->
      "A strange attractor is a shape that a system's trajectory is drawn " <>
      "toward, but never repeats or escapes. The Lorenz equations, " <>
      "published in 1963, were the first rigorous proof that a system with " <>
      "no randomness at all can still be practically unpredictable \[LongDash] " <>
      "the origin of the phrase \"the butterfly effect.\" This app plays " <>
      "the R\[OSlash]ssler attractor, a cousin of Lorenz with a simpler, " <>
      "single-loop geometry, producing a smoother, less jagged sonification.",
    "listening_guide" ->
      "Each turning point of the trajectory triggers one note, mapped to a " <>
      "minor pentatonic scale. Listen for phrases that sound almost like a " <>
      "recurring melody \[LongDash] then notice how they never quite repeat " <>
      "exactly. That near-repetition without ever truly repeating is what " <>
      "deterministic chaos sounds like.",
    "primary_wav" -> "rossler_audio.wav",
    "primary_wav_label" -> "Listen \[LongDash] R\[OSlash]ssler attractor",
    "secondary_wavs" -> {},
    "gif" -> "rossler_animation.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "A single-loop trajectory of the R\[OSlash]ssler attractor tracing a " <>
      "continuous ribbon-like path in three dimensions, colour-graded from " <>
      "blue (early) to orange and red (recent), circling and drifting " <>
      "without ever closing on itself.",
    "cli" -> "wolframscript -file lorenz/main.wl -- --simulation.mode=rossler",
    "github_path" -> "lorenz"
  |>,

  "dynamical" -> <|
    "title" -> "Logistic Map \[LongDash] Period-Doubling Route to Chaos",
    "description" ->
      "The logistic map x_{n+1} = r\[CenterDot]x_n\[CenterDot](1-x_n) is one " <>
      "of the simplest equations in mathematics that produces chaos. As the " <>
      "growth parameter r increases, the long-term behaviour transitions " <>
      "from a single stable value through a cascade of period-doublings " <>
      "\[LongDash] one note becomes two, then four, then eight \[LongDash] " <>
      "before dissolving into chaos. This period-doubling cascade is " <>
      "governed by the Feigenbaum constant (\[TildeTilde]4.669), a universal " <>
      "number that appears in any smooth one-dimensional map, not just this " <>
      "one. The sweep mode traverses the full route from r=2.5 to r=4.0 in " <>
      "a single audio file.",
    "listening_guide" ->
      "Listen for the rhythm doubling \[LongDash] one repeating note " <>
      "becomes two alternating notes, then four, then eight, each doubling " <>
      "faster than the last. After the chaos begins, listen for a sudden " <>
      "return to a clear three-note rhythm near the end: that is the " <>
      "period-3 window near r\[TildeTilde]3.83, an island of order whose " <>
      "existence is guaranteed by a mathematical theorem. The event " <>
      "markers (accent tones) mark the first bifurcation, the onset of " <>
      "chaos, and the period-3 window.",
    "primary_wav" -> "sweep_audio.wav",
    "primary_wav_label" -> "Listen \[LongDash] logistic map bifurcation sweep, r = 2.5 \[RightArrow] 4.0",
    "secondary_wavs" -> {
      <| "file" -> "iterate_audio.wav",
         "label" -> "Listen \[LongDash] period-3 window (three-note rhythm in chaos)" |>
    },
    "gif" -> "sweep.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "A bifurcation diagram progressively drawn as r sweeps from 2.5 to " <>
      "4.0: a single line splits into two, then four, then eight branches, " <>
      "fracturing into a dense chaotic band with a visible gap \[LongDash] " <>
      "the period-3 window \[LongDash] near the right edge.",
    "cli" -> "wolframscript -file dynamical/main.wl",
    "github_path" -> "dynamical"
  |>,

  "henon" -> <|
    "title" -> "H\[EAcute]non Map \[LongDash] A 2D Invertible Chaotic Attractor",
    "description" ->
      "The H\[EAcute]non map (x_{n+1} = 1 - a\[CenterDot]x_n^2 + y_n, " <>
      "y_{n+1} = b\[CenterDot]x_n) was built by Michel H\[EAcute]non in 1976 as " <>
      "the simplest system that still captures the essential dynamics of a " <>
      "Poincar\[EAcute] section through the Lorenz attractor \[LongDash] a " <>
      "genuine, concrete link to the Lorenz app heard earlier. Unlike the " <>
      "logistic map, the H\[EAcute]non map is exactly invertible: it can " <>
      "always be run backwards to recover the point that came before. At the " <>
      "canonical parameters a=1.4, b=0.3 it produces a fractal strange " <>
      "attractor with a box-counting dimension around 1.2.",
    "listening_guide" ->
      "Stereo pan tracks the trajectory's x-position; pitch tracks its " <>
      "y-position; accent tones mark each turning point where the " <>
      "trajectory folds back on itself. Watch the GIF's point cloud grow " <>
      "into the attractor's characteristic banded, folded shape \[LongDash] " <>
      "that banding is the fractal structure a cross-section through it " <>
      "would reveal.",
    "primary_wav" -> "attractor_audio.wav",
    "primary_wav_label" -> "Listen \[LongDash] H\[EAcute]non attractor, a=1.4, b=0.3",
    "secondary_wavs" -> {},
    "gif" -> "attractor.gif",
    (* names until 2026-12-18 (backlog #48): used when demo/ comes from an
       earlier demo.wl run and holds only these *)
    "legacy_names" -> <|"attractor_audio.wav" -> "henon_attractor.wav",
                        "attractor.gif"       -> "henon_attractor.gif"|>,
    "gif_static" -> False,
    "gif_alt" ->
      "A growing point cloud on the map's native x-y plane, colour-graded " <>
      "from blue (early) to orange and red (recent), tracing a wide, thin, " <>
      "folded crescent shape \[LongDash] the H\[EAcute]non strange attractor's " <>
      "fractal cross-section.",
    "cli" -> "wolframscript -file henon/main.wl",
    "github_path" -> "henon"
  |>,

  "oscillator" -> <|
    "title" -> "Driven Damped Pendulum \[LongDash] Period Doubling in a Real System",
    "description" ->
      "A pendulum with friction, pushed by a periodic drive: the equation " <>
      "of Taylor's Classical Mechanics, chapter 12, with the drive at 2/3 " <>
      "of the natural frequency and the damping at 1/4 of it. As the drive " <>
      "strength gamma rises past 1.0664, the swing repeats only every second " <>
      "push; past 1.0793 every fourth; past 1.0821 every eighth; and from " <>
      "about 1.0829 never again \[LongDash] the same period-doubling route to " <>
      "chaos as the logistic map, here in a differential equation, with the " <>
      "same Feigenbaum ratio between the steps. The app checks Taylor's " <>
      "values as it runs, and has four modes: one run at fixed gamma " <>
      "(iterate, ten presets), the bifurcation diagram over gamma (sweep), " <>
      "two pendulums started 0.0001 apart (divergence), and the Lyapunov " <>
      "exponent over gamma (lyapunov).",
    "listening_guide" ->
      "A click marks every push of the drive, and a gliding tone follows " <>
      "the pendulum's angle. After the transient (an 880 Hz marker) a short " <>
      "note sounds at each click, its pitch the angle at that push: count " <>
      "the notes before the pattern repeats. At gamma = 1.081 it repeats " <>
      "every fourth note. The second recording sweeps gamma from 1.06 to " <>
      "1.09, eight notes per step: one pitch becomes two, four and eight " <>
      "before scattering into chaos, and the sweep says \"period two\", " <>
      "\"period four\" and \"chaos\" as it passes them.",
    "primary_wav" -> "iterate_period4_audio.wav",
    "primary_wav_label" -> "Listen \[LongDash] driven damped pendulum, period 4 (gamma = 1.081)",
    "secondary_wavs" -> {
      <| "file" -> "sweep_talk_audio.wav",
         "label" -> "Listen \[LongDash] the cascade as a sweep, gamma = 1.06 \[RightArrow] 1.09" |>
    },
    "gif" -> "iterate_period4.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "Two panels: on the left the pendulum swinging, with a bar at the " <>
      "top showing the drive; on the right its phase portrait, angle " <>
      "against angular velocity, the last drive cycle as a trail and a dot " <>
      "at every drive maximum, grey during the transient and orange after " <>
      "it. The orange dots settle on four points visited in turn.",
    "cli" -> "wolframscript -file oscillator/main.wl -- --simulation.oscillator.preset=period4",
    "github_path" -> "oscillator"
  |>,

  "asteroids" -> <|
    "title" -> "Asteroids \[LongDash] Live NASA Near-Earth Object Data",
    "description" ->
      "Every day, dozens of asteroids pass near Earth. This app fetches " <>
      "live close-approach data from NASA's Near-Earth Object Web Service " <>
      "for the last seven days and turns every asteroid into a single " <>
      "tone. Because the data is live, this is the only " <>
      "simulation in the project whose output is different every single " <>
      "time it runs.",
    "listening_guide" ->
      "Pitch reflects how close each asteroid came to Earth; louder, " <>
      "brighter notes with a harsher timbre mark potentially hazardous " <>
      "asteroids, while calmer, warmer tones mark safe ones. Notes play in " <>
      "order from the farthest asteroid to the closest, so listen for the " <>
      "texture thickening and sharpening as the sequence builds toward the " <>
      "nearest approach.",
    (* Resolved dynamically at generation time — see $asteroidsPrimary. *)
    "primary_wav" -> Automatic,
    "primary_wav_label" -> "Listen \[LongDash] near-Earth asteroids (last 7 days)",
    "secondary_wavs" -> {},
    "gif" -> Automatic,
    "gif_static" -> False,
    "gif_alt" ->
      "Top-down solar system view with Earth at the centre and concentric " <>
      "reference rings; asteroid dots appear one by one at increasing " <>
      "distance, coloured cyan for safe and red for potentially hazardous.",
    "cli" -> "wolframscript -file asteroids/main.wl",
    "github_path" -> "asteroids"
  |>,

  "lagrange" -> <|
    "title" -> "Lagrange \[LongDash] Lagrange Point Stability",
    "description" ->
      "In the rotating frame of two orbiting bodies \[LongDash] the Sun and " <>
      "Jupiter, say \[LongDash] there are five special positions where a " <>
      "third, much smaller object can sit in equilibrium. Two of them, " <>
      "called L4 and L5, are genuinely stable: more than ten thousand real " <>
      "\"Trojan\" asteroids have been orbiting at Jupiter's L4 and L5 " <>
      "points for billions of years. This app places a test particle near " <>
      "L4 and tracks its motion.",
    "listening_guide" ->
      "Pitch follows the particle's angular velocity as it slowly loops " <>
      "around L4; stereo position sweeps left and right as it drifts " <>
      "toward the Sun and back toward Jupiter; short accent tones mark " <>
      "each closest pass. Listen for a tone that drifts and undulates " <>
      "gently forever without ever resolving or escaping \[LongDash] that " <>
      "endless, unchanging quality is exactly what orbital stability " <>
      "sounds like.",
    "primary_wav" -> "l4_audio.wav",
    "primary_wav_label" -> "Listen \[LongDash] L4 tadpole orbit, Sun-Jupiter",
    "secondary_wavs" -> {},
    "gif" -> "l4.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "A test particle's path in the Sun-Jupiter co-rotating frame, " <>
      "tracing a small looping (\"tadpole\") orbit around the L4 point 60 " <>
      "degrees ahead of Jupiter, never drifting away.",
    "cli" -> "wolframscript -file lagrange/main.wl -- --simulation.mode=l4",
    "github_path" -> "lagrange"
  |>,

  "resonance" -> <|
    "title" -> "Resonance \[LongDash] Orbital Resonances and the Music of the Spheres",
    "description" ->
      "Io, Europa, and Ganymede orbit Jupiter in exact 4:2:1 period ratios " <>
      "\[LongDash] a Laplace resonance maintained for billions of years. " <>
      "In musical terms, 4:2:1 is a two-octave interval: the most " <>
      "consonant possible spacing. This app assigns Ganymede the note C3, " <>
      "Europa C4, and Io C5 \[LongDash] and plays them as they orbit, one " <>
      "note per orbit. The result is a three-voice musical canon where " <>
      "the rhythm IS the orbital mechanics. The kirkwood mode makes the " <>
      "Kirkwood gaps in the asteroid belt audible as silences: regions " <>
      "cleared by Jupiter's resonances over billions of years. The " <>
      "saturn mode does the same for Saturn's rings, with the Cassini " <>
      "Division \[LongDash] visible through any small telescope \[LongDash] " <>
      "producing a clear gap in the ring sound.",
    "listening_guide" ->
      "In galilean mode, count the Io notes (highest pitch, C5) per " <>
      "Ganymede note (lowest, C3) \[LongDash] you should hear exactly 4. " <>
      "The repeating three-voice pattern has been playing in the Jovian " <>
      "system for billions of years. In kirkwood mode, the silences in " <>
      "the sweep are the Kirkwood gaps \[LongDash] named after Daniel " <>
      "Kirkwood who noticed them in 1866. In saturn mode, the long " <>
      "silence in the middle of the sweep is the Cassini Division, " <>
      "discovered in 1675.",
    "primary_wav" -> "galilean_audio.wav",
    "primary_wav_label" -> "Listen \[LongDash] Io, Europa, Ganymede: 4:2:1 two-octave orbital canon",
    "secondary_wavs" -> {
      <| "file" -> "kirkwood_audio.wav",
         "label" -> "Listen \[LongDash] Kirkwood gaps: silences in the asteroid belt" |>,
      <| "file" -> "saturn_audio.wav",
         "label" -> "Listen \[LongDash] Saturn's rings and the Cassini Division" |>
    },
    "gif" -> "galilean.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "Top-down orbital animation of Io, Europa, and Ganymede circling " <>
      "Jupiter with fading trails, the three moons periodically " <>
      "realigning in their exact 4:2:1 period lock.",
    "cli" -> "wolframscript -file resonance/main.wl",
    "github_path" -> "resonance",
    "listening_guide_note" ->
      "New to this app? See resonance/LISTENING_GUIDE.md for the " <>
      "recommended listening sequence."
  |>,

  "images" -> <|
    "title" -> "Images \[LongDash] Image Sonification via Hilbert Curve",
    "description" ->
      "A two-dimensional image \[LongDash] a scientific plot, a false-colour " <>
      "map, a photograph \[LongDash] is hard to describe in sound because a " <>
      "simple left-to-right, row-by-row scan makes neighbouring pixels " <>
      "jump around unpredictably in time. This app instead traverses the " <>
      "image along a Hilbert curve, a path that guarantees pixels close " <>
      "together in the image stay close together in the resulting sound. " <>
      "A colour mode maps each pixel to a pitch by position in the visible " <>
      "spectrum \[LongDash] violet is the lowest pitch, red is the highest " <>
      "\[LongDash] and a pedagogical scan_horizontal mode traverses the same " <>
      "image in simple row-by-row order, so a listener can hear the " <>
      "Hilbert curve's locality benefit directly by comparison.",
    "listening_guide" ->
      "In brightness mode, dark pixels produce low tones and bright " <>
      "pixels produce high tones, with logarithmic scaling matching how " <>
      "human hearing perceives frequency. Listen for the smooth sweep " <>
      "from dark corners to the bright centre of the test image.",
    "primary_wav" -> "images_brightness_audio.wav",
    "primary_wav_label" -> "Listen \[LongDash] Hilbert curve brightness scan (log scale)",
    "secondary_wavs" -> {},
    "gif" -> "images_brightness.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "A 64\[Times]64 Gaussian brightness image with a Hilbert curve traced " <>
      "across it, sweeping from the dark corners inward toward the bright " <>
      "central peak in a continuous, space-filling path.",
    "cli" -> "wolframscript -file images/main.wl -- --simulation.mode=brightness",
    "github_path" -> "images",
    "listening_guide_note" ->
      "New to image sonification? See images/LISTENING_GUIDE.md for the " <>
      "recommended listening sequence."
  |>,

  "mandelbrot" -> <|
    "title" -> "Mandelbrot \[LongDash] The Mandelbrot and Julia Sets",
    "description" ->
      "From one Hilbert-traversal consumer to another: the same locality-" <>
      "preserving curve images/ uses to sonify photographs, now sonifying " <>
      "escape-iteration count instead of brightness. For a complex number " <>
      "c, iterate z -> z^2 + c starting from z=0; c belongs to the " <>
      "Mandelbrot set if this sequence stays bounded forever. The escape " <>
      "radius (\"radius 2\"), usually cited as received wisdom, is derived " <>
      "here from scratch and verified directly. Julia " <>
      "mode fixes c and sweeps the starting point instead, making concrete " <>
      "a deep fact: c inside the Mandelbrot set gives a connected Julia " <>
      "set, outside gives a disconnected one.",
    "listening_guide" ->
      "Listen for calm, steady stretches (deep inside the set, or far " <>
      "outside it) versus a noticeably chaotic, rapidly-varying stretch " <>
      "\[LongDash] the boundary, where a tiny nudge in position can mean " <>
      "the difference between escaping in 5 steps and never escaping at " <>
      "all. Three orientation clicks mark the 25%/50%/75% points of the " <>
      "traversal. Then try julia mode (what one point of the Mandelbrot " <>
      "set actually means) and zoom mode (the same chaotic richness, " <>
      "sounding equally rich at every magnification \[LongDash] self-" <>
      "similarity, made audible).",
    "primary_wav" -> "mandelbrot_mandelbrot.wav",
    "primary_wav_label" -> "Listen \[LongDash] the classic Mandelbrot set",
    "secondary_wavs" -> {
      <| "file" -> "mandelbrot_julia.wav",
         "label" -> "Listen \[LongDash] the Douady rabbit Julia set" |>,
      <| "file" -> "mandelbrot_zoom.wav",
         "label" -> "Listen \[LongDash] 4 zoom levels, seahorse valley" |>
    },
    "gif" -> "mandelbrot_mandelbrot.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "A black cardioid-and-circle Mandelbrot silhouette on a blue " <>
      "background, with a white Hilbert curve path sweeping across it, " <>
      "growing pixel by pixel in a continuous, space-filling pattern.",
    "cli" -> "wolframscript -file mandelbrot/main.wl",
    "github_path" -> "mandelbrot",
    "listening_guide_note" ->
      "New to this app? See mandelbrot/LISTENING_GUIDE.md for the " <>
      "recommended listening sequence across all three modes."
  |>,

  "relativity" -> <|
    "title" -> "Relativity \[LongDash] Gravitational Waves (LIGO Chirp)",
    "description" ->
      "On 14 September 2015, LIGO detected two black holes \[LongDash] 36 " <>
      "and 29 times the mass of the Sun \[LongDash] spiralling together and " <>
      "merging, 1.3 billion years after the event happened. As the black " <>
      "holes lost energy to gravitational waves, their orbit shrank and " <>
      "the signal's pitch and volume rose, right up until the moment of " <>
      "merger. This app reproduces that signal, the GW150914 event, " <>
      "stretched four times slower so the sub-second chirp becomes clearly " <>
      "audible.",
    "listening_guide" ->
      "Listen for a steadily rising pitch and swelling volume \[LongDash] " <>
      "the classic \"chirp\" \[LongDash] followed by an abrupt cutoff at the " <>
      "instant of merger, and then a brief, fading ringdown as the newly " <>
      "merged black hole settles. This is, note for note, what LIGO's own " <>
      "scientists listened to when they first confirmed the detection.",
    "primary_wav" -> "chirp.wav",
    "primary_wav_label" -> "Listen \[LongDash] GW150914 gravitational wave chirp",
    "secondary_wavs" -> {},
    "gif" -> "chirp.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "A gravitational wave strain waveform for GW150914: oscillations " <>
      "that grow steadily in frequency and amplitude, culminating in an " <>
      "abrupt merger spike followed by a rapidly damped ringdown.",
    "cli" ->
      "wolframscript -file relativity/main.wl -- " <>
      "--simulation.chirp.preset=gw150914 --sonification.chirp.time_stretch=4",
    "github_path" -> "relativity"
  |>,

  "cosmology" -> <|
    "title" -> "Cosmology \[LongDash] CMB Power Spectrum",
    "description" ->
      "The Cosmic Microwave Background is the oldest light in the " <>
      "universe: radiation released 380,000 years after the Big Bang, " <>
      "when the universe first became transparent. Tiny temperature " <>
      "variations in this light, one part in a hundred thousand, encode a " <>
      "precise record of the early universe's structure. This app " <>
      "sonifies the CMB's angular power spectrum \[LongDash] a plot of how " <>
      "much temperature variation exists at each angular scale on the sky " <>
      "\[LongDash] from the largest scales down to the smallest.",
    "listening_guide" ->
      "Listen for a quiet, steady drone at the start (the large-scale " <>
      "plateau), building to a loud swell at the first acoustic peak " <>
      "\[LongDash] the single loudest, highest moment in the file \[LongDash] " <>
      "followed by two smaller swells, then a long, gradually quietening " <>
      "fade as fine structure washes out. The loudness of that first " <>
      "peak, and how much quieter the second one is, is the sound of a " <>
      "flat universe made mostly of ordinary and dark matter.",
    "primary_wav" -> "cmb_spectrum_audio.wav",
    "primary_wav_label" -> "Listen \[LongDash] CMB angular power spectrum",
    "secondary_wavs" -> {},
    (* No animated GIF is produced in spectrum mode — cmb_spectrum.png
       is the static plot; see "gif_static". *)
    "gif" -> "cmb_spectrum.png",
    "gif_static" -> True,
    "gif_alt" ->
      "Static plot of the CMB angular power spectrum from multipole " <>
      "l=2 to l=2000, showing a flat plateau at large scales, a tall " <>
      "first acoustic peak near l\[TildeEqual]220, two smaller peaks at " <>
      "finer scales, and a gradually declining damping tail.",
    "cli" ->
      "wolframscript -file cosmology/main.wl -- --simulation.mode=spectrum " <>
      "--simulation.cosmology.source=simulated",
    "github_path" -> "cosmology"
  |>,

  "trajectory" -> <|
    "title" -> "Trajectory \[LongDash] A Point's Motion, Read from a File",
    "description" ->
      "Every other app on this page plays a model. This one plays a file: " <>
      "a table of time and one to three displacements, as a CSV or an " <>
      "Abaqus XY report \[LongDash] a measured vibration, a node of a " <>
      "finite-element model, an earthquake record. Without a file it plays " <>
      "a built-in test signal, three damped oscillations that resemble an " <>
      "earthquake response: the point rests for eight seconds, is shaken " <>
      "for five, swings furthest just after, and comes to rest over the " <>
      "next twenty. Two " <>
      "modes: one tone per direction (voices), or one tone that is the " <>
      "point (point). The spoken introduction and closing sentence can be " <>
      "given in German on macOS (--simulation.speech.language=de).",
    "listening_guide" ->
      "Three steady tones: direction 1 on the left at 220 Hz, direction 2 " <>
      "in the centre at 330 Hz, direction 3 on the right at 440 Hz. Pitch " <>
      "follows displacement, one octave up or down for the largest " <>
      "displacement in the file. The left tone starts to swing first; the " <>
      "centre tone follows a quarter period later and swings furthest; the " <>
      "right tone half a period later and least. Then all three die away " <>
      "to their steady pitches.",
    "primary_wav" -> "voices_synthetic_audio.wav",
    "primary_wav_label" -> "Listen \[LongDash] three directions as three tones, built-in test signal",
    "secondary_wavs" -> {},
    "gif" -> "voices_synthetic.gif",
    "gif_static" -> False,
    "gif_alt" ->
      "An XY plot of three curves over 33 seconds, one per direction: each " <>
      "is flat, grows to a few large swings around 13 to 15 seconds and " <>
      "decays back to zero, the second curve the largest and the third the " <>
      "smallest. A vertical cursor moves from left to right with the sound.",
    "cli" -> "wolframscript -file trajectory/main.wl",
    "github_path" -> "trajectory"
  |>
|>;

(* ── Helpers ─────────────────────────────────────────────────── *)

EscapeHTML[s_String] := StringReplace[s, {
  "&" -> "&amp;", "<" -> "&lt;", ">" -> "&gt;",
  "\"" -> "&quot;", "'" -> "&#39;"
}];

OutputPath[appName_String, fileName_String] :=
  FileNameJoin[{$demoDir, appName, "output", fileName}];

RelPath[appName_String, fileName_String] :=
  appName <> "/output/" <> fileName;

OpenHtmlCmd[path_String] :=
  Switch[$OperatingSystem,
    "MacOSX",  "open " <> path,
    "Unix",    "xdg-open " <> path,
    "Windows", "start " <> path,
    _,         "open " <> path
  ];

(* Newest asteroids_*.wav/.gif pair in demo/asteroids/output/ — asteroid
   filenames are date-stamped and change on every demo.wl run, while
   older leftover presets (hazardous_only, phrygian_*, etc.) stay stale.
   The file with the most recent modification time is the one this
   demo actually produced. *)
$asteroidsOutDir = OutputPath["asteroids", ""];
$asteroidsPrimary = Module[{wavs, newestWav, base, gifName},
  wavs = If[DirectoryQ[$asteroidsOutDir], FileNames["asteroids_*.wav", $asteroidsOutDir], {}];
  If[Length[wavs] === 0,
    <| "wav" -> Missing["NotFound"], "gif" -> Missing["NotFound"] |>,
    newestWav = First[SortBy[wavs, -AbsoluteTime[FileDate[#]] &]];
    base    = FileBaseName[newestWav];
    gifName = base <> ".gif";
    <|
      "wav" -> FileNameTake[newestWav],
      "gif" -> If[FileExistsQ[FileNameJoin[{$asteroidsOutDir, gifName}]],
                  gifName, Missing["NotFound"]]
    |>
  ]
];

(* CurrentOrLegacyName -- the file name to show for an app: the current
   name when that file is in demo/<app>/output/; otherwise the name the
   same file had in an earlier release ("legacy_names" in appMeta), when
   that one is there; otherwise the current name, which is then reported
   as missing. So a demo/ folder written before a rename still gives a
   complete page. *)
CurrentOrLegacyName[appName_String, fileName_String] :=
  Module[{legacy = Lookup[Lookup[appMeta[appName], "legacy_names", <||>], fileName, None]},
    If[!FileExistsQ[OutputPath[appName, fileName]] && StringQ[legacy] &&
       FileExistsQ[OutputPath[appName, legacy]],
      Print["  ", appName, ": ", fileName, " not found, using the earlier name ", legacy];
      legacy,
      fileName]
  ];
CurrentOrLegacyName[_, other_] := other;   (* Missing[...] for asteroids *)

(* ── HTML fragment builders ───────────────────────────────────── *)

MissingNote[label_String] :=
  "<p class=\"missing\">Output not found \[LongDash] run demo.wl first (" <>
  EscapeHTML[label] <> ")</p>\n";

AudioFigure[appName_String, label_String, fileNameOrMissing_] :=
  Module[{fileName, exists, rel},
    If[MissingQ[fileNameOrMissing],
      Return[{MissingNote[label], False}]];
    fileName = fileNameOrMissing;
    exists   = FileExistsQ[OutputPath[appName, fileName]];
    If[!exists, Return[{MissingNote[fileName], False}]];
    rel = RelPath[appName, fileName];
    {
      "<figure>\n" <>
      "<figcaption>" <> EscapeHTML[label] <> "</figcaption>\n" <>
      "<audio controls style=\"width:100%\">\n" <>
      "<source src=\"" <> rel <> "\" type=\"audio/wav\">\n" <>
      "Your browser does not support the audio element.\n" <>
      "<a href=\"" <> rel <> "\">Download WAV</a>\n" <>
      "</audio>\n" <>
      "</figure>\n",
      True
    }
  ];

GifFigure[appName_String, fileNameOrMissing_, altText_String, isStatic_] :=
  Module[{fileName, exists, rel, caption},
    If[MissingQ[fileNameOrMissing], Return[{MissingNote["animation"], False}]];
    fileName = fileNameOrMissing;
    exists   = FileExistsQ[OutputPath[appName, fileName]];
    If[!exists, Return[{MissingNote[fileName], False}]];
    rel     = RelPath[appName, fileName];
    caption = If[isStatic,
      "Static plot (this mode does not produce an animation)",
      "Animated visualisation of the simulation"
    ];
    {
      "<figure>\n" <>
      "<img src=\"" <> rel <> "\" alt=\"" <> EscapeHTML[altText] <>
      "\" width=\"400\" loading=\"lazy\">\n" <>
      "<figcaption>" <> caption <> "</figcaption>\n" <>
      "</figure>\n",
      True
    }
  ];

BuildAppSection[appName_String, index_Integer] := Module[{
    meta, primaryWav, gifFile, secondaryWavs,
    primaryFig, primaryOk, gifFig, gifOk,
    secondaryHtml, secondaryAnyOk, allOk, missingList
  },
  meta          = appMeta[appName];
  primaryWav    = If[appName === "asteroids", $asteroidsPrimary["wav"], meta["primary_wav"]];
  gifFile       = If[appName === "asteroids", $asteroidsPrimary["gif"], meta["gif"]];
  primaryWav    = CurrentOrLegacyName[appName, primaryWav];
  gifFile       = CurrentOrLegacyName[appName, gifFile];
  secondaryWavs = meta["secondary_wavs"];

  {primaryFig, primaryOk} = AudioFigure[appName, meta["primary_wav_label"], primaryWav];
  {gifFig, gifOk}         = GifFigure[appName, gifFile, meta["gif_alt"], meta["gif_static"]];

  secondaryAnyOk = True;
  secondaryHtml = If[Length[secondaryWavs] === 0, "",
    Module[{items},
      items = Map[
        Function[sw,
          Module[{fig, ok},
            {fig, ok} = AudioFigure[appName, sw["label"], sw["file"]];
            If[!ok, secondaryAnyOk = False];
            fig
          ]
        ],
        secondaryWavs
      ];
      "<details>\n<summary>More audio outputs</summary>\n" <>
      StringJoin[items] <>
      "</details>\n"
    ]
  ];

  allOk = primaryOk && gifOk && secondaryAnyOk;
  missingList = Select[{
    If[!primaryOk, "primary audio", Nothing],
    If[!gifOk, "visual (gif/png)", Nothing],
    If[!secondaryAnyOk, "secondary audio", Nothing]
  }, # =!= Nothing &];

  STEMSection[appName];
  If[allOk,
    Print["  OK \[LongDash] all outputs present"],
    Print["[WARNING] ", appName, ": missing ", StringRiffle[missingList, ", "],
          " \[LongDash] using placeholder(s)"]
  ];

  {
    "<section id=\"" <> appName <> "\" aria-labelledby=\"" <> appName <> "-heading\">\n" <>
    "<h2 id=\"" <> appName <> "-heading\">" <> ToString[index] <> ". " <>
    EscapeHTML[meta["title"]] <> "</h2>\n" <>
    "<div class=\"app-layout\">\n" <>
    "<div class=\"app-visual\">\n" <> gifFig <> "</div>\n" <>
    "<div class=\"app-audio\">\n" <>
    "<h3>Listen</h3>\n" <>
    "<p>" <> EscapeHTML[meta["listening_guide"]] <> "</p>\n" <>
    primaryFig <>
    secondaryHtml <>
    "</div>\n" <>
    "</div>\n" <>
    "<div class=\"app-info\">\n" <>
    "<h3>About this simulation</h3>\n" <>
    "<p>" <> EscapeHTML[meta["description"]] <> "</p>\n" <>
    "<h3>Run it yourself</h3>\n" <>
    "<pre><code>" <> EscapeHTML[meta["cli"]] <> "</code></pre>\n" <>
    If[Lookup[meta, "listening_guide_note", ""] =!= "",
      "<p>" <> EscapeHTML[meta["listening_guide_note"]] <> "</p>\n",
      ""
    ] <>
    "<p><a href=\"https://github.com/MINT-Access/stem/tree/main/" <>
    meta["github_path"] <> "\">View source on GitHub \[RightArrow]</a></p>\n" <>
    "</div>\n" <>
    "</section>\n",
    allOk
  }
];

(* ── CSS (all inline; no external dependencies) ────────────────── *)

$css = "
  :root {
    color-scheme: light;
  }
  * { box-sizing: border-box; }
  body {
    margin: 0;
    font-family: -apple-system, BlinkMacSystemFont, \"Segoe UI\", Roboto,
                 Helvetica, Arial, sans-serif;
    color: #111111;
    background: #ffffff;
    line-height: 1.55;
  }
  .skip-link {
    position: absolute;
    left: -999px;
    top: auto;
    width: 1px;
    height: 1px;
    overflow: hidden;
    background: #ffffff;
  }
  .skip-link:focus {
    position: fixed;
    left: 1rem;
    top: 1rem;
    width: auto;
    height: auto;
    padding: 0.75rem 1.25rem;
    background: #003366;
    color: #ffffff;
    font-weight: bold;
    border-radius: 4px;
    z-index: 100;
  }
  header, main, footer {
    max-width: 960px;
    margin: 0 auto;
    padding: 1.5rem 1.25rem;
  }
  header {
    border-bottom: 3px solid #003366;
  }
  header h1 {
    margin: 0 0 0.25rem 0;
    font-size: 2rem;
    color: #003366;
  }
  header p {
    margin: 0.25rem 0;
  }
  header .links a {
    margin-right: 1.25rem;
  }
  a {
    color: #0353a4;
  }
  a:hover, a:focus {
    color: #012a4a;
  }
  nav[aria-label=\"Simulations\"] {
    background: #f4f7fa;
    border: 1px solid #d0d7de;
    border-radius: 6px;
    padding: 1rem 1.25rem;
    margin: 1.5rem 0;
  }
  nav[aria-label=\"Simulations\"] h2 {
    margin-top: 0;
    font-size: 1.1rem;
  }
  nav[aria-label=\"Simulations\"] ol {
    columns: 2;
    padding-left: 1.25rem;
  }
  nav[aria-label=\"Simulations\"] li {
    margin-bottom: 0.4rem;
    break-inside: avoid;
  }
  section {
    padding: 2rem 0;
    border-bottom: 1px solid #d0d7de;
  }
  section h2 {
    font-size: 1.5rem;
    color: #003366;
  }
  .app-layout {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 1.5rem;
    align-items: start;
    margin: 1rem 0;
  }
  @media (max-width: 700px) {
    .app-layout { grid-template-columns: 1fr; }
    nav[aria-label=\"Simulations\"] ol { columns: 1; }
  }
  figure {
    margin: 0 0 1rem 0;
  }
  figure img {
    max-width: 100%;
    height: auto;
    border: 1px solid #d0d7de;
    border-radius: 4px;
  }
  figcaption {
    font-size: 0.9rem;
    color: #444444;
    margin-top: 0.35rem;
  }
  audio {
    width: 100%;
    margin-bottom: 0.5rem;
  }
  details {
    margin-top: 0.75rem;
  }
  summary {
    cursor: pointer;
    font-weight: bold;
    color: #003366;
  }
  .app-info pre {
    background: #f4f7fa;
    border: 1px solid #d0d7de;
    border-radius: 4px;
    padding: 0.75rem 1rem;
    overflow-x: auto;
  }
  p.missing {
    background: #fff4e5;
    border: 1px solid #cc8b00;
    color: #6b4a00;
    padding: 0.6rem 0.9rem;
    border-radius: 4px;
  }
  footer {
    border-top: 3px solid #003366;
    font-size: 0.9rem;
    color: #444444;
  }
  @media print {
    .skip-link { display: none; }
    nav[aria-label=\"Simulations\"] { display: none; }
    audio { display: none; }
    section { break-inside: avoid; }
  }
";

(* ── Build the page ─────────────────────────────────────────── *)

STEMHeading["STEM Demo HTML Generator"];
Print["  Reading from: ", $demoDir];
Print["  Writing to:   ", $demoHtmlOut];
Print[""];

$navItems = StringJoin[MapIndexed[
  Function[{name, idx},
    "<li><a href=\"#" <> name <> "\">" <> ToString[First[idx]] <> ". " <>
    EscapeHTML[appMeta[name]["title"]] <> "</a></li>\n"
  ],
  $appOrder
]];

$sectionResults = MapIndexed[
  BuildAppSection[#1, First[#2]] &,
  $appOrder
];
$sectionsHtml = StringJoin[$sectionResults[[All, 1]]];
$nComplete    = Count[$sectionResults[[All, 2]], True];
$nIncomplete  = Length[$appOrder] - $nComplete;

$html = "<!doctype html>\n" <>
"<!-- TODO: German version \[LongDash] see mint-access-blogpost-v1.1.0-de.md for translated content -->\n" <>
"<html lang=\"en\">\n" <>
"<head>\n" <>
"<meta charset=\"UTF-8\">\n" <>
"<meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0\">\n" <>
"<title>MINT Access stem \[LongDash] Accessible STEM Simulations</title>\n" <>
"<style>" <> $css <> "</style>\n" <>
"</head>\n" <>
"<body>\n" <>
"<a href=\"#main-content\" class=\"skip-link\">Skip to content</a>\n" <>
"<header>\n" <>
"<h1>MINT Access stem</h1>\n" <>
"<p><strong>Accessible STEM Simulations \[LongDash] " <> $stemVersion <> "</strong></p>\n" <>
"<p>" <> $appCountWords <> " physics, mathematics, and cosmology simulations, each producing " <>
"an animated visualisation and an audio sonification of the underlying " <>
"physics, designed to be fully accessible to blind and low-vision users.</p>\n" <>
"<p class=\"links\">" <>
"<a href=\"https://github.com/MINT-Access/stem\">GitHub repository</a>" <>
"<a href=\"https://www.mintaccess.ch/\">MINT Access</a>" <>
"</p>\n" <>
"</header>\n" <>
"<main id=\"main-content\">\n" <>
"<section id=\"intro\">\n" <>
"<h2>About this demo</h2>\n" <>
"<p>Each simulation below pairs a visual animation with a sonification " <>
"of the same underlying physics or mathematics. Use the " <>
"jump list to go directly to any simulation, or scroll through all " <>
$appCountWordsLower <> " in the recommended listening order. No installation is " <>
"required \[LongDash] everything on this page plays directly in your " <>
"browser.</p>\n" <>
"</section>\n" <>
"<nav aria-label=\"Simulations\">\n" <>
"<h2>Jump to a simulation</h2>\n" <>
"<ol>\n" <> $navItems <> "</ol>\n" <>
"</nav>\n" <>
$sectionsHtml <>
"</main>\n" <>
"<footer>\n" <>
"<p>Generated by MINT Access stem " <> $stemVersion <> " on " <> $genDate <> "</p>\n" <>
"<p class=\"links\">" <>
"<a href=\"https://github.com/MINT-Access/stem\">GitHub</a> \[Bullet] " <>
"<a href=\"https://www.mintaccess.ch/\">mintaccess.ch</a>" <>
"</p>\n" <>
"<p>Physics simulations by MINT Access GmbH. Developed with Claude Code " <>
"(Anthropic). Asteroid data: NASA NeoWs API and JPL Small Body Database. " <>
"CMB data: Planck Legacy Archive.</p>\n" <>
"</footer>\n" <>
"</body>\n" <>
"</html>\n";

Export[$demoHtmlOut, $html, "Text", CharacterEncoding -> "UTF8"];

(* ── Summary ──────────────────────────────────────────────────── *)

Print[""];
STEMHeading["Summary"];
STEMPrintN["Apps with complete outputs", $nComplete, "", 2];
Print["  (demo.wl runs ", Length[$appOrder] + 3, " passes in all for ", Length[$appOrder],
      " apps \[LongDash] dynamical, oscillator and scattering run twice)"];
If[$nIncomplete > 0,
  STEMPrintN["Apps with missing outputs", $nIncomplete, "", 2];
  Print["  (see [WARNING] lines above for which files were missing per app)"]
];
Print["  File:   ", $demoHtmlOut];
Print["  Size:   ", Round[FileByteCount[$demoHtmlOut] / 1024., 0.1], " KB"];
Print[""];
Print["  Open it with:"];
Print["    ", OpenHtmlCmd["demo/demo.html"], "   (macOS)"];
Print["    xdg-open demo/demo.html            (Linux)"];
Print["    start demo/demo.html               (Windows)"];
Print[""];
