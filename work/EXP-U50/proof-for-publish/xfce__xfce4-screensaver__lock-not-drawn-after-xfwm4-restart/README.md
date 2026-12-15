# The Xfce lock screen is no longer drawn after xfwm4 restarts while the screen is locked

If xfwm4 restarts while the screen is locked, for example after a crash that xfce4-session repairs, the
lock screen stops being drawn. The monitor, or the viewer of a VNC GUI domain, shows the desktop and all
windows on it. The locker still holds the keyboard and pointer, and the session stays locked until the
password is typed into the now invisible dialog. Seen in dom0 and in a VNC GUI domain of Qubes OS 4.3.2.

No security impact is claimed: this needs an xfwm4 restart, and no way for a qube to crash xfwm4 was
found. It matters for anyone who relies on the lock screen to hide what is on the display, and it is a
known class of Xfce bug (FreeBSD bug 277351, xfwm4 issue 715 on gitlab.xfce.org).

![Locked, then 4 s after one xfwm4 restart, in dom0 and in the GUI domain](media/lock-screen-after-xfwm4-restart-dom0-and-gui-domain.png)

## How to reproduce

As the desktop user, in a dom0 or GUI-domain Xfce session with the default compositor on:

```
xfce4-screensaver-command --lock; sleep 4
pkill -SEGV -x xfwm4; sleep 4          # xfce4-session starts a new xfwm4 within about 0.3 s
xfce4-screensaver-command --query      # The screensaver is active
```

The screen now shows the desktop. Type the password and press Enter to unlock.

## Results

Bare-metal test machine, Qubes OS 4.3.2, KSM off. "Brightness" is the mean of a whole-screen capture (0
is the black lock screen). In the GUI domain the root-window capture and the framebuffer x11vnc sends to
a viewer (`scripts/rfbshot.py`) were byte-identical at every step.

| Where | Packages | Locked | 4 s after one restart | 10 s after | Locker |
|---|---|---|---|---|---|
| dom0 (boot_id `2b9452b8-...`) | `xfce4-screensaver-4.18.4-5.fc41`, `xfwm4-4.18.0-4.fc41`, `xorg-x11-server-Xorg-21.1.23-3.fc41` | 0.0 | 83.4 | 83.4 | active |
| VNC GUI domain (boot_id `08d75c8a-...`) | `xfce4-screensaver-4.20.0-2.fc44`, `xfwm4-4.20.0-3.fc44` | 0.0 | 77.5 | 77.5 | active |
| GUI domain control: idle activation after 1 min, no restart | same | 0.0 at 80 s and 100 s | - | - | active |

In one GUI-domain run the session had idle-locked before such a restart. For the next 29 s a test qube
that re-mapped a popup once a second had that popup on screen in 81 of 183 frames, while the locker
reported active. None of the keys typed to unlock reached the qube. With an intact lock the same popup
appeared in 0 of 195 frames.

## Files

- `scripts/g50lock_dom0.sh` (dom0 run; xfce4-screensaver was not running in this test machine's dom0, so
  the script starts one and stops it again), `scripts/g50lock3.sh` (GUI domain, restart and idle
  control), `scripts/rfbshot.py` (reads the VNC framebuffer), `scripts/g50lock.sh` and `scripts/popper.py`
  (the popup run), `scripts/g50wm.py` (window-manager crash timing)
- `logs/`: the run logs
- `media/`: the sheet above and every capture
