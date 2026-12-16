# KDE Plasma in dom0: the qrexec prompt, qube title bars and titles, the lock screen

With KDE Plasma 6.4.4 on X11 in dom0, a qube's popup covered a qrexec prompt that KWin had focused, and Enter approved the call. That happened in 10 of 10 runs where KWin gave the prompt the focus, and in 0 of 5 runs where it didn't. The [advisory][adv] covers impact and workarounds. The [audit notes][notes] list all results.

![Four frames of a run: the first prompt is answered, the second gets the focus and is covered, and Enter approves it](media/prompt-hidden-after-answered-prompt-four-frames.png)

[10-second video of the same run](media/qrexec-prompt-hidden-after-answered-prompt-kde-plasma.webm) (WebM download).

## Prompt results

The test rule was `qubes.Filecopy * untrusted @default ask default_target=vault`. The test client in `untrusted` started the copy and, in the runs with a popup, mapped an override-redirect window over the prompt.

| Case | Runs | Result |
|---|---|---|
| First prompt since the policy agent started, popup over it | f01-f03, f07-f08 | 5 of 5 approved by Enter; in f07 and f08 the user had clicked the qube's window just before |
| Prompt right after the user allowed another prompt, popup over it | c01-c05 | 5 of 5 approved by Enter |
| Later prompt, focus left on the qube's window, with or without a popup | n01-n05 | 0 of 5 approved; Enter went to the qube's window |
| Prompt in view, no popup, Enter 1.5 s after the focus | f05 | approved, as intended |
| Rule without `default_target=`, Enter pressed | f06, k01 | 0 of 2 approved; the prompt waited for a choice |
| Enter 0.3 s after the focus, inside the prompt's one-second guard | f04 | not approved |
| A click on the covered OK button | g01 | the click landed on the popup; not approved |
| A normal window, a keep-above request and a fullscreen request over the prompt | g02-g04 | the prompt stayed in view, and Enter approved it in plain sight |
| `gui-override-redirect` set to `disabled` for `untrusted`, popup over the prompt | g05-g06 | the prompt stayed in view, and Enter approved it in plain sight |
| First round, in which the runner sent no key | k02-k08, k10 | no result, denied at cleanup |

The table covers all 33 runs, in five rounds under `logs/prompt-trials/`. In each of the 16 approved runs, the 10 hidden approvals and the 6 with the prompt in view, the copied file arrived in `vault`, and the dom0 journal lines of the run say `allowed to vault`. In the 10 hidden approvals, the prompt had the focus 9 to 23 ms after it was mapped, and the popup was above it 53 to 395 ms after the map (`logs/prompt-cover-gap.txt`). Seven of them have no captured frame that shows the prompt, and c03, c04 and c05 have one (`logs/prompt-draw-times.txt`).

## Setup

Qubes OS 4.3.2 ran in a QEMU/KVM virtual machine. KSM was on at the host, which can shift timing measurements such as the cover and drawing times here, and off in dom0. The system used Xen 4.19.6, dom0 kernel 6.18.64-1 and a 1280x800 screen. Without a GPU, KWin uses llvmpipe for compositing.

