# Plan: QubesOS/qubes-core-admin-client#543, what ships (version 3)

Author of this plan and of the commit: Claude Opus 5.5 (the writer gate's choice while Fable 5.2 and 5.1 are
unavailable). The posted commit 8df821b6 was written by Claude Opus 5.5 too. Version 3 answers round 2
(round-2/RESPONSES.md): rebase onto main, the live run described as a 4.3 backport test, a narrower coverage claim,
and a test listing that matches the calls.

## Problem and security grounds

Someone who gives the user a crafted backup, which the user restores with `--paranoid-mode` because they don't trust
it, controls the tags listed for each qube in it. The restore disposable sets those tags on the restored qubes, so a
restored qube can get `backup-restore-mgmt`. With that tag, the restore policy lets the qube list every qube and create
qubes through dom0's Admin API, and the tag stays until the next paranoid restore. The precondition is a paranoid
restore of such a backup, an opt-in mode. On bare-metal 4.3.2 the restored qube listed all qubes with the stock client;
with this change backported to 4.3.36 the call was refused (QubesOS/qubes-issues#11358).

## Owners

- The session's tags: `RestoreInDisposableVM` in qubesadmin/backup/dispvm.py. clear_old_tags() removes all three from
  every qube when a paranoid restore starts. run()'s finally block removes `backup-restore-mgmt` from the disposable,
  kills it, revokes the storage access and calls finalize_tags() once, which loops over all qubes and handles those
  marked `backup-restore-in-progress`.
- The copy of a backup's tags: the tag loop in qubesadmin/backup/restore.py (lines 2186-2200), which runs inside the
  restore disposable in paranoid mode.
- Tags that only dom0 may change: qubesd; our core-admin#1032 (open, a revision queued) adds `backup-restore-`.

## Options

A. The posted change: finalize_tags() also discards `backup-restore-mgmt` and `backup-restore-storage` from each
   qube marked as being restored (two code lines, two docstring lines); test_060 expects the removals.
B. Skip `backup-restore-` in the restore and clone tag loops, as 5856be3 skips the four prefixes qubesd protects.
C. A and B together. D. Withdraw in favour of #1032.

## The deciding point

In paranoid mode B's skip runs in the restore disposable, the side this mode treats as possibly controlled by the
backup ("exists for cases of potentially malicious backup archive", #498). A disposable that runs modified code skips
nothing and calls admin.vm.tag.Set itself, which the restore policy allows on qubes being restored. A runs in dom0
after the disposable lost its tag and was killed, with any qubesd, so A is the client's fix and B can't be. With #1032
qubesd refuses these tags: A's removals find nothing, and a paranoid restore of such a backup stops at the refused tag
before the qube's data is restored. B fixes that stop, and also keeps a normal restore and qvm-clone in dom0 from
copying such a tag from a source the user trusts. It is #1032's companion, which the #1032 revision asks for as a
client PR of its own, so it stays out of this one. C is two mechanisms in one PR; D leaves users of a qubesd without
#1032 with the tag.

## Limits (for the facts list)

dom0 removes the tags when the restore ends, failed restores included. Until then a restored qube that the user starts
runs with them; in the default paranoid mode the restore ends when the user closes the restore window. If dom0's
qvm-backup-restore is killed, the tags stay until the next paranoid restore removes them. A modified restore
disposable was not tried, and an untagged backup was not restored live.

## What the maintainers would prefer, with evidence

- clear_old_tags() and finalize_tags(), marmarek's code from the paranoid mode itself (cc71dd5): the session removes
  its tags with plain `discard()` calls, at the start on every qube; A adds the same call at the end.
- 5fa040d (merged by marmarek with #530): the storage tag is revoked in run()'s finally block.
- "Let the server side enforce" (#469) and #473: A copies no qubesd check; it undoes what the session allowed.
- Subject prefix: marmarek's commits on this file use "backup/restore:" (c75aeb4, 1660a1c, 7d6cb65).
- `Fixes QubesOS/qubes-issues#11358`: the issue expects "Restored qubes have no backup-restore-* tags after the
  restore", which A delivers on any qubesd; the #1032 revision ends with a bare reference instead.

## What changes

One commit on main e0746d6 replaces 8df821b6. dispvm.py is byte-identical to the posted commit. In test_060 the
listing of restored1 no longer contains `backup-restore-mgmt`, which the code removes before it lists the tags;
restored1's Remove calls succeed and restored2's fail with QubesTagNotFoundError. New message "backup/restore: drop
restore-only tags from restored qubes": what breaks first, then the change, no tool trailer, `Fixes` last.
`git diff --shortstat`: posted 2 files, 15 insertions, 1 deletion; new 14 insertions, 1 deletion.

## Must keep working (C1.5)

A paranoid restore exits 0 and the restored qube keeps its other tags, `restored-from-backup-*` included (posted live
run, patched arm); a restored qube without such a tag gets the fallback tag (test_060, restored2); qubes not being
restored are untouched (test_060: dom0, the template, the disposable); a normal restore doesn't call finalize_tags().

## Proof

The posted live run (stock 4.3.36 against 4.3.36 with the same two code lines, on the same tagged backup) stays
valid for the unchanged code and is described as a 4.3 backport test; its README is corrected as above in a new
proof-for-publish folder; no new live run. CI's commands in the CI image: test_060 fails on main with the new test,
passes on the commit and fails with the dispvm.py hunk reverted; pylint and the full suite on main and on the commit.

## Choice

A, on main, with the corrected test listing, message and proof description.
