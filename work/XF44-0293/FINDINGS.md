# Findings for X44-0293 (r44, D0)

No guest-reachable security leads were found in chunk `X44-0293` (`xen/common/hypfs.c:1-740`, `xen/common/keyhandler.c:1-586`, `xen/common/monitor.c:1-151`). All 57 functions remain non-guest-reachable under Qubes OS defaults (`0` class changes to G).

Two dom0-only clear memory-safety defects were identified and are recorded below as `code-note` entries (not security issues under the Qubes OS / Xen threat model because dom0 is trusted).

## LEAD X44-0293-01 | xen/common/hypfs.c:685 | Shared static path buffer in do_hypfs_op() overwritten concurrently under hypfs_read_lock()

- **Classification:** `code-note` (not security; dom0 only)
- **Path:**
  1. Dom0 invokes `__HYPERVISOR_hypfs_op` (hypercall 42, `xen/include/hypercall-defs.c:292`) -> `do_hypfs_op()` (`xen/common/hypfs.c:679`).
  2. `xsm_hypfs_op(XSM_PRIV)` (`xen/common/hypfs.c:687` -> `xen/include/xsm/dummy.h:426-430,97-100`) permits only the control domain (`is_control_domain(current->domain)`), returning `-EPERM` for all untrusted domains before reading any argument.
  3. For `cmd == XEN_HYPFS_OP_read` (or any `cmd != XEN_HYPFS_OP_write_contents`), `do_hypfs_op()` acquires `hypfs_read_lock()` (`xen/common/hypfs.c:702` -> `read_lock(&hypfs_lock)` at `:85`), which is a shared rwlock permitting concurrent execution on multiple dom0 vCPUs.
  4. `do_hypfs_op()` passes the function-local global static buffer `static char path[XEN_HYPFS_MAX_PATHLEN]` (`xen/common/hypfs.c:685`) to `hypfs_get_path_user(path, arg1, arg2)` (`:704`) and then to `hypfs_get_entry(path)` (`:708`) -> `hypfs_get_entry_rel(&hypfs_root, path + 1)` (`:360`).
- **Defect in plain code terms:**
  ```c
  // xen/common/hypfs.c:685, 699-708
  static char path[XEN_HYPFS_MAX_PATHLEN];
  ...
  if ( cmd == XEN_HYPFS_OP_write_contents )
      hypfs_write_lock();
  else
      hypfs_read_lock();

  ret = hypfs_get_path_user(path, arg1, arg2);
  if ( ret )
      goto out;

  entry = hypfs_get_entry(path);
  ```
  `path` is a single 1024-byte static array in `.bss` shared by all CPUs (unlike `hypfs_locked`, `hypfs_dyndata`, and `hypfs_last_node_entered`, which are `DEFINE_PER_CPU`). Because `hypfs_read_lock()` allows concurrent readers, two dom0 vCPUs issuing `XEN_HYPFS_OP_read` simultaneously write into `path` at the same time via `copy_from_guest(buf, uaddr, ulen)` (`xen/common/hypfs.c:284`). A second reader copies its buffer into `path` before its own `memchr(buf, 0, ulen) != buf + ulen - 1` check (`:287`), so it can overwrite the NUL terminator of a concurrent reader's already-validated path. While the first reader traverses `path` inside `hypfs_get_entry_rel()` (`:334-343`), `strchr(path, '/')`, `strchr(path, '\0')`, and `findentry()` can read out of bounds past `path[1023]` into adjacent `.bss` memory, and concurrent valid reads corrupt each other's path lookups.
- **Preconditions under Qubes defaults:**
  - `CONFIG_HYPFS=y` (enabled in Qubes `xen/.config`).
  - `CONFIG_XSM` is not set (Qubes default); dummy policy `xsm_hypfs_op(XSM_PRIV)` restricts access exclusively to dom0 (`is_control_domain`).
  - Requires two or more concurrent dom0 `XEN_HYPFS_OP_read` calls (e.g., parallel dom0 processes using `libxenhypfs` / `xenhypfs`). Dom0 is trusted under the Qubes threat model, and Qubes dom0 tools (`libxl_set_parameters`, `xenhypfs`) do not pass untrusted guest data into `do_hypfs_op()`.
