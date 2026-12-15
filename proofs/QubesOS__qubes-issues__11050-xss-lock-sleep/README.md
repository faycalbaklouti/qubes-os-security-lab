# qubes-issues#11050: xss-lock locks the screen on sleep even when xfce4-screensaver is told not to

Two programs lock the screen before Qubes OS 4.3 goes to sleep. With the screensaver option "Lock screen with system sleep" turned off, the screen was still locked after resume. It stayed unlocked once the second program, xss-lock, was stopped.

This run did not test unlocking, which is the problem that the issue reports. It ran on Qubes OS 4.3.2 inside QEMU/KVM, not on real hardware. The full output is [suspend-tests.log](suspend-tests.log).

Issue: [QubesOS/qubes-issues#11050](https://github.com/QubesOS/qubes-issues/issues/11050). This audit reported the result in a [comment of 13 December 2026](https://github.com/QubesOS/qubes-issues/issues/11050#issuecomment-7675106112). A maintainer [answered](https://github.com/QubesOS/qubes-issues/issues/11050#issuecomment-7675396420) that the issue is about problems with unlocking, not about turning the lock off. No pull request had been opened when checked on 15 December 2026.

## Two programs lock for sleep

`xfce4-settings-qubes` autostarts `xss-lock xflock4`. The autostart file is `/etc/xdg/autostart/xfce4-xss-lock.desktop`. xfce4-screensaver listens to logind itself and takes its own sleep inhibitor. `systemd-inhibit --list` shows both in a default R4.3.2 session:

```text
xfce4-screensaver   1000 user 26418 xfce4-screensav sleep   Locking screen before sleep   delay
xss-lock            1000 user 26412 xss-lock        sleep   Lock screen first             delay
```

xss-lock runs `xflock4` before every suspend, and `xflock4` asks xfce4-screensaver to lock. So the "Lock screen with system sleep" option of xfce4-screensaver has no effect.

## Result

The user turned off "Lock screen with system sleep", which is `/lock/sleep-activation = false`. dom0 was suspended with `systemctl suspend` and woken 8 s later.

| Session | Screen after resume |
|---|---|
| stock (xss-lock running, as autostarted) | locked: unlock prompt on the next key |
| xss-lock stopped | not locked: the desktop is back |
| xss-lock stopped, option back on (the default) | locked by xfce4-screensaver alone |

![Stock session after resume: the unlock prompt](screens/1-stock-after-key.png)

Stock session, after resume and a key press. The screen is locked.

![xss-lock stopped, after resume: the desktop](screens/2b-no-xss-lock-after-wake-super-m.png)

xss-lock stopped, after resume. The desktop is back without a prompt.

The third case is in [screens/3-no-xss-lock-default-after-key.png](screens/3-no-xss-lock-default-after-key.png).

So xfce4-screensaver handles the lock on sleep by itself. xss-lock only adds a second lock, which ignores the user's choice.

The run of the second case was repeated ([suspend-test-case2-repeat.log](suspend-test-case2-repeat.log)), to get a frame of the unlocked desktop with the panel. The first frame of that case was taken before the panel had redrawn after resume.

## S3 suspend inside QEMU/KVM

Xen 4.19.6 under QEMU 8.2.2/KVM completes S3 and wakes on QMP `system_wakeup`. The q35 machine advertises S3, and [scripts/boot-lab-if9.sh](scripts/boot-lab-if9.sh) only makes `ICH9-LPC.disable_s3=0` explicit.

The Qubes suspend hooks ran. The HVM sys-net and the PVH qube sys-firewall came back. qrexec worked after resume. The log is [s3/first-nested-s3-trial.log](s3/first-nested-s3-trial.log):

```text
(XEN) Preparing system for ACPI S3 state.
(XEN) Entering ACPI S3 state.
(XEN) Finishing wakeup from ACPI S3 state.
(XEN) Enabling non-boot CPUs  ...
systemd-sleep[38309]: System returned from sleep operation 'suspend'.
```

## Environment

- Qubes OS 4.3.2 inside QEMU/KVM: dom0 Linux 6.18.64-1.qubes.fc41 and Xen 4.19.6.
- KSM was on at the outer host. Nothing in this test depends on timing or memory accounting.
- dom0 packages for the lock: xss-lock-0.3.0^20140302git1e158fb20108-5.fc41 and xfce4-screensaver-4.18.4-5.fc41.
- Other dom0 packages: xfce4-session-4.18.4-3.fc41, xfce4-settings-qubes-4.2.5-1.fc41 and xfce4-power-manager-4.18.4-2.fc41.

## Files

- [suspend-tests.log](suspend-tests.log): the full output of the three cases.
- [suspend-test-case2-repeat.log](suspend-test-case2-repeat.log): the repeated second case.
- [scripts/t11050.sh](scripts/t11050.sh) and [scripts/t11050-case2b.sh](scripts/t11050-case2b.sh): the test scripts.
- [scripts/s3-test.sh](scripts/s3-test.sh): the S3 trial.
- [screens/](screens/) and [s3/](s3/): the screenshots of the cases and of the S3 trial.

## Not covered

- Unlocking after the lock. The issue reports problems there, and this run looked only at whether the screen locks.
- Systems that still use xscreensaver, for example after an upgrade from R4.2. The Fedora 41 xscreensaver-base package ships its own `xscreensaver-systemd` helper for logind.
- The other trigger of xss-lock: the screen saver timer in the X server, 600 s here. It can lock on idle in the same way.
- Real hardware, the lid switch and S0ix.

Models used: tests by Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
