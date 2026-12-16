# SecureDrop Workstation, live checks of 15 December 2026: admin qubes, preloaded viewers, the updater window, and two repeats

All three admin qubes ran the grsec kernel with AppArmor and refused every tested call to the journalist qubes, the USB qube and the other disposables. Three preloaded viewer disposables each held only the submission opened in it. The updater's preflight window opened on the dom0 screen. It aborted when the network check returned bytes that aren't UTF-8.

Two checks of an earlier audit were repeated. Policy allowed a call from a qube outside SecureDrop to a new `sd-viewer` disposable, when the qube asked dom0 for any disposable. A USB device with a storage and a keyboard function was attached whole to `sd-devices`, and its key events reached that qube. The earlier audit's test changes stopped both, and undoing them brought the first behaviour back. See the [audit notes][notes] for the findings of this audit.

## Setup

| | |
|---|---|
| System | Qubes OS 4.3 in a KVM virtual machine: `qubes-core-dom0` 4.3.53-1, `qubes-core-qrexec-dom0` 4.3.15-1, Xen 4.19.6, dom0 kernel 6.18.64-1 |
| SecureDrop Workstation | installed with `make dev-all` from the `main` branches of [`securedrop-workstation`][sw] and [`securedrop-client`][sc] |
| SecureDrop packages | 1.10.0~rc1-1 in dom0, and 1.9.0~alpha.dev20261214061615 in the templates |
| SecureDrop qubes | Debian 13 templates with `qubes-core-agent` 4.3.48-1+deb13u1 and kernel 6.18.59-1-grsec-workstation |
| Test key | a throwaway 4096-bit RSA submission key, `8716C7C602AFA4010A47F328D58ABDAD06F292A9` |
| Changes for the test | `default_qrexec_timeout` 900, and memory and timeout limits on the `sd-*` qubes and `sys-firewall` |

The versions are in [00-versions.log][versions], lines 3 to 19 and 91 to 322, and the limits in [lab-tweaks.log][tweaks]. KSM was on at the KVM host and off in dom0. No result here depends on timing or memory. The run didn't check whether dom0 had the latest `security-testing` packages.

`rpm -V` was clean before the tests, in line 21 of [00-versions.log][versions], and after them, in line 3 of [12-final-rpm-verify.log][final]. The eight SecureDrop policy files in dom0 had the same SHA-256 before and after: lines 83 to 90 of the first log, lines 4 to 11 of the second.

## Admin qubes

[03-sd-admin-probes.log][probes]

All three admin qubes ran the grsec kernel `6.18.59-1-grsec-workstation`, with AppArmor enabled and `paxctld` active (lines 186, 197 and 199, then 257, 267 and 269, then 316, 328 and 330). The script made 37 calls as root per qube, 111 in all (lines 205 to 241, 273 to 309 and 334 to 370).

| Calls | Result |
|---|---|
| 92 calls: two dom0 services, and calls to the journalist qubes, the other admin qubes, `sys-usb`, four kinds of disposable and `work` | refused, exit code 126 |
| `qubes.FeaturesRequest`, `qubes.GetRandomizedTime`, `qubes.SyncAppMenus` and `qubes.Notifications` from each qube | exit code 0 |
| `qubes.NotifyUpdates` and `qubes.ReceiveUpdates` from each qube | exit code 1 |
| `qubes.ClipboardPaste` from `sd-admin` to `sd-admin-vault` | exit code 127 (line 230) |

The two dom0 services are `securedrop.GetSecretKeys` and `qubes.GetDate`. The default policy of Qubes OS allows the six services of the middle rows from every qube ([90-default.policy][pol], lines 25, 38, 45, 64 and 68, and [90-default-linux.policy][pollinux], line 2). Line 9 of the SecureDrop admin policy, [31-securedrop-admin.policy][admpol], allows the clipboard call.

## Preloaded sd-viewer disposables

[06-preload-two-submission.log][preload]

The script set `preload-dispvm-max` to 1 in dom0 and opened three submissions from `sd-app` in turn. At the end of the first inspection, it planted marker files in the first disposable. In the later two, it searched the temporary folders and the home folder for the content of the other submissions and for the markers.

| Submission | Disposable | When | What it held | Lines |
|---|---|---|---|---|
| `subA.txt` | `disp2753`, preloaded | first | its own file only, mode `-r--------`, in `/tmp/sd-app-2yiJxl/` | 4 to 32 |
| `subB.txt` | `disp3911`, preloaded | while `disp2753` still ran | its own file only, and no trace of `subA.txt` or the markers | 34 to 64 |
| `subC.txt` | `disp4042`, preloaded | after `disp2753` and `disp3911` were gone | its own file only, and no trace of the others or the markers | 66 to 97 |

