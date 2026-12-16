## Description

GRUB on i386-pc loops printing "free magic is broken at 0x4002000" instead of rejecting a malformed Multiboot ELF kernel. It happens when p_filesz > p_memsz or the segment end (p_paddr + p_memsz) wraps past 4 GiB. This affects both `multiboot` and `multiboot2` with ELF kernels. The loader reserves p_memsz bytes but reads p_filesz bytes, writing past the segment. The checks are missing in [multiboot_elfxx.c](https://github.com/TrenchBoot/grub/blob/7abf7b642e23be2da24bbbf3dc92d70493bedb4b/grub-core/loader/multiboot_elfxx.c#L241-L262).

A normal kernel never has p_filesz > p_memsz, so only a malformed or crafted kernel on the boot partition reaches this. GNU GRUB master has the same code: [ASan harness](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b3fd7c9d4596cf400178c0a625cd2f7da5a9e2b4/proofs/TrenchBoot__grub__issue-49/README.md). I sent the same fix there as an [RFC on grub-devel](https://lists.gnu.org/archive/html/grub-devel/2026-12/msg00015.html).

## Steps to reproduce

1. Build i386-pc GRUB from tb-dev.
2. Build the crafted kernel with `mk_variants.c` from the proof page (variant b sets p_memsz=0x1000 and p_filesz=0x2000 on the second PT_LOAD) and put it in a GRUB ISO as `/boot/kernel-filesz.elf`.
3. `qemu-system-x86_64 -enable-kvm -m 256M -cdrom <iso> -boot d`
4. At `grub>` run: `multiboot /boot/kernel-filesz.elf`

## Expected behaviour

GRUB prints "error: invalid ELF segment size." and returns to `grub>`, with memory past the segment untouched.

## Actual behaviour

GRUB overwrites memory past the segment and loops printing "free magic is broken at 0x4002000".

## Environment

Current heads: tb-dev at 7abf7b642e23 (GRUB 2.13) and grub-sl-2.12-v16 at 3be2ffd73c70 (GRUB 2.12). ELF32 kernels on i386-pc in QEMU. Not tested: ELF64, DRTM hardware, UEFI Secure Boot.

## Additional context

Both diffs add both checks: [tb-dev](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b3fd7c9d4596cf400178c0a625cd2f7da5a9e2b4/proofs/TrenchBoot__grub__issue-49-qemu/16-grub-tbdev.diff) and [grub-sl-2.12-v16](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b3fd7c9d4596cf400178c0a625cd2f7da5a9e2b4/proofs/TrenchBoot__grub__issue-49-qemu/16b-grub-aem.diff). Both are unsigned proposals for a maintainer to take over. No PR is open.

Proof page with QEMU runs, screenshots and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b3fd7c9d4596cf400178c0a625cd2f7da5a9e2b4/proofs/TrenchBoot__grub__issue-49-qemu/README.md

[collapsed: Testing and verification]

Written with AI assistance: the AI found the bug, tested it in QEMU and wrote the patches and this text, with no manual rerun.
