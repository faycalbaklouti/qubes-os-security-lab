# Bug-Class Checklist for Chunk X44-0159

Chunk files reviewed (tree `r44`):
- `xen/drivers/passthrough/ats.c:1-82`
- `xen/drivers/passthrough/ats.h:1-52`
- `xen/drivers/passthrough/iommu.c:1-766`
- `xen/drivers/passthrough/msi.c:1-101`

## a. Sizes, counts and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `mapping_order()` (`iommu.c:301-324`): `sizes` starts with bit `PAGE_SHIFT` (12, verified at boot by `ISOLATE_LSB(ops->page_sizes) != PAGE_SIZE` in `iommu.c:565`); loop shifts `sizes >> bit` so subsequent `bit` is in `[1, 51]` (`1UL << bit` never shifts by >= 64); `nr <= mask || (res & mask)` ensures `1UL << order <= nr` and alignment of `dfn | mfn`; max order on x86 is 18 (`PAGE_SIZE_1G`), fitting in `IOMMUF_order(n)` (`n & 0x3f`).
- Checked `iommu_map()` (`iommu.c:326-382`) and `iommu_unmap()` (`iommu.c:399-454`): loop `for ( i = 0; i < page_count; i += 1UL << order )` cannot wrap `i` because `mapping_order` bounds `1UL << order <= page_count - i`; preemption check `i > LONG_MAX - (1UL << order)` prevents signed `long` overflow when returning partial progress `i`.
- Checked `iommu_unmap()` (`iommu.c:424-425`): passes `flags | IOMMUF_order(order)` into `platform_ops->unmap_page`, whose third parameter is `unsigned int order` (`iommu.h:349-351`, `vtd/iommu.c:2192`, `amd/iommu_map.c:486`, `arm/iommu_helpers.c:55`). With `flags = IOMMUF_preempt` (`1u << 8 = 256`), `order` becomes `>= 256`, causing shift undefined behavior in `page_sizes >> order` and page-table level `29`.
- Checked `iommu_legacy_map()` (`iommu.c:384-397`) and `iommu_legacy_unmap()` (`iommu.c:456-465`): `long` return value narrowed to `int rc`; callers never pass `IOMMUF_preempt` (`iommu_legacy_unmap` hardcodes `flags = 0`, `iommu_legacy_map` callers only pass readable/writable), so only `0` or negative `-errno` is returned.
- Checked `iommu_iotlb_flush()` (`iommu.c:478-505`) and `iommu_iotlb_flush_all()` (`iommu.c:507-530`): early return on `!page_count || !flush_flags`, explicit `dfn_eq(dfn, INVALID_DFN)` check returning `-EINVAL`.
- Checked `iommu_add_extra_reserved_device_memory()` (`iommu.c:708-725`) and `iommu_get_extra_reserved_device_memory()` (`iommu.c:727-757`): boot-only `__init`, bounded by `nr_extra_reserved_ranges >= MAX_EXTRA_RESERVED_RANGES` (20).
- Checked `pdev_msi_init()` (`msi.c:21-73`): `msi.c:33` stores `pdev->msi_maxvec = multi_msi_capable(ctrl)` (`1U << MASK_EXTR(ctrl, PCI_MSI_FLAGS_QMASK)`). `PCI_MSI_FLAGS_QMASK` is 3 bits (`0..7`), allowing reserved encodings `6` (`64`) and `7` (`128`, including `0xffff` config reads) with no `<= 32` upper bound; downstream `arch/x86/msi.c:643,1310` computes `~(uint32_t)0 >> (32 - msi_maxvec)` (out-of-range shift) and `drivers/vpci/msi.c:287` asserts `pdev->msi_maxvec <= 32`. `msix_table_size(ctrl)` at `msi.c:67` masks 11 bits (`1..2048`), matching PCIe MSI-X limits.
- Checked `enable_ats_device()` (`ats.c:56-57`): `value & ATS_QUEUE_DEPTH_MASK ?: ATS_QUEUE_DEPTH_MASK + 1` produces `1..32`, fitting in `uint8_t` / `queue_depth`.
- Leads produced: `X44-0159-06`, `X44-0159-07`.

