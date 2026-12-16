# QubesOS/qubes-core-admin#1024: decision

Decision: **reuse the earlier rework (two fixes), lay it out as five commits with the tests apart, new title** (kind `pr-revision`). Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4) on 16 Dec 2026.

## The PR today

"backup: don't hang on errors when writing to a qube [bug:mid]", head 255e6b4f, one commit (+201 -4) by Claude Opus 5.5 (attribution.json): both problems in one commit, a 191-line test class that repeated `TC_20_BackupTarget.setUp` with sleeps, and a `Co-authored-by` trailer. No comment by a person. It fixes QubesOS/qubes-issues#9739 (reported by rustybird).

## The code

The held rework of lane RESUBMIT-CODE-core-admin-w2c (b6ddaf19, f1a5c42a, tree 250e367e, +96 -7), written by Claude Fable 5.2 (that lane's transcripts). Owner: the except/finally pair of `Backup.backup_do()`. Fix 1 removes the early wait for the target (the finally block already waits, after closing its input); fix 2 queues the error marker in a task that the existing `_cancel_on_error()` cancels when the sender fails. This is what I would write.

| Commit | What |
|---|---|
| 39af086f `tests: fail a backup test that doesn't end` | 10 s limit in `run_backup()`, `set_target_vm()`, `test_030` (passes on main) |
| 9650a7c1 `backup: close the target's stdin before waiting for it` | fix 1, `Fixes QubesOS/qubes-issues#9739` |
| 9133321b `tests: check that a failed or cancelled backup ends` | `test_031`, `test_032` (need fix 1) |
| bcc53278 `backup: report write errors when the send queue is full` | fix 2 |
| 5aa6725d `tests: write errors end a backup with a full queue` | `test_040` (needs fix 2) |

Five commits rather than four on the plan critic's advice: each fix stands with its tests and can be backported alone. Tree 250e367ed3c8a4e22a6cd2415d6bbb89cc84184e. `git diff --shortstat`: PR head 2 files changed, 201 insertions(+), 4 deletions(-); this branch 2 files changed, 96 insertions(+), 7 deletions(-).

## Proof

The 14 Dec live run (tracker b0a401bc) installed 4.3.53 with patch 0001 and with 0001+0002; the `qubes/backup.py` hunks of fix commits 9650a7c1 and bcc53278 have the same changed lines as those patches (sha256 of the +/- lines equal). No new live run. New page with CI per commit and unit arms per fix.

## Kind, title, reply

`[bug:mid]` kept. New title `backup: don't hang on failure or cancellation [bug:mid]` (planned as "don't hang when a backup fails or is cancelled"; the cut-only prose round shortened it). No reply: nobody asked.
