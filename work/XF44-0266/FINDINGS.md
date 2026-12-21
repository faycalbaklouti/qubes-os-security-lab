# Findings — X44-0266

No guest-reachable security vulnerabilities were found in chunk `X44-0266`. One clear memory-safety defect in `xen/arch/x86/cpu/mcheck/mcaction.c` (reachable only via Intel hardware `#MC` recovery or dom0 `XSM_PRIV` `do_mca` injection) is recorded below as a `code-note` lead (not a security issue under the Qubes OS threat model).

## LEAD X44-0266-01 | xen/arch/x86/cpu/mcheck/mcaction.c:84 | code-note: mc_memerr_dhandler dereferences NULL when rcu_lock_domain_by_id returns NULL

**Classification:** `code-note` (not security; hardware `#MC` or dom0 `XSM_PRIV` `do_mca` only).

**Defect description:**
In `mc_memerr_dhandler()`, when `offline_page(mfn, 1, &status)` reports `PG_OFFLINE_PENDING | PG_OFFLINE_OWNED` with an owner domain ID other than `DOMID_XEN` (`0x7FF2`) or `DOMID_COW` (`0x7FF3`), the function looks up the domain with `rcu_lock_domain_by_id(bank->mc_domid)` and guards the result only with `ASSERT(d)`:

```c
/* xen/arch/x86/cpu/mcheck/mcaction.c:71-93 */
        if ( status & PG_OFFLINE_OWNED )
        {
            bank->mc_domid = status >> PG_OFFLINE_OWNER_SHIFT;
            mce_printk(MCE_QUIET, "MCE: This error page is ownded"
                       " by DOM %d\n", bank->mc_domid);
            /*
             * XXX: Cannot handle shared pages yet
             * (this should identify all domains and gfn mapping to
             *  the mfn in question)
             */
            BUG_ON( bank->mc_domid == DOMID_COW );
            if ( bank->mc_domid != DOMID_XEN )
            {
                d = rcu_lock_domain_by_id(bank->mc_domid);
                ASSERT(d);
                gfn = get_gpfn_from_mfn((bank->mc_addr) >> PAGE_SHIFT);

                if ( unmmap_broken_page(d, mfn, gfn) )
                {
                    printk("Unmap broken memory %"PRI_mfn" for DOM%d failed\n",
                           mfn_x(mfn), d->domain_id);
                    goto vmce_failed;
                }
```

In release builds (`# CONFIG_DEBUG is not set` in Qubes `xen/.config`, which defines `NDEBUG` in `xen/include/xen/config.h:88-89`), `ASSERT(d)` compiles out completely. Execution continues with `d == NULL` into `unmmap_broken_page(NULL, mfn, gfn)` (`xen/arch/x86/cpu/mcheck/vmce.c:515-528`), which evaluates `is_hardware_domain(NULL)` (false), `mfn_valid(mfn)` (true), and then `is_hvm_domain(NULL)` (`xen/include/xen/sched.h:1219`: `d->options & XEN_DOMCTL_CDF_hvm`), causing an immediate ring-0 NULL pointer dereference (`#PF` -> hypervisor crash). Even if `unmmap_broken_page()` returned non-zero without dereferencing `d`, `mcaction.c:91` dereferences `d->domain_id` and `vmce_failed:` (`mcaction.c:141-142`) passes `NULL` to `domain_crash(d)` and `rcu_unlock_domain(d)`. In debug builds, `ASSERT(d)` crashes the hypervisor directly.

There are two concrete paths by which `rcu_lock_domain_by_id(bank->mc_domid)` returns `NULL`:

1. **Deterministic path (`dom_io` / `DOMID_IO` on low-1 MiB `E820_RAM` pages):**
   - During x86 boot, `xen/arch/x86/setup.c:1692` clamps `s = max_t(uint64_t, s, 1<<20);` so low-1 MiB `E820_RAM` pages (typically `0x00000..0x9fc00`) are never passed to `init_boot_pages()` or `init_domheap_pages()`; their `struct page_info` stays in `PGC_state_inuse` (`0`).
   - `arch_init_memory()` (`xen/arch/x86/mm.c:294-295`) assigns every frame `0 .. PFN_DOWN(MB(1)) - 1` to `dom_io` via `assign_io_page()` (`xen/arch/x86/mm.c:265-276`), setting `page_set_owner(page, dom_io)` and `page->count_info |= PGC_allocated | 1`.
   - `dom_io` (`DOMID_IO == 0x7FF1`, `xen/include/public/xen.h:591`) is a system domain: `domain_create(DOMID_IO, NULL, 0)` (`xen/common/domain.c:1167`) returns early at `domain.c:1003-1004` (`if ( is_system_domain(d) ) return d;`) before `domlist_insert(d)` at `domain.c:1076`, so `dom_io` is never present in `domain_hash`.
   - When `offline_page(mfn, 1, &status)` (`xen/common/page_alloc.c:1707-1809`) runs on a low-1 MiB `E820_RAM` frame, `mfn_valid(mfn)` is true, `is_xen_fixed_mfn(mfn)` is false, `page_is_offlinable(mfn)` (`xen/arch/x86/mm.c:422-425`) returns true because the e820 map marks conventional low RAM as `E820_RAM`, `mark_page_offline(pg, 1)` marks the frame `PGC_state_offlining | PGC_broken`, `page_get_owner_and_reference(pg)` (`xen/arch/x86/mm.c:2539-2560`) returns `dom_io`, `p2m_pod_offline_or_broken_hit(pg)` (`xen/arch/x86/mm/p2m-pod.c:421`) returns `0` because `dom_io->arch.p2m` is `NULL`, and `offline_page()` sets `*status = PG_OFFLINE_OWNED | PG_OFFLINE_PENDING | (DOMID_IO << PG_OFFLINE_OWNER_SHIFT) | PG_OFFLINE_BROKEN`, drops the page ref, and returns `0`.
   - `mc_memerr_dhandler()` extracts `bank->mc_domid = DOMID_IO` (`0x7FF1`), passes `bank->mc_domid != DOMID_XEN` (`0x7FF2`), and calls `rcu_lock_domain_by_id(DOMID_IO)`, which unconditionally returns `NULL`.

