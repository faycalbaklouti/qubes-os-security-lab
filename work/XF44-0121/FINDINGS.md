# Findings — X44-0121 (`xen/arch/x86/mm/p2m-ept.c:1489-1628`)

## LEAD X44-0121-01 | xen/arch/x86/mm/p2m-ept.c:1588 | p2m_init_altp2m_ept writes d->arch.altp2m_eptp and altp2m_visible_eptp concurrently freed without altp2m_list_lock by hap_teardown

- **Path from the attacker to the line:**
  1. A compromised PV64 stub domain (`current->domain->target == d`, authorized under `XSM_DM_PRIV` in `external`, `limited`, or `mixed` altp2m modes) issues `__HYPERVISOR_hvm_op` (`HVMOP_altp2m`, `xen/arch/x86/hvm/hvm.c:5174-5176`) targeting its HVM domain `d`, with `cmd = HVMOP_altp2m_create_p2m` or `HVMOP_altp2m_set_domain_state` (`state = 1`).
  2. `do_altp2m_op()` (`xen/arch/x86/hvm/hvm.c:4600-4634`) looks up `d = rcu_lock_domain_by_any_id(a.domain)` without checking `d->is_dying`, checks `is_hvm_domain(d)`, `mode != XEN_ALTP2M_disabled`, `d->nr_altp2m != 0`, and `xsm_hvm_altp2mhvm_op(XSM_OTHER, d, mode, a.cmd)` (`xen/include/xsm/dummy.h:562-580`, returning `0` for `XSM_DM_PRIV` when `current->domain->target == d`).
  3. For `HVMOP_altp2m_create_p2m` (`hvm.c:4729`), `do_altp2m_op()` calls `p2m_init_next_altp2m()` (`xen/arch/x86/mm/altp2m.c:421-450`), which acquires `altp2m_list_lock(d)` (`altp2m.c:433`), finds an unused slot `i`, and calls `p2m_activate_altp2m(d, i, a)` (`altp2m.c:440`). For `HVMOP_altp2m_set_domain_state` (`hvm.c:4663`), `do_altp2m_op()` calls `p2m_init_altp2m_by_id(d, 0)` (`altp2m.c:403-419`), which acquires `altp2m_list_lock(d)` (`altp2m.c:411`) and calls `p2m_activate_altp2m(d, 0, ...)` (`altp2m.c:415`).
  4. `p2m_activate_altp2m()` (`xen/arch/x86/mm/altp2m.c:362-401`) acquires `p2m_lock(p2m)` (`altp2m.c:373`), initializes log-dirty ranges, and calls `p2m_init_altp2m_ept(d, idx)` (`altp2m.c:395`).
  5. `p2m_init_altp2m_ept()` (`xen/arch/x86/mm/p2m-ept.c:1578-1590`) writes `ept->eptp` to `d->arch.altp2m_eptp[array_index_nospec(i, MAX_EPTP)]` (`p2m-ept.c:1588`) and `d->arch.altp2m_visible_eptp[array_index_nospec(i, MAX_EPTP)]` (`p2m-ept.c:1589`).
  6. Concurrently (or beforehand), `domain_kill(d)` (`xen/common/domain.c:1307-1356`) pauses only `d`'s vCPUs (`domain_pause(d)` at `domain.c:1319` — not the stub domain's vCPUs), sets `d->is_dying = DOMDYING_dying`, and runs `domain_relinquish_resources(d)` (`domain.c:1333`) -> `paging_teardown(d)` (`xen/arch/x86/domain.c:2529`) -> `hap_teardown(d, &preempted)` (`xen/arch/x86/mm/hap/hap.c:579-610`). Because the stub domain holds a `get_domain(d)` reference in `stubdom->target` until stubdom destruction (`xen/common/domain.c:1528-1529`), `d` remains on `domain_list`/`domain_hash` (not removed by `domlist_remove()` at `domain.c:1558`) throughout and after `hap_teardown(d)`.

