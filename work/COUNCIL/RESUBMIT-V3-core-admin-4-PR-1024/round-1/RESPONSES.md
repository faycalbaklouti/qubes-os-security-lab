# Responses, RESUBMIT-V3-core-admin-4-PR-1024 round 1 (plan)

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4). Critic: GPT 6.3 Astra. Diff before and after this round: 2 files changed, 96 insertions(+), 7 deletions(-) (unchanged; tree 250e367e).

## BLOCKING

1. Fold layout. Accepted: bold `Testing and verification` fold (release, before and after, normal use, limits, proof links), then plain folds with the decisive lines of the stock and patched runs and the unit arms. Models per step go on the proof page from the item's `models` field (the pipeline writes that table); the disclosure sentence is last.
2. Map the live run to the commits. Accepted. The 14 Dec run installed v4.3.53 rebuilt with the `qubes/backup.py` change of patch 0001 (the first fix) and then of patches 0001+0002 (both fixes); the published patch files are the rework's commits. The new proof page shows that `git diff` of `qubes/backup.py` for fix commit 1 (9650a7c1) and fix commit 2 (bcc53278) equals the `qubes/backup.py` hunks of patch 0001 and 0002. Unit arms per fix, now on the five-commit layout: main's code with the final tests, 3 failed (031, 032, 040); fix 1 only with the final tests (`ci/1024-arm4`), only 040 fails; the final tree, all pass; both fixes reverted, 3 failed. Commit 3 (031, 032) runs CI on fix 1 and commit 5 (040) on both fixes, so each test passes in the commit that adds it.

## NON-BLOCKING

1. Both fixes in `backup_do()`, the finally block as the only wait, `_cancel_on_error()` reused. Accepted, unchanged.
2. The `send_task.done()` check stays rejected. Accepted; the proof of 14 Dec has the local-target case.
3. Fixture and tests kept. Accepted. Test ratio (style-check `test-ratio`, INFO only): 57 test code lines for 3 non-test code lines, below the 60-line mark; each test needs its own `send_files` stand-in, and no setup is repeated.
4. "waits at most 10 seconds". Accepted: the first commit's message now says "run_backup() cancels a backup that hasn't ended after 10 seconds and fails the test" (39af086f). The cancel path waits for the task to finish; on main's code the three hanging tests end after their limit (arm 1 took 31 s for 3 tests), so the clean-up completes.
5. Five commits. Accepted: tests that pass on main, fix 1, its tests, fix 2, its test. Each fix is reviewable and backportable on its own (both cherry-pick onto release4.3 d092db8b).
6. Subjects and issue lines. Accepted as planned: `Fixes QubesOS/qubes-issues#9739` on fix 1, bare references on fix 2 and the tests commits.
7. `[bug:mid]` and the new title. Accepted.
8. Wording of the problem. Accepted: "A backup to a qube can hang if reading the source fails or the user cancels it."
9. Behaviour wording of the causes. Accepted: "qubesd waits for the target to exit before it closes the target's input", "once the sender has failed, nothing makes room in the full queue".
10. Internal labels. Accepted: the facts name the failure conditions, say "CI and unit tests for each commit", and say that 4.3 is affected.
