VERDICT X44-0146-01: needs-lab
VERDICT X44-0146-02: duplicate X44-0011-02 (XV-002; upstream staging 3b5ad9efd286)
VERDICT X44-0146-03: duplicate EXP-U39-03 (EXP-U39/finding-03, EXP-U39-XEN-FABLE/CLASSIFY.md)
VERDICT X44-0146-04: code-note
VERDICT X44-0147-01: duplicate EXP-U39-04 (EXP-U39/finding-04, EXP-U39-XEN-FABLE/CLASSIFY.md)
VERDICT X44-0147-02: duplicate EXP-U39-03 (EXP-U39/finding-03, same defect as X44-0146-03)
VERDICT X44-0147-03: duplicate tracker advisories/02-outside-threat-model-worth-fixing/85-MEDIUM-xen-msix-descriptor-race-crashes-host.md (EXP-U39-08, EXP-U55-01, X44-0011-03)
VERDICT X44-0147-04: needs-lab
VERDICT X44-0147-05: duplicate EXP-U39-07 (EXP-U39/finding-07, tracker proofs/xenproject__xen__msix-host-maskall-leak)
VERDICT X44-0147-06: code-note
VERDICT X44-0147-07: code-note
VERDICT X44-0149-01: code-note
VERDICT X44-0150-01: code-note
VERDICT X44-0152-01: code-note
VERDICT X44-0152-02: code-note
VERDICT X44-0153-01: needs-lab
VERDICT X44-0153-02: code-note
VERDICT X44-0153-03: code-note
VERDICT X44-0153-04: code-note
VERDICT X44-0154-01: needs-lab
VERDICT X44-0154-02: code-note
VERDICT X44-0154-03: code-note
VERDICT X44-0155-01: needs-lab
VERDICT X44-0155-02: duplicate X44-0154-02
VERDICT X44-0155-03: duplicate X44-0154-03

XF44-0148 (chunk X44-0148, `xen/arch/x86/msi.c:1444-1527`) and XF44-0151 (chunk X44-0151, `xen/drivers/passthrough/amd/iommu.h:1-377`) raised no leads: neither `FINDINGS.md` has a `## LEAD` line.

# XV-016: verification of the leads from XF44-0146 through XF44-0155

Reviewed lanes: `XF44-0146` through `XF44-0155` (chunks `X44-0146` through `X44-0155`, 25 leads in all).
Model provenance (from `/srv/lanes/XV-016/out.jsonl`): `anthropic/claude-opus-5-5` started setup, skill loading, reviewer-file collection, and initial reads of `X44-0146`/`X44-0147` before Anthropic safeguards ended the attempt with error stops. Refusal fallback `ai-gateway/gemini/gemini-4-neon` (thinking `xhigh`) performed the complete source verification of all 25 leads directly from the source trees (reading only the finder `## LEAD` header lines, not their bodies), all `xenidx` variant searches, all 16 clean-row spot checks, ledger/timestamp audits, and deliverable drafting. See `SUMMARY.md` for the full cross-family independence record. Source review only: no tests run and no test code written.

