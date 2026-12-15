# PATCH-SPEC: SeaBIOS: Measure CBFS secondary payloads (`img/*`) into TPM before execution

- **Target repository**: Upstream `SeaBIOS` (`master`, reproduced at `rel-1.17.0` `b52ca86e` bundled in coreboot `f7f284cf`)
- **Writer requirement**: Claude Fable 5.2 (`anthropic/claude-fable-5-2`) must author the final submitted patch and mailing-list/PR text; this lane ran on Gemini 4 Neon and only prototyped a 10-line fix locally for 3-arm verification.
- **Tag**: `[sec:mid]` (an evil maid with brief flash write access on coreboot+SeaBIOS systems: even with coreboot `VBOOT=y` + `CBFS_VERIFICATION=y` active: can add `img/<name>` and `bootorder` to RO `COREBOOT` CBFS, execute arbitrary Ring-0 pre-OS code before the OS bootloader, chain back via `INT 18h` to the normal OS disk, and leave all 24 TPM PCRs `0..23` bit-for-bit unchanged).

## Four-line owner note (qubes-code-quality C1.2)
1. **Owner**: `cbfs_run_payload()` in `src/fw/coreboot.c` (line 503), called from `boot_cbfs()` in `src/boot.c` (line 947), plus a TPM measurement helper in `src/tcgbios.c` / `src/tcgbios.h`.
2. **Existing helpers to reuse**: `tpm_add_measurement_to_log()` and `tpm_is_working()` in `src/tcgbios.c:1006`, matching `tpm_add_bcv()` (`src/tcgbios.c:1322`) and `tpm_add_cdrom()` (`src/tcgbios.c:1357`) called from `boot_disk()` and `boot_cdrom()` right above `boot_cbfs()` in `src/boot.c`.
3. **Sibling entry points**:
   - `boot_disk()` (`src/boot.c:900`) calls `tpm_add_bcv()` -> extends PCR 4 (`EV_IPL`) and PCR 5 (`EV_IPL_PARTITION_DATA`).
   - `boot_cdrom()` (`src/boot.c:936`) calls `tpm_add_cdrom()` -> extends PCR 4 (`EV_IPL`).
   - `callrom()` (`src/optionroms.c`) calls `tpm_option_rom()` -> extends PCR 2 (`EV_EVENT_TAG`).
   - `boot_cbfs()` (`src/boot.c:947`) -> `cbfs_run_payload()` (`src/fw/coreboot.c:503`) executes arbitrary ELF/SELF segments from CBFS with **zero** TPM measurement.
   - Note also: `bootorder` and `etc/*` CBFS config files read by SeaBIOS via `romfile_loadfile()` are also unmeasured by coreboot (when not loaded by coreboot itself) and by SeaBIOS; discuss with SeaBIOS maintainers whether measuring `bootorder` (or all CBFS payloads in `cbfs_run_payload()`, plus optionally rejecting unmeasured RO CBFS payloads when coreboot vboot booted RW) belongs in a follow-up.
4. **Places this patch changes**: `src/tcgbios.h`, `src/tcgbios.c`, `src/fw/coreboot.c` (~10 lines total).

## Root cause
1. `coreboot` measures only CBFS files that `coreboot` itself opens (`fallback/romstage`, `fallback/postcar`, `fallback/ramstage`, `fallback/payload`, etc.). It never opens `bootorder` or `img/*` secondary payloads intended for SeaBIOS.
2. When `SeaBIOS` runs `boot_cbfs()` -> `cbfs_run_payload(fhdr)`, it walks the CBFS `SELF` segments, decompresses/copies them into RAM, and jumps directly to `PAYLOAD_SEGMENT_ENTRY` (`func()`) without calling any `tcgbios.c` measurement function.
3. Furthermore, when `coreboot` is built with `CONFIG_VBOOT=y` and boots `SeaBIOS` from verified `FW_MAIN_A`, `SeaBIOS`'s `coreboot_cbfs_init()` still scans the RO `COREBOOT` CBFS region (not `FW_MAIN_A`), so adding `img/probe` + `bootorder` into RO `COREBOOT` executes unmeasured even when vboot Slot A verification succeeds.
4. After executing arbitrary pre-OS code, `img/probe` drops to real mode and executes `INT 18h`, returning cleanly to SeaBIOS `handle_18()` -> `do_boot(1)` -> `boot_disk(0x80)` -> GRUB -> Xen/Linux with all 24 TPM PCRs identical to stock.

