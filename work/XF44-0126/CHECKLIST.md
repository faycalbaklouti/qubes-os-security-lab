# Bug-Class Checklist — X44-0126

Chunk: `xen/arch/x86/mm/paging.c:1-1012`, `xen/arch/x86/mm/physmap.c:1-101` (tree `r44`, 34 functions).

## Scope Note Cross-Check

`scope.tsv` notes for both files: `memory ops: XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured`.

Checks against the code in this chunk:
- `xen/arch/x86/mm/paging.c`: `scope.tsv` omits the direct hypercall entry point `do_paging_domctl_cont` (`__HYPERVISOR_paging_domctl_cont` / `__HYPERVISOR_arch_1`, `xen/include/hypercall-defs.c:296`), which is directly callable by any PV64, HVM64, or HVM32 guest and executes `copy_from_guest` and `rcu_lock_domain_by_id` before `xsm_domctl(XSM_PRIV)`. Conversely, `paging_domctl`, `paging_log_dirty_enable`, `paging_log_dirty_disable`, `paging_log_dirty_op`, `paging_log_dirty_init`, `paging_domain_init`, `paging_vcpu_init`, `paging_vcpu_teardown`, `paging_enable`, `paging_dump_domain_info`, `paging_dump_vcpu_info`, `paging_set_allocation`, `arch_get_paging_mempool_size`, and `arch_set_paging_mempool_size` are dom0-only or boot-only; `pagetable_dying` is unreachable because `CONFIG_SHADOW_PAGING` is disabled; `paging_update_nestedmode` is unreachable because nested virtualization is disabled by default; and `paging_mark_pfn_dirty`, `paging_mark_pfn_clean`, `paging_mark_dirty`, and `set_pfn_logdirty` return immediately unless dom0 enables `PG_log_dirty`.
- `xen/arch/x86/mm/physmap.c`: `guest_physmap_add_page` and `guest_physmap_remove_page` are reached by guests and stub domains not only via `XENMEM_*` hypercalls (`XENMEM_populate_physmap`, `XENMEM_decrease_reservation`, `XENMEM_exchange`, `XENMEM_remove_from_physmap`), but also via `GNTTABOP_transfer` (`grant_table.c:2348,2490,2498`, enabled by default via `opt_grant_transfer = true` when `CONFIG_PV=y`), which `scope.tsv` does not mention. `set_identity_p2m_entry` and `clear_identity_p2m_entry` are only reached from Xen boot and dom0 PCI assignment/deassignment (`iommu_identity_mapping`), not from driver domains.

## Bug-Class Checks

### a. Sizes, counts, and indices from a guest
- Checked `paging.c:81` (`paging_new_log_dirty_node`): constant loop `0..LOGDIRTY_NODE_ENTRIES-1` (512 * `sizeof(mfn_t)` = 4096 bytes = `PAGE_SIZE`).
- Checked `paging.c:134-178` (`paging_free_log_dirty_bitmap`): `i4`, `i3`, `i2` bounded by `LOGDIRTY_NODE_ENTRIES` (512); saved preemption indices `i3 + 1 <= 511` and `i4 + 1 <= 511` fit in 9-bit `PAGETABLE_ORDER` bitfields (`asm/domain.h:237-238`).
- Checked `paging.c:274-277` (`set_pfn_logdirty`): `L1_LOGDIRTY_IDX..L4_LOGDIRTY_IDX` (`asm/paging.h:162-169`) mask `pfn` with bitwise AND into `0..32767` and `0..511`; no out-of-bounds indexing possible for any 64-bit `pfn`.
- Checked `paging.c:459-462` and `496-510` (`paging_log_dirty_op`): `fault_count`/`dirty_count` clamped to `UINT32_MAX`; `sc->pages` is `uint32_t` and `pages` is `unsigned long`, so `sc->pages - pages + 7` cannot overflow 64-bit arithmetic and `bytes <= PAGE_SIZE`.
- Checked `paging.c:969-972` and `979-988` (`arch_get_paging_mempool_size`, `arch_set_paging_mempool_size`): `total_pages + p2m_pages` widened to `unsigned long` before `<< PAGE_SHIFT`; `size & ~PAGE_MASK` and `pages != (unsigned int)pages` reject misaligned or overflowing sizes.
- Checked `physmap.c:38` (`guest_physmap_add_page`): `1UL << page_order` bounded by callers (`max_order(curr_d) <= MAX_ORDER` in `memory.c:242,680`, `CONFIG_DOMU_MAX_ORDER = 9`; `0` in `grant_table.c:2490,2498` and `domain.c:1080`). `gfn_x(gfn) + i` is written to `machine_to_phys_mapping[mfn + i]` on PV without range check (relevant when combined with the ownership race in `X44-0126-02`).
- Leads: none directly (interacts with `X44-0126-02`).

