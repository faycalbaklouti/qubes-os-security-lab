# Bug-Class Checklist: X44-0162

Chunk: `X44-0162` | tree: `r44` | class: `G`
Files: `xen/drivers/passthrough/vtd/dmar.c:1-1263` (38 functions), `xen/drivers/passthrough/vtd/extern.h:1-115` (2 inline functions).

## Scope.tsv Reachability Verification

`scope.tsv` describes `dmar.c` and `extern.h` as reachable via:
"PCI passthrough to sys-net/sys-usb: IOMMU mappings and fault handling for device DMA, pirq and MSI binding from the stub domain, EOI and MSI-X table writes from the qube, interrupts from the device."

Cross-checking every function in `r44`:
- What matches `scope.tsv`:
  - `acpi_ioapic_device_match` (`dmar.c:122-131`), `ioapic_to_drhd` (`dmar.c:133-140`), and `ioapic_to_iommu` (`dmar.c:142-150`) are reached during runtime IO-APIC RTE reads/writes (`io_apic_read_remap_rte`, `io_apic_write_remap_rte`), including legacy INTx masking/unmasking/EOI for passthrough devices in driver domains (`sys-net`/`sys-usb`) and stub domains.
  - `acpi_find_matched_drhd_unit` (`dmar.c:193-235`) is reached via `msi_msg_write_remap_rte` (`intremap.c:619`) on MSI/MSI-X setup/teardown and posted-interrupt updates (`vmx_pi_update_irte`).
  - `is_igd_drhd` (`dmar.c:271-274`) is reached via `vtd_ops_preamble_quirk` / `vtd_ops_postamble_quirk` during VT-d IOTLB flushes for passthrough domain page-table updates.
  - `map_vtd_domain_page` (`extern.h:80-83`) and `unmap_vtd_domain_page` (`extern.h:85-88`) are reached throughout VT-d DMA mapping/unmapping, queued invalidation, and interrupt remapping.
- Where `scope.tsv` is incomplete/wrong:
  - `intel_iommu_get_reserved_device_memory` (`dmar.c:1155-1181`) is directly reachable by ANY unprivileged HVM, PVH, or PV64 guest with ZERO PCI passthrough, via `__HYPERVISOR_memory_op(XENMEM_reserved_device_memory_map, arg)` (`xen/arch/x86/hvm/hypercall.c:22-37`, `xen/common/memory.c:1995-2020`, `xen/common/compat/memory.c:382-407`, `xen/drivers/passthrough/iommu.c:678-690`). `scope.tsv` omits this direct unprivileged hypercall path.
  - 24 of the 38 functions in `dmar.c` are `__init` boot-only functions freed after boot, and 8 additional non-`__init` functions (`acpi_hpet_device_match`, `hpet_to_drhd`, `hpet_to_iommu`, `acpi_find_matched_atsr_unit`, `drhd_to_rhsa`, `acpi_dmar_reinstate`, `acpi_dmar_zap`, `platform_supports_intremap`) are only called during boot, host ACPI S3 suspend/resume, kexec/reboot, Xen's internal HPET broadcast timer, or opt-in `ats=1` dom0 device setup.

## Per-Class Review