- **Duplicate search:**
  - **Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** Unfixed; `xen/common/hypfs.c:685` still declares `static char path[XEN_HYPFS_MAX_PATHLEN]` under `hypfs_read_lock()`. Last commit touching these lines was `796dae0fe4` ("xen/x86: remove cf_check attribute from hypercall handlers").
  - **`xsa-history.tsv`:** No XSAs recorded for `xen/common/hypfs.c`.
  - **`r43` tree:** Identical bug present at `xen/common/hypfs.c:684`.
  - **Tracker (`/srv/qubes-lab/tracker`):** Already known and held as a non-security bug in `work/XK-e2e2/kits/xen-hypfs-path-buffer/0001-hypfs-don-t-share-the-path-buffer-between-concurrent.patch`, `work/H2-public-fixes/kits/xen-hypfs-path-buffer/`, and `work/XEN-KITS-PUBLIC/held-addenda/XKe2e2-xen-xen-hypfs-path-buffer.md`.
- **Variants checked (`xenidx.py similar` / `query`):** Checked the top 10 similar functions to `do_hypfs_op` (all other `hypfs.c` callbacks use per-CPU `hypfs_dyndata` or per-call `xmalloc_array`) and top 10 semantic query hits for shared static hypercall buffers under read locks; no other shared static buffer bug found in chunk `X44-0293`.
- **Ratings:**
  - `defect: medium` — concrete multi-CPU data race on a shared static buffer causing cross-call corruption and out-of-bounds `strchr()` reads past `path[1023]`.
  - `trigger under Qubes defaults: low` — dom0-only (`XSM_PRIV` blocks all untrusted domains) and requires concurrent dom0 `XEN_HYPFS_OP_read` calls, which normal Qubes dom0 operation does not issue concurrently.

## LEAD X44-0293-02 | xen/common/keyhandler.c:338 | Unlocked vcpu_info() dereference in dump_domains() races unmap_guest_area() in domain_kill() and domain_soft_reset()

- **Classification:** `code-note` (not security; dom0 / physical console only)
- **Path:**
  1. Dom0 triggers debug key `'q'` or `'*'` via `__HYPERVISOR_sysctl` (`XEN_SYSCTL_debug_keys`, `xen/common/sysctl.c:123-134`, gated by `xsm_sysctl(XSM_PRIV, op)` at `:45`), or physical serial console RX reaches `__serial_rx()` (`xen/drivers/char/console.c:624`), or `kexec_crash()` calls `keyhandler_crash_action()` (`xen/common/keyhandler.c:573`) -> `handle_keypress()` (`:83-101`) -> `dump_domains()` (`xen/common/keyhandler.c:259`) (directly or via `run_all_nonirq_keyhandlers` at `:474`).
  2. `dump_domains()` acquires only `rcu_read_lock(&domlist_read_lock)` (`xen/common/keyhandler.c:270`) and walks every domain on `domain_list` (including `d->is_dying != DOMDYING_alive` domains) and every vCPU via `for_each_sched_unit_vcpu(unit, v)` (`:329`), without holding `domain_lock(d)` or `domctl_lock`.
  3. At `xen/common/keyhandler.c:338-339`, `dump_domains()` dereferences `v->vcpu_info_area.map` through `vcpu_info(v, evtchn_upcall_pending)` and `!vcpu_event_delivery_is_enabled(v)` (`xen/include/xen/shared.h:47-48`, `xen/arch/x86/include/asm/event.h:16-19`).
  4. Concurrently on another CPU, dom0 runs `XEN_DOMCTL_destroydomain` -> `domain_kill()` (`xen/common/domain.c:1338-1342`) or `XEN_DOMCTL_soft_reset` -> `domain_soft_reset()` (`xen/common/domain.c:1798-1803`) while `d` is still on `domain_list`, calling `unmap_guest_area(v, &v->vcpu_info_area)` (`xen/common/domain.c:1965-1989`).
