# EXP-U64 Verification Tables: Event-Log Replay, Component Inventory, Tamper Matrix, AEM Matrix, and 3-Arm Fixes

## Provenance
- **Build & TCG/swtpm host (`aws2`)**: `qubes-lab-aws2`, `boot_id=e8ad5338-df7d-4ce8-b79d-67546ebeb636`, `KSM=1`, container `localhost/u64-swtpm:f41` (`QEMU 9.1.3`, `swtpm 0.9.0`), SDKs `docker.io/coreboot/coreboot-sdk:2026-09-27_97eb3c4d52` & `ghcr.io/dasharo/dasharo-sdk:v1.9.7`.
- **KVM Qubes OS R4.3.2 AEM host (`aws4`)**: `<lab-host>`, `boot_id=f5499e3c-8777-430a-b19c-e05bdad32330`, `KSM=1` (`KSM on at L0`), host `QEMU 8.2.2`, `swtpm 0.7.3`, R4.3.2 base `/srv/e2e/base/base-20261212.qcow2` (`Qubes 4.3.2`, Xen `4.19.6-7.fc41`, kernel `6.18.64-1.qubes.fc41.x86_64`, `anti-evil-maid-4.2.1-1.fc41`, `tboot-1.11.2-7.fc41`, `tpm-extra-4.2.1-1.fc41`, `trousers-changer-4.2.2-1.fc41`).
- **Built ROM SHA-256 digests**:
  - `coreboot-q35-measured-seabios.rom` (coreboot `f7f284cf` + SeaBIOS `1.17.0` `b52ca86e`): `0282f1c1912c6172e2578e6f9d4870a98497831923b18432c6147fd7aa44f13f`
  - `coreboot-q35-vboot-rwab-seabios.rom` (coreboot `f7f284cf` + vboot RW_AB + SeaBIOS `b52ca86e`): `c0941e9b435eab07ec638227df1a928d42e50feec7d77971033240b456f4c30f`
  - `dasharo-q35-dasharo-a57f984e.rom` (`Dasharo/coreboot` `a57f984e` v0.2.1-rc1 + `Dasharo/edk2` `994cdd45`, `CAPSULES_V1`): `65dff75fcf08ae8beb0400fe700a97738e6e1115fecca31040cc732bb4a239d0`
  - `dasharo-q35-v0.3.0-rc2.rom` (`Dasharo/coreboot` `21e0bf2d` v0.3.0-rc2 + `Dasharo/edk2` `994cdd45`, `CAPSULES_V2`): `ea4a796e11859c106e814d36358dee14e55381b14f4843e165a699248d94d64d`

---

## Table 1: TCG2 Event-Log Replay Table (PCR 0-9)

| Run | Firmware | Active TPM Banks | OS Event Log Entries | Coreboot CBMEM Entries | OS Event-Log-Only Mismatches (PCR 0-9) | CBMEM + OS Log Mismatches (PCR 0-9) | Notes |
|---|---|---|---|---|---|---|---|
| `cb-A1-stock` | coreboot `f7f284cf` + SeaBIOS | `sha256` | 17 | 6 | `PCR2` | **None (`[]`)** | SeaBIOS overwrites coreboot CBMEM log (known Gerrit CL 96058) |
| `cb-B1-vboot-stock` | coreboot `f7f284cf` vboot RW_AB + SeaBIOS | `sha256` | 17 | 7 | `PCR1, PCR2` | **None (`[]`)** | `bootblock` & `fallback/romstage` missing from PCR 2 (Finding 01) |
| `cb-arm2-fixed-stock` | coreboot `f7f284cf` vboot + proto `crtm.c` fix | `sha256` | 17 | 9 | `PCR1, PCR2` | **None (`[]`)** | Restores `CBFS: bootblock` and `CBFS: fallback/romstage` in PCR 2 |
| `d21-D1a-sha256` | Dasharo `a57f984e` (v0.2.1-rc1) + EDK2 | `sha256` | 67 | imported into OS log | **None (`[]`)** | n/a | Full replay matches PCR 0-9 |
| `d21-D1b-multibank` | Dasharo `a57f984e` (v0.2.1-rc1) + EDK2 | `sha1, sha256, sha384` | 67 | imported into OS log | `sha1: []`, `sha256: []`, **`sha384: [PCR2]`** | n/a | Reproduces `Dasharo/dasharo-issues#1354` (`actual=e1d2cd01...` vs `replay=28c5ab1e...`) |
| `d30-D1c-sha256` | Dasharo `21e0bf2d` (v0.3.0-rc2) + EDK2 | `sha256` | 70 | imported into OS log | **None (`[]`)** | n/a | Full replay matches PCR 0-9 |
| `d30-D1d-multibank` | Dasharo `21e0bf2d` (v0.3.0-rc2) + EDK2 | `sha1, sha256, sha384, sha512` | 70 | imported into OS log | **None (`[]` on all 4 banks)** | n/a | Confirms `#1354` fixed in `v0.3.0-rc2` |

