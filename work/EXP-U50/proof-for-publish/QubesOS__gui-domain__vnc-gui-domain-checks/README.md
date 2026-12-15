# What an ordinary qube can do to a VNC GUI domain: live checks on Qubes OS 4.3.2

A GUI domain runs `qubes-guid`, the window manager, the screen locker and the qrexec policy agent in a
qube instead of dom0. We built a VNC GUI domain the way `qvm.sys-gui-vnc` does and repeated, from an
ordinary qube, the checks already made against dom0. The GUI domain behaves like dom0 in every check:
the known window issues carry over, and nothing new crosses from the qube into the GUI domain.

![Four of the checks](media/gui-domain-checks.png)

## Set-up

Bare-metal test machine, Qubes OS 4.3.2, KSM off. GUI domain (boot_id `08d75c8a-...`): an AppVM on a
clone of fedora-44-xfce with `qubes-vm-guivm-4.3.9`, `qubes-gui-vnc-4.3.21`, `x11vnc-0.9.17`,
`xfce4-screensaver-4.20.0-2.fc44` and `qubes-gui-daemon-4.3.20-1.fc44` (security-testing, to match dom0's
4.3.20), `xfwm4-4.20.0-3.fc44`; services `lightdm`, `guivm`, `guivm-vnc`; no network; screen 1024x768.
Qubes "work" (red, plays the compromised qube) and "vault" (black) use it as their `guivm`.

Differences from the Salt state, all to keep a shared dom0 untouched: the policy rules of
`template-gui.jinja` were installed as one file scoped to this GUI domain, with the same local
read-write admin rights that the state appends to `include/admin-local-rwx`, instead of editing the global
files; the GUI domain's own `guivm` was set to none so no window opened on the shared dom0 display;
lightdm logged the user in automatically (a test password was set for the lock screen); and Qube
Manager and the desktop widgets were not installed. On the test machine the qubes were named
`e2e-exp-u50-gui`, `e2e-exp-u50-att` (work) and `e2e-exp-u50-vault` (vault); raw logs keep those names.

## Results

| Check | GUI domain | Same as dom0? |
|---|---|---|
| Work hides the qrexec prompt with a popup; Enter approves an `ask default_target=` rule | 4/4 approved, prompt fully covered | yes (separate proof) |
| qubes-gui-daemon#193 sequence: normal window, minimise, unmap, map override-redirect | 5/5: the window stays inside its frame as override-redirect and its content covers 99.9% of the frame's title bar | yes (70.8% in dom0) |
| Normal window, unmap, map override-redirect, configure to x=-16384 | `qubes-guid` for work aborts on the assertion in `do_shm_update` (systemd-coredump); work's windows disappear, vault's stay; nothing restarts it; the only notice is a generic "Oops!" popup | same code; earlier shown only in a test harness |
| xfwm4 killed with SIGSEGV | xfce4-session restarts it in about 0.3 s; one black frame, then every qube window is framed and coloured again | not tested unlocked in dom0 |
| xfwm4 restarted while the screen is locked | the lock screen is no longer drawn (separate proof) | yes |
| Copy in vault (Ctrl+Shift+C), paste in work (Ctrl+Shift+V) | works; the data sits in the GUI domain's `/run/qubes/qubes-clipboard.bin` (0660, user) and is emptied after the paste; dom0 decides through `policy.EvalGUI+qubes.ClipboardPaste` | yes |
| `qubes.ClipboardPaste * vault work deny` | paste refused (`denied by policy`); work keeps its old clipboard | yes |
| Screen locked while work re-maps a popup once a second (18 times) | 0 of 195 locked frames show the popup; 0 keys reached work; unlock with the password works | compare qubes-issues#10465 |

## Files

- `scripts/`: set-up (`gui_setup.sh`, `gui_policy_rwx.sh`, `gui_session.sh`, `resolve-gui.sh`,
  `swap-guid.sh`, the policy file), protocol harness driver (`g50t42.sh`, `t42_crash.py`,
  `t42g_guest.c`, `t42_dom0_measure.py`), clipboard (`g50clip.sh`, `clipown.py`, `clipread.py`,
  `focusvm.py`), window-manager crash (`g50wm.sh`, `g50wm.py`)
- `logs/`: set-up log, harness logs, clipboard log, window-manager crash log
- `media/`: the sheet above and the full-screen captures

The harness runs as root in work in place of its GUI agent, and a test-only qrexec rule let the driver in
the GUI domain start it; the rule was removed after the run.
