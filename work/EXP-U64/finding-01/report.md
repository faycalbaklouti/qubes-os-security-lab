# Finding 01: Upstream coreboot `tspi_init_crtm()` skips measuring `bootblock` and `fallback/romstage` when `VBOOT` and `CBFS_VERIFICATION` are enabled (`[sec:mid]`)

## Security grounds
An attacker with brief physical access to a system running upstream coreboot with verified boot, CBFS verification, measured boot, and `bootblock` in CBFS (without Intel Top Swap separate regions or hardware Boot Guard) who can rewrite SPI flash can modify the read-only `bootblock` and `fallback/romstage` stages without changing any TPM PCR (`PCR 0..23`). The boundary crossed is untrusted pre-boot firmware flash to TPM SRTM measurements (`PCR 2`) trusted by Anti Evil Maid (SRTM mode) and boot attestation. Precondition: physical SPI flash write access on an upstream coreboot board without hardware-enforced Boot Guard or immutable RO SPI `#WP` locking. Shown live on upstream coreboot `main` (`f7f284cf`) under QEMU q35 with `swtpm`: modifying RO `bootblock` (`TAMPBLOCK starting`) executes in bootblock and boots Linux with all 24 TPM PCRs (`PCR 0..23`) identical to stock.

## Scope note on Dasharo/coreboot
Testing `Dasharo/coreboot` `a57f984e` live with the same vboot + `CBFS_VERIFICATION` + `TPM_MEASURED_BOOT` configuration (`dasharo-vboot-stock`) confirmed that **Dasharo is NOT affected**. Dasharo already carries a downstream fix in `src/lib/cbfs.c:549-554`:
```c
/*
 * Bootblock will never have its hash due to how CBFS_VERIFICATION works.
 * Skip its verification to let CRTM initialization pass.
 */
if (type && *type == CBFS_TYPE_BOOTBLOCK)
    skip_verification = true;
```
That downstream fix was never upstreamed to `coreboot` `main` (`f7f284cf`), so upstream coreboot builds remain vulnerable.

## Root cause
1. `util/cbfstool/cbfstool.c:330-339` (`verification_exclude()`) omits CBFS file hashes from `CBFS_TYPE_BOOTBLOCK`.
2. In upstream `coreboot` `main` (`f7f284cf`), `src/security/tpm/tspi/crtm.c:78-88` calls `cbfs_unverified_area_type_alloc("BOOTBLOCK", "bootblock", ...)` when `CONFIG_INTEL_TOP_SWAP_SEPARATE_REGIONS` is enabled, but calls `cbfs_ro_type_map("bootblock", NULL, &type)` otherwise.
3. Under `CONFIG_CBFS_VERIFICATION=y`, `cbfs_ro_type_map()` checks for a CBFS file hash in `src/lib/cbfs.c:181-186` and fails:
   ```
   [ERROR]  CBFS ERROR: 'bootblock' does not have a file hash!
   [INFO ]  TSPI: Couldn't measure bootblock into CRTM!
   [WARN ]  Initializing CRTM failed!
   [ERROR]  CBFS ERROR: failed to measure 'fallback/romstage' into TPM log
   ```
4. Because `tspi_cbfs_measurement()` sets `crtm_measured = true` before calling `tspi_init_crtm()` and returns early on error, neither `CBFS: bootblock` nor `CBFS: fallback/romstage` is extended into PCR 2. Later stages (`fallback/postcar`, `fallback/ramstage`, `fallback/payload`) continue booting and measuring normally.

## Live proof and 3-arm prototype verification
Tested on QEMU 9.1.3 TCG + `swtpm 0.9.0` with upstream coreboot `main` (`f7f284cf`, `emulation/qemu-q35`, `CONFIG_VBOOT=y`, `CONFIG_VBOOT_SLOTS_RW_AB=y`, `CONFIG_CBFS_VERIFICATION=y`, `CONFIG_TPM_MEASURED_BOOT=y`, `CONFIG_PAYLOAD_SEABIOS=y`).

