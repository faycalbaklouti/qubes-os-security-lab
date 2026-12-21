# Findings — X44-0126

Chunk: `xen/arch/x86/mm/paging.c:1-1012`, `xen/arch/x86/mm/physmap.c:1-101` (tree `r44`).

## LEAD X44-0126-01 | xen/arch/x86/mm/paging.c:742 | Unprivileged hypercall `do_paging_domctl_cont` leaks active domain IDs via `-ESRCH` vs `-EPERM` before `xsm_domctl`

- **Path from attacker to the line:**
  1. Unprivileged HVM, PVH, PV64 stub domain, or driver domain invokes hypercall `__HYPERVISOR_arch_1` = `49` (`xen/include/public/xen.h:124`, aliased to `__HYPERVISOR_paging_domctl_cont` at `xen/arch/x86/include/asm/hypercall.h:19`), wired as `do` for PV64, PV32, HVM64, and HVM32 in `xen/include/hypercall-defs.c:296`.
  2. PV64 entry: `pv_hypercall()` -> `call_handlers_pv64()` (`xen/arch/x86/pv/hypercall.c:47`) -> `do_paging_domctl_cont()` (`xen/arch/x86/mm/paging.c:728`).
  3. HVM64/PVH/HVM32 entry: `hvm_hypercall()` -> `call_handlers_hvm64()` / `call_handlers_hvm32()` (`xen/arch/x86/hvm/hypercall.c:163,175`) -> `do_paging_domctl_cont()` (`xen/arch/x86/mm/paging.c:728`).
  4. `do_paging_domctl_cont()` copies `op` (`paging.c:735`), validates `op.interface_version` and `op.cmd` (`paging.c:738-740`), calls `rcu_lock_domain_by_id(op.domain)` (`paging.c:742`), returns `-ESRCH` when `d == NULL` (`paging.c:743-744`), and only then calls `xsm_domctl(XSM_PRIV, d, &op)` (`paging.c:746`). On `-EPERM`, it also executes `__copy_field_to_guest(u_domctl, &op, u.shadow_op)` (`paging.c:768`).

- **What the attacker controls and what goes wrong:**
  The attacker controls the guest structure `op` copied from `u_domctl`, specifically `op.interface_version` (public constant `XEN_DOMCTL_INTERFACE_VERSION`, also directly discoverable because mismatches return `-EOPNOTSUPP` at line 740), `op.cmd` (set to `XEN_DOMCTL_shadow_op`), and `op.domain` (any 16-bit `domid_t`).

  ```c
  // xen/arch/x86/mm/paging.c:728-772
  long do_paging_domctl_cont(
      XEN_GUEST_HANDLE_PARAM(xen_domctl_t) u_domctl)
  {
      struct xen_domctl op;
      struct domain *d;
      int ret;

      if ( copy_from_guest(&op, u_domctl, 1) )
          return -EFAULT;

      if ( op.interface_version != XEN_DOMCTL_INTERFACE_VERSION ||
           op.cmd != XEN_DOMCTL_shadow_op )
          return -EOPNOTSUPP;

      d = rcu_lock_domain_by_id(op.domain);
      if ( d == NULL )
          return -ESRCH;

      ret = xsm_domctl(XSM_PRIV, d, &op);
      ...
      rcu_unlock_domain(d);

      if ( ret == -ERESTART )
          ret = hypercall_create_continuation(__HYPERVISOR_paging_domctl_cont,
                                              "h", u_domctl);
      else if ( __copy_field_to_guest(u_domctl, &op, u.shadow_op) )
          ret = -EFAULT;

      return ret;
  }
  ```

  Contrast `do_domctl()` (`xen/common/domctl.c:370-372`), which was fixed upstream specifically to close this oracle for unprivileged callers:

  ```c
  // xen/common/domctl.c:370-373
      default:
          d = rcu_lock_domain_by_id(op->domain);
          if ( !d )
              return is_control_domain(current->domain) ? -ESRCH : -EPERM;
          break;
  ```

  Consequences:
  - **Domain existence oracle (`shown`):** For any `op.domain`, an unprivileged domain receives `-ESRCH` (`-3`) if the domain ID does not exist and `-EPERM` (`-1`) if the domain ID exists (or `-EFAULT` if `u_domctl` is mapped read-only, because line 768 writes back `u.shadow_op` only when `d != NULL`).
  - **Cross-qube lifecycle monitoring (`inferred`):** By periodically scanning `domid_t` values, an untrusted qube can observe how many domains are active on the host and detect domain creation and teardown events (such as disposable VMs starting and stopping).
  - **Unnecessary guest write on denied call (`shown`):** Line 768 executes `__copy_field_to_guest(u_domctl, &op, u.shadow_op)` even when `xsm_domctl()` returned `-EPERM` (copying back the untouched bytes just read from `u_domctl`; no uninitialized stack memory is leaked, since line 735 initialized all of `op`).

