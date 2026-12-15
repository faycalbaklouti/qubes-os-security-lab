# Plan: QubesOS/qubes-core-admin#1030 under the 14 Dec rules

Author of this plan: Claude Fable 5.2. The PR today: 1 commit `323a8efc` on `e4f81ba1`, 3 files, +60 -6
(`pr-1030.diff`), tree `54a5114e`. Claude Opus 5.5 wrote that commit in lane REPLY-8867 (the lane's SUMMARY.md:
"all steps ran on Opus 5.5 in this session, with no refusals and no fallback model"). This plan decides whether
its code stays.

## Problem

A backup that includes dom0 fails with an empty reply when a file in dom0 home is immutable. The backup tools
then report "insufficient permissions". Every such backup also changes the owner of root-owned files in dom0 home.
Both come from the `sudo chown -R <user>` that `Backup` runs on dom0 home first, also for the summary call
(QubesOS/qubes-issues#8867).

Owner of the state: `Backup.get_files_to_backup()` in `qubes/backup.py`, the only code that touches dom0 home
before the tar. qubesd runs that tar as root. `_handle_dom0()` in `qubesadmin/backup/restore.py` sets the owner
of the restored copy.

## Options

K. Keep the tree as it is. It removes the chown (-5), makes `test_613` expect no `check_call`, and adds two
   integration tests with two small helpers (+59): `test_102` (root-owned file) is the test ben-grande asked for,
   `test_103` (immutable file) is the regression test for the report. Replace only the commit message.
R1. Same fix, one test with both files, no helpers, about 27 lines. On the stock package it stops at the failing
    chown and never shows the root-owned assertion fail.
R2. Same fix, the tests tightened: the dom0 user looked up once instead of once per function.
R3. Another fix: keep the chown and tolerate its failure, or `tar --owner`.

## Trade-offs

- K leaves the tested tree unchanged: the end-to-end run of 14 Dec used the same patch on `qubes-core-dom0`
  4.3.53, with the same test methods in the 4.3 version of the test module. R1 and R2 need a new tree and a new
  run for a difference of a few test lines. K and R2 both force-push once.
- R1 loses the separate red result for the root-owned case. R3 keeps changing the user's files or adds an option
  restore doesn't need.
- R2's gain is small: one lookup of the dom0 user per function is how this repository writes it
  (`qubes/tests/integ/audio.py:79, 264, 312, 467, 560`, `qubes/tests/integ/backup.py:579`, `qubes/backup.py:449`,
  `qubes/api/admin.py:2601`).

## What the maintainers would prefer, with evidence

- Removing the chown: emanruse, "Backup is not supposed to modify the data in any way, even temporarily"
  (https://github.com/QubesOS/qubes-issues/issues/8867#issuecomment-7674254515); rustybird, "Is it even necessary
  to clobber the ownership of the actual files at all?" (#issuecomment-7673053412); ben-grande, "The change is
  old, preceding core3, it might not hold true anymore" (#issuecomment-7672282903).
- The root-owned test: ben-grande in the same comment, "Can you create a test that would fail if the file is root
  owned in dom0 user's home dir, and backup creation or restoration would fail?" The immutable-file test:
  marmarek, "write such test first, to see the failure and only then fix it"
  (https://github.com/QubesOS/qubes-core-admin/pull/859).
- A short commit message that keeps the reason: bodies here have a median of 3 lines, p90 9.

## Choice

After council round 1 (two of three critics chose K): K, with a new commit message.

After council round 2 on the patch: R2, changed. One critic showed that the PR's file helper opens its file with
`"w"` and registers `os.unlink`, so an existing file of that name in dom0 home would be truncated and deleted.
That is a defect in code the PR adds, so the tree changes:

- the fix (five deleted lines) and the changed assertion in `test_613` stay as they are;
- the PR's `make_dom0_home_file()` goes; both tests call the suite's `create_local_file()` with `mode="x"`;
- each test looks the dom0 user up once and passes the `pwd` entry to `backup_restore_dom0_home()`;
- `test_102`'s docstring says what the test proves, `test_103`'s is one line.

One commit on `main` `a9419362`: head `3f507235`, tree `585ed1c4`, +49 -6 (the PR today: +60 -6). The message
has the failure first, then why the chown is no longer needed, `Fixes QubesOS/qubes-issues#8867`, and no
`Co-authored-by`. Not changed and recorded in a tracker note: the restored directory is not removed if restore
itself fails. A changed tree needs its end-to-end run again, in three states.

After council round 3 on the patch (no blocking point): two lines removed from `test_103` (the `os.chown()` on
its file and the repeated check of the restored owner), and the third sentence of the commit message says when
the chown runs. Head `8e49acd8`, tree `131973b2`, +47 -6. The end-to-end run was repeated with a package built
from this commit.

## For the critics

Read-only checkouts on this host: `/srv/lanes/RESUBMIT-CODE-core-admin-w2d/ref-repo` (qubes-core-admin, `main`
`a9419362` checked out; the PR head is branch `pr-1030`, the revision is branch `rev-1030-r4` at `8e49acd8`
(`rev-1030` is the commit of round 3, `3f507235`), `release4.3` is a branch) and `/srv/lanes/RESUBMIT-CODE-core-admin-w2d/ref-client` (qubes-core-admin-client `main`
`9bd168a0`, tag `v4.3.36`). Please don't change them.
