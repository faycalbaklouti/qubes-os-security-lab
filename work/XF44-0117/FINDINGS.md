# Findings — Chunk X44-0117 (`r44`)

## LEAD X44-0117-01 | xen/arch/x86/mm/hap/guest_walk.c:69 | hap_p2m_ga_to_gfn leaves synthetic PFEC_implicit set on !top_page exit

- **Path from attacker to the line**:
  1. Untrusted HVM or PVH guest triggers instruction emulation accessing a system segment (GDT, LDT, IDT, or TR), entering `__hvmemul_read` (`xen/arch/x86/hvm/emulate.c:1396-1397`), `hvmemul_write` (`emulate.c:1489-1490`), `hvmemul_rmw` (`emulate.c:1543-1544`), or `hvmemul_cmpxchg` (`emulate.c:1744-1745`), which sets `pfec |= PFEC_implicit` (`1U << 18`, `xen/arch/x86/include/asm/processor.h:46`).
  2. `linear_read` (`emulate.c:1314`) or `linear_write` (`emulate.c:1371`) enters `hvmemul_linear_mmio_read` / `hvmemul_linear_mmio_write` -> `hvmemul_linear_mmio_access` (`emulate.c:1205`), either after `hvm_copy_*_guest_linear` returns `HVMTRANS_bad_gfn_to_mfn` (system segment placed on an MMIO GFN) or directly on MMIO cache replay (`emulate.c:1296`, `1356`).
  3. When `known_gpfn` is false (e.g. exit GLA did not match the system-segment GLA), `hvmemul_linear_mmio_access` calls `hvmemul_linear_to_phys` (`emulate.c:1205`) with `pfec` carrying `PFEC_implicit`.
  4. `hvmemul_linear_to_phys` (`emulate.c:896`, `911`) calls `paging_gva_to_gfn(curr, addr, &pfec)` (`xen/arch/x86/mm/p2m.c:1680`) -> `hap_gva_to_gfn` (`xen/arch/x86/mm/hap/guest_walk.c:32`) -> `hap_p2m_ga_to_gfn` (`xen/arch/x86/mm/hap/guest_walk.c:35-71`).
  5. On return of `INVALID_GFN`, `hvmemul_linear_to_phys` (`emulate.c:901`, `926`) calls `x86_emul_pagefault(pfec, addr, &hvmemul_ctxt->ctxt)` without masking `PFEC_implicit`, and the emulation exit path calls `hvm_inject_event(&ctxt.ctxt.event)` (`xen/arch/x86/hvm/io.c:72`, `xen/arch/x86/hvm/hvm.c:3882`) -> `__vmx_inject_exception` (`xen/arch/x86/hvm/vmx/vmx.c:2010-2015`) or `svm_inject_event` (`xen/arch/x86/hvm/svm/svm.c:1335-1353`).