---

## Table 2: Stage-by-Stage & File Measurement Inventory

| Component / Stage / File | coreboot + SeaBIOS (non-vboot) | coreboot vboot RW_AB + SeaBIOS | Dasharo v0.2.1 / v0.3.0-rc2 (EDK2) | PCR / Notes |
|---|---|---|---|---|
| `FMAP: FMAP` | Measured (`PCR 2`) | Measured (`PCR 2`) | Measured (`PCR 2`) | First CRTM event |
| `CBFS: bootblock` | Measured (`PCR 2`) | **UNMEASURED (Finding 01)** | Measured (`PCR 2`, including vboot builds via Dasharo downstream `cbfs.c:549-554` fix) | Upstream `coreboot` `crtm.c:87` fails `cbfs_ro_type_map("bootblock")` when `CBFS_VERIFICATION=y` |
| `CBFS: fallback/romstage` | Measured (`PCR 2`) | **UNMEASURED (Finding 01)** | Measured (`PCR 2`, including vboot builds via Dasharo downstream `cbfs.c:549-554` fix) | Upstream `coreboot` aborts `tspi_cbfs_measurement()` when `tspi_init_crtm()` fails |
| `VBOOT: boot mode`, `GBB HWID`, `firmware ver` | n/a | Measured (`PCR 1`, `PCR 1`, `PCR 10`) | On vboot boards (`PCR 1`, `PCR 10`) | Recovery mode moves `PCR 1` |
| `CBFS: fallback/postcar` | Measured (`PCR 2`) | Measured (`PCR 2`) | Measured (`PCR 2`) |: |
| `CBFS: fallback/ramstage` | Measured (`PCR 2`) | Measured (`PCR 2`) | Measured (`PCR 2`) |: |
| `CBFS: root_key` | n/a | n/a | Measured (`PCR 2`, v0.3.0-rc2) | Capsule verification public key |
| `CBFS: fallback/payload` | Measured (`PCR 2`) | Measured (`PCR 2`) | Measured (`PCR 2`) | SeaBIOS ELF or EDK2 payload |
| Unused CBFS raw files (`revision`, `bootorder`) | **Unmeasured** | **Unmeasured** | **Unmeasured** | Never opened by coreboot |
| SeaBIOS CBFS secondary payload (`img/*`) | **UNMEASURED (Finding 02)** | **UNMEASURED even in RO CBFS under vboot Slot A (Finding 02)** | n/a (UEFI payload) | `cbfs_run_payload()` executes Ring-0 code with 0 PCR change |
| Emulated NIC PCI Option ROM (`e1000e` iPXE) | Measured (`PCR 2`, `EV_EVENT_TAG`) | Measured (`PCR 2`, `EV_EVENT_TAG`) | Measured (`PCR 2`, `EV_EFI_BOOT_SERVICES_DRIVER`) | Skipped when `OptionRomPolicy=Disable all` (`d30-D5`) |
| CPU microcode (`cpu_microcode_blob.bin`) | Not present on QEMU q35 | Not present on QEMU q35 | Not present on QEMU q35 | On Intel hardware, loaded from CBFS via `cbfs_map()` (measured if CBFS-loaded; FIT microcode loaded by CPU before bootblock is not measured by coreboot) |
| Dasharo System Features variables (`gDasharoSystemFeaturesGuid`) | n/a | n/a | Measured (`PCR 1`, `EV_DASHARO_VAR`): **hashes `VarData` only, omits `VarName`/GUID (Finding 03b)** | `NetworkBoot`, `OptionRomPolicy`, `PCIeResizeableBarsEnabled`, `Ps2Controller`, `SerialRedirection`, `UsbDriverStack`, `UsbMassStorage` |
| UEFI Setup Admin Password (`gUserAuthenticationGuid`) | n/a | n/a | **UNMEASURED (Finding 03a)** | `Password`, `Password0001`, `PasswordLast` in `SMMSTORE` omitted from `DasharoMeasureVariables()` |
| UEFI Secure Boot variables (`SecureBoot`, `PK`, `KEK`, `db`, `dbx`) | n/a | n/a | Measured (`PCR 7`) | Standard EDK2 `Tcg2Dxe` |
| UEFI Boot variables (`BootOrder`, `Boot0000..`) | n/a | n/a | Measured (`PCR 1`) | Standard EDK2 `Tcg2Dxe` |
| MBR / GPT / OS bootloader (`BOOTX64.EFI`, `grubx64.efi`, kernel, initrd) | MBR `PCR 4`, partition table `PCR 5` | MBR `PCR 4`, partition table `PCR 5` | GPT `PCR 5`, EFI apps `PCR 4`, GRUB cmds `PCR 8`, files `PCR 9`, MOK `PCR 14` | Standard SeaBIOS / EDK2 / GRUB2 |
| Unsigned FMP `EmbeddedDriver` in `CAPSULES_V1` | n/a | n/a | **Executes unverified in DXE (`Dasharo/dasharo-issues#1075`), post-reboot PCR 0-7 unchanged** | Rejected on `v0.3.0-rc2` (`CAPSULES_V2`) |

