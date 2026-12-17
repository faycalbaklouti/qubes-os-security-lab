# Plan: restart the confirmation prompt's one-second wait while a qube window covers it

Item EXP-U50-01-FIX, repo QubesOS/qubes-core-qrexec (base `main` af105736), kind and priority `[sec:mid]` (the finding's judged tag; an issue and its fix share the tag). Writer: Claude Opus 5.5.

## Problem

A qube's override-redirect popup can cover the dom0 qrexec confirmation prompt while the prompt keeps the keyboard focus, so the user's next Enter approves a call to the preselected target of a prompt they can't see (QubesOS/qubes-issues#6768, our comment 7793523233: 10 of 10 trials on Xfce, stock R4.3). The prompt's only guard is `FocusStealingHelper`: OK, Enter and Escape are ignored until the prompt has been focused for one second, and only a focus change restarts that wait.

## The maintainer's preference (evidence)

marmarek on #6768, 17 Dec 10:18 UTC (comment 7802721912), quoting our option "qrexec-policy-agent could restart its one-second wait whenever a qube window covers any part of the prompt": "If anything, this probably would be a better approach, as it kinda belongs to the protection the timer is already supposed to enforce (to ensure confirmation was intended to that prompt, not something else the user have just seen on the screen)." So the change goes into the existing timer, nowhere else.

## Options for the code

- A (chosen). In `FocusStealingHelper`: while the prompt window is realized, keep an xcffib connection that selects SubstructureNotify on the root window and is read from a GLib fd watch (the timer already uses GLib). On each batch of events, check whether a viewable top-level window carrying `_QUBES_VMNAME` is stacked above the prompt's top-level window (its WM frame) and overlaps it. The wait runs only while the prompt is focused and not covered; when the cover goes away, the wait starts again from zero. Same pattern as the idle watcher of qubes-app-shutdown-idle and qvm-start-daemon (xcffib, root events, fd reader); qubes-guid's `restack_windows()` walks the root's children the same way.
- B. Poll the same check every 100 ms while the prompt is shown. Simpler event plumbing, but wakes the agent ten times a second and can miss a popup shown for less than the period.
- C. Check only when the user acts (refuse Enter/OK while covered). Smaller, but doesn't restart the wait, so an Enter meant for a popup that vanished a moment earlier still approves: exactly what marmarek says the timer is for.
- D. Restack in qubes-guid or the window manager. marmarek prefers the agent (above); qubes-guid would also have to restack when the prompt maps, and a qube can stall its own qubes-guid.

Scope of "qube window": S1 (chosen) top-level children of the root window that carry `_QUBES_VMNAME`, which qubes-guid sets on every window it creates. Override-redirect popups stay root children, and so does every qube window under a window manager that doesn't reparent. S2 would also search WM frames for a qube client. But the window manager keeps normal windows below the prompt, which asks to stay above, and qubes-guid forwards no keep-above or window-type hint from a qube. KWin nests the client two levels below its frame, and the dom0 panel holds qube tray icons, so a deeper search would block every prompt that touches the panel. Only windows above the prompt count, and the prompt's own popups and dom0 windows don't (they carry no `_QUBES_VMNAME`).

Errors: a window that disappears during the check (BadWindow, BadDrawable) is skipped. Events that xcb queues while the check waits for replies are drained in a loop, so none is left unread without a wakeup. The connection and the watch are released on unrealize.

Dependency: python3-xcffib. dom0 has it through qubes-core-admin-client, and a GuiVM through qubes-gui-daemon. Add it to `rpm_spec/qubes-qrexec.spec.in` (next to python3-gobject), `archlinux/PKGBUILD.in` (next to python-gobject), `.gitlab-ci.yml` and `run-tests` (the tests import the agent). `debian/control` lists no GUI dependency of the agent (no python3-gi either), so it stays as it is.

Size: about 45 changed non-test lines in the agent plus 4 packaging/CI lines; nothing smaller covers "restart the wait" (C is the 5-line version and misses it).

## Commits (tests in their own commit)

1. Fix: the agent change, packaging and CI dependencies. Subject in the repository's style, body on why (marmarek's reason), `QubesOS/qubes-issues#6768` as a bare reference (the issue asks for more than the prompt, so no `Fixes`).
2. Tests in `FocusStealingHelperTest` (gtkhelpers.py), under Xvfb as CI runs them: a qube popup over the shown prompt keeps the action refused while it stays and for the wait after it goes; a dom0 window over it, a qube window next to it and one below it don't. Three arms: fails on main, passes with the fix, fails with the fix reverted.

## End-to-end proof (perf3bm, real Xorg :0, Xfce, KSM off)

The published #6768 harness (`run.sh`, `popup.py`, `prompt_check.py`), with the official qubes-core-qrexec 4.3.15 and then a 4.3.15 build with the same change (the prompt code is identical in 4.3.15 and main), swapped under `/root/e2e/LOCK` with SWAP.log entries, agent restarted, `rpm -V` clean at the end. Trials per arm: popup before the call, popup after the prompt took focus (Enter at 1.5 s), popup removed while the prompt is open (Enter 0.4 s and 1.5 s after it is gone), no popup with Enter, no popup with Escape. Full-screen captures at each key press. Expected: stock approves every covered trial and the 0.4 s Enter; patched approves none of them, approves 1.5 s after the popup is gone, and behaves as stock without a popup.

## Texts

PR body by prose_writer.py from the facts and the final diff, security grounds first; one-line comment on #6768 that links the PR (`depends_on` the PR item, placeholder filled by the links step). Both through the council; the PR text after the shape round.

## Decision after round 1 (17 Dec, answers in COUNCIL/EXP-U50-01-FIX/round-1/RESPONSES.md)

A with S1. Added: a popup mapped or moved over the prompt and gone again before the next check still restarts the wait (MapNotify and ConfigureNotify events of override-redirect qube windows; a window already destroyed counts as a cover). The approval path drains the events and checks the stack synchronously, and fails closed. Cancel and Escape keep only the existing focus wait; OK and Enter also need an uncovered second (a second wait, one GLib timeout). Dependency on all three distributions (RPM, Debian python3-qrexec, Arch) and in CI. KDE with the fix: untested, stated in the texts.