Trees checked: `/srv/lanes/xenwave/trees/r44` (Xen 4.22.0 + `qubes-vmm-xen` `main` `9b0525df4bcc`, 64 patches), `/srv/lanes/xenwave/trees/r43` (Xen 4.19.6 + `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9, 84 patches), and `QubesOS/xen` `dev-qubes` `119f9b8f47` (2026-11-22, atop upstream `ada7fa3491`). Line numbers refer to `r44` unless stated otherwise.

## Qubes OS default configuration facts used for reachability

- Hypervisor build (`xen/.config` on both `r43` and `r44`): `CONFIG_HVM=y`, `CONFIG_NR_CPUS=256` (so `cpumask_var_t` is a heap pointer `cpumask_t *`, `xen/include/xen/cpumask.h:308-311`), `# CONFIG_XSM is not set` (dummy policy in `xen/include/xsm/dummy.h`), `# CONFIG_KEXEC is not set`, `# CONFIG_DEBUG is not set`.
- Qubes default Xen command line (`qubes-anaconda/qubesos.conf:56`): `console=none dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096`. Thus `opt_watchdog` defaults to `false` (`nmi_watchdog == NMI_NONE`), `ats_enabled` defaults to `false`, `amd_iommu_perdev_intremap` defaults to `true`, and `iommu_crash_disable` defaults to `false`. On x2APIC systems with IOMMU interrupt remapping enabled, `xen/arch/x86/apic.c:844-845` sets `force_iommu = 1` automatically.
- Guest and device-model defaults: HVM driver domains (`sys-net`, `sys-usb`) run with a separate 1-vCPU PV64 Linux stub domain (`tools/libs/light/libxl_dm.c:2085`, `max_vcpus = 1`). Under dummy XSM (`xen/include/xsm/dummy.h:93-100`), a stub domain has `XSM_DM_PRIV` over its HVM target `d` (`src->target == d`), which authorizes `PHYSDEVOP_map_pirq`, `PHYSDEVOP_unmap_pirq`, and `XEN_DOMCTL_{bind,unbind}_pt_irq`. When `libxl` attaches a PCI device to an HVM qube with a stub domain, `pci_add_dm_done()` (`tools/libs/light/libxl_pci.c:1395-1413`) maps the device's GSI pirq and grants IRQ permission to the stub domain as well as the HVM target.

---

## XF44-0146 (`xen/arch/x86/irq.c:2976-3083`)

### X44-0146-01: `allocate_and_map_gsi_pirq()` and `allocate_and_map_msi_pirq()` accept `*pirq_p == 0`, colliding with the `0` unmapped sentinel (`xen/arch/x86/irq.c:3003, 3057, 2199, 2967, 1343`)

- Reach: `do_physdev_op(PHYSDEVOP_map_pirq)` (`physdev.c:317-361`) -> `physdev_map_pirq()` (`physdev.c:95-138`) checks `xsm_map_domain_pirq(XSM_DM_PRIV, d)`, permitting a PV stub domain (`sys-net-dm`, `sys-usb-dm`) to map and unmap PIRQs on its HVM target `d`. For a passed-through PCI device with a legacy GSI `irq > 0`, `libxl_pci.c:1395-1413` calls `xc_physdev_map_pirq` and `xc_domain_irq_permission` on the stub domain itself, so `domain_pirq_to_irq(current->domain, irq)` (`irq.c:2988`) returns `irq > 0` and `irq_access_permitted(current->domain, irq)` (`irq.c:2196`) succeeds.
- Defect: `domain_irq_to_pirq(d, irq)` (`xen/arch/x86/include/asm/irq.h:211-214`) returns `0` both when `d->arch.irq_pirq` has no slot for `irq` and when the slot stores `radix_tree_int_to_ptr(0)` (for `pirq == 0`). Neither `allocate_pirq()` (`irq.c:2931, 2967`) nor `map_domain_pirq()` (`irq.c:2199`, which checks `pirq < 0` rather than `pirq <= 0`, while `init_domain_irq_mapping()` starts at `i = 1` at `irq.c:1368`) rejects `pirq == 0`. `pirq_get_info(d, 0)` (`xen/common/domain.c:2403-2418`) allocates a valid `struct pirq` for key `0`. After unbinding/unmapping `libxl`'s initial mapping for `irq` on `d`, a caller can: (1) call `PHYSDEVOP_map_pirq(d, MAP_PIRQ_TYPE_GSI, index=irq, pirq=0)`, which stores `radix_tree_int_to_ptr(0)` in `d->arch.irq_pirq[irq]` and sets `pirq_info(d, 0)->arch.irq = irq`; (2) call `PHYSDEVOP_map_pirq(d, MAP_PIRQ_TYPE_GSI, index=irq, pirq=P)` for any `P > 0`: `domain_irq_to_pirq(d, irq)` returns `0`, so both `allocate_pirq()` (`irq.c:2967`) and `map_domain_pirq()` (`irq.c:2210`) treat `irq` as unmapped, `prepare_domain_irq_pirq()` (`irq.c:1317-1332`) tolerates `-EEXIST`, and the GSI branch (`irq.c:2379-2385`, which has no `desc->handler` check) overwrites `d->arch.irq_pirq[irq]` with `P` while leaving both `pirq 0` and `pirq P` pointing to `irq`; (3) unmap `pirq 0`, where `cleanup_domain_irq_pirq()` (`irq.c:1356`) calls `radix_tree_delete(&d->arch.irq_pirq, irq)`; (4) unmap `pirq P` (or let `free_domain_pirqs()` run at teardown), where `clear_domain_irq_pirq()` (`irq.c:1346-1348`) passes the `NULL` result of `radix_tree_lookup_slot(&d->arch.irq_pirq, irq)` directly to `radix_tree_replace_slot()`, executing `rcu_assign_pointer(*pslot, item)` (`xen/include/xen/radix-tree.h:161`).
- Effect: Ring 0 write to virtual address `0x0` (fatal page fault crashing the Xen host).
- Newer code and `r43`: identical in `r43`, `r44`, and `dev-qubes` `119f9b8f47`. No XSA (`xsa-history.tsv`).
- Earlier reports: none found in `/srv/qubes-lab/tracker` or earlier lane records.
- Why `needs-lab` and what to observe: confirm on a disposable Qubes 4.3/4.4 test host that a stub domain for an HVM qube with a passed-through PCI device holds GSI mapping/permission (`domain_pirq_to_irq(stubdom, gsi) > 0`), can unmap the initial GSI pirq on its HVM target, map the GSI to `pirq 0` and then to a positive `pirq P`, unmap `pirq 0`, and observe a Ring 0 fatal page fault at VA `0x0` in `clear_domain_irq_pirq()` / `unmap_domain_pirq()` when unmapping `pirq P`.

### X44-0146-02: `allocate_and_map_msi_pirq()` leaks dynamic host IRQ when `map_domain_pirq()` returns `0` on an already-mapped target `pirq` (`xen/arch/x86/irq.c:3036, 3064-3080, 2209-2216`)

- Mechanism re-verified: when `allocate_and_map_msi_pirq()` allocates a dynamic `irq` via `create_irq()` (`irq.c:3036`) and the caller supplies an explicit `*pirq_p > 0` already mapped to another IRQ, `allocate_pirq()` (`irq.c:2967`) checks only `current_pirq` (not `old_irq`), and `map_domain_pirq()` (`irq.c:2209-2216`) returns `0` instead of `-EEXIST`, bypassing `destroy_irq(irq)` at `irq.c:3070-3080`.
- Duplicate of `X44-0011-02` (`XV-002`, marked `needs-lab`). Fixed upstream in `xen.git` `staging` commit `3b5ad9efd286` ("x86/irq: Return -EEXIST from map_domain_pirq()", 10 Dec 2026); still unpatched in `r43`, `r44`, and `dev-qubes` `119f9b8f47`.

### X44-0146-03: `allocate_and_map_msi_pirq()` skips `MAP_PIRQ_TYPE_MULTI_MSI` validation when `*pirq_p >= 0` (`xen/arch/x86/irq.c:3057, 2931-2959`)

- Mechanism re-verified: `allocate_pirq()` validates `0 < *nr <= MAX_MSI_IRQS`, checks `iommu_intremap`, rounds `*nr` to a power of two, and reserves a contiguous range only inside `if ( pirq < 0 )` (`irq.c:2931-2959`). An explicit `*pirq_p >= 0` forwards `msi->entry_nr` (including `0`) unchecked into `map_domain_pirq()` -> `msi_capability_init()` -> `alloc_msi_entry(0)` -> `ZERO_BLOCK_PTR` `#GP` crash.
- Duplicate of `EXP-U39-03` (`EXP-U39/finding-03`, `EXP-U39-XEN-FABLE/CLASSIFY.md`, reproduced live on Qubes 4.3.2). Present in `r43`, `r44`, and `dev-qubes` `119f9b8f47`.

### X44-0146-04: `allocate_and_map_msi_pirq()` allocates and destroys dynamic MSI IRQ outside `d->event_lock` (`xen/arch/x86/irq.c:3036, 3056, 3069-3078`)

- Reach: `create_irq(NUMA_NO_NODE, true)` (`irq.c:3036`) grants IRQ access only to `current->domain` (`irq.c:305-311`). To race `allocate_and_map_msi_pirq()` between `create_irq()` and `write_lock(&d->event_lock)` (or between `write_unlock(&d->event_lock)` and `destroy_irq(irq)` on error), a second vCPU of `current->domain` must issue a concurrent `PHYSDEVOP_map_pirq` with `index = irq`. Under Qubes defaults, PV stub domains are created with `max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2085`), so a stub domain cannot run two vCPUs concurrently to race itself; dom0 is trusted.
- Defect: real locking window — if a multi-vCPU caller invokes `allocate_and_map_msi_pirq()` with `index = -1` and fails in `allocate_pirq()`/`map_domain_pirq()`, another vCPU of the same caller can concurrently map that `irq` by explicit `index` right after `write_unlock(&d->event_lock)` (`irq.c:3069`) before the failing path calls `destroy_irq(irq)` (`irq.c:3077`).
- Newer code and `r43`: identical in `r43`, `r44`, and `dev-qubes` `119f9b8f47`.
- Why `code-note`: unreachable under Qubes defaults (1-vCPU stub domain; dom0 trusted).

---

## XF44-0147 (`xen/arch/x86/msi.c:1-1443`)

