# EXP-U64-ver tracker notes (non-security items, no submission)

Non-security submissions are stopped (user decision, 14 Dec), so these stay in the tracker. Verified by Claude Opus 5.5 on 15 Dec 2026.

## F01 coreboot: with CBFS verification on, the bootblock and romstage never reach PCR 2 [bug:mid]

coreboot main `b141b70b`, `src/security/tpm/tspi/crtm.c` `tspi_init_crtm()`. With `VBOOT`, `CBFS_VERIFICATION`, `TPM_MEASURED_BOOT` and `BOOTBLOCK_IN_CBFS` (and no Top Swap regions), `cbfs_ro_type_map("bootblock")` fails because cbfstool never gives the bootblock a file hash (`verification_exclude()`). The boot log says `CBFS ERROR: 'bootblock' does not have a file hash!`, `Initializing CRTM failed!` and `failed to measure 'fallback/romstage' into TPM log`, and the boot goes on. Live: changing one byte in the bootblock leaves all 24 PCRs unchanged (`logs/compare.txt`, B vs B-bbmod). With the bootblock read through `cbfs_unverified_area_type_alloc("COREBOOT", "bootblock", ...)` (the same call the Top Swap branch has used since CL 89691), the same change moves PCR 2 (C vs C-bbmod).

Why not security: coreboot's own Kconfig help says CBFS verification "only makes sense if you use some out-of-band mechanism to guarantee the integrity of the bootblock itself, such as Intel Boot Guard or flash write-protection". Under that design an attacker can't change the bootblock (Boot Guard also measures it into PCR 0), and any romstage change fails verification against the hash anchor inside the bootblock. Where the bootblock is writable, it is the self-measuring CRTM and can report any value with or without this bug. So the missing events cost the event log and remote attestation completeness, and no attacker gains anything. Dasharo is not affected (downstream skip in `src/lib/cbfs.c:549-554`, finder's live run). No Gerrit change fixes it (`logs/D1-duplicate-check.txt`; 96206 and 96528 touch other paths).

Upstream fix shape if someone sends it: in the non-Top-Swap branch, use `cbfs_unverified_area_type_alloc()` as the Top Swap branch does (`scripts/crtm-fix.diff`, a prototype, not a submission).

## F02 Qubes placement (the SeaBIOS bug itself is queued as a mail)

Qubes OS Anti Evil Maid in its default setup is not affected: it is built on the Intel TXT measured launch and seals to PCRs 13, 17, 18 and 19 (`/etc/anti-evil-maid.conf`, AEM README), and the README says that without the measured launch "AEM will not function". Only a user who adds the firmware PCRs 0-7 to the seal list relies on SeaBIOS's measurements; the finder's AEM run (A5, SRTM sealing) shows the secret still unseals there. That run was not repeated here.

## F03a Dasharo edk2: Setup password variables are not measured [refuted as security]

`DasharoMeasureVariables()` measures only the Dasharo feature and APU config variables, not the UserAuthentication `Password*` variables. Not a security issue: the password gates interactive access to Setup, every setting it guards is measured when it changes (PCR 1 and 7, finder D2-D5 and D7), and upstream edk2 doesn't measure these variables either. Clearing the password needs a flash write, which is outside what the password protects.

## F03b Dasharo edk2: variable measurements hash only the value bytes [bug:low]

`MeasureVariable()` in `DasharoVariablesLib.c` (dasharo branch, `32ed9700`, lines 477-484) passes `VarData` and `VarSize` as the data to hash, so the PCR 1 digest covers the raw value only, while the logged event carries the UEFI_VARIABLE_DATA with name and GUID. A verifier can't bind a digest to a variable name, and replay tools that hash the event data won't match. Hardening, no boundary crossed.

## F03c Dasharo edk2: QuickSort swap buffer too small [bug:low]

`MeasureVariables()` declares `CHAR16 SortBuf;` (2 bytes, line 563) and passes `&SortBuf` to `QuickSort()` with an element size of `sizeof(*Names)` = 8 (lines 641-647). edk2's QuickSort copies a whole element into that buffer, so every boot with more than one name writes 6 bytes past it on the stack. Harness with ASan and UBSan (`logs/f03c-sanitizer.txt`, `scripts/sortbuf.c`): the current code reports `stack-buffer-overflow ... 'SortBuf' <== Memory access at offset 50 overflows this variable`; with `CHAR16 *SortBuf;` it sorts 7 names and exits 0. The finder's disassembly shows the overwrite lands on a dead local in Tcg2Dxe; no input an attacker controls reaches it, so no exploit is claimed. Fix: `CHAR16 *SortBuf;`.
