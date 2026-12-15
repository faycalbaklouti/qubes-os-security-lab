# PATCH-SPEC: Dasharo/edk2: Three defects in `DasharoVariablesLib.c` (unmeasured UEFI Setup Password, name-less PCR 1 hashing, and 6-byte `QuickSort` stack overflow)

- **Target repository**: `Dasharo/edk2` (`dasharo` branch, reproduced at `994cdd4513398011a50d8585055b604c1f6039ef`, built into both `Dasharo/coreboot` `a57f984e` v0.2.1-rc1 and `qemu_q35_v0.3.0-rc2` `21e0bf2d`, and shipped across all Dasharo UEFI boards including all 8 Qubes-certified NovaCustom laptops)
- **File**: `DasharoModulePkg/Library/DasharoVariablesLib/DasharoVariablesLib.c`
- **Writer requirement**: Claude Fable 5.2 (`anthropic/claude-fable-5-2`) must author the final submitted patches; keep the three logically distinct bugs as separate commits/PRs per `qubes-code-quality` C1.6 (one problem per PR).

## Issue 3a (`[sec:low]`): `DasharoMeasureVariables()` omits UEFI Setup Admin Password (`gUserAuthenticationGuid`)
- **Owner**: `DasharoMeasureVariables()` at `DasharoVariablesLib.c:629-640`.
- **Root cause**: `DasharoMeasureVariables()` measures only `gDasharoSystemFeaturesGuid` and `gApuConfigurationFormsetGuid`. The UEFI Setup Admin Password managed by `UserAuthenticationDxeSmm` (`Password`, `Password0001`, `PasswordLast` under `gUserAuthenticationGuid`) is stored in `SMMSTORE` flash but is never measured into any TPM PCR.
- **Proven live (`d30-D6-setup-pw-set` + `d30-D6-verify-pw-prompt`)**:
  - Setting the Admin Password via `User Password Management` appends 738 bytes (`Password`, `Password0001`, `PasswordLast`) to `SMMSTORE` and causes `F2` to enforce `Please input admin password`.
  - Cold-booting into Linux produces **0 PCR changes across all 24 PCRs (`PCR0..PCR23`)** compared to unprotected stock (`d30-setup-base`).
  - Conversely, an evil maid with flash write access can wipe or replace the UEFI Setup Admin Password in `SMMSTORE` without altering any TPM PCR.
- **Required change**: Measure the presence/state (or a non-secret status/hash, taking care NOT to log raw password hashes in the public TCG2 event log: e.g., measure a boolean or hash the variable data into PCR 1 while putting only the variable name or status string in `EventData`, NEVER copying `Password` salt/PBKDF2 material into the readable TCG2 event log!).
  - **CRITICAL PRIVACY NOTE FOR WRITER**: Do NOT blindly pass `&gUserAuthenticationGuid` to `MeasureVariables()` as currently written, because `MeasureVariable()` copies `VarData` verbatim into the TCG2 event log (`EventData`), which is world-readable in `/sys/kernel/security/tpm0/binary_bios_measurements` and would leak the PBKDF2 password hash/salt to unprivileged OS software! Instead, hash the password variable data (or presence flag + digest) into PCR 1 while logging only a fixed non-secret event description (e.g., `"AdminPasswordState"`).

## Issue 3b (`[bug:mid]`: tracker hardening note, non-security unless paired with uninitialized optional variable): `MeasureVariable()` hashes only `VarData`, omitting `VarName` and `Vendor` GUID
- **Owner**: `MeasureVariable()` at `DasharoVariablesLib.c:411-451`.
- **Root cause**: Lines 438-445 call:
  ```c
  Status = TpmMeasureAndLogData (
      DASHARO_VAR_PCR,
      EV_DASHARO_VAR,
      EventData,           /* "VarName\0" + VarData */
      PrefixSize + VarSize,
      VarData,             /* HashData: ONLY VarData! */
      VarSize
      );
  ```
  Although `EventData` includes `VarName`, `HashData` passed to TPM hashing is ONLY `VarData` (typically a single `0x00` or `0x01` byte). Proven live in `d30-setup-base`: all 7 `EV_DASHARO_VAR` events in PCR 1 have `digest == SHA256(VarData)` (`6e340b9c...` for `0x00`, `4bf5122f...` for `0x01`), NOT `SHA256(EventData)`.
- **Required change**: Hash `EventData` (size `PrefixSize + VarSize`, or a structured `EFI_VARIABLE_DATA` including `Vendor` GUID + `VarName` + `VarData`, matching TCG PC Client PFP `EV_EFI_VARIABLE_*`) instead of bare `VarData`. Note that changing the hash input will intentionally change PCR 1 across a firmware update (document in release notes).

## Issue 3c (`[bug:mid]`: tracker note, memory safety): 6-byte stack buffer overflow in `MeasureVariables()` `QuickSort()` call
- **Owner**: `MeasureVariables()` at `DasharoVariablesLib.c:524` and `602-608`.
- **Root cause**: Line 524 declares `CHAR16 SortBuf;` (2 bytes on x86_64) instead of `CHAR16 *SortBuf;` (8 bytes). Lines 602-608 call:
  ```c
  QuickSort (Names, NameCount, sizeof (*Names), CompareVariableNames, &SortBuf);
  ```
  `Names` is `CHAR16 **`, so `sizeof (*Names)` is 8 bytes on X64. `QuickSort()` uses the 5th argument (`Buffer`) as an element-sized swap buffer (`CopyMem (Buffer, ..., ElementSize)` = 8 bytes), overflowing `&SortBuf` by 6 bytes on every boot with `NameCount > 1`.
- **Binary proof (`Tcg2Dxe.debug` disassembly in `MeasureVariables.lto_priv.0`)**:
  ```asm
  1016e: lea -0x62(%rbp),%rax     ; &SortBuf (2 bytes: -0x62..-0x61)
  1017c: push %rax
  10181: mov $0x8,%r8d            ; ElementSize = 8
  1018e: call QuickSort.constprop.0
  ```
  Writes `-0x62(%rbp)..-0x5b(%rbp)`, overwriting 6 bytes of local `NameSize` at `-0x60(%rbp)` (which happens to be dead after the `GetNextVariableName` loop under this GCC layout, avoiding a crash or stack-canary trip at `-0x38(%rbp)`).
- **Required change**: 1-character fix at line 524: change `CHAR16 SortBuf;` to `CHAR16 *SortBuf;` (matching `sizeof (*Names)`). Note also line 614 prints `Name` (the last loop buffer, now stale/empty after `EFI_NOT_FOUND`) instead of `Names[Index]` in the `DEBUG` error print: minor bonus cleanup only if desired.
