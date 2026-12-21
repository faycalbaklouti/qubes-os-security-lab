# Summary — XF44-0156 (`X44-0156`, `xen/drivers/passthrough/amd/iommu_intr.c:1-790`)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 25 |
| `clean` | 14 |
| `lead` | 3 (producing 4 distinct leads) |
| `unreachable` | 8 |
| `not-built` | 0 |

`ledger_check.py X44-0156 LEDGER.tsv`: `OK X44-0156 rows=25`.

## Leads by Confidence

### High defect / Medium Qubes-default trigger
- **`X44-0156-01`** (`xen/drivers/passthrough/amd/iommu_intr.c:457`, `update_intremap_entry_from_msi_msg()`): Passes raw `bdf` instead of `req_id` to `alloc_intremap_entry()`, dereferencing NULL `ivrs_mappings[bdf].intremap_table` / `intremap_inuse` and crashing Xen when a stubdom (`XSM_DM_PRIV`) or driver domain maps MSI/MSI-X on an IVRS-aliased PCI device. Also, when IVRS has both a select/range and an alias entry under default `amd_iommu_perdev_intremap = true`, `ivrs_mappings[req_id].intremap_table` itself remains NULL (and distinct non-NULL tables hit `BUG_ON` at `:491-492`). Present in `r44`, `r43`, and `dev-qubes` HEAD (`119f9b8f47`); previously tracked internally as `S1B-02` (not yet submitted upstream; select+alias case is new).

### Medium defect / Medium Qubes-default trigger
- **`X44-0156-02`** (`xen/drivers/passthrough/amd/iommu_intr.c:150`, `alloc_intremap_entry()`): Bitmask alignment `(slot + nr - 1) & ~(nr - 1)` silently assumes `nr` is a non-zero power of two, and `update_intremap_entry_from_msi_msg()` guards `nr` only with debug-only `ASSERT(nr)` (`:456`). Because `allocate_pirq()` (`irq.c:2931-2959`) skips Multi-MSI count validation and power-of-two rounding when `pirq >= 0` (previously tracked as `EXP-U39-03`), a PV64 stubdom can pass a non-power-of-two `entry_nr` (e.g. `3` on a device with `msi_maxvec >= 4`) after pre-occupying IRTE slot 0 via MSI-X, obtaining unaligned IRTE slots (`offset = 1`) that fail `msi.c:219` `ASSERT` on debug builds and misroute vector 0 onto IRTE slot 0 on release builds. Present in `r44`, `r43`, and `dev-qubes` HEAD.

### High defect / Low Qubes-default trigger (dom0-only)
- **`X44-0156-03`** (`xen/drivers/passthrough/amd/iommu_intr.c:381`, `amd_iommu_read_ioapic_from_ire()`): Converts `reg` to `pin = (reg - 0x10) / 2` and indexes `ioapic_sbdf[idx].pin_2_idx[pin]` without checking `pin < nr_ioapic_entries[apic]` (and `ioapic_guest_read()` at `io_apic.c:2195` does not bound `reg`), allowing an unbounded out-of-bounds Xen heap read/crash. Identical variant confirmed in VT-d `io_apic_read_remap_rte()` (`vtd/intremap.c:399,406`). Dom0-only under Qubes defaults (`xsm_apic(XSM_PRIV)` at `physdev.c:387`); not previously in tracker. Present in `r44`, `r43`, and `dev-qubes` HEAD.

### Medium defect / Low Qubes-default trigger
- **`X44-0156-04`** (`xen/drivers/passthrough/amd/iommu_intr.c:431`, `update_intremap_entry_from_msi_msg()`): Teardown (`msg == NULL`) clears `intremap_inuse` and releases `intremap_lock` (`:432`) before calling `amd_iommu_flush_intremap()` (`:436-438`), while concurrent allocations set `fresh = true` (`:464`, also `update_intremap_entry_from_ioapic:305`) and skip flushing (`:472`, `:314`). Whenever an IRT is shared across concurrent callers (e.g. non-default `iommu=no-perdev-intremap`), a reclaimed slot can be programmed and fired before the prior IRTE is invalidated. Under Qubes defaults (`amd_iommu_perdev_intremap = true`), per-device IRTs, IOMMU groups, and `d->event_lock` serialize single-domain map/unmap. Present in `r44`, `r43`, and `dev-qubes` HEAD; not previously in tracker.

## `scope.tsv` Reachability Check
- `class G` is confirmed: PV64 stubdoms (`sys-net-dm`, `sys-usb-dm`) directly invoke `amd_iommu_msi_msg_update_ire()` via `PHYSDEVOP_map_pirq` / `unmap_pirq` (`XSM_DM_PRIV`), and HVM driver domains indirectly drive MSI setup and legacy INTx IO-APIC RTE updates (`amd_iommu_ioapic_update_ire()`).
- Parts of `scope.tsv`'s generic passthrough note do not apply to `iommu_intr.c`: it does not implement DMA page mappings or DMA/IO fault handling (`iommu_map.c`, `iommu_init.c`), does not run on device interrupt receipt, and guest MSI-X table MMIO writes do not enter it directly. Eight of 25 functions are unreachable from untrusted domains under Qubes defaults (3 `__init` boot-only, 2 boot/dom0 `XSM_PRIV` PCI plug/unplug, 3 console/dom0 `XSM_PRIV` debug keyhandler `'V'`).

## Model Record (from session transcript)
- Source review, caller tracing, 12-class checklist pass, upstream/r43/tracker duplicate checks, and variant search: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns in session transcript, zero refusal fallbacks).
- No patches, upstream submissions, or public prose were written (source review only).
