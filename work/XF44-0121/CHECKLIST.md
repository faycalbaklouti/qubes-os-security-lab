# Bug-Class Checklist — X44-0121 (`xen/arch/x86/mm/p2m-ept.c:1489-1628`)

Scope: all five functions in chunk `X44-0121` (`r44`), plus non-function lines (`1489`, `1576-1577`, `1591`, `1618-1628`):
- `memory_type_to_str` (`1490-1503`)
- `ept_dump_p2m_table` (`1505-1570`)
- `setup_ept_dump` (`1572-1575`)
- `p2m_init_altp2m_ept` (`1578-1590`)
- `p2m_find_altp2m_by_eptp` (`1592-1617`)

## a. Sizes, counts and indices from a guest
- `memory_type_to_str` (`p2m-ept.c:1490-1503`): checked parameter `unsigned int x` indexing `memory_types[8][3]`. Sole caller `ept_dump_p2m_table` (`p2m-ept.c:1557-1558`) passes `ept_entry->emt`, a 3-bit unsigned bitfield (`xen/arch/x86/include/asm/hvm/vmx/vmx.h:27`, range `0..7`), always `< ARRAY_SIZE(memory_types)` (`8`). Every returned string literal (`"UC"`, `"WC"`, `"WT"`, `"WP"`, `"WB"`, `"??"`, or `"?"`) contains at least 2 valid bytes (`[0]` and `[1]`), so the caller's `[0]` and `[1]` indexing at lines `1557-1558` stays within bounds (with `?: ept_entry->emt + '0'` handling `[1] == '\0'` for `"?"`).
- `ept_dump_p2m_table` (`p2m-ept.c:1505-1570`): checked loop cursor `gfn` (`0 .. p2m->max_mapped_pfn`), step `1UL << order` (`order = i * EPT_TABLE_ORDER`, `i` in `0..ept->wl`, `ept->wl == 3`, `EPT_TABLE_ORDER == 9`, so `order` in `{0, 9, 18, 27}`), and table index `gfn_remainder >> (i * EPT_TABLE_ORDER)` at lines `1537` and `1546`. `p2m->max_mapped_pfn` is updated only in `ept_set_entry` (`p2m-ept.c:963-966`) after the GAW check `(u64)gfn >> ((ept->wl + 1) * EPT_TABLE_ORDER)` (`p2m-ept.c:824`), keeping `gfn < (1UL << 36)` for 4-level EPT, index `< 512`, and `gfn += 1UL << order` free of wraparound.
- `setup_ept_dump` (`p2m-ept.c:1572-1575`): checked constant key `'D'` (`68 < ARRAY_SIZE(key_table) == 128`).
- `p2m_init_altp2m_ept` (`p2m-ept.c:1578-1590`): checked `unsigned int i` against `d->arch.altp2m_p2m` (size `d->nr_altp2m`) and `d->arch.altp2m_eptp` / `d->arch.altp2m_visible_eptp` (size `MAX_EPTP == 512`, `asm/domain.h:275-276`). Both callers (`p2m_init_altp2m_by_id` at `altp2m.c:408` and `p2m_init_next_altp2m` at `altp2m.c:435`) bound `i < d->nr_altp2m`, and `arch_sanitise_domain_config` (`xen/arch/x86/domain.c:727`) bounds `d->nr_altp2m <= MAX_NR_ALTP2M == MAX_EPTP`. Checked `ept->mfn = pagetable_get_pfn(p2m_get_pagetable(p2m))` (`p2m-ept.c:1587`): 40-bit max x86_64 PFN fits in 52-bit `ept->mfn` (`vmcs.h:39`).
- `p2m_find_altp2m_by_eptp` (`p2m-ept.c:1592-1617`): checked loop `for ( i = 0; i < d->nr_altp2m; i++ )` against `d->arch.altp2m_eptp[i]` and `d->arch.altp2m_p2m[i]`, bounded by `d->nr_altp2m <= MAX_EPTP == 512`. Return value is either `< d->nr_altp2m` or `INVALID_ALTP2M` (`0xffff`).
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- `memory_type_to_str` (`p2m-ept.c:1502`): `memory_types[x]` is indexed by 3-bit `ept_entry->emt` only from the dom0/serial debug keyhandler `ept_dump_p2m_table`; not guest-controlled.
- `ept_dump_p2m_table` (`p2m-ept.c:1537,1546`): table indices derive from the sequential `gfn` scan in a dom0/serial-only keyhandler.
- `p2m_init_altp2m_ept` (`p2m-ept.c:1581,1588,1589`): all three array accesses (`d->arch.altp2m_p2m`, `d->arch.altp2m_eptp`, `d->arch.altp2m_visible_eptp`) wrap `i` in `array_index_nospec(i, d->nr_altp2m)` or `array_index_nospec(i, MAX_EPTP)`.
- `p2m_find_altp2m_by_eptp` (`p2m-ept.c:1600-1609`): `i` is a sequential loop counter `0 .. d->nr_altp2m - 1`, not a guest-supplied array index; `eptp` from VMCS `EPT_POINTER` is compared by equality against `ept->eptp`.
- Leads produced: none.

