# PATCH-SPEC: upstream coreboot `main`: Measure `bootblock` without CBFS file-hash verification in `tspi_init_crtm()`

- **Target repository**: Upstream `coreboot` (`main`, reproduced at `f7f284cf33386b4fd7903b2127573561c526a8f8`).
- **Downstream status (`Dasharo/coreboot` `a57f984e`)**: **Not affected** (verified live on `dasharo-vboot-stock`). Dasharo already carries a downstream workaround in `src/lib/cbfs.c:549-554` (`if (type && *type == CBFS_TYPE_BOOTBLOCK) skip_verification = true;`, comment: *"Bootblock will never have its hash due to how CBFS_VERIFICATION works. Skip its verification to let CRTM initialization pass."*), which was never upstreamed to `coreboot` `main`.
- **Writer requirement**: Claude Fable 5.2 (`anthropic/claude-fable-5-2`) must author the final submitted patch and Gerrit/PR text; this lane ran on Gemini 4 Neon and prototyped the fix locally only for 3-arm verification.
- **Tag**: `[sec:mid]` (on upstream coreboot boards built with `CONFIG_VBOOT=y`, `CONFIG_CBFS_VERIFICATION=y`, `CONFIG_TPM_MEASURED_BOOT=y`, `CONFIG_BOOTBLOCK_IN_CBFS=y`, and `!CONFIG_INTEL_TOP_SWAP_SEPARATE_REGIONS` without hardware Boot Guard / RO SPI `#WP`, an evil maid with flash write access can modify RO `bootblock` and `fallback/romstage` in `COREBOOT` with zero TPM PCR change).

## Four-line owner note (qubes-code-quality C1.2)
1. **Owner**: `tspi_init_crtm()` in `src/security/tpm/tspi/crtm.c:78-95` (or `_cbfs_alloc()` in `src/lib/cbfs.c` as Dasharo patched downstream; fixing the caller in `crtm.c:87` is narrower and matches line 84 immediately above it without weakening `_cbfs_alloc()` globally).
2. **Existing helper to reuse**: `cbfs_unverified_area_type_alloc()` (already called on line 84 for `CONFIG(INTEL_TOP_SWAP_SEPARATE_REGIONS)` with `"BOOTBLOCK"`, and unmapped via `cbfs_unmap(mapping)` on line 95).
3. **Sibling entry points**:
   - Non-x86 (`!CONFIG(ARCH_X86)`) uses `fmap_locate_area_as_rdev("BOOTBLOCK", ...)` -> `tpm_measure_region()`, unaffected.
   - `CONFIG(INTEL_TOP_SWAP_SEPARATE_REGIONS)` already calls `cbfs_unverified_area_type_alloc("BOOTBLOCK", "bootblock", NULL, NULL, NULL, &type)`, unaffected.
   - `!CONFIG(BOOTBLOCK_IN_CBFS)` calls `tspi_soc_measure_bootblock()`, unaffected.
4. **Places this patch changes**: `src/security/tpm/tspi/crtm.c` only (2-4 lines).

## Root cause
1. `util/cbfstool/cbfstool.c:330-339` (`verification_exclude()`) intentionally omits CBFS file hashes on `CBFS_TYPE_BOOTBLOCK`.
2. In upstream `coreboot` `main` (`f7f284cf`), `src/security/tpm/tspi/crtm.c:87` calls `cbfs_ro_type_map("bootblock", NULL, &type)`.
3. With `CONFIG_CBFS_VERIFICATION=y`, `cbfs_ro_type_map()` routes through `_cbfs_alloc(..., force_ro=true)` -> `cbfs_file_hash_mismatch()` (`src/lib/cbfs.c:181-186`), which rejects any file lacking a CBFS hash (`CBFS ERROR: 'bootblock' does not have a file hash!`) and returns `NULL`.
4. `tspi_init_crtm()` prints `TSPI: Couldn't measure bootblock into CRTM!` and returns `TPM_CB_FAIL`.
5. `tspi_cbfs_measurement()` (`crtm.c:136-145`) already set `crtm_measured = true`, logs `Initializing CRTM failed!`, and returns `TPM_CB_FAIL` before measuring the triggering stage (`fallback/romstage`), so both `CBFS: bootblock` AND `CBFS: fallback/romstage` are permanently absent from PCR 2 while later stages proceed normally.

## Required change
In `src/security/tpm/tspi/crtm.c:78-88`, replace `cbfs_ro_type_map("bootblock", NULL, &type)` with `cbfs_unverified_area_type_alloc("COREBOOT", "bootblock", NULL, NULL, NULL, &type)` (or select `const char *area = CONFIG(INTEL_TOP_SWAP_SEPARATE_REGIONS) ? "BOOTBLOCK" : "COREBOOT";` and call `cbfs_unverified_area_type_alloc(area, "bootblock", NULL, NULL, NULL, &type)` once).

Note for the writer:
- Compare this caller-side fix (`crtm.c:87`, matching line 84 and leaving `_cbfs_alloc()` strict) against Dasharo's downstream fix (`src/lib/cbfs.c:549-554` skipping verification for `CBFS_TYPE_BOOTBLOCK` inside `_cbfs_alloc()`). Note that `crtm.c` is the only caller that maps `CBFS_TYPE_BOOTBLOCK`, and `cbfs_unverified_area_type_alloc("COREBOOT", "bootblock", NULL, NULL, NULL, &type)` reuses the exact helper already used 3 lines above in `crtm.c:84` and still runs `tspi_cbfs_measurement()` inside `do_alloc()`.
- Verify `cbfs_fmap_region_hint()` vs `"COREBOOT"` (`cbfs.h:54` specifies RO CBFS is always `"COREBOOT"`).

## Must-keep-working list
- Non-vboot `TPM_MEASURED_BOOT=y` builds (`emulation/qemu-q35` + SeaBIOS): `CBFS: bootblock` and `CBFS: fallback/romstage` continue measuring identically into PCR 2.
- `INTEL_TOP_SWAP_SEPARATE_REGIONS=y` builds: continues measuring `"bootblock"` from `"BOOTBLOCK"`.
- `VBOOT=y` + `CBFS_VERIFICATION=y` + `TPM_MEASURED_BOOT=y` builds: `CBFS: bootblock` and `CBFS: fallback/romstage` are measured into PCR 2 with zero `CBFS ERROR`, and tampering RO `bootblock` moves PCR 2 and breaks Qubes AEM unseal.
- Zero new compiler warnings.

## Verification evidence collected by EXP-U64
- Arm 1 (stock `f7f284cf`, ROM `c0941e9b...`): `cb-B1-vboot-stock` vs `cb-B2-vboot-ro-bootblock` (`TAMPBLOCK`): `CBFS ERROR: 'bootblock' does not have a file hash!`, all 24 PCRs `0..23` identical (`PCR2 = 841e321c8ece8e9a...`).
- Arm 2 (prototype fix, ROM `c78d2982...`): `cb-arm2-fixed-stock` (`PCR2 = be3670236e478c32...`, logs `CBFS: bootblock` and `CBFS: fallback/romstage`) vs `cb-arm2-fixed-tampered` (`PCR2 = bd68714bbd241ad9...`, `PCR2` and `PCR10` move).
- Arm 3 (reverted `f7f284cf`, ROM `c0941e9b...`): bit-for-bit identical ROM SHA-256 and PCRs to Arm 1; CRTM fails again.
- End-to-end Qubes OS R4.3.2 AEM verification: `AEM-B1`/`AEM-B2` vs `AEM-C1`/`AEM-C2`.