- **What the attacker controls and what goes wrong**:
  The guest controls its `CR3` backing mapping (another vCPU can remove the `CR3` GFN via `XENMEM_remove_from_physmap` or `XENMEM_decrease_reservation` while vCPU 0 is between `hvm_copy_*` and `hvmemul_linear_to_phys` or waiting on an MMIO ioreq before cache replay) and controls its system-segment base address and emulated instruction.

  In `xen/arch/x86/mm/hap/guest_walk.c:67-71, 114-125`:
  ```c
      if ( !top_page )
      {
          *pfec &= ~PFEC_page_present;
          goto out_tweak_pfec;
      }
  ...
      *pfec = gw.pfec;

   out_tweak_pfec:
      /*
       * SDM Intel 64 Volume 3, Chapter Paging, PAGE-FAULT EXCEPTIONS:
       * The PFEC_insn_fetch flag is set only when NX or SMEP are enabled.
       */
      if ( !hvm_nx_enabled(v) && !hvm_smep_enabled(v) )
          *pfec &= ~PFEC_insn_fetch;

      return gfn_x(INVALID_GFN);
  ```
  On the normal page-walk failure path (`guest_walk.c:114`), `*pfec = gw.pfec` overwrites `*pfec` with the architectural error code constructed by `guest_walk_tables` (`xen/arch/x86/mm/guest_walk.c:112`: `gw->pfec = walk & (PFEC_user_mode | PFEC_write_access)`), which strips the synthetic input flag `PFEC_implicit` (`1U << 18`). On the `!top_page` early return (`guest_walk.c:67-70`), `hap_p2m_ga_to_gfn` clears only `PFEC_page_present` and (at line 122) `PFEC_insn_fetch`, leaving `PFEC_implicit` set in `*pfec`. Unlike `hvm_translate_get_page` (`xen/arch/x86/hvm/hvm.c:3271`: `pfinfo->ec = pfec & ~PFEC_implicit`), `hvmemul_linear_to_phys` (`emulate.c:901, 926`) passes `pfec` straight into `x86_emul_pagefault()`.

  Consequences:
  - **Debug Xen builds (`CONFIG_DEBUG=y`) — `shown`**: `__vmx_inject_exception` (`vmx.c:2012`: `ASSERT(error_code == (uint16_t)error_code)`) and `svm_inject_event` (`svm.c:1352`: `ASSERT(!eventinj.ev || eventinj.ec == (uint16_t)eventinj.ec)`) fail because `error_code` has bit 18 (`0x40000`) set, panicking the host.
  - **Release Intel VMX builds (Qubes default, `CONFIG_DEBUG` off) — `shown`**: `__vmwrite(VM_ENTRY_EXCEPTION_ERROR_CODE, error_code)` (`vmx.c:2013`) writes bit 18 (`0x40000`) to `VM_ENTRY_EXCEPTION_ERROR_CODE`, violating the Intel SDM VM-entry check that bits 31:15 must be 0 when delivering an exception error code. VM entry fails with `VMX_INSN_INVALID_CONTROL_STATE`, and `vmx_vmentry_failure()` (`xen/arch/x86/hvm/vmx/vmcs.c:1845-1849`) dumps the VMCS to the Xen console and calls `domain_crash(curr->domain)` (crashing only the offending guest).
  - **Release AMD SVM builds — `inferred`**: `svm_inject_event` (`svm.c:1338`) writes `0x40000` into `vmcb->event_inj.ec`, either injecting a non-architectural `#PF` error code or failing VMRUN (`domain_crash` of the offending guest only).

- **Preconditions under Qubes defaults and unknowns**:
  - Domain type: HVM or PVH qube using HAP (default for all Qubes AppVMs and HVMs) with at least 2 vCPUs (Qubes default `vcpus = 2`) so one vCPU can unmap the CR3 GFN while another vCPU enters `hvmemul_linear_to_phys` with `PFEC_implicit`.
  - Config / XSM: No special Xen config or XSM privilege required (`XENMEM_remove_from_physmap` / `XENMEM_decrease_reservation` on self is permitted to every domain).
  - Unknown: Whether a single-vCPU path exists where `linear_read`/`linear_write` skips `hvm_copy_*` via `hvmemul_find_mmio_cache` while `top_page` is already absent without a second vCPU unmapping CR3 in between; also whether AMD Zen 5 hardware rejects `eventinj.ec = 0x40000` at VMRUN or delivers it to the guest.

- **Decisive observation for a lab test**:
  Observe an HVM/PVH qube executing an emulated system-segment memory access whose linear address falls in MMIO while the vCPU's CR3 GFN is removed from its p2m before `hvmemul_linear_to_phys` runs. On a debug hypervisor, Xen hits the 16-bit error-code `ASSERT` at `vmx.c:2012` or `svm.c:1352`; on a release Intel Qubes hypervisor, Xen logs `VMRESUME error: 0x7` (or `VMX_INSN_INVALID_CONTROL_STATE`), dumps the VMCS showing `VM_ENTRY_EXCEPTION_ERROR_CODE` with bit 18 (`0x40000`) set, and crashes the guest domain.