## c. Guest memory double fetch; `copy_from_guest` / `copy_to_guest` / `guest_handle_okay`
- Checked all five functions (`p2m-ept.c:1490-1617`): none call `copy_from_guest`, `copy_to_guest`, `__copy_*`, or touch guest handles. All memory accesses target hypervisor structures (`struct domain`, `struct p2m_domain`, `d->arch.altp2m_*`) or EPT page table pages mapped with `map_domain_page()`.
- Leads produced: none.

## d. Locking, RCU, races with vCPU or domain teardown, use-after-free
- `ept_dump_p2m_table` (`p2m-ept.c:1516-1569`): holds `rcu_read_lock(&domlist_read_lock)` across `for_each_domain(d)` and invokes `process_pending_softirqs()` at line `1563` (`xen/common/softirq.c:64` masks `RCU_SOFTIRQ` while `!rcu_quiesce_allowed()`, keeping `d` and the root page table alive until `complete_domain_destroy()`). Observed that `ept_dump_p2m_table` does not acquire `p2m_lock(p2m)` (or `p2m_read_lock`) while walking intermediate EPT tables via `ept_next_level()`, so a dom0-triggered debug key `'D'` can race with `hap_teardown()` (`p2m_teardown` + `hap_set_allocation(0)` at `hap.c:620-628`) or `ept_set_entry()` (`ept_free_entry` at `p2m-ept.c:995`) freeing intermediate EPT pages back to the allocator; however, `'D'` (`diagnostic = 0`) is invocable only by dom0 (`XEN_SYSCTL_debug_keys`) or the physical serial console.
- `p2m_init_altp2m_ept` (`p2m-ept.c:1578-1590`): callers hold `altp2m_list_lock(d)` (`altp2m.c:411,433`) and `p2m_lock(p2m)` (`altp2m.c:373`), then `p2m_init_altp2m_ept` writes `d->arch.altp2m_eptp[...]` and `d->arch.altp2m_visible_eptp[...]` at lines `1588-1589`. Checked teardown synchronization against `hap_teardown()` (`xen/arch/x86/mm/hap/hap.c:590-610`) and entry point `do_altp2m_op()` (`xen/arch/x86/hvm/hvm.c:4600-4680`): `hap_teardown()` runs during `domain_kill()` -> `domain_relinquish_resources()` while `d` remains in `domain_hash` (kept referenced by `stubdom->target` until stubdom teardown at `xen/common/domain.c:1528-1529`), clears `d->arch.altp2m_active`, and calls `FREE_XENHEAP_PAGE(d->arch.altp2m_eptp)` and `FREE_XENHEAP_PAGE(d->arch.altp2m_visible_eptp)` **without** taking `altp2m_list_lock(d)`. Because `do_altp2m_op()` uses `rcu_lock_domain_by_any_id(a.domain)` with no `d->is_dying` check, a concurrent `HVMOP_altp2m` from a stubdom (when `altp2m` is configured) can race `hap_teardown()` into `p2m-ept.c:1588-1589` (NULL dereference or xenheap write-after-free). Also checked `p2m->ept.ad = hostp2m->ept.ad` (`p2m-ept.c:1585`): `p2m_activate_altp2m` does not hold `p2m_lock(hostp2m)`, while `ept_set_ad_sync()` (`p2m-ept.c:1293-1321`) holds `p2m_lock(hostp2m)` without `altp2m_list_lock(d)`, permitting a stale `ad` bit if PML is toggled concurrently with altp2m activation.
- `p2m_find_altp2m_by_eptp` (`p2m-ept.c:1592-1617`): acquires `altp2m_list_lock(d)` at line `1598` and releases it on all exit paths at line `1615`. Called only from `vmx_vmexit_handler()` (`xen/arch/x86/hvm/vmx/vmx.c:4269`) on a running vCPU of `d`; `domain_kill(d)` synchronously calls `domain_pause(d)` (`xen/common/domain.c:1319`) before `hap_teardown(d)`, preventing a teardown race here. Observed a non-security functional divergence: `ept_set_ad_sync()` (`p2m-ept.c:1316`) mutates `p2m->ept.ad` (bit 6 of `ept->eptp`) without updating `d->arch.altp2m_eptp[i]` or `d->arch.altp2m_visible_eptp[i]`, so if PML is toggled while `altp2m` + `VMFUNC` (without `#VE`) are active, `eptp == ept->eptp` at line `1608` fails after `VMFUNC` and `vmx_vmexit_handler` calls `domain_crash(v->domain)` (`vmx.c:4273`).
- Leads produced: `LEAD X44-0121-01`.

