# Findings — Chunk X44-0038 (`xen/arch/x86/hvm/hvm.c:4457-5464`, tree `r44`)

## LEAD X44-0038-01 | xen/arch/x86/hvm/hvm.c:5054 | hvmop_get_mem_type walks P2M via get_gfn_query_unlocked without p2m lock or d->is_dying check

- **Path from attacker:**
  1. Guest (any HVM/PVH qube on `DOMID_SELF`) or PV64 stub domain (on its target HVM domain) invokes hypercall `__HYPERVISOR_hvm_op` (`xen/include/hypercall-defs.c:272`, `xen/arch/x86/hvm/hypercall.c:105` / PV64 hypercall entry) with `op = HVMOP_get_mem_type`.
  2. `do_hvm_op()` (`xen/arch/x86/hvm/hvm.c:5113-5116`) dispatches to `hvmop_get_mem_type()`.
  3. `hvmop_get_mem_type()` (`xen/arch/x86/hvm/hvm.c:5037-5054`) acquires `d = rcu_lock_domain_by_any_id(a.domid)` (without checking `d->is_dying`), checks `xsm_hvm_param(XSM_TARGET, d, HVMOP_get_mem_type)` (`xen/include/xsm/dummy.h:84-95`, which allows both `d == current->domain` and `current->domain->target == d`), checks `is_hvm_domain(d)`, and calls `get_gfn_query_unlocked(d, a.pfn, &t)` (`xen/arch/x86/hvm/hvm.c:5054`).
  4. `get_gfn_query_unlocked()` (`xen/arch/x86/include/asm/p2m.h:541-548`) calls `_get_gfn_type_access(p2m_get_hostp2m(d), _gfn(gfn), t, &a, 0, NULL, 0)` (`locked = 0`), which invokes `p2m->get_entry()` (`ept_get_entry` at `xen/arch/x86/mm/p2m-ept.c:1008` on Intel, or `p2m_pt_get_entry` at `xen/arch/x86/mm/p2m-pt.c:768` on AMD) without holding `p2m_read_lock`.

- **What the attacker controls and what goes wrong:**
  ```c
  // xen/arch/x86/hvm/hvm.c:5037-5055
  d = rcu_lock_domain_by_any_id(a.domid);
  if ( d == NULL )
      return -ESRCH;

  rc = xsm_hvm_param(XSM_TARGET, d, HVMOP_get_mem_type);
  if ( rc )
      goto out;

  rc = -EINVAL;
  if ( !is_hvm_domain(d) )
      goto out;

  get_gfn_query_unlocked(d, a.pfn, &t);
  ```
  The attacker controls `a.domid` (`DOMID_SELF` or target HVM domain) and `a.pfn` (64-bit GFN). Because `hvmop_get_mem_type` takes no `p2m_read_lock` and does not check `d->is_dying`, two failure modes arise:
  1. **AMD NPT live 2-vCPU race (no stubdom or domain teardown required):** `p2m_pt_get_entry()` (`xen/arch/x86/mm/p2m-pt.c:867-934`) reads `*l2e` without `p2m_read_lock` and without caching the 64-bit entry in a local variable (`flags = l2e_get_flags(*l2e)` at line 873; `if ( flags & _PAGE_PSE )` at line 889; `mfn = l2e_get_mfn(*l2e)` at line 900; `l1e = map_domain_page(mfn)` at line 905; same double-read pattern on `*l4e` at lines 815/820 and `*l3e` at lines 831/861). Under `CONFIG_DOMU_MAX_ORDER = PAGETABLE_ORDER = 9` (`xen/arch/x86/include/asm/config.h:18`), a second vCPU of the same HVM/PVH guest can concurrently issue `XENMEM_populate_physmap` (or `XENMEM_exchange`) with `extent_order = 9` (`xen/common/memory.c:243,409` -> `p2m_add_page` -> `p2m_pt_set_entry` at `xen/arch/x86/mm/p2m-pt.c:705-740`), replacing an L2 pointer-to-L1-table entry (`_PAGE_PRESENT`, `!_PAGE_PSE`) with a 2 MiB `_PAGE_PSE` superpage MFN (or clearing it to `l2e_empty()` when unmapping an order-9 entry).
     - `shown`: If `*l2e` transitions from an L1-table pointer to a 2 MiB superpage entry between line 873 and line 900 (if the compiler reloads `*l2e` from memory across the intervening branches/calls), `p2m_pt_get_entry()` skips the `_PAGE_PSE` branch, reads the superpage's guest RAM MFN at line 900, and maps that guest RAM page via `map_domain_page(mfn)` at line 905 as an L1 NPT table, interpreting guest-controlled bytes as L1 entries (on debug builds, a crafted `p2m_ram_rw` entry with an invalid MFN trips `ASSERT(mfn_valid(mfn) || !p2m_is_any_ram(*t) || p2m_is_paging(*t))` at `p2m-pt.c:932`).
     - `inferred`: If `*l2e` is cleared to `l2e_empty()` (0) between lines 873 and 900, line 900 reads `mfn = 0` and line 905 maps physical frame 0 (host low memory, not owned by the guest) and returns its `p2m_flags_to_type` classification in `a.mem_type`.
  2. **Intel EPT and AMD NPT page-table Use-After-Free during `hap_teardown`/`p2m_teardown`:** During `domain_kill(d)` -> `domain_relinquish_resources(d)` -> `hap_teardown(d)` (`xen/arch/x86/mm/hap/hap.c:620`) -> `p2m_teardown(p2m_get_hostp2m(d), false, preempted)` (`xen/arch/x86/mm/p2m-basic.c:160-192`), `p2m_teardown` holds `p2m_lock(p2m)` (which does not synchronize with `get_gfn_query_unlocked`) and frees every intermediate EPT/NPT page via `d->arch.paging.free_page(d, pg)` -> `hap_free_p2m_page` -> `hap_free` (`xen/arch/x86/mm/hap/hap.c:265-270`). Because `d->is_dying` is true, `hap_free` immediately calls `free_domheap_page(pg)` (returning the page to the global Xen domheap with no RCU grace period) while `d` remains in `domlist`.
     - `shown`: A concurrent `hvmop_get_mem_type` caller (such as a stubdom calling on its target domain `d` if `domain_kill(d)` runs while the stubdom is not paused) walking L4 -> L3 -> L2 -> L1 in `ept_get_entry` (`p2m-ept.c:1040-1070`) or `p2m_pt_get_entry` (`p2m-pt.c:808-906`) can follow an intermediate table MFN after `free_domheap_page(pg)` has returned it to the global allocator.
     - `inferred`: If that freed domheap page is reallocated and overwritten with values containing an unmapped directmap MFN or an MFN with reserved physical address bits (`xen/arch/x86/domain_page.c:71-78,161`), `map_domain_page` followed by the table dereference triggers an unhandled Ring-0 `#PF` (Xen host crash); if it points to another domain's valid RAM MFN, `a.mem_type` leaks bit-classified `sa_p2mt`/`p2m_flags_to_type` values from arbitrary physical memory.

