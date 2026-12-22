# Verification Gate Results — `XEN-DEVEL-GATES2-20261222`

Internal diagnostic verification report closing the four remaining non-security `xen-devel` verification gates from `R/XEN-DEVEL-PLAN-FIX2-SOL/REPORTS.md` (`N10`, `N17`, `N4`, `N16`) on `aws` (`xenlab`, host KSM=`0`, dom0 KSM=`0`, QEMU `mem-merge=off`). No upstream fix patches, public prose, GitHub actions, Matrix posts, or mails were created.

## Summary Table

| Gate | Target (`REPORTS.md`) | Verdict | Evidence Tier | KSM | Primary Logs |
|---|---|---|---|---|---|
| **N10** | `xenconsoled`: shared `static log_time_guest_needts` across all guest logs (`tools/console/daemon/io.c:73,348-351`) | **VERIFIED** | Live unmodified `xen44 release` (`xenconsoled --timestamp=guest` and stock `--timestamp=all`) with two PV64 XTF guests printing interleaved partial/full lines + single-guest full-line baseline | `0` | `logs/N10-xenconsoled-timestamp.log` |
| **N17** | `x86/HVM`: `hvm_set_mem_pinned_cacheattr()` flushes despite `rc < 0` (`xen/arch/x86/hvm/mtrr.c:659-696`) | **VERIFIED** | Live `xen44 debug` with read-only diagnostic counters/`printk` (zero logic changes) on both default Xeon (`selfsnoop=1`) and QEMU `-cpu host,-ss,+invtsc` (`selfsnoop=0`, real `flush_all(FLUSH_CACHE_EVICT)`) + valid pin baseline + early-return controls | `0` | `logs/N17-mtrr-flush-noss.log`, `logs/N17-mtrr-flush-default.log` |
| **N4** | `AMD/IOMMU`: `update_intremap_entry_from_msi_msg()` passes raw `bdf` to `alloc_intremap_entry()` (`xen/drivers/passthrough/amd/iommu_intr.c:457,703-706`) | **VERIFIED** | Live unmodified `xen44 release` (`FATAL PAGE FAULT` in ring 0) and `xen44 debug` (`Assertion 'va >= XEN_VIRT_START' failed`) with stock QEMU `amd-iommu,intremap=on` + `pcie-pci-bridge` + conventional PCI/PCIe device (`bdf=0x0108 != req_id=0x0100`) + non-aliased normal-use control (`xl debug-keys V`); `amd_setup_hpet_msi()` lines 703–706 source-verified | `0` | `logs/N4-amdiommu-release-convpci.log`, `logs/N4-amdiommu-unmodified.log`, `logs/N4-amdiommu-serial.log`, `logs/N4-amdiommu-control.log` |
| **N16** | `x86/MSI-X`: `msix->pba.last` computed with `BITS_TO_LONGS()` instead of bytes (`xen/arch/x86/msi.c:846-848`) | **VERIFIED** | Live unmodified `xen44 debug` (PV dom0 RW `mmap`+write probe showing page 0 R/O-enforced vs trailing PBA page 1 writable with zero `Forcing read-only`) + read-only diagnostic `printk` (`in_mmio_ro(expected_last=0xfeb91)=0`) with stock QEMU `virtio-scsi-pci,vectors=255` + `vectors=4` control | `0` | `logs/N16-msix-pba-unmodified.log`, `logs/N16-msix-pba-diag.log` |

Shared lab host environment on `aws` (`xenlab`):
- Host: `xenlab`, `Intel(R) Xeon(R) 6527P` (48 logical CPUs), `Linux xenlab 6.8.0-155-generic #155-Ubuntu SMP PREEMPT_DYNAMIC Wed Dec  2 12:32:28 UTC 2026 x86_64`, host `boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`, host `/sys/kernel/mm/ksm/run = 0`.
- Host QEMU: `QEMU emulator version 8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.20)`, all VMs run with `-machine q35,accel=kvm,...,mem-merge=off`.
- Nested `xenlab` base image `xen44.qcow2` (SHA512 `78fc8a0fd36dd1abaf5d5319fa665cb21c7ac60141dcaaa7d0ea496e3f26d6d667fa7968b35e0361836481f7e69e9388bdd389bd11ac7c4a7921d5bab0e159f3`): Xen `4.22.0` (`RELEASE-4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`, tree `r44`), Debian 13 dom0 (`6.12.122+deb13-amd64`), `gcc (Debian 14.2.0-19) 14.2.0`, XTF `453490df6f65`, dom0 `/sys/kernel/mm/ksm/run = 0`.

