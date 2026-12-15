# dom0 initramfs: LVM limited to dom0's own disks, also in no-hostonly images (QubesOS/qubes-core-admin-linux#255)

dom0 can boot the root filesystem of another disk instead of its own. Before the user has typed the passphrase, LVM in the initramfs activates an unencrypted `qubes_dom0` volume group on a second internal disk. After the user unlocks the real disk, the system on the second disk runs as dom0 with the LUKS container open (QubesOS/qubes-issues#11407). A malicious qube that can write to that disk can prepare it, and so can another OS on the disk. The tests below showed the second disk's root filesystem coming up, with that disk prepared on the KVM host and not in a qube.

The revision of #255 tested here limits LVM in both kinds of initramfs. A hostonly image gets a copy of the LVM devices file of dom0. A no-hostonly image, such as the one in the signed UKI (unified kernel image), gets a cmdline hook instead. The hook creates the devices file at boot from the LUKS devices named on the kernel command line. If the command line names none, the hook writes no file.

## Result

| Boot of the installed dom0 | 4.3.26 and reverted | this commit |
|---|---|---|
| hostonly initramfs | second disk | own disk |
| no-hostonly initramfs of the UKI, through GRUB | second disk | own disk |
| unsigned UKI, from the UEFI shell | second disk (4.3.26 only) | own disk |

Each cell names the disk whose root filesystem came up. Three builds of the package ran. 4.3.26 is the signed stock package. "This commit" is 4.3.26 with the commit cherry-picked onto `release4.3`, and "reverted" is that build with the commit reverted. The reverted UKI wasn't started in this dom0. It ran in the direct boots below and booted the second disk there.

A Qubes OS 4.3.2 dom0 ran in a KVM virtual machine. The second disk held an unencrypted `qubes_dom0` volume group.

All 18 boots of the test dom0 and all 26 direct boots ended as expected. One direct boot shows a layout that stops booting with the commit, described under "Side effects and limits".

dom0 had dracut 103-4, lvm2 2.03.25-4, systemd 256.17 and Xen 4.19.6. The file `logs/checks/environment.txt` lists every version. Kernel samepage merging (KSM) was on in the KVM hosts. It doesn't affect which root filesystem boots, and no timing or memory figure is claimed here.

## Must keep working

| Behaviour | Runs | Result with the commit |
|---|---|---|
| Normal boot from a hostonly initramfs | dom0 run M6, direct boot R2 | boots |
| Normal boot from a no-hostonly initramfs | dom0 run R3, direct boot R1 | boots |
| A qube starts | after dom0 runs U2, H2 and E2 | qube `work` starts and runs a command |
| A qube on a second LVM pool | dom0 runs R1 and R2 | qube `work-pool2` starts |
| LUKS1, a mapping name, options without `rd.`, a root VG on two LUKS devices (no-hostonly image) | direct boots R3 to R7 | each boots its own root |
| Unencrypted disk, no LUKS device on the command line | direct boot R8 | boots, as 4.3.26 does |
| Btrfs on LUKS | direct boot R10 | boots, as 4.3.26 does |

The dom0 runs are listed in `logs/dom0-runs/lab-summary.txt`, the direct boots in `logs/direct-boots/boots-summary.txt`. Both lists use the names R1 to R3 for different runs.

## How it ran

The test packages come from the commit in `patch/` (tree `f35a6e23`). The packaged `module-setup.sh` is byte-identical to the file in the commit. The packaged hook differs in its first line only: rpmbuild rewrites `#!/bin/bash` to `#!/usr/bin/bash` in every script.

1. A script installs one build of the package and checks it with `rpm -V`. Then it rebuilds the hostonly initramfs with dracut.
2. Another script builds an unsigned UKI the way the Qubes spec file does. A third one puts the no-hostonly initramfs of that UKI into `/boot`, so GRUB boots exactly that initramfs.
3. The VM boots through GRUB with the second disk attached. For the UEFI row, OVMF starts the UKI from the UEFI shell with the options of the last normal boot.
4. A private helper types the disk passphrase over QMP and watches the console. The helper isn't published, because it holds the passphrase of the test system.
5. After the boots with the commit, a qube starts and runs a command. A second LVM thin pool gets its own disk and a qube of its own.
6. At the end the stock package goes back, and `rpm -V` is clean.

The root on the second disk holds a small test init, which logs the device-mapper table and powers off. So a "second disk" result shows the LUKS container open on `sda3` and the root mounted from `sdb`.

## Direct boots

These boots run Xen and the kernel of the same dom0 with one image at a time in QEMU, against test disks. A test init on each root reports which root came up.

- With the second disk attached, 4.3.26 and the reverted build boot the second disk. This holds for both kinds of initramfs and for the UKI under UEFI. The commit boots the encrypted root.
- With the commit, the no-hostonly image boots its own root in these layouts: one disk, LUKS1, a root VG on two LUKS devices, an unencrypted disk without LUKS options, and Btrfs on LUKS. The hostonly image ran with one disk and with the second disk attached, not in the other layouts.
- Other spellings of the LUKS options work too: a mapping name with `rd.luks.name=`, alone or with a UUID, and the options without `rd.`.
- One layout stops booting with the commit: the root LV on an unencrypted PV of a VG that also has a LUKS PV. The no-hostonly image with the hook finds no root within 200 seconds. 4.3.26 boots it.
- 4.3.26 opens no LUKS device when `rd.luks.uuid=` holds a partial or upper-case UUID. So the hook can't break such a command line.

## Smaller checks

- The hook, run with the dracut library, writes the expected entries for eight command lines. It writes nothing when the command line names no LUKS device.
- dom0 ships `/etc/lvm/devices` with mode 0700. So a hostonly build by a normal user copies nothing and prints nothing.
- A no-hostonly build by a normal user, as rpmbuild runs it, includes the hook and no devices file.
- The repository's CI commands pass on the commit, as on `main`.

## Side effects and limits

- With LUKS devices on the command line, LVM in a no-hostonly image uses only those devices. dom0 no longer boots if its root LV needs any other PV. Hostonly images still boot such a layout.
- dracut also waits for every LV named in `rd.lvm.lv=`, which on a default install includes the swap LV. So the same should hold for a swap LV on another PV. No boot had that layout.
- If the command line names no LUKS device, the hook writes no file and LVM scans as before.
- LVM prints a notice about the ignored `lvm.conf` filter at boot from both kinds of image. The no-hostonly image also prints a notice about a PVID that the devices file doesn't list. Neither stops the boot.
- The package doesn't rebuild the initramfs. An existing install gets the devices file into its hostonly image with the next kernel update or `dracut -f`.
- The signed UKI gets the hook when it is built with this package installed on the build host. The spec of qubes-vmm-xen-unified asks only for `qubes-core-dom0-linux >= 4.2.15-1`, so nothing forces that yet.
- A hostonly image keeps the devices file from the time it was built. After adding a PV to `qubes_dom0`, regenerate the initramfs.
- A hostonly dom0 without a devices file gets neither the copy nor the hook. It boots as before.
- The option `rd.hostonly=0` removes the copied file from a hostonly image, and that image has no hook.

## Not tested

A signed UKI with Secure Boot on, the GRUB chainloader path to the UKI, real hardware, and md or partition PVs.

The takeover wasn't run on an install without LUKS, and the second disk was never prepared in a qube.

An install from an ISO that carries this package wasn't run either. The installer copies its devices file into the new system before it builds the initramfs, so a fresh install should get the copy at install time. The basis is the installer's source and the install log of the test system (`logs/checks/34-installer-devices-file.txt`).

## Files

| Path | Content |
|---|---|
| `patch/` | the commit as tested |
| `logs/dom0-runs/lab-summary.txt` | each boot of the test dom0 with its expected and actual result |
| `logs/dom0-runs/lab-dom0.txt` | every dom0 command and its output |
| `logs/dom0-runs/` | per boot: console lines, command line, device-mapper tree, LVM journal lines, whole serial console |
| `logs/direct-boots/boots-summary.txt` | the 26 direct boots |
| `logs/checks/` | hook, copy and build checks, CI, the directory mode, the package build, the test environment, when the installer writes the devices file |
| `scripts/` | the scripts that ran, by part |

## Check your own dom0

This lists the devices file if the hostonly initramfs has it. With 4.3.26 it prints nothing. After installing a package with this change and rebuilding the initramfs, it prints the file:

```sh
sudo lsinitrd /boot/initramfs-$(uname -r).img | grep etc/lvm/devices
```

After a boot from a no-hostonly image with this change, this shows the line of the hook:

```sh
sudo journalctl -b | grep 'Limiting LVM'
```

Models used: finding by Claude Fable 5.2, verification by Gemini 4 Carbon, Claude Fable 5.2 and Claude Opus 5.5, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
