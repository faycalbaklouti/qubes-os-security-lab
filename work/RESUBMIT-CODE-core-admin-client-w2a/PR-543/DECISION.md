# QubesOS/qubes-core-admin-client#543: decision

Decision: keep the code. qubesadmin/backup/dispvm.py stays byte-identical to the posted commit. One new commit on current main replaces the posted one, with a corrected test listing and a new commit message.

| | Posted | Revision |
|---|---|---|
| Commit | 8df821b6 on 9bd168a | 4dcd78da on main e0746d6, tree 3d2817b951c2a8435b2589d593b037211c730461 |
| `git diff --shortstat` against its base | 2 files changed, 15 insertions(+), 1 deletion(-) | 2 files changed, 11 insertions(+), 1 deletion(-) |
| dispvm.py | 4 insertions, 1 deletion | the same lines |
| test_060_finalize_tags | 11 added lines; restored1's tag listing still shows `backup-restore-mgmt` after the code removed it | 6 added lines; listing matches the calls; both qubes' new Remove calls in one loop each |
| Commit message | `backup:` prefix, tool `Co-authored-by` trailer, an order claim | no prefix, no trailer, no order claim, `Fixes QubesOS/qubes-issues#11358` |

Why the code stays: the fix belongs to the owner of the restore session's tags, `RestoreInDisposableVM`, in dom0. finalize_tags() runs from run()'s finally block after the restore disposable lost its tag and was killed, so it works whatever the disposable did and with any qubesd. It removes the two permission tags with the same `discard()` call that marmarek's clear_old_tags() already uses at the start of every paranoid restore (cc71dd5). The other design a critic proposed, skipping `backup-restore-` in the client's tag loops, runs inside the restore disposable in paranoid mode, the side this mode treats as possibly controlled by the backup, so it can't be the fix. It is the companion that QubesOS/qubes-core-admin#1032 needs so that a refused tag doesn't stop a paranoid restore; the #1032 revision asks for it as a client PR of its own (tracker note TRACKER-NOTE-client-restore-backup-restore-tags.md), so it stays out of this PR.

Why a new commit: the posted commit has a tool co-author trailer (forbidden since 14 Dec); its base lacks main's pylint fix 38dc70d, on which the 10 Dec pipeline failed; and its test lists a tag on restored1 that the code has already removed.

`Fixes` stays on this commit: the issue's expected behaviour is "Restored qubes have no backup-restore-* tags after the restore", which this change makes true on any qubesd; the #1032 revision ends with a bare issue reference.

Kind and priority: `[sec:low]`, together with QubesOS/qubes-issues#11358 and QubesOS/qubes-core-admin#1032 (the held judge item SEC-KIND-XFAM-QubesOS-qubes-core-admin-client-543 has the verdict). Security grounds are in FACTS.md.

Maintainer comments: none, so no reply goes with the revision.

Who wrote what: the plan, the test change and the commit message by Claude Opus 5.5 (the writer gate's choice; Fable 5.2 and 5.1 were unavailable). The posted commit 8df821b6, whose dispvm.py lines stay, was also written by Claude Opus 5.5. Council critics: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (round-by-round in the council record).