## b. Guest-controlled array indices without array_index_nospec() or evaluate_nospec()
- Checked all array indexing in all four files:
  - `extra_reserved_ranges[idx]` (`iommu.c:719-722, 736-750`): boot-only `__init` / `__initdata`, indexed by internal counter `0..nr_extra_reserved_ranges-1` (max 20), no guest-controlled index.
  - `test_bit(feature, dom_iommu(d)->features)` (`iommu.c:694`): no callers on x86 (only ARM `p2m.c:1529` with constant `IOMMU_FEAT_COHERENT_WALK`).
  - No other array indexing exists in `ats.c`, `ats.h`, `iommu.c`, or `msi.c`.
- Leads produced: none.

## c. Guest memory double fetch, unchecked copy_from_guest / copy_to_guest / __copy_* / guest_handle_okay
- Checked all four chunk files for guest memory copies: none of `ats.c`, `ats.h`, `iommu.c`, or `msi.c` directly calls `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay`.
- Traced guest-handle handoffs at chunk boundaries:
  - `iommu_do_domctl()` (`iommu.c:628-647`) forwards `u_domctl` to `iommu_do_pci_domctl()` (`pci.c:1758`), which only writes back via `__copy_field_to_guest` after `do_domctl()` copied the struct once at `domctl.c:322` and after `xsm_get_device_group()` succeeds.
  - `iommu_get_reserved_device_memory()` (`iommu.c:678-690`) passes opaque `ctxt` (`&grdm`) to `ops->get_reserved_device_memory`, called from `common/memory.c:2002-2016` and `common/compat/memory.c:389-403` after `copy_from_guest(&grdm.map, arg, 1)` and `guest_handle_okay`/`compat_handle_okay`.
- Leads produced: none.

## d. Locking, lock order, dropped locks, RCU, races with vCPU or domain teardown, use after free
- Checked `ats.c:24-66` (`enable_ats_device`) and `ats.c:68-82` (`disable_ats_device`) and their callers' locking of `iommu->ats_devices`:
  - `enable_ats_device()` and `disable_ats_device()` mutate `ats_list` (`list_add` at `ats.c:58`, `list_del` at `ats.c:78`) under `pcidevs_lock()`.
  - `enable_ats_device()` (`ats.c:35-59`) checks whether `pdev` is already on `ats_list` only inside `if ( value & ATS_ENABLE )`. If `ATS_ENABLE` was cleared in hardware (FLR, bus reset, D3cold->D0, or guest/device action) while `pdev` remains linked on `ats_list`, `enable_ats_device()` calls `list_add(&pdev->ats.list, ats_list)` a second time, corrupting `ats_list` into a cycle.
  - `disable_ats_device()` (`ats.c:72-78`) calls `list_del(&pdev->ats.list)` (poisoning `next`/`prev` with `LIST_POISON1`/`LIST_POISON2`) without clearing `pdev->ats.cap_pos` or checking whether `pdev` is still linked. After `iommu_dev_iotlb_flush_timeout()` (`pci.c:1738`) calls `disable_ats_device(pdev)` and `domain_crash(d)`, domain teardown via `domain_context_unmap()` (`vtd/iommu.c:1970-1971`) checks `ats_device(pdev, drhd) > 0` (capability presence only) and calls `disable_ats_device(pdev)` a second time, dereferencing `LIST_POISON`.
  - Also traced concurrent callers of `iommu_dev_iotlb_flush_timeout()` (`vtd/qinval.c:230,241`): `vtd/qinval.c:333` (`dev_invalidate_iotlb`) iterates `&iommu->ats_devices` without `pcidevs_lock()` while `disable_ats_device()` unlinks entries under `pcidevs_lock()`, and `vtd/qinval.c:230` checks `!pdev->broken` unlocked so two concurrent timeouts can both enter `iommu_dev_iotlb_flush_timeout()` -> `disable_ats_device(pdev)`.
  - Also traced AMD `amd_iommu_disable_domain_device()` (`pci_amd_iommu.c:420-421`): checks `pci_ats_device(pdev) && pci_ats_enabled(pdev)` before calling `disable_ats_device(pdev)`, so if hardware `ATS_ENABLE` was cleared before teardown, `pdev` is never unlinked from `iommu->ats_devices`.