- **Preconditions under Qubes defaults:**
  None beyond running kernel-mode code in any guest qube (PVH AppVM, HVM qube, PV64 stub domain, or driver domain). `PG_log_dirty` is enabled at compile time (`CONFIG_PAGING=y`, `CONFIG_PV_SHIM_EXCLUSIVE` unset in `xen/.config`), XSM is disabled (`# CONFIG_XSM is not set`, dummy policy in `xen/include/xsm/dummy.h:151-175`), and `__HYPERVISOR_arch_1` (`49`) is enabled in the hypercall table for all guest modes (`hypercall-defs.c:296`). No special feature or dom0 configuration is required. Note that `do_paging_domctl_cont` is not the only hypercall in Xen that currently returns `-ESRCH` before an XSM check (see Variants below), so whether Xen treats this specific omission as security-relevant or low-severity hardening depends on whether the domctl hardening series (`a89ca7890165`) is intended to cover all domctl entry points uniformly.

- **Decisive observation a lab test should look for:**
  From an unprivileged PVH or HVM qube kernel, invoke hypercall `49` (`__HYPERVISOR_arch_1`) with a writable `xen_domctl_t` buffer containing `interface_version = XEN_DOMCTL_INTERFACE_VERSION` and `cmd = XEN_DOMCTL_shadow_op`, once with `domain = 0` (dom0, existing) and once with an unused `domain` ID (non-existent, e.g., `30000`). Observe return code `-EPERM` (`-1`) for existing domids (including dom0 and other running qubes) and `-ESRCH` (`-3`) for non-existent domids; compare against `do_domctl` (`__HYPERVISOR_domctl`), which returns `-EPERM` for both.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`dev-qubes` on `aws`, `/srv/qubes-lab/repos/xen`): `git log -n 5 --oneline -L 728,772:xen/arch/x86/mm/paging.c` shows the most recent commit is `8884524080` (`2026-06-17`, "domctl/XSM: avoid XSM_OTHER with xsm_domctl()"), which left `if ( d == NULL ) return -ESRCH;` unchanged — even though commit `a89ca7890165` (`2026-06-16`, "domctl: error code adjustment for unpriv callers") fixed the exact same pattern in `xen/common/domctl.c:372` one day earlier. Still unfixed in newest upstream.
  - `xsa-history.tsv`: `XSA-492` (`d9d275862242`) moved shadow permission checking into `xsm_domctl()`, and `a89ca7890165` followed up on `do_domctl()` only, missing `do_paging_domctl_cont()`. No XSA covers this defect in `do_paging_domctl_cont()`.
  - Tracker (`/srv/qubes-lab/tracker`): grep for `do_paging_domctl_cont` and `paging_domctl_cont` returned no advisories or findings (`work/ENTRY-XEN-20261217/INVENTORY.md:62` only listed `paging_domctl_cont` as blocked by `XSM_PRIV` and missed the pre-XSM `-ESRCH` return).

