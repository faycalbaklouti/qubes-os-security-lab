# TrenchBoot Secure Launch DRTM (Xen) v4 — Security & Qubes OS AEM Review

Reviewed series: `[PATCH v4 00/23] x86: Trenchboot Secure Launch DRTM (Xen)` (`base-commit: 7c77acd452fb6a3079661e75ebb5cf23ed985cc7`), all 24 patch files (`00.patch`–`23.patch`) and all 9 existing `xen-devel` replies (`reply-01.txt`–`reply-09.txt`), cross-checked read-only against local Xen `r44` (`r44/xen/`).

**Scope & Verification Note:** Not tested: no live TXT/SKINIT hardware or build run of the applied series. All findings below are derived from line-by-line static code review of the v4 patch series and Xen `r44` context.

---

## Ranked Summary Table

| ID | Severity | Type | Patches | Short Summary |
|---|---|---|---|---|
| F01 | high | Code defect | 18, 21 | Unvalidated `policy_entry[i].pcr` and unmeasured `SLR_ENTRY_DRTM_POLICY` allow redirecting module measurements away from PCR 17 (full legacy AEM bypass) |
| F02 | high | Code defect | 07, 21 | `fixmlehdr.c` shifts `entry_point` by `XEN_IMG_OFFSET` (2 MiB) without shifting `mle_end`, leaving the last 2 MiB of `xen.efi` (`.reloc` and `.bss` tail) unmeasured |
| F03 | high | Code defect | 21 | EFI `slaunch_process_drtm_policy()` hashes `bi->cmdline` after `setup.c` truncated `bi->kextra` (`" -- "`), omitting dom0 kernel arguments from PCR 18 |
| F04 | high | Code defect | 04, 14 | 64-bit `tpm2_hash_extend()` extends non-SHA1/SHA256 banks (SHA-384/SHA-512) with constant `OneDigest` and lets untrusted `evt_log` SpecID choose banks (allowing omission / 0-digest no-op) |
| F05 | high | Code defect | 13, 14, 18 | `slaunch_hash_extend()` ignores `tpm_hash_extend()` failures (fails open), still sets `SLR_POLICY_FLAG_MEASURED`, and commits event-log entries before extend succeeds |
| F06 | high | Code defect | 10, 18, 20, 21, 22 | Missing DMA-protection checks for modules, SLRT, event log, relocated modules, and all AMD SKINIT regions; VT-d DMAR parsed from untrusted ACPI instead of SINIT's TXT heap copy |
| F07 | high | Code defect | 06, 08, 09, 14, 18, 20, 22 | Missing bounds/overflow checks in SLRT, TXT heap, TPR, and event-log parsers (stack overflow on `digestCount > 8`, OOB read/write, 32-bit wraparound) plus `__va(0) != NULL` IVT dereference when log absent in 64-bit mode |
| F08 | high | Code defect | 07, 09, 20 | Legacy BIOS `.Lslaunch_proto` never sets `skip_realmode = 1`: resets TXT unless `no-real-mode` is passed, and executes untrusted BIOS real-mode interrupts after AMD SKINIT DRTM |
| F09 | high | Code defect | 11, 20 | TXT Private Space, TXT Heap, and SINIT marked `E820_RESERVED` (not `E820_UNUSABLE`), and TXT Private Space / TPM Locality 2 never closed — leaving both accessible to dom0 |
| F10 | high | Code defect | 18, 21 | EFI `start_xen_from_efi()` silently skips TXT/DMA checks if `SLR_ENTRY_INTEL_INFO` is missing and never binds `efi.slr` to `os_mle->slrt`; `cmdline_parse()` (`efi=rs`) and `early_microcode_init()` run before measurement |
| F11 | mid | Code defect | 05 | CRB TPM driver ignores `CRB_LOC_STATE.activeLocality`, blindly overwrites potentially RO command/response address registers, lacks MMIO write barrier before `CRB_CTRL_START`, and skips `paramSize` lower bound |
| F12 | mid | Code defect | 03, 04 | TPM driver bugs: `tpm20_pcr_extend()` ignores `o_size`; early TPM2 `start_r` size check too short and `finish_r` aborts on unknown bank; locality leaked on error; unbounded waits & floating-`0xFF` handling |
| F13 | mid | Code defect | 11, 13, 21 | `slaunch_map_l2()` permanently maps TPM/TXT/IOAPIC/HPET MMIO (`0xfec00000..0xfee00000`) as WB (`PAGE_HYPERVISOR`), contradicting its comment, with overflow and off-by-one `>= 4 GiB` `BUG_ON`s |
| F14 | mid | Code defect | 07, 17, 22 | TXT AP bringup: `join[0]` extracts GDT base instead of GDT limit; `mle_header` advertises unimplemented `GETSEC[WAKEUP]`; missing `rlp_wakeup_addr`/version checks, barriers, `maxcpus=` handling, and AP `MSR_IA32_MISC_ENABLE` restore |
| F15 | mid | Code defect | 19 | Only ACPI S3 is blocked; S4 (hibernate) and `kexec` remain allowed under `slaunch_active`, and reboot/S5 perform no `GETSEC[SEXIT]` teardown |
| F16 | mid | Code defect | 12 | `txt_restore_mtrrs()` lacks `vcnt <= 32` bounds check, writes untrusted MSRs with unsafe `wrmsr()` (possible `#GP` or re-enabling `XD_DISABLE`), and never restores `MSR_IA32_MISC_ENABLE` on APs |
| F17 | mid | Code defect | 11 | `txt_reserve_mem_regions()` / `slaunch_reserve_mem_regions()` have 32-bit wraparound and `BUG_ON` boot crashes when firmware marks TXT or event-log ranges as `E820_ACPI`/`E820_NVS`/`E820_UNUSABLE`/`E820_RESERVED` |
| F18 | mid | Code defect | 10, 22 | `txt_verify_dma_protection()` trusts `OS2SINIT` TPR requests without cross-checking `SINIT2MLE`/`DTPR`, and dereferences `info->boot_params_base` before checking `< 4 GiB` or DMA-protected |
| F19 | low | Code defect | 07, 12, 20 | Build/Kconfig issues: `CONFIG_SLAUNCH` still `depends on INTEL` after AMD patch; `mle_header` unconditionally references `__base_relocs_end` (breaks `XEN_BUILD_EFI=n`); non-`const` `static bool slaunch_active = false;` in header |
| F20 | low | Code defect | 12, 16, 18 | Bare `hlt` without loop in `x86_64.S` AP error paths; unconditional LAPIC MMIO read on BSP in `trampoline.S`; inverted verbose-MTRR print condition; swapped/wrong panic format args in `slaunch.c` |
| F21 | note | Design limit | 06, 21 | AEM/EFI operational gaps: `xen.efi` mutates volatile `.data`/`.bss` before DRTM (fragile PCR 17 sealing), UEFI Multiboot2 lacks Slaunch hook, and `TXTCR_CMD_SECRETS` RAM-scrub protection is not implemented |
| F22 | note | Design limit | 10, 20, 22 | External dependencies for Qubes AEM: GRUB event-log placement inside PMR/TPR, PantherLake TPR teardown (noted in Patch 22), AMD SKL DEV/IOMMU setup, and dom0 AEM userspace PCR 17/18/19 sealing/capping |

---

## Detailed Findings

### F01 [high] — Unvalidated `policy_entry[i].pcr` and Unmeasured `SLR_ENTRY_DRTM_POLICY` Allow Module Measurement Redirection (Legacy AEM Bypass)

- **Category:** Demonstrated code defect
- **Locations:**
  - `18.patch`: `xen/arch/x86/slaunch.c:120-152` (`slaunch_measure_slrt`)
  - `18.patch`: `xen/arch/x86/slaunch.c:193-264` (`check_drtm_policy`)
  - `18.patch`: `xen/arch/x86/slaunch.c:295-331` (`slaunch_process_drtm_policy`)
  - `21.patch`: `xen/arch/x86/slaunch.c:354-400` (same policy loop retained on EFI)
- **Code:**
  ```c
  /* 18.patch xen/arch/x86/slaunch.c:228-238 */
  for ( j = 2; j < policy->nr_entries; j++ )
  {
      if ( policy_entry[j].entity_type != SLR_ET_MULTIBOOT2_MODULE )
          continue;

      if ( policy_entry[j].entity == mod->start &&
           policy_entry[j].size == mod->size )
          break;
  }

  /* 18.patch xen/arch/x86/slaunch.c:324-328 */
  slaunch_hash_extend(DRTM_LOC, policy_entry[i].pcr, __va(start), size,
                      DLE_EVTYPE_SLAUNCH,
                      (uint8_t *)policy_entry[i].evt_info,
                      strnlen(policy_entry[i].evt_info,
                              TPM_EVENT_INFO_LENGTH));
  ```
- **Trigger & Security Impact:**
  1. `slaunch_measure_slrt()` only hashes `slr_entry_intel_info` (or `slr_entry_amd_info` in Patch 20) into PCR 18. It never measures `SLR_ENTRY_DRTM_POLICY` (nor any other SLRT entry).
  2. `check_drtm_policy()` verifies `pcr == DRTM_DATA_PCR` (18) only for entry 0 (MBI) and entry 1 (SLRT). For all entries `j >= 2` — including every `SLR_ET_MULTIBOOT2_MODULE` entry covering the dom0 kernel, initrd, XSM policy, and microcode — `policy_entry[j].pcr` is never checked.
  3. `slaunch_process_drtm_policy()` also permits arbitrary extra policy entries of types `SLR_ET_UNSPECIFIED`, `SLR_ET_BOOT_PARAMS`, `SLR_ET_SETUP_DATA`, `SLR_ET_CMDLINE`, `SLR_ET_UEFI_MEMMAP`, `SLR_ET_RAMDISK`, `SLR_ET_TXT_OS2MLE`, or any unrecognized type (the `switch` has no `default:` case), extending each into whatever `policy_entry[i].pcr` the untrusted bootloader specified.
  4. Under the evil-maid threat model (compromised GRUB / boot partition), the bootloader can place a tampered dom0 kernel and initrd at the same `(mod_start, mod_end)` addresses and sizes in MBI (keeping the PCR 18 MBI hash identical), set the `SLR_ET_MULTIBOOT2_MODULE` entries' `pcr` to an unused Locality-2-writable PCR such as PCR 23 (or an invalid PCR whose error is ignored per F05), and add `SLR_ET_UNSPECIFIED` entries with `pcr = 17` pointing to unmodified copies of the clean kernel and initrd elsewhere in RAM. Both `check_drtm_policy()` and `slaunch_process_drtm_policy()` succeed, PCR 17 and PCR 18 match a clean boot bit-for-bit, and Xen boots the malicious dom0 kernel/initrd.
  5. Additionally, in `check_drtm_policy()`, two `bi->mods[]` entries with identical `(start, size)` can match the same policy slot `j`.
