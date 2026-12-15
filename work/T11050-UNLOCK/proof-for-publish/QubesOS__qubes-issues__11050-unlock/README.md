# Unlocking after Lock Screen, suspend and Switch User (QubesOS/qubes-issues#11050)

After Lock Screen, suspend or Switch User, the session sometimes asks for the passphrase twice and flashes between the lightdm and xfce4-screensaver lock screens ([QubesOS/qubes-issues#11050](https://github.com/QubesOS/qubes-issues/issues/11050)). The reporter found that stopping `xss-lock` helps. On Qubes OS 4.3.2 installed in a QEMU/KVM virtual machine this didn't happen. Each valid run asked for the passphrase once, both with `xss-lock` running and with it stopped.

| Scenario | xss-lock | Valid runs | Prompts in each valid run |
|---|---|---|---|
| Lock Screen, then unlock | running (stock session) | 3 | 1, 1, 1 (xfce4-screensaver) |
| Lock Screen, then unlock | stopped | 3 | 1, 1, 1 (xfce4-screensaver) |
| Lock Screen, unlock within about 4 s | running (stock session) | 3 | 1, 1, 1 (xfce4-screensaver) |
| Lock Screen, suspend, resume, unlock | running (stock session) | 2 | 1, 1 (xfce4-screensaver) |
| Lock Screen, suspend, resume, unlock | stopped | 3 | 1, 1, 1 (xfce4-screensaver) |
| Suspend from the unlocked desktop, resume, unlock | running (stock session) | 3 | 1, 1, 1 (xfce4-screensaver) |
| Suspend from the unlocked desktop, resume, unlock | stopped | 3 | 1, 1, 1 (xfce4-screensaver) |
| Switch User, log in at the greeter | running (stock session) | 2 | 1, 1 (lightdm greeter) |
| Switch User, log in at the greeter | stopped | 3 | 1, 1, 1 (lightdm greeter) |
| Switch User, log in within about 4 s | running (stock session) | 3 | 1, 1, 1 (lightdm greeter) |

The prompt was the xfce4-screensaver unlock dialog, except after Switch User, where it was the lightdm greeter. Logging in at the greeter also unlocked the session, so no second prompt came. At that moment lightdm called logind's `UnlockSession`, and xfce4-screensaver deactivated ([system bus log](logs/dbus-system-lock-events.log), [session bus log](logs/dbus-session-screensaver.log)). Stopping `xss-lock` changed nothing in these runs.

The screen didn't flash between the two lock screens either. Frames taken about three times a second, for 8 s after each passphrase entry and for 20 to 30 s after each resume, never show one lock screen replacing the other ([logs/frame-classes.txt](logs/frame-classes.txt)). After the passphrase the screen went to the desktop, at most with one frame of the desktop half redrawn over the black lock screen ([example](screens/frame-noxss-a3-after-p1-01.png)). After each valid resume the screen was still locked.

This doesn't cover real hardware. The virtual machine has no lid switch, so suspend came from `systemctl suspend`. Its display, keyboard and mouse are emulated, and no GPU driver switches to the greeter. The reporter's own settings may differ too.

## What xss-lock adds

`xss-lock` runs `xflock4`, which asks xfce4-screensaver to lock. A trace of every call shows three triggers ([logs/xflock4-trace.log](logs/xflock4-trace.log)):

1. logind's `Lock` signal. For Switch User, lightdm calls `LockSession` before it shows the greeter.
2. logind's `PrepareForSleep` signal before a suspend.
3. The display's power saving, about 5 s after every lock. The system bus has no logind signal at those moments.

The third trigger comes from xfce4-screensaver itself. In blank mode it puts the display into DPMS standby 5 s after its lock window shows ([gs-manager.c](https://gitlab.xfce.org/apps/xfce4-screensaver/-/blob/xfce4-screensaver-4.18.4/src/gs-manager.c#L491-L502)). The delay is the `dpms-sleep-after` setting, 5 s by default ([gs-prefs.h](https://gitlab.xfce.org/apps/xfce4-screensaver/-/blob/xfce4-screensaver-4.18.4/src/gs-prefs.h#L189-L194)). Xorg reports DPMS standby as a forced screen saver activation ([dpms.c](https://gitlab.freedesktop.org/xorg/xserver/-/blob/xorg-server-21.1.23/Xext/dpms.c#L92-L94)). And `xss-lock` starts its locker on every screen saver activation ([xss-lock.c](https://github.com/xdbob/xss-lock/blob/1e158fb20108058dbd62bd51d8e8c003c0a48717/src/xss-lock.c#L174-L186)).

A probe run with `xss-lock` stopped logged the display state after Lock Screen (run `noxss-p1` in [logs/driver.log](logs/driver.log)). Each check takes about 2.5 s and shows its start time, so the display was in standby within about 5 s of the click:

```text
14:36:28.293 DPMS +0.0s: Monitor is On
14:36:30.746 DPMS +2.8s: Monitor is in Standby
```

Every `xflock4` call took the `xfce4-screensaver-command --lock` branch and returned 0. Each one found the screen already locked. In this Switch User run, the first call answers lightdm's lock and the second one the DPMS standby:

```text
=== 13:34:12.745 xflock4 start pid 19207 parent 6322: xss-lock xflock4
    saver before: The screensaver is active
+ xfce4-screensaver-command --lock
+ exit
=== 13:34:13.013 xflock4 end pid 19207 rc=0; saver after: The screensaver is active
=== 13:34:18.616 xflock4 start pid 19310 parent 6322: xss-lock xflock4
    saver before: The screensaver is active
+ xfce4-screensaver-command --lock
+ exit
=== 13:34:18.673 xflock4 end pid 19310 rc=0; saver after: The screensaver is active
```

The third call never came when the session was unlocked within about 4 s of the click (the "within about 4 s" rows). xfce4-screensaver drops its DPMS timer when the unlock dialog opens and when it deactivates. No call fell through to another locker. light-locker and xscreensaver aren't installed, and `/general/LockCommand` isn't set.

## Two runs left out: an open menu delays the lock (#3898)

In run `stock-b2` the click on Lock Screen didn't lock the screen, and the user menu stayed open ([screenshot](screens/stock-b2-locked.png)). A tray tooltip probably covered the item. While the menu held the keyboard and pointer grab, xfce4-screensaver couldn't take its own grab. It kept retrying and stopped answering D-Bus calls, each of which timed out after 25 s. So logind suspended without waiting for it:

```text
Dec 15 13:14:12.553264 dom0 systemd-logind[2085]: The system will suspend now!
Dec 15 13:14:17.570249 dom0 systemd-logind[2085]: Delay lock is active (UID 1000/user, PID 6331/xfce4-screensav) but inhibitor timeout is reached.
```

dom0 came back from S3 with the desktop unlocked and the menu still open ([screenshot](screens/stock-b2-end.png)). The lock screen appeared when the first click of the next run, `stock-d2`, closed the menu. That was about 11 minutes after the lock request ([screenshot](screens/stock-d2-switched.png)). This is the known [QubesOS/qubes-issues#3898](https://github.com/QubesOS/qubes-issues/issues/3898), "Open menus prevent screen lock", not the problem in #11050. Both runs are left out of the table above. Since then the driver clicks the menu rows at their right end.

## Setup

Qubes OS 4.3.2 ran in a KVM virtual machine, not on real hardware: a QEMU q35 machine with S3 enabled, 4 vCPUs and 12 GiB of memory. KSM was on on the host, which changes memory use and timing but not these results.

| dom0 package | Version |
|---|---|
| kernel | 6.18.64-1.qubes.fc41 |
| xen-hypervisor | 4.19.6-7.fc41 |
| xorg-x11-server-Xorg | 21.1.23-3.fc41 |
| xss-lock | 0.3.0^20140302git1e158fb20108-5.fc41 |
| xfce4-screensaver | 4.18.4-5.fc41 |
| xfce4-session | 4.18.4-3.fc41 |
| lightdm, lightdm-gtk | 1.32.0-11.fc41, 2.0.8-10.fc41 |
| xfce4-settings-qubes | 4.2.5-1.fc41 |
| xfce4-power-manager | 4.18.4-2.fc41 |
| xdg-utils | 1.2.1-2.fc41 |

light-locker and xscreensaver aren't installed. dom0 was last updated on 9 Dec 2026, and the versions weren't checked against today's repositories ([logs/versions-and-settings.txt](logs/versions-and-settings.txt)).

The settings are the defaults. No lock command is set, and no xfce4-screensaver setting is changed, so lock on sleep is on in blank mode. The autostart entry `xfce4-xss-lock.desktop` starts `xss-lock xflock4`.

Input came from QEMU's emulated PS/2 keyboard and mouse over QMP, logged in [logs/input-events.jsonl](logs/input-events.jsonl). Screenshots are full-screen QMP `screendump` captures. The `-locked` ones are black, because the blank-mode lock screen stays black until a key is pressed.

A wrapper over `/usr/bin/xflock4` traced every call during the test ([scripts/xflock4-wrapper](scripts/xflock4-wrapper)). The wrapper was removed afterwards. Then `rpm -V xfce4-session` lists only `xfce4-session.xml`, which xfce4-settings-qubes replaced at install on 3 Dec, before this virtual machine booted ([logs/restore-check.txt](logs/restore-check.txt)).

## How the runs were driven and counted

The driver runs one scenario per call ([scripts/drive.py](scripts/drive.py)). It clicks Lock Screen or Switch User in the user menu, or starts `systemctl suspend`. Then it unlocks until the session has been back on the desktop for 4 s, or 12 s for the "within about 4 s" runs.

It counts a prompt each time it types the passphrase. That happens at the greeter, when seat0's active session has class `greeter`. Or it happens at the xfce4-screensaver dialog, when the screensaver reports itself active and a key press alone doesn't unlock it.

For the "xss-lock stopped" runs, the driver killed `xss-lock` in the running session, as in the report ([scripts/h](scripts/h), `xsslock-off`). With xss-lock stopped, the "within about 4 s" runs were left out, because there is no extra lock to race.

dom0 entered S3 and woke by itself about 2 s later, so no wakeup from outside was needed ([logs/serial-console-s3.log](logs/serial-console-s3.log)). In this virtual machine the qubes' suspend hooks time out after 60 s ([logs/journal-lock-suspend.log](logs/journal-lock-suspend.log)). So S3 started up to 4 minutes after the request, but the screen locked at the request.

<details><summary>Every run</summary>

| Run | xss-lock | Scenario | Passphrase prompts | Back on the desktop | Note |
|---|---|---|---|---|---|
| stock-a1 | running (stock session) | Lock Screen, then unlock | 1 (xfce4-screensaver) | yes |  |
| stock-b1 | running (stock session) | Lock Screen, suspend, resume, unlock | 1 (xfce4-screensaver) | yes | started on the idle lock screen, which the driver unlocked first |
| stock-d1 | running (stock session) | Switch User, log in at the greeter | 1 (lightdm greeter) | yes |  |
| stock-c1 | running (stock session) | Suspend from the unlocked desktop, resume, unlock | 1 (xfce4-screensaver) | yes |  |
| stock-a2 | running (stock session) | Lock Screen, then unlock | 1 (xfce4-screensaver) | yes |  |
| stock-b2 | running (stock session) | Lock Screen, suspend, resume, unlock | 0 () | no | left out: the user menu stayed open and held the X grab, so the lock waited until the menu closed (#3898) |
| stock-d2 | running (stock session) | Switch User, log in at the greeter | 1 (xfce4-screensaver) | yes | left out: the click closed the menu left open by stock-b2, and the delayed lock appeared instead of Switch User |
| stock-c2 | running (stock session) | Suspend from the unlocked desktop, resume, unlock | 1 (xfce4-screensaver) | yes |  |
| stock-a3 | running (stock session) | Lock Screen, then unlock | 1 (xfce4-screensaver) | yes |  |
| stock-b3 | running (stock session) | Lock Screen, suspend, resume, unlock | 1 (xfce4-screensaver) | yes |  |
| stock-d3 | running (stock session) | Switch User, log in at the greeter | 1 (lightdm greeter) | yes |  |
| stock-c3 | running (stock session) | Suspend from the unlocked desktop, resume, unlock | 1 (xfce4-screensaver) | yes |  |
| stock-s1 | running (stock session) | Switch User, log in within about 4 s | 1 (lightdm greeter) | yes | started on the idle lock screen, which the driver unlocked first |
| stock-q1 | running (stock session) | Lock Screen, unlock within about 4 s | 1 (xfce4-screensaver) | yes |  |
| stock-s2 | running (stock session) | Switch User, log in within about 4 s | 1 (lightdm greeter) | yes |  |
| stock-q2 | running (stock session) | Lock Screen, unlock within about 4 s | 1 (xfce4-screensaver) | yes |  |
| stock-s3 | running (stock session) | Switch User, log in within about 4 s | 1 (lightdm greeter) | yes |  |
| stock-q3 | running (stock session) | Lock Screen, unlock within about 4 s | 1 (xfce4-screensaver) | yes |  |
| noxss-a1 | stopped | Lock Screen, then unlock | 1 (xfce4-screensaver) | yes |  |
| noxss-d1 | stopped | Switch User, log in at the greeter | 1 (lightdm greeter) | yes |  |
| noxss-c1 | stopped | Suspend from the unlocked desktop, resume, unlock | 1 (xfce4-screensaver) | yes |  |
| noxss-b1 | stopped | Lock Screen, suspend, resume, unlock | 1 (xfce4-screensaver) | yes |  |
| noxss-a2 | stopped | Lock Screen, then unlock | 1 (xfce4-screensaver) | yes |  |
| noxss-d2 | stopped | Switch User, log in at the greeter | 1 (lightdm greeter) | yes |  |
| noxss-c2 | stopped | Suspend from the unlocked desktop, resume, unlock | 1 (xfce4-screensaver) | yes |  |
| noxss-b2 | stopped | Lock Screen, suspend, resume, unlock | 1 (xfce4-screensaver) | yes |  |
| noxss-a3 | stopped | Lock Screen, then unlock | 1 (xfce4-screensaver) | yes |  |
| noxss-d3 | stopped | Switch User, log in at the greeter | 1 (lightdm greeter) | yes |  |
| noxss-c3 | stopped | Suspend from the unlocked desktop, resume, unlock | 1 (xfce4-screensaver) | yes |  |
| noxss-b3 | stopped | Lock Screen, suspend, resume, unlock | 1 (xfce4-screensaver) | yes |  |
| noxss-p1 | stopped | Lock Screen, display power state logged (probe, not counted) | 1 (xfce4-screensaver) | yes |  |

</details>

## Files

- [logs/results.jsonl](logs/results.jsonl): one line per run, with the session state before and after.
- [logs/driver.log](logs/driver.log): everything the driver did and saw, with timestamps.
- [logs/xflock4-trace.log](logs/xflock4-trace.log): every call of the lock script, with its parent process, its shell trace and run markers.
- [logs/dbus-system-lock-events.log](logs/dbus-system-lock-events.log): lock, unlock and sleep signals from logind, and lightdm's switches to the greeter.
- [logs/dbus-session-screensaver.log](logs/dbus-session-screensaver.log): lock calls to xfce4-screensaver and its state changes.
- [logs/journal-lock-suspend.log](logs/journal-lock-suspend.log): the dom0 journal for lightdm, the screensaver, logind and the suspend hooks.
- [logs/serial-console-s3.log](logs/serial-console-s3.log): the S3 entry and wakeup lines from the serial console.
- [logs/frame-classes.txt](logs/frame-classes.txt): every frame taken after a passphrase entry or a resume, labelled as black lock screen, unlock dialog, greeter or desktop by the nearest reference screenshot ([scripts/frames.py](scripts/frames.py)).
- [logs/versions-and-settings.txt](logs/versions-and-settings.txt) and [logs/restore-check.txt](logs/restore-check.txt): package versions, settings, and the check after the trace wrapper was removed.
- [screens/](screens/): every capture. A file name reads setting, scenario, run and step, where `stock` means xss-lock running and `noxss` stopped.
- [scripts/](scripts/): the driver, the dom0 helper, the trace wrapper, the batch and collection scripts, and the boot script of the virtual machine. The first twelve runs used [drive.py.batch1](scripts/drive.py.batch1).

Models used: test setup and runs by Claude Fable 5.1 and Claude Opus 5.5, analysis and text by Claude Opus 5.5.

Written with AI assistance.