2. **Concurrent teardown race (Intel LMCE without CPU rendezvous):**
   - On Intel CPUs with `lmce_support`, `mce_softirq()` (`xen/arch/x86/cpu/mcheck/mce.c:1833-1838`) sets `bcast = mce_broadcast && !lmce = false`, so other CPUs are not held at `mce_inside_bar` while `mc_memerr_dhandler()` runs.
   - `offline_page()` (`xen/common/page_alloc.c:1770-1784`) reads `owner->domain_id` and immediately calls `put_page(pg)` without retaining a domain reference. If `owner` is dying and another CPU concurrently drops the domain's final reference and runs `domain_destroy()` -> `domlist_remove(owner)` (`xen/common/domain.c:1558`) before `mcaction.c:84`, `rcu_lock_domain_by_id(bank->mc_domid)` returns `NULL` and hits the same unchecked dereference.

**Path:**
- Hardware Intel SRAO/SRAR `#MC` (`entry_MC` -> `do_machine_check` -> `mcheck_cmn_handler` at `mce.c:440,540`) OR dom0 PV64 `do_mca()` (`mce.c:1337`, gated by `xsm_do_mca(XSM_PRIV)` at `mce.c:1362`) with `XEN_MC_msrinject` + `XEN_MC_inject_v2` / `XEN_MC_mceinject` -> `x86_mc_mceinject` (`mce.c:1257`, `int $0x12`)
- `raise_softirq(MACHINE_CHECK_SOFTIRQ)` (`mce.c:540`) -> `mce_softirq()` (`mce.c:1826,1871,1874`) -> `mctelem_process_deferred()` (`mctelem.c:210,259`)
- `mce_delayed_action()` (`mce.c:1789,1794`) -> `mce_action(NULL, mctc)` (`mce.c:1727,1766`)
- `intel_srao_dhandler()` (`mce_intel.c:317,332`) or `intel_srar_dhandler()` (`mce_intel.c:294,307`) -> `intel_memerr_dhandler()` (`mce_intel.c:268,274`)
- `mc_memerr_dhandler()` (`mcaction.c:31`) -> `offline_page()` (`mcaction.c:53`) -> `rcu_lock_domain_by_id(bank->mc_domid)` (`mcaction.c:84`) -> `ASSERT(d)` (`mcaction.c:85`, no-op under `NDEBUG`) -> `unmmap_broken_page(NULL, mfn, gfn)` (`mcaction.c:88` -> `vmce.c:515,528` -> `sched.h:1219` NULL dereference).

**Preconditions (with Qubes OS defaults):**
- Host CPU is Intel with `opt_mce` enabled (default: enabled in `mce.c`) and `ser_support` enabled (`intel_mce_dhandlers` registered in `mce_intel.c:849`; only Intel registers `mc_memerr_dhandler`).
- `# CONFIG_DEBUG is not set` (Qubes default in `xen/.config`), which defines `NDEBUG` (`xen/include/xen/config.h:89`) and compiles out `ASSERT(d)` (in debug builds `ASSERT(d)` still crashes the host).
- `# CONFIG_XSM is not set` (Qubes default in `xen/.config`), so `do_mca` injection requires dom0 (`XSM_PRIV`).
- Path 1 requires a real hardware Intel SRAO/SRAR memory error (or dom0 `do_mca` injection) targeting a low-1 MiB `E820_RAM` physical address assigned to `dom_io`.
- Path 2 additionally requires Intel `lmce_support` (`bcast == false`) and a concurrent `domain_destroy()` on another CPU between `offline_page()`'s `put_page()` and `rcu_lock_domain_by_id()`.

