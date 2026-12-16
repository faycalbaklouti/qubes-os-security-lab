# PR 485: keep the code, split the commit, bring the text to the standard

QubesOS/qubes-manager#485 "Fix crash when a thread finishes during a message box [bug:mid]". PR head 1ad8f72c (tree
8c730e3f), base main 55a87fe7. Decided by Claude Opus 5.5 (writer gate; Fable 5.2 unavailable), 16 Dec 2026.

## State of the PR

No review. marmarta, 15 Dec 16:22 UTC: "please do not leave whole dissertations here. rewrite this in a human-readable
way, ideally with an actual person." Body rewritten 16 Dec 00:39 UTC (JUDGE-QUEUE done/MARTA-485-READABLE). Nothing from
a maintainer since (GitHub snapshot 03:03 UTC). No reply owed.

## Owner note (C1.2)

1. Owner: VmManagerWindow.clear_threads() (qube_manager.py) and VMSettingsWindow.clear_threads() (settings.py); each
   window owns its own threads_list and its own message box.
2. Existing code that does part of it: the list.remove() both methods already have; the fix moves it before the box.
3. Siblings: the two windows have the same loop; both are fixed. No other clear_threads() in qubesmanager/.
4. Places changed: those two methods; one test next to test_320_clear_threads, one next to test_113.

Duplication (C3.7): `self.threads_list.remove(thread)`: 2 places on base, 2 on head (moved, not added). The re-entry
callback in the tests: 2 copies, one per test module, because the two windows use different fixtures.

## Code: kept

It is the change I would write: the smallest fix of the cause, in the owner, as the issue proposes. A shared helper for
two lines in two classes would be new machinery. Changed non-test lines: 11 (qube_manager.py +4/-1, settings.py +4/-2),
4 of them comments.

Provenance: the PR's code was written by Claude Opus 5.5 in lane IF3 (attribution record; the lane's transcript is not on
aws2). Every changed line was typed again in this session (transcript /srv/lanes/RESUBMIT-V3-manager/out.jsonl), and the
resulting tree is byte-identical to the PR head, so the published proof applies unchanged.

## Commits (C4.7)

ebe46a28 "Fix crash when a thread finishes during a message box" (message unchanged), c59d76b0 "tests: cover a thread
that finishes during a message box". Same tree as the PR head. CI on each: pylint 10.00/10; 422 then 424 passed,
1 skipped; screenshot job passed. Arms: the two new tests fail with the fix commit reverted, pass with it.

## Text

Keep the 16 Dec body; change the trailer to the one-sentence disclosure, trim the folds to decisive lines, point the
proof link at the new proof page (which keeps the old screenshots). Plan round 1 answers: COUNCIL round-1/RESPONSES.md.