- **Duplicate search**:
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` 4.23-unstable): `git log -L 65,75:xen/arch/x86/mm/hap/guest_walk.c` shows the last functional change to the `!top_page` block was `e3e4ae8bb8` (`x86/mm: clean up pfec handling in gva_to_gfn`); `HEAD:xen/arch/x86/mm/hap/guest_walk.c` still has `*pfec &= ~PFEC_page_present; goto out_tweak_pfec;` verbatim — **not fixed**.
  - `xsa-history.tsv`: `guest_walk.c` lists `XSA-173` (`4c5d78a10dc8`, which rewrote `guest_walk_tables` to populate `gw.pfec` cleanly and changed `guest_walk.c:114` to `*pfec = gw.pfec`, but left the `!top_page` exit at line 69 untouched).
  - Tracker grep (`/srv/qubes-lab/tracker`): grep for `hap_p2m_ga_to_gfn` and `PFEC_implicit` found no advisory, finding, or issue covering this bug (only raw diff lines in `work/EXP-U56/src/diffs/`).

- **Comparison with `r43`**:
  `diff -u trees/r43/xen/arch/x86/mm/hap/guest_walk.c trees/r44/xen/arch/x86/mm/hap/guest_walk.c` is empty; `r43` has the exact same code.

- **Variants**:
  - `xenidx.py similar r44:xen/arch/x86/mm/hap/guest_walk.c:hap_p2m_ga_to_gfn -k 15`: checked `hap_gva_to_gfn` (`guest_walk.c:28`, delegates), `hap_p2m_ga_to_gfn_real_mode` (`hap.c:852`, never returns `INVALID_GFN`), `paging_gva_to_gfn` (`p2m.c:1632`, delegates), `map_domain_gfn` (`xen/arch/x86/mm/guest_walk.c:534`, sets `*pfec` to 0 or synthetic flags cleanly). Also checked shadow counterpart `sh_gva_to_gfn` (`xen/arch/x86/mm/shadow/multi.c:3006-3035`), which has no `!top_page` shortcut and always assigns `*pfec = gw.pfec`.
  - `xenidx.py query --tree r44 "page walk clears PFEC_page_present on error without stripping synthetic PFEC_implicit" -k 10`: checked `handle_PF` (`traps.c:1743`), `nvmx_update_pfec` (`vvmx.c:757`), `_page_fault` (`shadow/none.c:36`); none had the same bug. Checked callers of `paging_gva_to_gfn`: `hvm_translate_get_page` (`hvm.c:3271`) explicitly masks `pfec & ~PFEC_implicit`, whereas `hvmemul_linear_to_phys` (`emulate.c:901, 926`) lacks that mask and is the exposed consumer.

- **Qubes defaults for required features/modes/parameters**:
  - HAP enabled (`CONFIG_HVM=y`, `# CONFIG_SHADOW_PAGING is not set` in `trees/r44/xen/.config`; `opt_hap_enabled = true` in `xen/arch/x86/hvm/hvm.c:93`): **on** for all PVH and HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:38-57`); guest cannot change it.
  - Multi-vCPU (`vcpus >= 2`): **2 by default** (`qubes-core-admin/qubes/vm/qubesvm.py:899-903`); guest cannot change it.
  - `CONFIG_DEBUG`: **off** (`# CONFIG_DEBUG is not set` in `trees/r44/xen/.config`, release hypervisor); guest cannot change it (limits release impact on Qubes to self-domain-crash + VMCS console dump rather than host panic).
  - XSM: **off** (`# CONFIG_XSM is not set` in `trees/r44/xen/.config`); guest cannot change it.

- **Ratings**:
  - `defect: high` — `hap_p2m_ga_to_gfn` violates its output contract on `!top_page` by leaving synthetic `PFEC_implicit` (`1U << 18`) in `*pfec`, causing `hvmemul_linear_to_phys` to inject a non-16-bit error code that panics debug Xen builds and fails VM entry on Intel VMX.
  - `trigger under Qubes defaults: medium` — reachable by any default 2-vCPU HVM/PVH qube via system-segment MMIO emulation plus concurrent CR3 GFN removal, though under Qubes' release build (`CONFIG_DEBUG` off) the consequence is a VM-entry failure and self-crash of the attacking qube (plus VMCS console output) rather than a host panic.

---

## LEAD X44-0117-02 | xen/arch/x86/mm/hap/hap.c:72 | hap_track_dirty_vram lacks d->is_dying check under paging_lock, leaking hap_dirty_vram on teardown race

