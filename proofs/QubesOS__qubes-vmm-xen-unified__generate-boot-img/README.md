# `generate-boot-img.sh` writes a boot image with an empty `bootx64.efi`

The boot image builder of the unified Xen package silently writes an empty boot file into the disk image. The builder is `generate-boot-img.sh` in `qubes-vmm-xen-unified`, which turns the package RPM into a bootable disk image. It looks for the wrong file name inside the RPM. Its ESP is also fixed at 100 MiB, smaller than a package-built image would be (about 282 MB, a sum of measured parts explained below).

This is a tool for developers and release builds of a package that isn't in the default install. Verdict: `bug:low`, kept in this tracker.

## Result

The input was an RPM laid out like the one the package builds, holding the signed image as `/boot/uki-xen-signed-4.19.6r7+6.18.66r2-1.fc41.efi`.

| Script | Exit code | Output |
|---|---|---|
| stock, `main` at `72758f9` | 127 | `boot.img` of 134,217,728 bytes with a `bootx64.efi` of 0 bytes |
| with the prototype patch | 0 | `boot.img` of 144,703,488 bytes with a `bootx64.efi` of 81,752,520 bytes, same sha256 as the signed image |

The prototype also sizes the image and the ESP to the file: 138 MiB and 110 MiB in this run (`logs/gbi-patched.log`).

The stock run (`logs/gbi-stock.log`):

```text
+ rpm2cpio /lab/scratch/uki/rpmbuild/RPMS/x86_64/qubes-vmm-xen-unified-4.19.6r7+6.18.66r2-1.fc41.x86_64.rpm
+ cpio -i --to-stdout './boot/xen-signed-*.efi'
159674 blocks
+ cp /tmp/tmp.coGBhBIJdz/mnt/EFI/BOOT/bootx64.efi /lab/scratch/uki/out-stock-gbi
+ tree /tmp/tmp.coGBhBIJdz/mnt
/lab/scratch/bin/generate-boot-img.sh: line 61: tree: command not found
```

The package installs the image as `uki-xen-signed-<version>.efi`, in [line 70 of the spec](https://github.com/QubesOS/qubes-vmm-xen-unified/blob/72758f9ad5e730206c364021e17a29202aa6107a/vmm-xen-unified.spec.in#L70). The script extracts `./boot/xen-signed-*.efi`, in [line 57](https://github.com/QubesOS/qubes-vmm-xen-unified/blob/72758f9ad5e730206c364021e17a29202aa6107a/generate-boot-img.sh#L57). `cpio` matches nothing and prints only its block count. The script runs with `set -e` and `pipefail` and still goes on, so neither command reported an error.

Only the missing `tree` command caused exit code 127. The trace shows the copy before `tree` failed, and the listing in [wave6.log](../QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/logs/wave6.log) shows that the copied file was empty. The trace suggests that with `tree` installed, the script would exit 0 with the same empty `bootx64.efi`. That case wasn't run.

The image from the patched script boots. The run log collects these lines of run 16D from the serial console ([wave6.log](../QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/logs/wave6.log) in the GRUB entry folder). The whole console is `logs/serial/16d-uki-bootimg-sboff-com1.log`:

```text
BdsDxe: starting Boot0001 "UEFI QEMU HARDDISK QM00001 " from PciRoot(0x0)/Pci(0x1F,0x2)/Sata(0x0,0xFFFF,0x0)
Xen 4.19.6 (c/s ) EFI loader
Using builtin config file
(XEN) Command line: console=vga,com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 no-real-mode edd=off
```

The run log then records `RESULT DOM0_UP after 84s`, and `xl info` in that dom0 reports Xen 4.19.6 (section 16D of the same log).

## The 100 MiB partition

The script creates a 128 MiB image with a 100 MiB ESP. The image in this test fits, because it was built from dom0's hostonly initramfs (39,201,820 bytes). The package builds its initramfs with `dracut --no-hostonly`. Another run in this tracker measured that initramfs for the same kernel at 239,783,900 bytes ([row U1](../QubesOS__qubes-core-admin-linux__255-uki/README.md)). Xen adds 28,883,672 bytes and the kernel 13,664,768 bytes. The measured parts total about 282 MB (269 MiB), so a package-built image wouldn't fit. No package-built image was run through the script.

## Setup

| Item | Value |
|---|---|
| Script under test | `generate-boot-img.sh` from `qubes-vmm-xen-unified` `main` at `72758f9` (copy in `scripts/`) |
| Signed image | 81,752,520 bytes: Xen 4.19.6-7, kernel 6.18.66-2, hostonly initramfs, signed with the OVMF test key |
| Build host | Ubuntu 24.04, no `tree` installed |
| Boot | QEMU 8.2.2 (q35, KVM), OVMF 2024.02 without Secure Boot, image attached as a SATA disk next to the installed NVMe disk |

The signed image and the `bootx64.efi` of the second row have the same sha256 (`logs/gbi-patched.log` and [wave6.log](../QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/logs/wave6.log)):

```text
20eefd469768f9515d7549831dcc5eba5194215a793547919b478bb67697046a /tmp/tmp.VmDm2bSSSw/mnt/EFI/BOOT/bootx64.efi
20eefd469768f9515d7549831dcc5eba5194215a793547919b478bb67697046a /lab/scratch/uki/uki-full-signed.efi
```

KSM was on at the KVM host. Nothing here depends on timing or memory. Lab host names and directories are replaced in the logs.

## Reproduce

1. Build or take a `qubes-vmm-xen-unified` RPM and run `generate-boot-img.sh <rpm> <output dir>` as root. This run used an RPM made by hand with the package's file layout.
2. Look at the size of `<output dir>/bootx64.efi`.

The run is the "16 host" section of [wave6-v3.sh](../QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/scripts/wave6-v3.sh) in the [GRUB entry folder](../QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/README.md), and its output is in [wave6.log](../QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/logs/wave6.log) there.

## Not tested

- The stock script on a host that has `tree`.
- A package built by the Qubes builder.
- The prototype patch beyond this one run. It is the change used for the second row, written to test the finding. It was not reviewed or sent anywhere.

## Files

| File | Content |
|---|---|
| `logs/gbi-stock.log`, `logs/gbi-patched.log` | `set -x` traces of both runs |
| `logs/serial/16d-uki-bootimg-sboff-com1.log` | boot of the image from the patched script |
| `scripts/generate-boot-img.sh` | the stock script as tested |
| `patches/qubes-vmm-xen-unified-generate-boot-img.patch` | the prototype change |

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Claude Fable 5.2, prototype patch by Claude Opus 5.5, source check by Claude Fable 5.2 and Claude Opus 5.5, text by Claude Fable 5.2, Claude Opus 5.5 and Claude Fable 5.1.