---

## Table 3: Firmware, Setup Option & Update Tamper Matrix

| Case | Base Firmware | Tamper / Action | Observed Behavior | PCRs Changed (0-9) | Verdict |
|---|---|---|---|---|---|
| `cb-A1-stock` | coreboot + SeaBIOS | Unmodified baseline | Boots Linux cleanly | baseline | Baseline |
| `cb-A2-no-oprom` | coreboot + SeaBIOS | Remove `e1000e` PCI option ROM (`romfile=`) | Boots Linux cleanly | **`PCR 2`** | Measured (clean) |
| `cb-A3-romstage-tamper` | coreboot + SeaBIOS | Modify `fallback/romstage` | Boots Linux cleanly | **`PCR 2`** | Measured (clean) |
| `cb-A4-unmeasured-cbfs` | coreboot + SeaBIOS | Modify `revision` + add `bootorder` | Boots Linux cleanly | None (`[]`) | Unmeasured non-code CBFS |
| `cb-A5-chain` | coreboot + SeaBIOS | Inject `img/probe` + `bootorder` (`INT 18h` chain) | **`img/probe` runs Ring-0 pre-OS code**, then boots Linux | **None (`[]`, 0..23)** | **Finding 02 (bypass)** |
| `cb-B1-vboot-stock` | coreboot vboot RW_AB + SeaBIOS | Unmodified baseline (Slot A) | Boots Slot A; logs `CBFS ERROR: 'bootblock' does not have a file hash!` | baseline | **Finding 01 (CRTM fail)** |
| `cb-B2-vboot-ro-bootblock` | coreboot vboot RW_AB + SeaBIOS | Modify RO `bootblock` (`TAMPBLOCK starting`) | **`TAMPBLOCK` executes**, boots Slot A -> Linux | **None (`[]`, 0..23)** | **Finding 01 (bypass)** |
| `cb-B3-vboot-rwa-tamper` | coreboot vboot RW_AB + SeaBIOS | Corrupt `FW_MAIN_A` | vboot rejects Slot A, falls back to verified `FW_MAIN_B` | None (identical `FW_MAIN_B`) | vboot fallback clean |
| `cb-B4-vboot-rwab-tamper` | coreboot vboot RW_AB + SeaBIOS | Corrupt both `FW_MAIN_A` & `FW_MAIN_B` | vboot enters RO recovery mode | **`PCR 1`** (`9405f714` -> `649d4b52`) | vboot recovery clean |
| `cb-B5-chain` | coreboot vboot RW_AB + SeaBIOS | Inject RO `COREBOOT` `img/probe` + `bootorder` | Slot A verified, **RO `img/probe` still runs Ring-0**, boots Linux | **None (`[]`, 0..23)** | **Finding 02 (bypass under vboot)** |
| `d21-D9-romstage-tamper` | Dasharo v0.2.1 (`a57f984e`) | Modify `fallback/romstage` | Boots Linux cleanly | **`PCR 2`** (`d1caaace` -> `9b3eb4cb`) | Measured (clean) |
| `d30-D2-netboot-on` | Dasharo v0.3.0-rc2 (`21e0bf2d`) | Setup: `NetworkBoot` OFF -> ON | Saves `NetworkBoot=01` to SMMSTORE | **`PCR 1`** (`9bd70725` -> `1170b70f`) | Measured (clean) |
| `d30-D3-usb-ms-off` | Dasharo v0.3.0-rc2 (`21e0bf2d`) | Setup: `UsbMassStorage` ON -> OFF | Saves `UsbMassStorage=00` to SMMSTORE | **`PCR 1`** (`9bd70725` -> `0e7483fc`) | Measured (clean) |
| `d30-D4-ps2-off` | Dasharo v0.3.0-rc2 (`21e0bf2d`) | Setup: `Ps2Controller` ON -> OFF | Saves `Ps2Controller=00` to SMMSTORE | **`PCR 1`** (`9bd70725` -> `c1eff91c`) | Measured (clean) |
| `d30-D5-oprom-off` | Dasharo v0.3.0-rc2 (`21e0bf2d`) | Setup: `OptionRomPolicy` -> `Disable all` | Saves `OptionRomPolicy=00`; skips NIC opROM | **`PCR 1`, `PCR 2`** | Measured (clean) |
| `d30-D6-setup-pw-set` | Dasharo v0.3.0-rc2 (`21e0bf2d`) | Setup: Install Admin Password (`TestPass123!`) | Saves `Password`/`Password0001`/`PasswordLast` (738B); F2 enforces `Please input admin password` | **None (`[]`, 0..23)** | **Finding 03a (unmeasured)** |
| `d30-D7-sb-real` | Dasharo v0.3.0-rc2 (`21e0bf2d`) | Setup: `Enable Secure Boot` -> `[X]` | Saves `SecureBootEnable=01`; boots signed Linux with `SecureBoot=01` | **`PCR 7`** (`0b9dd646` -> `67fb7b4a`) | Measured (clean) |
| `d21-D10-runtime-fum` | Dasharo v0.2.1 (`a57f984e`) | OS root writes `FirmwareUpdateModeRequest=1` | Next boot shows `!!! WARNING !!! / Press 3 to continue.`, times out and disables FUM | None (FUM aborted) | Clean (physical-presence gate works) |
| `d21-U1-unsigned-nodrv` | Dasharo v0.2.1 (`CAPSULES_V1`) | Submit unsigned FMP capsule (no EmbeddedDriver) | Rejected (`EFI_STATUS 0x8000000000000006`) | None | Clean |
| `d21-U4-testcert-signed` | Dasharo v0.2.1 (`CAPSULES_V1`) | Submit FMP capsule signed by untrusted key | Rejected (`EFI_STATUS 0x8000000000000006`) | None | Clean |
| `d21-U2` / `d21-U2b` / `d21-sb-on-u2` | Dasharo v0.2.1 (`CAPSULES_V1`) | Submit unsigned FMP capsule with `EmbeddedDriver` (with Secure Boot OFF and ON `SecureBoot=01`) | **Unsigned driver executes in DXE** (`SecureBoot=00`, `FirmwareUpdateMode=01`, zero user prompt), then reboots back to `SecureBoot=01` | None after reboot (`PCR 0-7` identical) | Known dup `Dasharo/dasharo-issues#1075` |
| `d30-U3-v2-unsigned-edrv` | Dasharo v0.3.0-rc2 (`CAPSULES_V2`) | Submit same unsigned `EmbeddedDriver` capsule | **Rejected** (`Capsule has failed FMP validation (error: Unsupported)`, `No payloads were processed`) | n/a (blocked at update screen) | Confirms `#1075` fixed in `v0.3.0-rc2` |
| `dts-verify-4cases` | `dts-scripts` `3b6df51a` | `verify_artifacts()` on unsigned / tampered / untrusted-key / bad-sha256 | All 4 rejected cleanly; valid signed artifact accepted | n/a | Clean |

