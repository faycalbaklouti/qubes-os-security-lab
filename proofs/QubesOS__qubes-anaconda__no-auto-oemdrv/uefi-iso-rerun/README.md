# A kickstart on an `OEMDRV` volume: rerun with the ISO booted in UEFI mode

The R4.3.2 installer runs a kickstart file from a USB stick as root without asking, if the filesystem on the stick is labeled `OEMDRV`. This rerun shows it with the ISO booted in UEFI mode, through OVMF and its own GRUB menu. The [first proof](../README.md) showed the same by starting the kernel and initrd of the installer directly.

This is the problem reported as [qubes-issues#11406](https://github.com/QubesOS/qubes-issues/issues/11406), with the fix proposed in [qubes-anaconda#43](https://github.com/QubesOS/qubes-anaconda/pull/43).

## Result

| Run | USB stick label | Installer |
|---|---|---|
| oemdrv | `OEMDRV`, with a `/ks.cfg` | ran the `%pre` script of the kickstart as uid 0 and went on as an automated install |
| notoem | `NOTOEM` | printed no marker and showed the normal welcome screen |

The marker printed by the `%pre` script on the stick, on the serial console (`logs/serial/10-oemdrv-com1.log`):

```text
U42-UEFI-OEMDRV-KS: /ks.cfg from OEMDRV executed as uid=0 efi=yes cmdline=inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles quiet
```

The screen of the same run:

![Installer text console: the marker line U42-UEFI-OEMDRV-KS, then "not asking for VNC because of an automated install" and a prompt for a LUKS passphrase](screenshots/10-oemdrv-screen.png)

The control run with the `NOTOEM` stick printed no marker on its serial console (`logs/serial/10-notoem-com1.log`). Its screen:

![Graphical installer: WELCOME TO QUBES OS R4.3, language selection](screenshots/10-notoem-screen.png)

This capture is byte-for-byte identical to `installer-welcome-gui.png` in the first proof. The welcome screen is static, so the image can't distinguish the runs. The missing serial marker shows the control result.

## Setup

| Item | Value |
|---|---|
| ISO | `Qubes-R4.3.2-x86_64.iso`, signature checked; anaconda 41.35-3 |
| Boot | OVMF 2024.02 without Secure Boot starts GRUB from the ISO, and the script selects "Install Qubes OS R4.3.2" |
| Stick | a read-only USB storage device on an xHCI controller. The images of the two sticks weren't kept. |
| Machine | QEMU 8.2.2 (q35, KVM, 4 vCPUs, 6 GiB) |

The default menu entry is "Test media and install" (`screenshots/10-oemdrv-grub.png`). The script moves one line up to "Install Qubes OS R4.3.2", which has the same arguments without the media check.

KSM was on at the KVM host. Nothing here depends on timing or memory. Lab host names and directories are replaced in the logs. Markers that start with `U42` are this audit's test strings.

## Not covered

- The driver update part of the report. Only the kickstart marker appears in this run.
- The default entry with its media check.
- Real hardware, and the installer with the fix.

## Files

| File | Content |
|---|---|
| `logs/wave4b.log`, `scripts/wave4b.sh` | both runs and their script |
| `logs/serial/10-oemdrv-com1.log`, `10-notoem-com1.log` | serial console of both runs |
| `screenshots/` | whole-screen captures: the GRUB menu, the installer with the `OEMDRV` stick, the installer with the `NOTOEM` stick |

`u42-boot-iso.sh`, which starts the machine, is in the [install folder](../../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/README.md).

Models used: test run by Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.
