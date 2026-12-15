### Qubes OS release

Qubes OS 4.3.2 (`Qubes-R4.3.2-x86_64.iso`, `anaconda-41.35-3.fc41`, `dracut-103-4.fc41`; `QubesOS/qubes-anaconda` `main` at `388f85b` is also affected)

### Brief summary

Booting the official Qubes OS 4.3.2 ISO with the default `Install Qubes OS R4.3.2` GRUB entry automatically mounts any attached block device or partition labeled `OEMDRV`, executes `/ks.cfg` (`%pre` and `%post`) as `root`, and extracts unsigned driver-update RPMs (`rhdd3` / `rpms/x86_64/*.rpm`) into the installer root overlay and target system. Nothing in GRUB or the installer UI warns that an `OEMDRV` volume was loaded, and stage 2 hides `OEMDRV` disks from the Installation Destination spoke.

Qubes OS already has an explicit, visible GRUB boot entry for unattended installs using the `QUBES_OEM` label (`QubesOS/qubes-lorax-templates#19`), and `qubes-anaconda` patch `0019` disables mounting pre-existing partitions outside rescue mode so a previous OS or untrusted storage device cannot interfere with reinstallation.

### Steps to reproduce

1. Create a small VFAT USB image or secondary partition labeled `OEMDRV` containing a benign `/ks.cfg`:
   ```kickstart
   %pre
   echo "OEMDRV-KS-TEST: running as uid=$(id -u)" > /dev/console
   %end
   ```
   (Optionally also place `/rhdd3` and an unsigned `x86_64` RPM providing `installer-enhancement = 19.0` under `/rpms/x86_64/`.)
2. Boot `Qubes-R4.3.2-x86_64.iso` with that volume attached and choose the normal `Install Qubes OS R4.3.2` entry (no `inst.ks` or `inst.dd` on the kernel command line).

### Expected behavior

The normal `Install Qubes OS R4.3.2` boot entry ignores unrequested `OEMDRV` filesystems on attached disks and only loads kickstarts or driver updates when requested via `inst.ks=` (such as the visible `QUBES_OEM` GRUB entry) or `inst.dd=`.

### Actual behavior

`50-kickstart-genrules.sh` and `55-driver-updates-genrules.sh` inside the ISO `initrd.img` match `LABEL=OEMDRV` automatically whenever `inst.ks=` and interactive `inst.dd` are absent. Both the unsigned driver-update RPM and `/ks.cfg` `%pre` run silently as `uid=0 (root)`:

```text
[    0.667592] Kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0
[   16.230233] usb-storage 2-1:1.0: USB Mass Storage device detected
EXP-U9-OEMDRV-DD: unsigned driver-update RPM from OEMDRV executed as uid=0 (root)
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
17:13:26 Running pre-installation scripts
EXP-U9-OEMDRV-KS: /ks.cfg from attached volume executed as uid=0 (root)
```

### Additional information

Workaround before reinstalling: unplug external storage devices (such as backup drives previously attached to untrusted qubes) and check internal drives for any pre-existing `OEMDRV` filesystem (`blkid -L OEMDRV` from the installer shell on `tty2`) before booting the installer.

Fix PR: `<PR_URL>` (removes the automatic `LABEL=OEMDRV` rules in `dracut/kickstart-genrules.sh` and `dracut/driver-updates-genrules.sh` while preserving explicit `inst.ks=` and `inst.dd=`). Full test logs and screenshot: [proof README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e970615be0032ceb6324c143c15bdce27b775d09/proofs/QubesOS__qubes-anaconda__no-auto-oemdrv/README.md).

<details><summary>Observed console trace on official Qubes-R4.3.2-x86_64.iso (before and after fix)</summary>

```text
=== Stock Qubes-R4.3.2-x86_64.iso default boot with OEMDRV USB stick ===
[    0.000000] Linux version 6.18.51-1.qubes.fc41.x86_64 (mockbuild@e2e76aaef52f4bc9be1fb6cb4f9a9659) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4), GNU ld version 2.43.1-14.fc41) #1 SMP PREEMPT_DYNAMIC Sat Sep 12 20:19:12 UTC 2026
[    0.667592] Kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0
[   16.230233] usb-storage 2-1:1.0: USB Mass Storage device detected
[   17.331732] sd 7:0:0:0: [sda] Attached SCSI removable disk
EXP-U9-OEMDRV-DD: unsigned driver-update RPM from OEMDRV executed as uid=0 (root)
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
17:13:26 Running pre-installation scripts
EXP-U9-OEMDRV-KS: /ks.cfg from attached volume executed as uid=0 (root)
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.[K
17:13:26 Running pre-installation scripts[K
[anaconda]1:main* 2:shell  3:log  4:storage-log >Switch tab: Alt+Tab | Help: F1 [m(B[?25h[9;1H17:13:28 Not asking for VNC because of an automated install
Startup finished in 210ms.

=== Patched initrd default boot with same OEMDRV USB stick ===
[    0.000000] Linux version 6.18.51-1.qubes.fc41.x86_64 (mockbuild@e2e76aaef52f4bc9be1fb6cb4f9a9659) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4), GNU ld version 2.43.1-14.fc41) #1 SMP PREEMPT_DYNAMIC Sat Sep 12 20:19:12 UTC 2026
[    0.636093] Kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0
[   16.335866] usb-storage 2-1:1.0: USB Mass Storage device detected
[   17.451565] sd 7:0:0:0: [sda] Attached SCSI removable disk
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.[K
custom partitioning for full control over the disk layout. Would you like to use[12;1HVNC mode instead?[14;1H1) Start VNC
Startup finished in 214ms.
```

</details>

Written with AI assistance.