### a. Sizes, counts and indices from a guest: overflow, truncation, signedness, off-by-one, missing upper bound
- Checked all loops, bitmap operations, and arithmetic across `dmar.c:1-1263` and `extern.h:1-115`:
  - `intel_iommu_get_reserved_device_memory` (`dmar.c:1155-1181`): loop at `dmar.c:1162` expands `for_each_rmrr_device ( rmrr, bdf, i )` (`dmar.h:107-111`), which evaluates `(bdf = rmrr->scope.devices[idx])` BEFORE `idx < rmrr->scope.devices_cnt` on an array allocated for exact size `devices_cnt` `u16` elements (`dmar.c:325`, `dmar.c:1007`), reading 2 bytes past the heap object on every RMRR unit whose entries are all non-zero and terminating early if any entry has `bdf == 0`.
  - `intel_iommu_get_reserved_device_memory` (`dmar.c:1169-1171`): `PFN_UP(rmrr->end_address) - PFN_DOWN(rmrr->base_address)` relies on boot-time checks `base_address <= end_address` (`dmar.c:600`), `iommu_unity_region_ok` (`dmar.c:641`), and `mfn_valid` (`dmar.c:990`). If a firmware RMRR had page-aligned `base_address == end_address`, `nr == 0` (native `memory.c:1237` skips `nr == 0`; `compat/memory.c:27-54` does not).
  - `acpi_find_matched_drhd_unit` (`dmar.c:193-235`): `u8 bus` bounds `test_bit(bus, drhd->scope.buses)` (`dmar.c:228`) to `[0, 255]` inside `DECLARE_BITMAP(buses, 256)`; `for (i = 0; i < drhd->scope.devices_cnt; i++)` (`dmar.c:224`) checks bounds before indexing `drhd->scope.devices[i]`.
  - `acpi_find_matched_atsr_unit` (`dmar.c:237-254`): `u8 pdev->bus` bounds `test_bit` (`dmar.c:247`) within 256-bit `atsr->scope.buses`.
  - `dmar_scope_add_buses` (`dmar.c:56-65`, `__init`): `sub_bus &= 0xff` and `sec_bus > sub_bus` check (`dmar.c:59-61`) keep `set_bit` in `[0, 255]`.
  - `map_vtd_domain_page` (`extern.h:80-83`): `paddr_to_pfn(maddr)` shifts 64-bit `paddr_t` right by `PAGE_SHIFT` on Xen-internal table addresses.
  - Boot-only `__init` observations (not guest-reachable): `scope_device_count` (`dmar.c:285-301`) checks `scope->length < MIN_SCOPE_LEN` without checking `start + sizeof(*scope) <= end` or `start + scope->length <= end` on firmware ACPI DMAR; `add_one_user_rmrr` (`dmar.c:988-1000`) could wrap `base_iter` if cmdline `end_pfn == ULONG_MAX`, and its bitwise OR segment check `seg |= PCI_SEG(sbdf[idx]); if ( seg != PCI_SEG(sbdf[0]) )` (`dmar.c:1015-1020`) misses a secondary segment whose set bits are a subset of `sbdf[0]`'s segment.
- Leads produced: `X44-0162-01`.

### b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked every array and bitmap index in the chunk:
  - `scope->buses` (`dmar.c:64, 228, 247`): indexed by boot PCI bridge bus or Xen-owned `pdev->bus`.
  - `scope->devices[i]` (`dmar.c:225, 434, 536-538, 572-574, 766-768, 1017, 1162` via `dmar.h:110`): indexed by internal loop counters bounded by `devices_cnt`.
  - `user_rmrrs[nr_rmrr]` and `sbdf[idx]` (`dmar.c:958, 1017-1020, 1055-1058, 1226-1256`): boot-only `__init` Xen command-line parsing.
- No guest-controlled array index exists in `dmar.c` or `extern.h`.
- Leads produced: none.

### c. Guest memory read twice (double fetch); `copy_from_guest` / `copy_to_guest` / `__copy_*` / `guest_handle_okay`
- Checked `dmar.c:1-1263` and `extern.h:1-115`: neither file accesses guest memory or calls any guest-copy helper directly.
- Checked the direct hypercall callers reaching `dmar.c:1155`: `xen/common/memory.c:1995-2020, 1227-1254` and `xen/common/compat/memory.c:382-407, 27-54`. Both perform a single `copy_from_guest(&grdm.map, arg, 1)`, validate `grdm.map.buffer` with `guest_handle_okay` / `compat_handle_okay` for `grdm.map.nr_entries` entries, and guard `__copy_to_guest_offset` / `__copy_to_compat_offset` with `grdm.used_entries < grdm.map.nr_entries`.
- Leads produced: none.

### d. Locking: missing lock, lock order, lock dropped before reuse, RCU, teardown races, use-after-free
- Checked all shared state in `dmar.c:46-54`: `acpi_drhd_units`, `acpi_rmrr_units`, `acpi_atsr_units`, `acpi_rhsa_units`, `acpi_satc_units` (`LIST_HEAD_READ_MOSTLY`), per-DRHD `ioapic_list` / `hpet_list`, `dmar_table`, `dmar_flags`, and `igd_drhd_address` (`__read_mostly`).
- Verified across `r44/xen/` that every list mutation (`list_add`, `list_add_tail`, `list_del`) and every `xfree`/`XFREE` on these lists occurs strictly inside `__init` functions before dom0 boots; all runtime functions perform read-only traversals.
- `acpi_dmar_reinstate` (`dmar.c:1125-1131`) and `acpi_dmar_zap` (`dmar.c:1133-1139`) use `write_atomic` and run only during boot, dom0 kexec/reboot, or host ACPI S3 suspend/resume.
- `map_vtd_domain_page` / `unmap_vtd_domain_page` (`extern.h:80-88`) hold no locks of their own and execute under callers' locks (`iommu->lock`, `iommu->intremap.lock`, `hd->arch.vtd.mapping_lock`, `pcidevs_lock`).
- Leads produced: none.

