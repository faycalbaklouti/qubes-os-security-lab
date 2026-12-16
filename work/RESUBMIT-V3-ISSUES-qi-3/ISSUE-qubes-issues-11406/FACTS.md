# Facts: QubesOS/qubes-issues#11406 (edit of our open issue, in place)

Current title: installer: default boot entry runs /ks.cfg and unsigned driver updates from any OEMDRV-labelled volume [sec:mid]
New title (no component prefix): Installer default boot entry runs /ks.cfg and unsigned driver updates from any OEMDRV-labelled volume [sec:mid]
Template: Bug report (Markdown template), six headings exactly. Maintainers put the `security` and `diagnosed` labels on this issue.

## Thread state (don't argue, don't quote, don't answer in the body)
- marmarek first read it as the visible QUBES_OEM entry, then wrote: "Hm, wait, you meant OEMDRV (which isn't visible in the boot menu), not QUBES_OEM. Ok, we can disable OEMDRV as an extra hardening (but if your system was compromised before, malware could still hide in firmware, and qubes installer can do nothing about it)."
- So the body must make the OEMDRV vs QUBES_OEM difference clear early. No comment quotes any sentence of our body, so the body may be rewritten.

## Security grounds (open the Brief summary with them)
- Attacker: a malicious qube that had a USB drive or a second disk attached to it (`qvm-block`). It can write any filesystem to that device, including the label `OEMDRV`, a `/ks.cfg` and driver-update RPMs.
- Boundary: qube to the installer, which runs that `/ks.cfg` and those RPMs as root; a kickstart's `%post` section runs in the newly installed dom0.
- Precondition: the device is still connected when the user boots the R4.3.2 ISO with the default "Install Qubes OS R4.3.2" entry, for example to reinstall after a compromise. Nothing in GRUB or the installer shows that the volume was used.
- Shown: the official `Qubes-R4.3.2-x86_64.iso`, booted in KVM with the default boot arguments and a USB stick labelled `OEMDRV`, ran the stick's `%pre` script as root and an unsigned driver-update RPM from it as root, and treated the boot as an automated install. The same stick labelled `NOTOEM` was ignored. The stick was made with `mkfs.vfat` outside Qubes, not from a qube; `%post` in an installed dom0 was not run.

## What the user sees
- Nothing: the default entry starts what looks like a normal install, but with `/ks.cfg` and driver updates from the attached volume.
- Difference to Qubes' own path: Qubes uses a `QUBES_OEM` volume for unattended installs. When one is present, GRUB shows an "OEM installation (with kickstart file)" entry that passes `inst.ks=hd:LABEL=QUBES_OEM`. That entry is visible in the menu; OEMDRV is not.

## Steps (as run)
1. Make a small FAT image labelled `OEMDRV` with this `ks.cfg` and attach it as a USB stick or second disk:
   ```
   %pre
   echo "EXP-U9-OEMDRV-KS: /ks.cfg from attached volume executed as uid=$(id -u) ($(id -un))" > /dev/console
   %end
   ```
   (`mkfs.vfat -n OEMDRV stick.img && mcopy -i stick.img ks.cfg ::`)
2. Boot `Qubes-R4.3.2-x86_64.iso` and pick the default "Install Qubes OS R4.3.2" entry. Don't add `inst.ks=` or `inst.dd=`.

## Expected / Actual (observations)
- Expected: the installer ignores the `OEMDRV` volume unless `inst.ks=` or `inst.dd=` points to it, and starts the normal interactive install.
- Actual: the `%pre` script runs as root, and the installer says "Not asking for VNC because of an automated install". A driver-update RPM on the same stick (`rhdd3` plus an unsigned `rpms/x86_64/*.rpm`) is unpacked and run before stage 2 starts.

## Cause (one permalink)
- Upstream Anaconda's dracut hook waits for a disk labelled `OEMDRV` and fetches `/ks.cfg` from it when no `inst.ks=` is given: https://github.com/rhinstaller/anaconda/blob/4dff289f11d954babafc8895e2c643f22d841984/dracut/kickstart-genrules.sh#L35-L41 . `dracut/driver-updates-genrules.sh` does the same for driver updates in non-interactive mode.

## Workaround
- Disconnect every USB drive that isn't the installer before booting it, and check that no internal disk has a filesystem labelled `OEMDRV` (`blkid -L OEMDRV`).

## Fix
- Our PR QubesOS/qubes-anaconda#43 (open) carries the explanation: it drops the two automatic `LABEL=OEMDRV` rules. `inst.ks=hd:LABEL=OEMDRV:/ks.cfg` and `inst.dd=hd:LABEL=OEMDRV` still work when given explicitly, and the `QUBES_OEM` entry is not affected. With the patched initrd, the same stick was ignored and the normal graphical installer started.

## Releases
- Affected: Qubes OS 4.3.2 ISO (`anaconda-41.35-3.fc41`); `QubesOS/qubes-anaconda` main has the same code.

## Proof
- https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e970615be0032ceb6324c143c15bdce27b775d09/proofs/QubesOS__qubes-anaconda__no-auto-oemdrv/README.md

## Decisive trace lines (one fold under Additional information, verbatim serial console of the stock ISO with the OEMDRV stick)
```
[    0.667592] Kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0
EXP-U9-OEMDRV-DD: unsigned driver-update RPM from OEMDRV executed as uid=0 (root)
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
17:13:26 Running pre-installation scripts
EXP-U9-OEMDRV-KS: /ks.cfg from attached volume executed as uid=0 (root)
17:13:28 Not asking for VNC because of an automated install
```
(The last line is shown on the console between terminal control codes; the full excerpt is on the proof page.)

## Notes for the writer
- Our PR is open and carries the explanation, so the issue stays short and points to it.
- Release line under "Qubes OS release": Qubes OS 4.3.2 (`Qubes-R4.3.2-x86_64.iso`, `anaconda-41.35-3.fc41`).
- No mentions of people. No lab or host names. The `EXP-U9-...` strings are the test's own marker output and appear in the verbatim lines only; don't explain them.
- Last line, exactly: Written with AI assistance: AI models found the bug, ran the tests in a KVM virtual machine and wrote this text, with nothing checked by hand.