- **Comparison with `r43`:**
  `r43` (`xen/arch/x86/mm/paging.c:748-788`) has the identical pre-XSM `rcu_lock_domain_by_id(op.domain)` -> `return -ESRCH;` (lines 762-764) and unconditional `__copy_field_to_guest` (line 784). (Note: in `r43`, `do_domctl` predated `a89ca7890165` as well.)

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/mm/paging.c:do_paging_domctl_cont -k 15`: checked top hits `paging_domctl` (`paging.c:653`, not a direct hypercall), `arch_do_domctl` (`arch/x86/domctl.c:209`, runs after `do_domctl`), `do_domctl` (`common/domctl.c:315`, fixed at line 372 with `is_control_domain(current->domain) ? -ESRCH : -EPERM`), `hap_domctl` (`hap.c:644`, behind `do_domctl`), `gdbsx_domctl` (`gdbsx.c:182`, behind `do_domctl`), `monitor_domctl` (`monitor.c:31`, behind `do_domctl`).
  - `xenidx.py query --tree r44 "rcu_lock_domain_by_id return -ESRCH before xsm_domctl or permission check" -k 15` plus tree grep for `rcu_lock_domain_by_*` callers: `do_domctl` (`common/domctl.c:372`) is the only domctl entry that masks `-ESRCH` as `-EPERM` for unprivileged callers; outside domctl (outside this chunk), several other hypercall handlers (`HVMOP_set_param` at `hvm.c:4399`, `HVMOP_get_param` at `hvm.c:4509`, `HVMOP_get_mem_type` at `hvm.c:5037`, `HVMOP_pagetable_dying` at `hvm.c:5126`, `XENMEM_exchange` at `memory.c:744`, `XENMEM_acquire_resource` at `memory.c:1433`, `XENMEM_current_reservation` at `memory.c:1660`, `XENMEM_add_to_physmap` at `memory.c:1707`) also still return `-ESRCH` before their XSM check.

- **Optional features / Qubes defaults:**
  - `CONFIG_PAGING=y` and `CONFIG_PV_SHIM_EXCLUSIVE` unset: enabled by default in Qubes `xen/.config` (controls `#if PG_log_dirty` guarding `do_paging_domctl_cont`); guest cannot change it.
  - `CONFIG_XSM` unset (dummy XSM policy): default in Qubes `xen/.config`; guest cannot change it.
  - `XEN_DOMCTL_INTERFACE_VERSION`: compile-time ABI version constant; guest supplies it directly in `op.interface_version`.

- **Ratings:**
  - `defect: medium` — Clear incomplete application of upstream commit `a89ca7890165` ("domctl: error code adjustment for unpriv callers"): `do_paging_domctl_cont` is a domctl continuation hypercall directly exposed to all guests that still returns `-ESRCH` before `xsm_domctl(XSM_PRIV)` and copies back `u.shadow_op` on `-EPERM`.
  - `trigger under Qubes defaults: high` — Directly callable in one hypercall from every default PVH, HVM, stub, and driver domain with zero preconditions; however, note that non-domctl hypercalls (`HVMOP_*`, `XENMEM_*`) also currently leak domid existence on the same Xen tree, limiting standalone security impact until all hypercall lookup paths mask `-ESRCH`.

---

## LEAD X44-0126-02 | xen/arch/x86/mm/physmap.c:47 | `guest_physmap_add_page()` PV path writes global M2P without holding a page reference or checking ownership