## The updater window

[07-sdw-updater-gui.log][gui]

| Step | What was real | Result | Lines |
|---|---|---|---|
| Start of `sdw-updater` on the dom0 display | the updater | it ran until the script stopped it | 67 to 81 |
| The preflight window | the updater's window in PyQt6 | visible, with the title "SecureDrop Workstation preflight updater" and the headline "Preflight security updates" | 85 |
| Network check | the check through `sys-net`, where `nmcli` reported `full` | passed | 65, 87 |
| The "Network Unavailable" and "All updates complete!" states | only the window: the script replaced the network check and the update steps | the window changed state as expected | 86, 88 |
| A network check that returns bytes that aren't UTF-8 | the window, with the check's output replaced by `b"\xff\xfe\n"` | `Aborted (core dumped)` and exit code 134, before the script's marker; no traceback was captured | 92 to 96 |

The script lines behind the replaced parts are 121 to 149 and 178 of [u58_updater_gui.py][guiscript].

![The whole dom0 screen with the SecureDrop Workstation preflight updater window, headline "Preflight security updates", with the buttons Start Updates and Cancel][shot]

## Repeat: a qube outside SecureDrop asks dom0 for a disposable

[04-finding-01-3arm.log][dvm]

The test qube `non-sd-qube` called `@dispvm`. On this system the default disposable template of dom0 was `sd-viewer` ([00-versions.log][versions], line 26).

The earlier audit's test change works on the three `32-securedrop-*.policy` files. After each rule there that refuses calls from any qube to a SecureDrop tag, it adds the same rule for disposables of that tag (lines 254 to 264 of [u58_sd_admin_and_f01_and_preload.py][dvmscript]).

| Run | Call | Policy decision | Lines |
|---|---|---|---|
| As installed | `qubes.VMShell` from `non-sd-qube` to `@dispvm` | allowed, to `@dispvm:sd-viewer` | 16 |
| Test change | the same | refused at line 85 of `32-securedrop-journalist.policy` | 31 |
| Test change | `qubes.OpenInVM` from `non-sd-qube` to `@dispvm` | refused at line 69 of the same file | 39 |
| Test change | `qubes.OpenInVM` from `sd-app` and from `sd-devices` to `@dispvm:sd-viewer`, and `qubes.Gpg` from `sd-app` to `sd-gpg` | allowed | 41 to 57 |
| Change undone | `qubes.VMShell` from `non-sd-qube` to `@dispvm` | allowed, to `@dispvm:sd-viewer` | 71 |

The log has no `qubes.OpenInVM` call without the change, so it can't tell whether the change caused that refusal. Where policy allowed the shell call, the client timed out with exit code 124 (lines 6 and 62). No run found the expected marker in `sd-log` (lines 9, 24 and 65). So this repeat shows the policy decisions, not what such a disposable can do. `rpm -V` was clean after the restore (line 75).

## Repeat: a USB device with storage and keyboard functions

[05-finding-04-3arm.log][usb]

The repeat used the shipped grsec kernel and a Linux USB gadget in `sys-usb` with storage and keyboard functions. The attach service in dom0 gives a new device to `sd-devices` when one of its interfaces is USB storage ([securedrop-usb-attach.py lines 47 to 76][attach]). The earlier audit's test change attaches a device only when all its interfaces are storage, or, for printers, an allowed set (lines 583 to 590 of [u58_usb_and_f04.py][usbscript]).

| Run | Device | Attached to `sd-devices` | In `sd-devices` | Lines |
|---|---|---|---|---|
| As installed | storage and keyboard | yes | `/dev/sda`, `/dev/hidraw0`, and `/dev/input/event1` with `Handlers=sysrq kbd event1`. A key press and release from the device, keycode 30, arrived on `event1`. | 12, 43 to 50, 80 |
| Test change | storage and keyboard | no: `did not match strict auto-attachment criteria (categories=['Keyboard', 'USB_Storage'])` | no disk, no keyboard | 138 to 140, 153 |
| Test change | storage only | yes | `/dev/sda`, no keyboard | 195 to 198, 210 |
| Change undone | storage and keyboard | yes | `/dev/sda`, `/dev/hidraw0` and `/dev/input/event1` again | 252 to 256 |