- **Preconditions under Qubes defaults (and unknowns):**
  - Mode 1 (AMD NPT live race): Any default Qubes HVM or PVH qube with >= 2 vCPUs on an AMD host (`amd1bm` / SVM+NPT). No special config or XSM change required. Unknown: whether GCC 14.3.1 `-O2` in the Qubes `xen-syms` release build actually emits two separate memory loads of `*l2e` between `p2m-pt.c:873` and `p2m-pt.c:900` (disassembly of `p2m_pt_get_entry` was not inspected here; needs lab/objdump verification).
  - Mode 2 (Intel EPT / AMD NPT teardown UAF): Requires a caller allowed by `xsm_hvm_param(XSM_TARGET)` (a stubdom targeting its HVM domain) to execute `HVMOP_get_mem_type` concurrently with `domain_kill(target)` -> `p2m_teardown(target)`. Under standard `libxl__domain_destroy` (`tools/libs/light/libxl_domain.c:1144-1159,1274`), `libxl__destroy_domid(&dds->stubdom)` runs first and calls `xc_domain_pause(stubdomid)` synchronously when the stubdom has no PCI devices, before `libxl__destroy_domid(&dds->domain)` begins tearing down the target; thus Mode 2 requires either destroying the target independently of the stubdom or delaying stubdom pause via async PCI teardown.

- **Decisive observation for a lab test:**
  - For Mode 1 on AMD (`amd1bm`): inspect `objdump` of `p2m_pt_get_entry` in Qubes's release `xen-syms` for distinct loads of `*l2e` between lines 873 and 900; in a 2-vCPU PVH/HVM qube, observe whether concurrent `HVMOP_get_mem_type(DOMID_SELF, gfn)` and order-9 `XENMEM_populate_physmap` on a 4K-mapped 2 MiB region returns an unexpected `mem_type` derived from guest RAM contents (or trips the `p2m-pt.c:932` ASSERT on a debug build).
  - For Mode 2 on Intel/AMD: verify whether replacing `get_gfn_query_unlocked(d, a.pfn, &t)` with `get_gfn_query(d, a.pfn, &t)` + `put_gfn(d, a.pfn)` (and checking `d->is_dying`) eliminates any concurrent P2M walk during `p2m_teardown` (observable under a debug/instrumented build or when target teardown runs while a remote `HVMOP_get_mem_type` loop executes).

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`, dev-qubes 4.23-unstable): `xen/arch/x86/hvm/hvm.c:5069` still calls `get_gfn_query_unlocked(d, a.pfn, &t)` untouched since `da25b27bd7` (2016-08-04, "x86/HVM: add new functions to get/set memory types").
  - `xsa-history.tsv`: no XSA has fixed `hvmop_get_mem_type` (XSA-92 fixed sibling `HVMOP_set_mem_type`, which was moved to `dm.c:set_mem_type` with locked `get_gfn_unshare`/`put_gfn`).
  - Tracker `/srv/qubes-lab/tracker`: `work/EXP-U19/covered-clean.md:57` briefly listed `HVMOP_get_mem_type` (`get_gfn_query_unlocked`) as clean without checking P2M locking or teardown UAF; no advisory, issue, or PR exists for this defect.

- **Comparison with `r43`:**
  - Identical code in `r43` at `xen/arch/x86/hvm/hvm.c:5033-5086` (`get_gfn_query_unlocked` at line 5061).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/hvm.c:hvmop_get_mem_type`:
    - `xen/arch/x86/hvm/dm.c:set_mem_type` (score 0.8551): uses locked `get_gfn_unshare` + `put_gfn` (`dm.c:262,265`); clean.
    - `xen/arch/x86/hvm/hvm.c:hvmop_get_param` (score 0.7472): does not walk P2M; clean.
    - `xen/arch/x86/hvm/mtrr.c:effective_mm_type` (score 0.7288): called on `current->domain` (`vcpu` of `d`), not a remote dying domain.
  - `xenidx.py query --tree r44 "unlocked p2m gfn lookup on remote domain without p2m lock or is_dying check"`:
    - `xen/arch/x86/include/asm/p2m.h:get_gfn_query_unlocked` (score 0.8207): audited all non-shadow callers across `r44`: `xen/common/memory.c:506` (`guest_remove_page`) already holds `get_gfn_query` (`memory.c:442`); `hvm/emulate.c`, `hvm/mmio.c`, `hvm/mtrr.c`, `hvm/vmx/vmx.c` operate on `current->domain` (though AMD NPT live race could also apply to `current->domain` callers of `get_gfn_query_unlocked` if `p2m_pt_get_entry` reloads `*l2e`); `xen/arch/x86/hvm/hvm.c:5054` is the only hypercall calling `get_gfn_query_unlocked` directly on an arbitrary/remote domain with no P2M lock.
    - `xen/arch/x86/mm/p2m-pt.c:p2m_pt_get_entry` (score 0.7758): confirmed non-atomic multi-reads of `*l4e`/`*l3e`/`*l2e` at lines 815/820, 831/861, 873/900.

- **Optional features/modes/parameters and Qubes defaults:**
  - `HVMOP_get_mem_type`: unconditionally compiled with `CONFIG_HVM=y` (`r44/xen/.config`) and enabled for all HVM/PVH domains and their stubdoms under dummy XSM (`# CONFIG_XSM is not set`).
  - `CONFIG_DOMU_MAX_ORDER`: `PAGETABLE_ORDER` (9, 2 MiB) in `xen/arch/x86/include/asm/config.h:18`; `memop-max-order` is not restricted by Qubes defaults.
  - AMD NPT (`p2m_pt_get_entry`) vs Intel EPT (`ept_get_entry`): depends on host CPU vendor (AMD Ryzen hosts such as `amd1bm` use NPT; Intel hosts use EPT).

- **Ratings:**
  - `defect: high` — Calling `get_gfn_query_unlocked()` from a hypercall handler without `p2m_read_lock` or a `d->is_dying` check violates P2M lifetime synchronization against `p2m_teardown()`/`hap_free()` and exposes unlocked non-atomic NPT walks on AMD.
  - `trigger under Qubes defaults: medium` — Directly reachable from any default 2-vCPU HVM/PVH qube on AMD hosts (pending compiler load-elision check on `p2m_pt_get_entry`); the Intel/AMD teardown UAF path via stubdom is gated by `libxl__domain_destroy` pausing the stubdom before target teardown in normal shutdowns.

---

## LEAD X44-0038-02 | xen/arch/x86/hvm/hvm.c:4600 | do_altp2m_op lacks d->is_dying check, allowing NULL dereference and UAF on freed altp2m_eptp after hap_teardown

