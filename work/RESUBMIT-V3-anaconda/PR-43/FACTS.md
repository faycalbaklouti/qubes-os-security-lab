# Facts for the description of QubesOS/qubes-anaconda#43

Title: `Do not auto-load kickstart or driver updates from OEMDRV [sec:mid]`. The PR has one commit; its message and diff are in the diff file. The commit adds one patch to the queue, and the patch's own description explains the change; the title is the commit subject plus the tag.

## Security grounds (first in the text)

- Attacker: a qube that can write to a USB drive, for example a compromised sys-usb or an app qube the drive was attached to. It controls the drive's filesystem label and its files: a kickstart at `/ks.cfg` and a driver-update RPM.
- Boundary: from that qube into the Qubes OS installer, which runs the kickstart's scripts and the driver update's files as root, before dom0 is installed.
- Precondition: the drive is still connected when someone boots the installer with its default entry. Nothing has to be typed, and nothing in the boot menu shows it.
- What was shown: with the released R4.3.2 ISO's Xen, kernel and initrd and the default entry's arguments, in a KVM virtual machine, a `%pre` script from the drive's `/ks.cfg` and a file from its unsigned driver-update RPM ran as uid 0, and the installer switched to an automated install. With this change neither ran.
- Not shown: a qube writing the label; the test drives were prepared outside a qube.
- On QubesOS/qubes-issues#11406 marmarek agreed to disable OEMDRV as extra hardening.

## What goes wrong, for whom, when

- The installer's first stage acts on any attached volume labeled `OEMDRV`. Without an `inst.ks` option it loads `/ks.cfg` from it.
- Unless the driver disk menu is requested, it also applies driver-update RPMs from it, also when `inst.ks` is given, and it doesn't check their signatures.
- Neither shows in the boot menu or on screen.
- Affected: anyone who boots the R4.3.2 installer, or one built from `main`, with such a volume attached. The "OEM installation (with kickstart file)" entry passes `inst.ks=hd:LABEL=QUBES_OEM`, so there only the driver-update rule runs.

## Cause

- Two udev rules in upstream Anaconda's dracut module. `kickstart-genrules.sh` registers the one that fetches `/ks.cfg` from `LABEL=OEMDRV` when no kickstart was asked for.
- `driver-updates-genrules.sh` registers the one that runs the driver update on `LABEL=OEMDRV` unless the driver disk menu was requested.

## The change

- A new patch in the queue removes both rules.
- Kickstarts and driver disks that a boot option names (`inst.ks=`, `inst.dd=`) work as before, and so does the OEM installation entry.
- Boots that name no driver disk also lose the disk wait (`inst.wait_for_disks`, default 5 seconds) that upstream added for OEMDRV.

## Why this design (only where a maintainer would ask)

- Qubes OS already has its own visible boot entry for unattended installs, so it doesn't need the hidden one.
- Both rules go, because the driver-update rule also runs unsigned code as root, also with `inst.ks=`.
- The patch only deletes, each rule in the script that registers it. The queue turns off upstream behaviour the same way elsewhere (patch 0034).

## Verification (for the testing fold: three to five plain sentences)

- Where: 15 boots of the R4.3.2 ISO's Xen, kernel and initrd in a KVM virtual machine. A USB drive labeled `OEMDRV` holds a `/ks.cfg` and an unsigned driver-update RPM, and each prints a marker line when it runs. The two hook scripts came from `anaconda-dracut` RPMs built from `main` and from this change. CI's own build job passed on this tree.
- Before and after, with the default entry's arguments: with the released initrd and with the `main` scripts, both markers show "ran as uid=0", and the installer switches to an automated install. With this change neither runs, and the installer stops at its first question.
- Normal use, checked with this change: `inst.ks=hd:LABEL=OEMDRV:/ks.cfg` still runs that kickstart, `inst.dd=hd:LABEL=OEMDRV` still applies that driver disk, and bare `inst.dd` still shows the driver disk menu. The OEM installation entry's arguments still run the `QUBES_OEM` kickstart, and no longer apply the driver update from an attached `OEMDRV` drive. The installer also starts with no drive attached and behind the media check.
- Not tested: real hardware, a UEFI boot through GRUB, an install to the end, a qube writing the label.
- Proof page with all logs: PROOF_URL

Decisive lines, verbatim from the serial console with terminal escapes removed (a fold below the testing fold may quote them):

Before, the released initrd with the default entry's arguments:

```
[    0.643295] Kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0
DD-MARKER: driver-update RPM from the OEMDRV volume ran as uid=0
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
KS-MARKER: /ks.cfg from the OEMDRV volume ran as uid=0
16:28:47 Not asking for VNC because of an automated install
```

After, the same boot with the two scripts built from this change:

```
[    0.616417] Kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
custom partitioning for full control over the disk layout. Would you like to useVNC mode instead?1) Start VNC
```

## Release branch (one clause)

- `main` builds the devel installer; R4.3 installers are built from `release4.3`. There the commit's spec line conflicts, because that branch ends at patch 0045. The patch file itself applies unchanged, because patches 0001 to 0045 are the same on both branches and 0046 and 0047 don't touch the two scripts (checked on 16 Dec).

## Limit that may change the decision

- None. The lost disk wait above is the one behaviour change beyond the two rules.

## References (the last line of the text)

- `Fixes QubesOS/qubes-issues#11406`

## For the writer

- Don't write an AI disclosure line; it is added after you.
- Keep `PROOF_URL` exactly as written; it is replaced by the link when the proof page is published.
