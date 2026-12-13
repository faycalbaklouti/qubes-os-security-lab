# xss-lock overrides xfce4-screensaver's "Lock screen with system sleep" (QubesOS/qubes-issues#11050)

On Qubes OS 4.3 two programs lock the screen for sleep. `xfce4-settings-qubes` autostarts `xss-lock xflock4` (`/etc/xdg/autostart/xfce4-xss-lock.desktop`), and xfce4-screensaver listens to logind itself and takes its own sleep inhibitor. Both are listed by `systemd-inhibit --list` in a default R4.3.2 session:

```
xfce4-screensaver   1000 user 26418 xfce4-screensav sleep   Locking screen before sleep   delay
xss-lock            1000 user 26412 xss-lock        sleep   Lock screen first             delay
```

xss-lock runs `xflock4` (which asks xfce4-screensaver to lock) before every suspend, so the "Lock screen with system sleep" option of xfce4-screensaver has no effect.

## Result

The user turned off "Lock screen with system sleep" (`/lock/sleep-activation = false`); dom0 was suspended with `systemctl suspend` and woken 8 s later.

| Session | Screen after resume |
|---|---|
| stock (xss-lock running, as autostarted) | locked: unlock prompt on the next key ([screens/1-stock-after-key.png](screens/1-stock-after-key.png)) |
| xss-lock stopped | not locked: the desktop is back ([screens/2b-no-xss-lock-after-wake-super-m.png](screens/2b-no-xss-lock-after-wake-super-m.png)) |
| xss-lock stopped, option back on (the default) | locked by xfce4-screensaver alone ([screens/3-no-xss-lock-default-after-key.png](screens/3-no-xss-lock-default-after-key.png)) |

So xfce4-screensaver handles lock-on-sleep by itself, and xss-lock only adds a second lock that ignores the user's choice. The case 2 run was repeated ([suspend-test-case2-repeat.log](suspend-test-case2-repeat.log)) to get a frame of the unlocked desktop with the panel; the first case 2 frame was taken before the panel had redrawn after resume.

Not tested: systems that still use xscreensaver (for example upgraded from R4.2; Fedora 41's xscreensaver-base ships its own `xscreensaver-systemd` helper for logind), and xss-lock's other trigger, the X server's screen saver timer (600 s here), which can lock on idle in the same way. Real hardware, lid switch and S0ix were not tested.

## Nested S3 in the lab

This was the first S3 suspend/resume in our nested labs: Xen 4.19.6 under QEMU 8.2.2/KVM completes S3 and wakes on QMP `system_wakeup` (the q35 machine advertises S3; [scripts/boot-lab-if9.sh](scripts/boot-lab-if9.sh) only makes `ICH9-LPC.disable_s3=0` explicit). The Qubes suspend hooks ran, sys-net (HVM) and sys-firewall (PVH) came back, and qrexec worked after resume ([s3/first-nested-s3-trial.log](s3/first-nested-s3-trial.log)):

```
(XEN) Preparing system for ACPI S3 state.
(XEN) Entering ACPI S3 state.
(XEN) Finishing wakeup from ACPI S3 state.
(XEN) Enabling non-boot CPUs  ...
systemd-sleep[38309]: System returned from sleep operation 'suspend'.
```

## Environment

Nested Qubes OS 4.3.2 lab: dom0 Linux 6.18.64-1.qubes.fc41, Xen 4.19.6, KSM on at L0. dom0 packages: xss-lock-0.3.0^20140302git1e158fb20108-5.fc41, xfce4-screensaver-4.18.4-5.fc41, xfce4-session-4.18.4-3.fc41, xfce4-settings-qubes-4.2.5-1.fc41, xfce4-power-manager-4.18.4-2.fc41. Scripts: [scripts/t11050.sh](scripts/t11050.sh), [scripts/t11050-case2b.sh](scripts/t11050-case2b.sh), [scripts/s3-test.sh](scripts/s3-test.sh). Full output: [suspend-tests.log](suspend-tests.log).
