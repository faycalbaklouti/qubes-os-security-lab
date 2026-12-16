# PLAN: QubesOS/qubes-manager#486 (keep the code, split the commit, new text)

Problem. The Clone qube dialog won't let you edit the suggested name when the source qube's name has a dot
(QubesOS/qubes-issues#10433), and the Qube Manager search box drops a typed dot. Qube names may contain dots, but both
validators allow only letters, digits, "_" and "-".

State. Head 5dde992e (tree 41c8d2aa), no review, no comment by a person (only Codecov).

## Code: keep

Two one-character changes, "." added to both validators. The search box stays in, by maintainer precedent: marmarta's
3f0af4498c17 ("Fixed VM name validation in GUI tools (Create VM, Settings, Manager)") fixed every name validator, the
search box included, when "_" was missing. Qube Settings' name field is always disabled and renames go through a dialog
without a validator, so it is left alone. Retyped in this session (the IF3 transcript is not on aws2); the tree is
byte-identical to the PR head, so the published proof (364fee3d) applies.

## Commits

1. "Accept dots in the clone name and search fields" (fix, message unchanged); 2. "tests: cover dots in the clone name
and search fields" (both tests fail on main). Same tree.

## Text: options

A. (chosen) New body from prose_writer.py from FACTS.md: what breaks, why only some edits fail (QLineEdit undoes an edit
   only when the text was valid before, which explains why the issue looked intermittent), the change. Testing fold with
   3-5 sentences, decisive lines only.
B. Keep today's body (9,775 characters, full traces, a table and two screenshots in visible text). Rejected: it breaks
   the 15 Dec standard and marmarta's request on #485 and #488 ("do not leave whole dissertations here").

No reply: nobody asked for a change.

## Proof

Unchanged tree, published proof stays. CI jobs on both new commits; three arms.

## Decision

Option A: code kept (tree 41c8d2aa), commits split, new body from prose_writer.py. Shape round 2: ship.
