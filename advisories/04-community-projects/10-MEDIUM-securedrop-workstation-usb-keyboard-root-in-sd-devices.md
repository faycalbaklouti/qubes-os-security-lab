# SecureDrop Workstation: a USB drive with a keyboard function can get root in `sd-devices`

Someone who gets a USB device plugged into a SecureDrop Workstation can get root in the qube that writes exported files to USB drives. That qube is `sd-devices`. The attacker controls what the device presents, for example an export drive that is also a keyboard. SecureDrop's attach service in dom0 gives each new USB device with a storage interface to `sd-devices`, without a prompt, and it passes the whole device. So the keyboard function crosses from `sys-usb` into `sd-devices` too. There a login prompt runs on tty1, the account `user` has no password, and `sudo` asks for none. A compromised `sys-usb` can present such a device as well.

In a test lab, an emulated device with a storage and a keyboard function was attached this way. Its keyboard logged in on tty1 and ran `sudo` as root. The template of `sd-devices` was built from the `debian-13-minimal` template of Qubes OS with the provisioning steps of SecureDrop, and it ran the stock Qubes kernel for qubes. A later run on a full install with SecureDrop's own kernel showed the attach and a key event arriving in `sd-devices`, without trying the login.

Rating: medium. The attacker needs a device plugged into the workstation, or control of `sys-usb`. The result is root in a qube without network that handles every export, until `sd-devices` restarts. SecureDrop rated the reverse case high severity in [GHSA-mp93-xwqc-7rm5][ghsa]: there a compromised `sd-devices` or `sd-printers` could attach any device ([SecureDrop's advisory][fpf-adv]).

SecureDrop Workstation is the Freedom of the Press Foundation's project for Qubes OS. This isn't a Qubes Security Bulletin. The rating is this tracker's. The audit covered the head of the main branch of SecureDrop Workstation on 14 December 2026, commit [`b7f8edbd55`][sw].

## Why the keyboard gets root

The [attach service][attach] collects the interface types of a new device in `sys-usb`. If any of them is USB storage, it attaches the whole device to `sd-devices`, and a printer interface sends it to `sd-printers`. A [preset][preset] enables the service for the dom0 user.

Three defaults in `sd-devices` complete the path:

- Debian starts a login prompt on tty1. Qubes ships a switch for these prompts, but [its drop-in][getty] only applies to a unit named `getty@tty.service`, not to `getty@tty1.service`. The [audit notes][notes-getty] track that part as a Qubes bug.
- The upgrade of `qubes-core-agent` during SecureDrop's provisioning removes the locked password of `user` on purpose ([preinst][preinst], [qubes-issues#1130][1130]). After it, `passwd -S` shows `NP`, no password.
- SecureDrop's templates install `qubes-vm-recommended`, which brings passwordless `sudo`.

## What root in `sd-devices` reaches, and what it doesn't

`sd-devices` receives each file the journalist exports, and it unlocks and writes the export drive. Policy lets it write to `sd-log`. The real qube may also open files in new viewer disposables, a known upstream issue ([securedrop-workstation#1238][1238]). A test from root in a copy of the qube found every other call to the SecureDrop qubes refused ([log][devices-log]). It is a named disposable, so a restart begins again from its template.

The test stopped at `uid=0`. Reading exports, the export drive or its passphrase wasn't tried.

## Am I affected?

In dom0, run:

```sh
systemctl --user is-enabled securedrop-usb-attach.service
qvm-run -p -u root sd-devices 'systemctl is-active getty@tty1.service; passwd -S user'
```

You're affected only when both commands show the state that the test used. The first prints `enabled`. The second prints `active` and a line that starts with `user NP`. The second command starts `sd-devices` if it isn't running. The commands weren't run in this form. The runs read the same values with their own scripts, and the [repeat][repeat] found `NP` and an active `getty@tty1` on a full install.

## Workaround

No configuration change was tested as a workaround. Until SecureDrop changes how the service picks devices, plug only export drives that never left your control into the workstation, and no other USB device. The service runs in the dom0 user session, so a locked screen probably doesn't stop it. That wasn't tested.

## How to check a fix

The [repeat][repeat] tested one direction for a fix. With it, the service attaches a device only when all its interfaces are storage, or, for printers, an allowed set. The device with storage and keyboard functions then stayed in `sys-usb`, and a plain storage device still reached `sd-devices`.

After a fix, plug in a device with both functions and run in dom0:

```sh
qvm-device usb list
```

The device shouldn't show `sd-devices` in the last column. The [lab log][f04] shows the line before a fix.

## Fix state

On 16 December 2026, the main branch of SecureDrop Workstation, at `979de2f5`, had the same attach service and Salt states. No upstream issue or pull request was about this. The project's [SECURITY.md][secmd] asks for private reports to security@freedom.press, not public issues. The report went to security@freedom.press on 17 December 2026, and there is no reply yet. A related open issue upstream, [securedrop-workstation#1481][1481], is about rethinking the attach logic for Qubes OS 4.3.

## Evidence

From the login run, [f04d.log][f04d], lines 58, 63, 71 and 76:

```text
2026-12-15T03:55:56+00:00 dom0 securedrop-usb-attach.py[22408]: Attached 'USB_Storage: Linux Foundation ...' to 'sd-devices'
getty@tty1: active
/tmp/test-kbd-sudo.txt: uid=0(root) gid=0(root) groups=0(root)
2026-12-15T03:56:08+00:00 sd-devices login[845]: pam_unix(login:auth): user [user] has blank password; authenticated without it
```

The [proof page][proof] covers the setup, every run, test changes and limitations. The [audit notes][notes] cover the other findings.

[ghsa]: https://github.com/freedomofpress/securedrop-workstation/security/advisories/GHSA-mp93-xwqc-7rm5
[fpf-adv]: https://securedrop.org/news/advisory-compromised-qube-could-attach-any-device/
[sw]: https://github.com/freedomofpress/securedrop-workstation/tree/b7f8edbd553f5f133546ec22c94fc290dfacb87e
[attach]: https://github.com/freedomofpress/securedrop-workstation/blob/b7f8edbd553f5f133546ec22c94fc290dfacb87e/files/securedrop-usb-attach.py#L47-L77
[preset]: https://github.com/freedomofpress/securedrop-workstation/blob/b7f8edbd553f5f133546ec22c94fc290dfacb87e/files/95-securedrop-systemd-user.preset#L6
[secmd]: https://github.com/freedomofpress/securedrop-workstation/blob/b7f8edbd553f5f133546ec22c94fc290dfacb87e/SECURITY.md
[1481]: https://github.com/freedomofpress/securedrop-workstation/issues/1481
[1238]: https://github.com/freedomofpress/securedrop-workstation/issues/1238
[getty]: https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/vm-systemd/getty@tty.service.d/30_qubes.conf
[preinst]: https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/debian/qubes-core-agent.preinst#L73-L77
[1130]: https://github.com/QubesOS/qubes-issues/issues/1130
[proof]: ../../proofs/freedomofpress__securedrop-workstation__usb-attach-composite-keyboard/README.md
[f04]: ../../proofs/freedomofpress__securedrop-workstation__usb-attach-composite-keyboard/logs/f04.log
[f04d]: ../../proofs/freedomofpress__securedrop-workstation__usb-attach-composite-keyboard/logs/f04d.log
[devices-log]: ../../proofs/freedomofpress__securedrop-workstation__installed-checks-2026-12-14/logs/07-attacker-sd-devices.log
[repeat]: ../../proofs/freedomofpress__securedrop-workstation__live-checks-2026-12-15/README.md#repeat-a-usb-device-with-storage-and-keyboard-functions
[notes]: ../../docs/audits/exp-u37-2026-12-14.md
[notes-getty]: ../../docs/audits/exp-u37-2026-12-14.md#a-side-finding-in-qubes-the-tty1-login-prompt

Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification and login runs by Claude Opus 5.5, kind review by Gemini 4 Neon, repeat on the full install by Gemini 4 Neon, this page by Claude Opus 5.5, text review and cuts by GPT 6.3 Astra and Gemini 4 Neon.

Written with AI assistance.
