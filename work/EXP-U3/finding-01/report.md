# EXP-U3 finding 01: `90-xen-efi.install` stops updating `xen.cfg` with efibootmgr 18

**Kind / priority (proposed, needs the separate priority judge):** `[bug:low]`
**Component:** `qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41` (source: `QubesOS/qubes-core-admin-linux`, `system-config/kernel-xen-efi.install`, installed as `/usr/lib/kernel/install.d/90-xen-efi.install`). Unchanged on `main` (`f2120f6`, 8 Dec 2026).
**Security impact:** none demonstrated. This is a reliability bug with a security side effect (dom0 kernel updates silently not booted) on a non-default boot setup.

## What breaks

On a dom0 that boots `xen.efi` directly from the firmware (the R4.0-era UEFI layout with `/boot/efi/EFI/qubes/xen.cfg`), installing a new dom0 kernel no longer adds it to `xen.cfg`. The plugin exits 0, so dnf reports success, and the machine keeps booting the old kernel.

The cause is the output format of `efibootmgr -v`. R4.3.2 dom0 ships `efibootmgr-18-7.fc41` with `efivar-libs-39`. Since efivar 38 a file path node is printed as `.../\EFI\qubes\xen.efi`, not `.../File(\EFI\qubes\xen.efi)`. The awk script strips `.*File\(` and `\xen.efi\).*`; neither matches any more, so it prints the whole `Boot0000* ...` line. `EFI_DIR` becomes `/boot/efiBoot0000* Qubes OS<TAB>HD(...)//EFI/qubes/xen.efi`, `[ ! -r "$EFI_DIR/xen.cfg" ]` is true, and the script takes the "non-EFI system" `exit 0`.

Real format on the R4.3.2 bare-metal dom0 (`perf3bm`, `efibootmgr -v`, read-only):

```
Boot0004* UEFI OS	HD(1,GPT,431a8862-f938-4bc2-8e5a-12a44be8abfe,0x800,0x12c000)/\EFI\BOOT\BOOTX64.EFI0000424f
```

efivar 39 source: `src/dp-media.c` `case EFIDP_MEDIA_FILE: format_ucs2(buf, size, off, "File", dp->file.name, limit);` (the label is not printed).

## Who is affected

Only systems whose `BootCurrent` entry points at `xen.efi`. Default R4.1+ UEFI installs boot GRUB (`\EFI\qubes\grubx64.efi`) and never reach the buggy branch; legacy BIOS installs have no EFI variables. In practice this is R4.0 UEFI installs upgraded in place (`qubes-dist-upgrade` does not switch them to GRUB) and users who set up direct `xen.efi` boot by hand. Before efibootmgr 18 (dom0 Fedora < 37, i.e. before R4.2) the script worked.

## Reproducer (container harness, real shipped script, fake `efibootmgr` printing the real formats)

`poc/run_in_container.sh` runs the unmodified shipped script in `fedora:41` (bash 5.2.32, gawk 5.3.0) with a fake `/boot` and a fake `efibootmgr` that prints the efibootmgr 17 and 18 formats. Full output: `poc/before-after-output.txt`.

| efibootmgr output | shipped script | fixed script |
|---|---|---|
| 17: `.../File(\EFI\qubes\xen.efi)` | xen.cfg updated | xen.cfg updated |
| 18: `.../\EFI\qubes\xen.efi` (R4.3.2) | `exit=0`, xen.cfg **not** updated, kernel not copied to ESP | xen.cfg updated |
| 18 with optional data (`...xen.efi0000424f`) | not updated | updated |

Key lines (shipped script, efibootmgr 18 format):

```
+ EFI_DIR='Boot0000* Qubes OS	HD(1,GPT,431a8862-f938-4bc2-8e5a-12a44be8abfe,0x800,0x12c000)//EFI/qubes/xen.efi'
exit=0
RESULT[efibootmgr18]: FAIL xen.cfg NOT updated (still: default=6.18.64-1.qubes.fc41.x86_64); ESP files: xen.cfg
```

Regression (`poc/regression-output.txt`): GRUB as `BootCurrent` with and without a leftover `xen.cfg`, and a BIOS system with no EFI variables, give identical results before and after the fix.

## Am I affected? (dom0, read-only)

```
efibootmgr -v | grep -A0 "^BootCurrent"; efibootmgr -v | grep -i 'xen\.efi'
ls /boot/efi/EFI/qubes/xen.cfg && grep '^default=' /boot/efi/EFI/qubes/xen.cfg; uname -r
```

Affected if `BootCurrent` is an entry ending in `xen.efi` and `default=` in `xen.cfg` is older than the newest installed `kernel-*qubes*` package.

Workaround: after a kernel update, edit `xen.cfg` by hand (copy the default section, change `kernel=`/`ramdisk=` and `default=`), or switch the system to the GRUB boot path.

## Fix

`patch/0001-kernel-install-find-xen.efi-directory-with-efibootmg.patch` (5 lines in the awk block): match the `\...\xen.efi` path itself, which works for both formats and for trailing optional data, and print nothing if no path is found, so the existing fallback to `/boot/efi/EFI/qubes` applies.

Maintainer question to raise instead of guessing: if direct `xen.efi` boot is no longer supported in R4.3, removing the plugin (or documenting the switch to GRUB) may be preferred over fixing it.

## Evidence tier

Container harness running the real shipped script with a fake `efibootmgr`; real efibootmgr 18 output format taken from the R4.3.2 bare-metal dom0. Not tested: a real firmware boot of `xen.efi` with a kernel update (no machine in the lab boots `xen.efi` directly; reproducing it would need an OVMF VM with a nested Qubes R4.3 install set up for direct `xen.efi` boot). Duplicate check: tracker `advisories/`, `audit/`, `docs/` have no entry for this plugin; no qubes-issues match found by web search ("xen.cfg not updated efibootmgr 18").