- Checked `iommu_dump_page_tables()` (`iommu.c:242-265`): holds `rcu_read_lock(&domlist_read_lock)` around `for_each_domain(d)` and unlocks at `iommu.c:264`.
- Checked `iommu_map()` / `iommu_unmap()` / `iommu_teardown()` / `iommu_domain_destroy()` (`iommu.c:277-465`): per-domain page-table locking (`hd->arch.mapping_lock`) is taken inside VT-d and AMD `map_page`/`unmap_page` callbacks along with `d->is_dying` checks, and `iommu_domain_destroy()` runs only after domain death and refcount zero (or on failed `arch_domain_create`).
- Checked `pdev_msix_assign()`, `pdev_msi_init()`, `pdev_msi_deinit()`, `pdev_dump_msi()` (`msi.c:6-91`): callers hold `pcidevs_lock()` (or `pcidevs_trylock()` for `_dump_pci_devices`), and `msix->table_lock` is initialized before publishing `pdev->msix` at `msi.c:69`.
- Leads produced: `X44-0159-03`, `X44-0159-05`.

## e. Reference counts (get_page/put_page, get_domain/put_domain, rcu_lock_domain_by_id/rcu_unlock_domain, grant map counts)
- Checked all four chunk files for reference count acquisition/release: none of `ats.c`, `ats.h`, `iommu.c`, or `msi.c` calls `get_page`, `put_page`, `get_domain`, `put_domain`, or `rcu_lock_domain_by_id`.
- Checked `iommu_dump_page_tables()` (`iommu.c:248,264`): paired `rcu_read_lock(&domlist_read_lock)` and `rcu_read_unlock(&domlist_read_lock)` with no early exit leaking the RCU read lock.
- Checked caller handoffs: `do_domctl()` (`domctl.c:370,532`) releases its RCU domain lock at `domctl_out_unlock_rcuonly` on all returns from `iommu_do_domctl()`.
- Leads produced: none.

## f. Error paths that leave state half-updated
- Checked `iommu_domain_init()` (`iommu.c:196-240`): if `arch_iommu_domain_init(d)` succeeds and `platform_ops->init(d)` fails, `arch_domain_create()` (`arch/x86/domain.c:944`) invokes `iommu_domain_destroy(d)` -> `iommu_teardown(d)` + `arch_iommu_domain_destroy(d)`.
- Checked `iommu_map()` (`iommu.c:352-381`): on failure at offset `i`, rolls back `[dfn0, dfn0 + i)` via `iommu_unmap(d, dfn0, i, 0, flush_flags)`, calls `domain_crash(d)` for non-hwdom, and flushes all IOTLB entries if `page_count > 1` (clearing `*flush_flags` only if flush succeeded).
- Checked `iommu_unmap()` (`iommu.c:424-453`): on error records first `rc`, crashes non-hwdom and breaks (for hwdom continues unmapping remaining range), and calls `iommu_iotlb_flush_all()` if `page_count > 1`.
- Checked `pdev_msi_init()` (`msi.c:21-73`): if `xzalloc(struct arch_msix)` fails at `msi.c:42`, returns `-ENOMEM` and `alloc_pdev()` (`pci.c:344`) frees `pdev` without linking it into `alldevs_list`.
- Checked `disable_ats_device()` (`ats.c:68-82`): clears `ATS_ENABLE` and unlinks `pdev->ats.list` via `list_del()`, leaving `pdev->ats.cap_pos` non-zero and `ats.list` poisoned rather than clearing `cap_pos` / using `list_del_init()`.
- Leads produced: `X44-0159-03`.