- **Path from attacker to the line:**
  1. **Path A (two PV64 stub domains via `GNTTABOP_transfer`, 1 vCPU each):**
     - Compromised PV64 stub domain A (e.g., `sys-net-dm`) invokes `__HYPERVISOR_grant_table_op(GNTTABOP_transfer, ...)` (`xen/arch/x86/pv/hypercall.c:47` -> `do_grant_table_op()` -> `case GNTTABOP_transfer` at `xen/common/grant_table.c:3777` -> `gnttab_transfer()` at `grant_table.c:2284`) targeting compromised PV64 stub domain B (e.g., `sys-usb-dm`), passing a grant ref whose shared entry `sha->frame` is controlled by B.
     - Note: HVM/PVH callers cannot take Path A because `hvm_grant_table_op()` (`xen/arch/x86/hvm/hypercall.c:44-58`) rejects `GNTTABOP_transfer` with `-ENOSYS`.
     - `gnttab_transfer()` transfers ownership via `assign_pages(page, 1, e, MEMF_no_refcount)` (`grant_table.c:2448`), leaving `page->count_info = PGC_allocated | 1` with no extra caller reference, then acquires `e`'s grant locks and calls `guest_physmap_add_page(e, _gfn(sha->frame), mfn, 0)` (`grant_table.c:2490` for v1, `2498` for v2).
     - Concurrently on another physical CPU, stub domain B invokes `__HYPERVISOR_memory_op(XENMEM_decrease_reservation, ...)` (`memory.c:568` -> `guest_remove_page()` at `memory.c:429`) on `mfn`, dropping `PGC_allocated | 1` to `0` and freeing `mfn` back to Xen's domheap allocator, where another domain (dom0 or another qube) can allocate it before stub domain A reaches `physmap.c:47`.
  2. **Path B (single multi-vCPU PV domain via `XENMEM_populate_physmap` or `XENMEM_exchange`):**
     - `pv_hypercall()` (`xen/arch/x86/pv/hypercall.c:47`) -> `do_memory_op()` -> `populate_physmap()` (`xen/common/memory.c:358,392,409`) or `memory_exchange()` (`xen/common/memory.c:870,907`) assigns `page` to `d` (`PGC_allocated | 1`, no extra hypervisor ref held) and then calls `guest_physmap_add_page(d, _gfn(gpfn), mfn, order)` (`physmap.c:18`).
     - A second vCPU of PV domain `d` concurrently frees `mfn` via `XENMEM_decrease_reservation` before `physmap.c:47`.