- **Path from attacker:**
  1. A stub domain (`XSM_DM_PRIV` for target HVM domain `d` in `external`/`limited`/`mixed` altp2m modes) invokes `__HYPERVISOR_hvm_op` with `op = HVMOP_altp2m` (`xen/include/hypercall-defs.c:272`).
  2. `do_hvm_op()` (`xen/arch/x86/hvm/hvm.c:5174-5176`) calls `do_altp2m_op(arg)`.
  3. `do_altp2m_op()` (`xen/arch/x86/hvm/hvm.c:4600-4680`) resolves `d = rcu_lock_domain_by_any_id(a.domain)` without checking `d->is_dying`, passes `is_hvm_domain(d)`, `mode != XEN_ALTP2M_disabled`, `d->nr_altp2m != 0`, and `xsm_hvm_altp2mhvm_op()`, and enters `case HVMOP_altp2m_set_domain_state:` (or any other altp2m subop if `d->arch.altp2m_active` is still true during `hap_teardown`).
  4. `HVMOP_altp2m_set_domain_state` (`hvm.c:4663`) calls `p2m_init_altp2m_by_id(d, 0)` (`xen/arch/x86/mm/altp2m.c:403-419`), which dereferences `d->arch.altp2m_eptp[0]` (`altp2m.c:413`).

- **What the attacker controls and what goes wrong:**
  ```c
  // xen/arch/x86/hvm/hvm.c:4600-4635
  d = rcu_lock_domain_by_any_id(a.domain);
  if ( d == NULL )
      return -ESRCH;
  ...
  if ( (a.cmd != HVMOP_altp2m_get_domain_state) &&
       (a.cmd != HVMOP_altp2m_set_domain_state) &&
       !d->arch.altp2m_active )
  {
      rc = -EOPNOTSUPP;
      goto out;
  }
  ...
  // xen/arch/x86/mm/hap/hap.c:594-608
  if ( altp2m_active(d) )
      for_each_vcpu ( d, v )
          altp2m_vcpu_disable_ve(v);

  d->arch.altp2m_active = false;

  FREE_XENHEAP_PAGE(d->arch.altp2m_eptp);
  FREE_XENHEAP_PAGE(d->arch.altp2m_visible_eptp);
  ```
  `domain_kill(d)` (`xen/common/domain.c:1318-1352`) runs `domain_relinquish_resources(d)` -> `hap_teardown(d)` while `d` remains in `domlist` (removed only in `domain_destroy()` at `common/domain.c:1558` after `d->refcnt` reaches 0; a stubdom holding any foreign page mapping of `d` keeps `d` in `domlist` indefinitely even after `d->is_dying = DOMDYING_dead`). `hap_teardown` frees `d->arch.altp2m_eptp` and `d->arch.altp2m_visible_eptp` via `FREE_XENHEAP_PAGE` (which sets both pointers to NULL and frees the xenheap pages, without acquiring `altp2m_list_lock(d)`), while `d->arch.hvm.params[HVM_PARAM_ALTP2M]` and `d->nr_altp2m` remain non-zero.
  - `shown`: Calling `HVMOP_altp2m_set_domain_state` with `state = 1` on a dying/dead `d` after `hap_teardown` bypasses `!d->arch.altp2m_active` (`hvm.c:4612`), sets `d->arch.altp2m_active = true` (`hvm.c:4659`), and calls `p2m_init_altp2m_by_id(d, 0)` -> `d->arch.altp2m_eptp[0]` (`altp2m.c:413`), causing an immediate NULL-pointer dereference in Xen Ring 0 (host crash).
  - `shown`: Concurrent altp2m subops (`create_p2m`, `destroy_p2m`, `switch_p2m`, `set_visibility`) racing with `hap_teardown`'s unlocked `FREE_XENHEAP_PAGE` access freed xenheap pages (`altp2m_eptp` / `altp2m_visible_eptp`) -> Use-After-Free in Xen Ring 0.

- **Preconditions under Qubes defaults (and unknowns):**
  - Requires Intel VMX (`hvm_altp2m_supported()`) and dom0 creating the target domain with `altp2m` enabled (`HVM_PARAM_ALTP2M != XEN_ALTP2M_disabled` and `d->nr_altp2m > 0`).
  - Requires a remote caller permitted by `xsm_hvm_altp2mhvm_op` (e.g., stubdom with `XSM_DM_PRIV`) running while `d` is dying/dead in `domlist`. As noted in LEAD X44-0038-01, standard `libxl__domain_destroy` pauses the stubdom first unless target is destroyed independently or stubdom pause is delayed.

- **Decisive observation for a lab test:**
  - On an Intel host with a test HVM domain configured with `altp2m=external` (or `limited`/`mixed`), keep a foreign reference on `d` from a stubdom (or test domain with target privilege), trigger `domain_kill(d)` so `hap_teardown` runs while `d` stays in `domlist`, and observe that `HVMOP_altp2m_set_domain_state(d, state=1)` crashes Xen with a Ring-0 page fault at `p2m_init_altp2m_by_id` (`CR2 = 0x0`) before a fix, and returns `-EINVAL` / `-ESRCH` after adding a `d->is_dying` check (and locking `hap_teardown` teardown against `altp2m_list_lock`).

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`): `xen/arch/x86/hvm/hvm.c:4615` still uses `rcu_lock_domain_by_any_id(a.domain)` with no `d->is_dying` check (since `3e828f882a6` / `affa72690c3`).
  - `xsa-history.tsv`: no altp2m XSAs listed in `hvm.c` or `altp2m.c`.
  - Tracker `/srv/qubes-lab/tracker`: no hits for this defect (`work/EXP-U19/covered-clean.md:57` skipped `HVMOP_altp2m` as unreachable under Qubes defaults).

- **Comparison with `r43`:**
  - Same defect in `r43` at `xen/arch/x86/hvm/hvm.c:4639-4719` (`do_altp2m_op` lacks `d->is_dying` check; `r43` does not even have the `d->nr_altp2m == 0` guard added in `r44`, checking only `mode == XEN_ALTP2M_disabled`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/hvm.c:do_altp2m_op` and `xenidx.py query --tree r44 "rcu_lock_domain_by_any_id modifying domain altp2m state without checking is_dying or lock"`:
    - `xen/arch/x86/hvm/hvm.c:compat_altp2m_op` (score 0.9251): delegates directly to `do_altp2m_op`, inherits this defect.
    - `xen/common/mem_access.c:mem_access_memop` (score 0.7788 in query 5): uses `rcu_lock_live_remote_domain_by_id` (`common/mem_access.c:42`), which explicitly rejects `d->is_dying` (`common/domain.c:1299`); clean.
    - `xen/arch/x86/mm/altp2m.c:p2m_switch_domain_altp2m_by_id` / `p2m_destroy_altp2m_by_id` (scores 0.7655, 0.7151): both assume `d->arch.altp2m_eptp` / `altp2m_visible_eptp` are non-NULL and live under `altp2m_list_lock`, which `hap_teardown` violates.