## g. Hypercall continuations and preemption (guest counters, progress, unbounded work without preemption)
- Checked `iommu_map()` (`iommu.c:347-350`) and `iommu_unmap()` (`iommu.c:419-422`): when `IOMMUF_preempt` is set, checks `!(++j & 0xfff) && general_preempt_check()` every 4096 iterations and `i > LONG_MAX - (1UL << order)`, returning positive progress `i`. Because `j` starts at 0, preemption cannot return `0` on the first iteration. Callers passing `IOMMUF_preempt` (`identity_map`, `iommu_memory_setup`) are boot/hwdom-only.
- Checked `iommu_legacy_map()` (`iommu.c:384-397`) and `iommu_legacy_unmap()` (`iommu.c:456-465`): called without `IOMMUF_preempt`; guest callers pass `page_count = 1` (`grant_table.c`, `arch/x86/mm.c`) or `1UL << order` (`p2m-ept.c`, `p2m-pt.c`) where `mapping_order()` coalesces into superpages when supported.
- Checked `iommu_get_reserved_device_memory()` (`iommu.c:678-690`) called via unprivileged `XENMEM_reserved_device_memory_map` (`common/memory.c:2010`, `common/compat/memory.c:397`): no preemption support in `XENMEM_reserved_device_memory_map` (`start_extent` rejected if non-zero at `memory.c:1999`), `iommu_get_reserved_device_memory()`, or `amd_iommu_get_reserved_device_memory()` (`amd/iommu_map.c:702-765`), which iterates up to `ivrs_bdf_entries` (up to 65,536 BDFs) and acquires/releases `pcidevs_lock()` on every entry with `!iommu` (`amd/iommu_map.c:715-717`).
- Leads produced: `X44-0159-02`.

## h. Checks existing only as ASSERT(), and guest-reachable BUG(), BUG_ON(), domain_crash(), panic()
- Audited every `ASSERT`, `BUG_ON`, `domain_crash`, and `panic` in all four files:
  - `ats.c:29` `BUG_ON(!pos)`: panics host if `pci_find_ext_capability(pdev, PCI_EXT_CAP_ID_ATS)` returns 0 (e.g., TOCTOU config read failure / device in D3cold or reset when `ats=1`).
  - `ats.c:72` `BUG_ON(!pdev->ats.cap_pos)`: panics host if `disable_ats_device()` is called on a device where `enable_ats_device()` never set `cap_pos` (e.g., error-path `domain_context_unmap()`).
  - `ats.h:36` `BUG_ON(!pos)` in `pci_ats_enabled()`: panics host whenever `amd_iommu_flush_iotlb()` (`amd/iommu_cmd.c:288`, called via `amd_iommu_flush_all_iotlbs()` for every `pdev` in `d` without checking `pci_ats_device(pdev)`) runs on a domain with any non-ATS PCI device (or an ATS device returning `0xffffffff`) when `ats=1`.
  - `iommu.c:237` `ASSERT(!(hd->need_sync && hd->hap_pt_share))`: enforced by `iommu.c:235` (`hd->need_sync = !iommu_use_hap_pt(d)`).
  - `iommu.c:246` `ASSERT(iommu_enabled)`: keyhandler `'o'` only registered when `iommu_enabled` is true (`iommu.c:607`).
  - `iommu.c:308` `ASSERT(bit == PAGE_SHIFT)`: enforced at boot by `iommu.c:565` (`ISOLATE_LSB(ops->page_sizes) != PAGE_SIZE`).
  - `iommu.c:338` `ASSERT(!IOMMUF_order(flags))`: callers only pass `IOMMUF_readable`/`IOMMUF_writable`/`IOMMUF_preempt` (no order bits).
  - `iommu.c:390` `ASSERT(!(flags & IOMMUF_preempt))`: no caller of `iommu_legacy_map` passes `IOMMUF_preempt`.
  - `iommu.c:410` `ASSERT(!(flags & ~IOMMUF_preempt))`: release-compiled out, and even valid `IOMMUF_preempt` triggers `iommu.c:425` `flags | IOMMUF_order(order)` mismatch.
  - `iommu.c:368,440,501,526` `domain_crash(d)`: crashes only the failing non-hwdom domain `d` on unrecoverable IOMMU mapping/unmapping/IOTLB-flush errors (intended fail-safe isolation).
  - `iommu.c:581,598` `panic(...)`: boot-only inside `__init iommu_setup()`.
