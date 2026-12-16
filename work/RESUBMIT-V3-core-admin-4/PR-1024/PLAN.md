# Plan: QubesOS/qubes-core-admin#1024 to the 15 Dec standard

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4), 16 Dec 2026.

## Problem

A backup to a qube never ends when qubesd can't read the source data ("file pool cannot export running volumes")
or when the user cancels it (QubesOS/qubes-issues#9739, reported by rustybird). A backup also never ends when a
write fails while the send queue is full, for example when the target runs out of space.

## State

PR head 255e6b4f (one commit, +201 -4, by Claude Opus 5.5): both problems in one commit, a 191-line test class
that repeats `TC_20_BackupTarget.setUp` and relies on sleeps, a `Co-authored-by` trailer. No comment by a person.
Held rework (lane RESUBMIT-CODE-core-admin-w2c, two commits b6ddaf19 and f1a5c42a, tree 250e367e, +96 -7) was
written by Claude Fable 5.2 (checked in that lane's transcripts): one commit per problem, tests in the existing
`TC_20_BackupTarget`, run_backup() fails a test whose backup doesn't end in 10 s. Its live run of 14 Dec (stock,
first commit, both, stock) is published at tracker b0a401bc. Main has not touched the two files since the base
d6f47cb4; the branch merges into main fb2b66d8 cleanly.

## Options for the code

1. Keep the PR head. Rejected: two problems in one commit, duplicated test setup with sleeps.
2. Reuse the held rework, owner `Backup.backup_do()`'s except/finally pair. Fix 1 deletes the early wait for the
   target (the finally block already waits after closing stdin; `await vmproc_task` 2 places on base, 1 on head).
   Fix 2 queues QUEUE_ERROR in a task handed to the existing `_cancel_on_error()`. Chosen.
3. Fix 2 as a two-line `if not send_task.done()` check. Rejected in the earlier rounds with a live reproduction:
   it leaves the order "cancel or source error first, then the write fails" hanging with a local target.

## Commits (tree unchanged, 250e367e)

The 15 Dec rule: tests that pass on the base may come first, then the fixes, then the tests that need them.

1. `tests: fail a backup test that doesn't end`: run_backup() limit of 10 s, `set_target_vm()`, and
   `test_030_target_vm_error` (a failing target qube is reported; passes on main and guards what fix 1 must keep).
2. `backup: close the target's stdin before waiting for it`: the rework's message without its test paragraph.
   `Fixes QubesOS/qubes-issues#9739`.
3. `backup: report write errors when the send queue is full`: the rework's message.
4. `tests: check that a failed or cancelled backup ends`: test_031 (source error), test_032 (cancel), test_040
   (full queue with /dev/full); they need commits 2 and 3.

Alternative layout: fix 1, its tests, fix 2, its tests (five commits with commit 1). I prefer four: the guide
says 73% of merged PRs are one commit and p90 is 3, so fewer commits read faster.

## Kind and title

`bug:mid` stays (a user-reported hang of dom0's own backup tool; no security grounds). The title "backup: don't
hang on errors when writing to a qube" misdescribes fix 1 (the hang comes from a source error or a cancel, not a
write) and leaves out the local-target case of fix 2. New title:
`backup: don't hang when a backup fails or is cancelled [bug:mid]`.

## Text

Visible: the two hangs, their causes (the except block waits for the target before its stdin is closed; a full
queue blocks `put(QUEUE_ERROR)` after the sender failed), the changes in behaviour terms. Testing fold: the 14 Dec
live run table (S1-S3 stock vs commits, L1 local target), normal-use checks, this lane's per-commit CI and unit
arms. Trailer: `Fixes QubesOS/qubes-issues#9739`, disclosure.
