# Verdicts for EXP-INPUT-DIV-WM-20261218 (verifier: Claude Opus 5.5)

## WM-01 and WM-02: xfwm4 focus stealing prevention doesn't hold against qube windows

**Confirmed, live on bare metal on two hosts.** The finder's numbers on perf3bm (5/5, 5/5, 0/5 controls) and mine on perf2bm match exactly: see SUMMARY.md, `raw-logs/results.json` and `raw-logs/drive.log`.

Mechanism, checked against source (`raw-logs/source-excerpts.txt`):
- qubes-guid makes one `InputOnly` window per qube (`g->time_win`, `mkghandles()`), points `_NET_WM_USER_TIME_WINDOW` of every window of that qube at it (`mkwindow()`), and writes `_NET_WM_USER_TIME` there only on KeyPress/ButtonPress (`update_wm_user_time()`, two callers). This code has not changed on main (`cd07ead`) since commit `0931476` (2021, #3727). That commit gives no reason for sharing one window.
- xfwm4 4.18.0: `myDisplayGetClientFromWindow()` returns only the first client whose `user_time_win` matches, so only that client's cached `user_time` is refreshed. `clientRemoveUserTimeWin()` calls `XSelectInput(..., NoEventMask)` on the shared window when any one client unframes, so after any window close no updates arrive. With FSP on, `clientFocusNew()` compares the new window's time with the stale cached time of the focused window and lets the new one win.
- WM-02: if `_NET_WM_USER_TIME` was never set, neither `CLIENT_FLAG_HAS_USER_TIME` nor `CLIENT_FLAG_HAS_STARTUP_TIME` is set, so the time check in `clientFocusNew()` is skipped and focus is given.

Security grounds, in plain words:
- Attacker: a compromised qube with GUI windows. It controls when it maps a new window.
- Boundary: keyboard input the user types into dom0 or another qube goes to the attacker qube. The 1/1 keystroke trial shows a key typed for the vault window arriving in the attacker's window (`KEY 113`).
- Precondition: the user turned on xfwm4 "Activate focus stealing prevention" (not the default). They are typing when the window maps, and either the attacker qube hasn't had a click yet (WM-02), or the victim qube has 2+ windows and the user is in a later one, or one of its windows was closed earlier (WM-01).
- Shown: the opt-in setting gives no protection in these states. 16/16 steals across the three trigger states on perf2bm (5 + 5 + 5, plus the 1/1 keystroke trial), with controls at 0/13.

Why I don't rate it higher, and why the kind is debatable:
- With the default settings, every new qube window gets focus anyway. marmarek says this is intended (#9822, xfwm4 PR #20), and it is open as #9767. So against a default install the attacker gains nothing new; only users who turned on FSP lose protection they thought they had.
- HW42 (xfwm4 PR #20, Feb 2025): "a 'focus stealing' setting is a convenience feature not a security feature", and he asked for a review of how it actually behaves. These findings are that review.
- Under the standing rule, opt-in status lowers priority but doesn't change a demonstrated boundary break into a bug, so I propose `sec:low`. A judge who follows the maintainers' framing of FSP as non-security could reasonably pick `bug:low`. I'd accept either.

Downgrade on the fix (WM-02): the finder's proposed fix, setting an initial `_NET_WM_USER_TIME` when qubes-guid starts, would also block windows the user deliberately launched from the dom0 App Menu in a qube they hadn't clicked yet. The user's click in the menu is newer than the qube's start, so xfwm4 would push the new window behind. That is the UX problem HW42 and marmarek described, and it is probably why FSP feels erratic to marmarta. WM-01's per-window fix (one user-time window per qube window, or `_NET_WM_USER_TIME` set on each window directly) looks smaller and has no such side effect. A new window would still need some initial value, so both need one design.

Duplicate check: no qubes-issues issue, qubes-gui-daemon PR or tracker file mentions the shared time window or `_NET_WM_USER_TIME` beyond #3727 (searched docs/submissions.md, the tracker, JUDGE-QUEUE, #9767, #8672, #9822, xfwm4 PR #20). #8672 (sdwdate-gui tray menus closing under FSP until any sys-whonix window opens) is probably the same WM-02 state seen from the user side: the tray popup is a new window of a qube with no user time. That's an inference I haven't tested. A fix lane should check it, because it would give the fix a user-reported bug.

Recommended disposition: queue nothing now. If the orchestrator wants to act, launch one Claude fix lane for qubes-gui-daemon. It should make the user time per window rather than per qube, pick an initial value that doesn't block menu launches, test before/after with this harness (`raw-logs/drive.py`, `probe.py`) plus the #8672 scenario, and then go through the council and an e2e proof. The PR text should reference #9767 and #8672. Without a fix, a comment on #9767 would be an unsolicited design remark on a stalled thread, so I don't recommend one.

Reproduce (dom0 of a Qubes 4.3.2 system with Xfce, under the lab locks):

    flock /root/e2e/LOCK.display flock /root/e2e/LOCK python3 drive.py > drive.log 2>&1

`drive.py` creates the two qubes, runs every series in SUMMARY.md, restores the xfwm4 settings, removes the qubes and records `rpm -V`.

## WM-03: stock Xfce, i3, AwesomeWM give focus to new qube windows

**Refuted as a new finding.** This is the intended default and is tracked in #9767. Maintainers discussed it in xfwm4 PR #20, which marmarek closed in Sep 2025 as needing more design discussion, and in #9822. My stock baseline matched (2/2). Focus landing in a window behind the keep-above qrexec prompt is the same default behavior, and it also means the prompt doesn't get the user's Enter. Tracker only.

Sub-finding "`xfwm4.xml` uses the wrong channel `xfwm`": **refuted.** xfconfd 4.18.3 `xfconf_xml_handle_channel()` reads the `name` attribute but never compares it with the channel; the channel comes from the file name `xfwm4.xml`. The file only sets `theme=Slick`, and perf3bm shows `/general/theme = Slick`. At most the attribute is cosmetic. No action.

## WM-04: tray icon click keeps focus on the docked icon

**Duplicate of qubes-issues#10206** (open, i3). On 16 Dec Atrate posted the same `xside.c:2000-2005` `XSetInputFocus()` line there as the probable cause. The finder's Xfce data point is a small extra, but the bug is non-security (it needs a click on the qube's own tray icon), so it stays tracker only. I didn't re-run it; the line is unchanged on main.

## WM-05: override-redirect popups over the App Menu and qui-devices menu

**Duplicate of qubes-issues#6768** (open). In that thread DemiMarie names the app menu as the trusted menu the issue is about, and we already commented there on 17 Dec about the qrexec prompt variant. `handle_map()` on main still raises override-redirect windows unless a screensaver is up. Nothing to submit.
