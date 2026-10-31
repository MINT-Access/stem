(* ========================================================
   stem-core/tests/harness.wl — exit 1 when a test file stops early

   A test file run with `wolframscript -file` exits 0 when it stops
   before its footer (`If[failed > 0, Exit[1], Exit[0]]`): on a syntax
   error the rest of the file is skipped silently, and an Abort[] or an
   uncaught Throw ends the script the same way. $Epilog is not run at the
   end of a -file script, so no footer or exit hook can catch this.

   Every test file therefore starts with

     Get[FileNameJoin[{DirectoryName[$InputFileName], <path to here>, "harness.wl"}]];
     STEMTestGuard[];

   STEMTestGuard[] reads the whole test file again with Get, inside
   CheckAbort and Catch. A file that reaches its footer exits there with
   its own code (0, or 1 for a failed test); wolframscript's Exit is a
   tagged Throw, which the guard passes on. If Get returns instead — a
   syntax error (Get stops at it and returns), an abort, an uncaught
   Throw, or simply no Exit at the end — one [FAIL] sentence names the
   cause and the run exits with code 1.
   Inside that Get the header's call does nothing ($STEMTestGuardActive).
   ======================================================== *)

STEMTestGuard[] :=
  If[!TrueQ[$STEMTestGuardActive],
    Block[{$STEMTestGuardActive = True},
      Module[{file = $InputFileName, r, why},
        r = CheckAbort[
          Catch[{"returned",
            Catch[
              Check[Get[file]; "the end of the file without an Exit", "a syntax error",
                    {Syntax::sntx, Syntax::tsntxi, Syntax::bktmcp, Syntax::sntxf, Syntax::com}],
              _,
              (* wolframscript's Exit[n] is a tagged Throw[wsExitCode[n]]: pass it on *)
              If[StringContainsQ[ToString[Head[#1]], "wsExitCode"], Throw[#1, #2],
                 "an uncaught Throw[" <> ToString[#1, InputForm] <> ", " <> ToString[#2, InputForm] <> "]"] &]}],
          {"returned", "an abort"}];
        why = If[MatchQ[r, {"returned", _String}], r[[2]], "an uncaught Throw[" <> ToString[r, InputForm] <> "]"];
        Print["[FAIL] ", FileNameTake[file], " stopped before its Results line (", why,
              "), so the run exits with code 1."];
        Exit[1]]]];