- **Path from attacker to the line**:
  1. Compromised PV64 Linux stub domain invokes `HYPERVISOR_dm_op(target_domid, ...)` with `op.op == XEN_DMOP_track_dirty_vram` and `nr > 0`.
  2. `dm_op` (`xen/arch/x86/hvm/dm.c:355-365`) acquires only an RCU read lock via `rcu_lock_remote_domain_by_id(op_args->domid, &d)`, verifies `is_hvm_domain(d)`, and passes `xsm_dm_op(XSM_DM_PRIV, d)` because the stub domain is `d`'s device model.
  3. `dm_op` (`dm.c:459`) calls `track_dirty_vram(d, data->first_pfn, data->nr, &op_args->buf[1])` (`dm.c:47-66`).
  4. `track_dirty_vram` checks `if ( d->is_dying ) return -ESRCH;` (`dm.c:54`) outside `paging_lock(d)`, then calls `hap_track_dirty_vram(d, first_pfn, nr_frames, buf->h)` (`dm.c:65`).
  5. `hap_track_dirty_vram` (`xen/arch/x86/mm/hap/hap.c:68-85`) allocates `dirty_bitmap = vzalloc(size)` (`hap.c:68`) and then acquires `paging_lock(d)` (`hap.c:72`) without re-checking `d->is_dying`.

- **What the attacker controls and what goes wrong**:
  The stub domain controls when and how often it calls `XEN_DMOP_track_dirty_vram` (and can also initiate target shutdown via `XEN_DMOP_remote_shutdown`), as well as `nr_frames` (up to `262,144`, causing a 32 KiB `vzalloc(size)` before `paging_lock(d)`).

  In `xen/arch/x86/mm/hap/hap.c:63-85`:
  ```c
      if ( nr_frames )
      {
          unsigned int size = DIV_ROUND_UP(nr_frames, BITS_PER_BYTE);

          rc = -ENOMEM;
          dirty_bitmap = vzalloc(size);
          if ( !dirty_bitmap )
              goto out;

          paging_lock(d);

          dirty_vram = d->arch.hvm.dirty_vram.hap;
          if ( !dirty_vram )
          {
              rc = -ENOMEM;
              if ( (dirty_vram = xzalloc(struct hap_dirty_vram)) == NULL )
              {
                  paging_unlock(d);
                  goto out;
              }

              d->arch.hvm.dirty_vram.hap = dirty_vram;
          }
  ```
  And in `hap_teardown` (`hap.c:624-642`) and `paging_final_teardown` (`xen/arch/x86/mm/paging.c:820-832`):
  ```c
      paging_lock(d); /* Keep various asserts happy */

      if ( d->arch.paging.total_pages != 0 )
      {
          hap_set_allocation(d, 0, preempted);
          ...
          ASSERT(d->arch.paging.total_pages == 0);
      }

      d->arch.paging.mode &= ~PG_log_dirty;

      XFREE(d->arch.hvm.dirty_vram.hap);

  out:
      paging_unlock(d);
  ```
  ```c
      if ( hap )
          hap_final_teardown(d);
      ...
      if ( d->arch.paging.total_pages )
      {
          if ( hap )
              hap_teardown(d, NULL);
  ```
  Because `dm_op` holds only an RCU read lock on `d`, `domain_kill(d)` -> `domain_relinquish_resources(d)` -> `paging_teardown(d)` -> `hap_teardown(d)` runs concurrently while `hap_track_dirty_vram` is between `dm.c:54` and `hap.c:72`. Once `hap_teardown` frees `d->arch.hvm.dirty_vram.hap` (`hap.c:638`) and drains `d->arch.paging.total_pages` to `0` (`hap.c:628-633`), `hap_track_dirty_vram` acquires `paging_lock(d)` (`hap.c:72`), never checks `d->is_dying`, sees `d->arch.hvm.dirty_vram.hap == NULL`, allocates a new `struct hap_dirty_vram` (`hap.c:78`), and stores it in `d->arch.hvm.dirty_vram.hap` (`hap.c:84`). When `dm_op` later drops its RCU lock and `arch_domain_destroy` -> `paging_final_teardown` runs, `hap_final_teardown` (`hap.c:543-557`) does not free `dirty_vram.hap`, and `paging_final_teardown` (`paging.c:826`) skips `hap_teardown` because `d->arch.paging.total_pages == 0`.

  Consequences:
  - **Permanent Xen heap memory leak — `shown`**: `struct hap_dirty_vram` allocated by `xzalloc` at `hap.c:78` is never freed after the target domain is destroyed.
  - **Post-teardown execution on a dying domain — `shown`**: `hap_track_dirty_vram` proceeds past `hap.c:96` to call `domain_pause(d)`, `p2m_enable_hardware_log_dirty(d)` (which fails safely inside `hap_alloc` due to `hap.c:240`), `domain_unpause(d)`, and `p2m_change_type_range(d, ...)` (which mutates `p2m->logdirty_ranges` and `p2m` entries on a domain whose `hap_teardown` has already finished).