### b. Guest-controlled array indices without nospec hardening
- Checked `paging.c:291,299,307,315` (`set_pfn_logdirty`): `i1..i4` are computed via bitwise masking (`& ((1<<15)-1)` and `& 511`), not conditional bounds checks, preventing speculative out-of-bounds access.
- Checked `paging.c:82,136,143,149,153,168,483,487,494`: loop indices bounded by constant `LOGDIRTY_NODE_ENTRIES` and dom0/teardown-only paths.
- Checked `paging.c:742` (`do_paging_domctl_cont`): `rcu_lock_domain_by_id(op.domain)` hashes `op.domain` via `DOMAIN_HASH(dom)` (power-of-2 modulo in `domain.c:1216`) without speculative OOB.
- Checked `physmap.c:47`: `mfn_x(mfn) + i` comes from the hypervisor page allocator (`alloc_domheap_pages` / `steal_page`), bounded by `page_order <= max_order`.
- Leads: none.

### c. Guest memory read twice (double fetch) and guest handle copy helpers
- Checked `paging.c:500-504` (`paging_log_dirty_op`): uses `copy_to_guest_offset` and `clear_guest_offset` (checked handles; dom0-only).
- Checked `paging.c:735` and `768` (`do_paging_domctl_cont`): line 735 uses `copy_from_guest(&op, u_domctl, 1)` (single fetch into stack `op`, validating `guest_handle_okay(u_domctl, 1)`); line 768 uses `__copy_field_to_guest(u_domctl, &op, u.shadow_op)`, which stays within the already-checked struct range, though it executes unconditionally even when `xsm_domctl` fails with `-EPERM` (returning `-EFAULT` if `u_domctl` is read-only vs `-ESRCH` when the target domain does not exist).
- Checked `physmap.c:18-92`: performs no direct guest memory accesses (`gfn` is passed by value from `memory.c` and `grant_table.c`).
- Leads: `X44-0126-01`.

### d. Locking, lock ordering, RCU, teardown races, and use-after-free
- Checked `paging.c:37` (`mm_lock_level`) and every `paging_lock`/`paging_lock_recursive`/`paging_unlock` pair (`paging.c:107-199`, `280-328`, `437-561`, `951-956`, `990-995`): all lock acquisitions are balanced on every exit path.
- Checked `paging.c:742-763` (`do_paging_domctl_cont`): `rcu_lock_domain_by_id` is paired with `rcu_unlock_domain(d)` on all paths, and `domctl_lock_acquire` is paired with `domctl_lock_release`.
- Checked `paging.c:678-690` (`paging_domctl`): `d->arch.paging.preempt.{dom,op}` is checked outside `paging_lock(d)` and without `domctl_lock` for `CLEAN`/`PEEK` continuations (dom0-only race between concurrent dom0 threads).
- Checked `physmap.c:22-51` (`guest_physmap_add_page`): on the non-translated (PV) path, callers (`populate_physmap` at `memory.c:409`, `memory_exchange` at `memory.c:907`, `gnttab_transfer` at `grant_table.c:2490,2498`) assign pages to `d` without holding an extra hypervisor page reference; `guest_physmap_add_page` skips `get_page` completely when `!need_iommu_pt_sync(d)` (`physmap.c:40-41`) and drops `put_page_and_type` (`physmap.c:43`) before writing `set_gpfn_from_mfn` (`physmap.c:47`), allowing a concurrent `XENMEM_decrease_reservation` to free and reallocate the MFN to another domain whose M2P entry is then overwritten.
- Checked `physmap.c:57-92`: translated paths delegate to `p2m_remove_page`, `p2m_add_identity_entry`, and `p2m_remove_identity_entry`, which acquire `gfn_lock` (`p2m.c:615,1261,1301`).
- Leads: `X44-0126-02`.

### e. Reference counts
- Checked `paging.c:742,763`: `rcu_lock_domain_by_id`/`rcu_unlock_domain` balanced on every path.
- Checked `physmap.c:42-45`: `get_page_and_type(page, d, PGT_writable_page)` is balanced with `put_page_and_type(page)` when successful and takes no ref on failure (`return -EINVAL`), but fails to hold any reference across `set_gpfn_from_mfn` at `physmap.c:47` (and takes no reference at all when `!need_iommu_pt_sync(d)`).
- Leads: `X44-0126-02`.

