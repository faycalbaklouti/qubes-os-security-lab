# EXP-U39 Summary: Xen 4.19.6-7 MSI, MSI-X, and IOMMU Teardown Audit

Line-by-line defensive audit of Xen's MSI, MSI-X, and IOMMU passthrough and teardown paths on shipped Qubes OS R4.3.2 (`xen-hypervisor-4.19.6-7`, Xen `RELEASE-4.19.6` `54ee7c511a` + `QubesOS/qubes-vmm-xen` `release4.3` `9a0e6ec`, 80 patches) compared against upstream `xen.git` `staging` (`fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4`) and `EXP-U24`'s XSA ledger.

Scope covered: 15 files (`17,979` lines) across `xen/arch/x86/msi.c`, `xen/arch/x86/hvm/vmsi.c`, `xen/arch/x86/irq.c`, `xen/drivers/passthrough/{pci.c,msi.c}`, `xen/drivers/passthrough/x86/{hvm.c,iommu.c}`, `xen/drivers/passthrough/vtd/{iommu.c,intremap.c,qinval.c,quirks.c}`, and `xen/drivers/passthrough/amd/{iommu_intr.c,iommu_map.c,pci_amd_iommu.c,iommu_cmd.c}`. Zero of the 80 Qubes `release4.3` patches modify these 15 files.

## Ranked Findings (11 Verified — All Present on Both 4.19.6-7 and Upstream `staging` `fd1959f8f6f5`)

| ID | Kind / Severity | Finding | Evidence | Report |
|---|---|---|---|---|
| EXP-U39-01 (C3) | sec / high | Intel VT-d alloc_remap_entry() returns last index of free block instead of start index, overwriting up to nr-1 live IRTEs including Dom0 or other qubes' interrupts | Live VT-d dbg+rel | `finding-01/report.md` |
| EXP-U39-02 (C2) | sec / high | __pci_enable_msi() calls __pci_disable_msix() without unlinking old_desc, stripping mmio_ro_ranges protection from physical MSI-X table and PBA | Live VT-d dbg+rel | `finding-02/report.md` |
| EXP-U39-03 (C4) | sec / medium | allocate_pirq() skips MAP_PIRQ_TYPE_MULTI_MSI validation when pirq >= 0, triggering a Xen host #GP panic via alloc_msi_entry(0) ZERO_BLOCK_PTR | Live VT-d dbg+rel | `finding-03/report.md` |
| EXP-U39-04 (C5) | sec / medium | pt_irq_create_bind() and pt_irq_destroy_bind() (PT_IRQ_TYPE_MSI) dereference NULL desc->msi_desc on a mapped GSI pirq, crashing Xen | Live VT-d dbg+rel | `finding-04/report.md` |
| EXP-U39-05 (C6a/C6b) | sec / medium | msixtbl_pt_register() dereferences NULL pdev->msix on MSI-only devices (host crash), and pt_irq_destroy_bind() unconditionally decrements msixtbl_entry->refcnt on gtable==0 unbinds | Live VT-d dbg+rel | `finding-05/report.md` |
| EXP-U39-06 (C7) | bug / medium | intel_iommu_quarantine_init() and amd_iommu_quarantine_init() zero host physical page MFN 0 on the second deassign_device() of an RMRR or IVMD PCI device under default CONFIG_IOMMU_QUARANTINE_BASIC=y | Live VT-d dbg+rel (AMD-Vi source) | `finding-06/report.md` |
| EXP-U39-07 (F1) | bug / low-medium | msix_capability_init() leaks msix->host_maskall = 1 on five early error returns, permanently breaking subsequent device assignment with -EBUSY | Live VT-d dbg+rel + AMD-Vi TCG | `finding-07/report.md` |
| EXP-U39-08 (C1 / H3) | sec / medium | msi_free_irq() unlinks and frees struct msi_desc non-RCU while HVM msixtbl_addr_to_desc() walks pdev->msi_list under msixtbl_rcu_lock only (H3 patch 04-msix-desc-rcu) | Source + live VT-d patch E2E | `finding-08/report.md` |
| EXP-U39-09 (C10) | bug / low-medium | deassign_device() leaves stale msixtbl_entry entries in d->arch.hvm.msixtbl_list without owner validation in msixtbl_find_entry() | Source + partial live VT-d | `finding-09/report.md` |
| EXP-U39-10 (C8) | bug / low | pci_clean_dpci_irq() clears pirq_dpci->flags before returning -ERESTART (freeing hvm_irq_dpci while dpci_softirq is still queued), and free_hvm_irq_dpci() leaks girq mappings | Source-verified | `finding-10/report.md` |
| EXP-U39-11 (C9) | bug / low | msix_capability_init() omits sizeof(unsigned long) when computing msix->pba.last for mmio_ro_ranges | Source-verified | `finding-11/report.md` |