- **Optional features/modes/parameters and Qubes defaults:**
  - `CONFIG_ALTP2M`: enabled by Kconfig default on Intel VMX (`xen/arch/x86/hvm/Kconfig:66-69`, compiled into `r44` `xen-syms`).
  - `altp2m` domain mode (`HVM_PARAM_ALTP2M` / `d->nr_altp2m`): **disabled by default** in `tools/libs/light/libxl_types.idl:584` (`LIBXL_ALTP2M_MODE_DISABLED`) and `tools/libs/light/libxl_create.c:485-492` (`altp2m_count = 0`). Grep of `qubes-core-admin`, `qubes-core-libvirt`, and `qubes-vmm-xen` confirms Qubes never sets `altp2m`. The guest/stubdom cannot change `HVM_PARAM_ALTP2M` (`hvm_allow_set_param` rejects it with `-EEXIST` at `hvm.c:4155-4157`, and `nr_altp2m` is fixed at `XEN_DOMCTL_createdomain`).

- **Ratings:**
  - `defect: high` — Unchecked `d->is_dying` in `do_altp2m_op` paired with unlocked `FREE_XENHEAP_PAGE` in `hap_teardown` directly causes a Ring-0 NULL-pointer dereference or xenheap UAF.
  - `trigger under Qubes defaults: low` — `altp2m` is off by default for all Qubes domains and cannot be enabled by any untrusted domain.

---

## LEAD X44-0038-03 | xen/arch/x86/hvm/hvm.c:4658 | do_altp2m_op HVMOP_altp2m_set_domain_state mutates d->arch.altp2m_active without locking, causing veinfo_pg page ref leak and active_vcpus corruption

- **Path from attacker:**
  1. Two vCPUs of a stub domain (`XSM_DM_PRIV` for target HVM domain `d` in `external`/`limited`/`mixed` altp2m mode) concurrently invoke `__HYPERVISOR_hvm_op` with `op = HVMOP_altp2m`.
  2. `do_hvm_op()` (`hvm.c:5175`) -> `do_altp2m_op()` (`hvm.c:4557-4681`).
  3. Caller A executes `HVMOP_altp2m_set_domain_state` (`hvm.c:4643-4681`), while Caller B concurrently executes either `HVMOP_altp2m_set_domain_state` or `HVMOP_altp2m_vcpu_enable_notify` (`hvm.c:4683-4704`).

- **What the attacker controls and what goes wrong:**
  ```c
  // xen/arch/x86/hvm/hvm.c:4611-4617
  if ( (a.cmd != HVMOP_altp2m_get_domain_state) &&
       (a.cmd != HVMOP_altp2m_set_domain_state) &&
       !d->arch.altp2m_active )
  {
      rc = -EOPNOTSUPP;
      goto out;
  }
  ...
  // xen/arch/x86/hvm/hvm.c:4654-4679
  rc = domain_pause_except_self(d);
  if ( rc )
      break;

  ostate = d->arch.altp2m_active;
  d->arch.altp2m_active = !!a.u.domain_state.state;

  /* If the alternate p2m state has changed, handle appropriately */
  if ( d->arch.altp2m_active != ostate &&
       (ostate || !(rc = p2m_init_altp2m_by_id(d, 0))) )
  {
      for_each_vcpu( d, v )
      {
          if ( !ostate )
              altp2m_vcpu_initialise(v);
          else
              altp2m_vcpu_destroy(v);
      }

      if ( ostate )
          p2m_flush_altp2m(d);
  }
  else if ( rc )
      d->arch.altp2m_active = false;

  domain_unpause_except_self(d);
  ```
  When called from a remote domain (`current->domain != d`, such as a stubdom), `domain_pause_except_self(d)` (`xen/common/domain.c:1756`) only calls `domain_pause(d)` (incrementing `d->pause_count` without blocking other remote callers). No lock protects `d->arch.altp2m_active` or serializes `HVMOP_altp2m_set_domain_state` against other `do_altp2m_op` calls:
  - `shown` (**Permanent `veinfo_pg` page reference leak -> zombie domain / host memory leak**): Caller B passes the unlocked `!d->arch.altp2m_active` check (`hvm.c:4613`) for `HVMOP_altp2m_vcpu_enable_notify`. Caller A then runs `HVMOP_altp2m_set_domain_state(state=0)`, setting `d->arch.altp2m_active = false` and running `altp2m_vcpu_destroy(v)` -> `altp2m_vcpu_disable_ve(v)` (while `veinfo_pg == NULL`). Caller B then executes `altp2m_vcpu_enable_ve(v, gfn)` (`xen/arch/x86/mm/altp2m.c:69-95`), taking a `struct page_info` reference via `check_get_page_from_gfn()` and storing it in `v->arch.hvm.altp2m.veinfo_pg` while `d->arch.altp2m_active == false`. At domain teardown, `hap_teardown()` (`xen/arch/x86/mm/hap/hap.c:594-596`) only calls `altp2m_vcpu_disable_ve(v)` inside `if ( altp2m_active(d) )`. Because no other teardown path frees `veinfo_pg`, the page reference is leaked permanently and `d` can never complete destruction.
  - `shown` (**`p2m->active_vcpus` underflow**): Two concurrent `set_domain_state(state=0)` calls from a stubdom both observe `ostate == true`, set `d->arch.altp2m_active = false`, and enter `altp2m_vcpu_destroy(v)` (`xen/arch/x86/mm/altp2m.c:45-50`), where both can read `p2m = p2m_get_altp2m(v)` before `p2midx = INVALID_ALTP2M` and double-decrement `p2m->active_vcpus` (underflowing below 0, permanently blocking `p2m_destroy_altp2m_by_id` at `altp2m.c:472`).
  - `shown` (**Half-updated enable state**): Two concurrent `set_domain_state(state=1)` calls both observe `ostate == false`. Caller A succeeds `p2m_init_altp2m_by_id(d, 0)` and initializes all vCPUs; Caller B fails `p2m_init_altp2m_by_id(d, 0)` with `-EINVAL` (view 0 already active at `altp2m.c:413`) and executes `else if ( rc ) d->arch.altp2m_active = false;` (`hvm.c:4676-4677`), leaving `d->arch.altp2m_active == false` while view 0 and vCPU altp2m indices remain active.

