# Bug-Class Checklist — X44-0165 (`xen/drivers/passthrough/vtd/iommu.c:1486-2950`)

## Scope and Reachability Check vs `scope.tsv`
- `scope.tsv` lists `vtd/iommu.c` as class `G` ("PCI passthrough to sys-net/sys-usb: IOMMU mappings and fault handling for device DMA, pirq and MSI binding from the stub domain, EOI and MSI-X table writes from the qube, interrupts from the device").
- Within this chunk (`1486-2950`, 24 functions):
  - Directly guest/stub-domain reachable: only `intel_iommu_map_page` (`2072-2189`) and `intel_iommu_unmap_page` (`2191-2270`), via P2M/memory/grant hypercalls when `!iommu_use_hap_pt(d)`.
  - Indirectly exposed to passthrough-device fault state across S3 resume: `clear_fault_bits` (`2418-2438`).
  - Dom0-only (`XSM_PRIV` domctl/physdevop or dom0-driven teardown), boot-only (`__init`/`__hwdom_init`), or uncalled (`intel_iommu_lookup_page`): the remaining 21 functions. Pirq/MSI binding, EOI, MSI-X writes, and runtime fault-IRQ handling reside outside lines `1486-2950`.

## Bug-Class Pass (a–l)

### a. Sizes, counts, and indices (overflow, truncation, signedness, off-by-one, upper bounds)
- Checked `context_entries[devfn]` (`1522`, `1880`): `uint8_t devfn` indexes a 256-entry 4 KB context page; in bounds.
- Checked `intel_iommu_map_page` (`2079`, `2116`, `2151`, `2158`) and `intel_iommu_unmap_page` (`2198`, `2224`): `IOMMUF_order(flags)` / `order` is validated by `mapping_order()` (`iommu.c:301`) against `page_sizes` (orders 0, 9, 18 -> `level` 1..3); `LEVEL_MASK` is `511UL` (`iommu.h:235`), avoiding 32-bit shift overflow; `address_level_offset()` masks to `0..511`; `level_to_offset_bits(level + 1)` reaches at most 48 (< 64); `ept_set_entry` (`p2m-ept.c:824`) bounds `gfn` to 48 bits matching `DEFAULT_DOMAIN_ADDRESS_WIDTH`.
- Checked `adjust_irq_affinity` (`2449`): `node < MAX_NUMNODES` guards `node_to_cpumask(node)`.
- Checked `clear_fault_bits` (`2426-2432`): `end = reg + cap_num_fault_regs(iommu->cap)` adds a register count to a byte offset without multiplying by `PRIMARY_FAULT_REG_LEN` (16), while incrementing `reg += 16`.
- Checked `for_each_rmrr_device` call sites (`1708`, `2331`, `2387`, `2592`, `2831`, `2875`, `2897`, `2920`): macro is defined outside this chunk in `dmar.h` (known off-by-one already tracked in `work/H2-public-fixes`).
- Checked `intel_iommu_group_id` (`2949`): `PCI_BDF(bus, devfn)` is `0..0xffff`, non-negative in `int`.
- Leads: `X44-0165-05`.

### b. Guest-controlled array indices and speculation barriers (`array_index_nospec` / `evaluate_nospec`)
- Checked all array indexing in `1486-2950`: `context_entries[devfn]` (`1522`, `1880`) uses Xen-owned `uint8_t devfn` (dom0-only); `page[address_level_offset(...)]` (`2116`, `2166`, `2224`, `2250`) masks `dfn` with `& 0x1ff` (matching `amd_iommu_map_page` and `ept_set_entry`, where Xen does not apply `array_index_nospec` to 9-bit page-table indices).
- Leads: none.

### c. Guest memory access (double fetch, `copy_from_guest` / `copy_to_guest`, handles)
- Checked all 24 functions: none dereference guest handles or copy directly to/from guest memory (`iommu_do_pci_domctl` copies in `pci.c`, outside this chunk).
- Leads: none.