### Key Live Proofs Captured (Stock vs Patched, Debug + Release)

1. **`EXP-U39-01` (C3 — Intel VT-d cross-domain IRTE overwrite, HIGH `sec`):** On nested Xen 4.19.6-7 (Intel VT-d, both `stock-dbg` and `stock-rel`), an unprivileged PV stubdomain (`XSM_DM_PRIV`) freeing a 2-slot IRTE gap (`0025..0026`) before Dom0's live `00:06.0` IRTE `0027` (`SID=0030`) and issuing `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_MULTI_MSI, entry_nr=2)` on `00:05.0` (`nec-usb-xhci`, `MSI Count=1/16`) **overwrites Dom0's live IRTE `0027`** with `00:05.0`'s `SID=0028` and vector (verified verbatim in `xl debug-key V`). Patched debug and release allocate `0025..0026` and leave Dom0's IRTE `0027` intact. AMD-Vi (`amd/iommu_intr.c:152`) is clean (`i - nr + 1`).
2. **`EXP-U39-02` (C2 — `mmio_ro_ranges` bypass to physical MSI-X table, HIGH `sec`):** On both `stock-dbg` and `stock-rel`, calling `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_MSI)` from a PV stubdomain while MSI-X vectors remain mapped invokes `__pci_disable_msix()` without unlinking `old_desc`, dropping `msix->used_entries` to 0 and removing physical MSI-X table MFN `0xfebd0` from `mmio_ro_ranges`. The stubdomain's RW probe flips from `#PF` (`write_fault=0x800e0003`, `rw=0`) to direct hardware write success (`write_fault=0x0`, `rw=1`). Patched debug and release return `-EBUSY` (`-16`) and keep `0xfebd0` read-only (`rw=0`).
3. **`EXP-U39-03` (C4 — `MULTI_MSI` explicit `pirq >= 0` host crash, MEDIUM `sec` DoS):** Passing `pirq=30` (`< d->nr_pirqs`) and `entry_nr=0` from a PV stubdomain skips `allocate_pirq()`'s validation and crashes both `stock-dbg` (`alloc_msi_entry+0x2c`) and `stock-rel` (`pci_enable_msi+0x20e`) with `GENERAL PROTECTION FAULT` (`ZERO_BLOCK_PTR`). Patched debug and release return `-EDOM` (`-33`).
4. **`EXP-U39-04` (C5 — GSI pirq bound as `PT_IRQ_TYPE_MSI` host crash, MEDIUM `sec` DoS):** Binding e1000e's mapped GSI pirq (20) as `PT_IRQ_TYPE_MSI` (`UNMASKED`) from a PV stubdomain panics `stock-dbg` (`Assertion 'MSI_IRQ(desc - irq_desc)'` in `hvm_migrate_pirq`) and panics `stock-rel` (`FATAL PAGE FAULT` at `0x2` in `guest_mask_msi_irq+0x8/0x20`). Patched debug and release return `-EINVAL` (`-22`).
5. **`EXP-U39-05` (C6a/C6b — NULL `pdev->msix` host crash + `gtable==0` refcount bug, MEDIUM `sec` DoS):** Binding a plain-MSI pirq on MSI-only device `00:06.0` with `gtable != 0` panics both `stock-dbg` and `stock-rel` (`FATAL PAGE FAULT` at `0x0` in `msixtbl_pt_register`). Patched debug and release return `-EINVAL` (`-22`).
6. **`EXP-U39-06` (C7 — basic IOMMU quarantine zeroes host physical MFN 0, MEDIUM `bug`):** Under default `CONFIG_IOMMU_QUARANTINE_BASIC=y` with `rmrr=0x7ffd9=00:04.0`, QEMU monitor `xp /8gx 0x0` proves physical page 0 (BIOS IVT `0xf000ff53...`) is wiped to all zeroes (`0x0000000000000000`) immediately on the 2nd `deassign_device()` on both `stock-dbg` and `stock-rel`, and preserved 100% across 3 cycles on `patched-dbg` and `patched-rel`. AMD-Vi (`amd/iommu_map.c:854-858`) has the identical code bug (QEMU 8.2 `amd-iommu` IVRS `PASize/VASize=0` blocks `ivmd=` CLI testing).
7. **`EXP-U39-07` (F1 — `msix->host_maskall` leak, LOW-MEDIUM `bug`):** Triggering `-ENXIO` (`!memory_decoded`) in `msix_capability_init()` leaks `host_maskall=1`, forcing `0x4004` (`MASKALL`) on subsequent config writes and causing fresh HVM `assign_device` to fail with `-EBUSY` (`-16`). Reproduced and verified fixed live on VT-d (`stock-dbg`/`f1-dbg`/`patched-dbg`/`stock-rel`/`patched-rel`) AND on AMD-Vi QEMU TCG (`emulated CPU, not hardware`).

