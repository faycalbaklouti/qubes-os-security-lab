# EXP-U50-01: plan

Written by anthropic/claude-fable-5-2 on 14 Dec 2026 (this lane's second run). The earlier plan in this lane was written by Claude Opus 5.5 and is kept only as a source of facts (`earlier-drafts-opus/`).

## Problem

A qube can keep one of its popup windows (override-redirect) above the qrexec confirmation dialog of dom0 while the dialog has the keyboard focus. The dialog acts on keys once it has had the focus for one second, so Enter then confirms a pre-filled target although the user could not see the dialog.

## Kind and priority (D4)

- Attacker: a compromised qube that can show a window. Its GUI agent maps popups where it likes, and it can start qrexec calls.
- Boundary: the user's decision in an `ask` dialog shown by dom0 or a GUI domain, which stands between that qube's call and another qube or dom0.
- Precondition: an `ask` rule with `default_target=` that the qube can trigger, and one Enter from the user. Default installs have such rules: `qubes.InputMouse * sys-usb dom0 ask default_target=dom0` (`qvm/sys-usb.sls`, written to `50-config-input.policy`; source read, not run) and three rules in `80-whonix.policy` for `@tag:anon-vm` qubes with `default_target=@dispvm` (run by the finder). The stock `qubes.Filecopy` rule has no pre-filled target, so Enter does nothing there.
- Shown: 20 of 20 confirmations with the dialog covered on bare-metal Qubes OS 4.3.2 with stock packages (finder); the same stacking with a plain dom0 keep-above window (verifier).
- Tag `[sec:mid]`: the user must press a key and the effect is what the one rule allows, so not `high`; such rules exist on default installs and the qube raises the dialog itself, so not `low`.

## Facts this run adds

1. A qube's own `qubes-guid` can't be relied on to react later. `handle_message()` reads each message body with a blocking `read_data()` (`gui-common/txrx-vchan.c`), so a qube with root that sends half a message stops its daemon from handling X events. Source read, not run.
2. xfwm4 restacks its frames below its own marker windows, so a dialog that is mapped after a popup ends up under it (finder runs c01-c03).
3. With compositing on, GTK tells the dialog nothing about being covered, and GDK can't list unmanaged windows. python-xlib is installed where the dialog runs (python3-qubesadmin requires it), but qubes-core-qrexec doesn't depend on it and is installed in every qube.
4. `_NET_WM_STATE_ABOVE` can change while the window stays active, so a cached "window to keep on top" goes stale; reading it from the X server when it is needed costs two round trips per popup map, next to about 70 that `restack_windows()` already makes.

## Options

G. qubes-gui-daemon, in the code that keeps popups below a screen locker. `restack_windows()` also keeps the popup below the top-level window of the active dom0 window that has `_NET_WM_STATE_ABOVE` (every confirmation dialog calls `set_keep_above()`). It reads `_NET_ACTIVE_WINDOW`, that window's `_NET_WM_STATE` and `_QUBES_VMNAME` at each popup map, with no cache, and walks up to the window manager's frame. When `_NET_ACTIVE_WINDOW` changes (a root `PropertyNotify`, which the daemon already receives), it calls `restack_windows()` for the qube's mapped popups; root property events are handled ahead of the qube's own events and not through the event buffer. A popup goes directly below the window it must stay under, also when it was lower before. `XQueryTree()` BadWindow on a non-root window joins the tolerated X errors. About 70 added lines in `xside.c` and `xside.h`, no new dependency. It needs the whole-stack search of our open #201. Left out: dom0 keep-above windows without the focus, fullscreen windows and dom0's own menus (the rest of #6768), and the qube of fact 1.

P. qubes-core-qrexec, `FocusStealingHelper`: "a qube's window is above the dialog" counts like "not focused" and restarts the one-second guard. It needs the X stacking order: python-xlib as a new dependency, an X event source in the GLib loop and X11-only code in the policy agent, about 65 lines plus tests under Xvfb. It holds whatever the qube's daemon does and covers the two dialogs built on `RPCConfirmationWindow`. The dialog stays covered; only its input is blocked.

C. One comment on QubesOS/qubes-issues#6768 with the finding and both options, no code.

## Trade-offs

G makes the dialog visible again for every dom0 window that asks to stay above others, with what the daemon already has, and nothing changes while no such window is active. It holds for popups mapped after the dialog in every case, and for popups mapped before it only while the qube's daemon handles events (fact 1). P is complete for the confirmation dialogs but adds a dependency to a package every qube installs, and puts stacking code into a toolkit program. C costs the maintainers a design round while users stay unprotected.

## What the maintainers would prefer

- QubesOS/qubes-issues#6768, DemiMarie's report: "We should ensure that trusted menus cannot be covered by untrusted windows", "This subsumes the existing protection against overlaying the screensaver". Her plan there (13 Jul 2021): forbid qube windows from overlaying GUI qube windows "that are of state `_NET_WM_STATE_ABOVE`". marmarek (31 Jul 2021): "Generally, I think it is a good idea, we do similar thing already to avoid popping above a screen locker." https://github.com/QubesOS/qubes-issues/issues/6768 This is G, in the locker code.
- marmarek on QubesOS/qubes-issues#7085 (28 Nov 2021): "I don't want this check to be too complex, or too slow to compute". https://github.com/QubesOS/qubes-issues/issues/7085 So only the active window is looked up, not the client inside every frame.
- marmarek on QubesOS/qubes-issues#4705 (11 Nov 2020): "I would very much welcome a patch that do any of the above, _and do not break legitimate applications_." https://github.com/QubesOS/qubes-issues/issues/4705 Hence the must-keep list.
- marmarek on QubesOS/qubes-issues#1166 (4 Sep 2015), about the focus delay: "this is significant degradation of user experience". https://github.com/QubesOS/qubes-issues/issues/1166 So the keyboard flow of the dialog stays.
- marmarek on QubesOS/qubes-core-qrexec#232: "No, I won't accept qrexec-client linked with libsystemd." https://github.com/QubesOS/qubes-core-qrexec/pull/232 A new dependency for P would need his request first.
- A PR based on another open PR is accepted: QubesOS/qubes-core-qrexec#204 was based on #203 ("Depends on #203"); both were merged in May 2025.

## Choice before the council

G, as one `xside:` commit on the head of #201 (`deb2196a`), in a PR that says it is based on #201 and references QubesOS/qubes-issues#6768 without `Fixes`. The PR text states the limit of fact 1 in one sentence and names P as what would close it. If the council finds that G with this limit isn't worth a PR, the result is C.

## Owner note (C1.2)

- Owner: `restack_windows()` decides where a popup goes; `should_keep_on_top()` names the lockers; `handle_map()` is the only caller and has the only `XRaiseWindow()`.
- Reused: the locker path itself, `_QUBES_VMNAME` (set by `mkwindow()` on every VM window), `list_for_each()` over `wid2windowdata`, the root `PropertyNotify` branch, the BadWindow rule of 2de2bd8.
- Siblings: screen lockers are override-redirect windows that raise themselves and are found by `WM_CLASS`; the work area is read from root properties when they change.
- Places this patch will change: `Ghandles` and `intern_global_atoms()` (two atoms), one new lookup function, `restack_windows()`, the root branch of `process_xevent_propertynotify()`, `process_xevent()`, `x11_error_handler()`.

## Must keep working (C1.5), each checked on #201 alone and with the commit

1. A dialog without a popup confirms with Enter after one second and denies with Escape.
2. A menu shows above its own window, also when its window is mapped a second time (QubesOS/qubes-issues#9935, commit 3a59811).
3. A popup shows above a focused dom0 window that didn't ask to stay above others.
4. A popup shows above the qube's own window that the user made "always on top".
5. A popup that was moved under the dialog is above its own window after the dialog closes; two popups keep their order.
6. The screen-locker guard of #201 still holds.
7. `qubes-guid` keeps running when the dialog closes during the lookup.

## Test plan

Bare-metal Qubes OS 4.3.2, KSM off, dom0 Xfce, under the host's locks. RPMs built from #201 and from #201 plus the commit (main, 4.4.0); stock 4.3.20 as installed. A test qube maps a 620x330 popup over the screen centre in three orders: a new window after the dialog has the focus, a window created earlier and mapped after it, and before the dialog. The share of the dialog covered by the qube's windows is sampled every 50 ms from the moment the dialog has the focus until Enter is pressed 1.5 s later, with whole-screen screenshots. Arms: stock, #201, the commit, #201 again. Then the must-keep list. Then the "before" order while the qube keeps mapping and unmapping small popups, with and without the change to root events, to decide whether that hunk stays. Not run with the patch: i3, AwesomeWM, KDE and a GUI domain; the PR says so.
