# SecureDrop Workstation: a USB stick's keyboard gets root in sd-devices

An attacker who gets a malicious USB device plugged into a journalist's workstation can get root in sd-devices, the qube that handles exported submissions, with no prompt. The attacker controls the device's interfaces and the keys it types, for example by supplying or swapping an export drive. Qubes OS keeps such a device in sys-usb. SecureDrop's dom0 daemon attaches the whole device to sd-devices as soon as one of its interfaces is mass storage, so the keyboard crosses from sys-usb into sd-devices. It then logs in on the console as `user`, whose password is blank after provisioning, and sudo asks for no password. I showed this on Qubes OS 4.3.2 with the daemon from securedrop-workstation `main` (b7f8edbd55) and an sd-devices built from the project's own template steps. What an attacker does next with root there, such as reading exported files or capturing the export drive passphrase, wasn't shown, because the test system had no export stack.

## Result

| Step | What happened | Log |
|---|---|---|
| Plug a test device with a mass-storage and a boot-keyboard interface into sys-usb | dom0: `securedrop-usb-attach.py[22408]: Attached 'USB_Storage: Linux Foundation ...' to 'sd-devices'`; `qvm-device usb list`: `sd-devices (attached)` | `logs/f04d.log` |
| The device types `user` and Enter | sd-devices: `pam_unix(login:auth): user [user] has blank password; authenticated without it`, `session opened for user user(uid=1000)` | `logs/f04d.log` |
| The device types `sudo -n id >/tmp/test-kbd-sudo.txt` | `/tmp/test-kbd-sudo.txt: uid=0(root) gid=0(root) groups=0(root)`; `sudo[955]: user : TTY=tty1 ; PWD=/home/user ; USER=root ; COMMAND=/usr/bin/id` | `logs/f04d.log` |

## Why it works

- The event handler of the daemon (`on_usb_added()` in `files/securedrop-usb-attach.py`) attaches a device when any one interface is storage or printer. The udev rule it replaced in 1.9.1 matched any interface too (`ENV{ID_USB_INTERFACES}=="*:0806??:*"`), so the behaviour is older than 1.9.1.
- Debian enables a getty on tty1, and the Qubes switch for console gettys never applies to it. That switch is a drop-in in `getty@tty.service.d`, which systemd reads only for a unit named `getty@tty.service`. So tty1 always shows a login prompt (`logs/template-debian-13-minimal-offline.log`, `logs/f04b.log`).
- The shipped minimal Debian template locks the `user` account, with `user:!` in its shadow file. The provisioning state `upgrade-all-packages` runs a dist-upgrade, which moves qubes-core-agent from 4.3.46 to 4.3.48. Its preinst then clears the locked password on purpose, for console logins (qubes-issues#1130). Debian PAM accepts the blank password through `nullok`, and the log shows `after dist-upgrade: user NP`.
- The base template state installs `qubes-vm-recommended`, which pulls in passwordless sudo. The log lists `(ALL) ... NOPASSWD: ALL` for `user`.

A fix has to keep devices with other interfaces out of sd-devices. For example, the daemon could attach automatically only when every interface is mass storage (or printer, for sd-printers) and leave other devices in sys-usb. A second layer would mask the tty1 getty or lock `user` in the sd-* templates.

## Test system

| Item | Value |
|---|---|
| Qubes OS | 4.3.2 nested under KVM, Xen 4.19.6, dom0 kernel 6.18.64-1, qubes-core-dom0 4.3.53, python3-qubesadmin 4.3.36, qubes-usb-proxy-dom0 4.3.6 (`logs/setup.log`) |
| SecureDrop dom0 side | the eight qrexec policy files and `files/securedrop-usb-attach.py` from `main` b7f8edbd55, installed by hand (sha256 in the logs) |
| sd-devices | named disposable of `sd-devices-dvm` with the tags of `sd-devices.sls` |
| sd-devices template | `debian-13-minimal` 4.3.0-202607181310 (sha256 `9a43582a...4bd9`) plus the steps of `sd-base-template-packages.sls`, run by hand: apt.freedom.press `trixie main`, a dist-upgrade, `qubes-vm-recommended` and `securedrop-workstation-config` 1.8.0+trixie |
| Kernel in sd-devices | stock Qubes VM kernel 6.18.64-1 |
| Test device | a Linux USB gadget in sys-usb with one mass-storage and one boot-keyboard function (`scripts/gadget.sh`) |

An earlier run on a sd-devices based on `debian-13-xfce` showed the same login (`logs/f04c.log`). It also showed the key events arriving at the input layer of the qube (`logs/f04-evread.out`).

## Not covered

- The grsec kernel of SecureDrop wasn't booted, because the test dom0 had no `grub2-xen-pvh`. Its package ships the USB keyboard drivers, with virtual terminals and keyboard input built in (`logs/grsec-kernel-package-offline.log`). Its USB lockdown option is only a runtime switch, and sd-devices can't turn it on because it needs export drives.
- Without that kernel, the postinst of `securedrop-workstation-config` stopped at restarting `paxctld`, which ships with the kernel package. So its mime-file copies didn't run. That postinst doesn't touch accounts, PAM, sudo or gettys (`logs/final.log`).
- The template was provisioned by hand, following the Salt states, not by `sdw-admin --apply`.
- Through the USB proxy of this test system, key releases reached the qube about half a second after the press. Autorepeat then turned the first typed name into `hellorrrrrrrrrrrrrroooooooooooooott` (`logs/f04b.log`). For the later runs I raised the autorepeat delay of the test keyboard in sd-devices to 3 s (`scripts/f04d.sh`). Real hardware wasn't tried.

In these logs, lab host names, lab paths and run identifiers were replaced by neutral names, for example `<lab-host>` and `TEST`. The rebuilt template appears as `sd-base-recipe`. Nothing else was changed.

Models used: finding by Gemini 4 Neon and Gemini 4 Carbon with Claude Opus 5.5 (the composite attach), verification, console-login test and text by Claude Opus 5.5.
