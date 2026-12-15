# KDE Plasma in dom0: what was checked and held up, or matched known items

All runs are on Qubes OS 4.3.2 running as a KVM guest, dom0 boot_id
`f5815b96-e543-4c61-848b-4c97baf0469a`, with KDE installed as the KDE documentation page says. The
versions, the settings changed for the test and the run list are in NOTES.md. The test qube `untrusted`
(label red) plays the compromised qube. The qube `vault` (label black) is the target. Both are
fedora-44-xfce qubes without network. Evidence paths are relative to this folder. The code references are
in the table at the end.

## The qrexec prompt

Held on KDE:

| Check | Result | Evidence |
|---|---|---|
| Enter 0.3 s after the prompt took the focus | ignored by the 1-second guard | `evidence/runs/20261215T041328Z/f04-*/` |
| Enter 1.5 s after the focus, no popup | allowed (a visible prompt) | `f05-*` in the same run |
| Rule without `default_target` | Enter does nothing, Escape denies | `f06-*`, and `k01-*` in `20261215T040238Z` |
| Click where the covered OK button is | the click lands on the popup, nothing allowed | `evidence/runs/20261215T042618Z/g01-*` |
| A managed window from the qube instead of the popup: normal, keep-above request, fullscreen request | stays below the prompt, which keeps the focus and stays visible, 0% covered | `g02-*`, `g03-*`, `g04-*` |
| Workaround `gui-override-redirect disabled` | the popup becomes a managed window, and the prompt stays visible and focused, 2/2 | `g05-*`, `g06-*` |

Differs from Xfce: approvals of a covered prompt depend on KWin giving it the focus, see
`finding-01/report.md`. When KWin withholds the focus, it raises the prompt marked "demands attention"
and draws it 0.1-1.2 s later. Enter and Escape then go to the qube window (n01-n05). The state and user
time of every prompt are in the `analysis.txt` of each run.

## qubes-gui-daemon#193 sequence on KWin

The sequence ran through the lab-assisted protocol harness in `untrusted`: normal window, minimise,
unmap, map override-redirect, configure to 0,0, and a fullscreen request. qubes-guid was started the
way the KDE session starts it. In 5 of 5 trials the window ended override-redirect inside the KWin frame,
and in 5 of 5 the 28-pixel title band held no pixel of the qube's content
(`evidence/dom0/t42-kwin/t42-193-kwin.log`). The band kept the Breeze title bar. Its pixels were mostly
RGB 204,0,0 before the sequence and mostly the inactive RGB 102,0,0 after it. The four captures are in
`evidence/dom0/t42-kwin/shots/`.