- **What the attacker controls and what goes wrong:**
  The stub domain controls the timing and subcommand (`HVMOP_altp2m_create_p2m`, `HVMOP_altp2m_set_domain_state`) of `HVMOP_altp2m` hypercalls against its target domain `d` while `d` is undergoing `hap_teardown(d)` or after `hap_teardown(d)` has completed while `d` remains a dying/dead domain in `domain_hash`.

  Quoted code (`xen/arch/x86/mm/p2m-ept.c:1578-1590`):
  ```c
  void p2m_init_altp2m_ept(struct domain *d, unsigned int i)
  {
      struct p2m_domain *p2m =
          d->arch.altp2m_p2m[array_index_nospec(i, d->nr_altp2m)];
      struct p2m_domain *hostp2m = p2m_get_hostp2m(d);
      struct ept_data *ept;

      p2m->ept.ad = hostp2m->ept.ad;
      ept = &p2m->ept;
      ept->mfn = pagetable_get_pfn(p2m_get_pagetable(p2m));
      d->arch.altp2m_eptp[array_index_nospec(i, MAX_EPTP)] = ept->eptp;
      d->arch.altp2m_visible_eptp[array_index_nospec(i, MAX_EPTP)] = ept->eptp;
  }
  ```

  Quoted teardown code (`xen/arch/x86/mm/hap/hap.c:590-610`):
  ```c
  #ifdef CONFIG_ALTP2M
      /* Leave the root pt in case we get further attempts to modify the p2m. */
      if ( hvm_altp2m_supported() )
      {
          if ( altp2m_active(d) )
              for_each_vcpu ( d, v )
                  altp2m_vcpu_disable_ve(v);

          d->arch.altp2m_active = false;

          FREE_XENHEAP_PAGE(d->arch.altp2m_eptp);
          FREE_XENHEAP_PAGE(d->arch.altp2m_visible_eptp);

          for ( i = 0; i < d->nr_altp2m; i++ )
          {
              p2m_teardown(d->arch.altp2m_p2m[i], false, preempted);
              if ( preempted && *preempted )
                  return;
          }
      }
  #endif
  ```

  Quoted entry point (`xen/arch/x86/hvm/hvm.c:4600-4634`):
  ```c
      d = rcu_lock_domain_by_any_id(a.domain);
      if ( d == NULL )
          return -ESRCH;
      if ( !is_hvm_domain(d) )
      { ... }
      if ( (a.cmd != HVMOP_altp2m_get_domain_state) &&
           (a.cmd != HVMOP_altp2m_set_domain_state) &&
           !d->arch.altp2m_active )
      { ... }
      mode = d->arch.hvm.params[HVM_PARAM_ALTP2M];
      if ( XEN_ALTP2M_disabled == mode )
      { ... }
      if ( d->nr_altp2m == 0 )
      { ... }
      if ( (rc = xsm_hvm_altp2mhvm_op(XSM_OTHER, d, mode, a.cmd)) )
          goto out;
  ```

  `hap_teardown()` intentionally leaves `d->arch.altp2m_p2m[i]` and each root pagetable intact until `hap_final_teardown()` (after RCU), yet frees and zeroes `d->arch.altp2m_eptp` and `d->arch.altp2m_visible_eptp` immediately during `domain_relinquish_resources()` without acquiring `altp2m_list_lock(d)`. `FREE_XENHEAP_PAGE(p)` (`xen/include/xen/mm.h:98-103`) loads `_ptr_ = (p)`, sets `(p) = NULL`, and calls `free_xenheap_pages(_ptr_, 0)`.

  Consequences:
  - `shown`: **Ring-0 NULL-pointer dereference (host crash)** — If `hap_teardown()` executes `FREE_XENHEAP_PAGE(d->arch.altp2m_eptp)` or `FREE_XENHEAP_PAGE(d->arch.altp2m_visible_eptp)` after `p2m_init_next_altp2m()`/`p2m_init_altp2m_by_id()` passes its slot check (`altp2m.c:413,437`) and before `p2m_init_altp2m_ept()` loads the pointer at `p2m-ept.c:1588-1589`, `p2m_init_altp2m_ept()` writes `ept->eptp` to `NULL + i * 8`, faulting in Xen hypervisor mode. Deterministically (with no race), once `hap_teardown()` has finished while `d` remains in `domain_hash` (pinned by `stubdom->target`), `HVMOP_altp2m_set_domain_state(state=1)` bypasses `!d->arch.altp2m_active` (`hvm.c:4612`), re-enables `d->arch.altp2m_active`, and dereferences `NULL` at `altp2m.c:413` inside `p2m_init_altp2m_by_id(d, 0)`.
  - `shown`: **8-byte xenheap write-after-free in Xen Ring 0** — If `p2m_init_altp2m_ept()` loads the non-NULL pointer `d->arch.altp2m_eptp` or `d->arch.altp2m_visible_eptp` at `p2m-ept.c:1588-1589` before `FREE_XENHEAP_PAGE()` stores `NULL`, and `free_xenheap_pages(_ptr_, 0)` completes on another pCPU before the store executes, `p2m_init_altp2m_ept()` writes the 64-bit `ept->eptp` value at offset `i * 8` into a freed (or already reallocated) xenheap page.
  - `inferred`: Corruption of xenheap metadata or another domain's/hypervisor's newly allocated xenheap page at offset `i * 8` if the freed page is reallocated before the racing store completes.

