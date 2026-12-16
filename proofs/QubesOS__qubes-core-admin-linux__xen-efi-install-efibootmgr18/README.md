# `90-xen-efi.install` and efibootmgr 18: live run on a real `xen.efi` UEFI boot

On a machine whose firmware boots `xen.efi` directly, installing a new dom0 kernel doesn't add it to `xen.cfg`. The plugin exits 0, so `dnf` reports success, and the machine keeps booting the old kernel. The cause is the `efibootmgr -v` output format: efibootmgr 18 (Fedora 37 and later, so dom0 in R4.2 and R4.3) prints the file node as `HD(...)/\EFI\qubes\xen.efi` instead of `HD(...)/File(\EFI\qubes\xen.efi)`. The plugin's awk strips `File(` and `xen.efi)`, matches neither, and returns the whole line as the ESP directory.

This folder has a run in a real UEFI VM. OVMF boots Qubes' `xen.efi` from a FAT32 ESP through an entry made with `efibootmgr -c`. Xen 4.19.6 starts a Fedora 41 dom0 kernel listed in a real `xen.cfg`. The plugin is the file shipped in `qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41`, triggered by real `dnf install` / `dnf reinstall` / `dnf remove` of kernel packages.

A second run, on a dom0 installed from the Qubes OS 4.3.2 ISO, gave the same result: [r4.3.2-dom0/](r4.3.2-dom0/README.md).

## Result

| Step (`BootCurrent` = the `xen.efi` entry, efibootmgr 18-7.fc41) | shipped 4.3.26 plugin | patched plugin |
|---|---|---|
| `dnf install kernel` (6.17.10) | exit 0; `xen.cfg` unchanged, `default=` still 6.11.4; nothing copied to the ESP | `[6.17.10]` added and made default; `vmlinuz`/`initramfs` copied (byte-identical to `/boot`) |
| reboot through firmware -> `xen.efi` | (would keep booting 6.11.4) | Xen 4.19.6 starts dom0 6.17.10, `BootCurrent: 000A` |
| removing the old kernel (6.11.4) | section and both files stay on the ESP | `dnf remove` drops the `[6.11.4]` section and both files; next boot still fine |
| second entry `\EFI\QubesOS\xen.efi` with load options `placeholder /mapbs /noexitboot` (booted) | not updated | `EFI/QubesOS/xen.cfg` updated, `EFI/qubes/xen.cfg` untouched |
| same NVRAM read by efibootmgr 16 + efivar 37 / 38 (old `File(...)` format) | updated | updated |
| booted through GRUB (shim), `xen.efi` entry not current | same result as patched | same result as shipped |

Key lines (shipped plugin, real efibootmgr 18 output, `logs/log-10-before-add.txt`):

```
BootCurrent: 000A
Boot000A* Qubes OS	HD(1,GPT,6d5d01db-ba1f-406d-b16e-da425e3d657d,0x800,0x1ff7df)/\EFI\qubes\xen.efi
dnf exit=0
RESULT: xen.cfg does NOT have [6.17.10-100.fc41.x86_64] (default still default=6.11.4-301.fc41.x86_64)
+ EFI_DIR='/boot/efiBoot000A* Qubes OS	HD(1,GPT,6d5d01db-ba1f-406d-b16e-da425e3d657d,0x800,0x1ff7df)//EFI/qubes/xen.efi'
+ exit 0
```

Patched (`logs/log-20-after-add.txt`, `logs/log-30-*.txt`):

```
+ dnf -y reinstall kernel-core-6.17.10-100.fc41.x86_64
RESULT: xen.cfg HAS [6.17.10-100.fc41.x86_64], default=6.17.10-100.fc41.x86_64
+ EFI_DIR=/boot/efi/EFI/qubes
BdsDxe: starting Boot000A "Qubes OS" from HD(1,GPT,6D5D01DB-...,0x800,0x1FF7DF)/\EFI\qubes\xen.efi
(XEN) Xen version 4.19.6 ...
[    0.000000] Linux version 6.17.10-100.fc41.x86_64 ...
```

## Environment

