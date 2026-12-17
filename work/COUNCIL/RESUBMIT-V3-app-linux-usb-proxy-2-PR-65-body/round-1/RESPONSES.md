# RESPONSES, prose round 1 for the body (critic GPT 6.3 Astra: 11 cuts, reader clean), author Claude Opus 5.5

The final body is `cut-body-pre-round1.md` with the changes below. Each one is one line, as the round asks.

## Cuts
- All 11 cuts were taken, except for one restored sentence (first item below).

## Restored or changed after the cut
- Restored "A second attach or detach of a port is refused while one runs." in place of the cut's "Concurrent attaches or detaches on the same port are refused." This is a behaviour change, and the cut's wording says both calls are refused. Only the second one is, and the first runs (live case I: `second: rc=1 ... already being attached or detached`).
- Restored a separator line "The commits:", a shortened form of the deleted "The three commits:". Without a line between them, GitHub renders the two bullet lists, the paused cases and the commits, as one list. "three" went with the tests bullet (next section).

## Deleted per reader answer 6 (no required fact in them)
- "This restores fbe494a, reverted by 9d4e53d, with two fixes." The commit bullet "Restore fbe494a with the correct backend in the listed Port ..." says it, and so does the title.
- "This is QubesOS/qubes-issues#11379." The trailer line `Related to QubesOS/qubes-issues#11379` keeps the reference.
- "Add tests for cached attachment listings to TC_30_USBProxy_core3." The PR's commit list shows the test commit, and the Testing fold gives the test results.
- The AI disclosure sentence stays, as the round says.

## Reader gaps
- (2) "It's unclear which of these problems still occur on the current base branch." Not changed. main lists attachments from QubesDB, so the listing problems need the cache. The first commit's message says what a failed call does on main, and the Testing fold names stock 4.3.6 as the reference.
- (4) "Why the cache itself is worth restoring isn't stated." Not changed. ben-grande wrote fbe494a and asked on this PR to continue it, and the readers here are ben and marmarek.
- (5) and (7): failed calls, exactly one detach, and other ports. Covered by the Testing fold (failed-call cases, event counts) and the proof page (case H: one detach event after a detach that disconnects and then fails; case I).

## Title
- 0 cuts. Title unchanged: `q-dev: list attachments from the cache again [bug:mid]`.

style-check `--kind pr-body` on the final body.md: 0 failures, 0 warnings (227 visible words).
