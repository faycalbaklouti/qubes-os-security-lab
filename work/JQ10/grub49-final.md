One low-priority bug is still open on `tb-dev` (`7abf7b6`), and a second one exists only on the older `grub-sl-2.12-v16` branch.

1. `grub-core/loader/multiboot_elfxx.c` sizes each segment from `p_memsz` but reads `p_filesz` bytes into it, without checking `p_filesz <= p_memsz` or that `p_paddr + p_memsz` doesn't wrap in 32 bits. A crafted ELF overflows the segment buffer. GNU GRUB `master` has the same code, and the fix has been sent to grub-devel as an `[RFC PATCH]`. It's low priority: with Secure Boot the image is verified before parsing, and without it an attacker who can change `/boot` already controls GRUB.
2. On `grub-sl-2.12-v16` (`3be2ffd`) only, `slrt.c` picks the TPM 1.2 log format on TPM 2.0 and the reverse. `tb-dev` already has the fix (`d1abbef`, "fix log format for TPM1.2"), so this only matters if v16 is still used.

Item 1 was booted in QEMU 8.2.2 (`i386-pc`, KVM) on `tb-dev` (`7abf7b64`, GRUB 2.13) and `grub-sl-2.12-v16` (`3be2ffd7`, GRUB 2.12), stock and patched. A test fills a guard area that a correct load must leave alone with `0xdeadbeef`, then loads a crafted ELF. On both stock branches the load overwrites the guard and GRUB loops on `free magic is broken`. With the patch, both branches print `error: invalid ELF segment size.`, leave the guard untouched and return to `grub>`. Normal `multiboot` and `multiboot2` kernels still boot on all four builds. `tb-dev` result:

```text
tbdev-stock    filesz  guard=0x04002000 intact=False post=OVERFLOW_B_FILESZ_GT_MEMSZ!!BBBB
tbdev-stock    wrap    guard=0x04001000 intact=False post=OVERFLOW_C_WRAP_32BIT_PHDR!!CCCC
tbdev-patched  filesz  guard=0x04002000 intact=True  post=0xdeadbeef (intact)
tbdev-patched  wrap    guard=0x04001000 intact=True  post=0xdeadbeef (intact)
```

The loader was also checked with an ASan harness on GNU GRUB `master`, the AEM branch and v16, including the real `xen.gz` from the Qubes R4.3.2 ISO. Nothing was booted on DRTM hardware, and item 2 was not tested on TXT or SKINIT hardware (QEMU can't emulate it). Secure Boot was not tested.

Patches: [`tb-dev`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0200816367c506670fd46b039ae791f8a1e2215d/proofs/TrenchBoot__grub__issue-49-qemu/16-grub-tbdev.diff), [v16](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0200816367c506670fd46b039ae791f8a1e2215d/proofs/TrenchBoot__grub__issue-49-qemu/16b-grub-aem.diff). They have no `Signed-off-by:`, so please take them over under your own name if you want them. QEMU logs and screen captures: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0200816367c506670fd46b039ae791f8a1e2215d/proofs/TrenchBoot__grub__issue-49-qemu/README.md

<details><summary>All 16 QEMU runs and the tb-dev screens</summary>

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

`tb-dev` stock, `multiboot /boot/kernel-filesz.elf`:

![tb-dev stock: guard overwritten, free magic is broken](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/0200816367c506670fd46b039ae791f8a1e2215d/proofs/TrenchBoot__grub__issue-49-qemu/tbdev-stock-filesz.png)

`tb-dev` patched, same file:

![tb-dev patched: error: invalid ELF segment size.](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/0200816367c506670fd46b039ae791f8a1e2215d/proofs/TrenchBoot__grub__issue-49-qemu/tbdev-patched-filesz.png)

</details>

<details><summary>Summary of all harness runs</summary>

ASan harness around the real loader on GRUB master, the AEM branch and grub-sl-2.12-v16, including the real xen.gz from the Qubes R4.3.2 ISO; not booted.

```text
OK   master-wrap-pristine expect=fail exit=134
OK   master-wrap-v1 expect=fail exit=134
OK   master-wrap-v2 expect=pass exit=0
OK   master-wrap-valid-v2 expect=pass exit=0
OK   master-f3fixture-v2 expect=pass exit=0
OK   master-f3fixture-valid-v2 expect=pass exit=0
OK   master-realxen-pristine expect=pass exit=0
OK   master-realxen-v2 expect=pass exit=0
OK   aem-wrap-pristine expect=fail exit=134
OK   aem-wrap-v1 expect=fail exit=134
OK   aem-wrap-v2 expect=pass exit=0
OK   aem-wrap-valid-v2 expect=pass exit=0
OK   aem-f3fixture-v2 expect=pass exit=0
OK   aem-f3fixture-valid-v2 expect=pass exit=0
OK   aem-realxen-pristine expect=pass exit=0
OK   aem-realxen-v2 expect=pass exit=0
OK   sl16-wrap-pristine expect=fail exit=134
OK   sl16-wrap-v1 expect=fail exit=134
OK   sl16-wrap-v2 expect=pass exit=0
OK   sl16-wrap-valid-v2 expect=pass exit=0
OK   sl16-f3fixture-v2 expect=pass exit=0
OK   sl16-f3fixture-valid-v2 expect=pass exit=0
OK   sl16-realxen-pristine expect=pass exit=0
OK   sl16-realxen-v2 expect=pass exit=0
VF3_GRUB_ALL_OK
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/TrenchBoot__grub__issue-49/run-vf3-summary.log

ASan trace of the overflow on the AEM branch: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/TrenchBoot__grub__issue-49/aem-wrap-pristine.log
The real Qubes `xen.gz` still loads with the fix: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/TrenchBoot__grub__issue-49/aem-realxen-v2.log

</details>

<details><summary>slrt.c log format on v16, before</summary>

```text
FAIL: TPM version 2 produced SLRT log format 1, expected 2
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/TrenchBoot__grub__issue-49/grub-slrt-log-pre.log

</details>

<details><summary>slrt.c, after</summary>

```text
PASS: SLRT log format matches TPM 1.2 and TPM 2.0
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/TrenchBoot__grub__issue-49/grub-slrt-log-post.log

</details>

Written with AI assistance.
