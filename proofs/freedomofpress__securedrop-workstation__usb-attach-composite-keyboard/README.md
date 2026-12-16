# SecureDrop Workstation: a USB device with storage and keyboard functions is attached whole to `sd-devices`

SecureDrop's USB attach service in dom0 passed a USB device with a storage function and a keyboard function, keyboard included, to the qube that handles exports, without a prompt. That qube is `sd-devices`. Its template was built from the `debian-13-minimal` template of Qubes OS with the provisioning steps of SecureDrop. There the keyboard of the device logged in on tty1 as `user` with no password, and `sudo` then ran as root. That run used the stock Qubes kernel for qubes, and the device was emulated in `sys-usb`.

The [advisory][adv] has the impact, a check for your own system and the fix state. A later audit repeated the attach on a full install with SecureDrop's own kernel: see [the repeat][repeat].

## What the logs show

| Step | Result | Log and lines |
|---|---|---|
| The attach service gives the device to `sd-devices` | `sys-usb:2-1  USB_Storage: Linux Foundation Multifunction Composite Gadget  sd-devices (attached)` | [f04.log][f04], 106 to 107 |
| The service logs it | `Attached 'USB_Storage: Linux Foundation ...' to 'sd-devices'` | [f04.log][f04], 110 and 113, and [f04-daemon.out][daemon] |
| A login prompt runs on tty1 of `sd-devices` | `getty@tty1: active` | [f04.log][f04], 128, and [f04d.log][f04d], 63 |
| The account `user` has no password after the upgrade step of SecureDrop's provisioning | `user NP 2026-07-18 0 99999 7 -1` | [f04d.log][f04d], 24 and 60 |
| The keyboard logs in | `pam_unix(login:auth): user [user] has blank password; authenticated without it` | [f04d.log][f04d], 76 to 77 |
| `sudo` runs as root | `uid=0(root) gid=0(root) groups=0(root)` | [f04d.log][f04d], 71 and 79 |

The same login worked on a stand-in template based on `debian-13-xfce` ([f04c.log][f04c], lines 26 to 27).

## Setup

| | |
|---|---|
| System | Qubes OS 4.3.2 in a KVM virtual machine: Xen 4.19.6-7, dom0 kernel 6.18.64-1, `qubes-core-dom0` 4.3.53, `qubes-core-qrexec-dom0` 4.3.15, `qubes-usb-proxy-dom0` 4.3.6 ([setup.log][setup], lines 3 to 18) |
| SecureDrop parts | the eight dom0 policy files and `files/securedrop-usb-attach.py` from [`securedrop-workstation` at `b7f8edbd55`][sw], the head of `main` on 14 December 2026; the policy hashes are in [setup.log][setup], lines 28 to 35 |
| Qubes | stand-in qubes with SecureDrop's names, tags and properties; `sd-devices` is a named disposable of `sd-devices-dvm`, as in SecureDrop's [Salt state][sls] ([f04.log][f04], lines 7 to 9) |
| Template of the login run | built from Qubes' `debian-13-minimal` 4.3.0-202607181310 with the steps of SecureDrop's [`sd-base-template-packages.sls`][pkgsls] ([f04d.log][f04d], lines 2 to 38) |
| Kernel of the login run | the stock Qubes kernel for qubes, 6.18.64-1 ([f04d.log][f04d], line 53) |
| USB device | a Linux USB gadget in `sys-usb` (`dummy_hcd`) with one mass-storage function and one keyboard function |

The template steps were the package repository of SecureDrop, then `apt-get dist-upgrade`, which upgraded `qubes-core-agent` from 4.3.46 to 4.3.48 ([f04d.log][f04d], lines 21 to 22). Then came `qubes-vm-recommended`, which pulled in the package for passwordless root (lines 35 to 38). The last step installed `securedrop-workstation-config` 1.8.0+trixie.

SecureDrop Workstation itself wasn't installed for these runs. The setup script of `securedrop-workstation-config` stopped when it tried to restart `paxctld` ([final.log][final], lines 2 to 7). That service comes with the kernel package of SecureDrop, which this run didn't install. The rest of that script only copies desktop and MIME files.

KSM was on at the KVM host and off in dom0. No result depends on memory. The only timing problem was a late key release.

## Changes for the test

The autorepeat delay of the test keyboard in `sd-devices` was raised to 3 seconds. Key releases arrived about half a second late through the USB proxy of the virtual machine, and without the change the keys repeated ([f04b.log][f04b]). The lab also stopped `sys-whonix`, raised the qrexec timeout of lab qubes and turned off the update check ([setup.log][setup], lines 27, 37 and 60).

## The first run