## H3 (`04-msix-desc-rcu`) Verdict Against `XK-review-carbon` Gate

- **Mechanism:** Confirmed present in both Qubes 4.19.6-7 and upstream `staging` (`fd1959f8f6f5`): `msi_free_irq()` uses non-RCU `list_del()` + `xfree()` while HVM `msixtbl_addr_to_desc()` walks `pdev->msi_list` under `rcu_read_lock(&msixtbl_rcu_lock)` only, and `msixtbl_write()` double-reads `msi_desc->irq`.
- **End-to-end nested VT-d testing (`stock-dbg`, `patched-dbg`, `stock-rel`, `patched-rel`):** Patch `0001` (`04-msix-desc-rcu`) booted and passed with **zero regressions** across:
  - 15,000 direct stubdomain `map_pirq`/`unmap_pirq` cycles against 3 concurrent HVM AP `msixtbl_read` threads (`h3full-*.log`),
  - 2,900 guest-driven MSI-X toggle cycles (240,886 reads + 4,103 mask/unmask writes, `h3full-patched-rel.log` and `h3b-patched-dbg.log`),
  - 10 destroy-mid-hammer cycles and 4 destroy-under-ping-flood cycles (`h3b-patched-dbg.log`),
  - 6/6 repeated assign/deassign cycles, and
  - Normal Linux HVM `e1000e` PCI passthrough (`3 MSI-X vectors`, `3 packets transmitted, 3 packets received, 0% packet loss`, `reg-patched-dbg.log` & `reg-patched-rel.log`).
- **Honest stock-reproduction note:** Uninstrumented stock Xen did not hit the narrow nanosecond `list_del()` -> `LIST_POISON1` race window in nested KVM. A judge applying `XK-review-carbon`'s gate can either submit H3 as a source-verified race with complete end-to-end patch verification on nested VT-d, or hold H3 pending fault-injection/bare-metal crash reproduction while prioritizing the 7 live-reproduced findings (`EXP-U39-01` through `EXP-U39-07`).

## AMD-Vi Verification (`emulated CPU, not hardware`)

Booted Xen 4.19.6-7 `stock-dbg` and `patched-dbg` under QEMU TCG (`-machine q35,kernel-irqchip=split -accel tcg,tb-size=512 -cpu EPYC,-monitor,-smap -device amd-iommu,intremap=on` with `cpuid=no-mwait idle=poll smap=0`):
- Confirmed `AMD-Vi: IOMMU 0 Enabled`, `HVM: SVM enabled`, `virt_caps: pv hvm hvm_directio pv_directio hap gnttab-v1`, and per-device AMD-Vi IRTE dumps via `xl debug-key V` (`logs/amd-tcg-stock-dbg.log`, `logs/amd-tcg-patched-dbg.log`).
- Reproduced and verified fixed **F1** (`host_maskall` leak: `0x4004` on stock -> `0x0004` clean on patched) live on AMD-Vi TCG.
- Confirmed QEMU 8.2 `amd-iommu` leaves IVRS `PASize/VASize=0`, so Xen rejects `ivmd=` CLI entries (`not IOMMU addressable`); C7 on AMD-Vi (`amd/iommu_map.c:854-858`) is verified by source equivalence to the live-proven VT-d bug.