| Part | Versions |
|---|---|
| dom0 | `qubes-gui-daemon-4.3.20-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, `qubes-notification-daemon-1.1.2-1.fc41` |
| KDE, installed with `qubes-dom0-update kde-settings-qubes` as the Qubes KDE guide says | `kde-settings-qubes-6.2.0-3.fc41`, `plasma-workspace-x11-6.4.4-1.fc41`, `kwin-x11-6.4.4-1.fc41`, `kscreenlocker-6.4.4-1.fc41`; 457 packages added and none removed (`logs/rpmqa-added-by-kde.txt`) |
| KWin settings | the defaults: focus stealing prevention Low, click to focus, compositing on |
| Test qubes | `untrusted` (label red, the compromised qube of the test) and `vault` (label black), both on `fedora-44-xfce` with `qubes-gui-agent-4.3.21-1.fc44`, without network |

The session was "Plasma (X11)", chosen in the lightdm greeter. In the prompt and title runs, the keys and clicks of the simulated user went through XTEST in dom0. The login, Meta+L, the keys at the lock screen, the password, Ctrl+Shift+C and V, and Alt+Tab went through the virtual keyboard of the virtual machine. The lab host captured dom0's screen 8 times a second in the prompt runs and 4 times a second in the lock runs.

## How to reproduce

1. Install KDE in dom0 as above, log in to "Plasma (X11)", and add the test rule to a file in `/etc/qubes/policy.d/`.
2. Build the test client from `scripts/qube/u65att.c` against libX11 and copy it into `untrusted`.
3. In dom0, run the trial runner `scripts/dom0/u65run.py` with one of the trial lists next to it (`ktrials*.json`). It restarts the policy agent where a run needs a fresh one, sends the keys and clicks at the listed times, and records each run.
4. `scripts/dom0/u65analyse.py` writes the `analysis.txt` of a round. `scripts/analysis/covergap.py` and `drawdelay.py` measure the cover times and the drawing times.

Files in each run folder:

| File | Holds |
|---|---|
| `plan.json`, `trial.json` | the run plan |
| `result.json` | the qrexec decisions |
| `frames.tsv` | the captured frames |
| `events.jsonl`, `atspi.jsonl` | the window and accessibility events |
| `att.log` | the test client's log |
| `journal.txt` | the dom0 journal lines |
| `vault.txt` | the files that reached `vault` |

## Title bar

This check is lab-assisted. Root in `untrusted` stopped its GUI agent and spoke the GUI protocol directly, in the sequence of [qubes-gui-daemon#193][pr193]: normal, minimise, unmap, then map again with override-redirect, at 400x300 and 600x450. In 5 of 5 runs, the GUI daemon put the window in the state that #193 fixes (framed, override-redirect and mapped). But no qube pixel reached the 28-pixel Breeze title bar, which kept the label colour and the real title (`logs/193-kwin.log`). After a fullscreen request, the window was maximized and the title bar stayed. Under Xfce the same state covers the title text, as [advisory 08][adv08] shows.

![The KWin title bar with the qube window switched to override-redirect at 600x450](media/193-kwin-2-override-redirect-in-frame-600x450.png)

The X11 window tree from the second run shows why. The KWin frame holds a wrapper window 28 pixels below its top, and the X server clips the window of the qube to that wrapper.

## Window titles

With `gui-allow-utf8-titles` unset, the qube set a title with a second `[vault]` prefix and an overlong title. With it set to 1, the qube used Hebrew text, the right-to-left override U+202E and the bidi isolate U+2067 to U+2069. In the title bars, the task manager tooltip and the Alt+Tab switcher, the real `[untrusted]` prefix came first, and the override didn't reorder the text. The logs are `logs/titles-ascii.log` and `logs/titles-utf8.log`.

![Title bars with the right-to-left override, Hebrew and bidi isolate titles](media/titles-rlo-hebrew-isolate-title-bars.png)

## Keep-above and fullscreen

A qube window was mapped with the keep-above state, then asked for it again and for fullscreen. After the user activated a dom0 terminal, the qube window stayed below it at every step, and the fullscreen request only maximized it (`logs/keep-above-and-fullscreen.log`, `media/keep-above-*.png`).

## Lock screen

A small client in the qube, `scripts/qube/popper.py`, mapped and unmapped a popup every second. Meanwhile Meta+L locked the screen. In run 1, none of the 160 frames captured while locked has a popup pixel (`logs/lock-run-1.txt`, `logs/lock-run-1-green-pixels-per-frame.tsv`). In run 2, the keys z, q and x typed at the lock screen showed as three dots in the password field, and the qube's popup received no key (`logs/lock-run-2.txt`).

![The lock screen after three typed keys: three dots in the password field](media/lock-2-greeter-keys-in-password-field.png)

The stock GUI daemon doesn't recognise the two KDE lock windows as screen lockers. [qubes-gui-daemon#194][pr194] proposes to add the greeter, `kscreenlocker_greet`. In these runs the locker kept itself on top without that.

## Notifications

A notification from the qube, posing as a dom0 update message, appeared under the header "Qube: untrusted", with the summary prefix `untrusted:` and the red mark. The screenshot is `media/qube-notification-in-plasma.png`. A notification sent while the screen was locked didn't change the clock view in lock run 1.

## Clipboard

Under the default policy, Ctrl+Shift+C in `vault` and Ctrl+Shift+V in `untrusted` pasted the text. With a deny rule for that direction, the policy refused the paste, and the journal says `denied by policy`. In both cases the X clipboard of dom0 had no owner, and the clipboard history of Plasma stayed empty. The log is `logs/clipboard.log`, with screenshots in `media/clipboard-*.png`.

## Other observations

These have no security impact.

- The task manager groups the windows of all qubes under one `qubes-guid` entry, whose list shows each window by its real title with the qube's mark (`media/kde-task-manager-groups-qube-windows.png`). KWin 6.4.4 has no window tabs. [qubes-issues#375][i375], now closed, asked for grouping by qube. The open [qubes-issues#6662][i6662] is about a confusing taskbar.
- The refused paste in the clipboard check showed no notice.
- In 8 runs, KWin first drew a prompt that it didn't focus 0.12 to 1.16 s after it was mapped. It drew a focused prompt within 0.1 s. The times are in `logs/prompt-draw-times.txt`.

## Second run

The second run used the same versions in a virtual machine on another host. KSM was again on at the host and off in dom0, which matters only for timing. It didn't repeat the prompt trials. It ran X11, GTK3 and KWin diagnostics with test windows, read the source, and audited the logs and frames of the first run. Where the two runs differ, the second run stands, as the [audit notes][notes] record.

| File | What it shows |
|---|---|
| `recheck/logs/benign_diagnostics.json` | a popup mapped before a keep-above dom0 window staying above it while the dom0 window has the focus; the KWin frame and wrapper tree; the lock windows and their keyboard grab |
| `recheck/logs/diagnostics/gtk_wire_fsp.json` | the X11 user time after OK, Escape, Cancel and the close button, and KWin's focus stealing prevention at Low, Medium and High |
| `recheck/logs/diagnostics/diag1_kwin_framed_managed.png` | the framed window of the wrapper diagnostic |
| `recheck/logs/kwin-support-info.txt`, `recheck/logs/session-setup.log`, `recheck/logs/rpmqa-*.txt` | the KWin settings, the session and the packages of that lab |
| `recheck/logs/scripts/` | the diagnostic scripts |

## Not covered

- Real hardware with a GPU, the Wayland session, the sddm login manager and KDE in a GUI domain.
- KWin's focus stealing prevention at High with the real prompt, and a prompt that follows a denied prompt with real prompts.
- Calls through the `sys-usb` and Whonix rules named in the advisory.
- Notifications on the password view of the lock screen.
- Xfce, the default desktop, which a separate audit covers.

## Files

| Folder | Contents |
|---|---|
| `scripts/qube/` | the test client and the small helpers that run in the qube |
| `scripts/dom0/` | the trial runner with its recorder and trial lists, the title bar, title, keep-above, clipboard and lock checks, the video builder and the KDE install script |
| `scripts/lab-host/` | the screen capture and the lock-screen pixel counts |
| `scripts/analysis/` | the cover-time and drawing-time measurements |
| `logs/` | every prompt run with the analysis of its round, and the logs of the other checks |
| `media/` | whole-screen captures of every check and the video |
| `recheck/` | the logs and scripts of the second run |

The logs and scripts are as they ran, except for lab paths. The run folders in dom0 were renamed to sit under `/root/audit/`. Paths on the lab hosts became `<lane-dir>/`, `<lab-dir>/` and `<lab-root>/`. One host-side script of the second run, which only set up access to its lab, is left out.

[adv]: ../../advisories/02-outside-threat-model-worth-fixing/90-MEDIUM-OPTIN-kde-plasma-dom0-qube-popup-hides-focused-qrexec-prompt.md
[adv08]: ../../advisories/01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md
[notes]: ../../docs/audits/exp-u65-2026-12-15.md
[pr193]: https://github.com/QubesOS/qubes-gui-daemon/pull/193
[pr194]: https://github.com/QubesOS/qubes-gui-daemon/pull/194
[i375]: https://github.com/QubesOS/qubes-issues/issues/375
[i6662]: https://github.com/QubesOS/qubes-issues/issues/6662

Models used: finding, tests and logs by Claude Opus 5.5, second run and its diagnostic scripts by Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
