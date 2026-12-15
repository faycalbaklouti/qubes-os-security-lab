# Facts for the prose step: QubesOS/qubes-core-admin#1024

Written by the code author (Claude Fable 5.2) on 14 Dec 2026 for tree 250e367e. The shape round on
that tree said "ship" on 15 Dec (round 5; round 4 ended without an answer). Sources: the final diff, the lab logs of 14 Dec, the probe in `evidence/` and the
unit logs named below. The body now on the PR is not a source; the last section lists what it gets
wrong for the new commits.

## State of the PR

- Open, base `main` d6f47cb4, head 255e6b4f (one commit, 201 insertions and 4 deletions). No review,
  no inline comment, no comment by a person (one Codecov comment). Read 14 Dec 20:02 UTC and again
  15 Dec 09:58 UTC, unchanged.
- The issue is QubesOS/qubes-issues#9739, reported by rustybird and assigned to our account.
- The revision replaces that commit with two commits, tree 250e367e, 96 insertions and 7
  deletions: 8 and 5 in `qubes/backup.py`, 88 and 2 in `qubes/tests/backup.py`.
  1. `backup: close the target's stdin before waiting for it` (`Fixes QubesOS/qubes-issues#9739`)
  2. `backup: report write errors when the send queue is full`
- Main today (a9419362) still has both hangs; the branch merges cleanly there and
  `qubes/tests/backup.py` passes on the merge (15 passed). Upstream main fb2b66d8 (15 Dec) changes
  neither file, and the branch merges cleanly there too.

## Fact list (D1.1). V = visible, F = fold, P = proof folder only, X = leave out

1. Symptom (V, first sentence, no code name): a backup to a qube never ends when qubesd can't read
   the source data, or when the user cancels it.
2. Second symptom (V, one sentence): a backup also never ends when a write fails while chunks are
   waiting to be sent, for example when a slow target runs out of space. The out-of-space error is
   never shown; after Ctrl-C the user sees "Backup cancelled".
3. Who and when (V): the first for any backup to a qube whose source fails (the issue's example is
   a running qube in a file pool, "file pool cannot export running volumes") or that is cancelled.
   The second needs a target that is slower than the source, so that ten chunks wait in dom0.
4. Cause of the first (V): on an error, `backup_do()` waits for the target's `qubes.Backup` service
   before it closes the service's stdin, and a healthy target exits only on EOF.
5. Cause of the second (V): once the sender has failed, nothing takes chunks off the full queue, and
   `backup_do()` waits for room to put its error marker.
6. The change (V, one sentence per commit): the first commit waits for the service only in the
   `finally` block, which closes its stdin first. The second queues the error marker in a task
   that `_cancel_on_error()` cancels when the sender fails.
7. Why this design (V as one clause each; a maintainer would ask):
   - A failing target still gets its error reported: the `finally` block already waits for the
     service, which is what Marek's 5e6ba4ff added the early wait for.
   - `_cancel_on_error()` is the helper the function already uses to cancel the producer when the
     sender fails (d4e91209). The marker's put was the one wait on the sender it didn't cover.
8. Verification (V: one or two sentences and one table of at most 3 rows; F: the runs):
   - Qubes OS 4.3.2 lab, 14 Dec: stock `qubes-core-dom0` 4.3.53, the same version rebuilt with the
     `backup.py` change of the first commit, then of both commits (the installed file has the
     sha256 of each build), stock again.

     | Case | stock 4.3.53 | first commit | both commits |
     |---|---|---|---|
     | Source can't be read, backup to a qube | no result after 60 s | the source error after 9 s | after 11 s |
     | Ctrl-C during a backup to a qube | still running 30 s later | ends after 8 s | ends after 3 s |
     | Target qube out of space while chunks wait | still running 60 s after the target ended | the same | the target's error |

     After the stock package was restored, all three cases hung again.
   - With a local target (a slow file system in dom0 that runs out of space while chunks wait): the
     stock package was still running 60 s after the target was full, also when Ctrl-C came first;
     with both commits the backup ends with "Failed to write the backup, out of disk space?" in
     both orders.
   - Normal use, same result with all three packages: a target qube that is out of space before any
     chunk waits, `/dev/full` as a dom0 target, a backup to a qube and to dom0 with
     `qvm-backup-restore --verify-only`.
   - Unit tests: 15 passed on the branch, 200 runs of the class in a row pass. With `backup.py` of
     main, `test_031`, `test_032` and `test_040` fail at their 10-second limit; with the first
     commit's `backup.py`, only `test_040` fails (`logs/1024-final-arms.txt`).
   - black passes; mypy reports no issues; pylint reports only five Sphinx import errors that the
     test container has on main as well (`logs/ci2-new-1024.log`). GitLab CI runs the full lint.
