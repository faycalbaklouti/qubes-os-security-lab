# Heads: an unsigned file on `/boot` turns the tamper warning into a package-update notice

Someone with offline write access to the unencrypted boot partition of a Heads machine can change the warning that Heads shows when the boot partition no longer matches its signed hashes. With an unsigned two-line file `/boot/kexec_package_trigger_post.txt` next to a tampered initramfs, Heads drops "This could indicate a compromise!" and blames package triggers instead. The owner still has to enter the PIN of their GPG card to re-sign `/boot`. The warning changed when Heads `ca3541e` booted an installed Qubes OS 4.3.2 in QEMU with swtpm. Heads maintainers have tracked this since February 2024 as [linuxboot/heads#1600][i1600].

The integrity check still catches the change, and nothing boots until the owner acts. Heads suggests a package update caused the mismatch and tells the owner to update the checksums. An owner who follows it would sign the tampered initramfs, and later boots would run it.

Rating: low. It needs physical access while the machine is off, and the owner must choose to re-sign and enter the card PIN.

[Heads](https://github.com/linuxboot/heads) is a third-party project, and this page is not a Qubes Security Bulletin.

## What happens

Heads copies its signed configuration files from `/boot` before it checks the signature ([source][src-copy]). When it finds a post-update trigger file among them, it picks the text for changes made by a package update ([lines 981 to 997][src-text]). The trigger file is meant to come from the package manager on the running system, but nothing on `/boot` proves where it came from.

The file's values appear only in the dialog text. The verification found no way to run commands through them. The signature check before boot still runs, so the owner must re-sign with the card before the tampered files can boot.

## Am I affected?

Heads ca3541e and master on 16 December 2026 (159aefd6) share this dialog code. If a Boot Hash Mismatch dialog mentions package updates, Heads read a trigger file from `/boot`. The dialog then says "This is likely due to package triggers" or "This might be due to the following package updates".

## Workaround

No workaround was tested. Treat every Boot Hash Mismatch as a possible compromise, whatever the dialog says about package updates. Re-sign only when you know of an update you ran that explains each listed file.

## How to check a fix

Add an unsigned `kexec_package_trigger_post.txt` next to a changed file in `/boot`. With a fix, Heads still shows "This could indicate a compromise!". The [tamper script][proof] runs `initramfs-trigger` in QEMU.

## Fix state

A Heads maintainer opened [linuxboot/heads#1600][i1600] on 1 February 2024, and it was still open on 16 December 2026.

## Evidence

Full VM screenshots of the same tampered initramfs, without and with the unsigned trigger file:

![Boot Hash Mismatch for the tampered initramfs, with the line "This could indicate a compromise!"](../../proofs/linuxboot__heads__qubes-432-e2e/shots/038-tamper-initramfs.png)

![The same mismatch with the trigger file added: "AFTER package updates ran", "This is likely due to package triggers", and no compromise line](../../proofs/linuxboot__heads__qubes-432-e2e/shots/039-tamper-initramfs-plus-trigger.png)

Second dialog, line 13123 of the [serial log excerpt][log] (the full log was lost before publication):

```text
[   10.189256] DEBUG: whiptail_error: whiptail --background-gradient 0 0 0 150 0 0 --title ERROR: Boot Hash Mismatch --menu The following files failed the verification process AFTER package updates ran:\n./initramfs-6.18.64-1.qubes.fc41.x86_64.img\n\nThis is likely due to package triggers indracut.\n\nYou will need to update your checksums for all files in /boot.\n\nWould you like to update your checksums now?\n\nChoose an action: 0 80 3 i  Investigate discrepancies --> u  Update checksums now m  Return to main menu
```

The [proof folder][proof] has the setup, the other tamper cases and the logs, and the [audit notes][audit] list the other findings.

[audit]: ../../docs/audits/exp-u48-2026-12-14.md
[i1600]: https://github.com/linuxboot/heads/issues/1600
[log]: ../../proofs/linuxboot__heads__qubes-432-e2e/logs/heads-serial-excerpts.txt
[proof]: ../../proofs/linuxboot__heads__qubes-432-e2e/README.md
[src-copy]: https://github.com/linuxboot/heads/blob/ca3541e7732ad35e13051deec83ab9b9541d0553/initrd/etc/gui_functions.sh#L919-L926
[src-text]: https://github.com/linuxboot/heads/blob/ca3541e7732ad35e13051deec83ab9b9541d0553/initrd/etc/gui_functions.sh#L981-L997

Models used: finding and run by Claude Opus 5.5, verification by Gemini 4 Neon, text by Claude Opus 5.5, the note on the lost log by Claude Fable 5.1.

Written with AI assistance.
