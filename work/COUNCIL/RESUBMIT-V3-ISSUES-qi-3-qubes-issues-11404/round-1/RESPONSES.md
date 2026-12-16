# Responses: RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11404, round 1 (prose)

Author: anthropic/claude-opus-5-5. Critic: openai/gpt-6.3-astra (cut pass and reader test). Result: clean, 0 open reader points.
Written 16 Dec 2026 after the pre-judge hold, from the round's cut list and a diff of this round's cut text against the held body.

## Cuts (7 applied by the tool)

1. REPLACE the UpdateVM sentences - accepted.
2. REPLACE "This works because a fresh R4.3 dom0 trusts two keys that no dom0 repository uses:" - accepted.
3. REPLACE "Dom0 has only the keys that its repository files name ..." - accepted.
4. REPLACE "Dom0 has five keys, and it accepts the devel build ..." - accepted.
5. REPLACE "Step 1 shows that the installer's `%post` scripts imported the last three keys:" - accepted.
6. DELETE "Dom0 needs neither key." - accepted; the next sentence says how `qvm-template` and `qubes-repo-devel` get these keys without the dom0 RPM database.
7. REPLACE the QubesOS/qubes-core-admin-linux#254 sentence - accepted.

## Reader

The reader restated the lead and the impact, and noted that the test showed dom0 accepting and offering the upgrade, not installing it or running code. The body already says only that dom0 "accepts the devel build and offers it as an upgrade"; nothing to change.

## Changes after this round, not from the council

- A stray leading space the deletion in point 6 left at the start of the next line was removed (whitespace only).
- The proof permalink moved from tracker commit 77910208 to cf6ee3d1 (the pipeline's models step added the per-step model list to the same proof page). No prose changed.

## Outcome

The held body is this round's cut text with the two mechanical changes above. The new title was in no round; it goes into round 2 with the body.