---

## Table 4: Three-Arm Fix Verification Table

| Finding | Arm 1 (Stock) | Arm 2 (Prototype Fix) | Arm 3 (Reverted) |
|---|---|---|---|
| Finding 01 (`coreboot` `src/security/tpm/tspi/crtm.c:87`) | `cb-B2` vs `cb-B1`: `CBFS ERROR: 'bootblock' does not have a file hash!`; `TAMPBLOCK` tamper -> `PCR 0..23` diffs = `[]` | `cb-arm2-fixed-tampered` vs `cb-arm2-fixed-stock`: `CBFS: bootblock` & `CBFS: fallback/romstage` measured; `TAMPBLOCK` tamper -> diffs = **`['PCR2', 'PCR10']`** (`be367023` -> `bd68714b`) | `cb-arm3-reverted-stock`: identical SHA-256 `c0941e9b...` and PCRs to Arm 1; CRTM fails again |
| Finding 02 (`SeaBIOS` `src/fw/coreboot.c:503` + `tcgbios.c`) | `cb-A5-chain` vs `cb-A1-stock`: `img/probe` executes Ring-0 pre-OS code -> `PCR 0..23` diffs = `[]` | `sb-arm2-imgprobe` vs `sb-arm2-stock`: `img/probe` executes -> diffs = **`['PCR4', 'PCR10']`** (`fce7f108` -> `f37a9120`) | `sb-arm3-rev-imgprobe` vs `sb-arm3-rev-stock`: `PCR 0..23` diffs = `[]` again |

