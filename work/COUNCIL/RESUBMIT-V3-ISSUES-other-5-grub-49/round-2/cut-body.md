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

<details><summary><strong>Testing and verification</strong></summary>

I tested both branches before and after patching in QEMU, with a guard word just past the segment. Stock builds overwrite the guard and loop on "free magic is broken"; the wrap variant does the same at 0x4001000. Patched builds print "error: invalid ELF segment size." and leave the guard intact. Normal multiboot and multiboot2 kernels boot on all four builds.

```
grub> multiboot /boot/kernel-filesz.elf
free magic is broken at 0x4002000          (stock)
error: invalid ELF segment size.           (patched)

tbdev-stock    filesz  guard=0x04002000 intact=False post=OVERFLOW_B_FILESZ_GT_MEMSZ!!BBBB
tbdev-stock    wrap    guard=0x04001000 intact=False post=OVERFLOW_C_WRAP_32BIT_PHDR!!CCCC
tbdev-patched  filesz  guard=0x04002000 intact=True  post=0xdeadbeef (intact)
tbdev-patched  wrap    guard=0x04001000 intact=True  post=0xdeadbeef (intact)
```

The proof page's `results-summary.log` also covers grub-sl-2.12-v16.

</details>

Written with AI assistance: the AI found the bug, tested it in QEMU and wrote the patches and this text, with no manual rerun.