### f. Error paths leaving state half-updated
- Checked `paging.c:109-113` (`paging_free_log_dirty_bitmap`): returns `0` when `log_dirty.top == INVALID_MFN` even if caller passed `rc < 0` (dom0-only; `hap_disable_log_dirty` always returns 0).
- Checked `paging.c:468-595` (`paging_log_dirty_op`): `out:` clears `preempt.dom`, unlocks `paging_lock`, unpauses `d`, and unmaps `l1..l4`; mid-operation `-EFAULT` during `CLEAN` leaves already-processed `l1` leaves cleared without resetting `dirty_count` or calling `ops->clean` (dom0-only).
- Checked `paging.c:799-801` (`paging_teardown`): ignores non-`-ERESTART` return values (such as `-EBUSY`) from `paging_free_log_dirty_bitmap`, which could leak log-dirty pages if dom0 abandoned a preempted `SHADOW_OP_CLEAN`/`PEEK` and destroyed the domain (dom0-only).
- Checked `physmap.c:38-48` (`guest_physmap_add_page`): if `need_iommu_pt_sync(d)` is true and `get_page_and_type` fails at `i > 0`, pages `0..i-1` retain writable type/IOMMU mappings and M2P entries while returning `-EINVAL` (not reachable by Qubes PV stubdoms, which have no PCI passthrough and thus `!need_iommu_pt_sync(d)`).
- Leads: none (dom0-only or non-Qubes-default edge cases noted above).

### g. Hypercall continuations and preemption
- Checked `paging.c:115-197` (`paging_free_log_dirty_bitmap`): preemption checks at L3 and L4 boundaries (`paging.c:156,171`), state preserved in `preempt.log_dirty.{i3,i4,done}` and `preempt.{dom,op}` under `paging_lock`.
- Checked `paging.c:439-568` (`paging_log_dirty_op`): preemption checks at L3 and L4 boundaries (`paging.c:521,532`), state preserved in `preempt.log_dirty.{i3,i4,done}` under `paging_lock`; domain stays paused across `-ERESTART`.
- Checked `paging.c:728-772` (`do_paging_domctl_cont`): creates continuation `__HYPERVISOR_paging_domctl_cont` on `-ERESTART` (`paging.c:765-767`); unprivileged guests are rejected before continuation creation, after leaking domain existence.
- Checked `physmap.c:38` (`guest_physmap_add_page`): unpreempted loop of `1UL << page_order` iterations, bounded by `max_order(curr_d)` (512 iterations for unprivileged domains under `CONFIG_DOMU_MAX_ORDER = 9`).
- Leads: `X44-0126-01`.

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Checked all `ASSERT()` sites in `paging.c` (`119, 187, 238, 366, 367, 566, 840-842, 883, 934, 949`): compiled out in Qubes release builds (`CONFIG_DEBUG` unset); no missing release-build validation found at these sites.
- Checked `paging.c:263` (`set_pfn_logdirty`): `BUG_ON(dirty && paging_mode_translate(d) && SHARED_M2P(pfn_x(pfn)))`. Directly safe for translated domains under normal operation (`CONFIG_MEM_SHARING` unset, callers validate GFNs), but can be triggered indirectly on a translated victim domain if a PV attacker corrupts its M2P entry to `SHARED_M2P_ENTRY` via `physmap.c:47` (`X44-0126-02`) while log-dirty is active (and `memory.c:861` has an analogous `BUG_ON(SHARED_M2P(gfn_x(gfn)))` even without log-dirty).
- Checked `paging.c:887` (`pagetable_dying`): `BUG()` in `#else` branch of `#ifdef CONFIG_SHADOW_PAGING`; unreachable because `hvm.c:5133` gates the sole caller on `paging_mode_shadow(d)` which compiles to `0` (`asm/paging.h:34`).
- Checked `physmap.c:1-101`: no `ASSERT`/`BUG`/`BUG_ON`/`domain_crash` macros in the file.
- Leads: `X44-0126-02` (indirect trigger of `BUG_ON` at `paging.c:263` and `memory.c:861`).

### i. Data copied to a guest that was not fully initialized
- Checked `paging.c:500-504` (`paging_log_dirty_op`): copies `l1` pages zeroed by `clear_domain_page` (`paging.c:67`) or zeroes guest memory via `clear_guest_offset` (dom0-only).
- Checked `paging.c:768` (`do_paging_domctl_cont`): `__copy_field_to_guest(u_domctl, &op, u.shadow_op)` copies from `op`, which was completely overwritten by `copy_from_guest(&op, u_domctl, 1)` at `paging.c:735`; no uninitialized stack padding is exposed.
- Checked `physmap.c:1-101`: no copies to guest memory.
- Leads: none.