- **Preconditions under Qubes defaults (and unknowns):**
  - Requires Intel VMX, `altp2m` enabled by dom0 for target domain `d`, and >= 2 vCPUs in a remote authorized caller (stubdom with `XSM_DM_PRIV`). (In `mixed` mode, a single stubdom vCPU can also race against `d`'s own vCPU only before `domain_pause(d)` completes, or two stubdom vCPUs can race freely.)

- **Decisive observation for a lab test:**
  - On an Intel host with an altp2m-enabled HVM domain and a 2-vCPU remote caller, run `HVMOP_altp2m_set_domain_state(0)` concurrently with `HVMOP_altp2m_vcpu_enable_notify(v, gfn)` (or two concurrent `set_domain_state(0)` / `set_domain_state(1)` calls) and observe either: (a) `altp2m_active == false` with non-NULL `veinfo_pg` leaving `d` stuck as a dying zombie domain after `xl destroy`, or (b) `set_domain_state(1)` leaving `get_domain_state == 0` while subsequent `set_domain_state(1)` permanently fails with `-EINVAL`.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`): `xen/arch/x86/hvm/hvm.c:4669-4694` is unchanged since `affa72690c3` / `24d5282527f` / `5e97b97bc2` (2021-10-19).
  - `xsa-history.tsv`: no XSA recorded for `do_altp2m_op` locking.
  - Tracker `/srv/qubes-lab/tracker`: no hits.

- **Comparison with `r43`:**
  - Identical code in `r43` at `xen/arch/x86/hvm/hvm.c:4689-4720`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/hvm.c:do_altp2m_op` and `xenidx.py query --tree r44 "rcu_lock_domain_by_any_id modifying domain altp2m state without checking is_dying or lock"`:
    - `p2m_destroy_altp2m_by_id` (`altp2m.c:460-485`) and `p2m_switch_domain_altp2m_by_id` (`altp2m.c:498-516`) properly hold `altp2m_list_lock(d)` inside `domain_pause_except_self(d)`, whereas `HVMOP_altp2m_set_domain_state` in `hvm.c:4654-4679` holds no lock at all.

- **Optional features/modes/parameters and Qubes defaults:**
  - `altp2m` is disabled by default (`LIBXL_ALTP2M_MODE_DISABLED`, `nr_altp2m == 0`; `tools/libs/light/libxl_types.idl:584`, `libxl_create.c:485-492`), not enabled by `qubes-core-admin`/`qubes-core-libvirt`, and cannot be enabled by a guest or stubdom.

- **Ratings:**
  - `defect: high` — Unsynchronized state transitions on `d->arch.altp2m_active` lead directly to a permanent page reference leak (zombie domain), `active_vcpus` underflow, and stuck half-updated state.
  - `trigger under Qubes defaults: low` — Requires dom0 to enable `altp2m`, which is disabled by default in Qubes OS.

---

## LEAD X44-0038-04 | xen/arch/x86/hvm/hvm.c:4700 | do_altp2m_op indexes d->vcpu[vcpu_id] directly without domain_vcpu() (missing array_index_nospec and NULL check) in enable/disable_notify

- **Path from attacker:**
  1. An HVM/PVH guest (in `XEN_ALTP2M_limited` mode for `vcpu_enable_notify`, or `XEN_ALTP2M_mixed` mode for both) or a stubdom (`XSM_DM_PRIV` in `external`/`limited`/`mixed` modes) invokes `__HYPERVISOR_hvm_op` (`op = HVMOP_altp2m`) with `a.cmd = HVMOP_altp2m_vcpu_enable_notify` or `HVMOP_altp2m_vcpu_disable_notify`.
  2. `do_hvm_op()` (`hvm.c:5175`) -> `do_altp2m_op()` (`hvm.c:4683-4726`).

- **What the attacker controls and what goes wrong:**
  ```c
  // xen/arch/x86/hvm/hvm.c:4683-4726
  case HVMOP_altp2m_vcpu_enable_notify:
  {
      struct vcpu *v;

      if ( a.u.enable_notify.pad ||
           a.u.enable_notify.vcpu_id >= d->max_vcpus )
      {
          rc = -EINVAL;
          break;
      }

      if ( !cpu_has_vmx_virt_exceptions )
      {
          rc = -EOPNOTSUPP;
          break;
      }

      v = d->vcpu[a.u.enable_notify.vcpu_id];

      rc = altp2m_vcpu_enable_ve(v, _gfn(a.u.enable_notify.gfn));
      break;
  }

  case HVMOP_altp2m_vcpu_disable_notify:
  {
      struct vcpu *v;

      if ( a.u.disable_notify.vcpu_id >= d->max_vcpus )
      {
          rc = -EINVAL;
          break;
      }

      if ( !cpu_has_vmx_virt_exceptions )
      {
          rc = -EOPNOTSUPP;
          break;
      }

      v = d->vcpu[a.u.enable_notify.vcpu_id];

      altp2m_vcpu_disable_ve(v);
      break;
  }
  ```
  Compare line 4886 in the same function (`HVMOP_altp2m_get_p2m_idx`), which correctly uses `if ( (v = domain_vcpu(d, a.u.get_vcpu_p2m_idx.vcpu_id)) == NULL )`. The attacker controls `vcpu_id` (`uint32_t`):
  - `shown` (**Missing `array_index_nospec()` — Spectre v1 OOB pointer load**): Unlike `domain_vcpu()` (`xen/include/xen/sched.h:1091-1097`), neither `hvm.c:4700` nor `hvm.c:4722` applies `array_index_nospec(vcpu_id, d->max_vcpus)` (with `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` enabled in Qubes `r44/xen/.config`). Under mispredicted speculation past `vcpu_id >= d->max_vcpus`, `d->vcpu[vcpu_id]` loads an out-of-bounds `struct vcpu *` from Xen heap and `altp2m_vcpu_enable_ve(v, ...)` (`altp2m.c:59-66`) dereferences `v->domain` and `vcpu_altp2m(v).veinfo_pg`. Notably, `HVMOP_altp2m_vcpu_enable_notify` is specifically permitted to untrusted guests in `XEN_ALTP2M_limited` mode (`dummy.h:573-575`).
  - `shown` (**Missing NULL check on `d->vcpu[vcpu_id]` -> Xen Ring-0 NULL dereference**): `domain_create()` allocates `d->vcpu` as zeroed pointers and sets `d->max_vcpus = config->max_vcpus` (`xen/common/domain.c:983-987`), while individual vCPUs are allocated later in `XEN_DOMCTL_max_vcpus` (`xen/common/domctl.c:713-720`, which can fail partway on `-ENOMEM` leaving trailing `d->vcpu[i] == NULL`). Neither line 4700 nor line 4722 checks `if ( !v )`, so passing an unallocated `vcpu_id < d->max_vcpus` causes an immediate NULL-pointer dereference in `altp2m_vcpu_enable_ve` (`altp2m.c:59`) or `altp2m_vcpu_disable_ve` (`altp2m.c:109`).
  - `shown` (**Wrong union member at line 4722**): `HVMOP_altp2m_vcpu_disable_notify` reads `a.u.enable_notify.vcpu_id` instead of `a.u.disable_notify.vcpu_id` (both are `uint32_t` at union offset 0, so functionally identical today).

- **Preconditions under Qubes defaults (and unknowns):**
  - Requires Intel VMX with #VE (`cpu_has_vmx_virt_exceptions`) and `altp2m` enabled for `d` (off by default in Qubes).
  - The NULL-dereference path additionally requires `d->vcpu[vcpu_id] == NULL` with `vcpu_id < d->max_vcpus` (e.g., before `XEN_DOMCTL_max_vcpus` finishes or after partial `vcpu_create` OOM failure), which normally only occurs during domain creation before `d` is unpaused (a stubdom is normally created after `d`'s vCPUs exist).

- **Decisive observation for a lab test:**
  - On an Intel VMX+#VE host with `altp2m` enabled, confirm in `objdump` of `do_altp2m_op` that `hvm.c:4700` and `4722` emit an unmasked `d->vcpu[vcpu_id]` load (unlike `hvm.c:4886`, which emits a `sbb`/`and` nospec mask via `domain_vcpu()`); if a domain has `d->vcpu[i] == NULL` (`i < d->max_vcpus`) and `altp2m_active == true`, calling `HVMOP_altp2m_vcpu_enable_notify` or `disable_notify` with `vcpu_id = i` faults at `altp2m_vcpu_enable_ve`/`altp2m_vcpu_disable_ve`.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`): identical at `xen/arch/x86/hvm/hvm.c:4715` and `4737` (since `3e828f882a6` and `9b97818c3d5`).
  - `xsa-history.tsv`: not fixed by any XSA.
  - Tracker `/srv/qubes-lab/tracker`: no hits.

- **Comparison with `r43`:**
  - Identical code in `r43` at `xen/arch/x86/hvm/hvm.c:4739` and `4761`.

- **Variants (`xenidx.py`):**
  - `xenidx.py query --tree r44 "guest vcpu_id bounds check against d->max_vcpus indexing d->vcpu without array_index_nospec or null check"`:
    - `xen/include/xen/sched.h:domain_vcpu` (score 0.8096): canonical safe helper using `array_index_nospec` + NULL return.
    - `xen/arch/x86/domain.c:do_vcpu_op` (score 0.6866): uses `domain_vcpu()`; clean.
    - Grep of `d->vcpu[` in `xen/arch/x86/hvm/`: `hvm.c:817,1035,1285,1495` (`hvm_load_*`) are dom0-only restore paths (they check `== NULL` but not `array_index_nospec`); `hvm.c:4112` (`hvmop_set_evtchn_upcall_vector`) and `hvm.c:4886` (`HVMOP_altp2m_get_p2m_idx`) both use `domain_vcpu()`. Only `hvm.c:4700` and `4722` lack both `array_index_nospec` and the NULL check.

- **Optional features/modes/parameters and Qubes defaults:**
  - `altp2m`: off by default (`LIBXL_ALTP2M_MODE_DISABLED`, `nr_altp2m == 0`).
  - `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` in Qubes `r44/xen/.config`.

- **Ratings:**
  - `defect: medium` — Missing `domain_vcpu()` (both `array_index_nospec()` Spectre-v1 hardening and NULL pointer guard) on a guest-controlled index in `HVMOP_altp2m_vcpu_enable_notify`/`disable_notify`, right above another subop in the same function that uses `domain_vcpu()`.
  - `trigger under Qubes defaults: low` — Requires `altp2m` enabled by dom0 on Intel VMX+#VE hardware; off by default in Qubes OS.

---

## LEAD X44-0038-05 | xen/arch/x86/hvm/hvm.c:4828 | do_altp2m_op truncates long continuation return from p2m_set_mem_access_multi into signed int rc

- **Path from attacker:**
  1. An authorized caller (guest in `XEN_ALTP2M_mixed`, or stubdom in `external`/`limited`/`mixed` altp2m mode) invokes `__HYPERVISOR_hvm_op` (`op = HVMOP_altp2m`) with `a.cmd = HVMOP_altp2m_set_mem_access_multi`.
  2. `do_hvm_op()` (`hvm.c:5175`) -> `do_altp2m_op()` (`hvm.c:4563,4807-4842`) -> `p2m_set_mem_access_multi()` (`xen/arch/x86/mm/mem_access.c:361-422`).

- **What the attacker controls and what goes wrong:**
  ```c
  // xen/arch/x86/hvm/hvm.c:4563
  int rc = 0;
  ...
  // xen/arch/x86/hvm/hvm.c:4814-4841
  if ( a.u.set_mem_access_multi.pad ||
       a.u.set_mem_access_multi.opaque > a.u.set_mem_access_multi.nr )
  {
      rc = -EINVAL;
      break;
  }
  ...
  rc = p2m_set_mem_access_multi(d, a.u.set_mem_access_multi.pfn_list,
                                a.u.set_mem_access_multi.access_list,
                                a.u.set_mem_access_multi.nr,
                                a.u.set_mem_access_multi.opaque,
                                0x3F,
                                a.u.set_mem_access_multi.view);
  if ( rc > 0 )
  {
      a.u.set_mem_access_multi.opaque = rc;
      rc = -ERESTART;
      if ( __copy_field_to_guest(guest_handle_cast(arg, xen_hvm_altp2m_op_t),
                                 &a, u.set_mem_access_multi.opaque) )
          rc = -EFAULT;
  }
  ```
  `a.u.set_mem_access_multi.nr` is `uint32_t` (up to `0xFFFFFFFF`) and `opaque` (`uint64_t`) can be initialized by the caller to any value `<= nr` (e.g., `opaque = 0x80000000`, `nr = 0x80000041`). `p2m_set_mem_access_multi()` (`xen/arch/x86/mm/mem_access.c:361,410-414`) returns `long` containing the `uint32_t` continuation index `start` (e.g., `0x0000000080000040L`) when `hypercall_preempt_check()` fires.
  - `shown`: Assigning the `long` return value into 32-bit signed `int rc` (`hvm.c:4563,4828`) converts any continuation index `start >= 0x80000000` into a negative `int` (e.g., `-2147483584` or `-64` for `0xFFFFFFC0`). The check `if ( rc > 0 )` at `hvm.c:4834` evaluates to false, so `a.u.set_mem_access_multi.opaque` is not written back to guest memory, `rc` is not converted to `-ERESTART`, and `do_altp2m_op()` returns the wrapped negative integer as a bogus errno to the caller after having modified the preceding entries. (Because `start` is checked with `!(start & 0x3F)`, `start` is a multiple of 64, so it cannot equal `(uint32_t)-ERESTART` (`-85`), preventing a forged `-ERESTART` without updating `opaque`.)
  - Compare `mem_access_memop()` (`xen/common/mem_access.c:35`), which declares `long rc;` for the exact same `p2m_set_mem_access_multi()` call.

- **Preconditions under Qubes defaults (and unknowns):**
  - Requires Intel VMX, `CONFIG_VM_EVENT=y` (enabled by Kconfig default in `r44`), `altp2m` enabled by dom0, and a caller passing `nr > 0x80000000` with `opaque >= 0x80000000` (and mapped guest buffers at those offsets, or starting from `0` and iterating past `2^31`) that hits preemption.

- **Decisive observation for a lab test:**
  - On an altp2m-enabled domain, issue `HVMOP_altp2m_set_mem_access_multi` with `nr = 0x80000041`, `opaque = 0x80000000` (with valid mapped arrays at that offset) under preemption pressure and observe the hypercall returning a negative non-errno value (`-2147483584` / `0x80000040` sign-extended) with `opaque` unchanged instead of completing via continuation.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`): `xen/arch/x86/hvm/hvm.c:4578` still declares `int rc = 0;` and stores `p2m_set_mem_access_multi()` into it at line 4843 (since `9383de210e`, 2018-03-30).
  - `xsa-history.tsv`: no XSA.
  - Tracker `/srv/qubes-lab/tracker`: no hits.

- **Comparison with `r43`:**
  - Identical code in `r43` at `xen/arch/x86/hvm/hvm.c:4602,4853-4866`.

- **Variants (`xenidx.py`):**
  - `xenidx.py query --tree r44 "p2m_set_mem_access_multi continuation return value stored in int instead of long"`:
    - `xen/common/mem_access.c:mem_access_memop` (score 0.7788): uses `long rc;` (`mem_access.c:35`) — immune.
    - `xen/arch/x86/hvm/hvm.c:do_altp2m_op` (score 0.8343): the only caller storing `p2m_set_mem_access_multi()` into `int rc`.

- **Optional features/modes/parameters and Qubes defaults:**
  - `altp2m`: off by default (`LIBXL_ALTP2M_MODE_DISABLED`, `nr_altp2m == 0`).
  - `CONFIG_VM_EVENT`: compiled in by default (`xen/common/Kconfig:179-182`).

- **Ratings:**
  - `defect: medium` — Clear signed 32-bit truncation of a `long` continuation counter returned by `p2m_set_mem_access_multi`, breaking hypercall continuation for `nr > INT_MAX` (no memory corruption or host DoS).
  - `trigger under Qubes defaults: low` — Requires `altp2m` enabled by dom0 (off by default in Qubes OS).

---

## LEAD X44-0038-06 | xen/arch/x86/hvm/hvm.c:4757 | do_altp2m_op HVMOP_altp2m_set_suppress_ve_multi clamps last_gfn against physical byte address instead of max GFN

- **Path from attacker:**
  1. An authorized caller (guest in `XEN_ALTP2M_mixed`, or stubdom in `external`/`limited`/`mixed` altp2m mode) invokes `__HYPERVISOR_hvm_op` (`op = HVMOP_altp2m`) with `a.cmd = HVMOP_altp2m_set_suppress_ve_multi`.
  2. `do_hvm_op()` (`hvm.c:5175`) -> `do_altp2m_op()` (`hvm.c:4755-4772`) -> `p2m_set_suppress_ve_multi()` (`xen/arch/x86/mm/altp2m.c:666-729`).

- **What the attacker controls and what goes wrong:**
  ```c
  // xen/arch/x86/hvm/hvm.c:4755-4772
  case HVMOP_altp2m_set_suppress_ve_multi:
  {
      uint64_t max_phys_addr = (1UL << d->arch.cpuid->extd.maxphysaddr) - 1;

      a.u.suppress_ve_multi.last_gfn = min(a.u.suppress_ve_multi.last_gfn,
                                           max_phys_addr);

      if ( a.u.suppress_ve_multi.pad1 ||
           a.u.suppress_ve_multi.first_gfn > a.u.suppress_ve_multi.last_gfn )
          rc = -EINVAL;
      else
      {
          rc = p2m_set_suppress_ve_multi(d, &a.u.suppress_ve_multi);
          if ( (!rc || rc == -ERESTART) && __copy_to_guest(arg, &a, 1) )
              rc = -EFAULT;
      }
      break;
  }
  ```
  - `shown`: `max_phys_addr = (1UL << d->arch.cpuid->extd.maxphysaddr) - 1` is the maximum guest physical **byte address**, not the maximum guest **page frame number** `(1UL << (d->arch.cpuid->extd.maxphysaddr - PAGE_SHIFT)) - 1` (compare `xen/arch/x86/include/asm/paging.h:319`, which shifts by `maxphysaddr - PAGE_SHIFT`). Thus `last_gfn` is clamped 4096x too high (e.g., `0x3fffffffffff` instead of `0x3ffffffff` for 46-bit physical addresses). When a caller passes a large `last_gfn` (such as `~0ULL`), `p2m_set_suppress_ve_multi()` loops past architectural GFN / EPT width, calling `ept_set_entry()` (`p2m-ept.c:824`, which rejects GFNs exceeding EPT width with `-EINVAL`) for up to `2^46` iterations (preempted each time via `hypercall_preempt_check()`, so it does not lock up the CPU, but wastes unbounded time and fails with `-EINVAL` in `first_error` instead of clamping to valid GFNs).

- **Preconditions under Qubes defaults (and unknowns):**
  - Requires Intel VMX and `altp2m` enabled by dom0 (off by default in Qubes).

- **Decisive observation for a lab test:**
  - On an altp2m-enabled domain, call `HVMOP_altp2m_set_suppress_ve_multi` with `first_gfn = (1UL << (maxphysaddr - 12))` and `last_gfn = ~0ULL` and observe that it passes the `first_gfn > last_gfn` check, clamps `last_gfn` to `(1UL << maxphysaddr) - 1`, and returns `-EINVAL` in `first_error` from `ept_set_entry` (with `first_gfn` advancing across out-of-range GFNs) instead of rejecting upfront with `-EINVAL` or clamping to the max GFN.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`): identical at `xen/arch/x86/hvm/hvm.c:4772-4775` (since `ea22bcd030`, 2020-01-17).
  - `xsa-history.tsv`: no XSA.
  - Tracker `/srv/qubes-lab/tracker`: no hits.

- **Comparison with `r43`:**
  - Identical code in `r43` at `xen/arch/x86/hvm/hvm.c:4796-4799`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/hvm.c:do_altp2m_op` and grep of `extd.maxphysaddr` across `xen/arch/x86/`:
    - `xen/arch/x86/include/asm/paging.h:319` (`gfn_x(gfn) >> (d->arch.cpuid->extd.maxphysaddr - PAGE_SHIFT)`): correctly subtracts `PAGE_SHIFT`.
    - `hvm.c:1082,2413`, `svm/vmcb.c:353`, `guest_pt.h:278`: all compare byte physical addresses (`cr3`, PTEs), not GFNs. Only `hvm.c:4757` compares `max_phys_addr` against a GFN.

- **Optional features/modes/parameters and Qubes defaults:**
  - `altp2m`: off by default (`LIBXL_ALTP2M_MODE_DISABLED`, `nr_altp2m == 0`).

- **Ratings:**
  - `defect: medium` — Unambiguous unit mismatch (byte address vs GFN) in the upper-bound clamp, though mitigated against CPU lockup by per-iteration `hypercall_preempt_check()` and against EPT overflow by `ept_set_entry`'s GAW check (`p2m-ept.c:824`).
  - `trigger under Qubes defaults: low` — Requires `altp2m` enabled by dom0 (off by default in Qubes OS).

---

## LEAD X44-0038-07 | xen/arch/x86/hvm/hvm.c:4991 | compat_altp2m_op double-fetch TOCTOU bypasses 32-bit compat handle translation for HVMOP_altp2m_set_mem_access_multi

- **Path from attacker:**
  1. A 32-bit or compat-mode HVM/PVH guest (with `current->hcall_compat == true`, set at `xen/arch/x86/hvm/hypercall.c:174` whenever an HVM/PVH vCPU executes `vmcall`/`vmmcall` in 32-bit or 16-bit mode; `CONFIG_COMPAT=y` in `r44/xen/.config`) invokes `__HYPERVISOR_hvm_op` (`op = HVMOP_altp2m`).
  2. `do_hvm_op()` (`hvm.c:5175`) sees `current->hcall_compat` is true and calls `compat_altp2m_op(arg)` (`hvm.c:4954-5024`).
  3. `compat_altp2m_op()` fetches `struct compat_hvm_altp2m_op a` from `arg` at `hvm.c:4968`, switches on `a.cmd` (`hvm.c:4977`), and on the `default:` branch calls `do_altp2m_op(arg)` (`hvm.c:4991`) with the untranslated guest pointer `arg`.
  4. `do_altp2m_op()` (`hvm.c:4569`) performs a second `copy_from_guest(&a, arg, 1)` directly from guest memory.

- **What the attacker controls and what goes wrong:**
  ```c
  // xen/arch/x86/hvm/hvm.c:4968-4992
  if ( copy_from_guest(&a, arg, 1) )
      return -EFAULT;

  if ( a.pad1 || a.pad2 ||
       (a.version != HVMOP_ALTP2M_INTERFACE_VERSION) )
      return -EINVAL;

  set_xen_guest_handle(nat.hnd, COMPAT_ARG_XLAT_VIRT_BASE);

  switch ( a.cmd )
  {
  case HVMOP_altp2m_set_mem_access_multi:
      ...
      XLAT_hvm_altp2m_set_mem_access_multi(&nat.altp2m_op->u.set_mem_access_multi,
                                           &a.u.set_mem_access_multi);
      break;

  default:
      return do_altp2m_op(arg);
  }
  ```
  - `shown`: A second vCPU of the guest can mutate `arg->cmd` in guest RAM from another command (e.g., `HVMOP_altp2m_get_domain_state`) to `HVMOP_altp2m_set_mem_access_multi` between `hvm.c:4968` and `hvm.c:4569`. `do_altp2m_op()` then executes `HVMOP_altp2m_set_mem_access_multi` using raw 64-bit `XEN_GUEST_HANDLE` values (`pfn_list` at union offset 16, `access_list` at union offset 24) supplied by the 32-bit/compat caller, completely bypassing `guest_from_compat_handle()` translation.
  - `shown`: Because `current->hcall_compat` remains `true`, `p2m_set_mem_access_multi()` -> `copy_from_guest_offset()` -> `copy_from_user_hvm()` (`hvm.c:3486-3490`) checks `if ( current->hcall_compat && is_compat_arg_xlat_range(from, len) ) memcpy(to, from, len);`. A compat caller that supplies a 64-bit pointer inside `COMPAT_ARG_XLAT_VIRT_BASE` causes Xen to `memcpy` directly from Xen's own per-vCPU compat arg-xlat kernel mapping instead of guest linear memory. (Because `setup_compat_arg_xlat` -> `create_perdomain_mapping` at `xen/arch/x86/mm.c:6376` zeroes newly allocated arg-xlat pages and the range only stores the calling vCPU's own prior translated compat hypercall arguments, this does not expose cross-domain secrets, though it violates the guest/hypervisor pointer isolation invariant of `compat_altp2m_op`.)
  - Note: lines `hvm.c:4980` and `4982` also contain stray semicolons in the `XLAT_*` helper macro definitions (`#define XLAT_hvm_altp2m_set_mem_access_multi_HNDL_pfn_list(_d_, _s_); \`), which are syntactically benign inside the `do { ... } while (0)` macro expansion.

- **Preconditions under Qubes defaults (and unknowns):**
  - Requires Intel VMX, `CONFIG_COMPAT=y` (enabled in Qubes `r44/xen/.config`), `CONFIG_VM_EVENT=y` (enabled by Kconfig default), `altp2m` enabled by dom0 (`mixed` mode for guest self-calls, or a 32-bit/compat stubdom), and >= 2 vCPUs racing to flip `arg->cmd`.

- **Decisive observation for a lab test:**
  - From a 2-vCPU 32-bit/compat HVM guest with `altp2m=mixed` enabled, have vCPU 0 invoke `HVMOP_altp2m` while vCPU 1 toggles `arg->cmd` between `HVMOP_altp2m_get_domain_state` and `HVMOP_altp2m_set_mem_access_multi` with a 64-bit `access_list` pointing to `COMPAT_ARG_XLAT_VIRT_BASE`, and observe `p2m_set_mem_access_multi` succeeding (or returning `-EINVAL` from `xenmem_access_to_p2m_access` rather than `-EFAULT`) when reading from Xen's compat arg-xlat buffer instead of guest memory.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`): identical at `xen/arch/x86/hvm/hvm.c:4983,5006` (since `9383de210e`, 2018-03-30).
  - `xsa-history.tsv`: no XSA for `compat_altp2m_op` (XSA-166 fixed a similar double-fetch pattern in `hvm_wait_for_io`).
  - Tracker `/srv/qubes-lab/tracker`: no hits.

- **Comparison with `r43`:**
  - Identical code in `r43` at `xen/arch/x86/hvm/hvm.c:4977,5000`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/hvm.c:compat_altp2m_op` and `xenidx.py query --tree r44 "compat hypercall copies argument from guest then passes raw handle to native handler double fetch"` + treewide grep `return do_[a-z0-9_]*_op(arg)`:
    - `compat_altp2m_op` (`hvm.c:4991`) is the only `compat_*_op` handler found matching the direct `return do_*_op(arg)` double-fetch pass-through pattern.

- **Optional features/modes/parameters and Qubes defaults:**
  - `CONFIG_COMPAT=y` in Qubes `r44/xen/.config` (HVM/PVH guests can enter 32-bit compat mode at will to set `current->hcall_compat = true`).
  - `altp2m`: off by default (`LIBXL_ALTP2M_MODE_DISABLED`, `nr_altp2m == 0`).

- **Ratings:**
  - `defect: medium` — Textbook double-fetch TOCTOU across the 32-bit compat boundary bypassing handle translation and letting a compat caller reach `is_compat_arg_xlat_range` in `copy_from_user_hvm`, though impact is limited because `COMPAT_ARG_XLAT_VIRT_BASE` is zero-initialized and per-vCPU.
  - `trigger under Qubes defaults: low` — Requires `altp2m` enabled by dom0 (off by default in Qubes OS).