- **Minimal Fix Direction:**
  Require `policy_entry[j].pcr == DRTM_CODE_PCR` (17) for all `SLR_ET_MULTIBOOT2_MODULE` entries, restrict allowed PCRs across the entire policy (rejecting arbitrary non-DRTM PCRs and rejecting unknown `entity_type` in a `default:` panic), disallow unverified arbitrary data entries from targeting PCR 17 alongside modules (or measure the canonical `SLR_ENTRY_DRTM_POLICY` header + normalized entries into PCR 18), and mark matched module indices so a single policy entry cannot satisfy two modules.

---

### F02 [high] — `fixmlehdr.c` Shifts `entry_point` by `XEN_IMG_OFFSET` (2 MiB) Without Updating `mle_end`, Leaving the Final 2 MiB of `xen.efi` (`.reloc` and `.bss` Tail) Unmeasured

- **Category:** Demonstrated code defect (distinct from Andrew Cooper's build/linking comment in `reply-09.txt`)
- **Locations:**
  - `07.patch`: `xen/arch/x86/boot/head.S:139-142` (`mle_header`)
  - `21.patch`: `xen/arch/x86/Makefile:240-241`
  - `21.patch`: `xen/arch/x86/efi/fixmlehdr.c:113`
  - Cross-check: `xen/arch/x86/arch.mk:4` (`XEN_IMG_OFFSET := 0x200000`), `xen/arch/x86/xen.lds.S:19-20,59,75,313-330`
- **Code:**
  ```asm
  /* 07.patch xen/arch/x86/boot/head.S:139-142 */
          .long   (slaunch_stub_entry - start)  /* Linear entry point of MLE (SINIT virt. address) */
          .long   0x00000000  /* First valid page of MLE */
          .long   0x00000000  /* Offset within binary of first byte of MLE */
          .long   (__base_relocs_end - start)  /* Offset within binary of last byte + 1 of MLE */
  ```
  ```c
  /* 21.patch xen/arch/x86/efi/fixmlehdr.c:113 */
      header.entry_point += correction;
  ```
- **Trigger & Security Impact:**
  In `xen.efi`, `__XEN_VIRT_START` is `__image_base__` (offset `0` of the PE image), while `_start` / `start` begins at `__image_base__ + XEN_IMG_OFFSET` (`+0x200000`, i.e., 2 MiB into the loaded PE image). `fixmlehdr` adds `XEN_IMG_OFFSET` to `header.entry_point` so that MLE offset `0` corresponds to `ImageBase`, but leaves `header.mle_start = 0` and `header.mle_end = __base_relocs_end - start`. That makes `mle_end` 2 MiB (`0x200000`) short of `__base_relocs_end - __image_base__`.
  Per `xen.lds.S:313-330`, the final sections of `xen.efi` are `.bss` (including the 1 MiB `ebmalloc_mem` holding `mbi.cmdline` and `efi_memmap`) followed by `.reloc` (`__base_relocs_start..__base_relocs_end`). Consequently, when the bootloader sizes the MLE from `mle_header.mle_end`, SINIT ACM never measures `.reloc` or the final tail of `.bss` into PCR 17. Immediately after `SENTER` returns to `start_xen_from_efi()` (`21.patch:xen/arch/x86/efi/efi-boot.h:272`), Xen runs `efi_arch_relocate_image(__XEN_VIRT_START - xen_phys_start)`, walking the unmeasured `.reloc` table and adding `delta` to arbitrary 32-bit/64-bit addresses inside Xen's measured `.text`/`.data`! An evil maid who tampers with `.reloc` entries in `xen.efi` (or tampers with `ebmalloc_mem` in the unmeasured `.bss` tail) can modify Xen's post-SENTER execution without changing PCR 17.
- **Minimal Fix Direction:**
  Compute `entry_point`, `mle_start`, and `mle_end` relative to `__image_base__` at link time (as Andrew Cooper suggested in `reply-09.txt` for eliminating `fixmlehdr`), or if keeping `fixmlehdr`, adjust both `header.entry_point` and `header.mle_end` by `XEN_IMG_OFFSET` (and set `mle_start` appropriately so the full `[0, __base_relocs_end - __image_base__)` or `[XEN_IMG_OFFSET, __base_relocs_end - __image_base__)` image including `.reloc` is covered).

---

### F03 [high] — EFI Boot Truncates `bi->kextra` (Dom0 Options After `" -- "`) Before `slaunch_process_drtm_policy()` Measures `bi->cmdline`

- **Category:** Demonstrated code defect
- **Locations:**
  - `21.patch`: `xen/arch/x86/slaunch.c:413-415`
  - `18.patch`: `xen/arch/x86/setup.c:1509-1510`
  - Cross-check: `xen/arch/x86/setup.c:1205-1216,1098-1100`
- **Code:**
  ```c
  /* xen/arch/x86/setup.c:1205-1216 (runs BEFORE slaunch_process_drtm_policy) */
  if ( (kextra = strstr(bi->cmdline, " -- ")) != NULL )
  {
      *kextra = '\0';
      kextra += 3;
      while ( kextra[1] == ' ' ) kextra++;
      bi->kextra = kextra;
  }

  /* 21.patch xen/arch/x86/slaunch.c:413-415 (runs at setup.c:1510) */
  slaunch_hash_extend(DRTM_LOC, DRTM_DATA_PCR,
                      (const uint8_t *)bi->cmdline, strlen(bi->cmdline),
                      DLE_EVTYPE_SLAUNCH, LOG_DATA("Xen's command line"));
  ```
- **Trigger & Security Impact:**
  During `__start_xen()`, Xen splits `bi->cmdline` in-place at `" -- "` by writing a NUL byte (`*kextra = '\0'`) and moving the trailing dom0 kernel options into `bi->kextra`. Later, `slaunch_process_drtm_policy()` hashes only `strlen(bi->cmdline)` bytes into PCR 18, completely omitting `bi->kextra`, which `create_dom0()` (`setup.c:1098-1100`) subsequently appends to dom0's kernel command line.
  Combined with F02 (where `ebmalloc_mem` in `.bss` tail can fall past `mle_end` on Intel TXT `xen.efi`) or on AMD SKINIT (where `.bss` is not measured by SKINIT hardware), an evil maid can append arbitrary dom0 kernel arguments (such as ` -- rd.break` or ` -- init=...`) to `options=` in `xen.cfg` or UEFI `LoadOptions` with zero change to PCR 18 (and zero change to PCR 17 when `ebmalloc_mem` is outside the measured MLE). Even if F02 is fixed, PCR 18 and the TPM event log still silently omit dom0's `kextra` parameters.
- **Minimal Fix Direction:**
  Measure the full unmodified command line before `setup.c:1205` splits it, or measure `bi->kextra` explicitly into `DRTM_DATA_PCR` (18) whenever `bi->kextra != NULL` (with a domain-separated event or before splitting `" -- "`).

---

### F04 [high] — 64-Bit `tpm2_hash_extend()` Extends Non-SHA1/SHA256 PCR Banks (SHA-384 / SHA-512) with Constant `OneDigest`, and Trusts Untrusted `evt_log` SpecID to Select Banks

- **Category:** Demonstrated code defect
- **Locations:**
  - `04.patch`: `xen/arch/x86/tpm.c:655-705` (`tpm2_hash_extend` 64-bit)
  - `14.patch`: `xen/arch/x86/slaunch-tpm.c:127-197` (`create_log_event20`)
- **Code:**
  ```c
  /* 14.patch xen/arch/x86/slaunch-tpm.c:185-187 */
  /* This is called "OneDigest" in TXT Software Development Guide. */
  memset(log_hashes.hashes[i].data, 0, size);
  log_hashes.hashes[i].data[0] = 1;

  /* 04.patch xen/arch/x86/tpm.c:677-689 */
  if ( hash->alg == TPM_ALG_SHA1 )
      sha1(hash->data, buf, size);
  else if ( hash->alg == TPM_ALG_SHA256 )
      sha2_256(hash->data, buf, size);
  else
  {
      /*
       * Assuming the caller has initialized the digest with some
       * pattern.
       */
  }
  ...
  rc = tpm20_pcr_extend(loc, HR_PCR + pcr, &supported_hashes);
  ```
- **Trigger & Security Impact:**
  Two distinct DRTM/AEM failures arise here:
  1. **Constant `OneDigest` extension on SHA-384 / SHA-512 banks (even with an honest bootloader):** On any TPM 2.0 platform with an active SHA-384 or SHA-512 PCR bank, `create_log_event20()` pre-fills those entries with the constant `01 00 ... 00`, and 64-bit `tpm2_hash_extend()` extends the TPM's SHA-384/SHA-512 PCR 17 and PCR 18 with that constant instead of hashing `buf`. Any Qubes AEM setup or remote attestation policy that seals against SHA-384 or SHA-512 PCR 17/18 gets zero integrity protection for SLRT, dom0 kernel, initrd, XSM policy, and EFI cmdline: arbitrary replacements produce identical SHA-384/SHA-512 PCRs.
  2. **Untrusted event-log SpecID controls which PCR banks get extended:** `tpm2_hash_extend()` never queries the TPM's active PCR banks (`TPM2_GetCapability(TPM_CAP_PCRS)`). Instead it extends only the algorithms listed in the untrusted, unmeasured, un-DMA-protected `tpm2_spec_id_event` in RAM. An evil-maid bootloader (or DMA writer) can omit `TPM_ALG_SHA256` from `SpecID` (leaving SHA-256 PCR 17/18 completely unextended for all 64-bit measurements) or list only an unsupported algorithm ID so `supported_hashes.count == 0`, causing `TPM2_PCR_Extend` to execute with `digests.count = 0` — which per TPM 2.0 Part 3 §22.2 is a valid no-op returning `TPM_RC_SUCCESS` (`0`)!
- **Minimal Fix Direction:**
  Query active PCR banks directly from the TPM (`TPM2_GetCapability(TPM_CAP_PCRS)`), reject `supported_hashes.count == 0` as a fatal error, and either implement SHA-384/SHA-512 hashing in Xen (or delegate unsupported algorithms to the TPM via `HashSequenceStart`/`SequenceUpdate`/`EventSequenceComplete`) — or if an active bank cannot be hashed, cap/poison it or refuse to boot rather than extending a predictable constant `OneDigest` for unhashed executable code.

---

### F05 [high] — `slaunch_hash_extend()` Ignores `tpm_hash_extend()` Return Codes (Fails Open) and Mutates Event Log Before Extend Succeeds

- **Category:** Demonstrated code defect
- **Locations:**
  - `13.patch`: `xen/arch/x86/slaunch-tpm.c:140-147` (`slaunch_hash_extend`)
  - `14.patch`: `xen/arch/x86/slaunch-tpm.c:94,165,277-284`
  - `18.patch`: `xen/arch/x86/slaunch.c:324-331`
- **Code:**
  ```c
  /* 13.patch / 14.patch xen/arch/x86/slaunch-tpm.c */
  rc = tpm_hash_extend(loc, pcr, buf, size, &log_hashes);
  if (rc != 0)
  {
  #ifndef __EARLY_SLAUNCH__
      printk(XENLOG_ERR "Extending PCR-%u failed with an error: 0x%08x\n",
             pcr, rc);
  #endif
  }
  ```
- **Trigger & Security Impact:**
  `slaunch_hash_extend()` returns `void` and ignores any non-zero `rc` from `tpm_hash_extend()`. In early 32-bit mode (`slaunch_measure_mbi()`), failures are completely silent; in 64-bit mode (`slaunch_measure_slrt()`, `slaunch_process_drtm_policy()`), Xen logs an error, continues booting with `slaunch_active = true`, and marks `policy_entry[i].flags |= SLR_POLICY_FLAG_MEASURED` even though the PCR was never extended. This violates the DRTM fail-closed requirement: any condition that induces a TPM extend error on a tampered extra module, policy entry, or MBI measurement (such as hitting `MAX_TPM_HASH_COUNT`, TPM message size limit, bad PCR index, or CRB/TIS error) lets the system boot without extending that measurement. In addition, `create_log_event12()` and `create_log_event20()` advance `NextEventOffset`/`next_record_offset` before `tpm_hash_extend()` runs, leaving bogus entries with `OneDigest` or uninitialized digests in the event log when the extend fails.
- **Minimal Fix Direction:**
  Make `slaunch_hash_extend()` fail closed: call `txt_reset()` (or `ud2`/halt on AMD) in early 32-bit mode and `panic()` in 64-bit mode whenever `tpm_hash_extend()` returns non-zero. Only advance the event log offset (or roll it back) once the TPM extend succeeds.

---

### F06 [high] — Missing DMA Protection Verification for Modules, SLRT, Event Log, Relocated Modules, and AMD SKINIT; VT-d DMAR Parsed from Untrusted ACPI Instead of TXT Heap

- **Category:** Demonstrated code defect
- **Locations:**
  - `10.patch`: `xen/arch/x86/include/asm/intel-txt.h:296-384` (`txt_verify_pmr_ranges`)
  - `18.patch`: `xen/arch/x86/slaunch.c:300-332` (`slaunch_process_drtm_policy`)
  - `20.patch`: `xen/arch/x86/boot/slaunch-early.c:43-79` (AMD early init returns without DMA check)
  - `21.patch`: `xen/arch/x86/efi/efi-boot.h:251-270` (`start_xen_from_efi`)
  - `22.patch`: `xen/arch/x86/include/asm/intel-txt.h:417-560` (`txt_verify_dma_protection`)
  - Cross-check: `xen/drivers/passthrough/vtd/dmar.c:1077-1080`, `xen/arch/x86/tboot.c:422-472`, `xen/arch/x86/setup.c:1616,2110`
- **Trigger & Security Impact:**
  Between `SENTER`/`SKINIT` and `iommu_setup()` (`setup.c:2110`), Xen relies exclusively on PMR/TPR (Intel) or DEV/IOMMU (AMD) to prevent pre-existing or rogue PCIe/Thunderbolt/network/storage DMA engines from tampering with measured memory (TOCTOU):
  1. **Multiboot modules (dom0 kernel, initrd, XSM, microcode):** Patch 10's commit message notes that *"Modules can be tested later"*, but `is_in_dma_prot()` is never called for modules anywhere in Patches 10–22. A DMA device can overwrite modules in RAM after `slaunch_process_drtm_policy()` (`setup.c:1505`) measures them and before `iommu_setup()` (`setup.c:2110`) enables VT-d.
  2. **Relocated modules (`setup.c:1616`):** Before `iommu_setup()`, `__start_xen()` relocates modules (`move_memory`) to the highest available RAM below 4 GiB, without checking whether the destination lies inside PMR/TPR (for instance, it can land in the 2 MiB-unaligned tail above low PMR).
  3. **SLRT and TPM event log:** Neither `os_mle->slrt`/`efi.slr` nor the TPM event log is verified to be inside PMR/TPR (the event log check is explicitly commented out with `FIXME` in Patches 10 and 22). Yet Xen reads policy entries, MTRRs, and TPM bank specs (`evt_log->digestSizes[]`) from these buffers throughout early boot.
  4. **Untrusted ACPI DMAR table instead of SINIT's TXT heap copy:** Unlike `tboot` (`xen/drivers/passthrough/vtd/dmar.c:1080` -> `tboot_parse_dmar_table()`), Slaunch never hooks `parse_dmar_table()`. Xen therefore parses the unmeasured, un-DMA-protected firmware ACPI DMAR table in regular RAM and then calls `disable_pmr(iommu)` (`vtd/iommu.c:880`). An evil-maid firmware/bootloader or DMA attacker can tamper with ACPI DMAR (e.g., omit a DRHD unit or add an RMRR covering Xen/dom0 memory) without affecting PCR 17/18.
  5. **AMD SKINIT:** `slaunch_early_init()` (`20.patch:slaunch-early.c:43-79`) returns immediately after fetching `slrt_pa` and `mbi_pa` with zero DMA protection checks. AMD `SKINIT` hardware only DMA-protects the 64 KiB SLB; Xen itself, MBI, modules, and the event log are completely exposed to DMA unless SKL enabled AMD DEV/IOMMU and Xen verifies the hardware protection covers all of them.
- **Minimal Fix Direction:**
  Verify `is_in_dma_prot()` on SLRT, the TPM event log (once GRUB places it within PMR/TPR or Xen validates/copies it), every DRTM policy entry / boot module before measurement, and module relocation targets before `move_memory()` (or restrict boot relocation to DMA-protected ranges until `iommu_setup()`). Hook `parse_dmar_table()` on Intel TXT Slaunch to read the SINIT-verified DMAR copy from `SinitMleData` in the TXT heap just like `tboot_parse_dmar_table()`. On AMD SKINIT, verify hardware DEV/AMD-Vi DMA protection covering Xen, MBI, SLRT, and modules before measurement.

---

### F07 [high] — Missing Bounds & Overflow Checks Across SLRT, TXT Heap, TPR, and Event-Log Parsers + `__va(0) != NULL` IVT Dereference in 64-Bit Mode

- **Category:** Demonstrated code defect
- **Locations:**
  - `06.patch`: `xen/arch/x86/include/asm/intel-txt.h:233-246` (`txt_size`, `txt_start`)
  - `08.patch`: `xen/include/xen/slr-table.h:234-269` (`slr_next_entry`, `slr_next_entry_by_tag`)
  - `09.patch`: `xen/arch/x86/boot/slaunch-early.c:30-45`
  - `14.patch`: `xen/arch/x86/include/asm/intel-txt.h:322-338` (`txt_find_ext_data_element`)
  - `14.patch`: `xen/arch/x86/slaunch-tpm.c:71-198,240-250` (`create_log_event12`, `create_log_event20`, `slaunch_hash_extend`)
  - `18.patch`: `xen/arch/x86/slaunch.c:156-173` (`slr_get_policy`)
  - `20.patch`: `xen/arch/x86/boot/slaunch-early.c:43-79`, `xen/arch/x86/slaunch-tpm.c:82-90,127-141`
  - `22.patch`: `xen/arch/x86/include/asm/intel-txt.h:438-456` (TPR element size check)
- **Code & Concrete Defects:**
  1. **64-bit `__va(0) != NULL` bug when TPM event log is absent (`14.patch:slaunch-tpm.c:240,247`):**
     ```c
     struct txt_ev_log_container_12 *evt_log = __va(evt_log_paddr);
     log_hashes = create_log_event12(evt_log, evt_log_size, ...);
     ...
     struct tpm2_spec_id_event *evt_log = __va(evt_log_paddr);
     log_hashes = create_log_event20(evt_log, evt_log_size, ...);
     ```
     When `slaunch_find_log()` finds no log, it sets `evt_log_paddr = 0; evt_log_size = 0;`. In 32-bit early mode, `__va(0)` is `NULL`; in 64-bit mode, `__va(0)` is `DIRECTMAP_VIRT_START` (`0xffff830000000000 != NULL`)! Thus `if (evt_log == NULL)` in `create_log_event12()` and `create_log_event20()` is always false in 64-bit mode, causing Xen to dereference physical address `0x0` (real-mode IVT/BDA) as a `tpm2_spec_id_event` or `txt_ev_log_container_12` and loop `evt_log->digestCount` times over arbitrary garbage — crashing Xen despite the v4 changelog claiming absent event logs are supported.
  2. **Stack buffer overflow & digest buffer overflow in `create_log_event20()` (`14.patch:slaunch-tpm.c:167-189`):**
     `evt_log->digestCount` is read from untrusted RAM and never checked against `MAX_TPM_HASH_COUNT` (8), overflowing `log_hashes.hashes[8]` on Xen's stack. Furthermore, `evt_log->digestSizes[i].digestSize` is never validated: `size == 0` writes `1` out-of-bounds at `log_hashes.hashes[i].data[0] = 1;`, and `alg == TPM_ALG_SHA256` with `size < 32` causes `sha2_256()` to write 32 bytes past the allocated event-log slot.
  3. **32-bit integer overflows in `create_log_event12()` and `create_log_event20()` (`14.patch:slaunch-tpm.c:90,159`):**
     `evt_log->NextEventOffset + sizeof(struct TPM12_PCREvent) + data_size > evt_log_size` and `log_ext_data->next_record_offset + entry_size > evt_log_size` (plus `entry_size` accumulation) can wrap 32-bit unsigned arithmetic, bypassing bounds checks and writing to arbitrary physical memory. On AMD TPM 1.2 (`20.patch:slaunch-tpm.c:89`), `evt_log` is shifted forward by `offsetof(struct tpm1_spec_id_event, vendorInfo)` without subtracting that offset from `evt_log_size` or checking `vendorInfoSize`, allowing OOB writes past the end of the log buffer; on AMD TPM 2.0 (`20.patch:slaunch-tpm.c:135`), `&evt_log->digestSizes[evt_log->digestCount]` has no bounds check against `evt_log_size`.
  4. **SLRT traversal wraparound, infinite loop, and missing entry-size checks (`08.patch:slr-table.h:234-269`, `18.patch:slaunch.c:156-173`):**
     - `slr_next_entry()` loops forever if `curr->size == 0` (or `< sizeof(*curr)`), and `(void *)curr + curr->size` / `(void *)next + next->size` can wrap 32-bit/64-bit pointers to pass `> slr_end_of_entries(table)`.
     - `slr_next_entry_by_tag(..., NULL, tag)` dereferences the first entry without checking `table->size >= sizeof(*table) + sizeof(*entry)`.
     - `slaunch_early_init()` never checks `slrt->magic`, `revision`, `architecture`, or `size` before calling `slr_next_entry_by_tag()`.
     - `slr_get_policy()` never checks `policy->hdr.size >= sizeof(*policy) + policy->nr_entries * sizeof(struct slr_policy_entry)` -> OOB read and OOB write (`policy_entry[i].flags |= SLR_POLICY_FLAG_MEASURED`) past SLRT.
     - `slaunch_find_log()`, `slaunch_measure_slrt()`, `start_xen_from_efi()`, and `attempt_secure_launch()` omit `hdr.size >= sizeof(*typed_entry)` (and `attempt_secure_launch()` omits `entry == NULL` check on `SLR_ENTRY_DL_INFO`).
  5. **TXT heap & TPR bounds bugs (`06.patch:intel-txt.h:233-246`, `14.patch:intel-txt.h:322-338`, `22.patch:intel-txt.h:441`):**
     - `txt_size()` and `txt_start()` never check against `TXTCR_HEAP_SIZE`, never check addition overflow, and `*(const uint64_t *)heap - sizeof(uint64_t)` underflows to `~0ULL` if a table size `< 8`, bypassing `txt_init()` checks.
     - `txt_find_ext_data_element()` never bounds-checks against `txt_size(txt_heap, TXT_OS2SINIT)` and loops forever if `ext_elem->size == 0`.
     - `22.patch:intel-txt.h:441`: `if ( tpr_req_data_element->size < sizeof(struct txt_heap_tpr_req_element) )` compares the total element size (including its 8-byte `txt_ext_data_element` header) against only 4 bytes (`count` with `ranges[0]`), never verifying space for `tpr_req->count * sizeof(struct txt_heap_tpr_range)` (28 or 44 bytes).
  6. **AMD SLB & MBI truncation (`20.patch:slaunch-early.c:56-77`, `09.patch:slaunch-early.c:45`):**
     - AMD `slaunch_early_init()` computes `slaunch_param + sl_header->bootloader_data_offset` without verifying `slaunch_param` alignment (64 KiB) or `bootloader_data_offset` within `[sizeof(*sl_header), SKINIT_SLB_SIZE)`.
     - Both Intel (`09.patch:45`) and AMD (`20.patch:77`) silently truncate 64-bit `boot_params_base` to 32-bit `result->mbi_pa` without checking `boot_params_base & ~0xffffffffULL`.
- **Minimal Fix Direction:**
  Check `evt_log_paddr != 0` before calling `__va(evt_log_paddr)` in `slaunch_hash_extend()`; enforce strict offset/size arithmetic using overflow-safe subtraction (`size <= limit - off`) across `slr_next_entry()`, `txt_start()`/`txt_size()`, `txt_find_ext_data_element()`, `create_log_event12/20()`, `slr_get_policy()`, and TPR parsing; require `digestCount <= MAX_TPM_HASH_COUNT` and exact per-algorithm `digestSize`; validate `slrt->magic/revision/size` and `boot_params_base < 4 GiB` in early boot.

---

### F08 [high] — Legacy BIOS Secure Launch Never Sets `skip_realmode = 1` (TXT Reset / Post-SKINIT Untrusted BIOS Execution on AMD)

- **Category:** Demonstrated code defect
- **Locations:**
  - `07.patch`: `xen/arch/x86/boot/head.S:376-379` (comment explicitly warns real mode resets TXT)
  - `09.patch`: `xen/arch/x86/boot/head.S:505-543` (`.Lslaunch_proto`)
  - `20.patch`: `xen/arch/x86/boot/head.S:548-575`
  - Cross-check: `xen/arch/x86/boot/cmdline.c:206-209,343`, `xen/arch/x86/boot/head.S:411,683-697`, `xen/arch/x86/boot/trampoline.S:167-225`
- **Code:**
  ```c
  /* xen/arch/x86/boot/cmdline.c:206-209, 343 */
  static bool skip_realmode(const char *cmdline)
  {
      return find_opt(cmdline, "no-real-mode", false) || find_opt(cmdline, "tboot=", true);
  }
  ...
  ebo->skip_realmode = skip_realmode(cmdline);
  ```
- **Trigger & Security Impact:**
  Unlike `CONFIG_PVH_GUEST` (`head.S:411`) and `__efi64_mb2_start` (`head.S:289`), `.Lslaunch_proto` never sets `skip_realmode = 1`, and `cmdline_parse_early()` (`head.S:695`) unconditionally overwrites `early_boot_opts.skip_realmode` based only on `no-real-mode` or `tboot=`.
  - On **Intel TXT** legacy BIOS boot, unless the user manually passes `no-real-mode` on Xen's command line, `trampoline_boot_cpu_entry` (`trampoline.S:183`) clears `CR0.PE` to enter 16-bit real mode, triggering an immediate TXT hardware reset.
  - On **AMD SKINIT** legacy BIOS boot, hardware does *not* block real mode: omitting `no-real-mode` causes Xen to drop into 16-bit real mode and execute **untrusted BIOS interrupts (`int $0x15`, `get_memory_map`, `get_edd`, `video`, `int $0x16`) after SKINIT has already established DRTM**! Malicious BIOS firmware gains full real-mode execution and can patch Xen in memory after DRTM measurement.
- **Minimal Fix Direction:**
  In `head.S` (after `cmdline_parse_early`, or inside `cmdline_parse_early()` by checking `slaunch_active` or OR-ing `ebo->skip_realmode |= skip_realmode(cmdline)` after `.Lslaunch_proto` sets `movb $1, sym_esi(skip_realmode)`), unconditionally force `skip_realmode = 1` whenever `slaunch_active` is set.

---

### F09 [high] — TXT Private Space, TXT Heap, and SINIT Marked `E820_RESERVED` Instead of `E820_UNUSABLE`, and TXT Private Space / TPM Locality 2 Never Closed

- **Category:** Demonstrated code defect
- **Locations:**
  - `11.patch`: `xen/arch/x86/intel-txt.c:41-113` (`reserve_ram`, `txt_reserve_mem_regions`)
  - `11.patch`: `xen/arch/x86/slaunch.c:92-111` (`slaunch_reserve_mem_regions`)
  - Cross-check: `xen/arch/x86/tboot.c:387-420` (`tboot_protect_mem_regions`), `xen/arch/x86/dom0_build.c:594-604` (`dom0_setup_permissions`)
- **Code:**
  ```c
  /* 11.patch xen/arch/x86/intel-txt.c:69-79 */
  if ( i == map->nr_map )
      return true;
  if ( map->map[i].type == E820_RESERVED )
      return true;
  return e820_change_range_type(map, start, end, E820_RAM, E820_RESERVED);
  ```
- **Trigger & Security Impact:**
  In `xen/arch/x86/dom0_build.c:594-604`, Xen revokes dom0 MMIO access via `iomem_deny_access()` for **`E820_UNUSABLE`** regions — NOT `E820_RESERVED` (which dom0 is permitted to map). That is why `tboot_protect_mem_regions()` explicitly changes TXT Heap, SINIT, and TXT Private Space (`0xfed20000..0xfed30000`) to `E820_UNUSABLE`.
  In contrast, `txt_reserve_mem_regions()` leaves `E820_RESERVED` entries untouched, silently returns `true` if `TXT_PRIV_CONFIG_REGS_BASE` (`0xfed20000`) is absent from `e820_raw` (normal for MMIO), and never calls `iomem_deny_access()` on TXT Private Space or TPM Locality 2 (`0xfed42000`). Furthermore, the series never executes `TXTCR_CMD_CLOSE_LOCALITY2` or `TXTCR_CMD_CLOSE_PRIVATE` after completing DRTM measurements. As a result, dom0 (or any post-boot compromise in dom0) retains full access to TXT Private Config Space (`0xfed20000` — including `CMD_NO_SECRETS`, `CMD_UNLOCK_MEM_CONFIG`, `CMD_OPEN_LOCALITY2`, `CMD_RESET`) and TPM Locality 2 (`0xfed42000` — which is reserved for the MLE/hypervisor to extend DRTM PCRs 17–22), as well as read/write access to TXT Heap and SINIT memory.
- **Minimal Fix Direction:**
  Explicitly deny dom0 access to `TXT_PRIV_CONFIG_REGS_BASE` (`0xfed20000..0xfed30000`), TXT Heap, SINIT, and TPM Locality 2 (`0xfed42000..0xfed43000`) via `iomem_deny_access()` (and mark TXT Heap / SINIT / TXT Private Space as `E820_UNUSABLE` in `e820` as `tboot_protect_mem_regions()` does, plus `e820_add_range()` if absent). Once Xen completes DRTM measurements and AP bringup (and after any intended TXT shutdown handling), close Locality 2 (`TXTCR_CMD_CLOSE_LOCALITY2`) — and close TXT Private Space if Xen will not need it later (or keep it Xen-only via `iomem_deny_access()` if needed for `GETSEC[SEXIT]` on shutdown).

---

### F10 [high] — EFI `start_xen_from_efi()` Skips TXT/DMA Checks if `SLR_ENTRY_INTEL_INFO` Is Absent & Never Binds `efi.slr` to `os_mle->slrt`; Unmeasured `cmdline_parse()` (`efi=rs`) & `early_microcode_init()` Run Before Policy Measurement

- **Category:** Demonstrated code defect
- **Locations:**
  - `21.patch`: `xen/arch/x86/efi/efi-boot.h:251-270` (`start_xen_from_efi`)
  - `21.patch`: `xen/arch/x86/efi/efi-boot.h:331-359` (`attempt_secure_launch`)
  - `18.patch`: `xen/arch/x86/setup.c:1473-1510`
  - Cross-check: `xen/arch/x86/setup.c:1205-1247`, `xen/common/efi/boot.c:1749-1755`, `xen/arch/x86/cpu/microcode/core.c:801-903`
- **Code:**
  ```c
  /* 21.patch xen/arch/x86/efi/efi-boot.h:251-269 */
  if ( slaunch_active )
  {
      const struct slr_table *slrt = (const struct slr_table *)efi.slr;
      const struct slr_entry_hdr *entry;

      entry = slr_next_entry_by_tag(slrt, NULL, SLR_ENTRY_INTEL_INFO);
      if ( entry != NULL )
      {
          ...
          txt_verify_dma_protection(os_mle, os_sinit, intel_info,
                                    xen_phys_start, xen_phys_start,
                                    xen_image_size);
      }
  }
  ```
- **Trigger & Security Impact:**
  1. **Silent skip of DMA protection checks on Intel EFI:** If `SLR_ENTRY_INTEL_INFO` is omitted from `efi.slr`, `start_xen_from_efi()` silently skips `txt_init()` and `txt_verify_dma_protection()`, continuing through `efi_arch_relocate_image()`, `memcpy(trampoline_phys, ...)`, `cmdline_parse()`, and `early_microcode_init()` without any DMA check. Even when present, `start_xen_from_efi()` never verifies `efi.slr == os_mle->slrt` (allowing a forged UEFI config table `efi.slr` distinct from TXT heap's `os_mle->slrt`) and never checks `intel_info->hdr.size == sizeof(*intel_info)`. On AMD SKINIT EFI, `start_xen_from_efi()` runs zero checks.
  2. **`efi=rs` re-enables UEFI Runtime Services after `attempt_secure_launch()` disabled them:** `attempt_secure_launch()` clears `EFI_RS` (`__clear_bit(EFI_RS, &efi_flags)`) and sets `efi_rs = NULL`. Then `__start_xen()` calls `cmdline_parse(bi->cmdline)` (`setup.c:1217`) before `slaunch_process_drtm_policy()`. If the unmeasured EFI command line contains `efi=rs`, `parse_efi_param()` (`common/efi/boot.c:1752`) runs `__set_bit(EFI_RS, &efi_flags)`, re-enabling `EFI_RS` with `efi_rs == NULL`.
  3. **Unmeasured microcode parsed & loaded before `slaunch_process_drtm_policy()`:** On both legacy and EFI boot, `early_microcode_init(bi)` (`setup.c:1247`) maps, CPIO-parses, and loads microcode from an unmeasured boot module onto the BSP *before* `slaunch_process_drtm_policy(bi)` (`setup.c:1505`) measures any modules. This violates measure-before-use on ring-0 parser code and CPU microcode state.
  4. **Missing checks in `attempt_secure_launch()`:** `efi.slr >= (1ULL << 32)` is silently truncated to 32-bit `slaunch_slrt`, and `entry = slr_next_entry_by_tag(slrt, NULL, SLR_ENTRY_DL_INFO)` is dereferenced without checking `entry != NULL` or `entry->size >= sizeof(*dlinfo)`.
- **Minimal Fix Direction:**
  In `start_xen_from_efi()`, check CPU vendor explicitly (fail closed with `txt_reset()` on Intel if `SLR_ENTRY_INTEL_INFO` is missing, wrong size, or `efi.slr != os_mle->slrt`). Ignore `efi=rs` in `parse_efi_param()` when `slaunch_active` is set. Defer `early_microcode_init(bi)` until after `slaunch_process_drtm_policy(bi)` (or move `slaunch_process_drtm_policy()` earlier once MTRRs are restored). Validate `entry != NULL`, `entry->size`, and `efi.slr < 4 GiB` in `attempt_secure_launch()`.

---

### F11 [mid] — CRB TPM Driver Bugs: Missing `activeLocality` Check, Blind Writes to Potentially RO Buffer Address Registers, Missing MMIO Barrier, and Unchecked `paramSize`

- **Category:** Demonstrated code defect
- **Locations:**
  - `05.patch`: `xen/arch/x86/tpm.c:230-245` (`crb_request_locality`, `crb_relinquish_locality`)
  - `05.patch`: `xen/arch/x86/tpm.c:289-321` (`crb_send_cmd`)
- **Code:**
  ```c
  /* 05.patch xen/arch/x86/tpm.c:230-238 */
  static void crb_request_locality(unsigned int loc)
  {
      const uint32_t mask = CRB_LOC_STATE_LOC_ASSIGNED |
                            CRB_LOC_STATE_REG_VALID_STS;
      tpm_write32(CRB_LOC_CTRL_(loc), CRB_LOC_CTRL_REQUEST_ACCESS);
      while ( (tpm_read32(CRB_LOC_STATE_(loc)) & mask) != mask )
          ;
  }
  ```
- **Trigger & Security Impact:**
  1. Per TCG PC Client PTP Spec §5.5.3.1, `TPM_LOC_STATE_x` bit 1 (`locAssigned`) indicates *any* locality is assigned, while bits 4:2 (`activeLocality`) identify *which* locality is active. If Locality 0 was left active by firmware/bootloader, `crb_request_locality(2)` sees `mask` already set and exits immediately before Locality 2 is actually granted, causing Locality-2 command writes to be ignored or fail (and silently skipped per F05). Likewise `crb_relinquish_locality()` spins indefinitely if another locality becomes active.
  2. `crb_send_cmd()` unconditionally writes `TPM_MMIO_BASE + CRB_DATA_BUFFER_(loc)` into `CRB_CTRL_CMD_LADDR`/`HADDR`/`CMD_SIZE`/`RSP_SIZE`/`RSP_ADDR`. On hardware where these CRB control area registers are Read-Only or hardware-fixed (common on Intel PTT / AMD fTPM, or when the buffer is at a separate address/size), those writes are ignored and `memcpy(__va(data_buf_pa), ...)` writes to the wrong address.
  3. `crb_send_cmd()` copies commands with non-volatile `memcpy()` without a memory barrier (`wmb()`) before writing `CRB_CTRL_START_INVOKE`, and reads `expected = be32_to_cpu(((struct tpm_rsp_hdr *)buf)->paramSize)` without rejecting `expected < sizeof(struct tpm_rsp_hdr)`.
- **Minimal Fix Direction:**
  Verify `((state >> 2) & 0x7) == loc` in `crb_request_locality()` and wait until `!(state & CRB_LOC_STATE_LOC_ASSIGNED) || ((state >> 2) & 0x7) != loc` in `crb_relinquish_locality()`. Read back `CRB_CTRL_CMD_LADDR/HADDR/CMD_SIZE` and `CRB_CTRL_RSP_ADDR/SIZE` (validating bounds and mapping if outside `TPM_MMIO_BASE`), use MMIO-safe writes + `wmb()` before `CRB_CTRL_START_INVOKE`, and reject `expected < sizeof(struct tpm_rsp_hdr)`.

---

### F12 [mid] — TPM Driver Protocol & Error-Path Defects (`o_size` Ignored, Truncated `start_r` Check, Early Break on Unknown Bank, Locality Leaks, Unbounded Loops)

- **Category:** Demonstrated code defect
- **Locations:**
  - `03.patch`: `xen/arch/x86/tpm.c:97-177,263-267,368-383`
  - `04.patch`: `xen/arch/x86/tpm.c:463-472,569-571,632-635,691-696`
- **Code & Concrete Defects:**
  1. `tpm20_pcr_extend()` (`04.patch:tpm.c:632-635`) never checks `o_size < sizeof(cmd_rsp.extend_r)` after `send_cmd()`, reading stale command bytes (`cmd_rsp.c.ordinal`) or truncated response bytes as `returnCode`.
  2. Early 32-bit `tpm2_hash_extend()` (`04.patch:tpm.c:463-472`) checks `o_size < sizeof(struct tpm_rsp_hdr)` (10 bytes) instead of `sizeof(cmd_rsp.start_r)` (14 bytes) before reading `cmd_rsp.start_r.sequenceHandle`; never calls `TPM2_FlushContext(seq_handle)` on mid-sequence error (leaking TPM transient slots); and breaks out of `finish_r` digest parsing (`04.patch:tpm.c:569-571`) if the TPM returns any active bank absent from `log_hashes` before SHA-256 (leaving SHA-256 unpopulated in the event log).
  3. Locality 2 is leaked on error in 64-bit `tpm12_hash_extend()` (`03.patch:tpm.c:379-382` puts `relinquish_locality(loc)` *before* `error:`) and in 64-bit `tpm2_hash_extend()` (`04.patch:tpm.c:691-696` returns `TPM_INTERNAL_ERROR` without `relinquish_locality(loc)`).
  4. Early 32-bit `tpm12_hash_extend()` (`03.patch:tpm.c:263-267`) does not check `max_bytes < 64` (infinite loop if TPM reports `< 64`) or align `max_bytes` down to a multiple of 64.
  5. All TIS and CRB polling loops lack timeouts and `cpu_relax()`. On a missing/unresponsive TPM returning all-`0xFF` floating MMIO, `tis_request_locality()` and `tis_send_cmd()` misinterpret `0xFF` as `ACCESS_ACTIVE_LOCALITY`, `STS_COMMAND_READY`, and `STS_VALID | STS_DATA_AVAIL`, and `tis_send_cmd()` never verifies `STS_EXPECT_DATA == 0` after the final command byte.
- **Minimal Fix Direction:**
  Check `o_size >= sizeof(expected_rsp)` at every TPM response site; move `relinquish_locality(loc)` after `error:` in both 64-bit extend functions; use a known-algorithm digest-size table in early `finish_r` parsing so unknown/unlogged active banks can be skipped cleanly; flush `seq_handle` on error; reject `0xFF` TIS access/status registers; add bounded timeouts and `cpu_relax()` to all polling loops.

---

### F13 [mid] — `slaunch_map_l2()` Permanently Maps TPM/TXT/IOAPIC/HPET MMIO as WB (`PAGE_HYPERVISOR`), Contradicting Comment, with Overflow & Off-by-One `BUG_ON`s

- **Category:** Demonstrated code defect
- **Locations:**
  - `11.patch`: `xen/arch/x86/include/asm/slaunch.h:54-56`
  - `11.patch`: `xen/arch/x86/slaunch.c:113-135`, `xen/arch/x86/intel-txt.c:27`
  - `13.patch`: `xen/arch/x86/slaunch.c:82`
  - `21.patch`: `xen/arch/x86/slaunch.c:437`
- **Code:**
  ```c
  /* 11.patch xen/arch/x86/slaunch.c:113-135 */
  int __init slaunch_map_l2(paddr_t paddr, size_t size)
  {
      unsigned long aligned_paddr = paddr & ~((1ULL << L2_PAGETABLE_SHIFT) - 1);
      unsigned long pages = ((paddr + size) - aligned_paddr);
      pages = ROUNDUP(pages, 1ULL << L2_PAGETABLE_SHIFT) >> PAGE_SHIFT;

      BUG_ON(paddr >= (1ULL << 32));
      BUG_ON(paddr + pages * PAGE_SIZE >= (1ULL << 32));
      ...
      return map_pages_to_xen((uintptr_t)__va(aligned_paddr),
                              maddr_to_mfn(aligned_paddr),
                              pages, PAGE_HYPERVISOR);
  }
  ```
- **Trigger & Security Impact:**
  1. `slaunch.h:54-56` claims no `unmap_l2()` is needed because *"Xen rebuilds memory maps, effectively dropping all existing mappings"*. Cross-checking `xen/arch/x86/x86_64/mm.c:717` (`zap_low_mappings`) and `xen/arch/x86/setup.c:1545-1808` shows Xen only clears `idle_pg_table[0]` (`l3_bootmap`) and **never clears `l2_directmap`**. Thus `slaunch_map_l2(TPM_MMIO_BASE, ...)` and `slaunch_map_l2(TXT_PRIV_CONFIG_REGS_BASE, ...)` leave a permanent **2 MiB WB-cacheable (`PAGE_HYPERVISOR`)** directmap superpage over `[0xfec00000, 0xfee00000)` (covering IOAPIC, HPET, TXT Private, TXT Public, and TPM MMIO), creating PAT/cacheability aliasing against `set_fixmap_nocache()` (`UC`) mappings and relying entirely on MTRRs (restored from untrusted SLRT) to avoid caching MMIO.
  2. `paddr + size` is not checked for overflow before computing `pages`.
  3. `BUG_ON(paddr + pages * PAGE_SIZE >= (1ULL << 32))` has an off-by-one (`>=` instead of `>`, and uses unaligned `paddr` instead of `aligned_paddr`), crashing on valid addresses in the top 2 MiB below 4 GiB (e.g., `21.patch:slaunch.c:437` passes a hardcoded `2 * 1024 * 1024` size for `mod->arch.cmdline_pa`, which crashes if `string >= 0xffe00000` and reads physical address `0` if `string == 0`). Also crashes if any module, SLRT, or event log is placed at or above 4 GiB.
- **Minimal Fix Direction:**
  Map TXT and TPM MMIO through uncacheable fixmap/ioremap slots (`PAGE_HYPERVISOR_UC`) instead of permanent 2 MiB WB directmap superpages, unmap temporary early L2 mappings or limit `slaunch_map_l2` strictly to RAM, fix the overflow/off-by-one bounds check (`aligned_paddr + pages * PAGE_SIZE > (1ULL << 32)`), and handle `string == 0` / `>= 4 GiB` modules cleanly.

---

### F14 [mid] — Intel TXT AP Bringup Bugs: Wrong GDT Limit Extraction in `join[0]`, Unimplemented `GETSEC[WAKEUP]` Advertised, Missing Barriers/Validation, `maxcpus=` Leak, and Unrestored AP `MSR_IA32_MISC_ENABLE`

- **Category:** Demonstrated code defect
- **Locations:**
  - `07.patch`: `xen/arch/x86/boot/head.S:143` (and `22.patch:head.S:144`)
  - `17.patch`: `xen/arch/x86/boot/trampoline.S:158-162`
  - `17.patch`: `xen/arch/x86/smpboot.c:249-268,448-477,1531`
- **Code:**
  ```c
  /* 17.patch xen/arch/x86/smpboot.c:466 */
  join[0] = trampoline_gdt[0] >> 32;                   /* GDT limit */
  join[1] = bootsym_phys(trampoline_gdt);              /* GDT base */
  ```
- **Trigger & Security Impact:**
  1. In `trampoline.S:158-162`, `trampoline_gdt[0]` is laid out as: bytes 0..1 = `.word 0`, bytes 2..3 = `.word GDT_LIMIT` (`0x3f`), bytes 4..7 = `.long bootsym_rel(trampoline_gdt, 4)`. Therefore `trampoline_gdt[0] >> 32` extracts **bytes 4..7 (the GDT base offset)**, NOT the 16-bit GDT limit at `(trampoline_gdt[0] >> 16) & 0xffff`! It only works by coincidence if the unrelocated offset of `trampoline_gdt` happens to be `>= 0x3f` and `!= 0`.
  2. `mle_header` sets capabilities `0x00000723` / `0x00004723`, where **bit 0 (`RLP_WAKE_GETSEC`) is set**, advertising `GETSEC[WAKEUP]` support even though Patch 17 only implements MONITOR wakeup (`bit 1`). If a SINIT ACM selects `GETSEC[WAKEUP]`, AP bringup hangs.
  3. `wake_ap_in_txt()` dereferences `sinit_mle->rlp_wakeup_addr` via `__va()` without checking `sinit_mle->version >= 7`, `rlp_wakeup_addr != 0`, or that `rlp_wakeup_addr` is mapped; writes `join[0..3]` without `smp_wmb()` before `TXTCR_MLE_JOIN` / `*wakeup_addr = 1`; and accesses non-volatile `txt_booting_apicid` without `READ_ONCE`/`WRITE_ONCE`.
  4. `txt_ap_gate()` executes `monitor`/`mwait` without verifying `boot_cpu_has(X86_FEATURE_MWAIT)`. If `maxcpus=` leaves some present APs unbooted, those APs remain spinning inside `txt_ap_gate()` even after `smp_cpus_done()` resets `ap_boot_method = AP_BOOT_NORMAL`, breaking subsequent CPU hotplug.
  5. `txt_restore_mtrrs()` (`12.patch:intel-txt.c:195`) only restores `MSR_IA32_MISC_ENABLE` on the BSP; APs wake from SENTER with `IA32_MISC_ENABLE` cleared by hardware and only have `MONITOR_ENABLE` re-set in `txt_ap_gate()`, leaving Fast-Strings, Thermal Monitor, SpeedStep, and Turbo asymmetrically disabled on APs.
- **Minimal Fix Direction:**
  Extract GDT limit with `(trampoline_gdt[0] >> 16) & 0xffff` (or a dedicated symbol/macro); clear bit 0 in `mle_header` capabilities until `GETSEC[WAKEUP]` is implemented; validate `sinit_mle->version >= 7` and `rlp_wakeup_addr` mapping; add `smp_wmb()` before writing `TXTCR_MLE_JOIN`/`*wakeup_addr`; use `READ_ONCE`/`WRITE_ONCE` for `txt_booting_apicid`; restore `saved_misc_enable_msr` safely on APs as well; and park/offline unbooted APs cleanly when `maxcpus=` is used.

---

### F15 [mid] — Missing ACPI S4 and `kexec` Disallow Under `slaunch_active`, and Missing `GETSEC[SEXIT]` Teardown on Reboot / S5 Poweroff

- **Category:** Demonstrated code defect
- **Locations:**
  - `19.patch`: `xen/arch/x86/acpi/power.c:340`
  - Cross-check: `xen/arch/x86/shutdown.c:564-568`, `xen/arch/x86/acpi/power.c:456-461`
- **Trigger & Security Impact:**
  Patch 19 blocks `ACPI_STATE_S3` when `slaunch_active` is true, but:
  1. **S4 (hibernate) is not blocked:** Hibernating and resuming without DRTM loses DRTM PCR state identically to S3.
  2. **`kexec` is not blocked:** A `kexec` into a new kernel/hypervisor preserves the active SMX environment and DRTM PCR 17–22 values without re-establishing DRTM or capping PCRs.
  3. **No `GETSEC[SEXIT]` on reboot / S5:** Unlike `tboot_shutdown()`, `machine_restart()` and `acpi_enter_sleep_state(ACPI_STATE_S5)` perform no TXT teardown (`GETSEC[SEXIT]`, `TXTCR_CMD_UNLOCK_MEM_CONFIG`, `TXTCR_CMD_NO_SECRETS`). Resetting while still inside SMX sets `TXT.ESTS.TXT_RESET_STS`, which on many TXT platforms causes the next `SENTER` to fail or forces a BIOS ACM reset/scrub cycle.
- **Minimal Fix Direction:**
  Reject `ACPI_STATE_S4` alongside `ACPI_STATE_S3` in `acpi_enter_sleep()`; disallow `kexec` (or cap DRTM PCRs and exit SMX) when `slaunch_active` is set; implement clean TXT teardown (`GETSEC[SEXIT]` after parking APs, unlocking memory config, and clearing secrets once wiped) in `machine_restart()` and S5 shutdown.

---

### F16 [mid] — `txt_restore_mtrrs()` Lacks `vcnt <= 32` Bounds Check and Uses Unsafe `wrmsr()` on Untrusted SLRT MSRs

- **Category:** Demonstrated code defect
- **Locations:**
  - `12.patch`: `xen/arch/x86/intel-txt.c:118-196` (`txt_restore_mtrrs`)
  - `08.patch`: `xen/include/xen/slr-table.h:48,176` (`TXT_VARIABLE_MTRRS_LENGTH = 32`)
- **Code:**
  ```c
  /* 12.patch xen/arch/x86/intel-txt.c:131,152-170,195 */
  vcnt = mtrr_cap & 0xFF;
  ...
  if ( intel_info->saved_bsp_mtrrs.mtrr_vcnt < vcnt )
      vcnt = intel_info->saved_bsp_mtrrs.mtrr_vcnt;
  ...
  for ( i = 0; i < vcnt; i++ )
  {
      base = intel_info->saved_bsp_mtrrs.mtrr_pair[i].mtrr_physbase;
      mask = intel_info->saved_bsp_mtrrs.mtrr_pair[i].mtrr_physmask;
      wrmsr(MSR_IA32_MTRR_PHYSBASE(i), base);
      wrmsr(MSR_IA32_MTRR_PHYSMASK(i), mask);
  }
  ...
  wrmsr(MSR_IA32_MISC_ENABLE, intel_info->saved_misc_enable_msr);
  ```
- **Trigger & Security Impact:**
  1. `vcnt` is never capped at `TXT_VARIABLE_MTRRS_LENGTH` (`32`). If `MSR_MTRRcap & 0xff > 32` and `saved_bsp_mtrrs.mtrr_vcnt > 32`, the loop reads past `mtrr_pair[32]` out of bounds.
  2. `entry` returned by `slr_next_entry_by_tag()` is not checked for `NULL` (though `slaunch_measure_slrt()` ran earlier).
  3. Writing unvalidated MTRR base/mask/deftype and `saved_misc_enable_msr` values from SLRT via bare `wrmsr()` triggers an unhandled `#GP` on reserved bits; writing `saved_misc_enable_msr` can also re-set `MSR_IA32_MISC_ENABLE_XD_DISABLE` that `head.S:582` had cleared to enable NX!
- **Minimal Fix Direction:**
  Clamp `vcnt = min(vcnt, (unsigned int)TXT_VARIABLE_MTRRS_LENGTH)`; validate MTRR reserved bits and mask off `XD_DISABLE` (or preserve `trampoline_misc_enable_off`) before writing via `wrmsr_safe()`.

---

### F17 [mid] — `txt_reserve_mem_regions()` and `slaunch_reserve_mem_regions()` Have 32-Bit Wraparound and `BUG_ON` Crashes on Non-RAM E820 Regions

- **Category:** Demonstrated code defect
- **Locations:**
  - `11.patch`: `xen/arch/x86/intel-txt.c:41-113`
  - `11.patch`: `xen/arch/x86/slaunch.c:92-111`
- **Code:**
  ```c
  /* 11.patch xen/arch/x86/intel-txt.c:91,103 */
  ok = reserve_ram(&e820_raw, txt_heap_base, txt_heap_base + txt_heap_size);
  ...
  ok = reserve_ram(&e820_raw, sinit_base, sinit_base + sinit_size);

  /* 11.patch xen/arch/x86/slaunch.c:107-109 */
  ok = reserve_e820_ram(&e820_raw, evt_log_addr,
                        evt_log_addr + evt_log_size);
  BUG_ON(!ok);
  ```
- **Trigger & Security Impact:**
  1. `txt_heap_base`, `txt_heap_size`, `sinit_base`, and `sinit_size` are `uint32_t`, so `txt_heap_base + txt_heap_size` and `sinit_base + sinit_size` wrap in 32-bit arithmetic before promotion to `uint64_t` if a buggy/forged value overflows 4 GiB. `evt_log_addr + evt_log_size` is also unchecked for overflow.
  2. `slaunch_reserve_mem_regions()` calls `reserve_e820_ram()` directly on `evt_log_addr` and `BUG_ON(!ok)`. If firmware or EFI already placed the TPM event log in `E820_RESERVED` or `E820_ACPI` (very common on UEFI!), `reserve_e820_ram()` returns `0` and **panics Xen at boot**. Similarly, `reserve_ram()` only accepts `E820_RESERVED` or `E820_RAM` and triggers `BUG_ON(!ok)` if firmware marked TXT Heap or SINIT as `E820_UNUSABLE`, `E820_ACPI`, or `E820_NVS`.
- **Minimal Fix Direction:**
  Use `uint64_t` end addresses with overflow checks, and allow already non-RAM E820 types (`E820_RESERVED`, `E820_UNUSABLE`, `E820_ACPI`, `E820_NVS`) without crashing (while upgrading TXT Heap/SINIT/TXT Private Space to `E820_UNUSABLE` per F09).

---

### F18 [mid] — `txt_verify_dma_protection()` Trusts `OS2SINIT` TPR Request Without Checking `SINIT2MLE`/`DTPR` and Dereferences `boot_params_base` Before Validation

- **Category:** Demonstrated code defect
- **Locations:**
  - `10.patch`: `xen/arch/x86/include/asm/intel-txt.h:350-357`
  - `22.patch`: `xen/arch/x86/include/asm/intel-txt.h:373-460,527-534`
- **Code:**
  ```c
  /* 22.patch xen/arch/x86/include/asm/intel-txt.h:527-534 */
  if ( info->boot_params_base != 0 )
  {
      const multiboot2_fixed_t *mbi =
          (const multiboot2_fixed_t *)(uintptr_t)info->boot_params_base;

      if ( !is_in_dma_prot(os_sinit, info->boot_params_base, mbi->total_size,
                           check_high) )
          txt_reset(SLAUNCH_ERROR_BUFFER_BEYOND_PMR);
  }
  ```
- **Trigger & Security Impact:**
  1. `info->boot_params_base` is dereferenced to read `mbi->total_size` *before* checking that `info->boot_params_base < 4 GiB` (truncated by `(uintptr_t)` in 32-bit mode) and *before* checking that `info->boot_params_base..+sizeof(*mbi)` is inside PMR/TPR. Also `mbi->total_size` is not checked to be `>= sizeof(*mbi)`.
  2. When `TXT_SINIT_MLE_CAP_TPR_SUPPORT` is set, `txt_verify_dma_protection()` validates only `TXT_HEAP_EXTDATA_TYPE_TPR_REQ` from `TXT_OS2SINIT` (what the bootloader requested), without cross-checking `TXT_HEAP_EXTDATA_TYPE_DTPR` (or SINIT's negotiated capabilities in `TXT_SINIT2MLE`) to confirm SINIT actually programmed TPR rather than falling back or rejecting it.
- **Minimal Fix Direction:**
  Check `info->boot_params_base < (1ULL << 32)` and `is_in_dma_prot(..., info->boot_params_base, sizeof(*mbi), check_high)` before dereferencing `mbi->total_size`, validate `mbi->total_size >= sizeof(*mbi)`, and cross-check `TXT_SINIT2MLE` / `DTPR` when TPR mode is active.

---

### F19 [low] — Build & Kconfig Defects (`CONFIG_SLAUNCH` Depends on `INTEL`, Unconditional `__base_relocs_end`, Non-`const` Header `static bool`)

- **Category:** Demonstrated code defect
- **Locations:**
  - `07.patch`: `xen/arch/x86/Kconfig:192` (`depends on INTEL`)
  - `07.patch`: `xen/arch/x86/boot/head.S:142` (`.long (__base_relocs_end - start)`)
  - `12.patch`: `xen/arch/x86/include/asm/slaunch.h:34` (`static bool slaunch_active = false;`)
  - Cross-check: `xen/arch/x86/xen.lds.S:350-362`
- **Trigger & Security Impact:**
  1. Patch 20 adds AMD SKINIT support, but `Kconfig` still restricts `CONFIG_SLAUNCH` to `depends on INTEL`, preventing AMD-only builds (`CONFIG_INTEL=n`, `CONFIG_AMD=y`) from enabling Secure Launch.
  2. `xen.lds.S` only defines `__base_relocs_end` when `EFI` or `XEN_BUILD_EFI` is enabled; referencing it unconditionally in `head.S` breaks linking on non-EFI builds (`XEN_BUILD_EFI=n`).
  3. Defining non-`const` `static bool slaunch_active = false;` in `slaunch.h` when `CONFIG_SLAUNCH=n` risks `-Werror=unused-variable` in headers/TUs that include `slaunch.h` without referencing `slaunch_active`, and relies on compiler DCE of a non-`const` variable to avoid undefined references to `slaunch_*()` functions.
- **Minimal Fix Direction:**
  Change Kconfig to `depends on INTEL || AMD`; use `#ifdef XEN_BUILD_EFI` (or `_end` for non-EFI) in `mle_header`; replace `static bool slaunch_active = false;` with `#define slaunch_active false` or `static inline bool slaunch_is_active(void)`.

---

### F20 [low] — Minor Assembly & Diagnostic Defects (`hlt` Without Loop, Unconditional BSP LAPIC Read, Inverted MTRR Print, Swapped Panic Format Args)

- **Category:** Demonstrated code defect
- **Locations:**
  - `16.patch`: `xen/arch/x86/boot/x86_64.S:28,39`
  - `16.patch`: `xen/arch/x86/boot/trampoline.S:79-95`
  - `12.patch`: `xen/arch/x86/intel-txt.c:183`
  - `18.patch`: `xen/arch/x86/slaunch.c:170,184,213`
- **Trigger & Security Impact:**
  1. `x86_64.S:28,39` execute a bare `hlt` on AP lookup/stack-NULL failure without looping (`1: hlt; jmp 1b`), falling through to OOB `x86_cpu_to_apicid` reads or a NULL `%rsp` on any spurious wakeup/NMI.
  2. `trampoline.S:79-95` reads `MSR_APIC_BASE` and LAPIC MMIO even on the BSP (`%ebx == 0`, where `%ebp` is discarded) and without checking `APIC_BASE_ENABLE`.
  3. `intel-txt.c:183` checks `if ( !test_bit(11, &def_type) || (def_type & 0x7) == X86_MT_WB )`, which is the logical inverse of its comment (*"If MTRRs are not enabled or WB is not the default, MTRRs won't be printed"*).
  4. `slaunch.c:170` prints `slrt->revision` instead of `policy->revision`, and lines `184` and `213` pass `(DRTM_DATA_PCR, policy_entry->pcr)` in reversed order relative to the `"measured to %d instead of %d"` format strings.
- **Minimal Fix Direction:**
  Loop on `hlt` in `x86_64.S`, skip LAPIC ID read when `%ebx == 0` in `trampoline.S`, invert the verbose MTRR print condition, and fix the three panic format arguments.

---

### F21 [note] — Qubes OS AEM / EFI Operational Limits: Volatile `.data`/`.bss` Inside `xen.efi` MLE, Missing UEFI Multiboot2 Hook, and Unimplemented `TXTCR_CMD_SECRETS`

- **Category:** Design/hardening limit
- **Locations:**
  - `21.patch`: `xen/arch/x86/efi/efi-boot.h:317-362`
  - `06.patch`: `xen/arch/x86/include/asm/intel-txt.h:47-48`
  - Cross-check: `xen/arch/x86/efi/efi-boot.h:824-919` (`efi_multiboot2`)
- **Impact for Qubes OS AEM:**
  1. **PCR 17 stability under `xen.efi`:** Because `efi_start()` executes before `SENTER`/`SKINIT`, it populates many `.data`/`.bss` variables inside the Xen image (`xen_phys_start`, `trampoline_phys`, `e820_raw`, `efi_memmap`, `mb_modules`, `boot_edd_info`, `vga_console_info`, `l2_xenmap`, `efi_ct`, `efi.slr`) that SINIT ACM hashes into PCR 17 once F02 is fixed. `attempt_secure_launch()` only zeroes 10 globals, leaving PCR 17 sensitive to firmware memory layout, attached disks, and graphics state — which makes deterministic PCR 17 sealing/resealing across reboots fragile for Qubes AEM on UEFI.
  2. **UEFI Multiboot2 (`xen.gz` via GRUB EFI) not supported:** `efi_multiboot2()` (`efi-boot.h:824`) returns to `head.S` without calling `attempt_secure_launch()`, so UEFI Secure Launch works only via `xen.efi`, not GRUB Multiboot2 UEFI.
  3. **Cold-boot / warm-reset RAM scrub (`TXTCR_CMD_SECRETS`):** The series never sets `TXTCR_CMD_SECRETS` (nor clears it after wiping RAM on clean shutdown), leaving Intel TXT's hardware memory-scrub protection against physical warm-reset/cold-boot extraction unused.

---

### F22 [note] — External Ecosystem & Platform Dependencies Required for End-to-End Qubes OS AEM

- **Category:** Design/hardening limit / open questions
- **Locations:** `10.patch:intel-txt.h:362-377`, `20.patch`, `22.patch` commit message
- **Impact for Qubes OS AEM:**
  Even after all Xen defects above (F01–F20) are fixed, end-to-end Qubes OS AEM security still depends on external components outside this patch series:
  1. **GRUB event-log placement:** GRUB must allocate the TPM event log inside PMR/TPR-protected RAM (or Xen must copy/validate it) so the commented-out event-log DMA protection check in Patch 10/22 can be enabled.
  2. **PantherLake TPR teardown:** As Patch 22's commit message notes, PantherLake requires disabling TPR before NVMe/USB/NIC initialization; Xen will need safe VT-d-then-TPR-disable handoff (analogous to `disable_pmr()`).
  3. **AMD SKL DMA protection:** TrenchBoot's `secure-kernel-loader` (SKL) must configure AMD DEV or AMD-Vi IOMMU protection for Xen, MBI, SLRT, and modules before transferring control to Xen, paired with Xen verifying it (F06).
  4. **Dom0 AEM userspace:** Qubes AEM initrd/dom0 must verify and seal secrets strictly to SHA-256 (or verified active-bank) DRTM PCRs 17/18 (and cap PCR 17/18/19 after unsealing so a post-boot dom0 compromise cannot re-unseal secrets).

---

## Qubes OS Anti-Evil-Maid (AEM) Readiness Summary

**Verdict: Not ready for Qubes OS AEM deployment as v4 stands.**

While the overall TrenchBoot architecture (self-contained Xen MLE/DLME supporting Intel TXT, AMD SKINIT, TPM 1.2/2.0 TIS/CRB, and UEFI) is the right direction to replace unmaintained `tboot`, v4 has **multiple critical DRTM/AEM bypasses** that break the core guarantee that TPM PCR 17/18 attest the booted hypervisor, command line, and dom0 kernel/initrd:

1. **Legacy Multiboot2 (Intel & AMD):** An evil-maid bootloader can bypass dom0 kernel/initrd integrity completely with identical PCR 17 & PCR 18 via unvalidated `policy_entry[i].pcr` + unmeasured `SLR_ENTRY_DRTM_POLICY` (F01), or silently suppress a measurement via ignored extend errors (F05) or forged `evt_log` SpecID bank selection (F04). On AMD legacy BIOS, omitting `no-real-mode` even executes untrusted BIOS interrupts after `SKINIT` (F08).
2. **UEFI (`xen.efi`):** `fixmlehdr` leaves the final 2 MiB of `xen.efi` — including `.reloc` executed right after `SENTER` — outside `mle_end` (F02); `bi->kextra` (dom0 options after `" -- "`) is truncated before PCR 18 measurement (F03); `start_xen_from_efi()` skips TXT/DMA checks if `SLR_ENTRY_INTEL_INFO` is missing and never binds `efi.slr` to `os_mle->slrt` (F10); and `efi=rs` can re-enable `EFI_RS` (F10).
3. **TPM 2.0 SHA-384 / SHA-512 platforms:** Active SHA-384/SHA-512 PCR banks are extended with constant `OneDigest` instead of real hashes for all 64-bit measurements (F04).
4. **DMA & post-boot isolation:** Modules, SLRT, event log, relocated modules, and all AMD SKINIT memory lack DMA-protection checks before `iommu_setup()`, VT-d reads the untrusted ACPI DMAR instead of SINIT's TXT heap copy (F06), and TXT Private Space / TPM Locality 2 remain open and accessible to dom0 (F09).
5. **Memory safety & robustness:** Multiple untrusted-input OOB/stack-overflow/wraparound bugs (F07), a guaranteed 64-bit IVT dereference (`__va(0) != NULL`) when no event log is present (F07), CRB locality/register bugs (F11), and missing `GETSEC[SEXIT]` / S4 / `kexec` handling (F15).

Resolving F01–F10 (high) and F11–F18 (mid) is necessary before enabling TrenchBoot Slaunch for Qubes OS AEM.

---

## Already Raised on `xen-devel` (Not Duplicated Above)

- **Patch 01** (`reply-01.txt`, Jan Beulich; `reply-03.txt`, Teddy Astie): Struct-by-value return is acceptable when register-sized; rename `mtrr_{pause,resume}_caching()` (e.g., `mtrr_{pause,resume}_cache_fill()`); mark `const` on `struct mtrr_pausing_state state`.
- **Patch 02** (`reply-02.txt`, `reply-07.txt`, Jan Beulich; `reply-04.txt`, Teddy Astie; `reply-05.txt`, Sergii Dmytruk; `reply-06.txt`, `reply-08.txt`, Andrew Cooper): `xl dmesg` is unreliable as a dom0 capability query interface (use CPU policy / CPUID or clearly scope as debug-only); mark helpers `__init` and guard at call site with `c == &boot_cpu_data`; `getsec` inline asm formatting, `volatile` removal, and introducing a `getsec.h` wrapper; redundant `& ~X86_CR4_SMXE` mask when restoring `cr4_val`.
- **Patch 21** (`reply-09.txt`, Andrew Cooper): Makefile linking changes collide with upstream linking changes; avoid post-processing `xen.efi` with `fixmlehdr` and compute the offset at build time instead. (F02 above is a distinct security defect in `fixmlehdr.c` not mentioned in `reply-09.txt`.)

---

## Checked Clean

- **Patch 01** (`xen/arch/x86/cpu/mtrr/generic.c`): Refactor removing static `deftype` variable preserves caching/MTRR pause-resume semantics cleanly (aside from naming/const nits already raised on `xen-devel`).
- **Patch 02** (`xen/arch/x86/cpu/{amd,hygon,intel}.c`): Diagnostic-only capability logging; no security boundary defects (all style/interface points already raised on `xen-devel`).
- **Patch 15** (`xen/arch/x86/hvm/vmx/vmcs.c`): Checking `tboot_in_measured_env() || slaunch_active` for `IA32_FEATURE_CONTROL_ENABLE_VMXON_INSIDE_SMX` is correct and already `Acked-by: Jan Beulich`.
- **Patch 20** (AMD SKINIT `STGI` / `AP_BOOT_SKINIT` interaction): Verified in Xen `r44` (`xen/arch/x86/cpu/common.c:825-846`) that `skinit_enable_intr()` already handles `VM_CR_INIT_REDIRECTION`, sets `ap_boot_method = AP_BOOT_SKINIT`, and executes `stgi`.
- **Patch 23** (`MAINTAINERS`): File list matches all 13 new files introduced by the series.

---

## Not Tested

No live Intel TXT or AMD SKINIT hardware was used, and no build or runtime execution of the applied patch series was performed. All findings are based strictly on static source-level review of `patches/00.patch`–`23.patch`, `replies/reply-01.txt`–`reply-09.txt`, and read-only cross-checks against `r44/xen/`.