## Environment, Normal-Use Regression, and Cleanup

- **Test host:** `aws3` (KVM `nested=Y`, `boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a`, `KSM on at L0`, `ksm_run=1`).
- **Normal-use regression ("must keep working"):**
  - Linux HVM `e1000e` `00:04.0` passthrough networking: `3 MSI-X vectors`, `3 packets transmitted, 3 packets received, 0% packet loss` on both `patched-dbg` (`logs/reg-patched-dbg.log`) and `patched-rel` (`logs/reg-patched-rel.log`), matching stock baseline (`logs/c1-stock-rel.log`).
  - PV Linux `e1000e` passthrough: `xen_pcifront` did not expose an interface in the minimal initrd (`GUEST_NET_SMOKE_NO_IFACE`, baseline and patched); PV reachability was confirmed blocked by `XSM_DM_PRIV` in source review (`entry-points.md`).
  - Repeated PCI assign/deassign (6/6), Multi-MSI valid allocation (`entry_nr=2`, `rc=0`), and 2,900 MSI-X toggle cycles all passed cleanly on `patched-dbg` and `patched-rel`.
- **Cleanup:** All temporary QEMU VMs stopped, `/srv/qubes-lab/runs/exp-u39` removed on `aws3`, and scratch clones/builds removed on `aws2`.

## Proof Folders Ready for Judge Publication (`proof-for-publish/`)

All 7 `README.md` files were written by Claude Opus 5.5, scrubbed of lab hostnames/IPs/internal IDs, and checked with `qubes-description-quality/tools/style-check --kind issue` (0 FAIL):

1. `proof-for-publish/xenproject__xen__vtd-multi-msi-irte-overwrite/` (`EXP-U39-01` / C3)
2. `proof-for-publish/xenproject__xen__msi-mode-switch-mmio-ro/` (`EXP-U39-02` / C2)
3. `proof-for-publish/xenproject__xen__multi-msi-explicit-pirq-crash/` (`EXP-U39-03` / C4)
4. `proof-for-publish/xenproject__xen__pt-irq-msi-type-checks/` (`EXP-U39-04` + `EXP-U39-05` / C5 + C6a/C6b)
5. `proof-for-publish/xenproject__xen__quarantine-mfn0-wipe/` (`EXP-U39-06` / C7)
6. `proof-for-publish/xenproject__xen__msix-host-maskall-leak/` (`EXP-U39-07` / F1)
7. `proof-for-publish/xenproject__xen__h3-msix-desc-rcu-nested-vtd/` (`EXP-U39-08` / H3 `04-msix-desc-rcu`)

## Notes for Downstream Consumers (`EXP-U41` and Submission Lanes)

- **For `EXP-U41`:** `entry-points.md`, `covered-clean.md`, and `findings.json` document every stubdomain/HVM/PV/Dom0 entry point into MSI, MSI-X, and IOMMU teardown across all 15 files (`17,979` lines), with exact `staging` drift (`fd1959f8f6f5`) and `EXP-U24` XSA cross-references.
- **For submission/council lanes:** Duplicate checks against `submissions.md`, `tracker/`, `JUDGE-QUEUE`, and `EXP-U24` found zero duplicates for `EXP-U39-01`..`07` and `09`..`11` (`EXP-U39-08` is the assigned verification of `H3-xen-boundary` `04-msix-desc-rcu`). Because patches in `finding-NN/patch/` were prototyped during this mixed-model exploration lane (Gemini 4 Neon, Gemini 4 Carbon, Kimi K3.1, Claude Opus 5.5, Claude Fable 5.2), a Claude Fable 5.2 implementation lane should author the final upstream submission patches and cover letters via `qubes-submission-council` before mailing `xen-devel` / `security@xenproject.org`.
