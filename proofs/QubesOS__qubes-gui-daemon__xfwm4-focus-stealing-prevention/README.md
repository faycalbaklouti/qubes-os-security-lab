# Xfce in dom0: new qube windows get past focus stealing prevention

Xfce's window manager has an opt-in setting, "Activate focus stealing prevention", that should stop a new window from taking the keyboard focus while the user works in another one. It didn't stop a new window of a qube in three cases on Qubes OS 4.3.2. In the first, the qube hadn't had a click or key press yet. In the second, the user worked in the second window of another qube. In the third, that other qube had closed one of its windows. Each case took the focus in 5 of 5 trials on each of two bare-metal machines. In the one trial that checked, a key typed after the new window appeared reached the qube.

The setting is off by default, so every new window gets the focus by design. The [audit notes][notes] therefore rate this `bug:low`, not a security issue.

## Results

In the second run, the user clicked a window and typed a key before each trial. One second later the attacker qube (red label) mapped an ordinary window, and the test recorded which window had the focus. The vault qube (black label) had one or two windows open. The first run tested the same cases with its own scripts.

| Setting and case | First run | Second run |
|---|---|---|
| Prevention off (the default), the user in a dom0 terminal | 5 of 5 took the focus | 2 of 2 |
| Prevention on, the attacker qube has had no click or key yet, the user in a dom0 terminal | 5 of 5 | 5 of 5 |
| Prevention on, the attacker qube was clicked once before, the user in a dom0 terminal (control) | 0 of 5 | 0 of 5 |
| Prevention on, the vault qube has two windows, the user in the second | 5 of 5 | 5 of 5 |
| Prevention on, the same, the user in the first (control) | 0 of 5 | 0 of 5 |
| Prevention on, the same, the user in a dom0 terminal (control) | not run | 0 of 3 |
| Prevention on, the vault qube closed one of its two windows, the user in the other | 5 of 5 | 5 of 5 |
| Prevention on, after the close, a key typed after the new window appeared | not run | 1 of 1, and the key reached the attacker qube |
| Prevention on, the attacker qube has had no click yet, a qrexec prompt has the focus | 0 of 3 | not run |

In 31 of 31 trials of the second run, the user's window was active just before the new window appeared. In the key trial, the probe in the attacker qube logged key 113, the `q` typed for the vault window. That trial is in `recheck/results.json`. The prompt row held because xfwm4 doesn't move the focus from a window that stays above others to a normal window.

## Why it happens

| What happens | Code |
|---|---|
| The GUI daemon makes one input-only window for each qube. | [`mkghandles()`][gd-timewin] in `xside.c` |
| Every window of that qube names it as its `_NET_WM_USER_TIME_WINDOW`. | [`mkwindow()`][gd-mkwindow] |
| The daemon writes the user time there only when the user presses a key or a button in the qube. | [`update_wm_user_time()`][gd-update], from the [key][gd-key] and [button][gd-button] handlers |
| When that time changes, xfwm4 updates the cached time of only the first of the qube's windows. | [`myDisplayGetClientFromWindow()`][xf-get] in xfwm4 4.18.0 |
| When any window of the qube closes, xfwm4 stops reading the time for all of them. | [`clientRemoveUserTimeWin()`][xf-remove], called from [`clientUnframe()`][xf-unframe] |
| With prevention on, xfwm4 compares the new window's time with the cached time of the focused window. It skips the check when the new window has no time. | [`clientFocusNew()`][xf-focus] |

