# Judgement: QubesOS/qubes-core-agent-linux, new PR for QubesOS/qubes-issues#10621 (queue item IF2-10621-new-pr)

Judge: separate judge lane JQ-IF2 (did not write the PR). Date: 2026-12-13.

Gate 1 (issue): open, user-reported (rustybird, from a forum report by appih5587), labels C: core, P: default, needs diagnosis,
affects-4.3; no assignee, no comments, timeline has no PR or commit except our tracker commit c5681caf. No other open PR in
QubesOS/qubes-core-agent-linux fixes it. Upstream qubes-rpc/qvm-copy-to-vm.gnome unchanged on main and release4.3 since
254312c8 (2024-10-14); main head is still 573c5c05 (the PR base).

Gate 2 (maintainer view): +18/-3 in the one script, same kdialog/zenity split the script already uses for progress, zenity
gets --no-markup, stderr output kept. Checked qubes-fs-tree-check.c: with --machine every early exit prints only the error
(warnx calls guarded by !machine) and the size is printed only at the end, so the 2>&1 capture is sound; exit-status-2 path
prints nothing on stderr. qfile-agent's later errors already open a zenity/kdialog dialog through gui-fatal.c, so the body's
comparison is accurate. No test harness exists for these wrappers; ShellCheck (CI command) clean per lane log, bash -n clean
here. Open PR #689 (translations) touches the same file: 3-way merge with ours is clean (git merge-file, same preimage
38e1f6c9). Pacing: we have 10 open PRs in this repo; 9 have no human review and #703 waits on the maintainers (our last
reply 2026-12-09), so no reviewed PR of ours is waiting for a fix here. This one is for a user-reported issue, which is
what marmarek asked us to prioritize. Decision: send.

Gate 3 (proof): before/after through Thunar on a real lab desktop (screenshots checked by eye: no dialog before, zenity
error dialog after), move/.kde/kdialog/Debian 13 entry points, GUI regression copy through the dom0 prompt, move,
unsafe-name (+allow-all-names) and directory-with-symlink regressions. Untested scope stated in the body.

Priority: [bug:mid]. The GUI copy/move fails with no feedback at all on a user-reported, triaged P: default issue, and the
reporter's disposable case shows a user can wrongly believe the copy worked. Not high: nothing unsafe is copied and with the
default ask policy the missing dom0 prompt is an indirect hint. Not low: complete silence on a core user action.

Backport: the script is identical on release4.3, so the commit cherry-picks cleanly; no release4.3 PR (maintainers
cherry-pick; the body says it applies to both).

Body changes: split the long Tested paragraph in two; stated that the commit applies to main and release4.3; added one
sentence explaining the locally built qubes-utils-libs visible in the regression trace (separate qrexec-lib change, not
used by this script); the Before fold now says what to look for (no dialog in the window list); cut R5 from the
regression fold (a dom0-to-qube copy that doesn't run this script; still in the linked full log) and said so in the fold.
Title kept: qvm-copy-to-vm.gnome: show qubes-fs-tree-check errors in a dialog [bug:mid]