### j. 32-bit compat translation; PV, HVM, and PVH path differences; other vCPUs
- Checked `hypercall-defs.c:296`: `paging_domctl_cont` is wired as `do` for PV64, PV32 (`CONFIG_PV32=n`), HVM64, and HVM32; 32-bit HVM guests execute the same `do_paging_domctl_cont` path and can trigger `X44-0126-01`.
- Checked PV vs HVM/PVH divergence in `physmap.c:22-54` (`guest_physmap_add_page`): HVM/PVH domains take the locked `p2m_add_page` path (`physmap.c:53`), whereas PV domains (including PV64 stub domains) take the unlocked `set_gpfn_from_mfn` path (`physmap.c:22-51`) without a page reference, creating the multi-vCPU or peer-domain (`GNTTABOP_transfer`) M2P race (`X44-0126-02`).
- Checked PV vs HVM/PVH divergence in `physmap.c:57-92`: `guest_physmap_remove_page` returns `0` for PV (handled via page ref/type teardown) and delegates to `p2m_remove_page` for HVM/PVH; `set_identity_p2m_entry`/`clear_identity_p2m_entry` handle PV via `iommu_legacy_{map,unmap}` and HVM/PVH via `p2m_{add,remove}_identity_entry`.
- Leads: `X44-0126-01`, `X44-0126-02`.

### k. XSM checks for stub domains and driver domains
- Checked `paging.c:742-746` (`do_paging_domctl_cont`): calls `rcu_lock_domain_by_id(op.domain)` and returns `-ESRCH` at line 744 before calling `xsm_domctl(XSM_PRIV, d, &op)` at line 746, allowing any unprivileged qube, stub domain, or driver domain to enumerate existing domids (unlike `do_domctl` at `xen/common/domctl.c:372`, which checks `is_control_domain(current->domain)` to mask `-ESRCH` as `-EPERM`).
- Checked all other `paging.c` domctl/sysctl entry points (`paging_domctl`, `arch_{get,set}_paging_mempool_size`, `paging_dump_*`): all gated by `XSM_PRIV` before entering this chunk.
- Checked `physmap.c` callers: `XENMEM_populate_physmap`/`decrease_reservation`/`exchange`/`remove_from_physmap` enforce `XSM_TARGET` (allowing self or stubdom-on-target); `GNTTABOP_transfer` enforces `xsm_grant_transfer(XSM_HOOK, d, e)` (allowing transfer between any two domains under dummy XSM, enabling an HVM qube + its 1-vCPU PV64 stub domain to trigger `X44-0126-02`).
- Leads: `X44-0126-01`, `X44-0126-02`.

### l. Chunk's own XSA history
Checked all historical XSAs touching `xen/arch/x86/mm/paging.c` (`xsa-history.tsv`: XSA-27, XSA-77, XSA-97, XSA-243, XSA-251, XSA-273, XSA-397, XSA-409, XSA-410, XSA-427, XSA-492; `physmap.c` has no historical XSAs):
- XSA-77 / XSA-97 (`95e6d8222468`, log-dirty preemption): preemption checks remain intact in `paging_free_log_dirty_bitmap` (`156, 171`) and `paging_log_dirty_op` (`521, 532`).
- XSA-251 (`b4d0218cff66`, `BUG_ON(SHARED_M2P)` for PV guests): fixed `paging.c:263` by adding `paging_mode_translate(d)`, assuming a PV guest cannot set a translated domain's M2P entry to `SHARED_M2P_ENTRY`; `X44-0126-02` (`physmap.c:47`) breaks that invariant via cross-domain M2P corruption.
- XSA-273 (`b76ec3946bf6`, PV L1TF forced shadow mode): `PG_SH_forced` only printed in `paging_dump_domain_info`; `CONFIG_SHADOW_PAGING` is disabled in Qubes.
- XSA-397 (`4f4db53784d9`, HAP VRAM tracking without global log-dirty): `hap_track_dirty_vram` no longer sets `PG_log_dirty`.
- XSA-409 (`22b20bd98c02`, `arch_{get,set}_paging_mempool_size`): overflow/alignment checks intact (`paging.c:969-988`).
- XSA-410 (`6b41622ae030`, `paging_final_teardown` locking/set-allocation): fix intact (`paging.c:811-845`).
- XSA-427 (`33fb3a661223`, shadow log-dirty pre-allocation): shadow paging disabled in Qubes.
- XSA-492 (`d9d275862242`, `xsm_domctl` consolidation) and follow-up commit `a89ca7890165` (`domctl: error code adjustment for unpriv callers`): `do_domctl` was fixed to return `-EPERM` instead of `-ESRCH` for unprivileged callers before XSM checks, while `do_paging_domctl_cont` (`paging.c:742-746`) retained `return -ESRCH;` even when commit `8884524080` updated line 746 the very next day.
- Leads: `X44-0126-01` (incomplete follow-up to XSA-492 / `a89ca7890165`), `X44-0126-02` (breaks XSA-251 invariant on `SHARED_M2P_ENTRY`).