### X44-0147-01: `guest_mask_msi_irq()` dereferences NULL `desc->msi_desc` on a GSI pirq bound as `PT_IRQ_TYPE_MSI` (`xen/arch/x86/msi.c:425`, `xen/drivers/passthrough/x86/hvm.c:406, 611`)

- Mechanism re-verified: `pt_irq_create_bind()` (`hvm.c:282-411`) and `pt_irq_destroy_bind()` (`hvm.c:611`) for `PT_IRQ_TYPE_MSI` do not check that `desc->msi_desc != NULL` before calling `guest_mask_msi_irq(desc, ...)` (`msi.c:425`), which dereferences `desc->msi_desc->msi_attrib.host_masked`.
- Duplicate of `EXP-U39-04` (`EXP-U39/finding-04`, `EXP-U39-XEN-FABLE/CLASSIFY.md`). Present in `r43`, `r44`, and `dev-qubes` `119f9b8f47`.

### X44-0147-02: `MULTI_MSI` with an explicit pirq reaches `msi_capability_init()` with `nvec == 0` or non-power-of-two (`xen/arch/x86/msi.c:608-616`)

- Mechanism re-verified: `msi_capability_init()` checks only `nvec > dev->msi_maxvec` (`msi.c:608`), so `nvec == 0` passes into `alloc_msi_entry(0)` -> `xmalloc_array(struct msi_desc, 0)` -> `ZERO_BLOCK_PTR` -> `#GP` at `INIT_LIST_HEAD(&entry->list)` (`msi.c:487`).
- Duplicate of `EXP-U39-03` (and same defect as `X44-0146-03`). Present in `r43`, `r44`, and `dev-qubes` `119f9b8f47`.

### X44-0147-03: `msi_free_irq()` frees a descriptor with non-RCU `list_del()` / `xfree()` while `msixtbl_addr_to_desc()` walks `pdev->msi_list` under `msixtbl_rcu_lock` (`xen/arch/x86/msi.c:564-565`)

- Mechanism re-verified: `msi_free_irq()` executes `list_del(&entry->list); xfree(entry);` without RCU deferral while `msixtbl_addr_to_desc()` (`xen/arch/x86/hvm/vmsi.c:216`) traverses `entry->pdev->msi_list` holding only `msixtbl_rcu_lock`.
- Duplicate of tracker `advisories/02-outside-threat-model-worth-fixing/85-MEDIUM-xen-msix-descriptor-race-crashes-host.md` (`EXP-U39-08`, `EXP-U55-01`, `H3-xen-boundary` kit `04-msix-desc-rcu`, and `X44-0011-03` in `XV-002`). Present in `r43`, `r44`, and `dev-qubes` `119f9b8f47`.

### X44-0147-04: `msi_set_mask_bit()` updates per-device mask state under only per-vector `desc->lock` (`xen/arch/x86/msi.c:315-386`)

- Reach: directly reachable by an unprivileged HVM guest with >=2 vCPUs and a passed-through MSI-X PCI device (default Qubes `sys-net`/`sys-usb` configuration; no stub-domain compromise needed). Guest MMIO writes to the virtual MSI-X table enter `msixtbl_write()` (`xen/arch/x86/hvm/vmsi.c:474-484`) -> `guest_mask_msi_irq()` -> `msi_set_mask_bit()` holding only the target vector's `desc->lock`. Simultaneously, another vCPU can write to a sibling vector's MSI-X table entry (taking a different `desc->lock`), or toggle `PCI_MSIX_FLAGS_ENABLE` / `PCI_COMMAND_MEMORY` through QEMU `xen-pt` (which triggers `__pci_disable_msix()` without `desc->lock` and `pci_msi_conf_write_intercept()` under `pcidevs_lock()`).
- Defect:
  1. For `PCI_CAP_ID_MSIX` (`msi.c:338-378`), `msi_set_mask_bit()` reads `maskall = pdev->msix->host_maskall` (line 339) and `control = pci_conf_read16(pdev->sbdf, msix_control_reg(pos))` (line 340). When `!(control & PCI_MSIX_FLAGS_ENABLE)`, it temporarily sets `pdev->msix->host_maskall = 1` (line 344) and writes `ENABLE | MASKALL` to hardware (lines 345-348), then later restores `pdev->msix->host_maskall = maskall` (line 373) and writes `control` (lines 376-377). Because only per-vector `desc->lock` is held, two CPUs updating distinct vectors of the same device race on `pdev->msix->host_maskall` and `msix_control_reg(pos)`:
     - Interleaving A (permanent `host_maskall = 1` leak): CPU 1 reads `maskall = 0`, sees `ENABLE == 0`, sets `host_maskall = 1` (line 344); CPU 2 enters line 339 and captures `maskall = 1`; CPU 1 finishes and restores `host_maskall = 0` and `ENABLE == 0` (lines 373-377); CPU 2 now reads `ENABLE == 0` (line 340), updates its vector, falls through to line 373, and permanently writes `pdev->msix->host_maskall = 1` and hardware `PCI_MSIX_FLAGS_MASKALL`.
     - Interleaving B (dropped protective `host_maskall`): CPU 1 captures `maskall = 0` while CPU 2 enters the `!memory_decoded(pdev)` failure branch (`msi.c:363-372`), sets `host_maskall = 1` and `MASKALL` to contain an unmaskable vector; CPU 1 then executes lines 373-377 and overwrites `host_maskall = 0` and clears `MASKALL` in hardware.
  2. For `PCI_CAP_ID_MSI` (`msi.c:327-337`), two vectors of a Multi-MSI device concurrently perform an unlocked read-modify-write on the shared 32-bit `entry->msi.mpos` config register (and race `pci_msi_conf_write_intercept()`), losing mask-bit updates.
- Effect: Interleaving A can persistently leak `pdev->msix->host_maskall = 1`, which causes `pci_msi_conf_write_intercept()` (`msi.c:1288-1289`) to force `PCI_MSIX_FLAGS_MASKALL` on subsequent dom0/pciback config writes and makes `pci_reset_msix_state()` (`msi.c:1260-1262`) fail reassignment to the next qube with `-EBUSY` (the same cross-qube denial-of-service mechanism demonstrated in `EXP-U39-07`). Interleaving B can drop Xen's protective `host_maskall` while a vector could not be masked, allowing an unmasked physical vector to continue firing interrupts into Xen.
- Newer code and `r43`: identical in `r43`, `r44`, and `dev-qubes` `119f9b8f47`. No XSA (`xsa-history.tsv`).
- Earlier reports: none found in `/srv/qubes-lab/tracker` or earlier lane records.
- Why `needs-lab` and what to observe: on a disposable nested/bare-metal Qubes host with a 2-vCPU HVM passthrough guest (`e1000e` or `xhci` with >=2 MSI-X vectors), race concurrent MSI-X table writes on two vectors against guest MSI-X Enable / Memory Enable toggles, and observe either `pdev->msix->host_maskall` remaining `1` after the device returns to idle (causing `-EBUSY` on reassignment to a second HVM qube) or hardware `PCI_MSIX_FLAGS_MASKALL` being cleared after a `!memory_decoded` warning.