## Required change
1. Add `void tpm_add_cbfs_payload(const char *name, const void *addr, u32 len);` in `src/tcgbios.h` and implement it in `src/tcgbios.c` using `tpm_add_measurement_to_log(4, EV_IPL, name, strlen(name), addr, len)` guarded by `if (!CONFIG_TCGBIOS || !tpm_is_working()) return;`.
   - Note for the writer: confirm against TCG PC Client Platform Firmware Profile whether PCR 4 (`EV_IPL`, matching `boot_disk` and `boot_cdrom`) or PCR 2 (`EV_POST_CODE` / `EV_EFI_BOOT_SERVICES_DRIVER`) is preferred by SeaBIOS maintainers, and verify that `be32_to_cpu(fhdr->offset)` and `be32_to_cpu(fhdr->len)` match the full CBFS file payload bytes before `cbfs_run_payload()` copies segments into RAM.
   - Check whether `cbfs_run_payload()` handles payloads outside 32-bit addressable flash or compressed payloads cleanly (the raw CBFS file body at `(void*)fhdr + be32_to_cpu(fhdr->offset)` of length `be32_to_cpu(fhdr->len)` is already directly read via `memcpy`/`ulzma` in `cbfs_run_payload()`).
2. Call `tpm_add_cbfs_payload(fhdr->filename, (void*)fhdr + be32_to_cpu(fhdr->offset), be32_to_cpu(fhdr->len));` at the top of `cbfs_run_payload()` before executing segments.
3. Separate follow-up design question (do not mix into this minimal commit): in `coreboot`, `SeaBIOS` reading `COREBOOT` RO CBFS while running under `VBOOT` RW slot bypasses vboot RW CBFS isolation.

## Must-keep-working list
- Normal HDD boot without `img/*` CBFS payloads: PCR 0..7 values remain identical to stock SeaBIOS (`sb-arm2-stock` matched `cb-A1-stock` PCR 4 = `fce7f1083082b16c...`).
- Booting a legitimate CBFS payload (`img/*`): payload still executes normally and returns via `INT 18h`, while extending PCR 4 and logging the `EV_IPL` event with `fhdr->filename` in the TCG2 event log.
- Builds with `CONFIG_TCGBIOS=n` compile cleanly with zero warnings (provide inline no-op stub or check `CONFIG_TCGBIOS` guard).

## Verification evidence already collected by EXP-U64
- Arm 1 (stock SeaBIOS `b52ca86e`): `cb-A5-chain` vs `cb-A1-stock` (and `cb-B5-chain` vs `cb-B1-vboot-stock`): `img/probe` prints `[U64] UNMEASURED_CBFS_PAYLOAD_EXECUTED_BEFORE_OS`, chains via `INT 18h` into Linux, ALL 24 PCRs `0..23` identical (`PCR4 = fce7f1083082b16c...`).
- Arm 2 (prototype 10-line fix): `sb-arm2-imgprobe` vs `sb-arm2-stock`: `img/probe` runs and chains into Linux, **PCR 4 changes** (`fce7f1083082b16c...` -> `f37a9120c14b876c...`, plus IMA PCR 10).
- Arm 3 (reverted SeaBIOS): `sb-arm3-rev-imgprobe` vs `sb-arm3-rev-stock`: ALL 24 PCRs identical again (`PCR4 = fce7f1083082b16c...`).
- End-to-end Qubes OS R4.3.2 AEM verification (Phase 4): `AEM-A1`, `AEM-A5`, `AEM-B1`, `AEM-B5` (attached from `aws4` run).