9. Limits (V: at most one):
   - The runs are in a nested lab with 4.3.53 packages; no package built from main was installed.
     The backup dialog of Qube Manager was not used, only `qvm-backup`.
   - Not a limit of the change, but a reader may ask: after a cancel, qubesd still writes the chunks
     that are already queued before the backup ends. The PR doesn't change that (tracker note).
10. References:
   - `Fixes QubesOS/qubes-issues#9739` (on the first commit; in the PR text too).
   - release4.3 has both hangs. The `qubes/backup.py` changes apply to v4.3.53; the test changes
     don't, because `TC_20_BackupTarget` isn't on that branch.
   - Proof folder for this revision: `proof-for-publish/QubesOS__qubes-core-admin__1024` in the
     lane dir (to be published by the judge; README.md there). Earlier folder, first version:
     https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5995b7c814fa1ad54cb90500aa86251ad713d51d/proofs/QubesOS__qubes-core-admin__backup-target-vm-hang/README.md

## Title

The PR has two commits, so the title is not a commit subject. The title on the PR is
`backup: don't hang on errors when writing to a qube [bug:mid]`. It still fits the first commit.
The second commit also covers a local target, so `backup: don't hang on errors [bug:mid]` would
cover both; the prose step decides. The kind stays `bug`: a backup that doesn't end, in dom0's own
tool (no boundary crossed). This lane did not re-judge the priority.

## Trailer facts

- `Fixes QubesOS/qubes-issues#9739`.
- Model line, from the records (attribution.json of RESUBMIT-ATTRIB, this lane's transcripts, the
  council summaries):
  finding by a person (the issue's reporter);
  verification by Claude Opus 5.5 (12 Dec live run of the first version) and Claude Fable 5.2 (this
  lane's lab runs, probe and unit arms on 14 Dec);
  patch by Claude Fable 5.2 (14 Dec; it replaces the 12 Dec patch by Claude Opus 5.5);
  review by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 (14 Dec, council round 1; GPT 6.3
  Astra timed out), GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 (14 Dec, rounds 2 and 3), and
  GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 (15 Dec, shape round 5; round 4 got no answer);
  text by the model of the prose step.
- `Written with AI assistance.` last.

## Folds for the new body (one per run, role names, from the proof folder)

1. Before, stock 4.3.53: `backup-stock-before.log`.
2. First commit: `backup-first-commit.log`.
3. Both commits: `backup-both-commits.log`.
4. Stock restored: `backup-stock-after.log`.
5. Local target: `local-target-fill-stock.log`, `local-target-fill-both-commits.log`,
   `local-target-cancel-stock.log`, `local-target-cancel-both-commits.log`.
6. Unit tests and lint: `unit-arms.txt`, `lint.txt`.

## What the body on the PR gets wrong for the new commits

- It describes one commit; there are two, one per problem.
- "The put now also stops when the sending task is done": the second commit has another form now
  (fact 6).
- It names `test_020`, `test_021` and `TC_20_BackupTarget.test_030` and "five new hang tests". The
  tests are `test_030` to `test_032` and `test_040` in `TC_20_BackupTarget` now, four in all.
- "The out-of-space runs failed before the queue filled up, so they didn't hang on stock either":
  the 14 Dec runs fill the queue, and the stock package hangs (fact 8).
- Its table is from the 12 Dec bare-metal runs of the old commit, and it has a `### Tested`
  heading.
- It offers a `release4.3` patch in the old proof folder. That patch has the old form of the
  change.
- It has no `Models used:` line.

Edited on 15 Dec by Claude Opus 5.5 (the lane's writer while Fable 5.2 is unavailable): the header now names the shape round that said "ship" (round 5), and three facts were brought up to date (the PR read again, upstream main fb2b66d8, the reviewers of each round). Nothing else changed.
