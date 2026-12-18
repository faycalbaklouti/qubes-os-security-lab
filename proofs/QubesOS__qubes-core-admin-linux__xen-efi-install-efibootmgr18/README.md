# `90-xen-efi.install` and efibootmgr 18: live run on a real `xen.efi` UEFI boot

On a machine whose firmware starts Xen directly, installing a new dom0 kernel doesn't add it to the Xen boot configuration. The firmware boots `xen.efi`, and the new kernel is missing from `xen.cfg`. The plugin exits 0, so `dnf` reports success, and the machine keeps booting the old kernel. In this run in a real UEFI virtual machine, the shipped plugin left `xen.cfg` unchanged, and the patched plugin added the new kernel, which then booted. A second run, on a dom0 installed from the Qubes OS 4.3.2 ISO, gave the same result: [r4.3.2-dom0/](r4.3.2-dom0/README.md).

The cause is the `efibootmgr -v` output format. efibootmgr 18 (Fedora 37 and later, so dom0 in R4.2 and R4.3) prints the file node as `HD(...)/\EFI\qubes\xen.efi` instead of `HD(...)/File(\EFI\qubes\xen.efi)`. The plugin's awk strips `File(` and `xen.efi)`, matches neither, and returns the whole line as the ESP directory.

Not sent upstream. On 12 December 2026 the pull request was held for three reasons. Few users are affected, four pull requests of the audit waited for review in that repository, and this first run used a Fedora 41 dom0, not R4.3.2. Since 14 December 2026 the audit sends no non-security changes upstream, so the fix stays in this record. The fix is [`0001-kernel-install-find-xen.efi-directory-with-efibootmg.patch`](0001-kernel-install-find-xen.efi-directory-with-efibootmg.patch).

## Who is affected

Only dom0s whose firmware boot entry points at `xen.efi`. R4.1 and later installers set up GRUB on UEFI, and the R4.0 to R4.1 `qubes-dist-upgrade` stage `--setup-efi-grub` rewrites the boot entry to `grubx64.efi`. So this hits installs that skipped that stage, and setups that boot `xen.efi` directly by hand. On those, it has been broken since R4.2 (Fedora 37 dom0, `efibootmgr-18-2.fc37`).

## Result

OVMF boots Qubes' `xen.efi` from a FAT32 ESP through an entry made with `efibootmgr -c`. Xen 4.19.6 starts a Fedora 41 dom0 kernel listed in a real `xen.cfg`. The plugin is the file shipped in `qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41`, triggered by real `dnf install`, `dnf reinstall` and `dnf remove` of kernel packages. `BootCurrent` is the `xen.efi` entry, with efibootmgr 18-7.fc41.

| Step | Shipped 4.3.26 plugin | Patched plugin |
|---|---|---|
| install of kernel 6.17.10 | not added | added, made default |
| reboot into `xen.efi` | not run | new kernel boots |
| removal of the old kernel | stays on the ESP | removed |
| second entry, booted | not updated | updated |
| old output format | updated | updated |
| boot through GRUB | same as patched | same as shipped |

- `dnf install kernel`: with the shipped plugin it exits 0, `xen.cfg` is unchanged with `default=` still 6.11.4, and nothing is copied to the ESP. The patched plugin adds `[6.17.10]` and makes it the default, and copies `vmlinuz` and `initramfs`, byte-identical to `/boot`.
- Reboot: with the patched plugin Xen 4.19.6 starts dom0 6.17.10, with `BootCurrent: 000A`. That reboot was not run with the shipped plugin, which would keep booting 6.11.4.
- Removing 6.11.4: with the shipped plugin its section and both files stay on the ESP. With the patched plugin `dnf remove` drops the `[6.11.4]` section and both files, and the next boot is still fine.
- The second entry `\EFI\QubesOS\xen.efi` has the load options `placeholder /mapbs /noexitboot` and was the one booted. The shipped plugin doesn't update it. The patched plugin updates `EFI/QubesOS/xen.cfg` and leaves `EFI/qubes/xen.cfg` untouched.
- The same NVRAM read by efibootmgr 16 with efivar 37 or 38, the old `File(...)` format: both plugins update `xen.cfg`.
- On a boot through GRUB and shim, where the `xen.efi` entry is not current, both plugins give the same result ([`logs/log-70-grub-regression.txt`](logs/log-70-grub-regression.txt)).

Key lines with the shipped plugin, from the real efibootmgr 18 output ([`logs/log-10-before-add.txt`](logs/log-10-before-add.txt)):

```text
BootCurrent: 000A
Boot000A* Qubes OS	HD(1,GPT,6d5d01db-ba1f-406d-b16e-da425e3d657d,0x800,0x1ff7df)/\EFI\qubes\xen.efi
dnf exit=0
RESULT: xen.cfg does NOT have [6.17.10-100.fc41.x86_64] (default still default=6.11.4-301.fc41.x86_64)
+ EFI_DIR='/boot/efiBoot000A* Qubes OS	HD(1,GPT,6d5d01db-ba1f-406d-b16e-da425e3d657d,0x800,0x1ff7df)//EFI/qubes/xen.efi'
+ exit 0
```

Patched ([`logs/log-20-after-add.txt`](logs/log-20-after-add.txt), [`logs/log-30-after-reboot.txt`](logs/log-30-after-reboot.txt), [`logs/log-30-serial-reboot1.txt`](logs/log-30-serial-reboot1.txt)):

