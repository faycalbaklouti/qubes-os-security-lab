# EXP-U64 Covered Clean, Verified Upstream Duplicates, and Hardware-vs-QEMU Gap Analysis

## 1. Verified Clean Components & Behaviors

### coreboot `main` (`f7f284cf33386b4fd7903b2127573561c526a8f8`) + SeaBIOS (`rel-1.17.0` `b52ca86e`)
- **Non-vboot measured boot (`cb-A1-stock`)**: `FMAP: FMAP`, `CBFS: bootblock`, `CBFS: fallback/romstage`, `CBFS: fallback/postcar`, `CBFS: fallback/ramstage`, and `CBFS: fallback/payload` are all measured into PCR 2 (verified via CBMEM log + OS TPM2 PCR replay: 0 mismatches across PCR 0..9 once coreboot CBMEM events are prepended to SeaBIOS's event log).
- **PCI Option ROM measurement (`cb-A2-no-oprom`)**: SeaBIOS `callrom()` measures the emulated `e1000e` iPXE PCI option ROM into PCR 2 (`EV_EVENT_TAG`). Removing the NIC option ROM (`romfile=`) deterministically changes PCR 2 (`aca4f6da...` -> `49461344...`).
- **Stage integrity measurement (`cb-A3-romstage-tamper`)**: Flipping bytes in `fallback/romstage` changes PCR 2 (`aca4f6da...` -> `4533bf35...`).
- **vboot RW_A/RW_B verified boot fallback (`cb-B3-vboot-rwa-tamper`, `cb-B4-vboot-rwab-tamper`)**:
  - Tampering `FW_MAIN_A` causes vboot to reject Slot A (`VB2_ERROR_VDATA_VERIFY_DIGEST`) and fall back cleanly to verified `FW_MAIN_B`.
  - Tampering both `FW_MAIN_A` and `FW_MAIN_B` forces vboot RO recovery mode and changes `VBOOT: boot mode` in PCR 1 (`9405f714...` -> `649d4b52...`).

### Dasharo/coreboot (`a57f984ef3c8d042da051a46ef544e7d6e980e95` v0.2.1-rc1 & `qemu_q35_v0.3.0-rc2` `21e0bf2d5f8f030104345a42fa104c4c4ab0cf86`) + Dasharo/edk2 (`994cdd4513398011a50d8585055b604c1f6039ef`)
- **Single-bank SHA-256 TCG2 event-log replay (`d21-D1a-sha256`, `d30-D1c-sha256`)**: 100% match across PCR 0..9 (67 events on v0.2.1-rc1, 70 events on v0.3.0-rc2). Coreboot CBMEM events (`FMAP: FMAP`, `CBFS: bootblock`, `fallback/romstage`, `fallback/postcar`, `fallback/ramstage`, `root_key`, `fallback/payload`) are properly imported into the EDK2 TCG2 event log visible to Linux at `/sys/kernel/security/tpm0/binary_bios_measurements`.
- **Multi-bank TCG2 event-log replay on `v0.3.0-rc2` (`d30-D1d-multibank`)**: 100% match across all 4 active PCR banks (`sha1`, `sha256`, `sha384`, `sha512`) for PCR 0..9.
- **Dasharo/coreboot `a57f984e` vboot + `CBFS_VERIFICATION` CRTM measurement (`dasharo-vboot-stock`)**: Verified live with NovaCustom's vboot + `CBFS_VERIFICATION` + `TPM_MEASURED_BOOT` + `TPM_MEASURED_BOOT_INIT_BOOTBLOCK` Kconfig options on QEMU q35. Unlike upstream coreboot `main` (`f7f284cf`, Finding 01), `Dasharo/coreboot` carries a downstream fix in `src/lib/cbfs.c:549-554` (`if (type && *type == CBFS_TYPE_BOOTBLOCK) skip_verification = true;`), so `CBFS: bootblock` and `CBFS: fallback/romstage` ARE both properly measured into PCR 2 on Dasharo NovaCustom boards.
- **Coreboot romstage tamper on Dasharo (`d21-D9-romstage-tamper`)**: Modifying `fallback/romstage` changes PCR 2 (`d1caaace...` -> `9b3eb4cb...`).
- **Dasharo System Features Setup Options (`d30-D2` through `d30-D5`)**:
  - `NetworkBoot` (`00` -> `01`): changes PCR 1 (`9bd70725...` -> `1170b70f...`).
  - `UsbMassStorage` (`01` -> `00`): changes PCR 1 (`9bd70725...` -> `0e7483fc...`).
  - `Ps2Controller` (`01` -> `00`): changes PCR 1 (`9bd70725...` -> `c1eff91c...`).
  - `OptionRomPolicy` (`Enable all` `01` -> `Disable all` `00`): changes both PCR 1 (`9bd70725...` -> `595855c6...`) and PCR 2 (`7bfa6e5f...` -> `9cee0c85...`, confirming the `e1000e` PCI option ROM is skipped).
- **Runtime Firmware Update Mode (FUM) request physical-presence gate (`d21-D10-runtime-fum`)**: Writing `FirmwareUpdateModeRequest` from OS root via `efivarfs` (`FUM_WRITE_RC=0`) displays `!!! WARNING !!! / Press 3 to continue.` on the next boot and automatically reboots with FUM disabled if no physical keypress occurs within 30 seconds.
- **Unsigned FMP capsule without EmbeddedDriver (`d21-U1-unsigned-nodrv`) and untrusted-key signed FMP capsule (`d21-U4-testcert-signed`)**: Both rejected (`EFI_STATUS = 0x8000000000000006` in `Capsule0000`/`Capsule0001`), flash unmodified, ESRT `last_attempt_status=0`.
- **Dasharo Tools Suite (`dts-scripts` `3b6df51a`, `meta-dts` `70e691f1`)**: Tested `verify_artifacts()` directly in a clean harness on `aws2` against 4 adversarial inputs: (1) forged unsigned binary, (2) tampered payload with valid signature, (3) valid signature from an untrusted GPG key, and (4) mismatched SHA-256 checksum file. All 4 rejected cleanly (non-zero exit); genuine signed artifact accepted.

### Qubes OS Anti Evil Maid (`anti-evil-maid-4.2.1-1.fc41`, `qubes-antievilmaid` `c085d776`)
- **Stock DRTM configuration (`SEAL="--pcr 13 --pcr 17 --pcr 18 --pcr 19"`)**: Fails closed when Intel TXT SMX is absent (`TBOOT: ERR: CPU does not support SMX`; `anti-evil-maid-seal: PCR sanity check failed! Bad PCRs: 17, 18, 19`). Does not silently fall back to sealing without DRTM PCRs.

---

## 2. Verified Upstream Duplicates (Reproduced Live, Not Filed as New Findings)

1. **`Dasharo/dasharo-issues#1075`: Unsigned FMP `EmbeddedDriver` executes in pre-boot DXE on `CAPSULES_V1` (`a57f984e`, affecting all 8 Qubes-certified NovaCustom laptops; fixed in `v0.3.0-rc2` `CAPSULES_V2` / `SealedCapsulesDxe`)**:
   - **Live reproduction (`d21-U2-unsigned-edrv`, `d21-U2b-unsigned-edrv2`, `d21-sb-on-u2`)**: Submitting an unsigned FMP capsule carrying a PE/COFF `EmbeddedDriver` via `/dev/efi_capsule_loader` on `dasharo-q35-dasharo-a57f984e.rom` (`CAPSULES_V1`): even with **UEFI Secure Boot enabled (`SecureBoot=01`)** on Boot 1 (`d21-sb-on-u2`, `PCR07=67fb7b4a...`): enters `FirmwareUpdateMode=01` with `SecureBoot=00` and **no physical-presence prompt**, executes the unsigned driver in DXE (`[U64] UNSIGNED_EMBEDDED_DRIVER_EXECUTED_IN_DXE!`), and reboots with `SecureBoot=01` and all PCRs `0..7` identical to Boot 1.
   - **Fix verification (`d30-U3-v2-unsigned-edrv`)**: Submitting the exact same capsule on `dasharo-q35-v0.3.0-rc2.rom` (`CONFIG_EDK2_CAPSULES_V2=y` + `SealedCapsulesDxe`) rejects it before `StartFmpImage()` with `Firmware Update Failed / Result: Capsule has failed FMP validation (error: Unsupported) / No payloads were processed.` Zero driver execution.
   - **Note for Qubes users on NovaCustom laptops**: In `Dasharo/coreboot` `a57f984e`, all 8 NovaCustom configs still have `# CONFIG_EDK2_CAPSULES_V2 is not set` (using `CAPSULES_V1`). Any NovaCustom release shipped prior to migrating to `CAPSULES_V2` remains affected by `#1075`.

2. **`Dasharo/dasharo-issues#1354`: Multi-bank `SHA384` PCR 2 event-log replay mismatch on `v0.2.1-rc1` (`d21-D1b-multibank`), fixed on `v0.3.0-rc2` (`d30-D1d-multibank`)**:
   - On `dasharo-q35-dasharo-a57f984e.rom` with `sha1,sha256,sha384` banks active, `sha1` and `sha256` replay cleanly across PCR 0..9, while `sha384` mismatches on PCR 2 (`actual=e1d2cd0170c41da8...`, `replay=28c5ab1e993438a7...`).
   - On `dasharo-q35-v0.3.0-rc2.rom` (`d30-D1d-multibank`), all 4 banks (`sha1`, `sha256`, `sha384`, `sha512`) replay with 0 mismatches across PCR 0..9.

3. **`SeaBIOS` Gerrit CL `96058`: SeaBIOS `tpm_set_log_area()` overwrites coreboot's CBMEM TPM2 event log**:
   - Confirmed in `cb-A1-stock` and `cb-B1-vboot-stock`: Linux `/sys/kernel/security/tpm0/binary_bios_measurements` contains only SeaBIOS's 17 events, causing OS-only replay to fail on PCR 2 (and PCR 1 under vboot). Prepending coreboot's 6 (or 7 under vboot) CBMEM events produces a 100% match across PCR 0..9.

4. **`sub-f3` note (`Dasharo/coreboot` `a57f984e`): `boot_device_security_lockdown()` logs a failed SPI flash write-protection lock and continues booting**:
   - Already covered in `runs/master-completion-20261211/sub-f3-dasharo-trenchboot-trousers/REPORT.md`; not repeated here.

---

## 3. What Needs Physical Hardware and Why (QEMU q35 vs Certified Dasharo/Qubes Boards)

Emulated QEMU q35 (`emulation/qemu-q35`) + `swtpm` faithfully executes the exact same coreboot `tspi`/`vboot`/`cbfs` C code, SeaBIOS `boot_cbfs()`/`tcgbios.c`, Dasharo `Tcg2Dxe`/`DasharoVariablesLib`/`FmpDxe`/`SealedCapsulesDxe`, and Qubes OS R4.3.2 `anti-evil-maid` dracut/dom0 stack, **except** for the following hardware-dependent mechanisms that QEMU does not emulate or implements differently:

1. **SPI flash write protection (ICH/PCH `BIOS_CNTL` `BLE`/`BIOSWE`/`SMM_BWP`, Protected Range registers `PR0`-`PR4`, Flash Descriptor permissions, and physical SPI `#WP` pin)**:
   - QEMU q35 uses `cfi.pflash01` (`-global driver=cfi.pflash01,property=secure,value=off` or `on` for SMM-only writes) rather than a real Intel PCH SPI controller. Thus `LockBios`, `SmmBwp`, `PR0`-`PR4`, and SPI flash descriptor locks (as well as external clip-on programmer attacks while powered off, which bypass `BIOS_CNTL`/`PRx` unless hardware `#WP` + status-register SRP0/BP bits are set) cannot be tested for electrical/chipset enforcement under QEMU.
   - Because Dasharo's QEMU Q35 defconfig omits `LockBios`, `SmmBwp`, `Iommu`, and `MeMode` menus (unlike `novacustom_*`), those menu items' *hardware register* side effects were not exercised on QEMU; their *PCR 1 measurement* path (`DasharoMeasureVariables()` in `DasharoVariablesLib.c`) IS shared code and was verified directly.
2. **Intel Boot Guard & CBnT (Converged Boot Guard and TXT) / ACM**:
   - QEMU does not emulate Intel Boot Guard (`ACM` verification of the Initial Boot Block before x86 reset vector execution) or `INTEL_CBNT_SUPPORT`.
   - Qubes-certified NovaCustom Dasharo laptops ship with Intel Boot Guard unfused/disabled (`!CONFIG_INTEL_CBNT_SUPPORT` and `CONFIG_VBOOT_MOCK_SECDATA=y`) so users can flash open-source firmware updates. While Dasharo's downstream `src/lib/cbfs.c:549-554` workaround protects Dasharo builds from Finding 01, any upstream coreboot build with `VBOOT=y` + `CBFS_VERIFICATION=y` + `TPM_MEASURED_BOOT=y` on hardware without fused Boot Guard is directly affected by Finding 01.
3. **AMD Platform Security Boot (PSB) / PSP**:
   - Not emulated by QEMU q35; applies to AMD boards (`apu`, AMD desktop/server Dasharo targets), not Intel NovaCustom laptops.
4. **Intel Management Engine (ME) state & HAP / ME-disabled mode**:
   - QEMU has no CSME/HECI device, so `MeMode` (`Enabled`, `Soft-disabled (HAP)`, `Disabled`) and `DasharoCapsulesCanPersistAcrossReset()` ME-descriptor checks (`PcdShowIntelMeMenu=FALSE` on QEMU Q35) are bypassed in QEMU and require a real Intel PCH.
5. **Pre-boot DMA protection (real Intel VT-d DMAR / PMR, Thunderbolt/USB4 PCIe tunneling, PCIe ACS)**:
   - While QEMU can emulate `intel-iommu`, real pre-boot DMA attacks from malicious Thunderbolt/USB4/NVMe/PCIe devices during the bootblock-to-OS-IOMMU-init window (and real `Iommu` setup toggle behavior) require physical PCIe/Thunderbolt hardware and Intel VT-d DMA remapping tables.
6. **SMRR, TSEG lockdown, and real SMM/SPI interaction**:
   - QEMU supports `q35,smm=on` and `SMMSTORE` via `cfi.pflash01`, but does not model hardware cache-poisoning / SMRR / MSEG / `D_LCK` silicon bugs or real PCH SMI handlers (`SmmBwp` enforcement on SPI flash writes).
7. **Intel TXT / DRTM (`GETSEC[SENTER]`, SINIT ACM, TPM Locality 2/4 PCR 17-22)**:
   - KVM/QEMU does not expose Intel SMX (`CPUID.1:ECX[6]`), so `tboot` prints `TBOOT: ERR: CPU does not support SMX` and falls back to non-DRTM boot. As verified in Phase 4, stock AEM DRTM (`PCR 13, 17, 18, 19`) refuses to seal on QEMU/KVM (`Bad PCRs: 17, 18, 19`). Our Phase 4 AEM tamper matrix therefore tested **SRTM AEM (`PCR 0-7 + 13`)**, which is the exact configuration required on platforms without Intel TXT (including coreboot/Dasharo systems that lack TXT SINIT support) and directly tests firmware-to-PCR integrity.
8. **Real discrete TPM (dTPM 2.0 over SPI/LPC) / Intel PTT (fTPM) vs `swtpm`**:
   - `swtpm` implements the TCG TPM 2.0 command set over TIS MMIO accurately for PCR extends, event logs, NV indices, and sealing/unsealing, but does not model discrete-bus interposer/reset attacks (e.g., LPC/SPI bus sniffing or physical `TPM_RST#` glitches against unencrypted TIS sessions) or real fTPM/dTPM firmware quirks/errata.
