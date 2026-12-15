# dom0 initramfs: LVM limited to dom0's own disks, also in no-hostonly images (QubesOS/qubes-core-admin-linux#255)

dom0 can boot the root filesystem of another disk instead of its own. If a second internal disk carries an unencrypted `qubes_dom0` volume group, LVM in the initramfs activates it while dom0 waits for the passphrase. After the user unlocks the real disk, the other disk's system runs as dom0 with the LUKS container unlocked (QubesOS/qubes-issues#11407). A malicious qube that the disk is attached to can prepare such a disk, and so can another OS on that disk.

The revision of #255 tested here fixes this for both kinds of initramfs. Hostonly images get a copy of the LVM devices file of dom0. No-hostonly images, such as the one in the signed UKI (unified kernel image), get a cmdline hook instead. The hook creates the devices file at boot from the LUKS devices that the kernel command line names. Without LUKS options it writes nothing.

## Result

| Boot of the installed dom0 | 4.3.26 | this commit | reverted |
|---|---|---|---|
| hostonly initramfs | second disk | own disk | second disk |
| no-hostonly initramfs of the UKI | second disk | own disk | second disk |
| unsigned UKI, from the UEFI shell | second disk | own disk | not run here; second disk in the direct boots |

A Qubes OS 4.3.2 dom0 ran in a KVM virtual machine, with an unencrypted `qubes_dom0` volume group on a second disk. The 4.3.26 column is the signed stock package. The other two columns are 4.3.26 with the commit cherry-picked onto `release4.3`, and the same with the commit reverted.

dom0 had dracut 103-4, lvm2 2.03.25-4, systemd 256.17 and Xen 4.19.6. The file `logs/checks/environment.txt` lists every version. Kernel samepage merging (KSM) was on in the KVM hosts. It doesn't affect which root filesystem boots, and no timing or memory figure is claimed here.

With the commit, normal boots work from both kinds of image. A qube starts after the patched boots from each kind of image, and a qube on a second LVM pool starts too. All 18 boots of the test dom0 and all 26 direct boots ended as expected.

## How it ran

The test packages come from the commit in `patch/` (tree `f35a6e23`). The packaged `module-setup.sh` is byte-identical to the file in the commit. The packaged hook differs in its first line only: rpmbuild rewrites `#!/bin/bash` to `#!/usr/bin/bash` in every script.

1. A script installs one build of the package and checks it with `rpm -V`. Then it rebuilds the hostonly initramfs with dracut.
2. Another script builds an unsigned UKI the way the Qubes spec file does. A third one puts the no-hostonly initramfs of that UKI into `/boot`, so GRUB boots exactly that initramfs.
3. The VM boots through GRUB with the second disk attached. For the UEFI row, OVMF starts the UKI from the UEFI shell with the options of the last normal boot.
4. A private helper types the disk passphrase over QMP and watches the console. It isn't published, because it holds the passphrase of the test system.
5. After the patched boots, a qube starts and runs a command. A second LVM thin pool gets its own disk and a qube of its own.
6. At the end the stock package goes back, and `rpm -V` is clean.

The root on the second disk holds a small test init. It logs the device-mapper table and powers off. So a "second disk" result shows the LUKS container open on `sda3` and the root mounted from `sdb`.

## Direct boots

These boots run Xen and the kernel of the same dom0 with each initramfs in QEMU, against test disks. A test init on each root reports which root came up.

- With the second disk attached, 4.3.26 and the reverted build boot its root. This holds for both kinds of initramfs and for the UKI under UEFI. The commit boots the encrypted root.
- With the commit, these layouts boot their own root: one disk, LUKS1, a root VG on two LUKS devices, an unencrypted disk without LUKS options, and Btrfs on LUKS.
- Other spellings of the LUKS options work too: a mapping name with `rd.luks.name=`, alone or with a UUID, and the options without `rd.`.
- One layout stops booting with the commit: the root LV on an unencrypted PV of a VG that also has a LUKS PV. The patched no-hostonly image finds no root within 200 seconds. 4.3.26 boots it.
- 4.3.26 opens no LUKS device when `rd.luks.uuid=` holds a partial or upper-case UUID. So the hook can't break such a command line.

## Smaller checks

- The hook, run with the dracut library, writes the expected entries for eight command lines. It writes nothing without LUKS options.
- dom0 ships `/etc/lvm/devices` with mode 0700. So a hostonly build by a normal user copies nothing and prints nothing.
- A no-hostonly build by a normal user, as rpmbuild runs it, includes the hook and no devices file.
- The repository's CI commands pass on the commit, as on `main`.

## Side effects and limits

- LVM prints a notice about the ignored filter at boot from both kinds of image. The no-hostonly image also prints a notice about a PVID that the devices file lacks. Neither stops the boot.
- With LUKS options, a no-hostonly image no longer boots a dom0 whose root LV is on a PV outside the named LUKS devices. Hostonly images still boot it.
- The package doesn't rebuild the initramfs. An existing install gets the devices file into its hostonly image with the next kernel update or `dracut -f`.
- A hostonly image keeps the devices file from the time it was built. After adding a PV to `qubes_dom0`, regenerate the initramfs.
- A hostonly dom0 without a devices file gets neither the copy nor the hook. It boots as before.
- The option `rd.hostonly=0` removes the copied file from a hostonly image, and that image has no hook.

## Not tested

A signed UKI with Secure Boot on, the GRUB chainloader path to the UKI, real hardware, and md or partition PVs.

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

After installing a package with this change and rebuilding the initramfs, this shows the devices file in a hostonly image:

    sudo lsinitrd /boot/initramfs-$(uname -r).img | grep etc/lvm/devices

After a boot from a no-hostonly image, this shows the line of the hook:

    sudo journalctl -b | grep 'Limiting LVM'

Models used: finding by Claude Fable 5.2, verification by Gemini 4 Carbon and Claude Fable 5.2, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5 and Claude Fable 5.2.

Written with AI assistance.