- Leads produced: `X44-0159-03`, `X44-0159-04`, `X44-0159-05`, `X44-0159-06`.

## i. Data copied to a guest that wasn't fully initialised (padding, partial structures)
- Checked all four files: no structures are directly copied to guest memory inside `ats.c`, `ats.h`, `iommu.c`, or `msi.c`.
- Checked boundary callers:
  - `common/memory.c:1242-1244` (`get_reserved_device_memory`, invoked via `iommu_get_reserved_device_memory`): `struct xen_reserved_device_memory rdm = { .start_pfn = start, .nr_pages = nr };` zero-initializes all fields (two 64-bit fields, no padding on x86_64; compat `xen/common/compat/memory.c:42` uses `compat_reserved_device_memory_t` with designated initializer).
  - `pci.c:1797` (`iommu_do_pci_domctl`, invoked via `iommu_do_domctl`): copies back `u.get_device_group` which was copied in from the guest at `domctl.c:322` (only `num_sdevs` updated) and gated by `xsm_get_device_group(XSM_PRIV, ...)`.
- Leads produced: none.

## j. 32-bit compat translation; PV, HVM, and PVH path differences; state of other vCPUs
- Checked `CONFIG_PV32` in Qubes `r44/xen/.config`: `# CONFIG_PV32 is not set` (PV32 disabled on Qubes OS; 32-bit HVM guests still reach `compat_memory_op()` -> `XENMEM_reserved_device_memory_map` at `common/compat/memory.c:382-407` -> `iommu_get_reserved_device_memory()`, which has the same missing XSM check as 64-bit `do_memory_op()`).
- Checked PV vs HVM vs PVH reachability:
  - `do_domctl()` (`hypercall-defs.c:278`) is enabled for PV, HVM, and PVH alike, so all three guest types reach `iommu_do_domctl()` (`iommu.c:634`) via `XEN_DOMCTL_get_device_group`.
  - `do_memory_op()` / `compat_memory_op()` is enabled for PV, HVM, and PVH alike, so all three guest types reach `iommu_get_reserved_device_memory()` (`iommu.c:678`) via `XENMEM_reserved_device_memory_map`.
  - `iommu_domain_init()` (`iommu.c:226-235`) sets `hap_pt_share` for HAP (HVM/PVH) domains and `need_sync = !iommu_use_hap_pt(d)` for PV or non-shared-PT HVM/PVH domains; both paths invoke `iommu_map`/`iommu_unmap`/`iommu_iotlb_flush` consistently.
- Checked concurrent vCPU state:
  - Two vCPUs in a driver domain issuing concurrent IOTLB flushes can race on `vtd/qinval.c:230` (`!pdev->broken` unlocked) into `iommu_dev_iotlb_flush_timeout()` -> `disable_ats_device()` (`ats.c:78`), and `dev_invalidate_iotlb()` (`vtd/qinval.c:333`) walks `ats_devices` concurrently with `disable_ats_device()`.
- Leads produced: `X44-0159-01`, `X44-0159-02`, `X44-0159-03`.