## e. Reference counts
- Checked all five functions (`p2m-ept.c:1490-1617`): none manipulate page refcounts (`get_page`/`put_page`), domain refcounts (`get_domain`/`put_domain`), or grant map counts.
- `ept_dump_p2m_table` (`p2m-ept.c:1516,1533,1565,1569`): checked RCU lock/unlock pairing (`rcu_read_lock` / `rcu_read_unlock`) and domain-page mapping pairing (`map_domain_page` at line `1533`, swapped by `ept_next_level` at `p2m-ept.c:360-361` only on `GUEST_TABLE_NORMAL_PAGE`, and `unmap_domain_page(table)` at line `1565` on every loop iteration).
- Leads produced: none.

## f. Error paths leaving state half-updated
- `memory_type_to_str` (`1490-1503`), `setup_ept_dump` (`1572-1575`), `p2m_init_altp2m_ept` (`1578-1590`): no error branches; `p2m_init_altp2m_ept` is `void` and runs at `altp2m.c:395` only after `p2m_init_logdirty` and `rangeset_merge` succeed.
- `ept_dump_p2m_table` (`1505-1570`): when `ept_next_level` returns `GUEST_TABLE_MAP_FAILED`, lines `1547-1564` are skipped and line `1565` still unmaps `table` before advancing `gfn`.
- `p2m_find_altp2m_by_eptp` (`1592-1617`): not-found path sets `i = INVALID_ALTP2M` and falls through `out:` to unlock `altp2m_list_lock(d)`.
- Leads produced: none.

