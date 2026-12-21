# Summary — Chunk X44-0142 (`xen/arch/x86/hvm/vmsi.c:1-1098`)

## Function Counts (`LEDGER.tsv`)

| Metric | Count |
|---|---:|
| Total functions in chunk `X44-0142` | 38 |
| `clean` | 11 |
| `lead` (across 6 distinct defect leads in `FINDINGS.md`) | 11 |
| `unreachable` (`CONFIG_HAS_VPCI`, restricted to PVH `hardware_domain` on x86 or serial key `'V'`) | 16 |
| `not-built` | 0 |

`ledger_check.py` result: `OK X44-0142 rows=38`.

## Verification of `scope.tsv` Reachability Note

`scope.tsv` classifies `xen/arch/x86/hvm/vmsi.c` as class `G` with the generic passthrough note:
> *"PCI passthrough to sys-net/sys-usb: IOMMU mappings and fault handling for device DMA, pirq and MSI binding from the stub domain, EOI and MSI-X table writes from the qube, interrupts from the device"*

Checked against `xen/arch/x86/hvm/vmsi.c:1-1098`:
- **Accurate:** Class `G` is right. PV64 stub domains reach `hvm_girq_dest_2_vcpu_id`, `msixtbl_pt_register`, and `msixtbl_pt_unregister` via `XEN_DOMCTL_bind_pt_irq` / `XEN_DOMCTL_unbind_pt_irq` (`XSM_DM_PRIV`); HVM passthrough qubes (`sys-net`, `sys-usb`) reach `msixtbl_range`, `_msixtbl_write` -> `msixtbl_write`, `adjacent_write`, `get_adjacent_idx`, `msixtbl_find_entry`, `msixtbl_addr_to_desc`, and `msix_write_completion` on MSI-X table MMIO writes; hardware passthrough MSI interrupts reach `vmsi_deliver_pirq` -> `vmsi_deliver` -> `vmsi_inj_irq` via `hvm_dirq_assist`.
- **Where `scope.tsv` is wrong or incomplete:**
  1. `vmsi.c` contains **no** IOMMU page-table mapping, DMA fault handling, or guest EOI handling code (guest MSI EOI handling lives in `xen/drivers/passthrough/x86/hvm.c` and `xen/arch/x86/hvm/vlapic.c`).
  2. `vmsi_deliver` and `vmsi_inj_irq` (`vmsi.c:47-106`) are also reachable without PCI passthrough from *any* HVM qube's stub domain via `XEN_DMOP_inject_msi` -> `hvm_inject_msi` (`xen/arch/x86/hvm/irq.c:415`), and `msixtbl_read` / `adjacent_read` (`vmsi.c:289-308, 329-398`) handle guest MMIO **reads** as well as writes.
  3. The entire `#ifdef CONFIG_HAS_VPCI` block (`vmsi.c:795-1098`, 16 of 38 functions) is **unreachable** by any qube, stub domain, or driver domain on x86: `emulation_flags_ok()` (`xen/arch/x86/domain.c:765-811`) restricts `X86_EMU_VPCI` (`has_vpci(d)`) exclusively to `CAP_HVM | CAP_HWDOM` (PVH dom0; Qubes OS defaults to PV64 dom0, and dom0 is trusted), while `vpci_msi_arch_print` and `vpci_msix_arch_print` are serial console debug keyhandler (`'V'`) helpers.

## Leads by Confidence (`FINDINGS.md`)

### High defect / High trigger under Qubes defaults
1. **`X44-0142-01` (`xen/arch/x86/hvm/vmsi.c:657`, `defect: high`, `trigger under Qubes defaults: high`) — NEW (no tracker duplicate):**
   `msixtbl_pt_register()` and `add_msixtbl_entry()` store the untrusted stubdom's `pt_irq_bind->u.msi.gtable` without checking `PAGE_OFFSET(gtable) == PAGE_OFFSET(table_paddr)`, 16-byte/8-byte alignment, or 64-bit `gtable + table_len` wraparound. Because dom0 `xen-pciback` unconditionally invokes `PHYSDEVOP_prepare_msix` (`drivers/xen/xen-pciback/pci_stub.c:431-442`) on every MSI-X passthrough device (populating `msix->adj_access_idx[ADJ_IDX_FIRST/LAST]`), a shifted `gtable` lets HVM guest MMIO reads and writes hit `adjacent_read()` (`vmsi.c:305-307`) and `adjacent_write()` (`vmsi.c:324-326`) at `PAGE_OFFSET(address)` directly inside the physical hardware MSI-X table, bypassing `mmio_ro_ranges` (`xen/arch/x86/msi.c:944`), leaking physical MSI-X address/data words (host LAPIC/vector or IRTE handles), and overwriting hardware Vector Control mask bits (`host_masked` bypass) and Message Address/Data whenever PBA is on a separate 4 KiB page. Unfixed in `r44`, `r43`, and `dev-qubes` (`83d55dca3a`).
2. **`X44-0142-03` (`xen/arch/x86/hvm/vmsi.c:216`, `defect: high`, `trigger under Qubes defaults: high`) — Duplicate of tracker advisory `85-MEDIUM-xen-msix-descriptor-race-crashes-host.md` (`EXP-U55-01`, `XF44-0011` `X44-0011-03`):**
   `msixtbl_addr_to_desc()` walks `entry->pdev->msi_list` under only `rcu_read_lock(&msixtbl_rcu_lock)` (and `msixtbl_find_entry()` uses non-RCU `list_for_each_entry`), racing synchronous `list_del()` + `xfree()` in `PHYSDEVOP_unmap_pirq` -> `msi_free_irq()` (`xen/arch/x86/msi.c:564-565`); in `msixtbl_write()` (`vmsi.c:479`), only a debug-only `ASSERT(msi_desc == desc->msi_desc)` guards against masking/unmasking a reallocated IRQ in release builds. Triggerable from an uncompromised 2-vCPU HVM driver domain (`sys-net` / `sys-usb`). Unfixed in `r44`, `r43`, and `dev-qubes`.