- **What the attacker controls and what goes wrong:**
  The attacker controls `gfn` (32-bit `sha->frame` under Qubes's default grant table v1 on Path A, or full 64-bit `gpfn` on Path B) and the timing of freeing `mfn` between page assignment and `set_gpfn_from_mfn()`.

  ```c
  // xen/arch/x86/mm/physmap.c:18-54
  int
  guest_physmap_add_page(struct domain *d, gfn_t gfn, mfn_t mfn,
                         unsigned int page_order)
  {
      /* IOMMU for PV guests is handled in get_page_type() and put_page(). */
      if ( !paging_mode_translate(d) )
      {
          struct page_info *page = mfn_to_page(mfn);
          unsigned long i;

          for ( i = 0; i < (1UL << page_order); ++i, ++page )
          {
              if ( !need_iommu_pt_sync(d) )
                  /* nothing */;
              else if ( get_page_and_type(page, d, PGT_writable_page) )
                  put_page_and_type(page);
              else
                  return -EINVAL;

              set_gpfn_from_mfn(mfn_x(mfn) + i, gfn_x(gfn) + i);
          }

          return 0;
      }

      return p2m_add_page(d, gfn, mfn, page_order, p2m_ram_rw);
  }
  ```

  Contrast `MMU_MACHPHYS_UPDATE` in `xen/arch/x86/mm.c:4242-4254`, which holds `get_page_from_mfn(mfn, pg_owner)` across `set_gpfn_from_mfn()` and calls `put_page(page)` only afterward. In `guest_physmap_add_page()`:
  - When `!need_iommu_pt_sync(d)` (true for every PV stub domain without PCI passthrough), no page reference or ownership check is performed at all before `set_gpfn_from_mfn()` (`physmap.c:47`).
  - Even when `need_iommu_pt_sync(d)` is true, `put_page_and_type(page)` at line 43 drops the reference *before* `set_gpfn_from_mfn()` at line 47, leaving a TOCTOU window.
  - Inside `set_gpfn_from_mfn()` (`xen/arch/x86/x86_64/mm.c:1344-1364`), `machine_to_phys_mapping[mfn] = entry` is written unconditionally regardless of current page ownership (only substituting `SHARED_M2P_ENTRY` if `owner == dom_cow`).

  Consequences:
  - **Cross-domain global M2P table corruption (`shown`):** If `mfn` is freed by `d` and reallocated to another domain `V` (such as PV dom0 or another qube) before `physmap.c:47` runs, `set_gpfn_from_mfn()` overwrites `machine_to_phys_mapping[mfn]` for `V`'s page with `d`'s attacker-controlled `gfn_x(gfn) + i`.
  - **Victim PV dom0 or translated-guest state corruption (`inferred`):** PV dom0 reads the global read-only M2P table via `mfn_to_pfn()` for page-table/DMA/backend translations, so a corrupted M2P entry can cause wrong PFN lookups or kernel instability in dom0; for a translated (HVM/PVH) victim domain `V`, a corrupted M2P entry causes `mfn_to_gfn(V, mfn)` to return the attacker-supplied GFN, leading `memory_exchange` (`memory.c:859-863`) to crash `V` via `domain_crash(V)` (or host panic via `BUG_ON(SHARED_M2P(gfn_x(gfn)))` at `memory.c:861` / `paging.c:263` if a 64-bit `gpfn = SHARED_M2P_ENTRY` is supplied on Path B; Path A is restricted to 32-bit `sha->frame` under Qubes's default grant table v1).

- **Preconditions under Qubes defaults:**
  - **Path A (`GNTTABOP_transfer`):** Requires two cooperating compromised PV64 domains (for example, two PV64 QEMU stub domains such as `sys-net-dm` and `sys-usb-dm`, which run by default for HVM qubes with PCI passthrough) executing on separate physical CPUs, plus winning a narrow race where `mfn` is freed and immediately reallocated to a victim domain before `physmap.c:47`. Under Qubes's default `1015-gnttab-disable-grant-tables-v2-by-default.patch`, `opt_gnttab_max_version = 1`, limiting `sha->frame` to 32 bits (`uint32_t`).
  - **Path B (`XENMEM_populate_physmap` / `XENMEM_exchange`):** Requires a PV domain with at least 2 vCPUs. Default Qubes PV64 stub domains have `max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2085`), and default user AppVMs are PVH (`paging_mode_translate(d) == true`, taking the locked `p2m_add_page()` path at `physmap.c:53`), so Path B is only reachable if a user configures a multi-vCPU PV domain.
  - What could not be established from source review alone: practical race win rate on live Qubes Xen 4.22 / 4.19 hardware and concrete end-to-end dom0 impact from a 32-bit corrupted M2P entry.

- **Decisive observation a lab test should look for:**
  With a test hook or tight concurrent race between PV page assignment (`gnttab_transfer` between two PV64 domains or `populate_physmap` on a 2-vCPU PV domain) and `XENMEM_decrease_reservation` on the same MFN followed by reallocation to another domain (e.g., dom0 or a PVH qube), inspect `machine_to_phys_mapping[mfn]` after `guest_physmap_add_page()` returns: before a fix, `guest_physmap_add_page()` returns `0` and overwrites `machine_to_phys_mapping[mfn]` with the stale PV domain's `gfn` while `page_get_owner(mfn_to_page(mfn))` is already the new domain; with a fix holding `get_page(page, d)` across `set_gpfn_from_mfn()`, the stale call returns `-EINVAL` and leaves the new owner's M2P entry intact.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`dev-qubes` on `aws`, `/srv/qubes-lab/repos/xen`): `git log -n 5 --oneline -L 18,54:xen/arch/x86/mm/physmap.c` shows `guest_physmap_add_page()` is untouched since `0e58a6ceb6` ("x86/mm: move guest_physmap_{add,remove}_page()") — still unfixed upstream.
  - `xsa-history.tsv`: no XSAs listed for `xen/arch/x86/mm/physmap.c`.
  - Tracker (`/srv/qubes-lab/tracker`): **ALREADY TRACKED** as `advisories/02-outside-threat-model-worth-fixing/22-MEDIUM-xen-419-guest-physmap-add-page-m2p-race.md` (earlier ID `H10-02`; also noted in `work/EXP-U67/covered-clean.md:78` and `verification/verified-patches/xen-qemu/SUMMARY.md:33`; never submitted to Xen upstream yet according to `work/B-submissions/submission-ledger.json:1909`).

