# IF2-10621-new-pr: done

Posted: https://github.com/QubesOS/qubes-core-agent-linux/pull/716 (2026-12-13 00:51 UTC), ready for review, base main.
Title: qvm-copy-to-vm.gnome: show qubes-fs-tree-check errors in a dialog [bug:mid]
Branch: faycalbaklouti:fix-filecopy-gui-tree-check-error (topic branch of the fork; the fork's main was not touched).
Signed commit: ea469216c801f6e09eb4b1b249322a07e0f8062e, signed with C639016166787AC6. Its tree 236b1bcf equals the tree of
the lane's 6d3055a6; message and author (faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>) unchanged.
Checks after posting (re-fetched through the API): GitHub verification valid; policy/qubesos/code-signing success
("Signed with C639016166787AC6"); policy/qubesos/maintainer-tag pending (normal); continuous-integration/pullrequest
pending (pipeline running). Body ends with "Fixes QubesOS/qubes-issues#10621" and "Written with AI assistance.";
rendered HTML has the before/after table, three folds and the after screenshot (loads, 78,290-byte PNG).

Gates: (1) #10621 open, user-reported (rustybird, from a forum report), no assignee, no comments, no PR or commit in the
timeline except our tracker commit; (2) maintainer view passed, smallest fix in the script's own kdialog/zenity style,
qubes-fs-tree-check --machine output checked in the source, clean 3-way merge with open PR #689 (same file), pacing
accepted (10 open PRs of ours here, none waiting on us after a maintainer review; this one answers a user report, which
marmarek asked us to prioritize); (3) end-to-end proof complete (Thunar before/after screenshots checked by eye, entry
points, regressions); (4) Matrix inbox read right before posting: no message from an invisiblethingslab.com account after
2026-12-13 00:25 UTC (last entry 00:25:23 UTC, the user's own question); the watcher process was running.

Priority: [bug:mid]. A GUI copy or move fails with no feedback at all, on a user-reported issue triaged P: default, and the
reporter's disposable case shows a user can believe the copy worked. Not high: nothing unsafe is copied and, with the
default ask policy, the missing dom0 prompt is an indirect hint.

Body changes: split the long "Tested" paragraph in two and said the commit applies to main and release4.3; added one
sentence explaining the locally built qubes-utils-libs visible in the regression trace (a separate qrexec-lib change this
script doesn't use); the Before fold title says what to look for (no dialog in the window list); cut R5 from the
regression fold (a dom0-to-qube copy that doesn't run this script, still in the linked full log) and said so in its title.

Backport: the script is identical on release4.3 and the commit cherry-picks cleanly, so no release4.3 PR; the body says
the commit applies to both branches.

Judgement notes: /srv/qubes-lab/runs/completion-20261212/JQ-IF2/judgements/QubesOS__qubes-core-agent-linux__new-10621.md
Posted body: /srv/qubes-lab/runs/completion-20261212/JQ-IF2/bodies/body-10621.md
