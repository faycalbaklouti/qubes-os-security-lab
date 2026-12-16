# PLAN: QubesOS/qubes-manager#485 (keep the code, split the commit, bring the text to the 15 Dec standard)

Problem. Qube Manager shows the same error twice and aborts when several qubes fail to start at once
(QubesOS/qubes-issues#10996): the error box runs a nested event loop, clear_threads() runs again for another finished
thread, finds the first one still in the list, shows it again, and the second list.remove() raises ValueError.

State. Head 1ad8f72c (tree 8c730e3f), no review. marmarta (15 Dec 16:22): "please do not leave whole dissertations here.
rewrite this in a human-readable way". The description was rewritten on 16 Dec 00:39 (MARTA-485-READABLE); the
orchestrator reports that marmarek found it "much more manageable". Nothing from a maintainer since.

## Code: keep

The change is the issue's own proposal: remove the thread from threads_list before showing its message, in both places
that own that loop (VmManagerWindow.clear_threads() and VMSettingsWindow.clear_threads()). A shared helper for two lines
in two classes would be new machinery (C3.2). The code is retyped in this session (the IF3 transcript is not on aws2);
the tree is byte-identical to the PR head, so the published proof still applies.

## Commits

Today one commit with fix and tests. New: 1. "Fix crash when a thread finishes during a message box" (the fix, message
unchanged); 2. "tests: cover a thread that finishes during a message box" (the two tests fail on main). Same tree.

## Text: options

A. (chosen) Keep the 16 Dec body, which the maintainers found readable, and change only what the 15 Dec standard
   requires: the trailer becomes the one-sentence disclosure, and the trace folds quote only decisive lines.
B. A new body from prose_writer.py. Rejected: a third rewrite of a body maintainers just accepted is noise.

No reply: marmarta's request was answered by the 16 Dec edit, and nobody asked for the commit split.

## Proof

Unchanged tree: the published proof (cc1506df) stays; CI jobs on both new commits; three arms (the tests fail on main,
pass with the fix, fail with the fix commit reverted).

## Decision

Option A: code kept (tree 8c730e3f), commits split, the 16 Dec body kept with the trailer, folds and proof link brought to the standard. Shape round 2: ship.
