# EXP-U50-02: the Xfce lock screen stops covering the screen after xfwm4 restarts while locked

If xfwm4 (the window manager and compositor) restarts while the screen is locked, the lock screen is no
longer drawn. The monitor, or the VNC viewer of a VNC GUI domain, shows the desktop and every window on
it until the user unlocks. The locker still holds the keyboard and pointer: typed keys go to the
invisible unlock dialog and the session stays locked. Seen in dom0 and in a GUI domain.

This is a reliability bug with a privacy cost, not a security finding under the Qubes threat model: it
needs an xfwm4 restart (a crash, which xfce4-session restarts at once, or `xfwm4 --replace`), and we
found no way for a qube to crash xfwm4. Disposition: tracker note only (non-security submissions are on
hold), and the bug class is upstream Xfce.

## How to see it

As the desktop user in dom0 (or in the GUI domain):

```
xfce4-screensaver-command --lock; sleep 4      # screen goes black
pkill -SEGV -x xfwm4; sleep 4                  # xfce4-session restarts xfwm4 within about 0.3 s
xfce4-screensaver-command --query              # "The screensaver is active"
# the screen (or VNC viewer) now shows the desktop; type the password and Enter to unlock
```

## Results (live, bare metal, KSM off)

Brightness is the mean of a whole-screen capture (0 = black lock screen). In the GUI domain the capture
of the root window and the framebuffer that x11vnc sends to a viewer were byte-identical in every step.

| Where | Packages | Locked | 4 s after one xfwm4 restart | 10 s after | Locker state |
|---|---|---|---|---|---|
| dom0, perf2bm | `xfce4-screensaver-4.18.4-5.fc41` (Qubes build), `xfwm4-4.18.0-4.fc41`, Xorg 21.1.23 | 0.0 | 83.4 (desktop) | 83.4 | active |
| GUI domain (VNC) | `xfce4-screensaver-4.20.0-2.fc44`, `xfwm4-4.20.0-3.fc44`, dummyqbs Xorg | 0.0 | 77.5 (desktop) | 77.5 | active |
| GUI domain, control: idle activation, no restart | same | 0.0 at 80 s and 100 s | - | - | active |

In the first GUI-domain lock run the session had idle-locked before an xfwm4 restart, which we had done
on purpose to measure what a window-manager crash means. For the next 29 seconds the screen showed the
desktop while the locker reported active, and a test qube's re-mapped popup was visible in 81 of 183
frames. The qube received none of the keys typed to unlock (0 keys logged). With an intact lock (run 2,
no restart), 0 of 195 locked frames showed the same popup.

## Upstream

The behaviour matches known Xfce reports: FreeBSD bug 277351 "x11/xfce4-screensaver: Screenlocker
exposes workspace when the compositor gets re-enabled" (2024), and xfwm4 GitLab issue 715 (invisible lock
screen after resume with compositing on). A fix belongs in xfwm4's compositor start-up or in
xfce4-screensaver (re-raise and repaint when a compositing manager appears). Not tested here.

## Proof

Scripts `g50lock3.sh` (GUI domain), `g50lock_dom0.sh` (dom0), `rfbshot.py` (reads the VNC framebuffer),
logs `g50lock3.log`, `g50lock_dom0.log`, captures under `media/`. dom0 test ran under
`/root/e2e/LOCK.display`; xfce4-screensaver was not running in dom0 when the test started, so the script
started one for the test and stopped it again (logged in `/root/e2e/SWAP.log`).