---

## N10 — `xenconsoled`: one timestamp flag is shared by every guest log

- **Verdict:** `VERIFIED`
- **Source verified (`r44`):** `tools/console/daemon/io.c:73` (`static int log_time_guest_needts = 1;`) passed at lines 348–351 (`write_with_timestamp(con->log_fd, ..., &log_time_guest_needts)`) for every domain's console.
- **Versions & Environment:**
  - Unmodified `xen44 release` (`GATES2-n10`), `dom0_boot_id` `75656964-47d1-46f2-a5f2-aa5798aac079`, host KSM=`0`, dom0 KSM=`0`, QEMU `mem-merge=off`.
  - Unmodified `/usr/sbin/xenconsoled` (`42976` bytes, built from `r44`).
  - Tested in both explicit `--log=guest --timestamp=guest` mode and stock `xen44` `--log=all --replace-escape --timestamp=all` mode.
- **Exact Commands:**
  ```bash
  xenlab start GATES2-n10 xen44 release
  xenlab copy GATES2-n10 scripts/n10-a /opt/xtf/tests/
  xenlab copy GATES2-n10 scripts/n10-b /opt/xtf/tests/
  xenlab copy GATES2-n10 scripts/n10_run_inside.sh /root/n10_run_inside.sh
  xenlab ssh GATES2-n10 'bash /root/n10_run_inside.sh' < /dev/null | tee logs/N10-xenconsoled-timestamp.log
  ```
  Inside `n10_run_inside.sh`:
  1. Single-guest baseline (`gates2-n10-base`, PV64 XTF `n10-b` printing complete newline-terminated lines).
  2. Two-guest interleaved repro: `gates2-n10-a` (PV64 XTF `n10-a`) prints `"GUEST_A_PART1 "` with no trailing `\n` (verified EOF byte `0x20`, clearing shared `log_time_guest_needts` to `0`) and blocks reading its console ring; `gates2-n10-b` (PV64 XTF `n10-b`) starts and prints complete lines (ending in `\n`, setting shared `log_time_guest_needts` back to `1`); dom0 then writes `'G'` to `gates2-n10-a`'s console tty so Guest A prints `"GUEST_A_PART2\n"`.
- **Decisive Verbatim Lines (`logs/N10-xenconsoled-timestamp.log`):**
  ```text
  SCENARIO: explicit --log=guest --timestamp=guest
  xenconsoled_ps:    1824 /usr/sbin/xenconsoled -i --log=guest --log-dir=/var/log/xen/console --timestamp=guest
  --- [1] Normal-use single-guest full-line baseline (gates2-n10-base) ---
  >>> VERBATIM /var/log/xen/console/guest-gates2-n10-base.log <<<
       1	[2026-12-22 13:38:54] Logfile Opened
       2	[2026-12-22 13:38:54] --- Xen Test Framework ---
       3	[2026-12-22 13:38:54] Environment: PV 64bit (Long mode 4 levels)
       4	[2026-12-22 13:38:54] N10 Guest B full-line timestamp test
       5	[2026-12-22 13:38:54] GUEST_B_LINE1
       6	[2026-12-22 13:38:54] GUEST_B_LINE2
       7	[2026-12-22 13:38:54] Test result: SUCCESS
  --- [2] Two-guest interleaved partial-line repro (gates2-n10-a + gates2-n10-b) ---
  [EOF-no-newline-check] last byte hex:  20
  >>> VERBATIM /var/log/xen/console/guest-gates2-n10-b.log <<<
       1	Logfile Opened
       2	[2026-12-22 13:38:54] --- Xen Test Framework ---
       ...
  >>> VERBATIM /var/log/xen/console/guest-gates2-n10-a.log <<<
       1	[2026-12-22 13:38:54] Logfile Opened
       ...
       5	[2026-12-22 13:38:54] GUEST_A_PART1 [2026-12-22 13:38:54] GUEST_A_PART2
       6	[2026-12-22 13:38:54] Test result: SUCCESS
  ```
  Both corruption directions occurred in the same run (and identically under stock `--log=all --replace-escape --timestamp=all`):
  - **Dropped timestamp on Guest B:** line 1 of `guest-gates2-n10-b.log` lost its leading timestamp (`Logfile Opened` instead of `[2026-12-22 13:38:54] Logfile Opened`) because Guest A's partial line left `log_time_guest_needts = 0`.
  - **Spurious mid-line timestamp on Guest A:** line 5 of `guest-gates2-n10-a.log` became `[2026-12-22 13:38:54] GUEST_A_PART1 [2026-12-22 13:38:54] GUEST_A_PART2` because Guest B's newline reset `log_time_guest_needts = 1` before Guest A finished its line.