- **Preconditions under Qubes defaults and unknowns**:
  - Domain type: Compromised PV64 Linux stub domain running for an HVM qube (default for `sys-net`, `sys-usb`, and all HVM qubes in Qubes OS).
  - Timing: Target HVM domain must enter `domain_kill` / `domain_relinquish_resources` (triggered by dom0 shutdown/destroy or by the stub domain calling `XEN_DMOP_remote_shutdown`) concurrently with `XEN_DMOP_track_dirty_vram`.
  - Unknown: Practical probability of hitting the window between `dm.c:54` and `hap.c:72` on Qubes bare-metal hosts without debug instrumentation; one leaked `struct hap_dirty_vram` occurs per target HVM teardown, so significant host memory exhaustion requires repeated HVM teardown cycles.

- **Decisive observation for a lab test**:
  During HVM domain destruction raced with repeated `XEN_DMOP_track_dirty_vram` calls from its stub domain (or instrumented delay between `dm.c:54` and `hap.c:72`), observe `d->arch.hvm.dirty_vram.hap != NULL` at entry to `arch_domain_destroy` / `paging_final_teardown` when `d->arch.paging.total_pages == 0`, proving that the `xzalloc(struct hap_dirty_vram)` allocation outlives `domain_destroy` unfreed.

- **Duplicate search**:
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` 4.23-unstable): `HEAD:xen/arch/x86/mm/hap/hap.c:54-163` has the exact same `hap_track_dirty_vram` with no `d->is_dying` check inside `paging_lock(d)` and no `XFREE(d->arch.hvm.dirty_vram.hap)` in `hap_final_teardown` — **not fixed**.
  - `xsa-history.tsv`: `hap.c` lists `XSA-397` (`4f4db53784d9`, `XEN_DMOP_track_dirty_vram` racing without `domctl_lock`); `XSA-104` (`46a49b91f102`) fixed unsynchronized `dirty_vram` reads in shadow mode. Neither added a `d->is_dying` check under `paging_lock(d)` in `hap_track_dirty_vram`.
  - Tracker grep (`/srv/qubes-lab/tracker`): grep for `hap_track_dirty_vram` and `dirty_vram` found no advisory or issue for this teardown race/leak (only historical `XSA-104` table entries, QEMU client-side harness `#11326a`, and `EXP-U56` diff summaries).

- **Comparison with `r43`**:
  `diff -u trees/r43/xen/arch/x86/mm/hap/hap.c trees/r44/xen/arch/x86/mm/hap/hap.c` shows the only differences in `hap_track_dirty_vram` are renaming `struct sh_dirty_vram` -> `struct hap_dirty_vram`, `d->arch.hvm.dirty_vram` -> `d->arch.hvm.dirty_vram.hap`, and `paging_log_dirty_range` -> `p2m_log_dirty_range`. `r43` has the **exact same bug** (and leaks the larger `struct sh_dirty_vram`).

