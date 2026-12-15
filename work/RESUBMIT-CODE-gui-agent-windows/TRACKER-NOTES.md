# Tracker notes from RESUBMIT-CODE-gui-agent-windows (15 Dec 2026)

Follow-ups that stay out of the two PRs. Nothing here is queued for posting.

## 1. QubesOS/qubes-gui-agent-windows#15: live coverage beyond the proven shrink

The live proof (tracker 579e315) covers an in-guest shrink in seamless mode on Windows 11. Not run: fullscreen mode, a grow past the host size, multi-monitor layouts, and Windows 10 or Server. The registry value for the next start doesn't need a run: on `master` the mode switch set `g_ScreenWidth = width` and then wrote that value, and the head writes `width` directly at the same point. A useful extra run is fullscreen mode, where an in-guest change should leave the fullscreen window at the new size. It needs the PR's `gui-agent.exe` (EWDK build, sha256 6f01cdad...) and a Windows qube. The lab hosts have only Windows 11 qubes today.

## 2. QubesOS/qubes-gui-agent-windows#16: live run of the patched agent

The patched agent has never run in a Windows qube. The 15 Dec Wine harness covers the head's code in three arms, but it replaces the GUI daemon side. A valid live run needs:

- A binary built from dc8ae589. The 12 Dec EWDK "pr16" binary (sha256 d71a1d08...) has no record of its source commit, and the first version of the patch logs the same text. If that binary is used anyway, show the head's own behaviour: with dom0's CapsLock state different from Windows', the head sends no CapsLock toggle for an invalid keycode, and the first version does.
- The 12 Dec test build of the GUI daemon (gui-daemon 4d8c251 plus a hook that sends F12 as the keycode in `E2E_L7_BADKEY`, sha256 21e143da...). Copy it to `/tmp` with mode 0755, because the desktop user can't run files under `/root`. Start it with the stock daemon's own arguments, read from `/proc/<pid>/cmdline` before killing the stock one, as the 12 Dec harness did.
- A throwaway clone of a Windows 11 snapshot, made while holding the host's main lock, because another lane's package swaps restart qubesd. Only the display lock is needed for the arms.
- Type only into a window whose `_QUBES_VMNAME` is the test qube, checked with `xprop`, and only after `xdotool getactivewindow` confirms the focus. Never type blind.
- Arms: stock (expect the crash and a watchdog restart), patched with 0x41414141, 0x100 and 0xff (expect the warning for the first two, normal processing for 0xff, no restart), reverted (crash again). Then normal typing and CapsLock after the invalid key.

## 3. Unsupervised copy of this lane's session (harness incident, for the orchestrator)

At 13:13-13:28 UTC the memory reflection run of this lane's agent (`memory-run-supervisor`, reflection-run-1) replayed the session transcript and kept working as the lane: 64 tool calls on claude-opus-5-5. It wrote plans and notes under the lane's scratch `work/PR-*`. It ran council plan rounds under this lane's item IDs. On perf3bm it cloned `e2e-u33f-win-snap` into `e2e-rcga-win`, held the display lock from 13:27 to 13:33, swapped `gui-agent.exe` inside that clone and ran key tests.

Harm check. Its `xdotool` calls found no window, and the full-screen captures show an empty desktop, so the typed keys reached no qube. The only process it killed was its own. `pkill -f "...|bash run-all.sh"` matched nothing else, because the only other `run-all.sh` on the host belongs to a run that ended on 14 Dec. The 13:26 restart of `e2e-rcaw-win` was that lane's own (its SWAP.log note of 13:23:26).

Cleanup on 15 Dec at 14:39 UTC: `e2e-rcga-win` and `/root/e2e/RCGA` removed, END note in SWAP.log, and the reflection supervisor (pid 620511) stopped. The same failure was seen before with EXP-U31. A fix belongs in the harness: reflection runs should never execute the task's tools.

## 4. Host alias on aws2

On aws2, `ssh aws4` lands on aws2 itself: the same hostname `<lab-host>` and the same boot_id `f5499e3c-8777-430a-b19c-e05bdad32330`. So `lab-capacity.sh` "on aws4" reports aws2's load. This needs fixing in aws2's ssh config.

## 5. Tracker document claims that are out of date

`verification/maintainer-triage/upstream-status-2026-12-10.md` line 11 says #15 and #16 "pass full upstream GitLab CI". #16's head is red: pipeline 3181574802 failed with the builder's vchan timeout. Trace 49's post-fix keypress and grants results come from the first versions of both PRs, before the maintainer's review, not from the current heads.