### High defect / Medium trigger under Qubes defaults
3. **`X44-0142-02` (`xen/arch/x86/hvm/vmsi.c:260`, `defect: high`, `trigger under Qubes defaults: medium`) — NEW (not covered by advisory 85 or `04-msix-desc-rcu`):**
   `get_adjacent_idx()`, `adjacent_read()`, and `adjacent_write()` read `msix->adj_access_idx[adj_type]` and access `fix_to_virt(fixmap_idx) + PAGE_OFFSET(address)` under only `rcu_read_lock(&msixtbl_rcu_lock)` without `msix->table_lock` or RCU synchronization against `_pci_cleanup_msix()` (`xen/arch/x86/msi.c:1101-1110`), which calls `msix_put_fixmap()` -> `clear_fixmap(idx); msix_fixmap_free(idx);` before zeroing `adj_access_idx`. Reachable when a compromised stubdom drives `msix->used_entries` to `0` on a dual MSI/MSI-X device (`__pci_enable_msi` -> `__pci_disable_msix` + `PHYSDEVOP_unmap_pirq`) or across `PHYSDEVOP_release_msix` with a leaked `msixtbl_entry`, causing a hypervisor `#PF` crash or cross-device fixmap slot reuse. Unfixed in `r44`, `r43`, and `dev-qubes`.
4. **`X44-0142-04` (`xen/arch/x86/hvm/vmsi.c:594`, `defect: high`, `trigger under Qubes defaults: medium`) — Duplicate of tracker proof `proofs/xenproject__xen__pt-irq-msi-type-checks/README.md` (`EXP-U39-05`):**
   `msixtbl_pt_register()` checks `msixtbl_initialised(d)` and `msi_desc != NULL` without checking `msi_desc->msi_attrib.type == PCI_CAP_ID_MSIX` or `pdev->msix != NULL` before calling `add_msixtbl_entry()`, dereferencing `NULL` at `pdev->msix->nr_entries` (`vmsi.c:594`) when a compromised stubdom binds a plain-MSI pirq with `u.msi.gtable != 0` on an HVM domain that also has (or had) an MSI-X device. Unfixed in `r44`, `r43`, and `dev-qubes`.
5. **`X44-0142-05` (`xen/arch/x86/hvm/vmsi.c:700`, `defect: high`, `trigger under Qubes defaults: medium`) — Extends tracker advisory `86-LOW-xen-msix-stale-entry-after-forced-pci-detach.md` (`EXP-U55-02`) and `EXP-U39-05` with a new non-forced detach trigger:**
   `msixtbl_pt_unregister()` looks up `entry` via `pirq -> irqd -> msi_desc -> dev`, so if a compromised stubdom calls `PHYSDEVOP_unmap_pirq` *before* `XEN_DOMCTL_unbind_pt_irq`, `unmap_domain_pirq()` clears `desc->msi_desc` and orphans `entry` permanently in `d->arch.hvm.msixtbl_list` across a **normal, non-forced `qvm-pci detach`** (`deassign_device()` never cleans `msixtbl_list`), allowing `d` to read and mask/unmask the next owner's (dom0's or another qube's) MSI-X interrupts, access adjacent BAR registers, or hit a `pdev` UAF on device removal; symmetrically, `pt_irq_destroy_bind()` decrements `entry->refcnt` even for pirqs bound with `gtable == 0`. Unfixed in `r44`, `r43`, and `dev-qubes`.

### Medium defect / Low trigger under Qubes defaults
6. **`X44-0142-06` (`xen/arch/x86/hvm/vmsi.c:734`, `defect: medium`, `trigger under Qubes defaults: low`) — Duplicate of wave chunk `XF44-0039` (`LEAD X44-0039-02`):**
   During live PCI hot-attach (`qvm-pci attach` -> `assign_device()` -> `pdev_msix_assign()` -> `msixtbl_init(d)`), `d` is not paused and `hvm_next_io_handler(d)` increments `d->arch.hvm.io_handler_count` on a zeroed slot (`type == 0 == IOREQ_TYPE_PIO`, `ops == NULL`) before `msixtbl_init()` writes `handler->type` and `handler->ops`, allowing a concurrently running guest vCPU executing PIO/MMIO to dereference `NULL` in `hvm_find_io_handler()`. Unfixed in `r44`, `r43`, and `dev-qubes`.

## Models Used (from session transcripts)

- **Initial run (`attempt-1`, rows 1-5 of `LEDGER.tsv`):** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), with retry fallback turns on `ai-gateway/gemini/gemini-4-carbon`.
- **Resumed run (source-order audit of lines 1-1098, rows 6-38 of `LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, variant/duplicate checks, and `SUMMARY.md`):**
  - Finding & function-by-function ledger audit (rows 6-22): `ai-gateway/gemini/gemini-4-neon` (`xhigh`).
  - Function-by-function ledger audit (rows 23-38), bug-class pass (`CHECKLIST.md`), lead verification, `xenidx.py` variant search, `r43`/`dev-qubes`/tracker duplicate search (`FINDINGS.md`), and `SUMMARY.md`: `ai-gateway/gemini/gemini-4-carbon` (automatic retry fallback after `ai-gateway/gemini/gemini-4-neon` provider error).
