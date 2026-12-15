Title (unchanged): [low priority] Multiboot ELF loader lacks p_filesz <= p_memsz and 32-bit end-wrap checks; inverted TPM ternary in slaunch slrt.c

Replacement body for TrenchBoot/grub#49 (edit in place):

---

One low-priority bug is still open on `tb-dev` (`7abf7b6`), and a second one exists only on the older `grub-sl-2.12-v16` branch.

1. `grub-core/loader/multiboot_elfxx.c` sizes each segment from `p_memsz` but reads `p_filesz` bytes into it, without checking `p_filesz <= p_memsz` or that `p_paddr + p_memsz` doesn't wrap in 32 bits. A crafted ELF overflows the segment buffer. GNU GRUB `master` has the same code, and the fix has been sent to grub-devel as an `[RFC PATCH]`. It's low priority: with Secure Boot the image is verified before parsing, and without it an attacker who can change `/boot` already controls GRUB.
2. On `grub-sl-2.12-v16` (`3be2ffd`) only, `slrt.c` picks the TPM 1.2 log format on TPM 2.0 and the reverse. `tb-dev` already has the fix (`d1abbef`, "fix log format for TPM1.2"), so this only matters if v16 is still used.

Item 1 was checked with an ASan harness around the loader on `master`, the AEM branch and v16, and against the real `xen.gz` from the Qubes R4.3.2 ISO. It was not booted on DRTM hardware. On `tb-dev` I checked it by reading the code. The patch is in https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/patches/verified/final-completion-20261212/16b-trenchboot-grub-aem-multiboot-elf-wrap-and-filesz-v2.diff. It has no `Signed-off-by:`, so please take it over under your own name if you want it.

Written with AI assistance.
