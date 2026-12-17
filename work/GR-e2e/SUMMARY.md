# Lane GR-e2e2: Booted End-to-End Verification of Two Mailed GRUB Fixes

Both patches mailed to `<email>` (`<email>`, GNU GRUB `master` `3f18b9a4954a`) were built and booted end to end. Every claim in the mailed series holds; no correction is needed.

1. Patch 1 (`loader/multiboot_elfxx`, `2aaa6386e`): Built stock and patched GRUB for `i386-pc` and `x86_64-efi`, generated ISOs with `grub-mkrescue`, and booted them in QEMU 8.2.2 (BIOS and OVMF 2024.02). Both builds boot the normal ELF32 test kernel under `multiboot` (`0x2badb002`) and `multiboot2` (`0x36d76289`). For both `p_filesz > p_memsz` and 32-bit `p_paddr + p_memsz` wraparound (`multiboot2` relocatable), QEMU monitor `xp`/`pmemsave` confirms stock GRUB overwrites the pre-filled `0xdeadbeef` bytes past the allocated buffer (panicking `grub_mm` with `free magic is broken` on `i386-pc`, and silently corrupting memory on `x86_64-efi`), while patched GRUB rejects both with `error: invalid ELF segment size.`, stays at `grub>`, and leaves the `0xdeadbeef` sentinel intact.
2. Patch 2 (`kern/xen/cmdline`, `98e38ddfa`): Built stock and patched `i386-xen_pvh` and `x86_64-xen` standalone images with `grub-mkimage` and booted them as PVH and PV throwaway qubes on bare-metal Qubes OS 4.3.2 (`perf2bm`, Xen `4.19.6`, KSM off). Normal command lines parse and export `xen_grub_env_*` variables and reach `grub>` on both builds. With the `e2e_fail_alloc=N` failure-injection hook in `cmdline.c`, stock GRUB writes through `NULL` directly into address `0x00000000` (which is mapped writable in both PVH and PV GRUB, overwriting physical page 0 on `i386-xen_pvh` and clobbering GRUB's `_start` machine code at `0x0` plus leaking `_start` bytes into `xen_grub_env_flag` on `x86_64-xen`), whereas patched GRUB leaves `0x00000000` untouched, exports no partial variables, prints the error, and reaches `grub>`.

Outputs:
- Proof bundle & report: `/srv/qubes-lab/runs/completion-20261212/GR-e2e/proof/README.md`
- Draft follow-up email (not sent): `/srv/qubes-lab/runs/completion-20261212/GR-e2e/followup.txt`
- Machine-readable results: `/srv/qubes-lab/runs/completion-20261212/GR-e2e/verdicts.json`
