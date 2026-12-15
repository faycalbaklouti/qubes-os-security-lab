# Planned in-place edit for TrenchBoot/grub#49

Title: unchanged (`Multiboot ELF loader lacks p_filesz <= p_memsz and 32-bit end-wrap checks; inverted TPM ternary in slaunch slrt.c [bug:low]`).

## Suggested replacement for paragraph 3

Replace:
> Item 1 was checked with an ASan harness around the loader on `master`, the AEM branch and v16, and against the real `xen.gz` from the Qubes R4.3.2 ISO. It was not booted on DRTM hardware. On `tb-dev` I checked it by reading the code. The patch is in https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/patches/verified/final-completion-20261212/16b-trenchboot-grub-aem-multiboot-elf-wrap-and-filesz-v2.diff. It has no `Signed-off-by:`, so please take it over under your own name if you want it.

With:
> Item 1 was verified both with an ASan harness (on `master`, the AEM branch and v16, plus `xen.gz` from Qubes R4.3.2) and by booting `tb-dev` (`7abf7b64`, GRUB 2.13) and `grub-sl-2.12-v16` (`3be2ffd7`, GRUB 2.12) in QEMU 8.2.2 (`i386-pc`, KVM, 16 runs). On both stock branches, loading the crafted `p_filesz > p_memsz` or 32-bit-wrapping ELF overwrites the adjacent `0xdeadbeef` guard page and loops in `free magic is broken`; with the patch, both branches print `error: invalid ELF segment size.`, leave the guard memory untouched, return to `grub>`, and still boot normal `multiboot` and `multiboot2` kernels. Item 2 (`slrt.c` on v16 only) was not booted on Intel TXT / AMD SKINIT DRTM hardware. Patches (no `Signed-off-by:`, please adopt under your own name if useful): [tb-dev diff](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0200816367c506670fd46b039ae791f8a1e2215d/proofs/TrenchBoot__grub__issue-49-qemu/16-grub-tbdev.diff) and [v16 diff](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0200816367c506670fd46b039ae791f8a1e2215d/proofs/TrenchBoot__grub__issue-49-qemu/16b-grub-aem.diff). Full QEMU logs and VGA captures: [README.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0200816367c506670fd46b039ae791f8a1e2215d/proofs/TrenchBoot__grub__issue-49-qemu/README.md).

## Optional collapsed block to append (QEMU summary + `tb-dev` before/after)

<details><summary>QEMU i386-pc runs on tb-dev (7abf7b64) and grub-sl-2.12-v16 (3be2ffd7)</summary>

```text
tbdev-stock    normal-mb1  boot_ok=True output=MB_TEST_KERNEL_OK magic=0x2badb002
tbdev-stock    normal-mb2  boot_ok=True output=MB_TEST_KERNEL_OK magic=0x36d76289
tbdev-stock    filesz      guard=0x04002000 intact=False post=OVERFLOW_B_FILESZ_GT_MEMSZ!!BBBB
tbdev-stock    wrap        guard=0x04001000 intact=False post=OVERFLOW_C_WRAP_32BIT_PHDR!!CCCC
tbdev-patched  normal-mb1  boot_ok=True output=MB_TEST_KERNEL_OK magic=0x2badb002
tbdev-patched  normal-mb2  boot_ok=True output=MB_TEST_KERNEL_OK magic=0x36d76289
tbdev-patched  filesz      guard=0x04002000 intact=True post=0xdeadbeef (intact)
tbdev-patched  wrap        guard=0x04001000 intact=True post=0xdeadbeef (intact)
sl16-stock     normal-mb1  boot_ok=True output=MB_TEST_KERNEL_OK magic=0x2badb002
sl16-stock     normal-mb2  boot_ok=True output=MB_TEST_KERNEL_OK magic=0x36d76289
sl16-stock     filesz      guard=0x04002000 intact=False post=OVERFLOW_B_FILESZ_GT_MEMSZ!!BBBB
sl16-stock     wrap        guard=0x04001000 intact=False post=OVERFLOW_C_WRAP_32BIT_PHDR!!CCCC
sl16-patched   normal-mb1  boot_ok=True output=MB_TEST_KERNEL_OK magic=0x2badb002
sl16-patched   normal-mb2  boot_ok=True output=MB_TEST_KERNEL_OK magic=0x36d76289
sl16-patched   filesz      guard=0x04002000 intact=True post=0xdeadbeef (intact)
sl16-patched   wrap        guard=0x04001000 intact=True post=0xdeadbeef (intact)
```

Before (`tb-dev` stock, `multiboot /boot/kernel-filesz.elf`):
![tb-dev stock filesz overflow](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/0200816367c506670fd46b039ae791f8a1e2215d/proofs/TrenchBoot__grub__issue-49-qemu/tbdev-stock-filesz.png)

After (`tb-dev` patched, `multiboot /boot/kernel-filesz.elf`):
![tb-dev patched filesz rejected](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/0200816367c506670fd46b039ae791f8a1e2215d/proofs/TrenchBoot__grub__issue-49-qemu/tbdev-patched-filesz.png)

Full files: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0200816367c506670fd46b039ae791f8a1e2215d/proofs/TrenchBoot__grub__issue-49-qemu/README.md

</details>