- **Normal-Use Control:** Single-guest full-line baseline (`guest-gates2-n10-base.log`) prefixed every line (lines 1–7) with a single leading timestamp and no mid-line timestamps in both `--timestamp=guest` and `--timestamp=all` modes.
- **Artifacts:** `logs/N10-xenconsoled-timestamp.log`, `scripts/n10-a/`, `scripts/n10-b/`, `scripts/n10_run_inside.sh`.

---

## N17 — `x86/HVM`: a failed pinned cache-attribute request still flushes all caches

- **Verdict:** `VERIFIED`
- **Source verified (`r44`):** `xen/arch/x86/hvm/mtrr.c:580-696` (`hvm_set_mem_pinned_cacheattr()`). Early checks (`!is_hvm_domain`, `gfn_end < gfn_start`, `-ENOENT` on delete, `-EPERM`, unknown `type`) return directly before `finish:`. Once past the `switch (type)` (which sets `flush = true` for `UC`/`UCM`/`WC` at line 633), post-lock failures (`-EBUSY` on overlapping range at line 661, `-ENOSPC` at 64-range cap at line 670, `-ENOMEM` at line 672) fall through to `finish:` (lines 689–695) and unconditionally call `memory_type_changed(d)` (when `flush == true`) or `p2m_memory_type_changed(d)` (when `flush == false`) before returning `rc < 0`.
- **Diagnostic Disclosure:** Read-only counters and `printk` lines (`N17_DIAG:`) were added in `xen/arch/x86/hvm/mtrr.c` via `scripts/n17_apply_diag.py` with zero changes to control flow, locking, or flush logic.
- **Versions & Environment:**
  - **Run A (default Xeon 6527P, `selfsnoop=1`):** `xen44 debug` (`GATES2-n17`), `dom0_boot_id` `4fc93c52-6e58-40c9-955d-b591a63fdd42`, host KSM=`0`, dom0 KSM=`0`, QEMU `mem-merge=off`. Note: Xen enables `X86_FEATURE_XEN_SELFSNOOP` on Xeon 6527P (`xen/arch/x86/cpu/intel.c:104`), so `memory_type_changed()` executes `p2m_memory_type_changed()` (flushing P2M/EPT memory types) while skipping `flush_all(FLUSH_CACHE_EVICT)`.
  - **Run B (non-selfsnoop CPU model, `selfsnoop=0`):** `xen44 debug` booted on stock QEMU 8.2.2 with `-cpu host,-ss,+invtsc` and `mem-merge=off` (`scripts/run_n17_noss.sh`, matching CPUs without self-snoop such as AMD hosts), `dom0_boot_id` `c29b80d8-7dab-4d50-82de-f569c1f50404`, host KSM=`0`, dom0 KSM=`0`. Here `!boot_cpu_has(X86_FEATURE_XEN_SELFSNOOP)` holds, so `memory_type_changed()` reaches `flush_all(FLUSH_CACHE_EVICT)` (`WBINVD` IPI across all pCPUs).
- **Exact Commands:**
  ```bash
  # Default Xeon (selfsnoop=1): GATES2-n17 with scripts/n17_apply_diag.py + scripts/n17_repro.c -> logs/N17-mtrr-flush-default.log
  # Non-selfsnoop (-cpu host,-ss,+invtsc -> selfsnoop=0):
  bash scripts/run_n17_noss.sh   # writes logs/N17-mtrr-flush-noss.log
  ```
  Inside dom0, `n17_repro <domid>` grants ioport `0x80` permission to a running HVM64 XTF guest (`n17-hvm-wait`, enabling `cache_flush_permitted(d)`) and exercises: (1) valid UC pin, WB update, and delete; (2) early-return error controls (`type=99`, `end < start`, delete missing range); (3) overlapping range failures (`-EBUSY`) for UC and WB; and (4) filling the 64-range limit followed by failing 65th-range UC pins (`-ENOSPC`).
