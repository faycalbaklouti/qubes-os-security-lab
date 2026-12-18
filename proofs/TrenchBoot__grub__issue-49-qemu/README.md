# TrenchBoot/grub#49: GRUB overwrites memory when it loads a malformed Multiboot ELF, shown in QEMU on both TrenchBoot branches

GRUB writes past the end of a segment when it loads a malformed Multiboot ELF. A segment's `p_filesz` exceeds its `p_memsz`, or its `p_paddr + p_memsz` wraps at 32 bits. In QEMU, the stock builds of `tb-dev` and `grub-sl-2.12-v16` overwrote a guard value next to the segment and then looped on a heap abort. The patched builds printed `error: invalid ELF segment size.`, kept the guard intact and returned to the `grub>` prompt. Normal Multiboot 1 and Multiboot 2 kernels booted on all four builds. The 16 runs left serial logs and full-screen captures in this folder, summed up in [results-summary.log](results-summary.log).

The issue is [TrenchBoot/grub#49](https://github.com/TrenchBoot/grub/issues/49), and on 18 December 2026 it was open. The two patches are [16-grub-tbdev.diff](16-grub-tbdev.diff) for `tb-dev` and [16b-grub-aem.diff](16b-grub-aem.diff) for `grub-sl-2.12-v16`. Both add the checks `p_filesz > p_memsz` and the 32-bit wrap of `p_paddr + p_memsz` to `grub-core/loader/multiboot_elfxx.c`.

## Result

`tb-dev`, at `7abf7b64`:

| Case | stock | patched |
|---|---|---|
| normal Multiboot 1 | PASS | PASS |
| normal Multiboot 2 | PASS | PASS |
| `p_filesz` too large | guard overwritten | rejected |
| wrapping address | guard overwritten | rejected |

`grub-sl-2.12-v16`, at `3be2ffd7`:

| Case | stock | patched |
|---|---|---|
| normal Multiboot 1 | PASS | PASS |
| normal Multiboot 2 | PASS | PASS |
| `p_filesz` too large | guard overwritten | rejected |
| wrapping address | guard overwritten | rejected |

- The normal kernels boot with `multiboot /boot/kernel-normal.elf; boot` (`MB_TEST_KERNEL_OK magic=0x2badb002`) and `multiboot2 /boot/kernel-normal.elf; boot` (`MB_TEST_KERNEL_OK magic=0x36d76289`), on the stock and the patched builds of both branches ([normal-boot-regression.log](normal-boot-regression.log)).
- `p_filesz` too large: `p_filesz=0x2000 > p_memsz=0x1000`, with the guard at `0x04002000`. On the stock builds the guard holds `OVERFLOW_B_FILESZ_GT_MEMSZ!!BBBB`, and GRUB loops on a heap abort, on `tb-dev` with `free magic is broken at 0x4002000`.
- Wrapping address: `0x04001000 + 0xfc000000`, with the guard at `0x04001000`. On the stock builds the guard holds `OVERFLOW_C_WRAP_32BIT_PHDR!!CCCC`, and GRUB loops on a heap abort, on `tb-dev` with `free magic is broken at 0x4001000`.
- Rejected: the patched builds print `error: invalid ELF segment size.`, the guard keeps `0xdeadbeef`, and GRUB returns to `grub>`.

## Environment and versions

- Branches tested:
  - `TrenchBoot/grub` `tb-dev` (`7abf7b642e23be2da24bbbf3dc92d70493bedb4b`, GRUB 2.13)
  - `TrenchBoot/grub` `grub-sl-2.12-v16` (`3be2ffd73c70fef4e0df785782ab68cac874f332`, GRUB 2.12)
- Emulator: QEMU 8.2.2 (`qemu-system-x86_64 -enable-kvm -m 256M -smp 1 -vga std -cdrom <iso> -boot d`).
- KSM was on in the host (`/sys/kernel/mm/ksm/run = 1`). This is a functional memory-corruption test only, with no timing or RSS claims.

## Not covered

- The second item of the issue, the inverted TPM 1.2 and 2.0 log format choice in `slrt.c`. It affects `grub-sl-2.12-v16` only, because `tb-dev` already fixed it in `d1abbefce`. It needs Intel TXT or AMD SKINIT DRTM hardware, which QEMU can't emulate, so it rests on the earlier unit harness ([proofs/TrenchBoot__grub__issue-49/](../TrenchBoot__grub__issue-49/README.md)).
- UEFI Secure Boot verification.

## Files

| File | What it holds |
|---|---|
| [results-summary.log](results-summary.log), [normal-boot-regression.log](normal-boot-regression.log) | the summary of the 16 runs and the normal boots |
| `tbdev-{stock,patched}-{filesz,wrap}.log`, `sl16-{stock,patched}-{filesz,wrap}.log` | the serial output and the QEMU monitor dump (`xp /16wx`) of each run |
| `tbdev-*.png`, `sl16-*.png` | full-screen QEMU VGA captures (720x400), with the same names |
| [mk_variants.c](mk_variants.c), [16-grub-tbdev.diff](16-grub-tbdev.diff), [16b-grub-aem.diff](16b-grub-aem.diff) | the test image generator and the two patches |

<!-- models: TrenchBoot/grub#49 -->
## Models used for each step of TrenchBoot/grub#49

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (no record names the session that found it) |
| verification | Gemini 4 Carbon, Gemini 4 Neon and Claude Opus 5.5 (QEMU runs on both branches, 12 Dec); Claude Opus 5.5 (ASan harness, 12 Dec) |
| patch | not recorded (the two diffs on the proof page were written before the QEMU runs, and no record names the session) |
| review | Claude Opus 5.5 (review before the 12 Dec edit); GPT 6.3 Astra (critique of the plan, then cut and reader checks of this text and title, 16 Dec) |
| text | Claude Fable 5.1 wrote this text (16 Dec) and GPT 6.3 Astra's cuts were taken unchanged; Claude Opus 5.5 wrote the fact sheet and plan and answered the critiques; earlier versions by Gemini 4 Carbon, Gemini 4 Neon and Claude Opus 5.5 |
| kind judgement | Claude Opus 5.5 (priority re-judge, 14 Dec: [bug:low] kept) |
<!-- /models: TrenchBoot/grub#49 -->

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the table above.

Written with AI assistance.