| Item | Version |
|---|---|
| Firmware | OVMF (EDK II 2024.02), QEMU/KVM q35, AHCI disks (virtio needs `VIRTIO_F_ACCESS_PLATFORM` under a Xen dom0) |
| Hypervisor | `xen.efi` from Qubes `xen-hypervisor-4.19.6-5.fc41` (r4.3 current) |
| dom0 userspace | Fedora 41 Cloud: `efibootmgr-18-7.fc41`, `efivar-libs-39-6.fc41`, `systemd-udev-256.7-1.fc41`, `dracut-102-3.fc41`, gawk 5.3.0 |
| dom0 kernels | `6.11.4-301.fc41` (initial), `6.17.10-100.fc41` (installed during the test) |
| ESP | second disk, GPT type EF00, `mkfs.vfat -F32`, mounted at `/boot/efi`; `\EFI\qubes\{xen.efi,xen.cfg,vmlinuz-*,initramfs-*}` |
| Plugin | shipped: `/usr/lib/kernel/install.d/90-xen-efi.install` from `qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41` (sha256 `3b17913e...`); identical to `QubesOS/qubes-core-admin-linux` `main` `f2120f69f8` except the `#!/usr/bin/sh` shebang the RPM build writes. Patched: same file plus `0001-...patch` (sha256 `e59bc733...`) |
| Old formats | `efibootmgr-16-11.fc35` + `efivar-libs-37-17.fc35`, `efibootmgr-16-12.fc36` + `efivar-libs-38-2.fc36`, run from extracted RPMs against the same NVRAM |

KSM: not relevant to this test (functional only).

The dom0 here is Fedora 41 under Qubes' Xen, not a full Qubes install. The plugin only uses `efibootmgr`, `awk`, `cp`, `sed`, `dracut` and the ESP, and those match R4.3.2 dom0 (fc41).

## Logs

| File | What |
|---|---|
| `logs/log-01-prep.txt` | ESP creation, `xen.efi` from the Qubes RPM, `xen.cfg`, `efibootmgr -c` |
| `logs/log-10-before-add.txt` | before: shipped plugin, `dnf install kernel` |
| `logs/log-20-after-add.txt`, `log-30-*.txt` | after: patched plugin, `dnf reinstall`, reboot into the new kernel via `xen.efi` |
| `logs/log-40-remove.txt`, `log-45-*.txt` | removal before (direct plugin call) and after (`dnf remove`), then one more reboot |
| `logs/log-50-format-matrix.txt` | efibootmgr 16/efivar 37, efibootmgr 16/efivar 38, efibootmgr 18/efivar 39 x shipped/patched, each from the same clean ESP state |
| `logs/log-60-*.txt`, `log-61-*.txt`, `log-62-*.txt` | custom ESP directory `\EFI\QubesOS\` with load options, booted, both efibootmgr formats |
| `logs/log-70-*.txt` | regression: booted via GRUB, with and without a `xen.cfg` on the ESP |
| `logs/log-80-awk-edge-cases.txt` | parser only: nested dir, backslash in label, upper-case `XEN.EFI`, other current entry |
| `logs/serial-full.txt` | full OVMF/Xen/Linux serial console of all boots |
| `scripts/` | every script that ran, plus the shipped and patched plugin files |

## Not covered

- A full Qubes R4.3.2 install that boots `xen.efi` directly. The dom0 here is Fedora 41 with Qubes' `xen.efi`; the plugin and its tools are the same packages. The later run in [r4.3.2-dom0/](r4.3.2-dom0/README.md) covers it.
- Real hardware firmware. OVMF is real UEFI firmware, but vendor firmware may differ in how it reports `BootCurrent`.
- Upper-case `\EFI\QUBES\XEN.EFI` paths. The plugin's entry filter (`/xen\.efi/`) is case-sensitive both before and after the patch, so such entries fall back to `/boot/efi/EFI/qubes` as before.
- Paths with spaces. The plugin uses `$EFI_DIR` unquoted in a few places, before and after the patch.

## Who is affected

Only dom0s whose firmware boot entry points at `xen.efi`. R4.1 and later installers set up GRUB on UEFI, and the R4.0 -> R4.1 `qubes-dist-upgrade` stage `--setup-efi-grub` rewrites the boot entry to `grubx64.efi`. So this hits installs that skipped that stage and setups that boot `xen.efi` directly by hand. On those, it has been broken since R4.2 (Fedora 37 dom0, `efibootmgr-18-2.fc37`).