- **Variants**:
  - `xenidx.py similar r44:xen/arch/x86/mm/hap/hap.c:hap_track_dirty_vram -k 15`: checked `track_dirty_vram` (`dm.c:47`, performs the unsynchronized `d->is_dying` check at line 54), `hap_enable_log_dirty`/`hap_disable_log_dirty`/`hap_clean_dirty_bitmap` (dom0-only `domctl`), and `p2m_log_dirty_range` (`p2m.c:2192`). Also checked `shadow_track_dirty_vram` (`xen/arch/x86/mm/shadow/hvm.c:998-1074`, not built in Qubes because `# CONFIG_SHADOW_PAGING is not set`): **same variant bug** — `shadow_track_dirty_vram` also lacks a `d->is_dying` check under `paging_lock(d)` and allocates `struct sh_dirty_vram`, `sl1ma` (up to 2 MiB), and `dirty_bitmap` (up to 32 KiB) that are freed only in `shadow_teardown` (`shadow/common.c:2320-2324`).
  - `xenidx.py query --tree r44 "allocate per-domain structure under paging_lock without checking domain is_dying racing with teardown" -k 10`: checked `hap_alloc` (`hap.c:240`, explicitly checks `d->is_dying` under `paging_lock` — contrasting directly with `hap_track_dirty_vram`), `paging_teardown` (`paging.c:784`), `paging_set_allocation` (`paging.c:944`).

- **Qubes defaults for required features/modes/parameters**:
  - HVM qubes with PV64 Linux stub domain: **on by default** for `sys-net`, `sys-usb`, and HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:38-51, 187-226`, `linux-stubdom` defaults to `True`); guest cannot change it.
  - HAP enabled (`CONFIG_HVM=y`, `# CONFIG_SHADOW_PAGING is not set` in `trees/r44/xen/.config`): **on**; guest cannot change it.
  - XSM dummy policy (`# CONFIG_XSM is not set` in `trees/r44/xen/.config`): `xsm_dm_op(XSM_DM_PRIV, d)` **allows** the stub domain to call `XEN_DMOP_track_dirty_vram` on its target domain; guest cannot change it.

- **Ratings**:
  - `defect: high` — missing `d->is_dying` check under `paging_lock(d)` directly causes a guaranteed `struct hap_dirty_vram` Xen heap leak (and post-teardown p2m activity) whenever `hap_track_dirty_vram` races with `hap_teardown`, and mirrors the same unfixed pattern in `shadow_track_dirty_vram`.
  - `trigger under Qubes defaults: medium` — directly reachable by any HVM stub domain via `XEN_DMOP_track_dirty_vram`, but requires winning a timing race during target HVM teardown and leaks one small struct per destroyed HVM domain.

---

## LEAD X44-0117-03 | xen/arch/x86/mm/hap/hap.c:127 | hap_track_dirty_vram runs p2m_log_dirty_range over up to 262144 PFNs without preemption under p2m_lock

- **Path from attacker to the line**:
  1. Compromised PV64 Linux stub domain invokes `HYPERVISOR_dm_op(target_domid, ...)` with `XEN_DMOP_track_dirty_vram` (`first_pfn`, `nr = 262144`, `buf[1].size >= 32768`).
  2. `dm_op` (`xen/arch/x86/hvm/dm.c:355-365, 447-460`) validates `xsm_dm_op(XSM_DM_PRIV, d)` and calls `track_dirty_vram` (`dm.c:47-66`).
  3. `track_dirty_vram` allows `nr_frames` up to `GB(1) >> PAGE_SHIFT` (`262,144`, `dm.c:51`) and calls `hap_track_dirty_vram` (`dm.c:65`).
  4. On a second call with the same `(begin_pfn, nr_frames)`, `hap_track_dirty_vram` takes the `else` branch (`xen/arch/x86/mm/hap/hap.c:117-130`), calls `domain_pause(d)` (`hap.c:121`), `p2m_flush_hardware_cached_dirty(d)` (`hap.c:124`), and `p2m_log_dirty_range(d, begin_pfn, nr_frames, dirty_bitmap)` (`hap.c:127`) -> `xen/arch/x86/mm/p2m.c:2192-2218`.
  5. Additionally, the same stub domain can register up to 64 entries in `d->arch.hvm.pinned_cacheattr_ranges` via `XEN_DMOP_pin_memory_cacheattr` (`dm.c:605` -> `hvm_set_mem_pinned_cacheattr`, `xen/arch/x86/hvm/mtrr.c:669`).