### X44-0147-05: `msix_capability_init()` leaves `msix->host_maskall = 1` on early error returns (`xen/arch/x86/msi.c:775-942`)

- Mechanism re-verified: `msix_capability_init()` sets `msix->host_maskall = 1` at line 775 before checking `memory_decoded(dev)` (line 780), `alloc_msi_entry(1)` (line 789), `!table_paddr` (line 821), `!msix->table.first` (line 854), and `msix_get_fixmap()` errors, returning without restoring `msix->host_maskall = maskall`.
- Duplicate of `EXP-U39-07` (`EXP-U39/finding-07`, tracker `proofs/xenproject__xen__msix-host-maskall-leak`, reproduced live on Intel VT-d and AMD-Vi). Present in `r43`, `r44`, and `dev-qubes` `119f9b8f47`.

### X44-0147-06: `pci_msi_conf_write_intercept()` sets 1-bit `bool guest_masked` from all mask bits at or above `entry_nr` (`xen/arch/x86/msi.c:1313-1314`)

- Reach: `pci_conf_write_intercept()` (`xen/arch/x86/pci.c:98`, reached from PV config-space writes in `pv/emul-priv-op.c:264` and `pv/ro-page-fault.c:332`) and vPCI (`xen/drivers/vpci/msix.c:152`, disabled for Qubes domUs). Reached by dom0 (`xen-pciback`) or a PV domain permitted PCI config writes for a Multi-MSI device with per-vector masking (`maskbit == 1`).
- Defect: in `struct msi_desc` (`xen/arch/x86/include/asm/msi.h:104`), `guest_masked` is declared `bool guest_masked : 1;` (not `unsigned int : 1`). At `msi.c:1313-1314`:
  `entry->msi_attrib.guest_masked = *data >> entry->msi_attrib.entry_nr;`
  In C, converting a nonzero integer to `bool` yields `1` (`true`) rather than truncating to bit 0. Thus setting any bit `k > entry_nr` (including masking a higher vector or setting unused high mask bits) sets `guest_masked = true` for every lower vector `0 .. k-1` as well.
- Effect: Xen records lower Multi-MSI vectors of that PCI device as guest-masked even though the guest wrote `0` for them, so subsequent `unmask_msi_irq()` / `pci_restore_msi_state()` calls hardware-mask those vectors. The effect stays strictly inside the owning domain's own PCI device; no host crash, memory corruption, or cross-domain impact occurs.
- Newer code and `r43`: identical in `r43`, `r44`, and `dev-qubes` `119f9b8f47`.
- Why `code-note`: real C `bool` bitfield bug, but effect is confined to the owning domain's own Multi-MSI vectors.

### X44-0147-07: `memory_decoded()` checks the PF's `PCI_COMMAND_MEMORY` bit for an SR-IOV VF (`xen/arch/x86/msi.c:131-142`)

- Reach: called from `msix_memory_decoded()`, `msi_set_mask_bit()`, `msix_capability_init()`, `__pci_disable_msix()`, and `pci_restore_msi_state()`. Only takes the `dev->info.is_virtfn` branch for SR-IOV Virtual Functions. Under Qubes defaults, SR-IOV is not enabled, and even when SR-IOV is used, the Physical Function (`physfn`) stays in dom0; guests cannot write the PF's `PCI_COMMAND` or SR-IOV Control registers.
- Defect: for an SR-IOV VF, `memory_decoded()` redirects `sbdf` to `dev->info.physfn` and reads `PCI_COMMAND & PCI_COMMAND_MEMORY` (`msi.c:135-141`). Per the PCIe SR-IOV specification (and matching `read_pci_mem_bar()` in the same file at `msi.c:686-687`), VF memory space decoding is governed by the PF's SR-IOV Control register bits `PCI_SRIOV_CTRL_VFE | PCI_SRIOV_CTRL_MSE`, not the PF's `PCI_COMMAND.PCI_COMMAND_MEMORY`.
- Effect: if the PF's `PCI_COMMAND_MEMORY` differs from `PCI_SRIOV_CTRL_MSE`, Xen either accesses undecoded VF MSI-X MMIO or falsely refuses VF MSI-X setup (`-ENXIO`) / trips `host_maskall`.
- Newer code and `r43`: identical in `r43`, `r44`, and `dev-qubes` `119f9b8f47`. Not covered in `EXP-U41`.
- Why `code-note`: opt-in SR-IOV only, and the PF config register is dom0-controlled.

---

## XF44-0149 (`xen/arch/x86/nmi.c:1-607`)

### X44-0149-01: `nmi_watchdog_tick()` increments `alert_counter` and panics before checking whether the NMI was a watchdog perf-counter overflow (`xen/arch/x86/nmi.c:486-555`)