- **Preconditions under Qubes defaults (and unknowns):**
  - Requires Intel VT-x with EPT (`hvm_altp2m_supported() == true`, `vmx.c:3133`).
  - Requires `altp2m` to be explicitly enabled at target HVM domain creation (`config->altp2m.opts != 0`, `config->altp2m.nr > 0`, i.e., `XEN_ALTP2M_external`, `XEN_ALTP2M_limited`, or `XEN_ALTP2M_mixed`). **Not met under Qubes OS defaults**, where `altp2m` is disabled (`d->nr_altp2m == 0`).
  - Requires a domain with `XSM_DM_PRIV` (such as a PV64 stub domain with `stubdom->target == d`) or dom0/monitoring domain calling `HVMOP_altp2m` while `d` is being destroyed (`domain_kill`) or remains a zombie domain.
  - Unknown: whether any non-default Qubes extension or custom libvirt XML override enables `altp2m` on an HVM domain with a stubdom.

- **Decisive observation for a lab test (descriptive only):**
  - On an Intel VMX Xen host with an HVM target domain `T` configured with `altp2m = "external"` (or `"limited"`) and a stubdom `S` (`S->target == T`), observe that when `T` is destroyed (`domain_kill(T)` runs `hap_teardown(T)`) while `S` is still alive:
    1. If `S` invokes `HVMOP_altp2m(HVMOP_altp2m_set_domain_state, domain=T, state=1)` after `hap_teardown(T)` frees `altp2m_eptp`, Xen panics immediately with a Ring-0 page fault at address `0x0` in `p2m_init_altp2m_by_id` (`altp2m.c:413`).
    2. If `S` invokes `HVMOP_altp2m_create_p2m` concurrently with `hap_teardown(T)` (or with an instrumented delay between `altp2m.c:437` and `p2m-ept.c:1588`), Xen either panics with a Ring-0 page fault at `NULL + idx * 8` at `p2m_init_altp2m_ept` (`p2m-ept.c:1588-1589`) or writes `ept->eptp` into a page already returned to the xenheap allocator.

- **Duplicate search:**
  - **Newest upstream tree (`ssh aws`, `/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47`):** Unfixed. `git log -L :p2m_init_altp2m_ept:xen/arch/x86/mm/p2m-ept.c` ends at `06cf6cdab4` (`xen: Make the maximum number of altp2m views configurable for x86`). At `HEAD`, `xen/arch/x86/mm/p2m-ept.c:1580-1592`, `xen/arch/x86/mm/hap/hap.c:590-610` (unlocked `FREE_XENHEAP_PAGE(d->arch.altp2m_eptp)` / `altp2m_visible_eptp`), and `xen/arch/x86/hvm/hvm.c:4600-4680` (`rcu_lock_domain_by_any_id` with no `d->is_dying` check) remain unchanged.
  - **`xsa-history.tsv`:** None of the 8 XSAs touching `p2m-ept.c` (`XSA-60`, `XSA-125`, `XSA-304`, `XSA-321`, `XSA-328`, `XSA-346`, `XSA-366`, `XSA-378`) address this teardown race. Note that `vmx_vcpu_update_vmfunc_ve()` (`xen/arch/x86/hvm/vmx/vmx.c:2485`) already guards `d->arch.altp2m_visible_eptp` with `if ( !d->is_dying && altp2m_active(d) )`, showing the missing check in `do_altp2m_op`/`hap_teardown`.
  - **Tracker (`/srv/qubes-lab/tracker`):** **Overlaps / same root cause as `XF44-0038` (`LEAD X44-0038-02` at `xen/arch/x86/hvm/hvm.c:4600`, in `/srv/qubes-lab/tracker/work/XF44-0038/FINDINGS.md:72`)**, which reported the missing `d->is_dying` check in `do_altp2m_op()` and unlocked `FREE_XENHEAP_PAGE` in `hap_teardown()`. This lead records the sink inside chunk `X44-0121` (`p2m_init_altp2m_ept` at `p2m-ept.c:1588-1589`), where the concurrent teardown race becomes a direct 8-byte xenheap write-after-free / NULL-pointer write.