The first run used a full install from `make dev-all`. The attach service was enabled ([09-usb-composite-and-export.log][first09], line 5). But `sd-devices` didn't start within 1800 seconds (lines 20 to 21). A later attach attempt failed with a qrexec timeout ([verify-finding-04.log][first04], line 8). So that run showed no key reaching `sd-devices`. The runs above replace it.

## How to reproduce

Plug a USB device that has both a storage function and a keyboard function into the workstation while the attach service runs. In dom0, `qvm-device usb list` then shows it attached to `sd-devices`, as in [f04.log][f04], lines 106 to 107. To see the other conditions on your own system without a test device, use the checks in the [advisory][adv-check].

The logs record what the unpublished device and typing scripts did.

## Not tested

- SecureDrop's own kernel with the login. Its package was read offline: `CONFIG_VT=y`, `CONFIG_USB_HID=m`, and the grsecurity option that blocks new USB devices built in but not forced on ([grsec-kernel-package-offline.log][grsec], lines 4 to 8, 23, 26 and 30 to 31). The [repeat][repeat] booted that kernel on a full install and saw the attach and a key event in `sd-devices`, but it tried no login.
- A template made by SecureDrop's installer, `sdw-admin --apply`. The template here was built by hand with the same steps.
- Real hardware and a real USB device.
- What root in `sd-devices` can reach, such as exported files, the export drive or its passphrase.
- `sd-printers`, which the service treats the same way for printer interfaces.
- Releases before 1.9.1, which attached devices with a udev rule instead of this service.

## Files

| File | What it holds |
|---|---|
| [logs/setup.log][setup] | dom0 versions, default disposables, policy hashes and the stand-in qubes |
| [logs/f04.log][f04] | the attach with a stand-in template based on `debian-13-xfce`, the device list, the service output and the state of `getty@tty1` |
| [logs/f04b.log][f04b] | the first login attempt with the default autorepeat, and the unit file behind `getty@tty1` |
| [logs/f04c.log][f04c] | the login on the stand-in template |
| [logs/f04d.log][f04d] | the template built from `debian-13-minimal`, the attach, the login and `sudo` |
| [logs/f04-daemon.out][daemon] | the output of the attach service |
| [logs/f04-evread.out][evread] | key events read in `sd-devices` |
| [logs/final.log][final] | the packages left half configured in the built template, a policy check of another finding, and the stock policy restored |
| [logs/grsec-kernel-package-offline.log][grsec] | SecureDrop's kernel package, read offline |
| [logs/template-debian-13-minimal-offline.log][tpl] | Qubes' `debian-13-minimal` template, read offline: `getty@tty1` is enabled (lines 9 to 10) |
| [logs/first-run/09-usb-composite-and-export.log][first09] and [logs/first-run/verify-finding-04.log][first04] | the first run on a full install |

The logs are unchanged from the runs.

[adv]: ../../advisories/04-community-projects/10-MEDIUM-securedrop-workstation-usb-keyboard-root-in-sd-devices.md
[adv-check]: ../../advisories/04-community-projects/10-MEDIUM-securedrop-workstation-usb-keyboard-root-in-sd-devices.md#am-i-affected
[repeat]: ../freedomofpress__securedrop-workstation__live-checks-2026-12-15/README.md#repeat-a-usb-device-with-storage-and-keyboard-functions
[f04]: logs/f04.log
[f04b]: logs/f04b.log
[f04c]: logs/f04c.log
[f04d]: logs/f04d.log
[daemon]: logs/f04-daemon.out
[evread]: logs/f04-evread.out
[final]: logs/final.log
[setup]: logs/setup.log
[grsec]: logs/grsec-kernel-package-offline.log
[tpl]: logs/template-debian-13-minimal-offline.log
[first09]: logs/first-run/09-usb-composite-and-export.log
[first04]: logs/first-run/verify-finding-04.log
[sw]: https://github.com/freedomofpress/securedrop-workstation/tree/b7f8edbd553f5f133546ec22c94fc290dfacb87e
[sls]: https://github.com/freedomofpress/securedrop-workstation/blob/b7f8edbd553f5f133546ec22c94fc290dfacb87e/securedrop_salt/sd-devices.sls#L15-L55
[pkgsls]: https://github.com/freedomofpress/securedrop-workstation/blob/b7f8edbd553f5f133546ec22c94fc290dfacb87e/securedrop_salt/sd-base-template-packages.sls

Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification, login runs and offline checks by Claude Opus 5.5, kind review by Gemini 4 Neon, repeat on the full install by Gemini 4 Neon, this page by Claude Opus 5.5, text review and cuts by GPT 6.3 Astra and Gemini 4 Neon.

Written with AI assistance.