- Reach: `do_nmi()` (`xen/arch/x86/traps.c:1970-1971`) calls `nmi_watchdog_tick(regs)` only when `nmi_watchdog != NMI_NONE`. Under Qubes defaults, `opt_watchdog` is `false` (`nmi.c:46`), `nmi_watchdog` stays `NMI_NONE` (`nmi.c:37`), `GRUB_CMDLINE_XEN_DEFAULT` does not pass `watchdog`, and no hypercall lets any domain enable the NMI watchdog at runtime.
- Defect: when the watchdog is enabled (`watchdog` boot option), `nmi_watchdog_tick()` increments `this_cpu(alert_counter)` (`nmi.c:497`) and invokes `fatal_trap(regs, 1)` when `alert_counter == opt_watchdog_timeout * nmi_hz` (`nmi.c:498-504`) *before* inspecting `nmi_perfctr_msr` (`nmi.c:512-552`) to determine whether the NMI came from a perf-counter overflow (`watchdog_tick`), and also calls `write_watchdog_counter(NULL)` unconditionally at line 551. A burst of non-watchdog NMIs on one CPU within a single 1-second `nmi_timer_fn` interval (`nmi.c:209-213`) therefore reaches `fatal_trap()` even when the CPU is not stuck.
- Newer code and `r43`: identical in `r43`, `r44`, and `dev-qubes` `119f9b8f47` (`dc5a77c6c4` fixed `setup_p6_watchdog`'s `boot_cpu_data.cpuid_level`, not this ordering).
- Why `code-note`: real ordering bug in `nmi_watchdog_tick()`, but unreachable under Qubes defaults (`watchdog` disabled).

---

## XF44-0150 (`xen/common/irq.c:1-68`)

### X44-0150-01: `init_one_irq_desc()` publishes `desc->handler` before lock, cpumask, and arch initialization (`xen/common/irq.c:19-43`)

- Reach: `init_one_irq_desc()` runs at boot (`init_irq_data()`, `xen/arch/x86/irq.c:441`) and at runtime for never-before-allocated dynamic IRQs inside `create_irq()` (`irq.c:280`, reachable by a PV stub domain via `PHYSDEVOP_map_pirq`). However, every runtime reader that scans `0 .. nr_irqs - 1` checking `irq_desc_initialized(desc)` (`desc->handler != NULL`) is dom0-only: `setup_vector_irq()` (`irq.c:770`, CPU online), `fixup_irqs()` (`irq.c:2643`, CPU offline), `dump_irqs()` (`irq.c:2551`, debug key `'i'`), and `dump_msi()` (`msi.c:1464`, debug key `'M'`). During S3 suspend/resume, `enter_state()` (`xen/arch/x86/acpi/power.c:191, 313`) calls `freeze_domains()` before `disable_nonboot_cpus()`/`enable_nonboot_cpus()`, preventing guests/stubdoms from calling `create_irq()` concurrently with S3 CPU hotplug. In `do_IRQ()` (`irq.c:2021`), `~irq < nr_irqs` is only reached for a vector slot that previously held a mapped IRQ and was cleared by `_clear_irq_vector()`, so `init_one_irq_desc()` already completed earlier.
- Defect: `init_one_irq_desc()` assigns `desc->handler = &no_irq_type` at `xen/common/irq.c:30` (immediately making `irq_desc_initialized(desc)` true without a release barrier) *before* `spin_lock_init(&desc->lock)` (line 31), `cpumask_setall(desc->affinity)` (line 32), `INIT_LIST_HEAD(&desc->rl_link)` (line 33), and `arch_init_one_irq_desc(desc)` (line 35, which allocates heap `cpumask_var_t` pointers `desc->arch.cpu_mask`, `old_cpu_mask`, and `pending_mask` under Qubes' `CONFIG_NR_CPUS=256`). If `setup_vector_irq()` runs concurrently on another CPU, `cpumask_test_cpu(cpu, desc->arch.cpu_mask)` (`irq.c:773`) dereferences a `NULL` `cpu_mask`; if `dump_msi()` or `fixup_irqs()` runs concurrently, `spin_lock(&desc->lock)` races `spin_lock_init(&desc->lock)`.
- Newer code and `r43`: identical in `r43`, `r44`, and `dev-qubes` `119f9b8f47`.
- Why `code-note`: real publication race under `CONFIG_NR_CPUS=256`, but no guest or stub domain can invoke any of the racing readers without concurrent dom0 CPU hotplug or debug-key execution.

---

## XF44-0152 (`xen/drivers/passthrough/amd/iommu_acpi.c:1-1436`)

### X44-0152-01: `parse_ivmd_block()` swaps `ACPI_IVMD_READ` and `ACPI_IVMD_WRITE` flags (`xen/drivers/passthrough/amd/iommu_acpi.c:417-418`)

- Reach: `parse_ivmd_block()` is `__init` boot-time code parsing firmware ACPI IVRS IVMD blocks (plus `ivmd=` cmdline entries, which always set both `ACPI_IVMD_READ | ACPI_IVMD_WRITE` at `iommu_acpi.c:1393-1394, 1413-1414`). No guest-supplied value reaches `parse_ivmd_block()`. However, the resulting `struct ivrs_unity_map` permissions are later applied at runtime in `amd_iommu_reserve_domain_unity_map()` (`xen/drivers/passthrough/amd/iommu_map.c:662-668`) whenever a domain is assigned a device covered by that IVMD.
- Defect: in `xen/include/acpi/actbl2.h:767-768`, `ACPI_IVMD_READ` is `(1 << 1)` (IR) and `ACPI_IVMD_WRITE` is `(1 << 2)` (IW), matching the AMD IOMMU specification. At `iommu_acpi.c:417-418`:
  ```c
  iw = ivmd_block->header.flags & ACPI_IVMD_READ;
  ir = ivmd_block->header.flags & ACPI_IVMD_WRITE;
  ```
  `reserve_unity_map_for_device()` (`iommu_acpi.c:189-190`) stores `unity_map->read = ir` and `unity_map->write = iw`, and `amd_iommu_reserve_domain_unity_map()` (`iommu_map.c:662-668`) maps `map->read` to `p2m_access_r` and `map->write` to `p2m_access_w`. Thus there is no compensating swap: a firmware IVMD declared read-only (`ACPI_IVMD_UNITY | ACPI_IVMD_READ`, without `WRITE`) is mapped write-only (`p2m_access_w`), granting DMA/P2M write access to a firmware-read-only host memory range, and a write-only IVMD is mapped read-only. Ranges with both flags set are unaffected.
- Newer code and `r43`: present in both `r43` and `r44`; **already fixed in `dev-qubes` (`119f9b8f47`)** by upstream commit `db85cf0d08a3` ("xen/amd/iommu: Don't swap the IVMD read and write permissions", 20 Oct 2026). Not assigned an XSA.
- Why `code-note`: boot-time firmware-table parsing bug already fixed upstream in `dev-qubes` (`db85cf0d08a3`) with no guest input reaching the parser; flagged for Qubes backport to `r43` and `r44` because an AMD system with a firmware read-only IVMD would otherwise map that range writable to passthrough domains.

### X44-0152-02: `parse_ivrs_table()` omits `continue` when `idx == MAX_IO_APICS` and `!amd_iommu_perdev_intremap` (`xen/drivers/passthrough/amd/iommu_acpi.c:1129-1153`)

- Reach: `__init` boot-only ACPI IVRS parser. Requires both non-default `iommu=no-amd-iommu-perdev-intremap` (Qubes default `amd_iommu_perdev_intremap = true`) and a firmware IVRS table missing an IO-APIC entry. Unreachable by any guest, stub domain, or driver domain.
- Defect: `ioapic_sbdf` has `MAX_IO_APICS` elements (`xen/drivers/passthrough/amd/iommu_intr.c:75`). When `ioapic_id_to_index()` returns `MAX_IO_APICS` (`iommu_acpi.c:1129`) and `amd_iommu_perdev_intremap` is false, execution falls through without `continue` and reads/writes `ioapic_sbdf[MAX_IO_APICS]` out of bounds at lines 1138, 1141, and 1144-1148.
- Newer code and `r43`: identical in `r43`, `r44`, and `dev-qubes` `119f9b8f47`.
- Why `code-note`: boot-only OOB bug gated behind a non-default boot option and malformed firmware IVRS.

---

## XF44-0153 (`xen/drivers/passthrough/amd/iommu_cmd.c`, `iommu_detect.c`)

### X44-0153-01: Per-CPU `poll_slot` reentrancy in `flush_command_buffer()` allows premature IOMMU flush completion (`xen/drivers/passthrough/amd/iommu_cmd.c:57-101`)

- Reach: directly reachable under Qubes defaults on AMD-Vi systems with passthrough driver domains (`sys-net`, `sys-usb`). Outer path: guest/driver-domain memory, grant, or P2M unmaps invoke `_amd_iommu_flush_pages()` -> `flush_command_buffer()` (`iommu_cmd.c:340`) with interrupts enabled. Inner path on the **same pCPU**: while the outer call is between line 75 (`*this_poll_slot = CMD_COMPLETION_INIT`) and line 77 (`send_iommu_command()`), or while it spins with interrupts enabled at lines 81-93 (after `send_iommu_command()` executes `spin_unlock_irqrestore(&iommu->lock, flags)` at line 54), a hardware MSI or IO-APIC interrupt with `IRQ_MOVE_PENDING` (triggered by IRQ affinity migration such as `hvm_migrate_pirq` / `EVTCHNOP_bind_vcpu`) enters `do_IRQ()` (`xen/arch/x86/irq.c:2041`) -> `ack_maskable_msi_irq()` / `ack_nonmaskable_msi_irq()` -> `move_native_irq()` (`irq.c:813`) -> `move_masked_irq()` (`irq.c:808`) -> `set_msi_affinity()` (`msi.c:272`) -> `write_msi_msg()` -> `iommu_update_ire_from_msi()` -> `amd_iommu_msi_msg_update_ire()` (`iommu_intr.c:546`) -> `update_intremap_entry_from_msi_msg()` (`iommu_intr.c:474`) -> `amd_iommu_flush_intremap()` (`iommu_cmd.c:384`) -> nested `flush_command_buffer()` on the exact same pCPU.
- Defect: `flush_command_buffer()` uses a single `static DEFINE_PER_CPU(uint64_t, poll_slot)` (`iommu_cmd.c:60-62`) with binary sentinel values `CMD_COMPLETION_INIT` (`0`) and `CMD_COMPLETION_DONE` (`1`), without disabling interrupts or allocating per-invocation/monotonic completion tokens. Nested entry on the same pCPU shares the identical physical address `virt_to_maddr(this_poll_slot)`:
  1. If the IRQ hits between lines 75 and 77, the inner call completes and leaves `*this_poll_slot == 1`; outer resumes, submits its `COMPLETION_WAIT`, immediately sees `*this_poll_slot == 1` at line 81, and returns without waiting for its `INVALIDATE_IOMMU_PAGES` (even on a single-IOMMU host).
  2. If the IRQ hits during outer's polling loop (lines 81-93) on the same IOMMU, inner resets `*this_poll_slot = 0`, and outer's earlier queued `COMPLETION_WAIT` writes `1` first, causing inner `amd_iommu_flush_intremap()` to return before its `INVALIDATE_INT_TABLE` completes.
  3. On multi-IOMMU AMD systems (common on Ryzen/EPYC), if inner targets another IOMMU unit and completes first, outer immediately sees `*this_poll_slot == 1` upon IRQ return and exits before outer's `INVALIDATE_IOMMU_PAGES` completes.
  4. In all three cases, a stray in-flight `COMPLETION_WAIT` still targeting `this_poll_slot` can later write `1` into the next `flush_command_buffer()` call on that pCPU.
- Effect: premature return of `amd_iommu_flush_pages()` allows Xen to free and reassign a guest physical page to another domain or Xen heap while a passed-through PCIe device still holds a live IOMMU TLB translation to that page (DMA use-after-free across domains), or premature return of `amd_iommu_flush_intremap()` leaves stale IRTE cache entries active. (Same pattern exists in Intel VT-d `queue_invalidate_wait()`, recorded as `V-016-01` in `VARIANTS.md`.)
- Newer code and `r43`: identical in `r43`, `r44`, and `dev-qubes` `119f9b8f47`. No XSA (`xsa-history.tsv`).
- Earlier reports: none in `/srv/qubes-lab/tracker` or earlier lane records.
- Why `needs-lab` and what to observe: on an AMD-Vi test host (e.g. `amd1bm` or QEMU AMD-Vi), observe with a diagnostic nesting-depth counter in `flush_command_buffer()` during concurrent passthrough-domain P2M unmaps and MSI/PIRQ affinity migrations whether nesting depth exceeds 1 from `do_IRQ -> move_native_irq -> amd_iommu_flush_intremap -> flush_command_buffer` and causes the wait loop to exit while `IOMMU_CMD_BUFFER_HEAD_OFFSET` has not yet reached the caller's `COMPLETION_WAIT` entry.

### X44-0153-02: `invalidate_iotlb_pages()` passes `IOMMU_INV_IOTLB_PAGES_S_FLAG_MASK` as shift, clearing the `S` bit (`xen/drivers/passthrough/amd/iommu_cmd.c:213-215`)

- Reach: `invalidate_iotlb_pages()` is called only from `amd_iommu_flush_iotlb()` (`iommu_cmd.c:308`), which returns immediately when `!ats_enabled` (`iommu_cmd.c:285`). Under Qubes defaults, `ats_enabled` (`xen/drivers/passthrough/ats.c:21`) is `false`.
- Defect: `IOMMU_INV_IOTLB_PAGES_S_FLAG_MASK` is `0x00000001U` and `IOMMU_INV_IOTLB_PAGES_S_FLAG_SHIFT` is `0` (`iommu-defs.h:224-225`). Passing `MASK` (`1`) as the `shift` argument to `set_field_in_reg_u32()` computes `(sflag << 1) & 1 == 0`, clearing the Size bit on every multi-page (`order > 0`) and full-address-space (`INV_IOMMU_ALL_PAGES_ADDRESS`) ATS device-IOTLB invalidation.
- Newer code and `r43`: present in both `r43` and `r44`; **already fixed in `dev-qubes` (`119f9b8f47`)** by upstream commit `847d34f23291` ("amd-vi: set the size flag in the IOTLB page invalidation command", 27 Oct 2026).
- Why `code-note`: gated behind non-default `ats=1` under Qubes defaults, and already fixed upstream in `dev-qubes` (`847d34f23291`).

### X44-0153-03: `amd_iommu_flush_all_iotlbs()` traverses `d->pdev_list` without `d->pci_lock` or `pcidevs_lock()` (`xen/drivers/passthrough/amd/iommu_cmd.c:312-327`)

- Reach: `amd_iommu_flush_all_iotlbs()` is `static` and called only at `iommu_cmd.c:345` and `352`, both inside `if ( ats_enabled )` (`iommu_cmd.c:343`). Under Qubes defaults, `ats_enabled` is `false`, so this loop never executes.
- Defect: `for_each_pdev( d, pdev )` (`iommu_cmd.c:317`) walks `d->pdev_list` without holding `d->pci_lock` or `pcidevs_lock()`, racing concurrent `assign_device()`/`deassign_device()`/`pci_remove_device()` mutations of `d->pdev_list` when `ats=1` is enabled.
- Newer code and `r43`: identical in `r43`, `r44`, and `dev-qubes` `119f9b8f47`.
- Why `code-note`: real locking bug (with an Intel VT-d analogue in `V-016-03`), but unreachable under Qubes defaults (`ats=0`).

### X44-0153-04: `amd_iommu_flush_iotlb()` calls `pci_ats_enabled(pdev)` (`BUG_ON(!pos)`) without checking `pci_ats_device(pdev)` first (`xen/drivers/passthrough/amd/iommu_cmd.c:288`)

- Reach: gated behind `if ( !ats_enabled ) return;` (`iommu_cmd.c:285`). Under Qubes defaults, `ats_enabled` is `false`.
- Defect: `pci_ats_enabled(pdev)` (`xen/drivers/passthrough/ats.h:30-41`) looks up `PCI_EXT_CAP_ID_ATS` and executes `BUG_ON(!pos)` (`ats.h:36`). Unlike `pci_amd_iommu.c:420` (`if ( pci_ats_device(pdev) && pci_ats_enabled(pdev) )`), `amd_iommu_flush_iotlb()` calls `pci_ats_enabled(pdev)` directly on every device in `d->pdev_list`. With `ats=1`, the first IOMMU flush on any domain holding a non-ATS PCI device immediately crashes Xen at `BUG_ON(!pos)`.
- Newer code and `r43`: identical in `r43`, `r44`, and `dev-qubes` `119f9b8f47`.
- Why `code-note`: real host-crash bug, but unreachable under Qubes defaults (`ats=0`).

---

## XF44-0154 (`xen/drivers/passthrough/amd/iommu_init.c:1-1500`)

### X44-0154-01: Driver-domain DMA fault storm triggers un-ratelimited `XENLOG_ERR`, `O(ivrs_bdf_entries)` scans, and softirq tasklet livelock (`xen/drivers/passthrough/amd/iommu_init.c:550-628, 288-355`)

- Reach: directly reachable under Qubes defaults on AMD-Vi hosts by any compromised driver domain (`sys-net`, `sys-usb`) with a passed-through PCIe device issuing DMA transactions to unmapped IOVAs.
- Defect: unlike Intel VT-d (`xen/drivers/passthrough/vtd/iommu.c:971, 1075`), which logs faults with guest-ratelimited `XENLOG_G_WARNING` and calls `pci_check_disable_device()` in O(1) for `source_id`, AMD-Vi's `parse_event_log_entry()` (`iommu_init.c:550-584`) runs inside the softirq tasklet `amd_iommu_irq_tasklet` (`iommu_init.c:711`) via `iommu_read_log()` (`iommu_init.c:311-349`, under `spin_lock(&log->lock)` with no per-invocation entry cap) and for *every* `IOMMU_EVENT_IO_PAGE_FAULT` entry:
  1. Logs with un-ratelimited `printk(XENLOG_ERR ...)` (`iommu_init.c:558`), flooding the Xen console ring and slow serial/VGA consoles.
  2. Loops `for ( bdf = 0; bdf < ivrs_bdf_entries; bdf++ )` (`iommu_init.c:576-579`, up to 65,536 iterations per single fault entry) checking `get_dma_requestor_id()` and calling `pci_check_disable_device()`, which acquires `pcidevs_lock()`.
  3. Although `pci_check_disable_device()` (`xen/drivers/passthrough/pci.c:1181-1207`) clears `PCI_COMMAND_MASTER` after `PT_FAULT_THRESHOLD` (`10`) faults within `10 ms`, a driver domain has PCI config write access to `PCI_COMMAND` (so it can re-enable `PCI_COMMAND_MASTER` repeatedly) and can also pace faults beyond `10 ms` so `pdev->fault.count >>= 1` prevents bus-master disabling altogether. Meanwhile `iommu_check_event_log()` (`iommu_init.c:615, 625`) unconditionally reschedules `amd_iommu_irq_tasklet`.
- Effect: un-ratelimited console flooding, `pcidevs_lock()` contention, and potential softirq CPU starvation / host livelock on AMD-Vi systems.
- Newer code and `r43`: identical in `r43`, `r44`, and `dev-qubes` `119f9b8f47`. Distinct from `XSA-36` (SP5100 erratum 28) and `S1B-08` (`code == 0` -> `event_str[-1]`).
- Earlier reports: none found in `/srv/qubes-lab/tracker` or earlier lane records.
- Why `needs-lab` and what to observe: on an AMD-Vi host (`amd1bm`), have a passthrough driver domain trigger sustained DMA page faults (including re-enabling `PCI_COMMAND_MASTER` or pacing faults around 10 ms) and measure whether `amd_iommu_irq_tasklet` + un-ratelimited `XENLOG_ERR` + `O(ivrs_bdf_entries)` scans starve a physical CPU / freeze dom0 responsiveness, or remain bounded to console log spam.

### X44-0154-02: Deterministic self-deadlock on S3 resume in `enable_iommu()` -> `set_x2apic_affinity()` (`xen/drivers/passthrough/amd/iommu_init.c:858, 884, 509`)

- Reach: `amd_iommu_resume()` (`iommu_init.c:1607`) runs only during dom0-initiated ACPI S3 resume (`XENPF_enter_acpi_sleep`, `xsm_platform_op(XSM_PRIV)`). No unprivileged guest can initiate S3.
- Defect: during boot with x2APIC (`amd_iommu_init(xt=true)`), `iommu->msi.irq` is still `0` when `enable_iommu()` runs, and `amd_iommu_init_late()` later populates `iommu->msi.irq > 0` with `iommu->ctrl.int_cap_xt_en = true`. On S3 resume, `amd_iommu_resume()` calls `disable_iommu()` then `enable_iommu()` (`iommu_init.c:1606-1607`). `enable_iommu()` takes non-recursive `spin_lock_irqsave(&iommu->lock, flags)` at line 858, sees `iommu->msi.irq > 0` (line 876), takes `spin_lock(&desc->lock)` (line 880), and because `iommu->ctrl.int_cap_xt_en` is set (line 882), calls `set_x2apic_affinity(desc, NULL)` (line 884), which immediately calls `spin_lock_irqsave(&iommu->lock, flags)` at line 509 — an unconditional recursive self-deadlock on `iommu->lock` (and a lock-order inversion against `iov_adjust_irq_affinities()`, which takes `desc->lock` before `iommu->lock` at lines 812-814).
- Effect: 100% deterministic host hang on S3 resume on every AMD x2APIC system.
- Newer code and `r43`: identical in `r43`, `r44`, and `dev-qubes` `119f9b8f47`.
- Why `code-note`: severe reliability bug on AMD x2APIC S3 resume, but triggered solely by dom0 S3 suspend/resume with no guest input.

### X44-0154-03: S3 resume zeroes hardware command/event/PPR ring pointers without resetting software pointers (`xen/drivers/passthrough/amd/iommu_init.c:201-205, 254-258, 271-275`)

- Reach: triggered by dom0 ACPI S3 resume (`amd_iommu_resume()` -> `enable_iommu()`, `iommu_init.c:1607`). Occurs unconditionally even with zero guests because boot and dom0 activity advance `iommu->cmd_buffer.tail` before S3.
- Defect: `set_iommu_command_buffer_control(iommu, true)` (`iommu_init.c:201-205`), `set_iommu_event_log_control(iommu, true)` (`:254-258`), and `set_iommu_ppr_log_control(iommu, true)` (`:271-275`) write `0` to the hardware MMIO HEAD and TAIL registers without resetting software `iommu->cmd_buffer.tail`, `iommu->event_log.head`, or `iommu->ppr_log.head` (unlike `iommu_reset_log()` at line 393, which resets `log->head = 0`).
- Effect: on S3 resume, the very first `send_iommu_command()` (in `enable_iommu()` line 917 `amd_iommu_flush_all_caches()`) computes `tail = old_tail + 16`: if `old_tail == cmd_buffer.size - 16`, `tail` wraps to `0 == HW HEAD` and hangs forever in `while (tail == head)` (`iommu_cmd.c:38-45`); otherwise hardware replays all stale pre-suspend commands in `[0 .. old_tail)` (including stale `COMPLETION_WAIT` stores that can prematurely satisfy `flush_command_buffer()`). Similarly, if `event_log.head != 0` before S3, post-resume `iommu_read_log()` reads a previously cleared slot (`entry[1] == 0`), times out (`IOMMU_LOG_ENTRY_TIMEOUT`), and stops processing all post-resume DMA fault events.
- Newer code and `r43`: identical in `r43`, `r44`, and `dev-qubes` `119f9b8f47`.
- Why `code-note`: severe dom0 S3 resume defect (not guest-triggered on its own), though noting that a driver domain can also advance `event_log.head` prior to S3 to break post-resume DMA fault logging.

---

## XF44-0155 (`xen/drivers/passthrough/amd/iommu_init.c:1501-1635`)

### X44-0155-01: `amd_iommu_suspend()` unconditionally disables AMD IOMMU (`IommuEn = 0`), ignoring `force_iommu` (`xen/drivers/passthrough/amd/iommu_init.c:1580-1593, 920-947`)

- Reach: reached on every routine user/dom0 ACPI S3 suspend or S5 shutdown (`enter_state()` -> `device_power_down()` -> `iommu_suspend()` -> `amd_iommu_suspend()`, `xen/arch/x86/acpi/power.c:103`) on AMD-Vi hosts. Under Qubes defaults, `xen/arch/x86/apic.c:844-845` sets `force_iommu = 1` automatically whenever x2APIC + IOMMU interrupt remapping is enabled, and `qubes-linux-kernel`'s `xen-pciback` does not suspend passed-through PCIe devices by default (`pm_suspend == 0` in `xen-pciback-pm-suspend.patch`). A compromised driver domain (`sys-net`, `sys-usb`) can leave its passed-through PCIe device bus-mastering and issuing DMA writes across `freeze_domains()`.
- Defect: unlike Intel VT-d's `vtd_suspend()` (`xen/drivers/passthrough/vtd/iommu.c:2978-2980`, commit `3890bbbfc3d4` "VT-d: don't disable VT-d engine in suspend for security purpose"), which checks `if ( force_iommu ) continue;` before calling `iommu_disable_translation()`, `amd_iommu_suspend()` (`iommu_init.c:1580-1585`) unconditionally calls `amd_iommu_crash_shutdown()` -> `disable_iommu(iommu)` -> `set_iommu_translation_control(iommu, IOMMU_CONTROL_DISABLED)` (`iommu_init.c:941`), clearing `IommuEn = 0` on every AMD IOMMU regardless of `force_iommu`.
- Effect: clearing `IommuEn = 0` puts the AMD IOMMU into full untranslated passthrough mode *before* `lapic_suspend()` (`power.c:106`), `ACPI_FLUSH_CPU_CACHE()` (`power.c:232`), `do_suspend_lowlevel()` (`power.c:237`), and `acpi_enter_sleep_state()` (`power.c:242`), and also across the rollback window if `lapic_suspend()` fails (`power.c:106-107, 215-219`). Any active DMA write from a compromised driver domain's passed-through PCIe device during this window bypasses the IOMMU and writes directly to arbitrary physical host, Xen, S3 wakeup-trampoline, or dom0 RAM.
- Newer code and `r43`: identical in `r43`, `r44`, and `dev-qubes` `119f9b8f47`. No XSA (`xsa-history.tsv`).
- Earlier reports: none in `/srv/qubes-lab/tracker` or earlier lane records.
- Why `needs-lab` and what to observe: on an AMD-Vi host or QEMU AMD-Vi VM with `force_iommu = 1` (default x2APIC) and a passed-through PCIe device configured to DMA to a canary host physical address not mapped in the driver domain's IOMMU tables, trigger S3/S5 suspend (or simulate a `lapic_suspend()` rollback) and observe whether `IommuEn` transitions to `0` while PCIe DMA completes into the unmapped host physical address.

### X44-0155-02: `amd_iommu_resume()` deadlocks recursively on `iommu->lock` via `enable_iommu()` -> `set_x2apic_affinity()` (`xen/drivers/passthrough/amd/iommu_init.c:1607`)

- Same defect as `X44-0154-02` (both chunks split `iommu_init.c` at line 1500; `X44-0154-02` noted `enable_iommu():884`, `X44-0155-02` noted its caller `amd_iommu_resume():1607`). Verdict: `duplicate X44-0154-02`.

### X44-0155-03: `amd_iommu_resume()` fails to reset software `cmd_buffer.tail` and `event_log`/`ppr_log.head` (`xen/drivers/passthrough/amd/iommu_init.c:1607`)

- Same defect as `X44-0154-03` (`X44-0154-03` noted `set_iommu_command_buffer_control():201`, `X44-0155-03` noted its caller `amd_iommu_resume():1607`). Verdict: `duplicate X44-0154-03`.