- **Comparison with `r43`:**
  - Same defect is present in `r43`: `r43/xen/arch/x86/mm/p2m-ept.c:1571-1582` (`p2m_init_altp2m_ept` writes `d->arch.altp2m_eptp` and `d->arch.altp2m_visible_eptp` identically, differing only in using fixed `MAX_ALTP2M` via `array_access_nospec`), `r43/xen/arch/x86/mm/hap/hap.c:582-599` (unlocked `FREE_XENHEAP_PAGE` at lines `590-591`), and `r43/xen/arch/x86/hvm/hvm.c:4638-4719` (`rcu_lock_domain_by_any_id` with no `d->is_dying` check).

- **Variants (`xenidx.py`):**
  - Ran `xenidx.py similar r44:xen/arch/x86/mm/p2m-ept.c:p2m_init_altp2m_ept -k 15` and `xenidx.py query --tree r44 "write to domain altp2m eptp array without checking domain teardown or lock" -k 15`. Checked hits:
    - `xen/arch/x86/mm/p2m-ept.c:p2m_find_altp2m_by_eptp` (similar rank 2, score `0.8862`; query rank 2, score `0.8053`): **not vulnerable to this teardown race** because it is called only from `vmx_vmexit_handler()` (`vmx.c:4269`) on a running vCPU of `d`, which is paused synchronously by `domain_pause(d)` (`domain.c:1319`) before `hap_teardown(d)` runs.
    - `xen/arch/x86/mm/altp2m.c:p2m_init_altp2m_by_id` (similar rank 4, score `0.8715`) & `p2m_init_next_altp2m` (similar rank 5, score `0.8617`): **affected** — direct callers reading `d->arch.altp2m_eptp[idx]` (`altp2m.c:413,437`) under `altp2m_list_lock(d)` without teardown synchronization; `altp2m.c:413` is the deterministic NULL deref site after `hap_teardown`.
    - `xen/arch/x86/include/asm/altp2m.h:altp2m_is_eptp_valid` (similar rank 7, score `0.8480`; query rank 5, score `0.7943`): **affected** — reads `d->arch.altp2m_eptp[idx]` (`asm/altp2m.h:27`) without even `altp2m_list_lock(d)` across `p2m_change_altp2m_gfn`, `p2m_set_suppress_ve`, `p2m_get_suppress_ve`, and `mem_access` altp2m ops.
    - `xen/arch/x86/mm/altp2m.c:p2m_flush_altp2m` (similar rank 10, score `0.8346`): **affected** — writes `d->arch.altp2m_eptp[i]` and `d->arch.altp2m_visible_eptp[i]` (`altp2m.c:355-356`) under `altp2m_list_lock(d)` when `HVMOP_altp2m_set_domain_state(state=0)` races `hap_teardown`.
    - `xen/arch/x86/mm/altp2m.c:p2m_switch_domain_altp2m_by_id` (similar rank 14, score `0.8084`) & `p2m_destroy_altp2m_by_id` (query rank 15, score `0.7416`) & `p2m_set_altp2m_view_visibility` (`altp2m.c:770-789`): **affected** — all read/write `d->arch.altp2m_eptp` / `d->arch.altp2m_visible_eptp` under `altp2m_list_lock(d)` while `hap_teardown` frees them unlocked.
    - `xen/arch/x86/mm/p2m-ept.c:ept_set_ad_sync` (`p2m-ept.c:1293-1321`, outside this chunk): reads `d->arch.altp2m_eptp[i]` (`p2m-ept.c:1310`) under `p2m_lock(hostp2m)` (not `altp2m_list_lock(d)`), also racing `hap_teardown` if `hap_track_dirty_vram` runs from a stubdom on a dying target domain.

