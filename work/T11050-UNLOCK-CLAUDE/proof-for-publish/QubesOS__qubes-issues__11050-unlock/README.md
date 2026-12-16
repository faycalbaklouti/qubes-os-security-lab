# Unlocking after Lock Screen, suspend and Switch User (QubesOS/qubes-issues#11050)

Unlocking after Lock Screen, after a suspend and after Switch User asked for the passphrase once in every counted run, with xss-lock running and with it stopped. The frames taken after passphrase entries and resumes never show a switch between the lightdm greeter and the xfce4-screensaver lock screen. So the double prompt and the flashing reported in [QubesOS/qubes-issues#11050](https://github.com/QubesOS/qubes-issues/issues/11050) didn't show up here. The test ran on Qubes OS 4.3.2 in a QEMU/KVM virtual machine, not on real hardware.

An [earlier test](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/830852a0ddd6dce2b8d2826255be9680d56315d3/proofs/QubesOS__qubes-issues__11050-xss-lock-sleep/README.md) checked only whether the screen locks on sleep. This one checks the unlocking that the issue is about.

| Scenario | xss-lock running | xss-lock stopped |
|---|---|---|
| Lock Screen, then unlock | 1, 1, 1 | 1, 1, 1 |
| Lock Screen, suspend, resume, unlock | 1, 1 | 1, 1, 1 |
| Suspend from the unlocked desktop, resume, unlock | 1, 1, 1 | 1, 1, 1 |
| Switch User, log in at the greeter | 1, 1 | 1, 1, 1 |
| Lock Screen, unlock right away | 1, 1, 1 | not run |
| Switch User, log in right away | 1, 1, 1 | not run |

Each number is the count of passphrase prompts in one of the 28 counted runs. The prompt came from the xfce4-screensaver unlock dialog, or from the lightdm greeter after Switch User. After the login at the greeter, xfce4-screensaver reported itself inactive, so no second prompt came. Below is one Switch User run with xss-lock running, from [logs/results.jsonl](logs/results.jsonl), where it is a single line:

```json
{
 "run": "stock-d1",
 "config": "stock",
 "scenario": "d",
 "rep": 1,
 "start": 1797340094.3860867,
 "seconds": 56.1,
 "before": "13:08:17.462 active=4 class=user vt=1 user_session=4 LockedHint=no saver='The screensaver is inactive' xss-lock=running",
 "prompts": [
  "lightdm greeter"
 ],
 "count": 1,
 "final": "13:09:11.060 active=4 class=user vt=1 user_session=4 LockedHint=no saver='The screensaver is inactive' xss-lock=running",
 "desktop_back": true,
 "note": ""
}
```

Two runs with xss-lock running are left out, because the test itself went wrong ([see below](#two-runs-left-out-3898)).

In every run except the right-away ones, the driver also captured the whole screen three times a second, for 8 s after each passphrase entry and for 20 or 30 s after each resume. A script labelled every frame by its closest reference screenshot ([scripts/frames.py](scripts/frames.py)). None of the 39 bursts has greeter frames together with xfce4-screensaver frames, and after every counted resume the screen stayed locked. Some of the lines in [logs/frame-classes.txt](logs/frame-classes.txt):

```text
stock-d1-after-p1: greeter x2 -> desktop x22
noxss-d1-after-p1: greeter x1 -> desktop x23
stock-a1-after-p1: xfce-dialog x1 -> desktop x23
noxss-b1-after-p1: xfce-dialog x1 -> black x1 -> desktop x22
stock-b1-resume: black x6 -> xfce-dialog x84
noxss-a3-after-p1: xfce-dialog x1 -> other(15) x1 -> desktop x22
```

Here `black` is the blank lock screen of xfce4-screensaver, and `xfce-dialog` is its unlock dialog. The label `greeter` is the lightdm greeter. Of all 1548 frames, one matched no reference closely and shows as `other(15)`. It comes between the unlock dialog and the desktop.

Real hardware isn't covered. The virtual machine has no lid switch, so each suspend came from `systemctl suspend`. Its display, keyboard and mouse are emulated by QEMU, with no real GPU. The reporter's own settings may differ too.

## How the runs worked

The driver, [scripts/drive.py](scripts/drive.py), runs one scenario per call. It clicks Lock Screen or Switch User in the user menu, or starts `systemctl suspend` from a root console. It sends keys and pointer moves through QMP, the QEMU monitor, and logs each one in [logs/input-events.jsonl](logs/input-events.jsonl).

It counts a prompt each time it types the passphrase. It types it at the greeter when the active session on seat0 has the class `greeter`. It types it at the xfce4-screensaver dialog when the screensaver reports itself active and a Shift key press alone doesn't clear it. A run ends once the session has been back on the desktop for 4 s, which means the user session is active and xfce4-screensaver is inactive.

The two right-away scenarios type the passphrase as soon as the lock screen or the greeter shows. That was 4.1 to 4.2 s after the click, and 9.5 s in stock-s1. Then the driver waits 12 s instead of 4 s for a second prompt. These runs check whether a lock request that arrives just after the unlock brings a second prompt. Such a request was expected only from xss-lock, so these runs ran only with xss-lock running ([scripts/skip-runs.txt](scripts/skip-runs.txt)).

For the runs with xss-lock stopped, the dom0 helper killed it in the running session ([scripts/h](scripts/h), `xsslock-off`). That matches the `pkill xss-lock` workaround quoted in the issue.

In the six suspend runs with xss-lock running, the driver sent a QMP `system_wakeup`, standing in for opening the lid. In the six with xss-lock stopped, dom0 resumed by itself, before the driver had to send one.

The first twelve runs used an earlier version of the driver, which took 30 s of frames after each resume. From stock-s1 on, the driver clicks the menu rows at their right end, because a tray tooltip covered the label in stock-b2.

## Two runs left out (#3898)

In stock-b2 a tray tooltip covered the Lock Screen item, so the click left the user menu open. An open menu holds the keyboard and pointer grab, and xfce4-screensaver can't lock the screen until the menu closes. That is the known [QubesOS/qubes-issues#3898](https://github.com/QubesOS/qubes-issues/issues/3898), "Open menus prevent screen lock", and not the problem in #11050.

The run saw no prompt. xfce4-screensaver stopped answering the driver's state query (`saver=''` in the stock-b2 line of results.jsonl). After the resume the screen showed the unlocked desktop (`stock-b2-resume: desktop x90`). The lock came only when the first click of the next run closed the menu, 651 s after the Lock Screen click by the timestamps in input-events.jsonl. So stock-d2 got the xfce4-screensaver prompt instead of the greeter. Both runs stay in the logs and are left out of the counts.

## Setup

Qubes OS 4.3.2 ran in a QEMU/KVM virtual machine: a q35 machine with S3 enabled, 4 vCPUs and 12 GiB of memory ([scripts/boot-lab-t11050.sh](scripts/boot-lab-t11050.sh)). KSM was enabled for the guest memory on the host (`mem-merge=on`), which can change timing.

These lines come from [logs/versions-and-settings.txt](logs/versions-and-settings.txt), collected in dom0 after the runs:

```text
Qubes release 4.3.2 (R4.3)
6.18.64-1.qubes.fc41.x86_64
xen-hypervisor-4.19.6-7.fc41.x86_64
xss-lock-0.3.0^20140302git1e158fb20108-5.fc41.x86_64
xfce4-screensaver-4.18.4-5.fc41.x86_64
xfce4-session-4.18.4-3.fc41.x86_64
lightdm-1.32.0-11.fc41.x86_64
lightdm-gtk-2.0.8-10.fc41.x86_64
package light-locker is not installed
package xscreensaver is not installed
xfce4-settings-qubes-4.2.5-1.fc41.noarch
xfce4-power-manager-4.18.4-2.fc41.x86_64
Property "/general/LockCommand" does not exist on channel "xfce4-session".
/etc/xdg/autostart/xfce4-xss-lock.desktop:Exec=xss-lock xflock4
```

The desktop settings are the defaults. No lock command is set, and the list of xfce4-screensaver settings came back empty, so none of them differs from its default. The package versions weren't checked against the current repositories.

During the runs, dom0 also ran two test additions. A wrapper over `/usr/bin/xflock4` logged each call and then ran the original script ([scripts/xflock4-wrapper](scripts/xflock4-wrapper)). And `dbus-monitor` logged the lock signals ([scripts/h](scripts/h)). After the wrapper was removed, `rpm -V xfce4-session` listed only `xfce4-session.xml`, which the test never touched ([logs/restore-check.txt](logs/restore-check.txt)).

## Files

- [logs/results.jsonl](logs/results.jsonl): one line per run, with the prompts and the session state before and after.
- [logs/frame-classes.txt](logs/frame-classes.txt): the labels of every frame burst.
- [logs/input-events.jsonl](logs/input-events.jsonl): every key, pointer move, click and wakeup the driver sent, with its time.
- [logs/versions-and-settings.txt](logs/versions-and-settings.txt): package versions, settings, display power settings, sleep inhibitors and the xss-lock autostart entry, collected after the runs.
- [logs/restore-check.txt](logs/restore-check.txt): the package check after the trace wrapper was removed.
- [scripts/](scripts/): the driver, the frame labeller, the dom0 helper, the trace wrapper, the batch, collection and report scripts, and the boot script of the virtual machine.

The collection script also gathered the screenshots, the driver's own log, the lock-script and D-Bus traces, the journal, the serial console lines and the earlier driver version ([scripts/collect.sh](scripts/collect.sh)). They aren't part of this page.

<details><summary>Every run</summary>

| Run | xss-lock | Scenario | Prompts | Desktop after | Note |
|---|---|---|---|---|---|
| stock-a1 | running | Lock Screen, then unlock | 1 (xfce4-screensaver) | yes |  |
| stock-b1 | running | Lock Screen, suspend, resume, unlock | 1 (xfce4-screensaver) | yes | started on the idle lock screen, unlocked first |
| stock-d1 | running | Switch User, log in at the greeter | 1 (lightdm greeter) | yes |  |
| stock-c1 | running | Suspend from the unlocked desktop, resume, unlock | 1 (xfce4-screensaver) | yes |  |
| stock-a2 | running | Lock Screen, then unlock | 1 (xfce4-screensaver) | yes |  |
| stock-b2 | running | Lock Screen, suspend, resume, unlock | 0 (none) | no | left out: the menu stayed open (#3898) |
| stock-d2 | running | Switch User, log in at the greeter | 1 (xfce4-screensaver) | yes | left out: the delayed lock from stock-b2 |
| stock-c2 | running | Suspend from the unlocked desktop, resume, unlock | 1 (xfce4-screensaver) | yes |  |
| stock-a3 | running | Lock Screen, then unlock | 1 (xfce4-screensaver) | yes |  |
| stock-b3 | running | Lock Screen, suspend, resume, unlock | 1 (xfce4-screensaver) | yes |  |
| stock-d3 | running | Switch User, log in at the greeter | 1 (lightdm greeter) | yes |  |
| stock-c3 | running | Suspend from the unlocked desktop, resume, unlock | 1 (xfce4-screensaver) | yes |  |
| stock-s1 | running | Switch User, log in right away | 1 (lightdm greeter) | yes | started on the idle lock screen, unlocked first |
| stock-q1 | running | Lock Screen, unlock right away | 1 (xfce4-screensaver) | yes |  |
| stock-s2 | running | Switch User, log in right away | 1 (lightdm greeter) | yes |  |
| stock-q2 | running | Lock Screen, unlock right away | 1 (xfce4-screensaver) | yes |  |
| stock-s3 | running | Switch User, log in right away | 1 (lightdm greeter) | yes |  |
| stock-q3 | running | Lock Screen, unlock right away | 1 (xfce4-screensaver) | yes |  |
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
| noxss-p1 | stopped | Lock Screen, display power state logged | 1 (xfce4-screensaver) | yes | probe, not counted |

</details>

<details><summary>Models used for each step</summary>

From the test's own records and the review records.

| Step | Model |
|---|---|
| Test setup and runs, 15 Dec | Claude Fable 5.1 and Claude Opus 5.5 |
| Frame labels and log analysis, 15 Dec | Claude Opus 5.5 |
| Plan for the reply, 15 Dec | Claude Opus 5.5, reviewed by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon |
| Reply text, 16 Dec | Claude Fable 5.1, edited by Claude Opus 5.5 |
| Cuts and reader test of the reply, 16 Dec | GPT 6.3 Astra |
| This page, 16 Dec | Claude Opus 5.5 |

</details>

Written with AI assistance: AI models set up and ran the test, labelled the frames and wrote this page, and nothing was checked by hand.
