# IF9-qubes-gui-daemon-10465: posted, as "Related to" rather than "Fixes"

PR: https://github.com/QubesOS/qubes-gui-daemon/pull/201 (opened 2026-12-13 15:34 UTC by judge JQ-IF9)
Title: `Keep VM popups below the xfce4-screensaver lock screen [bug:mid]`
Branch: faycalbaklouti/qubes-gui-daemon `guid-xfce4-screensaver`
Signed commits on upstream main 4d8c2519ec70: 2cd53ce87138a9c796731262d1efbc86a705543a (tree 96fa6d7a0227, identical to the tested 530dcc9) and deb2196a9b7acc65a1bc32ed3274e8e094440f5d (tree 6ec1c6d21e40, identical to the tested 908194b). Author and committer noreply, signed with C639016166787AC6. GitHub verification: valid for both. `policy/qubesos/code-signing`: success. CI pending at posting time.

## Priority and security call
[bug:mid]. The guard that keeps a qube's popups below the screen locker never recognizes xfce4-screensaver, R4.3's default locker, and it raises re-mapped popups above it. With an animated saver a qube's override-redirect popup was on screen in 150 of 2473 frames on stock and 0 of 2769 with both commits. No [sec] tag: no qube isolation break is shown (keyboard input stays with the locker), and the maintainers haven't treated #10465 as a security issue (no security label, P: default).
For pacing I treated it as a security fix: the issue calls it a "security leak" and the fix closes a lock-screen weakness, so under the user's 13 Dec rule pacing holds don't apply. It would pass the orchestrator's pacing rules anyway: [bug:mid] isn't held for repos with 5+ of our PRs without maintainer activity (we have 9 open there, none reviewed), and our last PR in this repo was #200 on 2026-12-11 (more than 24 h ago). None of our open PRs there has a maintainer review waiting for an answer.

## Why "Related to" instead of "Fixes"
xfce4-notifyd (0.9.6 and master) creates notification windows as managed toplevels. Override-redirect is a hidden compat setting, off by default (common/xfce-notify-common.h says the option "will remain hidden ... and will be disabled by default"). qubes-gui-agent passes the qube window's own override-redirect flag through (vmside.c: map_info.override_redirect = attr.override_redirect), and qubes-guid's guard only restacks override-redirect windows. So if the reporter's qube runs xfce4-notifyd, as ben-grande suspected, this PR doesn't change those bubbles. The reporter never answered ben-grande's last question. The PR is still worth sending: it fixes the "hack that tries to moves them below" that marmarek mentioned in the issue, which doesn't work at all with R4.3's default locker. Commit 2's message was changed the same way (Fixes -> Related to); commit 1 and both trees are unchanged.

## Gates
1. Issue: user report by baruhb, open, unassigned, no linked PR. besendorf's open #194 refs #10124 (Plasma locker), not this issue.
2. Maintainer view: should_keep_on_top() needs a mapped (IsViewable) override-redirect window, so popups aren't pushed down while unlocked. restack_windows() has one caller (handle_map()), the only XRaiseWindow is there, and MAX_SCREENSAVER_NAMES is 10. should_keep_on_top(), restack_windows() and handle_map() are byte-identical on release4.3 and main, so the runtime test on 4.3.20 + cherry-picks exercised main's code. Textual conflicts (git merge-tree): #194 (same default lines) and our own #193 (same XMapWindow() call in handle_map()); both are named in the body. The other conflicts are with closed or draft PRs on old bases.
3. Proof: live nested R4.3.2 lab, stock signed 4.3.20-1 vs 4.3.20 + both commits, QMP frame counts, regressions (popup above a normal window when unlocked, qube windows, notifications, lock and unlock), stock restored with rpm -V clean. The embedded frame was checked by eye. Proof: tracker dff2dc4.
4. Matrix inbox (/tmp/opencode/completion-20261212/matrix/matrix-inbox.jsonl) read at 15:24 and again at ~15:33 UTC, right before posting: 12 lines, 4 messages from :invisiblethingslab.com accounts in total, the last at 2026-12-12 17:58 UTC (ben linking qubes-devel msg06016); none after 2026-12-13 00:25 UTC, so nothing asked to stop or slow down.

## Changes to the planned body
- Lead: removed "a qube's own notification bubbles" (not override-redirect with xfce4-notifyd defaults); "show up" became "can show up".
- The test description now says "override-redirect popup".
- The notification paragraph became "How this relates to #10465". It says proxy notifications are drawn by dom0 and didn't show through, and that this test used the blank saver (the reporter's case is animated). It says qube-drawn bubbles are covered only when the daemon uses override-redirect windows, xfce4-notifyd doesn't by default, and the reporter's setup isn't confirmed.
- Tested paragraph: added that restack_windows() and handle_map() are the same on release4.3 and main, and the untested scope (real hardware, xscreensaver on R4.2 upgrades, sys-gui).
- Regression fold: one sentence explains the repeated "5-fix-unlocked-over-window" result line. The script prints the fix run's summary again after the restore (scripts/e2e-10465-unlocked-stacking.sh line 25); it isn't a stock result.
- The overlap paragraph names #194 and #193.
- "Fixes" became "Related to QubesOS/qubes-issues#10465".

## release4.3
No separate PR: both commits cherry-pick cleanly onto release4.3 (that is the build that was tested), and the body says so for the maintainers' usual cherry-pick.
