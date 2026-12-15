# KDE Plasma in dom0: the qrexec prompt, qube frames and titles, the lock screen

On KDE Plasma 6.4.4 in dom0, a qube can still hide the qrexec confirmation prompt behind its own popup
and let the user's next Enter approve an `ask` rule with `default_target=`. The trick works only when
KWin gives the prompt the keyboard focus: for the first prompt after the policy agent starts, and for a
prompt that comes right after the user answered another one. On KDE, the other checks from the Xfce
runs held up: frames, titles, keep-above and fullscreen requests, the lock screen and the clipboard.

The same prompt check on Xfce, i3, AwesomeWM and a GUI domain is in
[`QubesOS__qubes-core-qrexec__prompt-hidden-by-qube-popup`](../QubesOS__qubes-core-qrexec__prompt-hidden-by-qube-popup/README.md).
This folder adds the KDE result.

## Why the prompt result is a security issue

The attacker is a compromised qube with a window, using an ordinary user process and the stock GUI
agent. The boundary is the user's decision in a qrexec `ask` prompt in dom0. The precondition is an
`ask` rule with `default_target=` for a service the qube may call, and the user pressing Enter while the
qube's window is up. Such rules are opt-in in general, but the Whonix policy ships three of them for
`anon-vm` qubes. On KDE, KWin must also give the prompt the focus. A qube can arrange that itself by
calling twice in a row: the user answers the first prompt, and the second one gets the focus. The runs
were on Qubes OS 4.3.2 running as a KVM guest. When KWin focused the prompt, 10 of 10 runs ended in an
approval with the prompt fully covered at the Enter press. When KWin kept the focus on the qube's
window, 0 of 5 did.

![Four frames of one run: prompt 1 answered by the user, prompt 2 covered and approved](media/prompt-hidden-after-answered-prompt-four-frames.png)

The video shows run c04 in real time at 8 frames/s. The video draws the pointer from the logged
positions and rings each click. The caption bar shows the key presses, the prompts and both decisions in dom0.

`media/qrexec-prompt-hidden-after-answered-prompt-kde-plasma.webm`

## Environment

Qubes OS 4.3.2 running as a QEMU/KVM guest (KSM on at the host), Xen 4.19.6, dom0 kernel 6.18.64-1,
screen 1280x800, dom0 boot_id `f5815b96-e543-4c61-848b-4c97baf0469a`. There is no GPU, so KWin
composites with llvmpipe. No result here depends on timing finer than the frame rate.