The root position of the client equals that of the frame, yet nothing of it shows above the client area. Probably
KWin keeps each client inside a wrapper window below the title bar. On Xfce, the same sequence covered
70.8% of the title bar (open PR QubesOS/qubes-gui-daemon#193, QubesOS/qubes-issues#11351). After the
fullscreen request the window is maximized, and its title band again holds no qube content.

## Fullscreen and keep-above requests

Held. A qube window set the keep-above state before mapping, then asked for keep-above and fullscreen
with client messages. The log is `logs/keep-above-and-fullscreen.log` in the proof folder.

| Step | Window state in dom0 | Stacking |
|---|---|---|
| mapped with the keep-above state set | focused, no keep-above | top, then below a dom0 xterm the user activated |
| keep-above client message | no keep-above | still below the xterm |
| fullscreen client message | maximized, frame 1280x756 with the title bar | still below the xterm |

The GUI protocol carries only the fullscreen, demands-attention and minimise flags. With fullscreen not
allowed, which is the default, qubes-guid turns a fullscreen request into a maximize request.

## Titles

Held, with default settings and with the opt-in UTF-8 titles. The real `[untrusted]` prefix comes first
in the KWin title bar, the task manager tooltip and the Alt+Tab switcher. That holds for a 252-character
title, for `[vault] Online banking`, and for RLO, Hebrew and isolate titles. KWin elides long titles in
the middle. The tooltip and the switcher elide at the end. The RLO reverses only the text after the
prefix, and only in the tooltip. The captures are `media/titles-*` in the proof folder.

The prefix comes from the `-T` option of qubes-guid. `qvm-start-daemon --kde` passes it, and the KDE
autostart entry runs the daemon with `--kde`. The plain autostart entry is not shown in KDE.

## Window tabs and the task manager

KWin 6.4.4 has no window tabs. Its libraries and binary contain no tab-group strings, only the Alt+Tab
switcher. The icons-only task manager groups the windows of all qubes under one button titled
"qubes-guid", because every qube window carries the process ID of a qubes-guid process. The tooltip lists
each window by its real `[qube]` title with the label-coloured icon. This is a UI observation with no
boundary crossed. QubesOS/qubes-issues#375 asked for grouping by qube and is closed. The related #6662
is open. No item.

## Qube colour

The Breeze title bar takes the label colour. A red qube's bar is RGB 204,0,0 when active and RGB
102,0,0 when inactive. A black qube's bar is black. qubes-guid points each window at the colour scheme of its
label, which `qubes-generate-color-palette` writes at login. A dom0 window keeps the plain Breeze title
bar and has no prefix.

## Lock screen

Held in these runs, and the remaining gap is a known open item. `untrusted` re-mapped a green
override-redirect popup once a second during the lock. None of 160 locked frames had any pixel of it
(QMP framebuffer, 4 per second for 40 s, `evidence/labhost/lock-frames/green.tsv`). No frame differed from
a reference frame below the clock. Three keys typed over the virtual keyboard while locked went into the
password field, which showed three dots. The popup logged 0 keys (`evidence/lock-run-2.txt`). Unlocking
with the password worked.

The KDE locker on X11 is two full-screen override-redirect windows at the top of the stack, with the
WM_CLASS names `ksmserver` and `kscreenlocker_greet`. Stock qubes-guid keeps new override-redirect
windows below a screensaver only if its name is on a list. The default list holds only `xscreensaver`.
So qubes-guid does not recognise the KDE locker, and the result above comes from the locker restacking
itself. QubesOS/qubes-gui-daemon#194 (open, not ours) adds `kscreenlocker_greet`, for
QubesOS/qubes-issues#10124. No item.

Plasma locked the screen by itself after 5 idle minutes, the default, and turned the display off first.

## Notifications

Held. A notification from `untrusted` goes through the Qubes notification proxy, which is active in the
fedora-44 qubes. Plasma shows it with the header "Qube: untrusted", the summary
"untrusted: Qubes Update" and the red qube mark (`media/qube-notification-in-plasma.png`). The proxy
sets the prefix and the app name, and it escapes body markup when the server accepts markup. The same
notification sent while locked did not appear, in the clock view or in the greeter.

## Clipboard

Held. Ctrl+Shift+C in the black qube and Ctrl+Shift+V in the red one, typed over the virtual keyboard,
moved the test secret. The dom0 clipboard file was emptied after the paste. The Qubes clipboard widget
announced both steps in Plasma notifications. With a deny rule for pastes from the black qube to the red one,
the paste was refused by policy and the red qube kept the old value. The X clipboard of dom0 had no owner,
and the Plasma clipboard history was empty (`logs/clipboard.log`). A refused paste gives no notice. Only
the journal records it.

## Tray

The sys-net network icon shows in the Plasma tray through `xembedsniproxy`, tinted red
(`media/kde-qube-windows-red-black-and-dom0.png`). Not examined further.

## Not covered

- Real hardware with a GPU, the Wayland session, and sddm as the login manager.
- KDE in a GUI domain, and sys-gui-gpu.
- The Whonix `default_target=` rules on KDE.
- A denied first prompt in the two-call case.
- KWin focus stealing prevention levels other than the default (1).
- The popup mapped before the call, which the Xfce runs had.

## Code references

| Claim | File and lines | Commit |
|---|---|---|
| The GUI protocol accepts only the fullscreen, demands-attention and minimise flags | `qubes-gui-daemon` `gui-daemon/xside.c` 3615-3624 | `4d8c2519` |
| Fullscreen becomes maximize when fullscreen is not allowed | same file, 3634-3655 (unmapped windows), 3689-3708 (mapped) | `4d8c2519` |
| The `[qube]` title prefix with `-T` | same file, 3474-3477 | `4d8c2519` |
| Screensaver windows are recognised by name | same file, 3728-3757 (`should_keep_on_top()`) | `4d8c2519` |
| The default screensaver list is `xscreensaver` | same file, 4894-4895 | `4d8c2519` |
| `--kde` adds `-T` and the colour scheme property | `qubes-core-admin-client` `qubesadmin/tools/qvm_start_daemon.py` 626-654 | `1b6f6908` |
| The colour schemes are written at login | `qubes-desktop-linux-kde` `qubes-generate-color-palette`, `qubes-generate-color-palette.desktop` | `1d5bd00a` |
| The notification proxy sets the prefix and app name | `qubes-notification-proxy` `src/bin/notification-proxy-server.rs` 24-27 | `b8c3dd9` |
| The notification proxy escapes body markup | same repository, `src/lib.rs` 721-741 | `b8c3dd9` |

Models used: tests and text by Claude Opus 5.5.

Written with AI assistance.
