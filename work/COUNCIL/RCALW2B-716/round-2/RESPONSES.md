# RCALW2B-716 round 2 (shape, tree 236b1bcf232bdbbb849a5679cb37c14f76980d71): answers

Author of the answers: Claude Fable 5.2, 14 Dec 2026. Result of the round: clean, no blocking point (GPT 6.3 Astra:
ship; Gemini 4 Neon: ship; Claude Fable 5.2: ship). The code was written by Claude Opus 5.5; GPT 6.3 Astra and
Gemini 4 Neon are the two critics from other model families. The tree is unchanged after this round.

`git diff --shortstat` against main before and after the round: 1 file changed, 18 insertions(+), 3 deletions(-).

## GPT 6.3 Astra (ship)

- NON-BLOCKING, the diff is the smallest fix: agreed.
- NON-BLOCKING, lines 69 and 71 repeat the availability checks of lines 102 and 104, keep both: agreed, no change
  (C3.7 count and reason are in the round-1 answers).
- NON-BLOCKING, no shell helper or fixture to reuse: agreed.
- NON-BLOCKING, `error_dialog()` has one caller like the merged progress helpers; keep `|| :`: agreed, no change.
- NON-BLOCKING, the failure path now waits for the dialog, and the capture relies on machine mode printing no
  warnings: no change. Both are in FACTS.md as limits.

## Gemini 4 Neon (ship)

- NON-BLOCKING, `error_dialog()` could be inlined if a maintainer prefers: kept, as answered in round 1.
- NON-BLOCKING, `kdialog --error` where `gui-fatal.c` and `vm-file-editor.c` use `--sorry`: no change, recorded in
  FACTS.md for the case that a maintainer prefers `--sorry`.
- Answer 5, the empty dialog when the checker dies without a message, and the `type kdialog` line on stderr when the
  `.kde` name runs without kdialog: recorded in FACTS.md.

## Claude Fable 5.2 (ship)

- NON-BLOCKING, `2>&1` makes `size` depend on a checker that is silent on stderr when it succeeds, and `size` feeds
  arithmetic: **checked, then kept for this tree.**
  - I ran the script from main and from the commit in a container with stub tools around them
    (stub-stray-stderr.txt in the lane folder). With one line on the checker's stderr during a successful check, main
    copies and exits 0, and the commit stops at line 64 with "arithmetic syntax error" and exits 1. Without that
    line both copy.
  - No line of the checker writes there in machine mode: both `warnx()` calls are behind `!machine`
    (qubes-fs-tree-check.c lines 102-112), and every other writer is an `err()` or `errx()` that exits 1. So the case
    needs something outside the checker's code, for example a dynamic loader warning about `LD_PRELOAD`. It was not
    reproduced on an installed package. Triage: (d), reachable only with a stub.
  - Keeping the streams apart costs more than it saves here: a second run of the checker to fetch the message (the
    same check in two places), a temporary file whose cleanup must share the EXIT trap of the move name, or a
    process substitution whose waiting depends on which descriptors stay open. The comment at lines 77-78 states
    what the single capture relies on.
  - The stub result is in FACTS.md as a limit, and the three variants are in TRACKER-NOTES.md for the case that a
    maintainer asks for separate streams.
- NON-BLOCKING, `kdialog --error "$1"` has no counterpart to `--no-markup`: no change. Not tested with a name that
  contains tags; recorded in FACTS.md as untested. The merged `kdialog --sorry` calls pass messages the same way.
- NON-BLOCKING, Caja waits for the new dialog and no Caja run exists: no change. FACTS.md names Caja, Nautilus and
  Dolphin as not driven; the scripts they call were run directly.
- NON-BLOCKING, the tool choice is written twice (lines 69/102 and 71/104): kept, reason as in round 1.
- NON-BLOCKING, `kdialog --error` and `--sorry`: as above.

## Result

Shape review: ship, for tree 236b1bcf232bdbbb849a5679cb37c14f76980d71 (commit 8ea20ab1). No further round.
