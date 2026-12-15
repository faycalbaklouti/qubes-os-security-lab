# IF9-qubes-desktop-linux-xfce4-10688: posted

PR: https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/39 (opened 2026-12-13 15:34 UTC by judge JQ-IF9)
Title: `Stop binding Ctrl+Alt+L to both lock and logout [bug:mid]`
Branch: faycalbaklouti/qubes-desktop-linux-xfce4 `fix-ctrl-alt-l-lock` (the fork did not exist; created for this PR)
Signed commit: 4fdf2b8c6999e8ddc88f1bc2e40b6edc0da7fd2a, parent ca3b66e8c793 (upstream main), tree 838f32e190b4 (identical to the tested 2649e04). Author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, signed with C639016166787AC6. GitHub verification: valid. `policy/qubesos/code-signing`: success ("Signed with C639016166787AC6 downloaded from hkps://keyserver.ubuntu.com"). CI pending at posting time, maintainer-tag pending (normal).

## Priority call
[bug:mid]. The default lock shortcut on every R4.3 dom0 opens the logout dialog instead of locking, so a user who relies on it leaves the screen unlocked; Ctrl+Alt+Delete and the panel still lock. No security claim: no attacker or isolation boundary is involved, and neither the issue nor its labels (P: default, affects-4.3, needs diagnosis) treat it as a security problem. Pacing: we had no open PR in this repo.

## Gates
1. Issue: user report by jamke, open, unassigned, no linked PR or commit in the timeline, no open QubesOS PR mentions it. The only comments are ben-grande ("Unsure if this is a Qubes issue") and the reporter; the PR answers that question (the conflicting entry is in Qubes' own default list).
2. Maintainer view: one XML line removed, and update-xfce-config step 4 reuses `reset_xfcommand_if_default` exactly as steps 1 and 2 do. The repo has no tests. Open PRs #34 and #36 merge cleanly with it (git merge-tree). Provenance traced: 6d5525c (2016, "No (intentional) difference from original file provided by libxfce4ui-4.12.1-3") copied Fedora's file, and Fedora's libxfce4ui-4.12.1-keyboard-shortcuts.patch added `<Control><Alt>L` -> xfce4-session-logout; upstream libxfce4ui 4.12.1, 4.18.6 and master never had it.
3. Proof: live nested R4.3.2 lab with the stock signed package, a build of main and a build of the fix, existing and new profile, regressions, stock restored with rpm -V clean. Both embedded screenshots checked by eye (full screen: logout dialog on stock, unlock prompt with the fix). Proof: tracker 41542be. The bundle commit matched the published patch (same patch-id).
4. Matrix inbox (/tmp/opencode/completion-20261212/matrix/matrix-inbox.jsonl) read at 15:24 and again at ~15:33 UTC, right before posting: 12 lines, 4 messages from :invisiblethingslab.com accounts in total, the last at 2026-12-12 17:58 UTC (ben linking qubes-devel msg06016); none after 2026-12-13 00:25 UTC, so nothing asked to stop or slow down.

## Changes to the planned body and commit
- Provenance sentence corrected in the body and in the commit message: the lane wrote that the entry "came with the list copied from libxfce4ui 4.12.1", but upstream never had it; it came from Fedora's downstream patch. The body links 6d5525c. This is the only change to the commit; its tree is unchanged.
- "(the same approach as the Super+M step)" became "(with `reset_xfcommand_if_default`, like the earlier steps)": the Super+M step adds a binding, the removal helper is the one steps 1 and 2 use.
- Tested paragraph: dropped two sentences that repeated the table; added the untested scope "Xfce in a qube (this package is also built for templates)" (.qubesbuilder builds it for vm rpm and deb).
- The two "Before" folds (stock, build of main) were merged into one; three folds remain (before, after, regression), all verbatim.
- Backport sentence: kept the fact and added that taking df3423e too keeps the update-xfce-config step numbers equal on both branches, with an offer to open a release4.3 PR.
- Title kept: the repo uses plain imperative titles (#35, #37).

## release4.3
No separate backport PR. release4.3 lacks df3423e (Super+M); a direct cherry-pick conflicts, and it applies cleanly after df3423e (checked with git cherry-pick). Whether df3423e goes to 4.3 is the maintainers' call, so the PR body offers a release4.3 PR instead.