- **Optional features / modes / parameters and Qubes defaults:**
  - `CONFIG_ALTP2M`: **enabled (`y`)** in Qubes Xen hypervisor builds (`xen/arch/x86/hvm/Kconfig:66-69`, `default y` when `INTEL_VMX`, confirmed `built=yes` in `chunks/X44-0121.tsv`). Guest cannot change it.
  - Per-domain `altp2m` mode (`config->altp2m.opts` / `HVM_PARAM_ALTP2M`) and view count (`config->altp2m.nr` / `d->nr_altp2m`): **disabled by default (`XEN_ALTP2M_disabled`, `nr_altp2m == 0`)**. Comes from `tools/libs/light/libxl_x86.c:831-834` (`libxl_defbool_setdefault(&b_info->u.hvm.altp2m, false)`, `b_info->altp2m == LIBXL_ALTP2M_MODE_DISABLED`) and `tools/libs/light/libxl_create.c:485-492` (`b_info->altp2m_count = 0`); confirmed no occurrences of `altp2m` in `/srv/qubes-lab/repos/qubes-core-admin`, `qubes-core-admin-linux`, `qubes-core-libvirt`, or `qubes-vmm-xen`. **Guest / stubdom cannot change it:** `d->nr_altp2m` is immutable after `XEN_DOMCTL_createdomain` (`xen/common/domain.c:900`, dom0 only) and `HVM_PARAM_ALTP2M` is gated by `xsm_hvm_param_altp2mhvm(XSM_PRIV, d)` (`xen/arch/x86/hvm/hvm.c:4287`, dom0 only).
  - Intel VT-x EPT (`cpu_has_vmx_ept`): enabled by default on Intel Qubes hosts (`start_vmx`, `vmx.c:3119-3133`), absent on AMD SVM hosts. Guest cannot change it.

- **Ratings:**
  - `defect: high` — Clear Ring-0 hypervisor NULL-pointer dereference and 8-byte xenheap write-after-free in `p2m_init_altp2m_ept` (`p2m-ept.c:1588-1589`) and its caller `p2m_init_altp2m_by_id` (`altp2m.c:413`), caused by `hap_teardown()` freeing `altp2m_eptp` and `altp2m_visible_eptp` without `altp2m_list_lock(d)` while `d` remains reachable via `do_altp2m_op()` (missing `d->is_dying` check); triggerable by a stubdom (`XSM_DM_PRIV`) even in security-supported `external`/`limited` altp2m modes.
  - `trigger under Qubes defaults: low` — `altp2m` is disabled by default for all Qubes OS domains (`d->nr_altp2m == 0`, `HVM_PARAM_ALTP2M == XEN_ALTP2M_disabled`), so `do_altp2m_op()` returns `-EINVAL`/`-EOPNOTSUPP` before reaching `p2m_init_altp2m_ept()`, and neither a guest nor a stubdom can enable it.

---

## Non-Security / Dom0-Only Notes (not leads)

1. **Dom0-only lockless EPT walk in `ept_dump_p2m_table` (`xen/arch/x86/mm/p2m-ept.c:1505-1570`):** Debug key `'D'` (`diagnostic = 0`) is reachable only by dom0 (`XEN_SYSCTL_debug_keys`, gated by `xsm_sysctl(XSM_PRIV)` at `xen/common/sysctl.c:45`) or physical Xen serial console. If dom0 triggers `'D'` while a HAP domain is undergoing `hap_teardown()` (`p2m_teardown` + `hap_set_allocation(0)`) or `ept_set_entry()` (`ept_free_entry`), `ept_dump_p2m_table` walks intermediate EPT page tables via `ept_next_level()` without holding `p2m_lock(p2m)` (or `p2m_read_lock`), risking reading freed/reallocated pages. Additionally, `process_pending_softirqs()` (`p2m-ept.c:1562-1563`) is called only every 100 *valid* entries, skipping softirq processing while scanning large allocated-but-invalid L1 tables.
2. **Functional `ept.ad` / `altp2m_visible_eptp` divergence affecting `p2m_find_altp2m_by_eptp` (`xen/arch/x86/mm/p2m-ept.c:1608` and `1316`):** When `altp2m` (non-default on Qubes) and PML log-dirty are both used, `ept_set_ad_sync()` (`p2m-ept.c:1293-1321`, outside this chunk) toggles `p2m->ept.ad` (bit 6 of `p2m->ept.eptp`) without updating `d->arch.altp2m_eptp[i]` or `d->arch.altp2m_visible_eptp[i]` (and races `p2m_init_altp2m_ept` at line `1585`, which reads `hostp2m->ept.ad` without `p2m_lock(hostp2m)`). After a guest executes hardware `VMFUNC` leaf 0 to switch to view `i` (loading the stale `altp2m_visible_eptp[i]`), the next VMEXIT without `#VE` calls `p2m_find_altp2m_by_eptp()`, which fails to match `eptp == ept->eptp` at line `1608`, returns `INVALID_ALTP2M`, and crashes the calling domain (`domain_crash(v->domain)` at `vmx.c:4273`). Self-crash only; no host impact.