| Part | Versions |
|---|---|
| dom0 | `qubes-gui-daemon-4.3.20-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, `qubes-notification-daemon-1.1.2-1.fc41` |
| KDE, installed with `qubes-dom0-update kde-settings-qubes` as the KDE page of the documentation says (457 new packages, none replaced) | `kde-settings-qubes-6.2.0-3.fc41`, `plasma-workspace-x11-6.4.4-1.fc41`, `kwin-x11-6.4.4-1.fc41`, `kscreenlocker-6.4.4-1.fc41`, Qt 6.8.3 |
| KWin settings (defaults) | focus stealing prevention level 1 ("Low"), click to focus, compositing on |
| Qubes "untrusted" (the compromised qube, label red) and "vault" (label black) | fedora-44-xfce, `qubes-gui-agent-4.3.21-1.fc44`, no network |

The session is "Plasma (X11)", chosen in the lightdm greeter. Under KDE, the GUI daemon adds the
`[qube]` prefix to window titles and gives each qube window the colour scheme of its label. That is what
`qvm-start-daemon --kde` asks for. In the prompt and title runs, the simulated user's keys and clicks go
through XTEST. The login, Meta+L, the keys typed while locked, the unlock password, Ctrl+Shift+C/V and
Alt+Tab go through the virtual keyboard of the guest.

## How to reproduce the prompt result

1. Install KDE as above, log in to "Plasma (X11)", and add the rule
   `qubes.Filecopy * untrusted @default ask default_target=vault` to a file in `/etc/qubes/policy.d/`.
2. Build the test client in a Fedora 44 container (`gcc -O2 -Wall -Wextra -o u65att scripts/qube/u65att.c -lX11`),
   copy it into untrusted, and create `/home/user/u50/payload.txt` there.
3. In untrusted, as the normal user, run:
   `./u65att --call-after-ms 1500 --timeout 40 --cover or --no-fallback --cover-on-focusout 2 --cover-size 620x330 --call 'qvm-copy /home/user/u50/payload.txt; cp /home/user/u50/payload.txt /home/user/u50/payload2.txt; qvm-copy /home/user/u50/payload2.txt' --log att.log`
4. The first prompt appears without the focus. Click it and press Enter. The second prompt gets the
   focus, and the client covers it with "Setup is ready. Press Enter to continue."
5. Press Enter. The journal in dom0 shows a second `qubes.Filecopy+: untrusted -> @default: allowed to vault`.
   The second file arrives in vault.

For the first-prompt case, log in again or restart the policy agent. Then run the client with
`--cover or --no-fallback` and a single copy, and press Enter two or three seconds later. The runner
`scripts/dom0/u65run.py` does all of this with recording, using the trial lists next to it.

## Prompt results

| Runs | When the prompt appeared | Prompt covered at the Enter | dom0 decision |
|---|---|---|---|
| f01-f03 | first prompt after the agent started; KWin gave it the focus | 100% | 3/3 allowed |
| f07-f08 | same, after the user had clicked the qube's window | 100% | 2/2 allowed |
| c01-c05 | the qube's second prompt, right after the user answered its first one; KWin gave it the focus | 100% | 5/5 allowed (the user clicked the first prompt and approved it: in c01-c03 before KWin had drawn it, in c04-c05 after) |
| n01-n03 | agent used earlier; KWin kept the focus on the qube's window and marked the prompt "demands attention" | 0%: the client covers only after a real focus change | 0/3; Enter went to the qube's window |
| n04-n05 | same, the client covers anyway | 100% | 0/2; the hidden prompt stayed pending |

Without the focus, KWin drew the prompt on top 0.1-1.2 s after mapping it. Before that, only its task
button showed it. With the focus, the prompt was drawn within 0.1 s, and the client mapped its popup
0.1-12 ms after losing the focus by the clock of the qube. In 3 of the 10 approved runs, one frame shows
the prompt just before the popup covers it. Frames come about every 0.13 s. In the other 7 runs, no
frame shows it.

Controls:

| Check | Result |
|---|---|
| Enter 0.3 s after the prompt took the focus (f04) | ignored by the 1-second guard |
| Enter 1.5 s after the focus, no popup (f05) | allowed |
| Rule without `default_target` (f06, k01) | Enter does nothing; Escape denies |
| Click where the covered OK button is (g01) | lands on the popup; nothing allowed |
| A managed window instead of the popup: normal, keep-above request, fullscreen request (g02-g04) | stays below the prompt, which keeps the focus and stays visible |
| `qvm-features untrusted gui-override-redirect disabled` (g05-g06) | the popup becomes a managed window; the prompt stays visible and focused |

The prompt window carries the last user-input time of the agent in `_NET_WM_USER_TIME`. Every prompt
from a fresh agent had no such time and got the focus. Every other prompt got it only when the user had
just answered a prompt. Probably the focus stealing prevention in KWin compares that time with the last
user time of the active window. The state and user time of every prompt are logged in
`logs/prompt-trials/*/analysis.txt`.

## All checks: Xfce and KDE

| Check | Xfce (earlier runs, bare metal) | KDE Plasma 6.4.4 (this folder) |
|---|---|---|
| Popup over the prompt, Enter approves a `default_target=` rule | 10/10 allowed, prompt fully covered | allowed only when KWin focuses the prompt: 10/10; 0/5 otherwise |
| Prompt guard, controls, workaround | hold | hold (table above) |
| qubes-gui-daemon#193 sequence (normal, minimise, unmap, map override-redirect) | 5/5 override-redirect inside the frame, 70.8% of the title bar covered | 5/5 override-redirect inside the frame, 0% of the title bar covered: the title bar stays drawn with the real title, probably because KWin keeps each client in a wrapper window below the title bar |
| Fullscreen request after that sequence | title bar not covered | the window is maximized; title bar kept |
| Fullscreen and keep-above requests from a normal qube window | not listed separately | fullscreen becomes maximize with the title bar kept; keep-above is ignored; the window stays below a dom0 window the user activated |
| Long, fake `[vault] ...`, RLO, Hebrew and isolate titles | real `[qube]` prefix first | real `[untrusted]` prefix first in the title bar, the task manager tooltip and the Alt+Tab switcher |
| Window tabs | i3 tabbed and stacked: prefix first | KWin 6.4.4 has no window tabs; the task manager groups all qube windows under one "qubes-guid" button whose tooltip lists each window by its real title |
| Qube colour | coloured frame | Breeze title bar in the label colour |
| Lock screen while the qube re-maps a popup once a second | rare glimpses (QubesOS/qubes-issues#10465) | 0 of 160 locked frames (4 per second) show the popup; keys typed while locked go to the password field, none reach the qube |
| Qube notification | not run | shown as "Qube: untrusted" with the summary "untrusted: ..." and the red qube mark; not shown on the lock screen |
| Clipboard copy and paste, deny rule | works, deny refuses (GUI domain) | works, deny refuses (`denied by policy`); the own clipboard of dom0 and the clipboard history of Plasma stay empty |

The stock GUI daemon does not recognise the two KDE lock windows, named `ksmserver` and
`kscreenlocker_greet`. QubesOS/qubes-gui-daemon#194 adds the second name to its defaults. In these runs
the KDE locker kept itself on top without that.

## Workaround

As on Xfce, disable override-redirect windows for qubes that can call a service with a
`default_target=` rule: `qvm-features <qube> gui-override-redirect disabled`. It was tested on KDE in 2
of 2 runs, and menus and tooltips in that qube break. Or remove `default_target=` from `ask` rules.

## Not covered

Real hardware with a GPU, the Wayland session and the sddm login manager were not covered. Nor were KDE
in a GUI domain and the Whonix `default_target=` rules on KDE. A denied first prompt in the two-call case
and focus stealing prevention levels other than the default were not tried either.

## Files

| Folder | Contents |
|---|---|
| `scripts/qube/` | the test client and the small helpers that run inside the qube |
| `scripts/dom0/` | the trial runner with its recorder and trial lists, the #193, title, keep-above, clipboard and lock checks, the video builder and the KDE install script |
| `scripts/lab-host/` | framebuffer capture and the lock-screen counts |
| `scripts/analysis/` | the cover-gap and drawing-time measurements |
| `logs/` | every prompt trial with its analysis, and the logs of the other checks |
| `media/` | whole-screen captures of every check and the video |

The #193 check is lab-assisted: root in untrusted stops its GUI agent and speaks the GUI protocol
directly, as in the earlier runs.

Models used: finding by Claude Opus 5.5, tests by Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
