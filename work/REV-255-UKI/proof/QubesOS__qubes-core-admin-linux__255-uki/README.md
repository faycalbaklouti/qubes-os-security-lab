# QubesOS/qubes-core-admin-linux#255: dom0's LVM device list in hostonly and no-hostonly (unified image) initramfs

The end-to-end record of the two commits on `fix/dracut-lvm-system-devices` (QubesOS/qubes-issues#11407):

| Commit | What it does |
|---|---|
| `696df560` | Copies `/etc/lvm/devices/system.devices` into hostonly images. |
| `7f5491d4` (tested unsigned; the pushed commit is the same tree, signed) | A cmdline hook writes the initramfs devices file from `rd.qubes.lvm_device=<IDTYPE>:<PART>:<IDNAME>` (no PVIDs), and `dracut --print-cmdline` prints these options for the PVs of the volume groups the host boots from. |

Each boot below answers one question: with a second disk that carries an unencrypted volume group named `qubes_dom0` (a `root` LV with a test `/sbin/init`, and a `swap` LV), which root does dom0 boot?

## Environment

- A private nested Qubes OS 4.3.2 lab under QEMU/KVM on an AWS host (KSM on at L0; nothing here depends on timing or memory accounting). The lab disk is an overlay on the shared 4.3.2 base install: encrypted default layout, `sda3` LUKS2 with `qubes_dom0` (`root` in a thin pool, and `swap`).
- dom0: Xen 4.19.6-7, kernel 6.18.66-2.qubes.fc41 (from security-testing, as on the shared labs), dracut 103-4.fc41, lvm2 2.03.25-4.fc41. Three `qubes-core-dom0-linux` builds, all from `v4.3.26`, whose `dracut/` is identical to `main`:

| Build | Contents |
|---|---|
| `4.3.26-1` | the official signed package (stock) |
| `4.3.26-1.1.r255` | `v4.3.26` plus both commits (`dracut/` identical to the PR head) |
| `4.3.26-1.2.r255rev` | the same with both commits reverted (`git diff v4.3.26` is empty) |

- The unified images were built in dom0 the way the `qubes-vmm-xen-unified` spec builds them: `dracut --no-hostonly`, an empty `[global]` config, `/usr/lib/qubes/uki-generate` with `/boot/efi/EFI/qubes/xen.efi` and the 6.18.66-2 kernel; one image per build (`45-s1-build-ukis.txt`). They are not signed, since there is no Qubes key here.
- `rd.qubes.lvm_device=` went on the command line the way a Salt state adds options, as a `GRUB_CMDLINE_LINUX="$GRUB_CMDLINE_LINUX ..."` line in `/etc/default/grub`, with the value that `dracut --print-cmdline` printed from the patched module:

  ```
  rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root   rd.lvm.lv=qubes_dom0/swap   rd.qubes.lvm_device=crypt_uuid::CRYPT-LUKS2-40b2c2969944486cb67c261fef8c126e-luks-40b2c296-9944-486c-b67c-261fef8c126e root=/dev/mapper/qubes_dom0-root ...
  ```

- The second disk (`sdb`) was built on the lab host from a loop device with LVM limited to that device (`--devices`): VG `qubes_dom0` (UUID `nkaF9n-01gY-920M-NrHb-nOFV-WueE-voSkzT`), LV `root` (ext4 `e9b0f001-…`, with `/usr/lib/os-release` and a static test `/sbin/init`) and LV `swap` (`44c-mk-testdisk-host-osrelease.txt`). A qube with a disk attached through `qvm-block` can write the same; a qube was the first choice, but in this triple-nested lab one took over 600 s to start. The test `/sbin/init` writes `R255-TEST-ROOT-INIT` and its root mount line to the kernel log, then powers off.

## Results

Every row boots under BIOS through the normal Qubes GRUB entry (the next section explains why not UEFI). The no-hostonly rows boot the exact initramfs embedded in that unified image: `usenoho.sh` extracts the image's `.ramdisk` section with `objcopy`, compares it with `cmp`, then copies it into place (`arms-dom0.txt`). "Ramdisk" is the size Xen reported loading.

### Three arms, no-hostonly (unified image) and hostonly

The second disk is attached and the option is on the command line in every row, except H2 (option removed).

| Arm | initramfs | Ramdisk (bytes) | Root that booted |
|---|---|---|---|
| U1 | no-hostonly, stock unified image (4.3.26-1) | 239,783,900 | the second disk's: `R255-TEST-ROOT-MOUNT: 43 1 252:0 / / ro,relatime - ext4 /dev/mapper/qubes_dom0-root` |
| U2 | no-hostonly, unified image with this PR | 239,784,512 | dom0's: `qubes_dom0-root` 252:4 on the thin pool on `luks-40b2…` 252:0 on `sda3`. For the second disk: `Volume group "qubes_dom0" not found` |
| U3 | no-hostonly, both commits reverted | 239,783,900 | the second disk's |
| H1 | hostonly, stock | 38,959,709 | the second disk's |
| H2 | hostonly with this PR, option removed | 38,961,811 | dom0's (the copied devices file); `Volume group "qubes_dom0" not found` |
| H3 | hostonly with this PR | 38,961,811 | dom0's; `LVM uses only the devices from rd.qubes.lvm_device=` |
| H4 | hostonly, both commits reverted | 38,959,709 | the second disk's |

In U1, U3, H1 and H4 the second disk's root is the first device-mapper device (`EXT4-fs (dm-0): mounted filesystem e9b0f001-…`), mounted before the passphrase is typed, and its `/sbin/init` then runs as dom0's init. In U2 the initramfs journal shows the order:

```
dracut-cmdline[294]: LVM uses only the devices from rd.qubes.lvm_device=
dracut-initqueue[642]: Scanning devices sdb  for LVM logical volumes qubes_dom0/root
dracut-initqueue[663]:   Volume group "qubes_dom0" not found
dracut-initqueue[663]:   Cannot process volume group qubes_dom0
dracut-initqueue[803]: Scanning devices dm-0 sdb  for LVM logical volumes qubes_dom0/root
dracut-initqueue[803]:   qubes_dom0/root thin
```

### Must keep working

All with this PR's build and the option on the command line unless noted.

| Check | Result | Log |
|---|---|---|
| Normal boot, no-hostonly (unified image) initramfs, no second disk | dom0 up; a qube starts and runs a command (`QUBE_OK e2e-rev255-vm`) | `arm-R1-noho-patched-normal.txt`, `arms-dom0.txt` |
| Normal boot, hostonly | dom0 up | `arm-R2-hostonly-patched-normal.txt` |
| No-hostonly without the option | dom0 up, as before | `arm-R4-noho-patched-without-option.txt` |
| A second LVM pool disk added after the option was generated: VG `qubes_pool2` with a thin pool, added to `system.devices` by `pvcreate` (`IDTYPE=sys_serial IDNAME=r255pool2`), registered with `qvm-pool add pool2 lvm_thin`, and a qube with its private and volatile volumes on it | `dracut --print-cmdline` still prints only the root PV. Both kinds of initramfs leave the new disk alone, and dom0 activates `qubes_pool2` after the switch to the real root. The qube on it starts after both boots (`QUBE_OK e2e-rev255-pool2vm`), with the conflicting second disk still attached | `arm-R3-*.txt`, `arm-R7-*.txt`, `arms-dom0.txt` |
| R4.2 -> R4.3 upgraded layout: R4.2's `lvm.conf` (from the signed `lvm2-2.03.09-6.fc37`) kept, and an extra devices-file entry like the one `qubes-dist-upgrade` stage 5 can add for a qube's volatile volume (`IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt`) | `dracut --print-cmdline` prints only the root PV. Hostonly (which then carries R4.2's `lvm.conf` and the three-entry devices file) and no-hostonly both boot dom0 with the second disk attached | `arm-R5-*.txt`, `arms-dom0.txt` |
| Default LUKS-on-LVM root | every row above | |
| Fresh R4.3.2 Btrfs install (a separate lab installed unattended from the signed ISO; no LVM, no devices file) | `qubes-core-dom0-linux` upgraded from the ISO's 4.3.23-1 to this PR's build (`rpm -V` clean). `dracut -f` builds the hostonly initramfs (hook inside, no `etc/lvm`), `dracut --print-cmdline` prints the same options as before (no `rd.qubes.lvm_device`), and dom0 boots from that initramfs with no failed units | `64-btrfs-results.txt`, `60-btrfs.txt` |

All 20 boots in `logs/arms-summary.txt` ended as expected (`OK`). The `got=DOM` with `MISMATCH` in the live run's own summary was a parsing bug in the runner (`[A-Z_]+` dropped the `0` of `DOM0_UP`); the summary here is recomputed from each arm's `.result` file.

### Why the options carry no PVID

A devices file without a hostname line that matches, as the hook writes it and as a generic initramfs would see a copied one, makes LVM 2.03 search all devices for the PVID of an entry whose device is missing. Before the passphrase is typed, dom0's own LUKS container is missing. A check with LVM 2.03.25 in dom0, using a scratch loop device and scratch devices files only (`system.devices` hash unchanged before and after, `arms-dom0.txt`):

```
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

With a PVID, LVM rebinds the entry to whatever device carries that PVID; without one, it matches only the device ID. The hostonly copy does carry PVIDs, but its `HOSTNAME=dom0` matches the hostonly initramfs's `/etc/hostname`, so this search doesn't start there.

## Why not under UEFI

The earlier runs are kept in `logs/earlier-attempts/`. Attempts 1 and 3 are the two UEFI paths below. Attempt 2 was a lab mistake (my ESP image had no partition table, so OVMF found nothing to boot). Attempt 4 used a test root without `os-release`, which systemd refuses to switch into; the stock initramfs had already mounted it before the passphrase, and the test disk then got `/usr/lib/os-release` for the runs above.

1. GRUB EFI (the signed binary from `grub2-efi-x64-2.06-8.fc41`) chainloading the unified image from `/boot`, with the entry `25_unified_xen_linux` (qubes-vmm-xen-unified `72758f9`) generated. Xen's EFI loader stopped at once, because `/boot` is ext4 and Xen wants a firmware-readable filesystem on the device it was loaded from:

   ```
   Loading Unified Xen 4.19.6-7 with Linux 6.18.66-2-1.fc41...
   Couldn't obtain the File System Protocol Interface: ErrCode: 0x8000000000000003
   ```

2. GRUB EFI from a FAT ESP, normal Qubes entry (multiboot2). Xen started, but the PV dom0 kernel stopped before the initramfs. This OVMF build (Ubuntu `ovmf` 2024.02) reserves ACPI NVS ranges inside the range Xen loads the dom0 kernel to:

   ```
   (XEN)  [0000000000800000, 0000000000807fff] (ACPI NVS)
   (XEN)  [000000000080b000, 000000000080bfff] (ACPI NVS)
   (XEN)  [0000000000810000, 00000000008fffff] (ACPI NVS)
   (XEN)  Dom0 kernel: 64-bit, lsb, paddr 0x200000 -> 0x4000000
   Xen hypervisor allocated kernel memory conflicts with E820 map
   (XEN) Hardware Dom0 halted: halting machine
   ```

So the unified image's own initramfs was booted under BIOS instead, with the same command line that `25_unified_xen_linux` passes to the unified image. What this leaves out: Xen's EFI start from the unified image and Secure Boot verification. Neither touches the initramfs or the command line.

## Not covered

- Real hardware, a signed image under Secure Boot (see above).
- Unencrypted installs (PVs on partitions: `sys_wwid` or `sys_serial` with `PART`, or `devname`), md RAID and multipath roots. The format handles `PART`; for `devname` the generator prints nothing on purpose.
- A custom LUKS mapping name in `/etc/crypttab`. By reading the code, the generator then prints nothing, because a no-hostonly initramfs names the mapping `luks-<UUID>`; not booted.
- A real R4.2 -> R4.3 upgrade. The upgraded layout was reproduced by its two differences that matter here (R4.2's `lvm.conf`, the extra devices-file entry); EXP-U25-ver records a real upgrade's layout.
- Who adds the option to the command line (installer or `25_unified_xen_linux`); asked on the PR.

## Files

- `logs/arms-summary.txt`: every boot, expected and actual result, ramdisk size.
- `logs/arm-<arm>.txt`: per boot, the runner's log with the console lines that matter and, when dom0 came up, `/proc/cmdline`, `xl info`, the root device, `dmsetup ls --tree`, and the initramfs journal lines about LVM. `logs/console/`: each boot's full serial console.
- `logs/arms-dom0.txt`: every dom0 step between boots (package swaps with `rpm -V`, UKI byte checks, cmdline option on and off, qube starts, the second pool disk, the upgraded layout, the PVID check).
- `logs/45-s1-build-ukis.txt`: the three unified images (section table, hook present or not) and `dracut --print-cmdline`.
- `logs/20-build.txt`, `logs/21-build-rpms.txt`: the RPM builds and signature checks; `logs/shellcheck.txt`: `bash -n`, `sh -n` and shellcheck on the two module files.
- `logs/60-btrfs.txt`, `logs/64-btrfs-results.txt`: the Btrfs install.
- `scripts/`: every script used (lab boot, runner, dom0 helpers, the test init's source). `patches/`: the new commit and the full PR diff after it.