- **What the attacker controls and what goes wrong**:
  The stub domain controls `begin_pfn` and `nr_frames` (up to `262,144`) in `XEN_DMOP_track_dirty_vram`, and can also populate up to 64 pinned cache-attribute ranges via `XEN_DMOP_pin_memory_cacheattr`.

  In `xen/arch/x86/mm/hap/hap.c:117-130`:
  ```c
          else
          {
              paging_unlock(d);

              domain_pause(d);

              /* Flush dirty GFNs potentially cached by hardware. */
              p2m_flush_hardware_cached_dirty(d);

              /* get the bitmap */
              p2m_log_dirty_range(d, begin_pfn, nr_frames, dirty_bitmap);

              domain_unpause(d);
          }
  ```
  And in `xen/arch/x86/mm/p2m.c:2209-2217`:
  ```c
      p2m_lock(p2m);

      for ( i = 0, pfn = begin_pfn; pfn < begin_pfn + nr; i++, pfn++ )
          if ( !p2m_change_type_one(d, pfn, p2m_ram_rw, p2m_ram_logdirty) )
              dirty_bitmap[i >> 3] |= (1 << (i & 7));

      p2m_unlock(p2m);

      guest_flush_tlb_mask(d, d->dirty_cpumask);
  ```
  Unlike sibling `dm_op` handlers that iterate over guest PFNs (`set_mem_type` at `dm.c:288-296` and `XEN_DMOP_map_mem_type_to_ioreq_server` at `dm.c:426-438`, both of which check `hypercall_preempt_check()` and return `-ERESTART` every 256 PFNs), `hap_track_dirty_vram` -> `p2m_log_dirty_range` holds `p2m_lock(p2m)` across all `262,144` iterations (`1024x` the 256-PFN batch size) with **no preemption check**. Each iteration executes `p2m_change_type_one` (`p2m.c:819-842`): a 4-level EPT/NPT lookup (`p2m->get_entry`), `p2m_recalc_type` (`rangeset_contains_range`), and when `pt == p2m_ram_rw`, `p2m_set_entry` (`ept_set_entry` / `p2m_pt_set_entry`), which can split 2 MiB/1 GiB superpages and invokes `epte_get_entry_emt` (scanning up to 64 `pinned_cacheattr_ranges` entries per EPT write, up to ~16.7M range checks per call).

  Consequences:
  - **Long non-preemptible hypervisor pCPU hold and `p2m_lock` contention — `shown`**: a single `XEN_DMOP_track_dirty_vram` call monopolizes the calling pCPU without yielding across 262,144 `p2m_change_type_one` operations while holding `p2m_lock(p2m)` and pausing `d`.
  - **Host soft-lockup / Xen watchdog timeout DoS — `inferred`**: if the non-preemptible execution duration of 262,144 `p2m_change_type_one` + superpage split + 64-entry `pinned_cacheattr_ranges` scans exceeds Xen's watchdog threshold (or blocks timers/softirqs/dom0 `p2m_lock` waiters across back-to-back calls), it can trigger host scheduling starvation or a watchdog panic. Exact wall-clock duration on bare-metal Qubes hardware is not established by static review alone.

