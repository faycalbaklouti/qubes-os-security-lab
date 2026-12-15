# RESPONSES, RESUBMIT-ISSUES-other-1-13 round 1 (plan)

Author: Claude Opus 5.5. Critic with a valid answer so far: GPT 6.3 Astra. Gemini 4 Carbon timed out with no text. Gemini 4 Neon had not answered when round 3 started; its points will be added here and handled in round 4 if they change anything.

## GPT 6.3 Astra
- B1, conditions of the leak: accepted. The body states that the optional broker must be running and the receiving jail focused, and that the user must press and release Ctrl (then plain `v`) or Shift (then plain `Insert`). It gives the 50 ms request window apart from the 20 s copy lifetime, with a link to the code for the latter.
- B2, scope of the test: accepted. The body says "I tested `main` at ff1a077 ... with Xvfb as the host display, two Xephyr nests and xdotool" and "I didn't test jailed apps on a real Xorg desktop". The note that 54b18b3 has the same broker comes from reading the source, in its own sentence.
- B3, "No folds": accepted. One fold holds the observed trace (clip-main.log at tracker 05c121f, first of the 3 runs) with its permalink. The old harness folds are gone.
- B4, model line: accepted. The body ends with the `Models used:` line and `Written with AI assistance.`.
- N1, fixed vs remaining in item 2, item 6: accepted. Folded table, row 2: "`eval` fixed in ff1a077, and d2f7fdf skips a symlinked `/compat`. A rootjail symlink such as `/usr/local` still makes host `chflags` flag host directories". Row 6: "unchanged, hardening only".
- N2, fold the history: accepted. The six-row table is in a fold.
- N3, "#14 has the test results", one-sentence cause, nothing stale: accepted.
- N4, maintainer preference as inference: accepted. PLAN.md calls the format a reviewer recommendation. The maintainer's commits show what he fixed, not how he wants issues written.

## Decision
Option A, amended: grounds paragraph with the exact conditions, the tested revision and the untested scope; one cause paragraph pointing to #14; the observed trace and the six-row history in folds.