- **Defect in plain code terms:**
  ```c
  // xen/common/keyhandler.c:334-339
  printk("    VCPU%d: CPU%d [has=%c] poll=%d "
         "upcall_pend=%02x upcall_mask=%02x ",
         v->vcpu_id, v->processor,
         v->is_running ? 'T':'F', v->poll_evtchn,
         vcpu_info(v, evtchn_upcall_pending),
         !vcpu_event_delivery_is_enabled(v));
  ```
  ```c
  // xen/common/domain.c:1974-1988
  domain_lock(d);
  map = area->map;
  if ( area == &v->vcpu_info_area )
      vcpu_info_reset(v);
  else
      area->map = NULL;
  pg = area->pg;
  area->pg = NULL;
  domain_unlock(d);

  if ( pg )
  {
      unmap_domain_page_global((void *)((unsigned long)map & PAGE_MASK));
      put_page_and_type(pg);
  }
  ```
  When a guest has registered a custom `vcpu_info` area via `VCPUOP_register_vcpu_info` (standard for Linux PV/PVH/HVM guests), `v->vcpu_info_area.map` points to a page mapped by `__map_domain_page_global(pg)` (`xen/common/domain.c:1885`). `unmap_guest_area()` resets `v->vcpu_info_area.map` under `domain_lock(d)` and immediately calls `unmap_domain_page_global()` and `put_page_and_type(pg)` without waiting for an RCU grace period (`domain_kill()` only calls `put_domain(d)` -> `call_rcu()` later at `domain.c:1348`, and `domain_soft_reset()` never removes `d` from `domain_list`). Because `dump_domains()` holds only `rcu_read_lock(&domlist_read_lock)` (not `domain_lock(d)` and not `domctl_lock`), it can load `v->vcpu_info_area.map` before `unmap_guest_area()` swaps it, and then dereference `map` after `unmap_domain_page_global()` and `put_page_and_type(pg)` execute.
  - On debug builds (`!NDEBUG`) or hosts with RAM above `DIRECTMAP_SIZE` (`mfn > PFN_DOWN(__pa(HYPERVISOR_VIRT_END - 1))`, ~5 TiB on x86-64), `map_domain_page_global()` uses `vmap()` and `unmap_domain_page_global()` calls `vunmap()` (`xen/arch/x86/domain_page.c:304-322`), causing a use-after-unmap hypervisor page fault (`#PF`).
  - On Qubes release builds (`# CONFIG_DEBUG is not set`, `NDEBUG` defined) with host RAM within the directmap, `map_domain_page_global()` returns a directmap VA (`mfn_to_virt(mfn)`), so `unmap_domain_page_global()` returns early without unmapping, reducing the race to a 1-byte use-after-free read of a released/reallocated guest page printed to the Xen console.
- **Preconditions under Qubes defaults:**
  - `CONFIG_DEBUG` is not set (Qubes ships release builds with `NDEBUG`), so `vunmap()` fault only occurs on hosts with RAM above the directmap (~5 TiB) or in debug builds; on standard Qubes hosts it is a UAF read of a freed page via directmap.
  - `CONFIG_XSM` is not set; `xsm_sysctl(XSM_PRIV)` restricts `XEN_SYSCTL_debug_keys` to dom0, and `XEN_DOMCTL_destroydomain` / `XEN_DOMCTL_soft_reset` also require dom0 (`xsm_domctl(XSM_PRIV)`). Triggering requires dom0 to run `xl debug-keys q` (or `'*'`, or serial `'q'`/`'*'`) concurrently with destroying or soft-resetting a domain that registered a custom `vcpu_info` area.
- **Duplicate search:**
  - **Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** Unfixed; `dump_domains()` still calls `vcpu_info(v, evtchn_upcall_pending)` and `!vcpu_event_delivery_is_enabled(v)` at `xen/common/keyhandler.c:346-347` without holding `domain_lock(d)`.
  - **`xsa-history.tsv`:** No XSAs recorded for `xen/common/keyhandler.c`.
  - **`r43` tree:** Identical code at `xen/common/keyhandler.c:331-332`.
  - **Tracker (`/srv/qubes-lab/tracker`):** Not previously reported (`grep` across `work/` and `advisories/` found no matching issue for `dump_domains` / `vcpu_info_area` teardown race).
- **Variants checked (`xenidx.py similar` / `query`):** Checked the top 10 similar functions (`dump_hwdom_registers`, `arch_dump_domain_info`, `dump_irq_info`, `dump_evtchn_info`, `dump_pageframe_info`, etc.) and semantic query hits for unlocked `vcpu_info` reads under `domlist_read_lock`. Other functions in `keyhandler.c` (`send_guest_vcpu_virq` at `:367` runs after `evtchn_destroy`/`evtchn_reset` clears `virq_to_evtchn`; `dump_hwdom_registers` targets only `hardware_domain`) do not share this unmap race. Also checked `v->periodic_period` at `keyhandler.c:347-352`: unlocked read races `VCPUOP_stop_periodic_timer`, though GCC `-O2` loads `v->periodic_period` once into a register before the zero check and division so it does not divide by zero in compiled x86-64 code.
- **Ratings:**
  - `defect: medium` — clear use-after-unmap (`#PF` crash in debug builds or >5 TiB RAM) / use-after-free page read (release builds within directmap) due to missing `domain_lock(d)` around `vcpu_info()` dereference in `dump_domains()`.
  - `trigger under Qubes defaults: low` — dom0/serial-only (`XSM_PRIV` gates both debug keys and domain destruction), narrow concurrency window during domain teardown/soft-reset, and release builds within the x86-64 directmap do not unmap the VA.