```text
+ dnf -y reinstall kernel-core-6.17.10-100.fc41.x86_64
RESULT: xen.cfg HAS [6.17.10-100.fc41.x86_64], default=6.17.10-100.fc41.x86_64
+ EFI_DIR=/boot/efi/EFI/qubes
BdsDxe: starting Boot000A "Qubes OS" from HD(1,GPT,6D5D01DB-...,0x800,0x1FF7DF)/\EFI\qubes\xen.efi
(XEN) Xen version 4.19.6 ...
[    0.000000] Linux version 6.17.10-100.fc41.x86_64 ...
```

## Environment

- Firmware: OVMF (EDK II 2024.02) on QEMU/KVM q35, with AHCI disks. Virtio needs `VIRTIO_F_ACCESS_PLATFORM` under a Xen dom0.
- Hypervisor: `xen.efi` from the Qubes package `xen-hypervisor-4.19.6-5.fc41` (r4.3 current).
- dom0 userspace: Fedora 41 Cloud, with `efibootmgr-18-7.fc41`, `efivar-libs-39-6.fc41`, `systemd-udev-256.7-1.fc41`, `dracut-102-3.fc41` and gawk 5.3.0.
- dom0 kernels: `6.11.4-301.fc41` at the start, and `6.17.10-100.fc41` installed during the test.
- ESP: a second disk, GPT type EF00, `mkfs.vfat -F32`, mounted at `/boot/efi`, with `\EFI\qubes\{xen.efi,xen.cfg,vmlinuz-*,initramfs-*}`.
- Plugin: the shipped `/usr/lib/kernel/install.d/90-xen-efi.install` from `qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41` (sha256 `3b17913e...`). It is identical to QubesOS/qubes-core-admin-linux `main` `f2120f69f8`, except for the `#!/usr/bin/sh` shebang that the RPM build writes. The patched plugin is the same file plus the patch (sha256 `e59bc733...`).
- Old formats: `efibootmgr-16-11.fc35` with `efivar-libs-37-17.fc35`, and `efibootmgr-16-12.fc36` with `efivar-libs-38-2.fc36`, run from extracted RPMs against the same NVRAM.

KSM is not relevant to this test, which is functional only and doesn't depend on timing or memory.

The dom0 here is Fedora 41 under Qubes' Xen, not a full Qubes install. The plugin only uses `efibootmgr`, `awk`, `cp`, `sed`, `dracut` and the ESP, and those match the R4.3.2 dom0 (fc41).

## Not covered

- A full Qubes R4.3.2 install that boots `xen.efi` directly. The later run in [r4.3.2-dom0/](r4.3.2-dom0/README.md) covers it.
- Real hardware firmware. OVMF is real UEFI firmware, but vendor firmware may differ in how it reports `BootCurrent`.
- Upper-case `\EFI\QUBES\XEN.EFI` paths. The plugin's entry filter (`/xen\.efi/`) is case-sensitive before and after the patch, so such entries fall back to `/boot/efi/EFI/qubes` as before.
- Paths with spaces. The plugin uses `$EFI_DIR` unquoted in a few places, before and after the patch.

## Files

| File | What it holds |
|---|---|
| [logs/log-01-prep.txt](logs/log-01-prep.txt) | ESP creation, `xen.efi` from the Qubes RPM, `xen.cfg`, `efibootmgr -c` |
| [logs/log-10-before-add.txt](logs/log-10-before-add.txt) | before: the shipped plugin, `dnf install kernel` |
| [logs/log-20-after-add.txt](logs/log-20-after-add.txt), [logs/log-30-after-reboot.txt](logs/log-30-after-reboot.txt), [logs/log-30-serial-reboot1.txt](logs/log-30-serial-reboot1.txt) | after: the patched plugin, `dnf reinstall`, and the reboot into the new kernel through `xen.efi` |
| [logs/log-40-remove.txt](logs/log-40-remove.txt), [logs/log-40-serial-reboot4.txt](logs/log-40-serial-reboot4.txt), [logs/log-45-after-remove-reboot.txt](logs/log-45-after-remove-reboot.txt), [logs/log-45-serial-reboot5.txt](logs/log-45-serial-reboot5.txt) | removal before (a direct plugin call) and after (`dnf remove`), then one more reboot |
| [logs/log-50-format-matrix.txt](logs/log-50-format-matrix.txt) | efibootmgr 16 with efivar 37 and 38, and efibootmgr 18 with efivar 39, each with the shipped and the patched plugin, from the same clean ESP state |
| [logs/log-60-custom-setup.txt](logs/log-60-custom-setup.txt), [logs/log-61-custom-test.txt](logs/log-61-custom-test.txt), [logs/log-61-serial-reboot2.txt](logs/log-61-serial-reboot2.txt), [logs/log-62-custom-old-efibootmgr.txt](logs/log-62-custom-old-efibootmgr.txt) | the custom ESP directory `\EFI\QubesOS\` with load options, booted, with both efibootmgr formats |
| [logs/log-70-grub-regression.txt](logs/log-70-grub-regression.txt), [logs/log-70-serial-reboot3.txt](logs/log-70-serial-reboot3.txt) | regression: booted through GRUB, with and without a `xen.cfg` on the ESP |
| [logs/log-80-awk-edge-cases.txt](logs/log-80-awk-edge-cases.txt) | the parser only: nested directory, backslash in the label, upper-case `XEN.EFI`, another current entry |
| [logs/serial-full.txt](logs/serial-full.txt) | the full OVMF, Xen and Linux serial console of all boots |
| [scripts/](scripts/) | every script that ran, and the shipped and patched plugin files |
| [traces.md](traces.md), [tested-paragraph.md](tested-paragraph.md) | the main logs as folds, and the test summary written for a PR description |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
