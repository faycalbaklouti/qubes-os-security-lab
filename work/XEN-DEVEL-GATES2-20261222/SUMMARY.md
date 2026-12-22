# Lane Summary — `XEN-DEVEL-GATES2-20261222`

Closed all four remaining non-security `xen-devel` verification gates (`N10`, `N17`, `N4`, `N16`) from `R/XEN-DEVEL-PLAN-FIX2-SOL/REPORTS.md` on `aws` (`xenlab`, host `boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`, host KSM=`0`, dom0 KSM=`0`, QEMU `mem-merge=off`). No upstream fix patches, public prose, GitHub actions, Matrix posts, or emails were created or queued.

## Outcomes (4 verified, 0 not-reproduced, 0 blocked)

| Gate | Verdict | Key Verified Result | Key Caveat / Note for Downstream Writers |
|---|---|---|---|
| **N10** | `VERIFIED` | Live unmodified `xen44 release` (`xenconsoled --log=guest --timestamp=guest` and stock `--log=all --replace-escape --timestamp=all`) with two PV64 XTF guests (`n10-a` printing `"GUEST_A_PART1 "` without `\n`, `n10-b` printing full lines, then `n10-a` finishing `"GUEST_A_PART2\n"`) reproduced both failure directions: `guest-gates2-n10-b.log` dropped its line 1 timestamp (`Logfile Opened`), and `guest-gates2-n10-a.log` injected a spurious mid-line timestamp (`[ts] GUEST_A_PART1 [ts] GUEST_A_PART2`). Normal-use single-guest baseline prefixed all 7 lines cleanly. | Reproduces identically on both `--timestamp=guest` and stock `--timestamp=all` (`log_time_guest_needts` at `tools/console/daemon/io.c:73`). |
| **N17** | `VERIFIED` | Live `xen44 debug` with read-only diagnostic counters/`printk` (`scripts/n17_apply_diag.py`, zero logic changes) confirmed 6/6 post-switch failing pin requests (`-EBUSY` overlapping ranges and `-ENOSPC` >64-range cap) reached `finish:` with `rc < 0`, executing `flush_all(FLUSH_CACHE_EVICT)` 4 times on `rc=-16`/`rc=-28` when booted with `-cpu host,-ss,+invtsc` (`selfsnoop=0`) and `memory_type_changed()` / `p2m_memory_type_changed()` on default Xeon (`selfsnoop=1`). Normal-use valid pin/update/delete baseline worked cleanly; early-return errors returned before `finish:` with 0 flushes. | Important for `xen-devel` reproducer text: invalid `type` (`-EINVAL` line 642), inverted `[start, end]` (`-EINVAL` line 592), and missing delete (`-ENOENT` line 625) return early and do **not** hit `finish:`. Only `-EBUSY` (overlapping range), `-ENOSPC` (>64 ranges), and `-ENOMEM` fall through to `finish:` with `rc < 0`. Also note that `flush_all(FLUSH_CACHE_EVICT)` runs when `!X86_FEATURE_XEN_SELFSNOOP` (e.g. AMD CPUs or `-cpu host,-ss`) or non-snooping IOMMU; on self-snoop Intel CPUs the call still runs `p2m_memory_type_changed()`. |
| **N4** | `VERIFIED` | Live **unmodified** `xen44 release` (`debug=n`) and `xen44 debug` (`debug=y`) with stock QEMU 8.2.2 `-device amd-iommu,intremap=on` + `-device pcie-pci-bridge` + PCI device behind bridge (`0000:01:01.0`, `bdf=0x0108`, IVHD alias `req_id=0x0100`) reproduced an immediate Xen hypervisor crash when dom0 enabled MSI-X: `FATAL PAGE FAULT` at `0xffff83da607ec018` in `alloc_intremap_entry+0x7d/0x15e` on `release` (conventional PCI `virtio-scsi-pci,disable-modern=on`), and `Assertion 'va >= XEN_VIRT_START' failed` in `amd_iommu_intremap_table_order <- alloc_intremap_entry <- update_intremap_entry_from_msi_msg` (`r12=0x0108`, `r15=0x0100`, `rdi=0`) on `debug`. Non-aliased control (`0000:00:06.0` on `pcie.0`, `bdf == req_id`) booted cleanly to SSH and showed working per-device IRTEs in `xl debug-keys V`. | `update_intremap_entry_from_msi_msg()` (line 457) is verified live on unmodified release and debug builds (crashing immediately because `ivrs_mappings[bdf].intremap_table == NULL` for aliased devices). `amd_setup_hpet_msi()` (lines 703–706) has the identical raw-BDF bug and is source-verified (QEMU's ACPI IVRS builder does not emit an IVHD HPET special entry). |
| **N16** | `VERIFIED` | Live **unmodified** `xen44 debug` with stock QEMU 8.2.2 `virtio-scsi-pci,vectors=255` (`00:06.0`, 8 KiB BAR1 at `0xfeb90000`, PBA `0x0ff0..0x100f` crossing 4 KiB page boundary into `MFN 0xfeb91`) proved `MFN 0xfeb90` is R/O-enforced (`d0: Forcing read-only access to MFN feb90`, write blocked) whereas trailing PBA page `MFN 0xfeb91` accepted an immediate RW `mmap`+write with zero `Forcing read-only` warnings. Read-only `N16_DIAG` `printk` (`scripts/n16_apply_diag.py`) confirmed `nr_entries=255 pba_paddr=0xfeb90ff0 BITS_TO_LONGS=4 actual_bytes=32 buggy_pba=[0xfeb90,0xfeb90] expected_pba=[0xfeb90,0xfeb91] mismatch=1` and `in_mmio_ro(expected_last=0xfeb91)=0`. Normal-use control `virtio-scsi-pci,vectors=4` (`00:07.0`) had `mismatch=0`, `in_mmio_ro=1`, and R/O enforcement on page 0. | Reproducible with zero custom QEMU stubs using stock QEMU `virtio-scsi-pci,vectors=255` (`msix_init_exclusive_bar` places the 255-entry table at `0x0000..0x0fef` and 32-byte PBA at `0x0ff0..0x100f`). |

## Cleanup Verification

- Stopped and deleted overlays for `GATES2-n10`, `GATES2-n17`, and `GATES2-n17-noss` via `xenlab stop`.
- Stopped and deleted all throwaway QEMU VMs and `/var/tmp/GATES2-*` overlays used for `N17` (`-cpu host,-ss,+invtsc`), `N4` (`amd-iommu,intremap=on` + `pcie-pci-bridge`), and `N16` (`virtio-scsi-pci,vectors=255`).
- Verified `xenlab list --running` shows `running 0/8; MemAvailable 114 GB; 784 GB free disk; ksm/run 0`, zero `qemu-system` processes, and zero `/var/tmp/GATES2*` directories.

## Deliverables (`R/XEN-DEVEL-GATES2-20261222/` on `aws`)

- `RESULTS.md`, `SUMMARY.md`, `STATUS`
- `logs/`:
  - `N10-xenconsoled-timestamp.log`
  - `N17-mtrr-flush-default.log`, `N17-mtrr-flush-noss.log`
  - `N4-amdiommu-release-convpci.log`, `N4-amdiommu-unmodified.log`, `N4-amdiommu-serial.log`, `N4-amdiommu-control.log`
  - `N16-msix-pba-unmodified.log`, `N16-msix-pba-diag.log`
- `scripts/`:
  - `n10-a/`, `n10-b/`, `n10_run_inside.sh`
  - `n17-hvm-wait/`, `n17_apply_diag.py`, `n17_repro.c`, `run_n17_noss.sh`
  - `run_n4_amdiommu.sh`, `run_n4_release_and_ctrl.sh`
  - `n16_apply_diag.py`, `n16_mmap_probe.c`, `run_n16_msix.sh`

## Model Record (from lane transcript)

- Transcript audit (`/root/.omo/agent/sessions/--srv-lanes-XEN-DEVEL-GATES2-20261222--/2026-12-22T13-31-19-973Z_01a29df3-0825-79bb-a994-3575a1a780b2.jsonl`): 100% `ai-gateway/gemini/gemini-4-neon` (`xhigh` reasoning; 0 refusal fallbacks; 0 subagents).
- Steps performed by `ai-gateway/gemini/gemini-4-neon`: reading `REPORTS.md` and `r44` Xen sources, building diagnostic XTF/dom0 harnesses and read-only hypervisor `printk` instrumentation (`N17`, `N16`), live `xenlab` and stock QEMU nested `xen44` verification (`N10`, `N17`, `N4`, `N16`), VM/overlay cleanup, and internal lane reports (`RESULTS.md`, `SUMMARY.md`, `STATUS`).
- No upstream fix patches and no public user-facing prose were written.