- **Decisive Verbatim Lines (`logs/N17-mtrr-flush-noss.log`, `selfsnoop=0`):**
  ```text
  --- [1] Normal-use valid pin baseline ---
  CALL valid_pin_UC                           range=[0x100,0x101] type=0 -> rc=0 errno=0 (Success)
  CALL valid_update_WB                        range=[0x100,0x101] type=6 -> rc=0 errno=0 (Success)
  CALL valid_delete_existing                  range=[0x100,0x101] type=4294967295 -> rc=0 errno=0 (Success)

  --- [2] Control early-return failures (must NOT hit finish:) ---
  CALL ctrl_invalid_type_99                   range=[0x100,0x101] type=99 -> rc=-1 errno=22 (Invalid argument)
  CALL ctrl_bad_range_end_lt_start            range=[0x105,0x101] type=0 -> rc=-1 errno=22 (Invalid argument)
  CALL ctrl_delete_missing_ENOENT             range=[0x999,0x999] type=4294967295 -> rc=-1 errno=2 (No such file or directory)

  --- [3] Failing overlapping pin (-EBUSY) with UC (flush=1) & WB (flush=0) ---
  CALL setup_range_0x200_0x202_UC             range=[0x200,0x202] type=0 -> rc=0 errno=0 (Success)
  CALL FAIL_overlap_EBUSY_UC_1                range=[0x201,0x203] type=0 -> rc=-1 errno=16 (Device or resource busy)
  CALL FAIL_overlap_EBUSY_UC_2                range=[0x201,0x203] type=0 -> rc=-1 errno=16 (Device or resource busy)
  CALL FAIL_overlap_EBUSY_WB_1                range=[0x201,0x203] type=6 -> rc=-1 errno=16 (Device or resource busy)

  --- [4] Fill pinned ranges up to 64, then trigger -ENOSPC with UC (flush=1) ---
  Hit 64-range cap after adding 62 WB ranges (pre-existing ranges: 1)
  CALL FAIL_65th_range_ENOSPC_UC_1            range=[0x500,0x500] type=0 -> rc=-1 errno=28 (No space left on device)
  CALL FAIL_65th_range_ENOSPC_UC_2            range=[0x502,0x502] type=0 -> rc=-1 errno=28 (No space left on device)

  (XEN) [   11.245152] N17_DIAG: finish dom=d1 range=[0x201,0x203] type=0 rc=-16 flush=1 selfsnoop=0 finish_total=6 finish_fail=1
  (XEN) [   11.247130] N17_DIAG: memory_type_changed(d1) entered rc=-16 mtc_total=4 cfp=1 cf=1 selfsnoop=0
  (XEN) [   11.248768] N17_DIAG: flush_all(FLUSH_CACHE_EVICT) EXECUTING dom=d1 rc=-16 wbinvd_total=4
  (XEN) [   11.250700] N17_DIAG: finish dom=d1 range=[0x201,0x203] type=0 rc=-16 flush=1 selfsnoop=0 finish_total=7 finish_fail=2
  (XEN) [   11.252698] N17_DIAG: memory_type_changed(d1) entered rc=-16 mtc_total=5 cfp=1 cf=1 selfsnoop=0
  (XEN) [   11.254347] N17_DIAG: flush_all(FLUSH_CACHE_EVICT) EXECUTING dom=d1 rc=-16 wbinvd_total=5
  (XEN) [   11.256171] N17_DIAG: finish dom=d1 range=[0x201,0x203] type=6 rc=-16 flush=0 selfsnoop=0 finish_total=8 finish_fail=3
  (XEN) [   11.258726] N17_DIAG: p2m_memory_type_changed(d1) direct (flush=0) rc=-16 ret=1
  (XEN) [   11.482659] N17_DIAG: finish dom=d1 range=[0x500,0x500] type=0 rc=-28 flush=1 selfsnoop=0 finish_total=72 finish_fail=5
  (XEN) [   11.484658] N17_DIAG: memory_type_changed(d1) entered rc=-28 mtc_total=6 cfp=1 cf=1 selfsnoop=0
  (XEN) [   11.486325] N17_DIAG: flush_all(FLUSH_CACHE_EVICT) EXECUTING dom=d1 rc=-28 wbinvd_total=6
  (XEN) [   11.488067] N17_DIAG: finish dom=d1 range=[0x502,0x502] type=0 rc=-28 flush=1 selfsnoop=0 finish_total=73 finish_fail=6
  (XEN) [   11.490278] N17_DIAG: memory_type_changed(d1) entered rc=-28 mtc_total=7 cfp=1 cf=1 selfsnoop=0
  (XEN) [   11.491943] N17_DIAG: flush_all(FLUSH_CACHE_EVICT) EXECUTING dom=d1 rc=-28 wbinvd_total=7
  total N17_DIAG finish lines with rc<0: 6
  total N17_DIAG memory_type_changed entered with rc<0: 4
  total N17_DIAG flush_all(FLUSH_CACHE_EVICT) with rc<0: 4
  total N17_DIAG flush_all(FLUSH_CACHE_EVICT) with rc=0 (normal baseline): 3
  ```
  On default Xeon (`selfsnoop=1`, `logs/N17-mtrr-flush-default.log`), the same 6 post-switch failures (`rc=-16`, `rc=-28`) still reached `finish:`, invoking `memory_type_changed()` 4 times (calling `p2m_memory_type_changed()`) and direct `p2m_memory_type_changed()` 2 times (`ret=1`).