So the focused window loses the comparison when its cached time is stale, as in the two-window and closed-window rows. A qube that has had no click or key yet has no user time, so its new window gets the focus without a check. The shared window came with commit [0931476][gd-0931476] of 2021, "Avoid rogue screen locking", for [qubes-issues#3727][i3727]. The code is the same in the tested 4.3.20 and on `main` at [cd07ead][gd-main]. Qubes' own xfwm4 patches don't change these xfwm4 functions.

The [audit notes][notes-fix] explain the design choice a fix needs.

## Default settings

With prevention off, a new qube window took the focus from every window tried. Results are from the first run unless marked otherwise.

| Window that had the focus | The new qube window took the focus |
|---|---|
| dom0 terminal | 5 of 5 (second run: 2 of 2) |
| a window of the vault qube | 5 of 5 |
| Qube Manager | 3 of 3 |
| Qubes Global Config | 3 of 3, in each of two rounds |
| qrexec prompt | 3 of 3; the prompt stayed on top but lost the keyboard focus |
| Qubes App Menu | 3 of 3, and the menu closed |

Dialog, utility, splash, notification, menu, toolbar and dock windows from the qube all took the focus. A qube window that was unmapped and mapped again took it in 3 of 3 trials. So did a popup too large for the screen, which the daemon turns into a normal window (1 of 1). With `focus_new` off, a new window took the focus in 0 of 3 trials but still opened above the dom0 terminal in 3 of 3. The App Menu in these trials ran the shipped `qubes_menu` code as a second instance, started by the first run's wrapper.

This default is tracked in the open [qubes-issues#9767][i9767]. In [xfwm4 PR #20][pr20], marmarek [explained][pr20-marmarek] that a new window gets the focus by default and that changing this is a UX problem.

The first run also reported that `xfwm4.xml` in xfce4-settings-qubes names the wrong channel, `xfwm`. That has no effect: xfconfd takes the channel from the file name and only checks that a `name` attribute is present ([xfconf 4.18.3][xfconf]).

## Tray icon click

The attacker qube showed a GTK status icon in the Xfce panel. In each trial the dom0 terminal had the focus, and the user clicked the icon and pressed F12 a quarter of a second later. After the click, the X keyboard focus was on the qube's 22x22 icon window in 4 of 5 trials, and xfwm4 didn't show that window as active. The 4 trials were 2 of 2 with prevention off, 1 of 2 with it on, and 1 of 1 with `focus_new` off as well. In 3 of the 5 trials, the qube's tray program logged the F12 key.

Only the first run's third attempt got the icon into the panel. The first two gave no result, because the icon window was off screen or not found. This is the open [qubes-issues#10206][i10206], reported there for i3. On 16 December Atrate [pointed][i10206-atrate] at the daemon code that gives the focus to a clicked tray icon ([`xside.c` lines 2000-2005][gd-tray]).

## Popups over the App Menu and the devices menu

A popup from the attacker qube, mapped below the top panel, appeared above the open App Menu. The menu kept the keyboard focus and stayed mapped under it (`first-run/raw-logs/live_wm_audit_appmenu.json`). A popup also appeared above the open menu of the devices widget, in two runs (`live_wm_audit_part3.json`, `live_wm_audit_part4.json`). The top panel stayed clear, because the daemon moves popups below it. The open feature request [qubes-issues#6768][i6768], "Forbid qube windows from overlaying trusted menus", covers this case. [Advisory 91][adv91-workaround] has a workaround that turns a qube's popups into normal windows.

## Checks that held up

Only the first run performed these checks, once each.

| What the qube tried | Result |
|---|---|
| asking to activate its window (`_NET_ACTIVE_WINDOW`), 3 ways | focus stayed in dom0 in 3 of 3 |
| writing its own user time, zero or far in the future | the daemon didn't pass it on, and the qube's user time in dom0 stayed the same |
| taking the focus through window manager hints or the urgency flag | the daemon doesn't forward these hints; the focus stayed in dom0 |
| asking to be modal, above others, fullscreen, or to demand attention | focus stayed in dom0 in 4 of 4; fullscreen became maximized |
| raising its window over dom0 by a configure request, alone and with a move | the window stayed below the dom0 terminal in 2 of 2 |
| making a window transient for a dom0 window | the daemon dropped the hint (`WM_TRANSIENT_FOR` was 0 in dom0) |
| a client leader or the window class of the dom0 screen locker | the leader wasn't forwarded, and the class got the qube's name as a prefix |
| a popup over the top panel | moved below the panel, to y=31 |
| a transparent, shaped or zero-opacity popup | dom0 got an opaque 24-bit window with no shape and no opacity value |
| a 1x1 popup that the user clicked | the qube got the click; the dom0 terminal kept the keyboard focus |
| new windows while the Xfce screensaver locked the screen | no window got the focus, and no popup appeared above the locker |

One observation about pointer events went to the Xorg and X11 track of the audit and isn't described here. The [audit notes][notes] list that track's results.

## Setup

| | First run | Second run |
|---|---|---|
| Machine | bare-metal Intel machine, `host-a` in the logs, boot ID `7824a2b8-eb42-41a8-83e8-a7c58072aefd` | another bare-metal Intel machine, boot ID `e9a577f1-113b-43c8-89f9-a1968ce39ff8` |
| KSM | off (`/sys/kernel/mm/ksm/run` was 0) | off |
| Test qubes | an attacker qube and a vault qube | an attacker qube (red) and a vault qube (black), from `fedora-44-xfce`, without network |

Test qube names in the logs and scripts end in `-att` and `-vault`. KSM merges identical memory pages and can change timing, so both machines had it off.

| Package in dom0 | First run | Second run |
|---|---|---|
| `qubes-gui-daemon` | 4.3.20-1.fc41 | 4.3.20-1.fc41 |
| `xfwm4` | 4.18.0-4.fc41 | 4.18.0-4.fc41 |
| `xfce4-settings-qubes` | 4.2.5-1.fc41 | 4.2.5-1.fc41 |
| `qubes-desktop-linux-menu` | 1.2.11-1.fc41 | not recorded |
| `qubes-desktop-linux-manager` | 4.3.26-1.fc41 | not recorded |
| `qubes-manager` | 4.3.25-1.fc41 | not recorded |
| `qubes-core-qrexec-dom0` | 4.3.15-1.fc41 | not recorded |
| `xfce4-screensaver` | 4.18.4-5.fc41 | not recorded |

Both machines ran Qubes OS 4.3.2 with Xfce in dom0 and the user's real X session on `:0`. `xdotool` in dom0 simulated the user's clicks and keys. Both runs put the xfwm4 settings back afterwards. The second run also removed its qubes and ended with `rpm -V` clean for the three packages above.

## How to reproduce

1. On Qubes OS 4.3 with Xfce in dom0, install `xdotool` in dom0. Copy the second run's driver and probe, `recheck/drive.py` and `recheck/probe.py`, into one folder there.
2. Run `python3 drive.py > drive.log 2>&1` as root while the user is logged in. The script creates the two test qubes from `fedora-44-xfce`, runs the series of the table, puts the xfwm4 settings back and removes the qubes.
3. Read `results.json` next to it. Each trial lists the active and focused window before and after the map, and the probe's log from the qube.

The first run's scripts are in `first-run/scripts/`. They expect the two test qubes to exist already, and `guest_wm_probe.py` and `guest_tray_probe.py` run in the attacker qube.

## Not covered

- i3, AwesomeWM and KWin. The first run read their source: i3 and AwesomeWM also give the focus to new windows by default, and KWin's default level of focus stealing prevention limits it in part. Nobody tested them live or read that source a second time.
- The tray icon, popup and "held up" checks ran in the first run only.
- Whether [qubes-issues#8672][i8672] has the same cause as the no-click case. There, tray menus of sys-whonix close under focus stealing prevention until a window of that qube opens. The second run thinks it might, but didn't test it.
- A fix. None was written or tested.
- Wayland, a GUI domain, and other Qubes OS or Xfce versions.

## Files

| Path | Contents |
|---|---|
| `first-run/raw-logs/live_wm_audit_results.json` | the prevention series without a click, after a click and after a close; the default settings against five windows; the window protocol checks; popups, the first tray attempt and the lock screen |
| `first-run/raw-logs/live_wm_audit_part2.json` | the two-window series; the qrexec prompt with prevention on; `focus_new` off; Global Config; the second tray attempt |
| `first-run/raw-logs/live_wm_audit_part3.json` | the tray icon trials; the App Menu and Global Config again; a popup over the devices menu |
| `first-run/raw-logs/live_wm_audit_part4.json` | popups over the App Menu and the devices menu |
| `first-run/raw-logs/live_wm_audit_appmenu.json` | the App Menu trials and the popup over it |
| `first-run/scripts/` | the dom0 scripts that wrote those files, and the two scripts that run in the qube |
| `recheck/drive.py`, `recheck/probe.py` | the second run's dom0 driver and the probe it starts in the qube |
| `recheck/drive.log`, `recheck/results.json` | the second run's log and every trial |
| `recheck/source-excerpts.txt` | the qubes-gui-daemon, xfwm4 and xfconf source the second run read |

The files are as they ran, with two kinds of change. In paths, the run folder names of the lab became `wm-first-run` and `wm-recheck`. The host name of the first machine became `host-a`.

[notes]: ../../docs/audits/input-diversion-2026-12-18.md
[notes-fix]: ../../docs/audits/input-diversion-2026-12-18.md#the-fix-needs-a-design-choice
[adv91-workaround]: ../../advisories/02-outside-threat-model-worth-fixing/91-MEDIUM-qube-popup-hides-focused-qrexec-prompt.md#workaround
[gd-timewin]: https://github.com/QubesOS/qubes-gui-daemon/blob/cd07eadd039f2108985020fb8c28769a92d650f3/gui-daemon/xside.c#L775-L794
[gd-mkwindow]: https://github.com/QubesOS/qubes-gui-daemon/blob/cd07eadd039f2108985020fb8c28769a92d650f3/gui-daemon/xside.c#L385-L389
[gd-update]: https://github.com/QubesOS/qubes-gui-daemon/blob/cd07eadd039f2108985020fb8c28769a92d650f3/gui-daemon/xside.c#L1924-L1932
[gd-key]: https://github.com/QubesOS/qubes-gui-daemon/blob/cd07eadd039f2108985020fb8c28769a92d650f3/gui-daemon/xside.c#L1942
[gd-button]: https://github.com/QubesOS/qubes-gui-daemon/blob/cd07eadd039f2108985020fb8c28769a92d650f3/gui-daemon/xside.c#L1984
[gd-tray]: https://github.com/QubesOS/qubes-gui-daemon/blob/cd07eadd039f2108985020fb8c28769a92d650f3/gui-daemon/xside.c#L2000-L2005
[gd-0931476]: https://github.com/QubesOS/qubes-gui-daemon/commit/093147603e1663e9a30f25bfb3c88c885c0f99b7
[gd-main]: https://github.com/QubesOS/qubes-gui-daemon/tree/cd07eadd039f2108985020fb8c28769a92d650f3
[xf-get]: https://github.com/xfce-mirror/xfwm4/blob/xfwm4-4.18.0/src/display.c#L553-L571
[xf-remove]: https://github.com/xfce-mirror/xfwm4/blob/xfwm4-4.18.0/src/netwm.c#L1619-L1638
[xf-unframe]: https://github.com/xfce-mirror/xfwm4/blob/xfwm4-4.18.0/src/client.c#L2086
[xf-focus]: https://github.com/xfce-mirror/xfwm4/blob/xfwm4-4.18.0/src/focus.c#L193-L203
[xfconf]: https://github.com/xfce-mirror/xfconf/blob/xfconf-4.18.3/xfconfd/xfconf-backend-perchannel-xml.c#L1028-L1065
[i3727]: https://github.com/QubesOS/qubes-issues/issues/3727
[i6768]: https://github.com/QubesOS/qubes-issues/issues/6768
[i8672]: https://github.com/QubesOS/qubes-issues/issues/8672
[i9767]: https://github.com/QubesOS/qubes-issues/issues/9767
[i10206]: https://github.com/QubesOS/qubes-issues/issues/10206
[i10206-atrate]: https://github.com/QubesOS/qubes-issues/issues/10206#issuecomment-7769708522
[pr20]: https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4/pull/20
[pr20-marmarek]: https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4/pull/20#issuecomment-2671675676

Models used: first run by Gemini 4 Neon, with Gemini 4 Carbon for some script drafts, second run and source review by Claude Opus 5.5, this page by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
