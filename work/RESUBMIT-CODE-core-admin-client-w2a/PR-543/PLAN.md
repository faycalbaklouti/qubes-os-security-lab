# Plan: QubesOS/qubes-core-admin-client#543, revision of the code

Author of this plan and of any new code: Claude Opus 5.5 (the writer gate's choice while Fable 5.2 and 5.1 are
unavailable). The posted commit 8df821b6 was also written by Claude Opus 5.5.

## Problem

In a `--paranoid-mode` restore the restore disposable, which the backup may control, can call `admin.vm.tag.Set`
with any tag on the qubes it creates (`85-admin-backup-restore.policy`). A crafted backup only has to list
`backup-restore-mgmt` among a qube's tags: the restore code sets it, and the restored qube keeps the Admin API rights
the policy gives that tag (`admin.vm.List` of every qube, `admin.vm.Create.*`) until the next paranoid restore.
QubesOS/qubes-issues#11358, ours. The posted commit carries a tool `Co-authored-by` trailer, which the 14 Dec rules
forbid, so it is replaced in any case.

## The other half, already open

Our QubesOS/qubes-core-admin#1032 (a revision is queued: commit db5f38c6) adds `"backup-restore-"` to
`PROTECTED_TAG_PREFIXES` in `qubes/ext/admin.py`, the one list of tag prefixes only dom0 may change (added by
core-admin #904). With it qubesd refuses these tags from the restore disposable. Its live run found that a paranoid
restore of such a backup then stops with exit 1: the client's tag loop asks `admin.vm.tag.Get` after the refusal,
which the restore policy doesn't allow. Its lane recorded that the client must skip the prefix, as it skips the four
protected ones, and left open whether that goes into this PR.

## Owners

- Which tags qubes other than dom0 may set: `PROTECTED_TAG_PREFIXES` in qubesd (#1032).
- Which tags the client copies: the two tag loops, `BackupRestore` in `qubesadmin/backup/restore.py` (line 2186) and
  `QubesBase.clone_vm()` in `qubesadmin/app.py` (line 573). Both skip `created-by-`, `guivm-`, `audiovm-`,
  `relayvm-`, added together by Marek in 5856be3 ("Skip restoring and cloning automatically managed tags",
  citing core-admin #904) when qubesd started refusing them.
- The restore session's tags in dom0: `RestoreInDisposableVM` in `qubesadmin/backup/dispvm.py` (`clear_old_tags()`
  at the start, `finalize_tags()` at the end).

## Options

A. Keep the posted code: `finalize_tags()` discards `backup-restore-mgmt` and `backup-restore-storage` from every
   restored qube (two `admin.vm.tag.Remove` calls per restored qube). Works on any qubesd and against a modified
   restore disposable. Next to #1032 it does the job qubesd then does, and it doesn't fix the exit 1.
B. Replace it with the client half of #1032: skip `backup-restore-` in both tag loops, in the form of 5856be3 (two
   lines each). The restore of #11358 then succeeds without the tag once qubesd refuses it, a normal restore in dom0
   stops carrying such a tag over, and cloning a qube that still holds one (the 4.3 client leaves
   `backup-restore-storage` on the storage qube after a paranoid restore) doesn't copy it. Alone, without #1032, it
   stops the crafted backup but not a modified restore disposable. Test: the shared clone setup and the restore
   fixture each get one such tag with no `tag.Set` expected (the filter at backupcompatibility.py line 1512 skips the
   prefix as it skips `created-by-`).
B'. As B, restore loop only; clone left as is. Smaller, but the two loops then differ, where Marek kept them alike.
C. A and B together.

## Trade-offs

A is the only client-side option that holds alone, but it puts enforcement in the client that #1032 puts in qubesd
(the guide: "Leave enforcement to qubesd", "Re-implementing a qubesd check in the client" under Avoid), and with
#1032 its calls never find a tag. B makes the pair complete and follows the maintainer's own pattern, but its
security value depends on #1032 being merged too. C is two mechanisms for one problem in one PR.

## What the maintainers would prefer, with evidence

- 5856be3 (Marek, 20 Oct): the server refuses, the client skips, in restore and in clone, in one commit.
- core-admin #904 (fepitre, merged by Marek): protected prefixes in qubesd.
- Repository guide: "Keep logic on the server"; #473 refused a client-side duplicate of a qubesd check.

## Proof for B

Live paranoid restore of a backup whose qube carries `backup-restore-mgmt`, against qubesd with #1032, three arms of
the client in the restore disposable's template (stock, this change, stock), plus an ordinary backup restored and a
clone of a tagged qube; reuses the #1032 lane's scripts and package build.

## Choice

B, pending this council round; B' if the council finds the clone hunk beyond the problem.