- **Preconditions under Qubes defaults and unknowns**:
  - Domain type: Compromised PV64 Linux stub domain of an HVM qube (`sys-net`, `sys-usb`, or any HVM qube in Qubes OS).
  - Config / XSM: No special config or XSM privilege required beyond normal stubdom `XSM_DM_PRIV`. Worst-case EPT write path requires pages in `[begin_pfn, begin_pfn + 262144)` to be mapped as `p2m_ram_rw` (e.g., an HVM qube with >= 1 GiB RAM whose pages were written since the initial tracking call, or mapped/dirtied via the stubdom's foreign memory mappings of its target).
  - Unknown: Measured wall-clock latency of one `nr_frames = 262144` call with 64 pinned cacheattr ranges on Qubes bare-metal Intel EPT and AMD NPT CPUs (whether a single call crosses the 5 s Xen watchdog timeout or only causes hundreds of milliseconds of pCPU/softirq latency).

- **Decisive observation for a lab test**:
  Time a single `XEN_DMOP_track_dirty_vram(first_pfn=0, nr=262144)` steady-state call from a stub domain targeting a 1+ GiB HVM domain after registering 64 pinned cacheattr ranges and dirtying the 262,144 frames, while measuring pCPU stall duration (`xen` softirq/timer latency or watchdog timeout trigger) and `p2m_lock` hold time.

- **Duplicate search**:
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` 4.23-unstable): `HEAD:xen/arch/x86/mm/hap/hap.c:117-130` and `xen/arch/x86/mm/p2m.c:2192-2218` still run the exact same non-preemptible 262,144-PFN loop — **not fixed**.
  - `xsa-history.tsv`: `hap.c` lists `XSA-77` and `XSA-97` (`95e6d8222468`, making log-dirty operations preemptible), neither of which added preemption to `hap_track_dirty_vram` / `p2m_log_dirty_range`; `dm.c:51`'s `GB(1) >> PAGE_SHIFT` cap was introduced in `86ad4d054a` (2017) without preemption.
  - Tracker grep (`/srv/qubes-lab/tracker`): grep for `hap_track_dirty_vram` and `p2m_log_dirty_range` found no existing advisory or issue covering this non-preemptible loop.

- **Comparison with `r43`**:
  `trees/r43/xen/arch/x86/mm/hap/hap.c:124` calls `paging_log_dirty_range(d, begin_pfn, nr_frames, dirty_bitmap)`, which executes the same non-preemptible `for` loop calling `p2m_change_type_one` under `p2m_lock(p2m)` (renamed/moved to `p2m_log_dirty_range` in `240bde75cb`). `r43` has the **exact same bug**.

- **Variants**:
  - `xenidx.py similar r44:xen/arch/x86/mm/hap/hap.c:hap_track_dirty_vram -k 15`: checked `p2m_log_dirty_range` (`p2m.c:2192`, the callee containing the unpreempted loop), `track_dirty_vram` (`dm.c:47`, enforces only the 262,144-frame cap), and `shadow_track_dirty_vram` (`xen/arch/x86/mm/shadow/hvm.c:1084`, loops `nr_frames` times under `p2m_lock` + `paging_lock` without preemption — same variant, not built in Qubes because `# CONFIG_SHADOW_PAGING is not set`).
  - `xenidx.py query --tree r44 "loop over guest pfn range calling p2m_change_type_one without hypercall preemption" -k 10`: checked `set_mem_type` (`dm.c:218-300`, properly yields every 256 iterations at line 288), `p2m_finish_type_change` (`p2m.c:1011`, called in 256-GFN batches with preemption by `dm.c:426-438`), `p2m_change_type_range` (`p2m.c:934`, uses O(log N) EPT/NPT recalc bit marking rather than per-4K-PFN iteration).

- **Qubes defaults for required features/modes/parameters**:
  - HVM qubes with PV64 Linux stub domain: **on by default** for `sys-net`, `sys-usb`, and HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:38-51, 187-226`); guest cannot change it.
  - HAP enabled (`CONFIG_HVM=y`, `# CONFIG_SHADOW_PAGING is not set` in `trees/r44/xen/.config`): **on**; guest cannot change it.
  - XSM dummy policy (`# CONFIG_XSM is not set` in `trees/r44/xen/.config`): allows `XEN_DMOP_track_dirty_vram` and `XEN_DMOP_pin_memory_cacheattr` from a stub domain to its target HVM (`xsm_dm_op(XSM_DM_PRIV, d)`); guest cannot change it.
  - Xen watchdog (`watchdog` command-line option): `unknown` whether Qubes ships `watchdog` enabled in default GRUB/Xen boot parameters (not checked in dom0 config here); pCPU starvation and softirq latency occur regardless of watchdog setting.

- **Ratings**:
  - `defect: medium` — clear omission of hypercall preemption across 262,144 `p2m_change_type_one` operations under `p2m_lock`, directly inconsistent with sibling 256-GFN preempted `dm_op` loops (`set_mem_type`, `XEN_DMOP_map_mem_type_to_ioreq_server`), though bounded to 262,144 frames by `dm.c:51` so actual watchdog-triggering latency must be confirmed on hardware.
  - `trigger under Qubes defaults: high` — any compromised HVM stub domain can invoke `XEN_DMOP_track_dirty_vram` with `nr = 262144` and `XEN_DMOP_pin_memory_cacheattr` directly under default Qubes configuration with no race required.