- **Normal-Use Control & Caveat for Downstream Writers:**
  - Normal-use valid pins (`valid_pin_UC`, `valid_update_WB`, `valid_delete_existing`) succeeded cleanly with expected flushes only (`wbinvd_total=1..3` on `rc=0`).
  - Early-return errors (`type=99` -> `-EINVAL`, `gfn_end < gfn_start` -> `-EINVAL`, delete missing -> `-ENOENT`) did **not** hit `finish:` and caused **0** flushes. Downstream `xen-devel` mail text must cite `-EBUSY` (overlapping range), `-ENOSPC` (>64 ranges), or `-ENOMEM` as the failing requests that trigger the bug — not invalid `type` or inverted `[start, end]`.
- **Artifacts:** `logs/N17-mtrr-flush-noss.log`, `logs/N17-mtrr-flush-default.log`, `scripts/n17_apply_diag.py`, `scripts/n17_repro.c`, `scripts/n17-hvm-wait/`, `scripts/run_n17_noss.sh`.

---

## N4 — `AMD/IOMMU`: MSI and HPET IRTEs are allocated under the raw BDF, not the requestor ID

- **Verdict:** `VERIFIED`
- **Source verified (`r44`):** `xen/drivers/passthrough/amd/iommu_intr.c`:
  - `update_intremap_entry_from_msi_msg()` computes `req_id = get_dma_requestor_id(iommu->sbdf.seg, bdf)` (line 422), locks `get_intremap_lock(..., req_id)` (line 425), frees/reads with `req_id` (lines 431, 467), **but passes raw `bdf` to `alloc_intremap_entry(iommu, bdf, nr)` at line 457**.
  - `amd_setup_hpet_msi()` passes raw `hpet_sbdf.sbdf.bdf` to `get_intremap_lock()` (line 703) and `alloc_intremap_entry()` (line 706) instead of `get_dma_requestor_id()` (source-verified; QEMU's ACPI IVRS generator does not emit an IVHD HPET special entry).
  - For an aliased device behind a PCIe-to-PCI bridge, `add_ivrs_mapping_entry()` (`iommu_acpi.c:66-107`) sets `ivrs_mappings[bdf].dte_requestor_id = alias_id` and allocates `intremap_table` and `intremap_inuse` ONLY under `ivrs_mappings[alias_id]`, leaving `ivrs_mappings[bdf].intremap_table == NULL` and `ivrs_mappings[bdf].intremap_inuse == NULL`. Consequently, `alloc_intremap_entry(iommu, bdf, nr)` dereferences `NULL` in `intremap_table_entries(ivrs_mappings[bdf].intremap_table, iommu)` -> `virt_to_page(NULL)` on **both debug and release builds**.
- **Versions & Environment:**
  - **100% unmodified `xen44 release` (`debug=n`) and `xen44 debug` (`debug=y`)**, zero diagnostic edits, booted on stock QEMU 8.2.2 with `-machine q35,accel=kvm,kernel-irqchip=split,mem-merge=off -device amd-iommu,intremap=on` and Xen `iommu=debug,intremap=on`, host KSM=`0`, dom0 KSM=`0`.
- **Exact Commands:**
  ```bash
  # Run 1 (debug=y): unmodified xen44 debug with pcie-pci-bridge (00:05.0), control e1000e (00:06.0), aliased e1000e (01:01.0)
  bash scripts/run_n4_amdiommu.sh           # writes logs/N4-amdiommu-unmodified.log, logs/N4-amdiommu-serial.log

  # Run 2 (debug=n release) + Run 3 (normal-use non-aliased control):
  #   - rel-convpci: unmodified xen44 release with pcie-pci-bridge (00:05.0) + conventional PCI virtio-scsi-pci,disable-modern=on (01:01.0)
  #   - ctrl-noalias: unmodified xen44 debug with virtio-scsi-pci directly on pcie.0 (00:06.0, no alias)
  bash scripts/run_n4_release_and_ctrl.sh   # writes logs/N4-amdiommu-release-convpci.log, logs/N4-amdiommu-control.log
  ```
- **Decisive Verbatim Lines:**
  - **Unmodified `xen44 release` (`debug=n`), conventional PCI endpoint `0000:01:01.0` behind `pcie-pci-bridge` (`logs/N4-amdiommu-release-convpci.log`):**
    ```text
    (XEN) [000000020a07eaec] AMD-Vi: IVHD Device Entry: type 0x43 id 0x100 flags 0
    (XEN) [000000020a35903c] AMD-Vi:  Dev_Id Range: 0x100 -> 0x1ff alias 0x100
    (XEN) [    0.287096] AMD-Vi: IOMMU 0 Enabled.
    [    0.656286] pci 0000:01:01.0: [1af4:1004] type 00 class 0x010000 conventional PCI endpoint
    [    1.414324] virtio_scsi virtio3: 4/0/0 default/read/poll queues
    (XEN) [    2.914229] ----[ Xen-4.22.0  x86_64  debug=n  Not tainted ]----
    (XEN) [    2.915712] RIP:    e008:[<ffff82d04027518d>] iommu_intr.c#alloc_intremap_entry+0x7d/0x15e
    (XEN) [    2.918159] rax: 000000fa607ec000   rbx: 0000000000000108   rcx: 00000000ffff0000
    (XEN) [    2.919423] rdx: ffff82e000000000   rsi: 0000000000000108   rdi: 0000000000000000
    (XEN) [    2.925760] cr3: 0000000202981000   cr2: ffff83da607ec018
    (XEN) [    2.958513] Xen call trace:
    (XEN) [    2.959038]    [<ffff82d04027518d>] R iommu_intr.c#alloc_intremap_entry+0x7d/0x15e
    (XEN) [    2.960324]    [<ffff82d0402758da>] S amd_iommu_msi_msg_update_ire+0x17a/0x61c
    (XEN) [    2.973809] Panic on CPU 3:
    (XEN) [    2.974332] FATAL PAGE FAULT
    (XEN) [    2.974872] [error_code=0000]
    (XEN) [    2.975422] Faulting linear address: ffff83da607ec018
    ```
    Register state confirms `rbx = rsi = 0x0108` (raw `bdf` of `01:01.0`), `rdi = 0` (`ivrs_mappings[0x0108].intremap_table == NULL`), causing `virt_to_page(NULL)` to fault at `0xffff83da607ec018`.
  - **Unmodified `xen44 debug` (`debug=y`), control `e1000e 0000:00:06.0` + aliased `e1000e 0000:01:01.0` (`logs/N4-amdiommu-unmodified.log`):**
    ```text
    [    1.583059] e1000e 0000:00:06.0 eth0: (PCI Express:2.5GT/s:Width x1) 52:54:00:12:34:56
    [    1.589110] e1000e 0000:01:01.0: Interrupt Throttling Rate (ints/sec) set to dynamic conservative mode
    (XEN) [    2.961208] Assertion 'va >= XEN_VIRT_START' failed at /usr/src/xen-4.22.0/xen/arch/x86/include/asm/mm.h:345
    (XEN) [    2.964383] RIP:    e008:[<ffff82d04026df16>] amd_iommu_intremap_table_order+0x83/0x95
    (XEN) [    2.968055] rdx: ffff82d03fffffff   rsi: ffff830278e73810   rdi: 0000000000000000
    (XEN) [    2.971863] r12: 0000000000000108   r13: 0000000000000001   r14: 0000000000000000
    (XEN) [    2.973135] r15: 0000000000000100
    (XEN) [    3.007710]    [<ffff82d04026df16>] R amd_iommu_intremap_table_order+0x83/0x95
    (XEN) [    3.008951]    [<ffff82d04026df63>] S iommu_intr.c#alloc_intremap_entry+0x3b/0xe8
    (XEN) [    3.010233]    [<ffff82d04026e2d5>] F iommu_intr.c#update_intremap_entry_from_msi_msg+0xdc/0x356
    (XEN) [    3.011710]    [<ffff82d04026ea1a>] F amd_iommu_msi_msg_update_ire+0xc9/0x1cc
    ```
    Register state confirms `r12 = 0x0108` (`bdf`), `r15 = 0x0100` (`req_id`), and `rdi = 0x0` (`NULL` `intremap_table` passed from `alloc_intremap_entry`).
- **Normal-Use Control (`logs/N4-amdiommu-control.log`):**
  - Same `xen44 debug` with `-device amd-iommu,intremap=on` and `-device virtio-scsi-pci,id=n4ctrl,bus=pcie.0,addr=06.0` (no bridge alias, `bdf == req_id == 0x0030`) booted cleanly to SSH (`dom0_boot_id` `c2a12d60-f713-437c-86e4-223425d1b32f`, `dom0_ksm_run=0`), `AMD-Vi: IOMMU 0 Enabled.`, and `xl debug-keys V` confirmed active per-device IRTEs for `0000:00:03.0`, `0000:00:04.0`, `0000:00:05.0`, `0000:00:06.0` (`IRTE[000..006]`), `0000:00:14.0`, and `0000:00:1f.2`.
- **Artifacts:** `logs/N4-amdiommu-release-convpci.log`, `logs/N4-amdiommu-unmodified.log`, `logs/N4-amdiommu-serial.log`, `logs/N4-amdiommu-control.log`, `scripts/run_n4_amdiommu.sh`, `scripts/run_n4_release_and_ctrl.sh`.

---

## N16 — `x86/MSI-X`: the PBA end is computed in longs, not bytes

- **Verdict:** `VERIFIED`
- **Source verified (`r44`):** `xen/arch/x86/msi.c:846-848`:
  ```c
  msix->pba.first = PFN_DOWN(pba_paddr);
  msix->pba.last = PFN_DOWN(pba_paddr +
                            BITS_TO_LONGS(msix->nr_entries) - 1);
  ```
  `BITS_TO_LONGS(msix->nr_entries)` is a count of `unsigned long` words (8 bytes each on x86_64), not bytes. Adding it directly to byte address `pba_paddr` without `* sizeof(unsigned long)` under-computes `msix->pba.last` whenever the PBA crosses a 4 KiB page boundary, causing `rangeset_add_range(mmio_ro_ranges, msix->pba.first, msix->pba.last)` (lines 947–948) to omit the trailing PBA page(s).
- **QEMU Device Topology (100% stock QEMU 8.2.2, no custom stub):**
  - Target device: `-device virtio-scsi-pci,id=scsi255,vectors=255,addr=06.0`. QEMU's `msix_init_exclusive_bar()` places the 255-entry MSI-X vector table at `BAR1 + 0x0000..0x0FEF` (`255 * 16 = 4080` bytes) and the 32-byte PBA (`BITS_TO_LONGS(255) * 8 = 4 * 8 = 32` bytes) at `BAR1 + 0x0FF0..0x100F` inside an 8 KiB BAR1 (`0xfeb90000..0xfeb91fff`), crossing the 4 KiB page boundary between `MFN 0xfeb90` (bytes `0..15`) and `MFN 0xfeb91` (bytes `16..31`).
  - Normal-use control: `-device virtio-scsi-pci,id=scsi4,vectors=4,addr=07.0` (4 KiB BAR1 at `0xfeb96000`, PBA at `0x0800..0x0807`, entirely within `MFN 0xfeb96`).
- **Exact Commands:**
  ```bash
  bash scripts/run_n16_msix.sh
  # Part 1 (unmodified xen44 debug): logs/N16-msix-pba-unmodified.log
  # Part 2 (read-only N16_DIAG printk via scripts/n16_apply_diag.py): logs/N16-msix-pba-diag.log
  ```
- **Decisive Verbatim Lines:**
  - **Part 1 — 100% unmodified `xen44 debug` (`dom0_boot_id` `94709bfd-22ae-419d-8dbe-53b091d758f9`, `dom0_ksm_run=0`, `logs/N16-msix-pba-unmodified.log`):**
    ```text
    00:06.0 SCSI storage controller: Red Hat, Inc. Virtio SCSI (prog-if 00 [Vendor specific])
    	Region 1: Memory at feb90000 (32-bit, non-prefetchable) [size=8K]
    	Capabilities: [98] MSI-X: Enable+ Count=255 Masked-
    		Vector table: BAR=1 offset=00000000
    		PBA: BAR=1 offset=00000ff0
    	Kernel driver in use: virtio-pci
    --- [A] 00:06.0 page 0 (BAR1+0x0000, MFN feb90: Table + PBA bytes 0..15) ---
    PROBE page0        offset=0x0 mmap_RW=OK read=0xfee00000
    PROBE page0        offset=0x0 write=BLOCKED_BY_RO_ENFORCEMENT (child terminated by sig=14)
    Xen dmesg count of Forcing read-only on page 0: 215
    (XEN) [   10.617306] d0: Forcing read-only access to MFN feb90
    --- [B] 00:06.0 page 0 + page 1 (page 1 = BAR1+0x1000, MFN feb91: trailing PBA bytes 16..31) ---
    PYTHON_PAGE1_PROBE offset=0x1000 mmap_RW=OK read=0x00000000 write=SUCCEEDED_IMMEDIATELY
    Xen dmesg lines after RW mmap+write on 00:06.0 page 1 (trailing PBA page):
    (NONE - MFN is NOT in mmio_ro_ranges!)
    --- [C] 00:07.0 (vectors=4 control, BAR1=4096 B, PBA=0x0800..0x0807 on page 0) ---
    PROBE page0        offset=0x0 mmap_RW=OK read=0xfee00000
    PROBE page0        offset=0x0 write=BLOCKED_BY_RO_ENFORCEMENT (child terminated by sig=14)
    Xen dmesg count of Forcing read-only on 00:07.0 page 0: 207
    (XEN) [   10.926229] d0: Forcing read-only access to MFN feb96
    ```
  - **Part 2 — Read-only diagnostic `xen44 debug` (`dom0_boot_id` `4a71aa0d-3258-4b80-9a81-85c3572a9aa4`, `dom0_ksm_run=0`, `logs/N16-msix-pba-diag.log`, zero logic changes):**
    ```text
    (XEN) [    2.624821] N16_DIAG: dev=0000:00:06.0 nr_entries=255 pba_paddr=0xfeb90ff0 BITS_TO_LONGS=4 actual_bytes=32 table=[0xfeb90,0xfeb90] buggy_pba=[0xfeb90,0xfeb90] expected_pba=[0xfeb90,0xfeb91] mismatch=1
    (XEN) [    2.628045] N16_DIAG: post-add dev=0000:00:06.0 in_mmio_ro(pba.first=0xfeb90)=1 in_mmio_ro(pba.last=0xfeb90)=1 in_mmio_ro(expected_last=0xfeb91)=0
    (XEN) [    2.638493] N16_DIAG: dev=0000:00:07.0 nr_entries=4 pba_paddr=0xfeb96800 BITS_TO_LONGS=1 actual_bytes=8 table=[0xfeb96,0xfeb96] buggy_pba=[0xfeb96,0xfeb96] expected_pba=[0xfeb96,0xfeb96] mismatch=0
    (XEN) [    2.641874] N16_DIAG: post-add dev=0000:00:07.0 in_mmio_ro(pba.first=0xfeb96)=1 in_mmio_ro(pba.last=0xfeb96)=1 in_mmio_ro(expected_last=0xfeb96)=1
    ```
- **Normal-Use Control:** `00:07.0` (`vectors=4`, single-page BAR1 `0xfeb96000`) and all built-in virtio devices (`00:02.0`, `00:03.0`, `00:04.0`) had `mismatch=0`, `in_mmio_ro(expected_last)=1`, and enforced R/O protection on RW `mmap`+write (`d0: Forcing read-only access to MFN feb96`).
- **Artifacts:** `logs/N16-msix-pba-unmodified.log`, `logs/N16-msix-pba-diag.log`, `scripts/n16_apply_diag.py`, `scripts/n16_mmap_probe.c`, `scripts/run_n16_msix.sh`.

---

## Cleanup Verification

- All `xenlab` VMs started by this lane (`GATES2-n10`, `GATES2-n17`, `GATES2-n17-noss`) were stopped and their overlays deleted via `xenlab stop`.
- All throwaway QEMU VMs and overlays under `/var/tmp/GATES2-*` (for `N17 -ss`, `N4`, and `N16`) were stopped and deleted.
- Final check on `aws`: `xenlab list --running` reports `running 0/8; MemAvailable 114 GB; 784 GB free disk; ksm/run 0`, `ps -ef | grep -E 'qemu-system|GATES2'` returns empty, and `/var/tmp/GATES2*` does not exist.
