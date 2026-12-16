# TrenchBoot/grub#49: QEMU i386-pc before/after proof (`tb-dev` and `grub-sl-2.12-v16`)

## Environment and versions

- Target branches:
  - `TrenchBoot/grub` `tb-dev` (`7abf7b642e23be2da24bbbf3dc92d70493bedb4b`, GRUB 2.13)
  - `TrenchBoot/grub` `grub-sl-2.12-v16` (`3be2ffd73c70fef4e0df785782ab68cac874f332`, GRUB 2.12)
- Emulator: QEMU 8.2.2 (`qemu-system-x86_64 -enable-kvm -m 256M -smp 1 -vga std -cdrom <iso> -boot d`)
- Host KSM state: enabled (`/sys/kernel/mm/ksm/run = 1`; functional memory-corruption test only, no timing or RSS claims)
- Patches: `16-grub-tbdev.diff` (for `tb-dev`) and `16b-grub-aem.diff` (for `grub-sl-2.12-v16`), adding `p_filesz > p_memsz` and 32-bit `p_paddr + p_memsz` wrap checks in `grub-core/loader/multiboot_elfxx.c`.

## Before / after results (16 QEMU runs)

| Build | `normal-mb1` | `normal-mb2` | `filesz` (`p_filesz=0x2000 > p_memsz=0x1000`, guard `0x04002000`) | `wrap` (`0x04001000 + 0xfc000000`, guard `0x04001000`) |
|---|---|---|---|---|
| `tb-dev` stock (`7abf7b64`) | PASS (`0x2badb002`) | PASS (`0x36d76289`) | FAIL: guard overwritten (`OVERFLOW_B_FILESZ_GT_MEMSZ!!BBBB`), heap abort loop (`free magic is broken at 0x4002000`) | FAIL: guard overwritten (`OVERFLOW_C_WRAP_32BIT_PHDR!!CCCC`), heap abort loop (`free magic is broken at 0x4001000`) |
| `tb-dev` patched | PASS (`0x2badb002`) | PASS (`0x36d76289`) | PASS: `error: invalid ELF segment size.`, guard intact (`0xdeadbeef`), returns to `grub>` | PASS: `error: invalid ELF segment size.`, guard intact (`0xdeadbeef`), returns to `grub>` |
| `grub-sl-2.12-v16` stock (`3be2ffd7`) | PASS (`0x2badb002`) | PASS (`0x36d76289`) | FAIL: guard overwritten (`OVERFLOW_B_FILESZ_GT_MEMSZ!!BBBB`), heap abort loop | FAIL: guard overwritten (`OVERFLOW_C_WRAP_32BIT_PHDR!!CCCC`), heap abort loop |
| `grub-sl-2.12-v16` patched | PASS (`0x2badb002`) | PASS (`0x36d76289`) | PASS: `error: invalid ELF segment size.`, guard intact (`0xdeadbeef`), returns to `grub>` | PASS: `error: invalid ELF segment size.`, guard intact (`0xdeadbeef`), returns to `grub>` |

## Normal-boot regression

Both `multiboot /boot/kernel-normal.elf; boot` (`MB_TEST_KERNEL_OK magic=0x2badb002`) and `multiboot2 /boot/kernel-normal.elf; boot` (`MB_TEST_KERNEL_OK magic=0x36d76289`) boot cleanly on stock and patched builds of both `tb-dev` and `grub-sl-2.12-v16`.

## Untested scope

- Item 2 (`slrt.c` inverted TPM 1.2/2.0 log format ternary on `grub-sl-2.12-v16` only; already fixed on `tb-dev` by `d1abbefce`) requires Intel TXT or AMD SKINIT DRTM hardware, which QEMU cannot emulate; it remains verified by the earlier unit harness (`proofs/TrenchBoot__grub__issue-49/`).
- UEFI Secure Boot verification was not tested here.

## Files

- `results-summary.log`, `normal-boot-regression.log`
- Per-run serial + QEMU monitor `xp /16wx` logs: `tbdev-{stock,patched}-{filesz,wrap}.log`, `sl16-{stock,patched}-{filesz,wrap}.log`
- Full-screen QEMU VGA PNG captures (720x400): `tbdev-{stock,patched}-{filesz,wrap}.png`, `sl16-{stock,patched}-{filesz,wrap}.png`
- `mk_variants.c`, `16-grub-tbdev.diff`, `16b-grub-aem.diff`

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