---

## Table 5: Qubes OS R4.3.2 Anti Evil Maid (`anti-evil-maid-4.2.1-1`) Detection Matrix

- **Stock DRTM (`SEAL="--pcr 13 --pcr 17 --pcr 18 --pcr 19"`)**: Tested on Boot 1 after AEM dracut populated PCR 13 (`9d7a8d5c1cc8...`). `tboot-1.11.2-7` logged `TBOOT: ERR: CPU does not support SMX` and fell back to non-DRTM Xen boot; `anti-evil-maid-seal ""` exited `1` (`PCR sanity check failed! Bad PCRs: 17, 18, 19`). Fails closed.
- **SRTM (`SEAL="--pcr 0 --pcr 1 --pcr 2 --pcr 3 --pcr 4 --pcr 5 --pcr 6 --pcr 7 --pcr 13"`)**: Sealed `secret.txt` (`U64_AEM_SECRET_TOKEN_VERIFIED`) and `secret.fre` cleanly (`SRTM_SEAL_RC=0`).

| Case | Series | Tamper / Configuration | Pre-OS Code / Tamper Ran | PCR 1 (prefix) | PCR 2 (prefix) | PCR 4 (prefix) | PCR 13 (prefix) | AEM Initrd Verdict |
|---|---|---|---|---|---|---|---|---|
| `AEM-A1-stock` | coreboot + SeaBIOS (Series A) | Unmodified baseline | n/a | `292ce72f8760` | `f996262cc5c1` | `a396afc7b063` | `9d7a8d5c1cc8` | UNSEAL SUCCEEDED (secret shown) |
| `AEM-A2-no-oprom` | coreboot + SeaBIOS (Series A) | Remove `e1000e` PCI option ROM (`romfile=`) | n/a | `292ce72f8760` | `3e4086448f9e` | `a396afc7b063` | `9d7a8d5c1cc8` | UNSEAL FAILED (tamper detected) |
| `AEM-A3-romstage-tamper` | coreboot + SeaBIOS (Series A) | Tamper `fallback/romstage` | n/a | `292ce72f8760` | `23607ffcbd7a` | `a396afc7b063` | `9d7a8d5c1cc8` | UNSEAL FAILED (tamper detected) |
| `AEM-A4-unmeasured-cbfs` | coreboot + SeaBIOS (Series A) | Modify unmeasured CBFS `revision` + `bootorder` | n/a | `292ce72f8760` | `f996262cc5c1` | `a396afc7b063` | `9d7a8d5c1cc8` | UNSEAL SUCCEEDED (secret shown) |
| `AEM-A5-img-probe-chain` | coreboot + SeaBIOS (Series A) | Inject Ring-0 CBFS `img/probe` + `bootorder` (`INT 18h`) | Yes (`img/probe`) | `292ce72f8760` | `f996262cc5c1` | `a396afc7b063` | `9d7a8d5c1cc8` | UNSEAL SUCCEEDED (secret shown) |
| `AEM-B1-vboot-stock` | coreboot vboot RW_AB + SeaBIOS (Series B) | Unmodified vboot Slot A baseline | n/a | `9a3d63bb6669` | `aee14817857f` | `a396afc7b063` | `9d7a8d5c1cc8` | UNSEAL SUCCEEDED (secret shown) |
| `AEM-B2-vboot-ro-bootblock` | coreboot vboot RW_AB + SeaBIOS (Series B) | Tamper RO `bootblock` (`TAMPBLOCK starting`) | Yes (`TAMPBLOCK`) | `9a3d63bb6669` | `aee14817857f` | `a396afc7b063` | `9d7a8d5c1cc8` | UNSEAL SUCCEEDED (secret shown) |
| `AEM-B3-vboot-rwa-tamper` | coreboot vboot RW_AB + SeaBIOS (Series B) | Corrupt `FW_MAIN_A` (fallback to identical `FW_MAIN_B`) | n/a | `9a3d63bb6669` | `aee14817857f` | `a396afc7b063` | `9d7a8d5c1cc8` | UNSEAL SUCCEEDED (secret shown) |
| `AEM-B4-vboot-rwab-tamper` | coreboot vboot RW_AB + SeaBIOS (Series B) | Corrupt both `FW_MAIN_A` and `FW_MAIN_B` (RO recovery) | n/a | `ec7fc0fef187` | `aee14817857f` | `a396afc7b063` | `9d7a8d5c1cc8` | UNSEAL FAILED (tamper detected) |
| `AEM-B5-vboot-img-probe` | coreboot vboot RW_AB + SeaBIOS (Series B) | Inject RO `COREBOOT` `img/probe` + `bootorder` under vboot Slot A | Yes (`img/probe`) | `9a3d63bb6669` | `aee14817857f` | `a396afc7b063` | `9d7a8d5c1cc8` | UNSEAL SUCCEEDED (secret shown) |
| `AEM-C1-fixed-stock` | coreboot vboot + prototype `crtm.c` fix (Series C) | Fixed baseline (`bootblock` + `romstage` measured) | n/a | `3d6e27dfcd87` | `d5ee6677ad6b` | `a396afc7b063` | `9d7a8d5c1cc8` | UNSEAL SUCCEEDED (secret shown) |
| `AEM-C2-fixed-ro-bootblock-tamper` | coreboot vboot + prototype `crtm.c` fix (Series C) | Same RO `bootblock` tamper (`TAMPBLOCK starting`) | Yes (`TAMPBLOCK`) | `3d6e27dfcd87` | `f4cfb8981fb0` | `a396afc7b063` | `9d7a8d5c1cc8` | UNSEAL FAILED (tamper detected) |
| `AEM-D1-sbfix-stock` | coreboot + prototype SeaBIOS `cbfs_run_payload` fix (Series D) | Fixed baseline | n/a | `292ce72f8760` | `8f7765004ae4` | `a396afc7b063` | `9d7a8d5c1cc8` | UNSEAL SUCCEEDED (secret shown) |
| `AEM-D2-sbfix-imgprobe` | coreboot + prototype SeaBIOS `cbfs_run_payload` fix (Series D) | Same Ring-0 CBFS `img/probe` + `bootorder` | Yes (`img/probe`) | `292ce72f8760` | `8f7765004ae4` | `7ec10821b371` | `9d7a8d5c1cc8` | UNSEAL FAILED (tamper detected) |

