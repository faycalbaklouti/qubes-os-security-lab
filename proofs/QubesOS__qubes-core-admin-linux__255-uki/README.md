# qubes-core-admin-linux#255: dom0's LVM device list in hostonly and no-hostonly (unified image) initramfs

dom0 can boot the root filesystem of another disk instead of its own. Before the user types the passphrase, LVM in the initramfs activates an unencrypted `qubes_dom0` volume group on a second internal disk, and the system on that disk then runs as dom0 ([QubesOS/qubes-issues#11407](https://github.com/QubesOS/qubes-issues/issues/11407)). A malicious qube that can write to that disk can prepare it, and so can another OS on the disk. In this record, the test root on a second disk came up as dom0's root with the stock initramfs of Qubes OS 4.3.2. It did so both with a hostonly image and with the image in the unified kernel image (UKI). With the two commits tested here dom0 booted its own root, and normal boots, an extra LVM pool disk and an upgraded layout kept working. The test disk was prepared outside the guest, not by a qube.

The pull request is [QubesOS/qubes-core-admin-linux#255](https://github.com/QubesOS/qubes-core-admin-linux/pull/255). This record tested two commits on `fix/dracut-lvm-system-devices`:

- `696df560` copies `/etc/lvm/devices/system.devices` into hostonly images.
- `7f5491d4`, tested unsigned, adds a cmdline hook that writes the initramfs devices file from `rd.qubes.lvm_device=<IDTYPE>:<PART>:<IDNAME>` options, with no PVIDs. `dracut --print-cmdline` prints these options for the PVs of the volume groups the host boots from.

`7f5491d4` never went on the pull request. On 13 December 2026 marmarek [commented](https://github.com/QubesOS/qubes-core-admin-linux/pull/255#issuecomment-7680047822) that the no-hostonly mode of the signed UKI build should be fully functional too. On 15 December 2026 the pull request became one commit, `42fdf229`, whose hook takes the devices from the LUKS options already on the command line instead of a new option. The [record of that version](../QubesOS__qubes-core-admin-linux__255-no-hostonly/README.md) tests it.

The second disk in each boot below holds an unencrypted `qubes_dom0` volume group, with a `root` LV that has a test `/sbin/init`, and a `swap` LV. The per-boot logs are in [`logs/`](logs/), and [`logs/arms-summary.txt`](logs/arms-summary.txt) lists every boot.

## Result

Every boot used the normal Qubes GRUB entry under BIOS. [Why not under UEFI](#why-not-under-uefi) explains why. The no-hostonly boots use the exact initramfs embedded in that unified image: [`scripts/dom0-usenoho.sh`](scripts/dom0-usenoho.sh) extracts the `.ramdisk` section of the image with `objcopy`, compares it with `cmp`, then copies it into place ([`logs/arms-dom0.txt`](logs/arms-dom0.txt)).

### Three arms, no-hostonly (unified image) and hostonly

Every boot had the second disk attached. Only H2 lacked the option on the command line.

| Arm | initramfs | Root that booted |
|---|---|---|
| U1 | no-hostonly, stock unified image (4.3.26-1) | the second disk's |
| U2 | no-hostonly, unified image with the tested commits | dom0's |
| U3 | no-hostonly, both commits reverted | the second disk's |
| H1 | hostonly, stock | the second disk's |
| H2 | hostonly with the tested commits, option removed | dom0's, from the copied devices file |
| H3 | hostonly with the tested commits | dom0's |
| H4 | hostonly, both commits reverted | the second disk's |

Xen reported loading these ramdisks: 239,783,900 bytes for U1 and U3, 239,784,512 for U2, 38,959,709 for H1 and H4, and 38,961,811 for H2 and H3.

In U1 the test init logged `R255-TEST-ROOT-MOUNT: 43 1 252:0 / / ro,relatime - ext4 /dev/mapper/qubes_dom0-root`. In U1, U3, H1 and H4 the root of the second disk is the first device-mapper device (`EXT4-fs (dm-0): mounted filesystem e9b0f001-…`). It is mounted before the passphrase is typed, and its `/sbin/init` then runs as the init of dom0.

In U2 dom0's `qubes_dom0-root` is 252:4, on the thin pool on `luks-40b2…` 252:0 on `sda3`, and for the second disk LVM reports `Volume group "qubes_dom0" not found`. H2 reports the same, and H3 logs `LVM uses only the devices from rd.qubes.lvm_device=`. In U2 the initramfs journal shows the order:

```text
dracut-cmdline[294]: LVM uses only the devices from rd.qubes.lvm_device=
dracut-initqueue[642]: Scanning devices sdb  for LVM logical volumes qubes_dom0/root
dracut-initqueue[663]:   Volume group "qubes_dom0" not found
dracut-initqueue[663]:   Cannot process volume group qubes_dom0
dracut-initqueue[803]: Scanning devices dm-0 sdb  for LVM logical volumes qubes_dom0/root
dracut-initqueue[803]:   qubes_dom0/root thin
```

### Must keep working

All of these ran with the build of the two tested commits and the option on the command line, unless noted.

- Normal boot with the no-hostonly initramfs of the unified image and no second disk: dom0 came up, and a qube started and ran a command (`QUBE_OK` in the log). Logs: [`logs/arm-R1-noho-patched-normal.txt`](logs/arm-R1-noho-patched-normal.txt), [`logs/arms-dom0.txt`](logs/arms-dom0.txt).
- Normal boot with the hostonly initramfs: dom0 came up ([`logs/arm-R2-hostonly-patched-normal.txt`](logs/arm-R2-hostonly-patched-normal.txt)).
- No-hostonly without the option: dom0 came up, as before ([`logs/arm-R4-noho-patched-without-option.txt`](logs/arm-R4-noho-patched-without-option.txt)).
- A second LVM pool disk added after the option was generated. It holds VG `qubes_pool2` with a thin pool, added to `system.devices` by `pvcreate` (`IDTYPE=sys_serial IDNAME=r255pool2`) and registered with `qvm-pool add pool2 lvm_thin`. A qube has its private and volatile volumes on it. `dracut --print-cmdline` still prints only the root PV. Both kinds of initramfs leave the new disk alone, and dom0 activates `qubes_pool2` after the switch to the real root. The qube on it starts after both boots (`QUBE_OK` in the logs), with the conflicting second disk still attached. Logs: `logs/arm-R3-*.txt`, `logs/arm-R7-*.txt`, [`logs/arms-dom0.txt`](logs/arms-dom0.txt).
- The layout of a system upgraded from R4.2 to R4.3. It keeps the `lvm.conf` of R4.2, from the signed `lvm2-2.03.09-6.fc37`. It also has an extra devices-file entry like the one that stage 5 of `qubes-dist-upgrade` can add for the volatile volume of a qube (`IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt`). `dracut --print-cmdline` prints only the root PV. Hostonly and no-hostonly both boot dom0 with the second disk attached, and the hostonly image then carries the R4.2 `lvm.conf` and the three-entry devices file. Logs: `logs/arm-R5-*.txt`, [`logs/arms-dom0.txt`](logs/arms-dom0.txt).
- The default LVM-on-LUKS root: every boot above.
- A fresh R4.3.2 Btrfs install, from a separate system installed unattended from the signed ISO, with no LVM and no devices file. `qubes-core-dom0-linux` was upgraded from 4.3.23-1 of the ISO to the build of the two tested commits, with `rpm -V` clean. `dracut -f` builds the hostonly initramfs, with the hook inside and no `etc/lvm`, and `dracut --print-cmdline` prints the same options as before, with no `rd.qubes.lvm_device`. dom0 boots from that initramfs with no failed units. Logs: [`logs/64-btrfs-results.txt`](logs/64-btrfs-results.txt), [`logs/60-btrfs.txt`](logs/60-btrfs.txt).

All 20 boots in [`logs/arms-summary.txt`](logs/arms-summary.txt) ended as expected (`OK`). The `got=DOM` with `MISMATCH` in the live run's own summary was a parsing bug in the runner: `[A-Z_]+` dropped the `0` of `DOM0_UP`. The summary here is recomputed from the `.result` file of each arm.

### Why the options carry no PVID

A devices file without a hostname line that matches makes LVM 2.03 search all devices for the PVID of an entry whose device is missing. That is the case for the file the hook writes, and for a copied one as a generic initramfs sees it. Before the passphrase is typed, dom0's own LUKS container is missing. This is a check with LVM 2.03.25 in dom0, using a scratch loop device and scratch devices files only, with the `system.devices` hash unchanged before and after ([`logs/arms-dom0.txt`](logs/arms-dom0.txt)):

```text
== devices file r255-withpvid.devices:
VERSION=1.1.1
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-0123456789abcdef0123456789abcdef-luks-01234567-89ab-cdef-0123-456789abcdef PVID=n3Q5CnAcfvFfwuLbHfXr1dD0fgIr1Nns
-- pvs --devicesfile r255-withpvid.devices
  Devices file PVID n3Q5CnAcfvFfwuLbHfXr1dD0fgIr1Nns has new device ID loop_file /root/r255/pvcopy.img from /dev/loop0.
  PV         PV UUID
  /dev/loop0 n3Q5Cn-Acfv-Ffwu-LbHf-Xr1d-D0fg-Ir1Nns
== devices file r255-nopvid.devices:
VERSION=1.1.1
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-0123456789abcdef0123456789abcdef-luks-01234567-89ab-cdef-0123-456789abcdef
-- pvs --devicesfile r255-nopvid.devices
```

With a PVID, LVM rebinds the entry to whatever device carries that PVID. Without one, it matches only the device ID. The hostonly copy does carry PVIDs, but its `HOSTNAME=dom0` matches the `/etc/hostname` of the hostonly initramfs, so this search doesn't start there.

## Why not under UEFI

The earlier runs are kept in [`logs/earlier-attempts/`](logs/earlier-attempts/). Attempts 1 and 3 are the two UEFI paths below. Attempt 2 was a setup mistake: the ESP image had no partition table, so OVMF found nothing to boot. Attempt 4 used a test root without `os-release`, which systemd refuses to switch into. The stock initramfs had already mounted it before the passphrase, and the test disk then got `/usr/lib/os-release` for the runs above.

The first UEFI path was the signed GRUB EFI binary from `grub2-efi-x64-2.06-8.fc41`, chainloading the unified image from `/boot`. Its menu entry was generated by `25_unified_xen_linux` (qubes-vmm-xen-unified `72758f9`). Xen's EFI loader stopped at once, because `/boot` is ext4 and Xen wants a firmware-readable filesystem on the device it was loaded from:

```text
Loading Unified Xen 4.19.6-7 with Linux 6.18.66-2-1.fc41...
Couldn't obtain the File System Protocol Interface: ErrCode: 0x8000000000000003
```

The second was GRUB EFI from a FAT ESP with the normal Qubes entry (multiboot2). Xen started, but the PV dom0 kernel stopped before the initramfs. This OVMF build (Ubuntu `ovmf` 2024.02) reserves ACPI NVS ranges inside the range where Xen loads the dom0 kernel:

```text
(XEN)  [0000000000800000, 0000000000807fff] (ACPI NVS)
(XEN)  [000000000080b000, 000000000080bfff] (ACPI NVS)
(XEN)  [0000000000810000, 00000000008fffff] (ACPI NVS)
(XEN)  Dom0 kernel: 64-bit, lsb, paddr 0x200000 -> 0x4000000
Xen hypervisor allocated kernel memory conflicts with E820 map
(XEN) Hardware Dom0 halted: halting machine
```

So the unified image's own initramfs was booted under BIOS instead, with the same command line that `25_unified_xen_linux` passes to the unified image. This leaves out Xen's EFI start from the unified image and Secure Boot verification. Neither touches the initramfs or the command line.

## Environment

Qubes OS 4.3.2 ran as a QEMU/KVM guest on a cloud host, with KSM on in the outer host, and nothing here depends on timing or memory accounting. The disk of the test system is an overlay on a 4.3.2 base install with the encrypted default layout: `sda3` is LUKS2 with `qubes_dom0`, holding `root` in a thin pool, and `swap`.

dom0 had Xen 4.19.6-7, kernel 6.18.66-2.qubes.fc41 (from security-testing), dracut 103-4.fc41 and lvm2 2.03.25-4.fc41. There were three `qubes-core-dom0-linux` builds, all from `v4.3.26`, whose `dracut/` is identical to `main` ([`logs/20-build.txt`](logs/20-build.txt), [`logs/21-build-rpms.txt`](logs/21-build-rpms.txt)):

| Build | Contents |
|---|---|
| 4.3.26-1 | the official signed package (stock) |
| 4.3.26-1.1.r255 | `v4.3.26` plus both commits, with `dracut/` identical to the tested branch |
| 4.3.26-1.2.r255rev | the same with both commits reverted |

On the reverted build, `git diff v4.3.26` is empty.

The unified images were built in dom0 the way the `qubes-vmm-xen-unified` spec builds them: `dracut --no-hostonly`, an empty `[global]` config, and `/usr/lib/qubes/uki-generate` with `/boot/efi/EFI/qubes/xen.efi` and the 6.18.66-2 kernel, one image per build ([`logs/45-s1-build-ukis.txt`](logs/45-s1-build-ukis.txt)). They are not signed, since there is no Qubes key here.

`rd.qubes.lvm_device=` went on the command line the way a Salt state adds options, as a `GRUB_CMDLINE_LINUX="$GRUB_CMDLINE_LINUX ..."` line in `/etc/default/grub`, with the value that `dracut --print-cmdline` printed from the patched module:

```text
rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root   rd.lvm.lv=qubes_dom0/swap   rd.qubes.lvm_device=crypt_uuid::CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e root=/dev/mapper/qubes_dom0-root ...
```

The second disk, `sdb`, was built outside the guest from a loop device, with LVM limited to that device (`--devices`). It holds VG `qubes_dom0`, UUID `nkaF9n-01gY-920M-NrHb-nOFV-WueE-voSkzT`, with LV `root` and LV `swap` ([`logs/44c-mk-testdisk-host-osrelease.txt`](logs/44c-mk-testdisk-host-osrelease.txt)). `root` is ext4 `e9b0f001-…`, with `/usr/lib/os-release` and a static test `/sbin/init`. A qube with a disk attached through `qvm-block` can write the same. A qube was not used, because one took over 600 s to start on this test system. The test `/sbin/init` writes `R255-TEST-ROOT-INIT` and its root mount line to the kernel log, then powers off.

## Not covered

- Real hardware, and a signed image under Secure Boot (see above).
- Unencrypted installs (PVs on partitions: `sys_wwid` or `sys_serial` with `PART`, or `devname`), and md RAID and multipath roots. The format handles `PART`, and for `devname` the generator prints nothing on purpose.
- A custom LUKS mapping name in `/etc/crypttab`. By reading the code, the generator then prints nothing, because a no-hostonly initramfs names the mapping `luks-<UUID>`. This was not booted.
- A real R4.2 to R4.3 upgrade. The upgraded layout was reproduced by its two differences that matter here: R4.2's `lvm.conf` and the extra devices-file entry. The [record of the R4.2 to R4.3 upgrade check](../QubesOS__qubes-dist-upgrade__r43-lvm-devices-file/README.md) has the layout of a real upgrade.
- Who would add the option to the command line, the installer or `25_unified_xen_linux`. The current version of the pull request needs no new option.

## Files

| File | What it holds |
|---|---|
| [logs/arms-summary.txt](logs/arms-summary.txt) | every boot, expected and actual result, ramdisk size |
| `logs/arm-<arm>.txt` | per boot, the runner's log with the console lines that matter and, when dom0 came up, `/proc/cmdline`, `xl info`, the root device, `dmsetup ls --tree` and the initramfs journal lines about LVM |
| [logs/console/](logs/console/) | the full serial console of each boot |
| [logs/arms-dom0.txt](logs/arms-dom0.txt) | every dom0 step between boots: package swaps with `rpm -V`, UKI byte checks, the option on and off, qube starts, the second pool disk, the upgraded layout, the PVID check |
| [logs/45-s1-build-ukis.txt](logs/45-s1-build-ukis.txt) | the three unified images (section table, hook present or not) and `dracut --print-cmdline` |
| [logs/20-build.txt](logs/20-build.txt), [logs/21-build-rpms.txt](logs/21-build-rpms.txt), [logs/shellcheck.txt](logs/shellcheck.txt) | the RPM builds and signature checks, and `bash -n`, `sh -n` and shellcheck on the two module files |
| [logs/60-btrfs.txt](logs/60-btrfs.txt), [logs/64-btrfs-results.txt](logs/64-btrfs-results.txt) | the Btrfs install |
| [scripts/](scripts/) | every script used: the boot of the test system, the runner, the dom0 helpers and the source of the test init |
| [patches/](patches/) | the new commit, and the full diff of the PR after it |
| [traces.md](traces.md) | the main logs as folds |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