## g. Hypercall continuations and preemption
- `ept_dump_p2m_table` (`p2m-ept.c:1527-1566`): not a guest hypercall; invokes `process_pending_softirqs()` every 100 valid entries (`p2m-ept.c:1562-1563`). Observed that empty-but-allocated L1 tables (where `is_epte_valid(ept_entry)` is false) do not increment `record_counter`, so scanning many cleared L1 pages does not call `process_pending_softirqs()` (dom0/serial debug key only).
- `p2m_init_altp2m_ept` (`p2m-ept.c:1578-1590`): O(1), no loops.
- `p2m_find_altp2m_by_eptp` (`p2m-ept.c:1592-1617`): bounded linear scan of at most `d->nr_altp2m <= 512` slots; no continuation or unbounded work.
- Leads produced: none.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()`
- `memory_type_to_str` (`p2m-ept.c:1501`): `ASSERT(x < ARRAY_SIZE(memory_types))` is compiled out in release builds (`CONFIG_DEBUG` unset in `xen/.config`), but the only caller supplies the 3-bit bitfield `ept_entry->emt` (`0..7`), which is always `< 8`.
- `ept_dump_p2m_table` (`p2m-ept.c:1540`): calls `ept_next_level()`, which contains `ASSERT(next_level)` (`p2m-ept.c:320`) and `ASSERT(index < EPT_PAGETABLE_ENTRIES)` (`p2m-ept.c:327`); both hold given `i > 0` and `max_mapped_pfn < (1UL << 36)` for `wl == 3`.
- `p2m_find_altp2m_by_eptp` (`p2m-ept.c:1612`): returning `INVALID_ALTP2M` causes `vmx_vmexit_handler` (`vmx.c:4273`) to call `domain_crash(v->domain)` (affects only the calling guest domain, not the host).
- No `BUG()`, `BUG_ON()`, or `panic()` calls exist in lines `1489-1628`.
- Leads produced: none.

## i. Data copied to a guest that wasn't fully initialised
- Checked all five functions (`p2m-ept.c:1490-1617`): none copy structures to a guest. In `p2m_init_altp2m_ept`, `struct p2m_domain` is zero-allocated via `xzalloc` (`p2m_init_one`), `ept->mt` and `ept->wl` are initialized in `ept_p2m_init` (`p2m-ept.c:1460,1463`), and `ept->ad` and `ept->mfn` are populated before writing `ept->eptp` to `altp2m_eptp` and `altp2m_visible_eptp`.
- Leads produced: none.

## j. 32-bit compat translation; PV / HVM / PVH differences; state of other vCPUs
- `CONFIG_PV32` is unset in `xen/.config`. A 32-bit HVM/PVH caller invoking `HVMOP_altp2m` enters `compat_altp2m_op` (`hvm.c:4954`) -> `do_altp2m_op`, which passes `unsigned int idx` to `p2m_init_altp2m_ept`; no compat struct layout enters `p2m-ept.c:1489-1628`.
- Checked PV64 stub domain vs target HVM domain interaction: `HVMOP_altp2m` is exposed to PV64 stub domains (`XSM_DM_PRIV` in `dummy.h:572,576`). Because `domain_pause(d)` during `domain_kill(d)` pauses only the target HVM domain's vCPUs and not the PV64 stub domain's vCPUs, the stub domain can invoke `do_altp2m_op` -> `p2m_init_altp2m_ept` concurrently with or after `hap_teardown(d)` (`LEAD X44-0121-01`).
- Checked other vCPUs of `d` during `p2m_init_altp2m_ept` (`p2m-ept.c:1588-1589`): `d->arch.altp2m_eptp[i]` is stored before `d->arch.altp2m_visible_eptp[i]` (hardware `EPTP_LIST_ADDR`), so under x86 TSO any vCPU switching to view `i` via `VMFUNC` sees an already-populated `altp2m_eptp[i]` and waits on `p2m_lock(p2m)` on EPT violation.
- `p2m_find_altp2m_by_eptp` is Intel VMX EPT-only (not reached on PV or AMD SVM).
- Leads produced: `LEAD X44-0121-01`.

## k. XSM checks for stub domains and driver domains
- `memory_type_to_str` and `ept_dump_p2m_table`: debug key `'D'` (`diagnostic = 0`) is reachable only via `XEN_SYSCTL_debug_keys` (`xen/common/sysctl.c:123-133`), gated by `xsm_sysctl(XSM_PRIV, op)` (`sysctl.c:45`, `dummy.h:177-182` -> dom0 only), or physical Xen serial console (`console.c:624`). No stubdom, driver domain, or HVM/PVH guest can trigger it.
- `setup_ept_dump`: `__init` function executed once at Xen boot from `start_vmx()` (`vmx.c:3138`), no runtime hypercall reachability.
- `p2m_init_altp2m_ept`: gated by `do_altp2m_op()` (`hvm.c:4619-4634`). Enabling altp2m requires `XEN_DOMCTL_createdomain` (`altp2m.nr > 0`, `XSM_PRIV`/dom0) and `HVM_PARAM_ALTP2M` (`xsm_hvm_param_altp2mhvm(XSM_PRIV, d)` at `hvm.c:4287`, dom0 only). When altp2m is enabled on a domain, `xsm_hvm_altp2mhvm_op()` (`dummy.h:562-580`) permits the domain's stubdom (`XSM_DM_PRIV`) in `external`, `limited`, and `mixed` modes and the guest itself (`XSM_TARGET`) in `mixed` mode, without checking `d->is_dying` (`LEAD X44-0121-01`).
- `p2m_find_altp2m_by_eptp`: VMEXIT path gated by `altp2m_active(v->domain)` and `SECONDARY_EXEC_ENABLE_VM_FUNCTIONS` (`vmx.c:4254-4256`); cannot be enabled by a guest or stubdom without dom0 configuring altp2m.
- Leads produced: `LEAD X44-0121-01`.

## l. Chunk's own XSA history (`xsa-history.tsv`)
- `xsa-history.tsv` records `XSA-60`, `XSA-125`, `XSA-304`, `XSA-321`, `XSA-328`, `XSA-346`, `XSA-366`, and `XSA-378` for `xen/arch/x86/mm/p2m-ept.c`.
- Checked upstream commits on `/srv/qubes-lab/repos/xen`:
  - `XSA-60` (`1c84d0467351`): removed `set_uc_mode` EMT logic and gated EPT initialization (including `setup_ept_dump` at `vmx.c:3119,3138`) on `cpu_has_vmx_pat`.
  - `XSA-125` (`c3c756bde3fe`), `XSA-304` (`59e89cdabc71`), `XSA-321` (`c23274fd0412`), `XSA-328` (`1104288186ee`), `XSA-346` (`83432adeb821`), `XSA-366` (`76d369d33179`, CVE-2021-27379 missed flush in XSA-321 backport), `XSA-378` (`d1bb6c97c31e`): all touched EPT entry construction/flushing/IOMMU sync earlier in `p2m-ept.c` (outside lines `1489-1628`).
  - Also checked security commits touching lines `1489-1628` and related altp2m teardown code: `5160dbd512` (Spectre v1 `array_index_nospec` in `p2m_init_altp2m_ept` — still complete in `r44` at lines `1581,1588,1589`), `06cf6cdab4` (dynamic `d->nr_altp2m` bounds in `p2m_init_altp2m_ept` and `p2m_find_altp2m_by_eptp`), and `0ec9b4ef31` (ballooning `#VE` info page fix in `vmx_vcpu_update_vmfunc_ve`, which already guards `d->arch.altp2m_visible_eptp` with `!d->is_dying` at `vmx.c:2485`, whereas `do_altp2m_op` / `hap_teardown` / `p2m_init_altp2m_ept` omit teardown synchronization and `d->is_dying` checks).
- Leads produced: `LEAD X44-0121-01`.
