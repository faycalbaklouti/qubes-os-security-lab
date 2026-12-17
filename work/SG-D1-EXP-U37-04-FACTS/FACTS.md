# Fact sheet: the keyboard function of a USB storage device reaches sd-devices in SecureDrop Workstation

## Form of the text

- A private security report by email to <email>. SecureDrop Workstation's SECURITY.md asks for vulnerability reports by private email to that address (GPG optional) and asks people not to file a public issue. It is one mail to a security contact, not a mailing-list post.
- Plain text. The first two lines are `To: <email>` and `Subject: <subject>`, then a blank line, then the body. No Markdown headings, bold, tables, HTML or folds. Wrap prose at 72 columns. Keep each URL, each quoted log line and the last two lines on one line each. Indent quoted log lines by two spaces.
- The subject is plain: no tag such as [sec:mid] and no function name. It names what both runs below showed: the keyboard function of a USB storage device reaches sd-devices without a prompt.
- The first paragraph gives the security grounds: who the attacker is and what they control, the boundary crossed, the precondition, and what was shown.
- Use "I" for what the audit did. Say "probably" where a statement is an inference, as marked below.
- End with exactly these two lines, the first one unwrapped:

Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification and the login run by Claude Opus 5.5, full-install run by Gemini 4 Neon, checked by Claude Opus 5.5, rating review by Gemini 4 Neon and GPT 6.3 Astra, text by Claude Opus 5.5, text review by GPT 6.3 Astra and Gemini 4 Neon.
Written with AI assistance.

## Readers

The security team of Freedom of the Press Foundation and the SecureDrop Workstation developers. They know their code and Qubes OS well. They wrote the dom0 attach service for release 1.9.1 after their advisory GHSA-mp93-xwqc-7rm5, and they wrote issue #1481 about the attach design.

## Security grounds

