# EXP-U42 finding 03: `generate-boot-img.sh` (qubes-vmm-xen-unified 72758f9) writes an empty `bootx64.efi`

Internal lane report (ai-gateway/gemini/gemini-4-neon, refusal fallback). Public text and any patch go through the Fable/Opus writer lane.

Verdict: CONFIRMED (run on the KVM host with a package laid out like the real one; the fixed image booted under OVMF, see 16D). Kind/priority proposal: `bug:low` (developer/release tool for a package that is not in the default install). Route: tracker note. No duplicate found (`repo:QubesOS/qubes-vmm-xen-unified generate-boot-img`: 0 results).

## Code

`vmm-xen-unified.spec.in` installs the signed image as `/boot/uki-xen-signed-%{version}-%{release}.efi`. `generate-boot-img.sh`:

```
40 truncate -s 128MiB "${IMG}"
46 size=100MiB, type=C12A7328-..., name="EFI System"
57 rpm2cpio "${RPM}" | cpio -i --to-stdout './boot/xen-signed-*.efi' > "${MNTDIR}/EFI/BOOT/bootx64.efi"
61 tree "${MNTDIR}"
```

The cpio pattern doesn't match the packaged file name, cpio exits 0 with no output, and `set -eux -o pipefail` doesn't stop the script. The ESP size is fixed at 100 MiB.

## Run (wave 6, KVM host, Ubuntu 24.04 tools, no `tree` installed)

Input: an RPM with the same file layout as the spec (`/boot/uki-xen-signed-4.19.6r7+6.18.66r2-1.fc41.efi`, mode 0700) holding the snakeoil-signed R4.3.2 UKI built in dom0 with the shipped `uki-generate` (Xen 4.19.6-7, kernel 6.18.66-2, dom0's hostonly initramfs; 81,752,520 bytes, sha256 `20eefd469768f9515d7549831dcc5eba5194215a793547919b478bb67697046a`).

| Script | Exit | `boot.img` | `bootx64.efi` |
|---|---|---|---|
| stock 72758f9 | 127 (`line 61: tree: command not found`) | 134,217,728 B, 100 MiB ESP | 0 bytes |
| prototype patch | 0 | 144,703,488 B, ESP sized from the image (+32 MiB, at least 100 MiB) | 81,752,520 B, sha256 equal to the signed UKI |

The exit code 127 comes only from the missing `tree`; on a build host with `tree` the stock script would finish with exit 0 and the same empty `bootx64.efi` (the trace shows cpio and the copy completing before `tree`).

The size problem does not show with this hostonly UKI (78 MiB fits in 100 MiB), but the package builds its initramfs with `dracut --no-hostonly`; an earlier run in this lane measured such a UKI at about 269 MiB, which the fixed 100 MiB partition cannot hold.

Boot of the fixed image (16D, OVMF without Secure Boot, image attached as a SATA disk with `bootindex=1`, the R4.3.2 NVMe disk also attached): `BdsDxe: starting Boot0001 "UEFI QEMU HARDDISK QM00001 "`, `Xen 4.19.6 (c/s ) EFI loader`, `Using builtin config file`, `(XEN) Command line: console=vga,com1 ... smt=off ... edd=off`, dom0 `Kernel command line: kernel root=/dev/mapper/qubes_dom0-root ro console=hvc0 ...`, LUKS unlocked, dom0 up (`xl info` and `/proc/cmdline` match). Log `poc/wave6.log`, serial `poc/16d-uki-bootimg-sboff-com1.log`.

Prototype patch (Opus 5.5, earlier run; must be rewritten by Fable before any submission): `patch/qubes-vmm-xen-unified-generate-boot-img.patch`.