### e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, grant counts)
- Checked `dmar.c:1-1263` and `extern.h:1-115`: no domain, page, or grant reference counts are acquired or released in either file.
- `map_vtd_domain_page` / `unmap_vtd_domain_page` (`extern.h:80-88`) wrap `map_domain_page` / `unmap_domain_page` for Xen-allocated VT-d page-table, root, context, IRTE, and QI queue frames; callers pair maps and unmaps without page refcount manipulation.
- Leads produced: none.

### f. Error paths leaving state half-updated
- Checked all runtime functions in `dmar.c` and `extern.h`: every runtime function in `dmar.c` is read-only and mutates no persistent hypervisor state; `intel_iommu_get_reserved_device_memory` (`dmar.c:1155-1181`) only updates local `rmrr_cur` and returns `rc < 0` immediately on callback error.
- Checked boot-only `__init` error paths (unreachable by guests):
  - `disable_all_dmar_units` (`dmar.c:95-120`) frees `acpi_drhd_units`, `acpi_rmrr_units`, and `acpi_atsr_units`, but leaves `acpi_rhsa_units`, `acpi_satc_units`, and `drhd->{ioapic_list,hpet_list}` nodes allocated if boot DMAR parsing fails.
  - `acpi_parse_dev_scope` (`dmar.c:443-446`) frees `scope->devices` on `xmalloc` failure for IOAPIC/HPET entries, leaving earlier nodes linked on `drhd->{ioapic,hpet}_list`.
  - `acpi_parse_one_rmrr` (`dmar.c:658-665`) and `acpi_parse_one_satc` (`dmar.c:824-831`) do not free `rmrru`/`satcu` if `ret == 0` and `scope.devices_cnt == 0`.
  - `parse_rmrr_param` (`dmar.c:1229-1230, 1253-1261`) leaves `nr_rmrr` incremented if more than `MAX_USER_RMRR_DEV` comma-separated devices are supplied before returning `-EINVAL`.
- Leads produced: none.

### g. Hypercall continuations and preemption
- Checked the only hypercall-reachable loop in the chunk: `intel_iommu_get_reserved_device_memory` (`dmar.c:1162-1178`). It has no continuation/preemption check, but its iteration count is determined solely by host boot-time `acpi_rmrr_units` (firmware ACPI RMRRs plus at most `MAX_USER_RMRR=10` cmdline entries of `MAX_USER_RMRR_DEV=20` devices and `MAX_EXTRA_RESERVED_RANGES=20` Xen-internal entries) with no guest-controlled loop count. (By contrast, the sibling AMD implementation `amd_iommu_get_reserved_device_memory` in `xen/drivers/passthrough/amd/iommu_map.c:702-765`, outside this chunk, loops over `ivrs_bdf_entries` = 65,536 without preemption.)
- Leads produced: none.

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Checked all occurrences across `dmar.c:1-1263` and `extern.h:1-115`:
  - `dmar.c:851`: `ASSERT(iommu_enable || iommu_intremap);` inside `__init acpi_parse_dmar` (boot-only, compiled out in Qubes release builds where `CONFIG_DEBUG` is not set).
  - Zero `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` calls in `dmar.c` or `extern.h`.
  - `#define DEBUG` at `dmar.c:41` is unused by Xen's `ASSERT`/`dprintk` macros (which check `CONFIG_DEBUG`/`NDEBUG`).
- Leads produced: none.

### i. Data copied to a guest that wasn't fully initialised
- Checked `intel_iommu_get_reserved_device_memory` (`dmar.c:1169-1171`) and its callback `get_reserved_device_memory` (`xen/common/memory.c:1227-1254`, `xen/common/compat/memory.c:27-54`):
  - `struct xen_reserved_device_memory` has two `uint64_t` fields (`start_pfn`, `nr_pages`) with no padding holes; `struct compat_reserved_device_memory` has two `uint32_t` fields with no padding holes; `grdm.map` is initialized by `copy_from_guest` before `__copy_to_guest`. No uninitialized stack or padding bytes are copied.
  - However, host physical RMRR frame numbers (`PFN_DOWN(rmrr->base_address)`, page count) and host PCI SBDF matches are disclosed to unprivileged callers without authorization (tracked under class `k`).