**Duplicate search:**
- Newest upstream tree (`/srv/qubes-lab/repos/xen`, branch `dev-qubes` HEAD `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`): `mcaction.c` is byte-identical to `r44`. `git log -L 80,95:xen/arch/x86/cpu/mcheck/mcaction.c` shows the last edit to lines 84-85 was commit `37c709a16f` (`x86: don't pointlessly use get_domain_by_id()`, 2021-01-07), which replaced `get_domain_by_id()` with `rcu_lock_domain_by_id()` and kept `ASSERT(d)` without a NULL check.
- `r43` comparison: `xen/arch/x86/cpu/mcheck/mcaction.c` is byte-identical between `r43` and `r44`.
- `xsa-history.tsv`: no historical XSAs touch `mcaction.c` or any other file in `xen/arch/x86/cpu/mcheck/`.
- Tracker (`/srv/qubes-lab/tracker`): grep for `mc_memerr_dhandler` and `mcaction.c` found no prior lead or advisory for this NULL pointer dereference (prior lanes `XF44-0026`, `XF44-0135`, `XF44-0122`, and `XV-003` only reference `mc_memerr_dhandler()` as a caller of `vmce.c`/`page_alloc.c`).
- Variant check (`xenidx.py similar r44:xen/arch/x86/cpu/mcheck/mcaction.c:mc_memerr_dhandler`, `xenidx.py query --tree r44 'rcu_lock_domain_by_id ASSERT NULL pointer dereference'`, and grep for `rcu_lock_domain_by_id` + `ASSERT` across `r44/xen`): the only other site in `r44/xen` pairing `rcu_lock_domain_by_id` with `ASSERT` is `late_hwdom_init()` (`xen/common/domain.c:557-558`), which looks up `dom0` (`0`) during boot under `CONFIG_LATE_HWDOM` where dom0 is guaranteed to exist.

**Ratings:**
- `defect: high` — Unchecked `NULL` return from `rcu_lock_domain_by_id()` is unconditionally dereferenced in hypervisor ring 0 (`unmmap_broken_page()` -> `is_hvm_domain(NULL)` -> `NULL->options`), crashing the host deterministically on any Intel SRAO/SRAR MCE touching a low-1 MiB `E820_RAM` (`dom_io`) frame and on an Intel LMCE teardown race; fixing it requires checking `if ( !d )` (and handling reserved/system domids `>= DOMID_FIRST_RESERVED`) instead of relying on `ASSERT(d)`.
- `trigger under Qubes defaults: low` — Not triggerable by an untrusted HVM/PVH qube, stub domain, or driver domain; requires either a real hardware Intel SRAO/SRAR memory error on a low-1 MiB `E820_RAM` page (or racing with `domain_destroy()` under LMCE) or a privileged dom0 `do_mca` injection.

---

## Non-lead observations (outside lead criteria)

Checked during the full line-by-line audit of all 5 files and confirmed not to meet either lead criterion (not guest-reachable and not a clear memory-safety bug inside chunk `X44-0266`):

- **`mcaction.c:114` -> `vmce.c:462` (`fill_vmsr_data`):** If an Intel SRAO MCE hits a page owned by a newly created HVM/PVH domain after `XENMEM_populate_physmap` but before `XEN_DOMCTL_max_vcpus` creates `d->vcpu[0]`, `fill_vmsr_data()` in `vmce.c` (outside this chunk, covered by `X44-0026`) reads `struct vcpu *v = d->vcpu[0]` and dereferences `v` without a NULL check.
- **`mcaction.c:141-142` (`vmce_failed:`):** When called from `intel_srar_dhandler` (where `*result` starts as `MCER_RESET`), crashing the affected domain on `vmce_failed` leaves `*result == MCER_RESET`, which escalates to `panic()` in `mce_delayed_action()` even when `unmmap_broken_page()` already isolated the page (recovery policy, not memory safety).
- **`barrier.c` (`mce_barrier_init`, `mce_barrier_dec`, `mce_barrier`):** Three exported helpers have zero callers in `r44`; `mce_barrier_enter`/`mce_barrier_exit` compare `atomic_read(&bar->val)` against `num_online_cpus()`, which is vulnerable to a hang if broadcast `#MC` coincides with dom0 CPU hotplug (not memory safety).
- **`amd_nonfatal.c:205`:** Boot-only `amd_nonfatal_mcheck_init()` uses `rdmsrl(MSR_IA32_MCx_MISC(4), value)` rather than `rdmsr_safe()` when `X86_FEATURE_SVM` is present without checking `nr_mce_banks > 4` (boot-only hardware quirk, not memory safety).
- **`mce-apei.c:91-129`:** `apei_read_mce`, `apei_check_mce`, and `apei_clear_mce` are dead `#ifndef NDEBUG` code, not compiled under Qubes release config (`# CONFIG_DEBUG is not set`), and were removed in upstream Xen commit `c6bd6cd2db` (`x86/apei: Fully remove dead code`).
