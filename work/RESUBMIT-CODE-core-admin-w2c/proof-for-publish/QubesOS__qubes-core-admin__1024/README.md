# Backup hangs on errors: run of the revised change for QubesOS/qubes-core-admin#1024

A backup to a qube doesn't end when qubesd can't read the source data or when the user cancels it
(QubesOS/qubes-issues#9739). A backup also doesn't end when a write fails while chunks are waiting
in dom0, for example when a slow target runs out of space. The revision has one commit for each of
the two. This folder has the run of both on Qubes OS 4.3.2 from 14 Dec 2026: the stock package, a
package with the first commit, a package with both, and the stock package again.

The runs of the first version are in
[`QubesOS__qubes-core-admin__backup-target-vm-hang`](../QubesOS__qubes-core-admin__backup-target-vm-hang/README.md).

## What was installed

| Run | Package | `qubes/backup.py` (sha256, first 8) |
|---|---|---|
| stock, before and after | `qubes-core-dom0-4.3.53-1.fc41` from the `current` repository | `f2c38795` |
| first commit | the same version rebuilt from tag `v4.3.53` plus the `backup.py` change of patch 0001 (release `1.pr1024c1`) | `29a4ede1` |
| both commits | the same plus the `backup.py` change of patch 0002 (release `1.pr1024h`) | `ce266056` |

Each rebuilt package differs from an unmodified rebuild of the tag in `qubes/backup.py` only. The
two patch files are the commits for `main`, with tree `250e367e`. Their changes to that file are the
ones in the rebuilt packages.

## Environment

Qubes OS 4.3.2 runs in a virtual machine here (nested, on KVM), with Xen 4.19.6 and dom0 kernel
6.18.64-1.qubes.fc41. KSM is off in dom0 and on in the outer host, and the times below only tell a
backup that ends from one that doesn't.

The run uses four throwaway PVH qubes made from the `debian-13-xfce` template. `backup-target`
receives the backups. `filepool-qube` lives in a file pool and is running. `small-qube` holds 25 MB
of data, and `big-qube` holds 2.2 GB. The logs use these role names in place of the lab's own qube
names, and `/root/test` for the working directory. Where `qvm-backup` lists the qubes it doesn't
back up, the lab's other qubes are left out.

## Result with a target qube

| Case | stock 4.3.53 | first commit | both commits | stock again |
|---|---|---|---|---|
| S1: the source can't be read (`filepool-qube` is running) | no result after 60 s | "file pool cannot export running volumes" after 9 s | the same after 11 s | no result after 60 s |
| S2: Ctrl-C during a backup of `big-qube` | still running 30 s later | ends after 8 s | ends after 3 s | still running 30 s later |
| S3: the target runs out of space while chunks wait in dom0 (2.2 GB to a slow 300 MB file system) | still running 60 s after the target's service ended | still running 60 s after it ended | ends with the target's "No space left on device" error | still running 60 s after it ended |
| S4: Ctrl-C while chunks wait, then the target runs out of space | not run | ends with the target's error | ends with the target's error | not run |

Where a run gave no result, the script then sent Ctrl-C to `qvm-backup`, and that ended it.

S4 also ends with the first commit alone. When the target's service is gone, the `tar` that writes
the chunk dies of SIGPIPE. qubesd's sender takes that for a success and goes on to the next chunk,
which makes room in the queue. A full local target makes `tar` exit with 2 instead, and the sender
stops. `sender-return-codes.txt` has both return codes.

## Result with a local target

The target is a 300 MB file system in dom0, mounted `sync` so that qubesd writes it slowly. Once
twelve chunks are in dom0, the script takes all but 3 MiB of the free space with a second file. The
backup then runs out of space in the chunk it is writing.

| Case | stock 4.3.53 | both commits |
|---|---|---|
| L1: the target runs out of space while chunks wait | still running 60 s after the target was full. Ctrl-C then gives "Backup cancelled". | ends with "Failed to write the backup, out of disk space?" |
| L2: Ctrl-C while chunks wait, then the target runs out of space | still running 60 s after the target was full. A second Ctrl-C gives "Backup cancelled". | ends with the same write error, 36 s after the Ctrl-C |

The stock run of L2 was before the package with both commits was installed, and the stock run of L1
after the stock package was restored. The first commit was not run with a local target. It only
changes how qubesd waits for a target qube.

## Normal use, checked with each of the three packages

Each of these gives the same result with the stock package, the first commit and both commits
(section K of the logs):

1. The target qube runs out of space before any chunk waits (25 MB to a 2 MB tmpfs). The backup
   reports the target's error.
2. The dom0 target is `/dev/full`. The backup reports "Failed to write the backup, out of disk
   space?".
3. A backup to a qube, then `qvm-backup-restore --verify-only` of it.
4. A backup to a dom0 directory, then `qvm-backup-restore --verify-only` of it.

## Unit tests

On the branch, the 15 tests of `qubes/tests/backup.py` pass, and 200 runs of the class in a row
pass. With `backup.py` of `main`, three of the new tests fail after their 10-second limit. With the
first commit's `backup.py`, only the full-queue test fails. That test also fails with a simpler form
of the second commit, which only checks whether the sender has already ended. In the last arm the
link that cancels the sender when the target fails is removed. The backup then hangs, and the
target-error test fails. The results are in `unit-arms.txt`.

`lint.txt` has black, pylint and mypy on the branch. pylint reports only the Sphinx imports that the
test container lacks, as it does on `main`.

## Not covered

- Real hardware in this run.
- The backup dialog of Qube Manager: only `qvm-backup` was used.
- A package built from `main`: the runs used 4.3.53 packages with the same changes to `backup.py`.

## Files

| File | What it is |
|---|---|
| `backup-stock-before.log` | cases S1 to S3 and normal use with the stock package |
| `backup-first-commit.log`, `cancel-then-target-full-first-commit.log` | the same with the first commit, and case S4 |
| `backup-both-commits.log`, `cancel-then-target-full-both-commits.log` | the same with both commits, and case S4 |
| `backup-stock-after.log` | cases S1 to S3 again, after the stock package was restored |
| `local-target-fill-stock.log`, `local-target-fill-both-commits.log` | case L1 |
| `local-target-cancel-stock.log`, `local-target-cancel-both-commits.log` | case L2 |
| `package-swap-first-commit.log` | installing the first-commit package and restoring the stock one. That session also installed an earlier form of the second commit (release `1.pr1024c2`), whose run is not in this folder. |
| `package-swap-both-commits.log`, `package-swap-local-target.log` | installing the test packages for the other runs and restoring the stock one |
| `sender-return-codes.txt` | the return code of the sender's `tar` for a pipe without a reader and for `/dev/full` |
| `scripts/` | what ran |
| `0001-...patch`, `0002-...patch` | the two commits |
| `unit-arms.txt`, `lint.txt` | unit test and lint results |

Models used: finding by a person (the report in QubesOS/qubes-issues#9739), verification by Claude Opus 5.5 and Claude Fable 5.2, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2.

Written with AI assistance.
