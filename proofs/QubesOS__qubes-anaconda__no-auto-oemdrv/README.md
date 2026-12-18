# qubes-anaconda: the installer ran a kickstart and an unsigned driver update from a volume labelled `OEMDRV`

With the official Qubes OS R4.3.2 ISO, the installer ran a kickstart script and an unsigned driver update as root from an attached USB stick labelled OEMDRV. Its boot arguments asked for neither. With the patched initrd both were ignored. A kickstart and a driver update that the boot arguments named explicitly still ran.

A malicious qube with a USB drive or a second disk attached can put the label OEMDRV on a filesystem and write these files, as [QubesOS/qubes-issues#11406](https://github.com/QubesOS/qubes-issues/issues/11406) describes. They then run as root if the device is still connected when the user boots the installer.

QEMU booted Xen and the installer kernel of the ISO directly for five runs, with the arguments of the default boot entry. In four of them the kernel console was the serial console, so the markers of the test are in the serial logs. The four runs are summarized in [`oemdrv-e2e.log`](oemdrv-e2e.log). A rerun on 14 December 2026 booted the stock ISO through its own GRUB menu in UEFI mode, in [uefi-iso-rerun/](uefi-iso-rerun/README.md).

Pull request: [QubesOS/qubes-anaconda#43](https://github.com/QubesOS/qubes-anaconda/pull/43), open on 18 December 2026 and approved by a maintainer on 16 December 2026. Its commit has a newer message, but it changes the same lines of the dracut scripts as the tested patch, [`0001-dracut-do-not-autoload-kickstart-or-drivers-from-OEM.patch`](0001-dracut-do-not-autoload-kickstart-or-drivers-from-OEM.patch). The issue, QubesOS/qubes-issues#11406, was open on the same date.

## Result

The stick holds a driver update and a `/ks.cfg` with a `%pre` script. Both gave the same result in every run:

| Run and boot | Code from the stick | Installer |
|---|---|---|
| 1. stock initrd, `OEMDRV` stick | **ran as `uid=0`** | silently switched to an automated install |
| 2. stock initrd, `NOTOEM` stick | no | normal interactive startup |
| 3. patched initrd, `OEMDRV` stick | **no** | normal interactive startup |
| 4. patched initrd, `OEMDRV` stick, `inst.ks=` and `inst.dd=` given | ran, as requested | explicit kickstart and driver update work |
| 5. patched initrd, `OEMDRV` stick, `quiet` as in the default entry | not counted | graphical Welcome screen |

The stock initrd is `initrd.img`, and the patched one is `initrd-patched.img`. In run 1 the installer switched to `automatedInstall`, and run 5 showed the `WELCOME TO QUBES OS R4.3.` screen. The extra arguments of run 4 were `inst.ks=hd:LABEL=OEMDRV:/ks.cfg inst.dd=hd:LABEL=OEMDRV`. Runs 1 to 4 used `console=hvc0` in place of `quiet`. The serial log of run 1 also shows the installer line "Not asking for VNC because of an automated install".

Run 5 kept `quiet` and had no serial kernel console, so its serial log holds Xen output, the kernel version and a shell prompt, but no markers. Its screenshot, [`installer-welcome-gui.png`](installer-welcome-gui.png), shows only that the installer reached the interactive Welcome screen.

The summary of runs 1 to 4, from [`oemdrv-e2e.log`](oemdrv-e2e.log):

```text
=== RESULT 1-before-stock-oemdrv: ks_markers=1 dd_markers=1 ===
   [    0.667592] Kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0
   [   16.230233] usb-storage 2-1:1.0: USB Mass Storage device detected
   EXP-U9-OEMDRV-DD: unsigned driver-update RPM from OEMDRV executed as uid=0 (root)
   anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
   EXP-U9-OEMDRV-KS: /ks.cfg from attached volume executed as uid=0 (root)
[...]
=== RESULT 2-control-stock-notoem: ks_markers=0 dd_markers=0 ===
[...]
=== RESULT 3-after-patched-oemdrv: ks_markers=0 dd_markers=0 ===
[...]
=== RESULT 4-regression-patched-explicit: ks_markers=1 dd_markers=1 ===
```

## How the test was run

1. In Fedora 41, `rpmbuild -bp --nodeps` applied all 48 patches of qubes-anaconda. It applies each patch with `patch -p1 --fuzz=0`. The upstream Anaconda dracut kickstart unit tests then ran: `test_parse_kickstart.py`, 23/23 passed.
2. A 32 MiB VFAT USB mass-storage device was attached. It held a `/ks.cfg` whose `%pre` script prints a kickstart marker. It also held a driver update, `/rhdd3` and `/rpms/x86_64/oemdrv-dd-marker-1.0-1.x86_64.rpm`. That RPM is unsigned, has `Provides: installer-enhancement = 19.0` and installs an `anaconda.service.d` drop-in that prints a driver-update marker. The markers are the two lines in the excerpt above.
3. Xen, the dom0 installer kernel and the official `Qubes-R4.3.2-x86_64.iso` were booted with the arguments of the default GRUB menu entry, `inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles`, in the five runs of the table.

## Environment and versions

| What | Version |
|---|---|
| Xen and installer kernel on the ISO | Xen `4.19.5`, Linux `6.18.51-1.qubes.fc41.x86_64` |
| Installer packages on the ISO | `anaconda-41.35-3.fc41`, `dracut-103-4.fc41` |
| Source tested | `QubesOS/qubes-anaconda` `main`, `anaconda-41.35-4` with `Patch0001`..`Patch0047`, plus the new `Patch0048` |
| Build and unit-test container | Fedora 41, `rpm-build-4.20.1`, `python3-kickstart`, `anaconda-41.35.tar.bz2` (`sha512: 96093fec096c...8dc370`) |

The ISO is the official `Qubes-R4.3.2-x86_64.iso`, with `sha256: 13bc750b4635939acf68e37994c57e200e2a0035e6ad43fc917d239fdc726776`. The base commit of the repository is `388f85b243a922c3f3efd08f9a3c0d64f351eedd`.

The virtualization host was KVM with nested virtualization (`-machine q35,kernel-irqchip=split,accel=kvm -cpu host,+vmx`). KSM was on in the KVM host. This is a deterministic test of dracut and udev rules, with no timing or memory-accounting claim.

## Not covered

- Anything after the start of the installer. The test covered the stage-1 dracut steps (device enumeration, `driver-updates` and the kickstart `%pre`) and the start of the stage-2 Anaconda text and graphical Welcome screens, under Xen in KVM.
- A full multi-gigabyte installation to disk with the patched initrd, and a boot from a physical USB stick on bare metal.
- The markers of run 5, because its kernel console was on the screen, not on the serial port.

## Rerun with the ISO booted in UEFI mode (14 December 2026)

The stock ISO was booted through OVMF and its own GRUB menu, once with an `OEMDRV` stick and once with a `NOTOEM` stick. The kickstart ran in the first case only: [uefi-iso-rerun/](uefi-iso-rerun/README.md).

## Files

- [`oemdrv-e2e.log`](oemdrv-e2e.log): the build log and summary of runs 1 to 4.
- [`rpmbuild-f41.log`](rpmbuild-f41.log): all 48 patches applied in Fedora 41, and the 23 dracut unit tests.
- [`1-before-stock-oemdrv-serial.log`](1-before-stock-oemdrv-serial.log): run 1, stock initrd with the `OEMDRV` stick.
- [`2-control-stock-notoem-serial.log`](2-control-stock-notoem-serial.log): run 2, stock initrd with the `NOTOEM` stick.
- [`3-after-patched-oemdrv-serial.log`](3-after-patched-oemdrv-serial.log): run 3, patched initrd with the `OEMDRV` stick.
- [`4-regression-patched-explicit-serial.log`](4-regression-patched-explicit-serial.log): run 4, the patched initrd with the explicit arguments.
- [`5-after-patched-oemdrv-gui-serial.log`](5-after-patched-oemdrv-gui-serial.log): run 5, the graphical boot of the patched initrd with the `OEMDRV` stick.
- [`installer-welcome-gui.png`](installer-welcome-gui.png): the full-screen capture of the graphical Welcome screen in run 5.
- [`initrd.sha256`](initrd.sha256): the checksums of the stock initrd, the fix overlay and the patched initrd.
- [`efi-grub.cfg`](efi-grub.cfg): the EFI GRUB menu of the ISO, with its default install entry and the OEM entry.
- [`0001-dracut-do-not-autoload-kickstart-or-drivers-from-OEM.patch`](0001-dracut-do-not-autoload-kickstart-or-drivers-from-OEM.patch): the tested git commit.

<!-- models: QubesOS/qubes-issues#11406 -->
## Models used for each step of QubesOS/qubes-issues#11406

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Claude Fable 5.2 |
| verification | Gemini 4 Carbon |
| review | Claude Opus 5.5 |
| text | Claude Opus 5.5 (clean-context writer, prose_writer.py), cut-only edits and reader test by GPT 6.3 Astra (council rounds 2, 3 and 4, round 4 on the title and body), restorations and answers to the cuts by Claude Opus 5.5 (this lane); round 1 critics failed (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon), no text from them |
<!-- /models: QubesOS/qubes-issues#11406 -->

Models used: tests by Gemini 4 Carbon, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