### d. Locking, lock ordering, RCU, teardown races, and use-after-free
- Checked `iommu->lock` vs `hd->arch.mapping_lock` order: `domain_context_mapping_one` (`1514`, `1554`) acquires `iommu->lock` then `hd->arch.mapping_lock`; no path in `vtd/` acquires them in reverse order, and `iommu->lock` is not taken inside flush helpers (`1895-1915`).
- Checked `domain_context_mapping_one` (`1532-1534`, `1563`, `1583`, `1675`): `rcu_lock_domain*` and `rcu_unlock_domain(prev_dom)` match on all return paths.
- Checked `intel_iommu_map_page` (`2093-2188`) and `intel_iommu_unmap_page` (`2214-2269`) against `iommu_free_pgtables()` (`x86/iommu.c:592-619`) and `iommu_clear_root_pgtable` (`2025-2032`): `queue_free_pt()` at `2184` and `2266` executes after `spin_unlock(&hd->arch.mapping_lock)` (`2175`, `2259`), bypassing `iommu_free_pgtables()`'s `spin_barrier(&hd->arch.mapping_lock)` and racing with its unlocked `page_list_remove_head(&hd->arch.pgtables.list)` and `free_domheap_page()`; `intel_iommu_unmap_page` also omits a `d->is_dying` check.
- Checked `intel_iommu_remove_device` (`2400-2407`) + `quarantine_teardown` (`2052-2070`): tears down quarantine page tables on phantom `devfn` before `pdev->devfn` is unmapped.
- Checked `reassign_device_ownership` (`2806-2814`): acquires `source->pci_lock` and `target->pci_lock` sequentially without nesting.
- Leads: `X44-0165-03`, `X44-0165-04`.

### e. Reference counts and memory/resource leaks
- Checked `rcu_lock_domain_by_id` / `rcu_lock_domain(dom_io)` in `domain_context_mapping_one` (`1532-1534`, `1562-1563`, `1582-1583`, `1674-1675`): balanced on all paths.
- Checked `map_vtd_domain_page` / `unmap_vtd_domain_page` in `domain_context_mapping_one` (`1521`, `1561`, `1581`, `1648`), `domain_context_unmap_one` (`1879`, `1885`, `1916`), `intel_iommu_map_page` (`2115`, `2133`, `2156`, `2165`, `2176`), `intel_iommu_unmap_page` (`2223`, `2229`, `2244`, `2249`, `2261`): balanced on all paths.
- Checked `iommu_alloc_domid` / `iommu_free_domid` (`1744-1748`, `1769-1773`, `1850-1855`, `2404-2406`): `iommu_free_domid` guards `DOMID_INVALID`; early release on phantom functions in `intel_iommu_remove_device` captured under `X44-0165-04`.
- Checked `vtd_setup` (`2647`, `2745`): `iommu_state` is not freed on boot-init error (one-time boot path).
- Leads: `X44-0165-04`.

### f. Error paths leaving state half-updated
- Checked `domain_context_mapping` (`1786-1848`): in `DEV_TYPE_PCI`, `find_upstream_bridge(seg, &bus, &devfn, &secbus)` (`1786`) overwrites `devfn` with the bridge's `devfn`, so rollback calls `domain_context_unmap(domain, devfn, pdev)` (`1833`) and `domain_context_mapping(pdev->domain, devfn, pdev)` (`1835`) act on the wrong BDF (leaving the device mapped to the failed domain), and line `1847` skips `pci_vtd_quirk(pdev)` when `bridge_devfn != pdev->devfn`.
- Checked `domain_context_unmap` (`1969`, `1982`, `1993`, `2005`, `2008`, `2022`): line `2022` returns `drhd` unconditionally instead of `ERR_PTR(ret)` when `ret != 0`, silently dropping unmap failures so `intel_iommu_remove_device` (`2384`) and `reassign_device_ownership` (`2795`) proceed as if unmap succeeded.
- Checked `domain_context_mapping_one` (`1533`, `1593-1597`): for two quarantined `DEV_TYPE_PCI` devices behind a shared bridge (`domain == dom_io`, `pdev == NULL`), `prev_dom == domain` returns early leaving the first device's quarantine page table on the bridge (dom0-only edge case).
- Checked `intel_iommu_assign_device` (`2897-2937`): rollback iterates all RMRRs of the device if an earlier RMRR fails (`-ENOENT` ignored; dom0-only).
- Leads: `X44-0165-01`, `X44-0165-02`.

### g. Hypercall continuations and preemption
- Checked `intel_iommu_map_page` (`2072-2189`) and `intel_iommu_unmap_page` (`2191-2270`): single-entry updates; `queue_free_pt` (`782`) walks at most 512 L2 entries for 1 GB (`order == 18`), bounded O(512), and `domu_max_order == 9` limits guests to `order == 9` (`level == 1`, O(1)). Multi-page loops and preemption live in `iommu_map`/`iommu_unmap`.
- Checked `quarantine_teardown` (`2064`): loops on `iommu_free_pgtables(dom_io) == -ERESTART`; dom0-only and basic quarantine has few pages (root + RMRR).
- Leads: none.