- Attacker: someone who gets a USB device plugged into a SecureDrop Workstation, for example an export drive that was tampered with or swapped while it was out of the journalist's hands. They control which functions (USB interfaces) the device presents and which keys its keyboard function types. An attacker who has already compromised sys-usb can present such a device too, with no hardware.
- Boundary: the device's keyboard function crosses from sys-usb into sd-devices, the offline qube that receives every file a journalist exports and that unlocks and writes the export drive.
- Precondition: the default setup. A systemd preset enables the dom0 user service securedrop-usb-attach, and it attaches devices without a prompt. Someone has to plug the device in, or control sys-usb. The service runs in the dom0 user session, so a locked screen probably doesn't stop it (not tested).
- Effect and its limits: root in sd-devices until sd-devices restarts. sd-devices has no network and is a named disposable, so a restart begins again from its template. Policy lets sd-devices write to sd-log, and it may also open files in new viewer disposables, a known upstream issue (freedomofpress/securedrop-workstation#1238). From root in a copy of the qube, every other call to the SecureDrop qubes was refused. Reading exported files, the export drive or its passphrase wasn't tried.

## Cause

- The service collects the interface categories of each new USB device in sys-usb. If any one of them is USB storage, it attaches the whole device to sd-devices. If any one is a printer, it attaches the whole device to sd-printers. Attaching passes every interface of the device, so a keyboard function goes along. `on_usb_added()` in `files/securedrop-usb-attach.py` is the only place that decides.
- Code at the audited commit: https://github.com/freedomofpress/securedrop-workstation/blob/b7f8edbd553f5f133546ec22c94fc290dfacb87e/files/securedrop-usb-attach.py#L47-L56
- Not a regression of 1.9.1: the udev rule that the service replaced matched any interface the same way.
- Three defaults in sd-devices turn the keyboard into root:
  1. Debian starts a login prompt on tty1 (getty@tty1 is enabled in the debian-13-minimal template of Qubes OS). Qubes ships a switch meant to turn these prompts off, but it doesn't apply to getty@tty1. That is a Qubes bug, tracked separately.
  2. SecureDrop's provisioning upgrades qubes-core-agent (from 4.3.46 to 4.3.48 in the test). Its upgrade script removes the locked password of `user` on purpose (QubesOS/qubes-issues#1130). After it, `passwd -S user` shows NP, no password.
  3. SecureDrop's templates install qubes-vm-recommended, which brings passwordless sudo.

## What #1481 already covers, and what is new

- freedomofpress/securedrop-workstation#1481, https://github.com/freedomofpress/securedrop-workstation/issues/1481, lists "A malicious device is auto-attached to sd-devices" under the threat model of the current design, and proposes "confirm-once, then auto-attach".
- New here: the attach takes the whole device, so a storage device's keyboard function comes along, and with the three defaults that keyboard gets root in sd-devices without any exploit.

## What was shown: two runs, keep them apart

Run 1, the login run. Qubes OS 4.3.2 in a virtual machine. SecureDrop Workstation itself wasn't installed: the attach service and the eight dom0 policy files came from main at b7f8edbd55 (the head of main on 14 Dec 2026), and stand-in qubes carried SecureDrop's names, tags and properties. A USB gadget emulated in sys-usb had one storage and one keyboard function.
- The service attached the device to sd-devices.
- sd-devices ran from a template I built from the debian-13-minimal template of Qubes OS with the steps of SecureDrop's sd-base-template-packages.sls. It ran the stock Qubes kernel for qubes (6.18.64-1), not SecureDrop's kernel.
- getty@tty1 was active, and `user` had no password.
- The device's keyboard logged in on tty1 as `user`, and `sudo -n id` then ran as root.
- One test change: the autorepeat delay of the test keyboard in sd-devices was raised to 3 seconds, because key releases arrived late through the emulated USB path. The proof page has the details.
- Decisive lines (quote these three, indented):

  2026-12-15T03:55:56+00:00 dom0 securedrop-usb-attach.py[22408]: Attached 'USB_Storage: Linux Foundation ...' to 'sd-devices'
  2026-12-15T03:56:08+00:00 sd-devices login[845]: pam_unix(login:auth): user [user] has blank password; authenticated without it
  /tmp/test-kbd-sudo.txt: uid=0(root) gid=0(root) groups=0(root)

Run 2, the full install. SecureDrop Workstation installed with `make dev-all` from main (1.10.0~rc1 in dom0) on Qubes OS 4.3, sd-devices on SecureDrop's kernel 6.18.59-1-grsec-workstation, and the same kind of emulated device.
- The device was attached whole to sd-devices. There it showed up as a disk and as a keyboard input device, and a key press and release from the device (keycode 30) arrived.
- In sd-devices, getty@tty1 was active, `passwd -S` showed NP for `user`, and the template has the package for passwordless root.
- No login and no root were tried in this run.

Inference, to be stated as one: the login probably works on the full install too, because the same three defaults were present there.

## Not tested

- The login and root on the full install with SecureDrop's kernel.
- A template made by SecureDrop's installer (`sdw-admin --apply`); the template of run 1 was built by hand with the same steps.
- Real hardware and a real USB device.
- What root in sd-devices can reach: exported files, the export drive or its passphrase.
- sd-printers, which the service treats the same way for printer interfaces.
- Releases before 1.9.1.

## A fix direction (a proposal in words, no patch)

- In `on_usb_added()`, attach a device to sd-devices only when it has at least one interface and every interface is USB storage; for sd-printers, only when every interface is in an allowed set for printers. Everything else stays in sys-usb.
- I tried a test change in this direction on the full install of run 2: it attaches a device only when all its interfaces are storage, or, for printers, an allowed set. The storage-and-keyboard device stayed in sys-usb (the service logged `did not match strict auto-attachment criteria (categories=['Keyboard', 'USB_Storage'])`), a plain storage device still reached sd-devices, and undoing the change brought the attach back.
- Cost: multifunction printers with scanner, storage or vendor-specific interfaces would no longer be attached automatically unless the allowed set includes them. Printers weren't tested. The confirm-once design of #1481 is the other way to go, and that choice is theirs.
- Limit: a check at plug-in time sees only what the device presents then. The whole device is passed through, so a device that changes what it presents after the attach is probably not covered (an inference, not tested). Masking getty@tty1 or locking `user` again in sd-devices would also close the login path; neither was tested.
- No patch is attached.

## Status when the mail is sent

- main of freedomofpress/securedrop-workstation at 047452ae (16 Dec 2026) has the same attach service and the same Salt states as b7f8edbd55.
- No upstream issue or pull request is about this. The open pull request #2077 changes only the qubes.USB deny rules, not the attach service.
- The finding is already public: the advisory and both proof pages have been in our public audit tracker since 16 Dec 2026. The audit publishes what it verifies, so there's no embargo. I'm sending it to this address because SECURITY.md asks for private reports instead of public issues.

## Links (full URLs, each on its own line)

- Advisory, with the impact, checks for your own system and the fix state: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/dc35dac720d4b85e97227210d14b48089e7fe649/advisories/04-community-projects/10-MEDIUM-securedrop-workstation-usb-keyboard-root-in-sd-devices.md
- Proof page of the login run (setup, logs, test change, what wasn't tested): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/dc35dac720d4b85e97227210d14b48089e7fe649/proofs/freedomofpress__securedrop-workstation__usb-attach-composite-keyboard/README.md
- Proof page of the full-install run: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/dc35dac720d4b85e97227210d14b48089e7fe649/proofs/freedomofpress__securedrop-workstation__live-checks-2026-12-15/README.md#repeat-a-usb-device-with-storage-and-keyboard-functions
