# Finding 03: Dasharo/edk2 `DasharoVariablesLib.c` omits the UEFI Setup Admin Password from TPM measurement, hashes variables without names, and overflows a stack buffer in `QuickSort`

## Security grounds (Issue 3a: `[sec:low]`)
An attacker with brief physical access to a Dasharo UEFI laptop (including all Qubes-certified NovaCustom laptops) who can write to SPI flash can remove or replace the UEFI Setup Admin Password without changing any TPM PCR (`PCR 0..23`). The boundary crossed is firmware configuration authentication to TPM-measured boot state (`PCR 1`). Precondition: the user enables a UEFI Setup Admin Password to guard firmware settings and relies on TPM PCR measurements (such as Anti Evil Maid or attestation) to detect flash tampering. Shown live on `Dasharo/coreboot` `qemu_q35_v0.3.0-rc2` (`21e0bf2d`) with `Dasharo/edk2` (`994cdd45`): setting an Admin Password writes 738 bytes (`Password`, `Password0001`, `PasswordLast`) into `SMMSTORE` and makes `F2` prompt `Please input admin password`, while all 24 TPM PCRs (`PCR 0..23`) stay identical to the unprotected baseline.

Priority is `sec:low` because an attacker with flash write access could also change Setup options directly, which does change PCR 1. Wiping only the Setup Password leaves PCR 1 untouched and removes the password barrier for later Setup edits.

## Technical details
All three bugs are in `DasharoModulePkg/Library/DasharoVariablesLib/DasharoVariablesLib.c` in `Dasharo/edk2` `994cdd4513398011a50d8585055b604c1f6039ef`. This file is built into `Tcg2Dxe` on both `Dasharo/coreboot` `a57f984e` (v0.2.1-rc1) and `qemu_q35_v0.3.0-rc2` (`21e0bf2d`), and ships on all Dasharo UEFI boards including all 8 NovaCustom Qubes-certified laptops.

### 3a. UEFI Setup Admin Password omitted from TPM measurement (`DasharoVariablesLib.c:629-640`, `[sec:low]`)
`DasharoMeasureVariables()` measures only `gDasharoSystemFeaturesGuid` and `gApuConfigurationFormsetGuid`. `UserAuthenticationDxeSmm` stores the Setup Admin Password under `gUserAuthenticationGuid` (`Password`, `Password0001`, `PasswordLast`), which neither `Tcg2Dxe` nor `DasharoMeasureVariables()` measures.

Live verification on QEMU q35 + `swtpm 0.9.0` (`dasharo-q35-v0.3.0-rc2.rom`, SHA-256 `ea4a796e11859c106e814d36358dee14e55381b14f4843e165a699248d94d64d`):
1. Baseline (`d30-setup-base`): `PCR01 = 9bd707251d88cfc83d9093900bf66d416dbe4898596f65dc949b3089269b4c97`. Pressing `F2` enters Setup without a password.
2. Configured Admin Password via `User Password Management`, saved with `F10` (`setup-edit-D6-setup-pw-set`). The UI reported `Admin Password Status: Installed`.
3. Comparing `SMMSTORE` bytes (`0x90f4..0x93d5`, 738 bytes) confirmed `Password`, `Password0001`, and `PasswordLast` were written to flash.
4. Booting again and pressing `F2` (`d30-D6-verify-pw-prompt`) prompted `Please input admin password`.
5. Cold-booting Linux (`d30-D6-setup-pw-set`) produced identical values across all 24 PCRs (`PCR00..PCR23`) and identical PCR 1 `EV_DASHARO_VAR` events compared to `d30-setup-base`.

By contrast, toggling `Dasharo System Features` options on the same ROM moved PCRs as expected: `NetworkBoot=01` moved PCR 1 (`9bd70725` to `1170b70f`), `UsbMassStorage=00` moved PCR 1 (`0e7483fc`), `Ps2Controller=00` moved PCR 1 (`c1eff91c`), and `OptionRomPolicy=00` moved both PCR 1 (`595855c6`) and PCR 2 (`7bfa6e5f` to `9cee0c85`).

### 3b. `MeasureVariable()` hashes `VarData` without `VarName` or `Vendor` GUID (`DasharoVariablesLib.c:438-445`, `[bug:mid]` hardening)
`MeasureVariable()` builds `EventData` from `VarName`, a NUL byte, and `VarData`, then passes `VarData` and `VarSize` as the hash input to `TpmMeasureAndLogData()`. As a result, PCR 1 extends only `SHA256(0x00)` (`6e340b9cffb37a98...`) or `SHA256(0x01)` (`4bf5122f344554c5...`) for boolean options without hashing the variable name or vendor GUID.

The `d30-setup-base` TCG2 event log confirmed all 7 `EV_DASHARO_VAR` entries in PCR 1 matched `SHA256(VarData)` and did not match `SHA256(EventData)`. Because `DasharoInitVariables()` creates the fixed board options before `ReadyToBoot` and `MeasureVariables()` sorts names alphabetically, toggling a single standard option still changes PCR 1. Deleting an optional variable not recreated by `DasharoInitVariables()` and inserting another variable with the same byte value at the same alphabetical position would collide in PCR 1, and `EventData` is not bound by the PCR digest.

### 3c. 6-byte stack buffer overflow in `MeasureVariables()` `QuickSort()` (`DasharoVariablesLib.c:524, 602-608`, `[bug:mid]` non-security memory safety)
Line 524 declares `CHAR16 SortBuf;` (2 bytes) instead of `CHAR16 *SortBuf;` (8 bytes on X64). Lines 602-608 pass `&SortBuf` as the element-sized swap buffer to `QuickSort(Names, NameCount, sizeof(*Names), CompareVariableNames, &SortBuf)`, where `sizeof(*Names)` is 8.

Disassembly of `Tcg2Dxe.debug` (`MeasureVariables.lto_priv.0` at `0x1016e..0x1018e`):
```asm
1016e: 48 8d 45 9e             lea    -0x62(%rbp),%rax
10172: 4c 8d 0d b5 a0 ff ff    lea    -0x5f4b(%rip),%r9        # a22e <CompareVariableNames>
10179: 4c 89 f9                mov    %r15,%rcx
1017c: 50                      push   %rax
1017d: 48 8b 55 80             mov    -0x80(%rbp),%rdx
10181: 41 b8 08 00 00 00       mov    $0x8,%r8d
1018a: 48 83 ec 20             sub    $0x20,%rsp
1018e: e8 a6 a0 ff ff          call   a239 <QuickSort.constprop.0>
```
On every boot with `NameCount > 1` (7 variables on QEMU q35, more on NovaCustom laptops), `QuickSort` writes 8 bytes at `-0x62(%rbp)`, overflowing 6 bytes into `-0x60(%rbp)..-0x5b(%rbp)`. In this GCC build, `-0x60(%rbp)` holds `NameSize`, which is no longer read after the `GetNextVariableName` loop, and the stack canary sits at `-0x38(%rbp)`. No security exploit is claimed under the current compiler layout, but this is a deterministic out-of-bounds stack write on every boot.

## Duplicate check
Checked our submission tracker, advisories, proofs, open queue, and `Dasharo/dasharo-issues` (`MeasureVariables`: 0 issues; `UserAuthentication`: 0 issues). No existing issue covers these three defects. Patch specification is in `finding-03/PATCH-SPEC.md`.