### h. `ASSERT()`-only checks (absent in release builds) and reachable `BUG()` / `BUG_ON()` / `domain_crash()` / `panic()`
- Release build has `CONFIG_DEBUG` unset (`xen/.config`).
- Checked `ASSERT`s (`1513`, `1595`, `1601`, `1603`, `1706`, `1869`, `1875`, `2044`, `2057`, `2062`, `2082`, `2204`, `2326`, `2738`): all verify Xen-internal invariants except `1595` (dom0 shared-bridge quarantine edge case noted in `f`).
- Checked `BUG_ON(pg_maddr < PAGE_SIZE)` in `intel_iommu_map_page` (`2163`) and `intel_iommu_unmap_page` (`2247`): only reached after `addr_to_dma_page_maddr` succeeded at `level - 1` under `mapping_lock`, so parent table at `level` must exist.
- Checked `domain_crash()` in `domain_context_unmap_one` (`1932`), `domain_context_unmap` (`1997`), `intel_iommu_assign_device` (`2933`): dom0-only error paths.
- Leads: none.

### i. Uninitialised data copied to guests
- Checked all 24 functions: none copy structures to guest memory.
- Leads: none.

### j. 32-bit compat, PV/HVM/PVH differences, and other vCPU state
- `CONFIG_PV32` is unset in Qubes `xen/.config`.
- Checked PV vs HVM/PVH paths in `intel_iommu_map_page` (`2086`), `intel_iommu_unmap_page` (`2207`), `vtd_ept_page_compatible` (`2302`), `vtd_setup` (`2694`): HVM/PVH domains with `iommu_use_hap_pt(d)` skip `intel_iommu_map_page`/`unmap_page`, while PV domains and HVM/PVH domains with `!iommu_use_hap_pt(d)` (disabled whenever any DRHD fails `vtd_ept_page_compatible` or `iommu=no-sharept`) execute them concurrently across foreign/stubdom vCPUs and `domain_kill()`.
- Leads: `X44-0165-03`.

### k. XSM checks (stub domain / driver domain privilege boundaries)
- Checked callers of all 24 functions against `xen/include/xsm/dummy.h` (Qubes runs with `CONFIG_XSM` unset):
  - `XEN_DOMCTL_assign_device` / `deassign_device` (`xsm_domctl`), `XEN_DOMCTL_get_device_group` (`xsm_get_device_group`), `PHYSDEVOP_manage_pci_add/remove` (`xsm_resource_plug_pci`/`unplug_pci`): all enforce `XSM_PRIV` (dom0 only).
  - `XENMEM_populate_physmap` / `decrease_reservation` / `exchange` (`xsm_memory_adjust_reservation`): enforces `XSM_TARGET`, permitting a stub domain to modify its target HVM domain's P2M/IOMMU page tables concurrently with `domain_kill()`.
- Leads: `X44-0165-03`.

### l. Chunk XSA history re-check
- Checked all 15 XSAs in `xsa-history.tsv` for `vtd/iommu.c` (`XSA-36, 59, 78, 302, 304, 321, 373, 378, 386, 390, 399, 400, 402, 445, 450`):
  - `XSA-59` (`5786718fba`) added `if ( !ret && devfn == pdev->devfn ) pci_vtd_quirk(pdev)` (`1847`) after `find_upstream_bridge()` mutated `devfn` -> incomplete fix (`X44-0165-01`).
  - `XSA-400` (`8f41e481b48`, `97af062b89d`, `14dd241aad8`) introduced three defects directly at its fixed sites: rollback using mutated `devfn` in `domain_context_mapping` (`1833`, `1835` -> `X44-0165-01`), unconditional `return drhd;` dropping `ret` in `domain_context_unmap` (`2022` -> `X44-0165-02`), and unguarded `quarantine_teardown`/`iommu_free_domid` on phantom functions in `intel_iommu_remove_device` (`2400-2407` -> `X44-0165-04`).
  - `XSA-302`, `XSA-304`, `XSA-321`, `XSA-373`, `XSA-378`, `XSA-386`, `XSA-390`, `XSA-399`, `XSA-402`, `XSA-445`, `XSA-450`: fixed sites within `1486-2950` checked and intact.
- Leads: `X44-0165-01`, `X44-0165-02`, `X44-0165-04`.