| Arm | ROM SHA-256 | `bootblock` measured | `fallback/romstage` measured | Stock PCR 2 | Tampered `bootblock` (`TAMPBLOCK`) PCR 2 | PCR diffs (0..23) |
|---|---|---|---|---|---|---|
| Arm 1: Stock `f7f284cf` (`cb-B1` vs `cb-B2`) | `c0941e9b435eab07...` | No (`CBFS ERROR`) | No (`failed to measure`) | `841e321c8ece8e9a...` | `841e321c8ece8e9a...` | None (`[]`) |
| Arm 2: Prototype fix (`cb-arm2-fixed-stock` vs `cb-arm2-fixed-tampered`) | `c78d2982ce93de8d...` | Yes (`79331cb1` -> `96ae010d`) | Yes (`1b1ac864`) | `be3670236e478c32...` | `bd68714bbd241ad9...` | `['PCR2', 'PCR10']` |
| Arm 3: Reverted `f7f284cf` (`cb-arm3-reverted-stock`) | `c0941e9b435eab07...` | No (`CBFS ERROR`) | No (`failed to measure`) | `841e321c8ece8e9a...` | matches Arm 1 | Matches Arm 1 (`[]`) |

## End-to-end Qubes OS R4.3.2 AEM verification
Verified live on Qubes OS R4.3.2 (`anti-evil-maid-4.2.1-1.fc41`, Xen `4.19.6-7.fc41`, kernel `6.18.64-1.qubes.fc41.x86_64`) sealed to SRTM PCRs `0..7 + 13` on KVM + `swtpm 0.7.3`:
- `AEM-B1-vboot-stock`: UNSEALED (secret shown); `tampblock=False`, `probe_ran=False`, `PCR1=9a3d63bb66690c07`, `PCR2=aee14817857f687a`, `PCR4=a396afc7b063562e`.
- `AEM-B2-vboot-ro-bootblock`: UNSEALED (secret shown); `tampblock=True`, `probe_ran=False`, `PCR1=9a3d63bb66690c07`, `PCR2=aee14817857f687a`, `PCR4=a396afc7b063562e`.
- `AEM-C1-fixed-stock`: UNSEALED (secret shown); `tampblock=False`, `probe_ran=False`, `PCR1=3d6e27dfcd87c1b4`, `PCR2=d5ee6677ad6ba80c`, `PCR4=a396afc7b063562e`.
- `AEM-C2-fixed-ro-bootblock-tamper`: UNSEAL FAILED (detected); `tampblock=True`, `probe_ran=False`, `PCR1=3d6e27dfcd87c1b4`, `PCR2=f4cfb8981fb01df7`, `PCR4=a396afc7b063562e`.

## Hardware vs QEMU differences
- QEMU q35 does not emulate Intel Boot Guard or PCH SPI write-protection locks (`BIOS_CNTL`, `PR0`-`PR4`).
- Real upstream coreboot boards with unfused Boot Guard and writable SPI flash hit the same unmeasured `bootblock` and `fallback/romstage` path whenever `VBOOT=y`, `CBFS_VERIFICATION=y`, `TPM_MEASURED_BOOT=y`, `BOOTBLOCK_IN_CBFS=y`, and `!INTEL_TOP_SWAP_SEPARATE_REGIONS` are set.
- Boards with fused Intel Boot Guard, `CONFIG_INTEL_TOP_SWAP_SEPARATE_REGIONS=y`, or `Dasharo/coreboot` (which carries the downstream `src/lib/cbfs.c:549-554` fix) are not affected.

## Duplicate check
Checked our submission tracker, advisories, proofs, open queue, `Dasharo/dasharo-issues`, and `coreboot/coreboot` (`tspi_init_crtm bootblock`: 0 issues). Not a duplicate. Patch specification is in `finding-01/PATCH-SPEC.md`.