- **Comparison with `r43`:**
  `diff -u trees/r43/xen/arch/x86/mm/physmap.c trees/r44/xen/arch/x86/mm/physmap.c` is empty — `r43` has the byte-identical vulnerable code.

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/mm/physmap.c:guest_physmap_add_page -k 15`: checked `guest_physmap_remove_page` (`physmap.c:57`, no-op for PV; locked `p2m_remove_page` for HVM/PVH), `p2m_add_page` (`p2m.c:623`, holds `p2m_lock`, translated only), `guest_remove_page` (`memory.c:429`, holds `get_page` across removal), `p2m_add_foreign` (`p2m.c:1903`, translated only), `set_identity_p2m_entry` (`physmap.c:67`, dom0/boot under `pcidevs_lock`).
  - `xenidx.py query --tree r44 "set_gpfn_from_mfn writes M2P entry without holding page reference or ownership check" -k 15` plus grep of every `set_gpfn_from_mfn(` call in `r44`: all other runtime guest-reachable callers hold a lock or page reference (`xen/arch/x86/mm.c:4242-4254` `MMU_MACHPHYS_UPDATE` holds `get_page_from_mfn(mfn, pg_owner)` until after `set_gpfn_from_mfn`; `p2m.c` and `p2m-pod.c` hold `p2m_lock`/`gfn_lock`; `page_alloc.c:1532` runs while freeing a zero-refcount page; `pv/dom0_build.c:43` is boot-only). No other variant found.

- **Optional features / Qubes defaults:**
  - `CONFIG_PV=y` (`xen/.config`): enabled in Qubes; guest cannot change it.
  - PV64 Linux stub domains (`LIBXL_DOMAIN_TYPE_PV`, `max_vcpus = 1`): enabled by default for HVM qubes in `qubes-core-admin/templates/libvirt/xen.xml:196` (`linux-stubdom` defaults to `True`) and `tools/libs/light/libxl_dm.c:2082,2085`; guest cannot change domain type or vCPU count.
  - `opt_grant_transfer`: defaults to `true` when `CONFIG_PV=y` (`xen/common/grant_table.c:192`) and is not disabled by Qubes `xen.spec.in` Xen command-line options; guest cannot change it.
  - `opt_gnttab_max_version`: set to `1` by default by Qubes patch `1015-gnttab-disable-grant-tables-v2-by-default.patch` (`xen/common/grant_table.c`), limiting `GNTTABOP_transfer` `sha->frame` to 32 bits; guest cannot raise above max version.
  - `need_iommu_pt_sync(d)`: `false` for Qubes PV stub domains (PCI devices are assigned to HVM driver domains, not to their PV stub domains); guest cannot change it.
  - `CONFIG_XSM` unset (dummy policy): `xsm_grant_transfer(XSM_HOOK, d, e)` allows grant transfers between any two PV domains; guest cannot change it.

- **Ratings:**
  - `defect: high` — Unambiguous missing page-reference/ownership bug (`physmap.c:38-48`) allowing cross-domain writes into the global `machine_to_phys_mapping[]` array after a PV page is freed and reallocated, violating the invariant upheld in `mm.c:4242-4254`.
  - `trigger under Qubes defaults: low` — Default user qubes are PVH (immune via locked `p2m_add_page`) and default PV64 stub domains have 1 vCPU (`libxl_dm.c:2085`), so under Qubes defaults triggering requires two cooperating compromised PV64 stub domains racing `GNTTABOP_transfer` against `XENMEM_decrease_reservation` plus immediate reallocation to a victim domain, and Qubes Patch 1015 caps `sha->frame` to 32 bits. (Already tracked in tracker Advisory 22 / `H10-02`.)