- Leads produced: none (uninitialized-memory leaks); unauthorized host-data disclosure tracked under `X44-0162-02`.

### j. 32-bit compat translation; PV/HVM/PVH differences; other vCPUs' state
- Checked Qubes `r44/xen/.config`: `CONFIG_PV32` is not set, `CONFIG_COMPAT=y`, `CONFIG_HVM=y`.
- 64-bit HVM/PVH (`hvm_memory_op` -> `do_memory_op`), 32-bit HVM compat (`hvm_memory_op` -> `compat_memory_op`), and PV64 stub domains (`do_memory_op`) all reach `intel_iommu_get_reserved_device_memory` (`dmar.c:1155`) through `XENMEM_reserved_device_memory_map`. Both native and compat paths trigger `X44-0162-01` and `X44-0162-02`.
- Observed a minor native/compat discrepancy outside this chunk: `xen/common/memory.c:1237` skips entries with `nr == 0` (`if ( !nr ) return 1;`), while `xen/common/compat/memory.c:27-54` does not check `!nr`, and returns `-ERANGE` if `start_pfn` or `nr_pages` exceeds 32 bits.
- Neither `dmar.c` nor `extern.h` reads or modifies other vCPUs' state.
- Leads produced: `X44-0162-01`, `X44-0162-02` (both reachable on 64-bit HVM/PVH/PV64 and 32-bit HVM compat).

### k. XSM: privileged operation reachable without `xsm_*` check
- Checked all runtime entry points into `dmar.c` and `extern.h`:
  - `ioapic_to_drhd` / `ioapic_to_iommu`: direct `PHYSDEVOP_apic_read`/`write` checks `xsm_apic(XSM_PRIV, ...)` (`xen/arch/x86/physdev.c:387,401`); runtime guest/stubdom access occurs only indirectly via bound passthrough INTx IRQ masking/EOI using Xen-internal `IO_APIC_ID(apic)`.
  - `acpi_find_matched_drhd_unit` / `is_igd_drhd` / `map_vtd_domain_page` / `unmap_vtd_domain_page`: reached only indirectly through authorized passthrough MSI/IOMMU/page-table operations on Xen-owned `struct pci_dev` and table pointers.
  - `intel_iommu_get_reserved_device_memory` (`dmar.c:1155-1181`): reached from `do_memory_op` (`xen/common/memory.c:1995-2020`) and `compat_memory_op` (`xen/common/compat/memory.c:382-407`) via `XENMEM_reserved_device_memory_map` with NO `xsm_*` or privilege check anywhere on the path, despite `xen/include/public/memory.h:367,580-614` placing it under `#if defined(__XEN__) || defined(__XEN_TOOLS__)` as a toolstack interface ("so the toolstack can avoid using them") and only `libxl` calling it (`tools/libs/light/libxl_dm.c:393,405`). Any unprivileged HVM/PVH/PV64 guest can query all host RMRR physical address ranges (`XENMEM_RDM_ALL`) and probe arbitrary host PCI SBDFs (`flags=0`).
- Leads produced: `X44-0162-02`.

### l. The chunk's own XSA history
- Checked `xsa-history.tsv`:
  - `xen/drivers/passthrough/vtd/dmar.c`: no historical XSAs listed.
  - `xen/drivers/passthrough/vtd/extern.h`: `XSA-59` (`5786718fbaaf`), `XSA-304` (`6dacdcd439c1`), `XSA-321` (`62298825b9a4`), `XSA-400` (`8f41e481b485`), `XSA-402` (`8eafa2d871ae` / staging cache-flush series).
- Inspected those commits in `/srv/qubes-lab/repos/xen`: all five touched only function declarations/prototypes in `extern.h` for fixes implemented in `iommu.c`, `quirks.c`, and `intremap.c` (`pci_vtd_quirk` timing, SandyBridge superpage hiding, flush function pruning, direct device reassignment, non-coherent RAM cache flushing). `map_vtd_domain_page` and `unmap_vtd_domain_page` were later moved into `extern.h` as inline wrappers (`227475c278`). None of those XSA bug classes recur in `dmar.c` or `extern.h`.
- Leads produced: none.
