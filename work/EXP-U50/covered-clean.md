# EXP-U50: what was checked and held up (or matched known items)

All runs live on perf2bm (bare-metal Qubes OS 4.3.2, KSM off, dom0 boot_id
`2b9452b8-8c8e-474c-81a2-e988c10e27da`, screen 1024x768). Test qubes `e2e-exp-u50-att` (red, plays
the compromised qube) and `e2e-exp-u50-vault` (black), fedora-44-xfce, no network.

## Desktops in dom0

Xfce is the stock session (`xfwm4-4.18.0-4.fc41`, compositing on). i3 (`i3-4.25.1-1.fc41` with
`i3-settings-qubes-1.17-1.fc41`) and AwesomeWM (`awesome-4.3-15.fc41`) came from the Qubes dom0
repository, installed under `/root/e2e/LOCK` and removed afterwards (`rpm -qa` identical before and
after). xfce4-panel kept running under i3 and AwesomeWM.

### i3

| Check | Xfce | i3 |
|---|---|---|
| Prompt covered by the qube's override-redirect popup, Enter approves `default_target` | 6/6 allowed, prompt 100% covered (finding 01) | 3/3 allowed, prompt 100% covered (finding 01) |
| Enter 0.3 s after the prompt takes focus | ignored | ignored |
| Enter 1.5 s after focus, no cover | allowed | allowed |
| Qube's managed window over the prompt | cannot cover it, takes the focus | takes the focus; the prompt stayed open until our cleanup closed it |
| qubes-gui-daemon#193 sequence (normal, minimise, unmap, map override-redirect) | 5/5 window stays inside the WM frame with override-redirect; it covers 70.8% of the frame's title bar (known: advisory 08, open PR #193) | 0/5: i3 withdraws the window on unmap, the title stays intact |
| Fullscreen request after the sequence | window override-redirect inside a fullscreen frame, title bar not covered | normal fullscreen container, title not covered |
| Long title, fake `[e2e-exp-u50-vault] ...` title, RLO (U+202E), Hebrew and isolate (U+2067) titles | real `[e2e-exp-u50-att]` prefix first | real prefix first, also in tabbed and stacked containers |
| Qube colour | coloured frame | coloured borders from the Qubes patch; the `client.background` parse errors noted in advisory 43 appear in i3's log |

### AwesomeWM

| Check | Xfce | AwesomeWM |
|---|---|---|
| Prompt covered by the qube's override-redirect popup, Enter approves `default_target` | 6/6 allowed, 100% covered | 3/3 allowed; awesome places the prompt left of centre, 84.5% covered |
| Enter 0.3 s after focus | ignored | ignored |
| Enter 1.5 s after focus, no cover | allowed | allowed |
| Qube's managed window over the prompt | cannot cover it, takes the focus | takes the focus; the prompt stayed open until cleanup |
| qubes-gui-daemon#193 sequence | 5/5 (70.8% of the title bar) | 0/5 counted; the window ends override-redirect inside the iconified (minimised) frame. Restoring that frame was not tested |
| Long, fake, RLO, Hebrew and isolate titles | real prefix first | real prefix first, in title bars and in awesome's task list |
| Qube colour | coloured frame | coloured title bars from the Qubes patch |

Observation on all three: the xfce4-panel task buttons show the qube's own title without the
`[qube]` prefix (a red qube's window titled `[e2e-exp-u50-vault] report` reads exactly that on its task
button). The only qube cue there is the label-coloured icon. This matches how the panel has always
worked; no item.

KDE was not run: it pulls in 318 extra dom0 packages (about 1 GiB), which is not a clean X11 install on
a shared host.

## The qrexec prompt (all desktops)

These held up: the 1 s guard ignores Enter and clicks that come too early (OK becomes sensitive 0.97-0.99
s after focus); a rule without `default_target=` cannot be approved by Enter; a click aimed at a covered
OK button lands on the qube's popup; managed windows cannot cover the prompt; disabling
`gui-override-redirect` for the qube keeps the prompt visible. Typed letters do reach a hidden prompt's
Target field and make the target invalid (t16), which is a usability effect, not an approval.

Guard against keys the user is already typing (t17, no cover): with Enter pressed about twice a second,
the presses at +0.38 s and +0.83 s were ignored, OK became sensitive at +0.89 s and the press at +1.28 s
approved. Keys during the guard do not restart it. This is the situation QubesOS/qubes-issues#1166
described and the 1 s guard was the accepted answer, so no new item; restarting the guard on each key
press would be a possible hardening.

## VNC GUI domain

Built on perf2bm following `qvm.sys-gui-vnc` (deviations in SUMMARY.md): GUI domain boot_id
`08d75c8a-49cf-49cf-9934-e8f0c9e29b4b`, `qubes-gui-daemon-4.3.20-1.fc44`, `qubes-gui-vnc-4.3.21`,
`xfwm4-4.20.0-3.fc44`, `xfce4-screensaver-4.20.0-2.fc44`, 1024x768.

| Check | Result in dom0 (Xfce) | Result in the GUI domain |
|---|---|---|
| Prompt covered by the qube's popup, Enter approves `default_target` | 10/10 | 4/4 (finding 01) |
| Prompt guard, controls | as above | same (g01-g03, g08) |
| qubes-gui-daemon#193 sequence | 5/5, 70.8% of the title bar | 5/5, 99.9% of the title bar covered by the qube's content (known, PR #193) |
| EXP-U22-01 sequence (unmap, map override-redirect, configure x=-16384) | harness-only so far | that qube's `qubes-guid` aborts on the assertion in `do_shm_update` (systemd-coredump). Its windows vanish, other qubes stay, nothing restarts it, and the only notice is ABRT's generic "Oops!" popup. Non-security, tracker-only as EXP-U22-01 |
| Window manager crash (SIGSEGV to xfwm4) | not tested unlocked | xfce4-session restarts xfwm4 in about 0.3 s; the screen is black for one frame, then all qube windows are framed again |
| Window manager restart while locked | lock no longer drawn (finding 02) | same (finding 02) |
| Clipboard: copy in the black qube, paste in the red qube | not re-run | works; the data sits in the GUI domain's `/run/qubes/qubes-clipboard.bin` (mode 0660, user) and is emptied after the paste; dom0 decides through `policy.EvalGUI+qubes.ClipboardPaste` |
| Clipboard: `qubes.ClipboardPaste * vault att deny` | not re-run | paste refused (`denied by policy`), the red qube keeps its old clipboard, the GUI domain keeps the new value |
| Clipboard: paste back into the qube that copied | not compared | refused, dom0 logs `target e2e-exp-u50-vault is not a valid choice` (observation, not compared with dom0) |
| Lock screen with a qube re-mapping a popup once a second | IF9: rare glimpses on stock 4.3.20 (qubes-issues#10465), our open PR qubes-gui-daemon#201 | 0 of 195 locked frames show the popup, 0 keys reached the qube, unlock with the password works |

What a crash means for the user, in the GUI domain: a `qubes-guid` crash takes away that one qube's
windows without saying which qube, and the qube keeps running unseen until its GUI is started again. A
window-manager crash is repaired by the session in well under a second, except that a locked screen then
shows the desktop (finding 02).

## Not covered

- sys-gui-gpu: no GPU to pass through on any lab host.
- A GUI domain created by Salt itself (`qubesctl` on the shared dom0): we built the same configuration by
  hand to keep the shared dom0's global policy files untouched.
- KDE, Wayland GUI agents, and services other than `qubes.Filecopy` and the Whonix `qubes.OpenURL` rule.
