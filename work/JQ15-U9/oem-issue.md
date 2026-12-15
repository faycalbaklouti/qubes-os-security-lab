### Qubes OS release

Qubes OS 4.3.2 (`Qubes-R4.3.2-x86_64.iso`, `anaconda-41.35-3.fc41`). `QubesOS/qubes-anaconda` main has the same code.

### Brief summary

If a disk or partition labelled `OEMDRV` is attached when the R4.3.2 ISO boots with the default "Install Qubes OS R4.3.2" entry, the installer runs `/ks.cfg` from it as root and installs unsigned driver-update RPMs from it. Nothing in GRUB or the installer says that this happened.

A filesystem label is something any qube can set on a block device attached to it. So a USB drive or second disk that was attached to an untrusted qube, and is still connected during a (re)install, can run code as root in the installer (`%pre`, shown below) and, through `%post`, in the installed dom0.

This is upstream Anaconda's OEMDRV feature (`dracut/kickstart-genrules.sh` and `dracut/driver-updates-genrules.sh`), which Qubes doesn't use. Qubes has its own opt-in path for unattended installs: when a `QUBES_OEM` volume is present, GRUB shows an "OEM installation (with kickstart file)" entry that passes `inst.ks=hd:LABEL=QUBES_OEM`. That entry also becomes the default, but unlike OEMDRV it is visible in the menu.

### Steps to reproduce

1. Make a small FAT image labelled `OEMDRV` with this `ks.cfg` and attach it as a USB stick or second disk:
   ```
   %pre
   echo "EXP-U9-OEMDRV-KS: /ks.cfg from attached volume executed as uid=$(id -u) ($(id -un))" > /dev/console
   %end
   ```
   (`mkfs.vfat -n OEMDRV stick.img && mcopy -i stick.img ks.cfg ::`)
2. Boot `Qubes-R4.3.2-x86_64.iso` and pick the default "Install Qubes OS R4.3.2" entry. Don't add `inst.ks=` or `inst.dd=`.

### Expected behavior

The installer ignores the `OEMDRV` volume unless `inst.ks=` or `inst.dd=` points to it, and starts the normal interactive install.

### Actual behavior

The `%pre` script runs as root and the installer treats the boot as an automated install. A driver-update RPM on the same stick (`rhdd3` plus an unsigned `rpms/x86_64/*.rpm`) is unpacked into the installer before stage 2 starts. Serial console of the official ISO booted in KVM with the default boot arguments:

```
[    0.667592] Kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0
EXP-U9-OEMDRV-DD: unsigned driver-update RPM from OEMDRV executed as uid=0 (root)
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
17:13:26 Running pre-installation scripts
EXP-U9-OEMDRV-KS: /ks.cfg from attached volume executed as uid=0 (root)
```

The same stick relabelled `NOTOEM` is ignored.

### Additional information

Workaround: disconnect every USB drive that isn't the installer before booting it, and check that no internal disk has a filesystem labelled `OEMDRV` (`blkid -L OEMDRV`).

Fix: <PR_URL>. It drops the two automatic `LABEL=OEMDRV` rules; `inst.ks=hd:LABEL=OEMDRV:/ks.cfg` and `inst.dd=hd:LABEL=OEMDRV` still work when given explicitly, and the `QUBES_OEM` entry is not affected.

Full logs, the test driver-update RPM and the boot script: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e970615be0032ceb6324c143c15bdce27b775d09/proofs/QubesOS__qubes-anaconda__no-auto-oemdrv/README.md

<details><summary>Full serial console excerpt, stock ISO with the OEMDRV stick</summary>

```
[    0.000000] Linux version 6.18.51-1.qubes.fc41.x86_64 (mockbuild@e2e76aaef52f4bc9be1fb6cb4f9a9659) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4), GNU ld version 2.43.1-14.fc41) #1 SMP PREEMPT_DYNAMIC Sat Sep 12 20:19:12 UTC 2026
[    0.667592] Kernel command line: inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0
[   16.230233] usb-storage 2-1:1.0: USB Mass Storage device detected
[   17.331732] sd 7:0:0:0: [sda] Attached SCSI removable disk
EXP-U9-OEMDRV-DD: unsigned driver-update RPM from OEMDRV executed as uid=0 (root)
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.
17:13:26 Running pre-installation scripts
EXP-U9-OEMDRV-KS: /ks.cfg from attached volume executed as uid=0 (root)
anaconda 41.35-3.fc41 for Qubes OS R4.3 started.[K
17:13:26 Running pre-installation scripts[K
[anaconda]1:main* 2:shell  3:log  4:storage-log >Switch tab: Alt+Tab | Help: F1 [m(B[?25h[9;1H17:13:28 Not asking for VNC because of an automated install
Startup finished in 210ms.
```

</details>

Written with AI assistance.
