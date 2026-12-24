# Summary — TrenchBoot Secure Launch DRTM (Xen) v4 Review

Reviewed all 24 patch files (`00.patch`–`23.patch`) and all 9 existing `xen-devel` replies (`reply-01.txt`–`reply-09.txt`), cross-checked read-only against Xen `r44` (`r44/xen/`).

**Result:** 22 findings (**10 high, 8 mid, 2 low, 2 note**), none duplicating existing `xen-devel` review comments.

## Verdict for Qubes OS Anti-Evil-Maid (AEM)

**Not ready for AEM deployment in v4.** The series contains multiple verified DRTM/AEM bypasses and ring-0 memory safety defects:

1. **Legacy AEM PCR-17/18 bypass (`F01`, Patch 18):** `check_drtm_policy()` never validates `policy_entry[j].pcr` for `SLR_ET_MULTIBOOT2_MODULE` entries, `slaunch_measure_slrt()` omits `SLR_ENTRY_DRTM_POLICY`, and `slaunch_process_drtm_policy()` allows arbitrary non-module entries targeting PCR 17 — letting a tampered bootloader redirect malicious kernel/initrd measurements to an unused PCR while feeding clean copies into PCR 17.
2. **UEFI `xen.efi` unmeasured `.reloc` + `.bss` tail (`F02`, Patch 21):** `fixmlehdr.c` shifts `entry_point` by `XEN_IMG_OFFSET` (2 MiB) without shifting `mle_end`, leaving the last 2 MiB of `xen.efi` — including `.reloc` executed right after `SENTER` by `efi_arch_relocate_image()` — outside `[mle_start, mle_end)`.
3. **UEFI unmeasured dom0 `kextra` options (`F03`, Patch 21):** `setup.c` splits `bi->cmdline` at `" -- "` (`*kextra = '\0'`) before `slaunch_process_drtm_policy()` hashes `bi->cmdline`, omitting dom0 options from PCR 18 (and all PCRs when combined with `F02` or AMD SKINIT).
4. **TPM 2.0 SHA-384/SHA-512 constant `OneDigest` & untrusted SpecID bank selection (`F04`, Patches 04 & 14):** 64-bit `tpm2_hash_extend()` extends SHA-384/SHA-512 banks with constant `01 00 ...` instead of hashing data, and trusts the untrusted event log SpecID to select PCR banks (allowing bank omission or 0-digest no-op extend).
5. **Fail-open PCR extends (`F05`, Patches 13, 14, 18):** `slaunch_hash_extend()` ignores `tpm_hash_extend()` errors and still marks entries `SLR_POLICY_FLAG_MEASURED`.
6. **DMA protection & DMAR gaps (`F06`, Patches 10, 18, 20, 21, 22):** Modules, SLRT, event log, relocated modules, and all AMD SKINIT memory are never checked for DMA protection before `iommu_setup()`; VT-d parses the untrusted ACPI DMAR table instead of SINIT's TXT heap copy (`tboot_parse_dmar_table`).
7. **Early-boot memory safety & 64-bit absent-log crash (`F07`, Patches 06, 08, 09, 14, 18, 20, 22):** Stack buffer overflow (`evt_log->digestCount > 8`), 32-bit integer wraparounds, missing SLRT/TXT-heap/TPR size checks, and `__va(0) != NULL` dereferencing physical address `0` (IVT) in 64-bit mode whenever the event log is absent.
8. **Legacy BIOS real-mode execution (`F08`, Patches 07, 09, 20):** `.Lslaunch_proto` never sets `skip_realmode = 1` (resets TXT unless `no-real-mode` is passed; executes untrusted BIOS real-mode interrupts after AMD SKINIT).
9. **Dom0 access to TXT Private Space & TPM Locality 2 (`F09`, Patch 11):** TXT regions are marked `E820_RESERVED` (not `E820_UNUSABLE`), and TXT Private Space / Locality 2 are never closed or denied to dom0.
10. **EFI validation & pre-measurement use (`F10`, Patches 18 & 21):** `start_xen_from_efi()` silently skips TXT/DMA checks if `SLR_ENTRY_INTEL_INFO` is absent and never binds `efi.slr` to `os_mle->slrt`; `cmdline_parse()` (`efi=rs`) and `early_microcode_init()` execute before `slaunch_process_drtm_policy()`.

Additional mid/low defects cover CRB `activeLocality` and RO register handling (`F11`), TPM driver `o_size`/locality leaks (`F12`), permanent WB MMIO mapping in `slaunch_map_l2()` (`F13`), wrong GDT limit extraction `trampoline_gdt[0] >> 32` & unimplemented `GETSEC[WAKEUP]` capability bit (`F14`), missing S4/`kexec`/`GETSEC[SEXIT]` handling (`F15`), `txt_restore_mtrrs()` `vcnt > 32` OOB and unsafe `wrmsr()` (`F16`), E820 `BUG_ON` crashes (`F17`), TPR `DTPR` cross-check (`F18`), and build/Kconfig/minor asm bugs (`F19`–`F20`).

Not tested: no live TXT/SKINIT hardware or build run of the applied series. See `FINDINGS.md` for full code citations, triggers, fix directions, and already-raised `xen-devel` points.