## k. XSM (privileged operations reached without the right xsm_* check)
- Checked every hypercall-reachable entry point in the chunk:
  - `iommu_do_domctl()` (`iommu.c:628-647`): reached from `do_domctl()` (`common/domctl.c:531-533`) for `XEN_DOMCTL_get_device_group` **before** `xsm_domctl()` (`domctl.c:550`). `iommu.c:634-635` tests `!(d ? is_iommu_enabled(d) : iommu_enabled)` and returns `-EOPNOTSUPP` **before** `iommu_do_pci_domctl()` (`pci.c:1776`) calls `xsm_get_device_group(XSM_PRIV, ...)`, defeating `domctl.c:372`'s anti-enumeration guard (`is_control_domain ? -ESRCH : -EPERM`) and leaking live non-IOMMU domids and per-domain IOMMU status to any unprivileged guest. (The other `iommu_do_domctl` callers at `domctl.c:921-925` — `assign_device`, `test_assign_device`, `deassign_device` — run after `xsm_domctl(XSM_PRIV, d, op)` at `domctl.c:550`.)
  - `iommu_get_reserved_device_memory()` (`iommu.c:678-690`): reached from `do_memory_op()` (`common/memory.c:1995-2020`) and `compat_memory_op()` (`common/compat/memory.c:382-407`) for `XENMEM_reserved_device_memory_map`, which is used only by dom0 `libxl` (`tools/libs/light/libxl_dm.c:393,405`) yet performs **no** `xsm_*` or privilege check in `do_memory_op()`, `compat_memory_op()`, `get_reserved_device_memory()`, or `iommu_get_reserved_device_memory()`.
- Leads produced: `X44-0159-01`, `X44-0159-02`.

## l. Chunk XSA history (XSA-36, XSA-80, XSA-207, XSA-302, XSA-306, XSA-400)
- **XSA-36 (`668635a35e65`)** — default `amd-iommu-perdev-intremap` to on: checked `parse_iommu_param()` (`iommu.c:129-134`); option remains boot-cmdline only and defaults to enabled in AMD IOMMU init.
- **XSA-80 (`552b7fcb9a70`)** — clear per-CPU `iommu_dont_flush_iotlb` on all error paths: grepped every reference to `iommu_dont_flush_iotlb` in `r44/xen/`:
  - Defined at `iommu.c:66`, read at `iommu.c:393` (`iommu_legacy_map`), `iommu.c:461` (`iommu_legacy_unmap`), `p2m-ept.c:977`.
  - Written only in `common/memory.c:530-538` (saved and unconditionally restored around `guest_physmap_remove_page`) and `common/memory.c:1024,1058` (`xenmem_add_to_physmap` sets it before the loop and unconditionally clears it at line 1058 with no `return`/`goto` inside lines 1025-1057). Fix remains complete.
- **XSA-207 (`93e143529086`)** — always call teardown callback in `iommu_domain_destroy`: checked `iommu.c:277-299`; `iommu_domain_destroy()` checks `is_iommu_enabled(d)` and unconditionally calls `iommu_teardown(d)` (which checks `hd->platform_ops`) and `arch_iommu_domain_destroy(d)`. Fix remains complete.
- **XSA-302 (`319f9a0ba94c`), XSA-306 (`ba2ab00bbb8c`), XSA-400 (`14dd241aad8a`)** — PCI device quarantining via `dom_io`, default quarantine enabled, per-device quarantine page tables:
  - Checked `iommu.c:38-52`: `CONFIG_IOMMU_QUARANTINE_BASIC=y` sets `iommu_quarantine = IOMMU_quarantine_basic` (1).
  - Checked `iommu.c:84-87`: `iommu=quarantine=scratch-page` parses correctly because `parse_boolean("quarantine", ...)` returns `< 0` for `scratch-page`, falling through to line 86.
  - Checked `iommu.c:532-548` (`iommu_quarantine_dev_init`, `iommu_quarantine_init`) and `iommu.c:597-598` (`iommu_setup` panics at boot if `iommu_quarantine_init()` fails, guaranteeing `dom_iommu(dom_io)->platform_ops` is initialized whenever `iommu_enabled` is true).
  - Checked interaction between XSA-302/306/400 quarantining and ATS (`ats.c`): when `ats=1` is set on Intel VT-d with `IOMMU_quarantine_basic`, deassigning a device to `dom_io` takes the `QUARANTINE_SKIP` branch (`vtd/iommu.c:2794`) -> `domain_context_unmap()` -> `disable_ats_device()`, which triggers the double `list_del` in `disable_ats_device()` after a Device-IOTLB timeout (`X44-0159-03`).
- Leads produced: `X44-0159-03`.