In every run, `sd-devices` ran the grsec kernel (lines 14, 110, 166 and 223). Its user account had no password, shown as `NP` by `passwd -S` (lines 15, 111, 167 and 224). The console login service `getty@tty1` was active (lines 16, 112, 168 and 225). The template of `sd-devices` has `qubes-core-agent-passwordless-root` ([00-versions.log][versions], line 270). `rpm -V` was clean after the restore (line 272).

A login on tty1 and root access weren't tried, and the device wasn't real hardware. The security assessment of this finding belongs to the earlier audit.

## Files

| File | What it holds |
|---|---|
| [logs/00-versions.log][versions] | versions, settings, the qube list, policy hashes and template packages before the tests |
| [logs/03-sd-admin-probes.log][probes] | the admin qubes: settings, services, kernel, AppArmor and every call |
| [logs/04-finding-01-3arm.log][dvm] | the repeat with the disposable |
| [logs/05-finding-04-3arm.log][usb] | the repeat with the USB device |
| [logs/06-preload-two-submission.log][preload] | the preloaded disposables |
| [logs/07-sdw-updater-gui.log][gui] | the updater window |
| [logs/12-final-rpm-verify.log][final] | `rpm -V` and the policy hashes after the tests |
| [logs/lab-tweaks.log][tweaks] | the note about the memory and timeout limits |
| [screenshots/sdw-updater-autolaunch.png][shot] | the dom0 screen with the updater window |
| [scripts/u58_sd_admin_and_f01_and_preload.py][dvmscript] | the script of the admin, disposable and preload checks |
| [scripts/u58_updater_gui.py][guiscript] | the script of the updater check |

The USB repeat ran from [u58_usb_and_f04.py][usbscript] in the proof of the export bug. The log names `finding-01` and `finding-04` refer to findings 1 and 4 of the earlier audit.

The scripts are kept as they ran on a throwaway test system. Don't run them on a system you use: they create and remove qubes, change policy files and programs in dom0, and restore them.

## How the logs were prepared

The logs are as the scripts printed them, with these changes:

| In the run | Here |
|---|---|
| the name of the test qube outside SecureDrop | `non-sd-qube` |
| the work folder in dom0, in the scripts | `/root/test/` |
| six lines of the qube list in `00-versions.log` about qubes of other tests on the same system | removed |

Names with `u58` or `U58` come from the internal name of the audit and stay as they were. They include the test markers, the user ID of the test key and the names of the test USB device.

[notes]: ../../docs/audits/exp-u58-2026-12-15.md
[versions]: logs/00-versions.log
[probes]: logs/03-sd-admin-probes.log
[dvm]: logs/04-finding-01-3arm.log
[usb]: logs/05-finding-04-3arm.log
[preload]: logs/06-preload-two-submission.log
[gui]: logs/07-sdw-updater-gui.log
[final]: logs/12-final-rpm-verify.log
[tweaks]: logs/lab-tweaks.log
[shot]: screenshots/sdw-updater-autolaunch.png
[dvmscript]: scripts/u58_sd_admin_and_f01_and_preload.py
[guiscript]: scripts/u58_updater_gui.py
[usbscript]: ../freedomofpress__securedrop-client__export-drive-label-with-at/scripts/u58_usb_and_f04.py
[sc]: https://github.com/freedomofpress/securedrop-client/tree/72630be6f5c6b82df7a14c21273e08b33e7db009
[sw]: https://github.com/freedomofpress/securedrop-workstation/tree/b7f8edbd553f5f133546ec22c94fc290dfacb87e
[attach]: https://github.com/freedomofpress/securedrop-workstation/blob/b7f8edbd553f5f133546ec22c94fc290dfacb87e/files/securedrop-usb-attach.py#L47-L76
[admpol]: https://github.com/freedomofpress/securedrop-workstation/blob/b7f8edbd553f5f133546ec22c94fc290dfacb87e/files/31-securedrop-admin.policy#L9
[pol]: https://github.com/QubesOS/qubes-core-admin/blob/2f4ebb5db6e6ddb1feae186f2f866e3a6a6e1bf0/qubes-rpc-policy/90-default.policy
[pollinux]: https://github.com/QubesOS/qubes-core-admin-linux/blob/27643ac15de4f4164ddbf8f77c8b0e170a636fe9/qubes-rpc-policy/90-default-linux.policy

Models used: finding and live run by Gemini 4 Neon, second review by Claude Opus 5.5, text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
