# Responses, round 1 (plan), QubesOS/qubes-core-admin#1024

Author: anthropic/claude-fable-5-2. Critics with a valid answer: ai-gateway/gemini/gemini-4-neon (N),
anthropic/claude-opus-5-5 (O), ai-gateway/gemini/gemini-4-carbon (C). openai/gpt-6.3-astra timed out
after 2400 s; it is recorded as not done.

Choice after the round: O's option C in its small form, because the second hang was reproduced
live on the stock package. Three commits on d6f47cb4:
1. `tests: cover a backup target qube that fails` (a test that passes on main),
2. `backup: close the target's stdin before waiting for it` (the reported hang, two failing tests),
3. `backup: don't wait for a queue slot when the sender is gone` (the full-queue hang, one failing
   test).
Total `2 files changed, 79 insertions(+), 6 deletions(-)`, against 201 and 4 on the current head.

## Blocking

O1. The reason for dropping the queue fix was wrong: accepted; this changed the plan. I ran the
case O describes on the stock `qubes-core-dom0-4.3.53-1` (Qubes OS 4.3.2, nested lab): a 2.2 GB
qube backed up with `--no-compress` to a 500 MB file system mounted `sync` in the target qube, with
the real `qubes.Backup` service. 10 to 12 chunks were waiting in dom0 when `dd` in the target
failed with `No space left on device` after 203 s. The target service was gone at 15:25:59;
`qvm-backup` printed nothing more and was still running when the run's limit ended 34 s later.
Ctrl-C then printed `Backup error: Writing backup to VM ... failed: dd: error writing ...: No space
left on device` (log `backup-stock0-first-script.log`). The same failure with a 25 MB qube, where
no chunk waits, is reported at once on stock (scenario K1). So the second hang is one a user with a
slow target hits, and the fix stays in this PR as its own commit. It uses O's two-line form
(`if not send_task.done():`), not the `asyncio.wait` hunk of the current head. The lab run for the
patched packages shows whether commit 2 alone still hangs there and commit 3 ends it; the result
goes into FACTS.md before the item is queued.

N1, C1. Tests for cancel and for the target's error taking precedence: accepted.
`test_030_target_vm_error` (a target that prints an error and exits 1; the reported error is the
target's) passes on main, so it is in the first commit, as ben-grande asked on #1006 and C4.3 says.
`test_031_target_vm_source_error` and `test_032_target_vm_cancel` fail on main with `TimeoutError`
and are in the fix commit. The cancel test waits on an `asyncio.Event`, not on a sleep.
`run_backup()` now limits each test backup to 10 s, so a hang fails the test.

N2, C3. History, trailer, base, review state: accepted. The three commits replace the single commit
with one force-push; no `Co-authored-by` line; parent d6f47cb4 kept (the branch applies on main
54618967); the PR has no review and no comment by a person (one codecov comment), so no wait applies.

N3, C3. Text plan: accepted. Commit messages are in `PR-1024/commit-{1,2,3}.msg`; the commit that
fixes the reported hang ends with `Fixes QubesOS/qubes-issues#9739`, the third names the issue
without `Fixes`. The body, the title and the reply are the Opus step's, from FACTS.md.

N4, C2. Verification: accepted. Packages are built from v4.3.53 plus the `qubes/backup.py` hunks
with neutral release tags (`pr1024a` for commit 2 alone, `pr1024` for both). The run: stock, commit
2 alone, both commits, stock again, each with S1 (the issue's reproducer), S2 (Ctrl-C), S3 (target
out of space with chunks waiting), and K1 to K4 (target out of space with no chunk waiting,
`/dev/full` in dom0, normal backup to a qube and to dom0 with `--verify-only`). Unit arms and CI
commands are recorded per commit. Public excerpts use role names.

N5, C5. Which issues the change fixes: accepted. Checked: #7411 is a running qube in a file pool
(the first hang); #7567 was opened for a source read error (the first hang), and adrelanos' comment
there describes target write errors (the second hang, or a target that never exits); #6537 is a
cancel (the first hang), where a target that stops reading still blocks. Only #9739 is named.

C4. Wording of the old message and comment: accepted. The new subject is a positive imperative,
`backup_do()` is named, the tense is the present, "forever" is gone, and the code comment no longer
splits its sentence with a parenthetical.

## Non-blocking

N6. Diff numbers: accepted. The current head has 10 insertions and 4 deletions in `backup.py`.

N7. Queue one chunk before the source error; fixture details: partly accepted. The tests are in
`TC_20_BackupTarget`, named `test_03x`, bounded by `asyncio.wait_for`, and the class docstring is
widened. The source-error test doesn't queue a chunk: the commit message makes no claim about
chunks already queued.

N8. Defects of the old prototype for the tracker note: the queue fix stays in the PR in another
form, so there is no such note. What remains unfixed (a source error first, then the target dies
while the put waits) is in `PR-1024/TRACKER-NOTE.md`.

N9. PLAN prose: the plan's choice section is rewritten.

N10. More citations: accepted (#810, #905, the qubes-devel mail).

O2. Comment that says why `vmproc_task` isn't awaited there: accepted, in the comment.

O3. Test placement and names: accepted.

O4. Commit message: accepted (`backup:` prefix, no trailer, `Fixes` last). The history detail
(bde8d45c added the wait in the `finally` block before 5e6ba4ff added the early one) is in FACTS.md,
not in the message.

O5. release4.3: accepted for FACTS.md. The `backup.py` hunks apply to release4.3 d092db8b; the test
hunks don't, because `TC_20_BackupTarget` isn't there.

O6. Must-keep-working wording, GUI: accepted for FACTS.md. Only `qvm-backup` was used; #6537 is
"related", not fixed.

O7. Small form of the second commit: accepted, see O1.

C6. Scope of the claims: accepted, see N5. C7. Rebase: rejected, the branch applies on main and
Marek merges with merge commits. C8. Docstring and release4.3 note: accepted.

N's and C's choice of A rested on the second hang not having been reproduced live; it now is.
