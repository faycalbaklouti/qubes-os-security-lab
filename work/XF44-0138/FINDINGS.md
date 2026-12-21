# Chunk X44-0138 Findings

Tree reviewed: `r44` (`RELEASE-4.22.0` + `qubes-vmm-xen` `main` patch queue).
Comparison tree: `r43` (`RELEASE-4.19.6` + `qubes-vmm-xen` `release4.3` rel 9 patch queue).
Newest upstream tree checked for duplicates: `QubesOS/xen` `dev-qubes` (`119f9b8f47`, `4.23-unstable`).

---

## LEAD X44-0138-01 | xen/arch/x86/hvm/dm.c:51 | track_dirty_vram permits 262144-frame unpreempted p2m_log_dirty_range under p2m_lock and lacks first_pfn + nr_frames wrap check

- **Path from attacker to line:**
  - PV64 stub domain hypercall `__HYPERVISOR_dm_op` -> `do_dm_op` (`xen/common/dm.c:22-41`) -> `dm_op` (`xen/arch/x86/hvm/dm.c:325`, `case XEN_DMOP_track_dirty_vram` at `dm.c:447-460`) -> `track_dirty_vram` (`xen/arch/x86/hvm/dm.c:47-66`) -> `hap_track_dirty_vram` (`xen/arch/x86/mm/hap/hap.c:54-135`) -> `p2m_log_dirty_range` (`xen/arch/x86/mm/p2m.c:2192-2218`).
- **Attacker-controlled inputs and defect:**
  - The stub domain controls `data->first_pfn` (`uint64_t`), `data->nr` (`uint32_t`, passed as `unsigned int nr_frames`), and `op_args->buf[1].size`.
  - Quoted code (`xen/arch/x86/hvm/dm.c:47-66`):
    ```c
    static int track_dirty_vram(struct domain *d, xen_pfn_t first_pfn,
                                unsigned int nr_frames,
                                const struct xen_dm_op_buf *buf)
    {
        if ( nr_frames > (GB(1) >> PAGE_SHIFT) )
            return -EINVAL;
    ...
        return shadow_mode_enabled(d)
            ? shadow_track_dirty_vram(d, first_pfn, nr_frames, buf->h)
            :    hap_track_dirty_vram(d, first_pfn, nr_frames, buf->h);
    }
    ```
  - And in `p2m_log_dirty_range` (`xen/arch/x86/mm/p2m.c:2209-2215`):
    ```c
        p2m_lock(p2m);

        for ( i = 0, pfn = begin_pfn; pfn < begin_pfn + nr; i++, pfn++ )
            if ( !p2m_change_type_one(d, pfn, p2m_ram_rw, p2m_ram_logdirty) )
                dirty_bitmap[i >> 3] |= (1 << (i & 7));

        p2m_unlock(p2m);
    ```
  - Two checks are missing in `track_dirty_vram`:
    1. Unlike `modified_memory` (`dm.c:118, 193-199`) and `set_mem_type` (`dm.c:288-296`), which preempt every `256` PFNs, `track_dirty_vram` permits `nr_frames` up to `GB(1) >> PAGE_SHIFT` (`262,144` pages). On a repeat call with the same `(first_pfn, nr_frames)`, `hap_track_dirty_vram` pauses `d` and runs `p2m_log_dirty_range` across all `262,144` GFNs in one unpreempted loop under `p2m_lock(p2m)`, calling `p2m_change_type_one` (and `ept_sync_domain` per dirty page at `xen/arch/x86/mm/p2m-ept.c:970-971`) without checking `hypercall_preempt_check()` or processing softirqs.
    2. Unlike `modified_memory` (`dm.c:145-149`) and `set_mem_type` (`dm.c:221, 235-237`), `track_dirty_vram` does not check `first_pfn + nr_frames < first_pfn` or `first_pfn + nr_frames > domain_get_maximum_gpfn(d) + 1`, allowing wrapped `dirty_vram->begin_pfn > dirty_vram->end_pfn` values to be stored in `d->arch.hvm.dirty_vram.hap` (`hap.c:93-94`).
  - Consequences:
    - `shown`: Up to `262,144` iterations of `p2m_change_type_one` (each walking the 4-level P2M/EPT and calling `ept_sync_domain` on `p2m_ram_rw -> p2m_ram_logdirty` transitions) execute inside a single unpreempted hypercall while holding `p2m_lock(p2m)`.
    - `shown`: Wrapped `first_pfn + nr_frames` stores `dirty_vram->end_pfn < dirty_vram->begin_pfn` (`hap.c:93-94`), though `change_type_range` (`p2m.c:869-878`) and `p2m_log_dirty_range` (`p2m.c:2211`) exit early when `start > end` / `begin_pfn >= begin_pfn + nr`.
    - `inferred`: Repeated `262,144`-page calls on populated dirty RAM can stall the physical CPU long enough to delay softirqs or trip the Xen NMI watchdog if repeated or combined with cross-CPU EPT shootdowns.
- **Preconditions under Qubes defaults:**
  - Compromised PV64 stub domain (`sys-net-dm`, `sys-usb-dm`, or any HVM qube's `-dm` domain) targeting its paired HAP-enabled HVM domain (`XSM_DM_PRIV`). Whether `262,144` dirty-page transitions on modern hardware exceed the Xen watchdog timeout without source execution was not established by static review alone.
- **Decisive lab observation:**
  - Measure wall-clock duration and Xen softirq/watchdog behavior in dom0 serial console when a stub domain issues two consecutive `XEN_DMOP_track_dirty_vram` calls with `nr = 262144` over `1 GiB` of dirtied HVM RAM.
- **Duplicate search:**
  - `QubesOS/xen` `dev-qubes` (`119f9b8f47`): `track_dirty_vram` in `xen/arch/x86/hvm/dm.c` and `p2m_log_dirty_range` in `xen/arch/x86/mm/p2m.c` are unchanged.
  - `xsa-history.tsv`: `XSA-506` (`aef948a300da`) added `if ( op_args->nr_bufs < 2 ) break;` at `dm.c:456`, not preemption or `first_pfn` bounds.
  - `/srv/qubes-lab/tracker`: grep for `track_dirty_vram` found no existing issue or advisory (`11326a-qemu-902-xen-hvm-dirty-bitmap.patch` is a QEMU-side bitmap bounds patch; `EXP-U19` noted `change_type_range` `start > end` clipping as clean without checking the 262,144-page unpreempted `p2m_log_dirty_range` loop).
- **Comparison with `r43`:**
  - `r43` (`xen/arch/x86/hvm/dm.c:47-66`) has identical code.
- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/dm.c:track_dirty_vram`: checked `hap_track_dirty_vram` (`hap.c:54-163`, unpreempted `p2m_log_dirty_range` caller), `hvm_mapped_guest_frames_mark_dirty` (`hvm.c:2797`, bounded list of permanent mappings), `acquire_vmtrace_buf` (`memory.c:1350`, bounded by toolstack `vmtrace_size`), and `modified_memory` (`dm.c:111`, properly preempted at 256 PFNs).
  - `xenidx.py query --tree r44 "loop over guest PFN range holding p2m lock without preemption check"`: checked `get_mfn_from_pfn` (`mm.c:4702`), `get_gfn_query_unlocked` (`p2m.h:541`), `put_gfn` (`p2m.h:517`), `p2m_put_gfn` (`p2m.c:339`), and `hvm_monitor_check_p2m` (`monitor.c:260`); all operate on a single PFN per call.
- **Optional features / parameters and Qubes defaults:**
  - `CONFIG_IOREQ_SERVER=y` (`xen/.config`, fixed at build time; guest cannot change).
  - `# CONFIG_XSM is not set` (`xen/.config`; `xsm_dm_op(XSM_DM_PRIV, d)` uses `xen/include/xsm/dummy.h:93-95`, granting access to `src->target == d`; guest cannot change).
  - HVM + Linux PV64 stub domain: enabled by default for `sys-net`, `sys-usb`, and all `virt_mode='hvm'` qubes (`qubes-core-admin/qubes/vm/qubesvm.py:187-192, 261-268` and `templates/libvirt/xen.xml:187-200`; guest cannot change).
  - HAP (`hap_enabled(d)`): enabled by default on EPT/NPT hardware in libxl for HVM domains (`shadow_mode_enabled(d)` is off and `CONFIG_SHADOW_PAGING` is not enabled in Qubes `xen/.config`; guest cannot change).
- **Ratings:**
  - `defect: medium` — `262,144` individual `p2m_change_type_one` page-walk and `ept_sync_domain` operations under `p2m_lock` with zero preemption contradicts the 256-PFN batching enforced elsewhere in `dm.c`, and `first_pfn + nr_frames` lacks wraparound checking.
  - `trigger under Qubes defaults: high` — any HVM stub domain (`sys-net-dm`, `sys-usb-dm`) can directly invoke `XEN_DMOP_track_dirty_vram` with `nr = 262144` on its target HVM domain (note: default HVM RAM for `sys-net`/`sys-usb` is smaller than 1 GiB, while non-populated GFNs still walk the P2M under `p2m_lock` and larger HVM qubes have >= 1 GiB populated RAM).

---

## LEAD X44-0138-02 | xen/arch/x86/hvm/dm.c:54 | track_dirty_vram checks d->is_dying without paging_lock, racing hap_teardown and leaking struct hap_dirty_vram

- **Path from attacker to line:**
  - PV64 stub domain hypercall `__HYPERVISOR_dm_op` -> `do_dm_op` (`xen/common/dm.c:41`) -> `dm_op` (`xen/arch/x86/hvm/dm.c:459`) -> `track_dirty_vram` (`xen/arch/x86/hvm/dm.c:54`) -> `hap_track_dirty_vram` (`xen/arch/x86/mm/hap/hap.c:68-85`).
- **Attacker-controlled inputs and defect:**
  - The stub domain controls the timing of `XEN_DMOP_track_dirty_vram` (`nr > 0`) relative to target domain shutdown/destruction (`XEN_DMOP_remote_shutdown` or dom0 `domain_kill`).
  - Quoted code (`xen/arch/x86/hvm/dm.c:54-65`):
    ```c
        if ( d->is_dying )
            return -ESRCH;
    ...
        return shadow_mode_enabled(d)
            ? shadow_track_dirty_vram(d, first_pfn, nr_frames, buf->h)
            :    hap_track_dirty_vram(d, first_pfn, nr_frames, buf->h);
    ```
  - And in `hap_track_dirty_vram` (`xen/arch/x86/mm/hap/hap.c:68-85`) vs `hap_teardown` (`hap.c:624-641`):
    ```c
        dirty_bitmap = vzalloc(size);
        if ( !dirty_bitmap )
            goto out;

        paging_lock(d);

        dirty_vram = d->arch.hvm.dirty_vram.hap;
        if ( !dirty_vram )
        {
            rc = -ENOMEM;
            if ( (dirty_vram = xzalloc(struct hap_dirty_vram)) == NULL )
            ...
            d->arch.hvm.dirty_vram.hap = dirty_vram;
        }
    ```
    ```c
        paging_lock(d); /* Keep various asserts happy */
        ...
        XFREE(d->arch.hvm.dirty_vram.hap);
    out:
        paging_unlock(d);
    ```
  - `track_dirty_vram` checks `d->is_dying` without `paging_lock(d)`, then `hap_track_dirty_vram` allocates `vzalloc(size)` before acquiring `paging_lock(d)` and **does not re-check `d->is_dying` after acquiring `paging_lock(d)`**. If `domain_kill` sets `d->is_dying` and runs `hap_teardown` (freeing `d->arch.hvm.dirty_vram.hap` at `hap.c:638`) in the window between `dm.c:54` and `hap.c:72`, `hap_track_dirty_vram` allocates a fresh `struct hap_dirty_vram` into `d->arch.hvm.dirty_vram.hap` after `hap_teardown` has already finished, and calls `p2m_change_type_range` after `p2m_teardown` / `hap_set_allocation(d, 0)`.
  - Consequences:
    - `shown`: `d->arch.hvm.dirty_vram.hap` re-allocated after `hap_teardown` line 638 is never freed by `domain_destroy`, leaking `sizeof(struct hap_dirty_vram)` (`16` bytes) of Xen heap memory per race win.
    - `inferred`: Subsequent `p2m_change_type_range` (`hap.c:110`) runs on a torn-down host P2M (`p2m->ept.mfn` or paging pool zeroed), returning errors or crashing the already-dying target domain `d`.
- **Preconditions under Qubes defaults:**
  - Compromised PV64 stub domain issuing `XEN_DMOP_track_dirty_vram` concurrently with dom0 `domain_kill(d)` teardown of the paired HVM domain (stubdom can initiate target shutdown via `XEN_DMOP_remote_shutdown`, after which dom0 destroys the domain).
- **Decisive lab observation:**
  - Under a debug/instrumented Xen build (or KASAN/xenheap leak counter), race `XEN_DMOP_track_dirty_vram(nr=262144)` from the stub domain against `xl destroy` of the target HVM domain and check whether `d->arch.hvm.dirty_vram.hap` is non-NULL at `complete_domain_destroy`.
- **Duplicate search:**
  - `QubesOS/xen` `dev-qubes` (`119f9b8f47`): `track_dirty_vram` (`dm.c:54`) and `hap_track_dirty_vram` (`hap.c:72-85`) still lack an in-lock `d->is_dying` check.
  - `xsa-history.tsv`: not covered by `XSA-506`.
  - `/srv/qubes-lab/tracker`: no match for `track_dirty_vram` or `dirty_vram.hap`.
- **Comparison with `r43`:**
  - `r43` (`xen/arch/x86/hvm/dm.c:54` and `xen/arch/x86/mm/hap/hap.c:72-85`) has identical code.
- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/dm.c:track_dirty_vram`: checked `hap_track_dirty_vram` (`hap.c:54`, same race partner) and `hvm_map_ioreq_gfn` (`xen/arch/x86/hvm/ioreq.c:157`, where `d->is_dying` IS checked while holding `d->ioreq_server.lock`, which serializes against `ioreq_server_destroy_all` in `domain_relinquish_resources`).
  - `xenidx.py query --tree r44 "unlocked d->is_dying check before acquiring lock and allocating domain state"`: checked `domain_kill` (`xen/common/domain.c:1307`, sets `d->is_dying = DOMDYING_dying` under `domain_lock(d)` before `domain_relinquish_resources` calls `paging_teardown` -> `hap_teardown`) and `rcu_lock_live_remote_domain_by_id` (`domain.c:1292`).
- **Optional features / parameters and Qubes defaults:**
  - Same as `X44-0138-01` (`CONFIG_IOREQ_SERVER=y`, `# CONFIG_XSM is not set`, HVM with Linux PV64 stub domain, HAP enabled; guest cannot change).
- **Ratings:**
  - `defect: medium` — classic TOCTOU check of `d->is_dying` outside `paging_lock(d)` across a sleeping/slow `vzalloc` allocation, allowing post-teardown allocation of `dirty_vram.hap`.
  - `trigger under Qubes defaults: low` — narrow teardown window occurring at most once per HVM domain destruction (`16` bytes leaked per destroyed HVM instance).

---

## LEAD X44-0138-03 | xen/arch/x86/hvm/dm.c:253 | set_mem_type checks p2m_get_ioreq_server unlocked before p2m_change_type_one, racing unmap to leave orphaned p2m_ioreq_server entries

- **Path from attacker to line:**
  - Emulator domain hypercall `__HYPERVISOR_dm_op` -> `do_dm_op` (`xen/common/dm.c:41`) -> `dm_op` (`xen/arch/x86/hvm/dm.c:519`, `case XEN_DMOP_set_mem_type`) -> `set_mem_type` (`xen/arch/x86/hvm/dm.c:245-276`).
- **Attacker-controlled inputs and defect:**
  - The emulator controls `data->mem_type = HVMMEM_ioreq_server`, `data->first_pfn`, `data->nr`, and concurrent execution of `XEN_DMOP_map_mem_type_to_ioreq_server` (`flags = 0`).
  - Quoted code (`xen/arch/x86/hvm/dm.c:245-276`):
    ```c
        if ( nt == p2m_ioreq_server )
        {
            unsigned int flags;

            if ( !hap_enabled(d) )
                return -EOPNOTSUPP;

            /* Do not change to p2m_ioreq_server if no ioreq server mapped. */
            if ( !p2m_get_ioreq_server(d, &flags) )
                return -EINVAL;
        }

        while ( iter < data->nr )
        {
            ...
            else
                rc = p2m_change_type_one(d, pfn, ot, nt);
    ```
  - `p2m_get_ioreq_server` (`xen/arch/x86/mm/p2m.c:224-237`) acquires and immediately drops `p2m->ioreq.lock`. If a second vCPU concurrently unmaps the ioreq server via `XEN_DMOP_map_mem_type_to_ioreq_server(..., flags = 0)` while `p2m->ioreq.entry_count` is still `0`, `p2m_set_ioreq_server` (`p2m.c:194`) sets `p2m->ioreq.server = NULL`, and both `arch_ioreq_server_map_mem_type_completed` (`xen/arch/x86/hvm/ioreq.c:256`) and `dm_op` (`dm.c:423`) observe `entry_count == 0` and skip `p2m_change_entry_type_global` and `p2m_finish_type_change`. Thread 1 then proceeds to `p2m_change_type_one(d, pfn, ot, p2m_ioreq_server)` (`dm.c:275`), writing `p2m_ioreq_server` entries with `recalc = 0` and incrementing `p2m->ioreq.entry_count` while `p2m->ioreq.server == NULL`.
  - Consequences:
    - `shown`: Target HVM writes to those GFNs trap into `hvmemul_do_io` (`xen/arch/x86/hvm/emulate.c:355-366`), see `p2m_get_ioreq_server() == NULL`, and return `X86EMUL_RETRY` without setting `recalc` or updating the EPT entry, causing an infinite EPT-violation retry loop on the guest vCPU.
    - `shown`: `hap_enable_log_dirty` (`xen/arch/x86/mm/hap/hap.c:183`) and future `p2m_set_ioreq_server` (`xen/arch/x86/mm/p2m.c:209`) fail with `-EBUSY` while `p2m->ioreq.entry_count > 0`. (See also `LEAD X44-0138-09`, which produces the exact same state deterministically on 1-vCPU stub domains via `arch_ioreq_server_destroy`.)
- **Preconditions under Qubes defaults:**
  - Requires an emulator domain with `>= 2` vCPUs holding `XSM_DM_PRIV` over an HVM domain. Under Qubes defaults, `libxl` creates stub domains with `max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2085`), so a default stub domain cannot execute the two hypercalls concurrently (whereas `LEAD X44-0138-09` needs only 1 vCPU).
- **Decisive lab observation:**
  - From a 2-vCPU stub domain (or test emulator), race `XEN_DMOP_set_mem_type(HVMMEM_ioreq_server)` against `XEN_DMOP_map_mem_type_to_ioreq_server(flags=0)` and observe `p2m->ioreq.server == NULL` with `p2m->ioreq.entry_count > 0` (`hap_enable_log_dirty` returning `-EBUSY` and guest write hanging in `X86EMUL_RETRY`).
- **Duplicate search:**
  - `QubesOS/xen` `dev-qubes` (`119f9b8f47`): `set_mem_type` (`dm.c:245-276`, touched cosmetically by `fd110cd4e1`) still checks `p2m_get_ioreq_server` outside `p2m_lock` / `p2m->ioreq.lock`.
  - `xsa-history.tsv`: not covered by `XSA-506`.
  - `/srv/qubes-lab/tracker`: grep for `set_mem_type` found no prior report.
- **Comparison with `r43`:**
  - `r43` (`xen/arch/x86/hvm/dm.c:244-275`) has the same unlocked `p2m_get_ioreq_server` check before `p2m_change_type_one` (differing only in local variable naming `memtype[mem_type]` vs `nt` from commit `fd110cd4e1`).
- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/dm.c:set_mem_type`: checked `hvmop_get_mem_type` (`hvm.c:5026`, read-only query), `allow_p2m_type_change` (`dm.c:206`), and `p2m_memory_type_changed` (`p2m.c:135`, locked under `p2m_lock`).
  - `xenidx.py query --tree r44 "check ioreq server or domain state without lock before modifying p2m entry type"`: checked `p2m_set_ioreq_server` (`p2m.c:174`, acquires `p2m->ioreq.lock` but not `p2m_lock`), `p2m_change_type_one` (`p2m.c:819`, acquires `gfn_lock` / `p2m_lock` but does not re-check `p2m->ioreq.server != NULL`), `p2m_change_entry_type_global` (`p2m.c:93`), and `p2m_finish_type_change` (`p2m.c:1011`).
- **Optional features / parameters and Qubes defaults:**
  - Stub domain vCPU count: `dm_config->b_info.max_vcpus = 1` in `tools/libs/light/libxl_dm.c:2085` (hardcoded by libxl; neither guest nor stub domain can increase `max_vcpus`).
  - HAP (`hap_enabled(d)`): enabled by default for HVM qubes (guest cannot change).
- **Ratings:**
  - `defect: medium` — `p2m->ioreq.server` invariant is checked outside the lock that serializes `p2m_ioreq_server` entry creation, violating `p2m->ioreq.entry_count` cleanup assumptions.
  - `trigger under Qubes defaults: low` — Qubes stub domains are hardcoded to `1` vCPU (`libxl_dm.c:2085`), preventing concurrent hypercalls from the stub domain (the same broken end state is directly reachable on 1-vCPU stub domains via `LEAD X44-0138-09`).

---

## LEAD X44-0138-04 | xen/arch/x86/hvm/dm.c:307 | inject_event indexes d->vcpu[data->vcpuid] without domain_vcpu() or array_index_nospec()

- **Path from attacker to line:**
  - PV64 stub domain hypercall `__HYPERVISOR_dm_op` -> `do_dm_op` (`xen/common/dm.c:41`) -> `dm_op` (`xen/arch/x86/hvm/dm.c:532`, `case XEN_DMOP_inject_event`) -> `inject_event` (`xen/arch/x86/hvm/dm.c:302-308`).
- **Attacker-controlled inputs and defect:**
  - The stub domain controls `uint32_t data->vcpuid`.
  - Quoted code (`xen/arch/x86/hvm/dm.c:302-313`):
    ```c
    static int inject_event(struct domain *d,
                            const struct xen_dm_op_inject_event *data)
    {
        struct vcpu *v;

        if ( data->vcpuid >= d->max_vcpus || !(v = d->vcpu[data->vcpuid]) )
            return -EINVAL;

        if ( cmpxchg(&v->arch.hvm.inject_event.vector,
                     HVM_EVENT_VECTOR_UNSET, HVM_EVENT_VECTOR_UPDATING) !=
             HVM_EVENT_VECTOR_UNSET )
            return -EBUSY;
    ```
  - Compare `domain_vcpu` (`xen/include/xen/sched.h:1091-1097`), which Xen provides specifically to harden guest-controlled `vcpu_id` lookups when `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` (enabled in Qubes `xen/.config`):
    ```c
    static inline struct vcpu *domain_vcpu(const struct domain *d,
                                           unsigned int vcpu_id)
    {
        unsigned int idx = array_index_nospec(vcpu_id, d->max_vcpus);

        return vcpu_id >= d->max_vcpus ? NULL : d->vcpu[idx];
    }
    ```
  - `inject_event` bypasses `domain_vcpu()` and indexes `d->vcpu[data->vcpuid]` without `array_index_nospec`, unlike `dm.c:243`, `dm.c:382`, and `dm.c:671` in the same file.
  - Consequences:
    - `shown`: Out-of-bounds `data->vcpuid >= d->max_vcpus` can speculatively load an attacker-offset pointer `v = d->vcpu[data->vcpuid]` past the heap-allocated `d->vcpu` array and speculatively access `v->arch.hvm.inject_event.vector`.
    - `inferred`: Potential speculative disclosure gadget from Xen heap memory via cache side-channel to the calling PV64 stub domain when mispredicted past `data->vcpuid >= d->max_vcpus`.
- **Preconditions under Qubes defaults:**
  - Compromised PV64 stub domain (`sys-net-dm`, `sys-usb-dm`) calling `XEN_DMOP_inject_event` on its paired HVM domain (`CONFIG_SPECULATIVE_HARDEN_ARRAY=y` is enabled in `xen/.config`). Whether the compiler emits an exploitable dependent cache load before `cmpxchg` serializes speculation was not checked in `xen-syms` disassembly.
- **Decisive lab observation:**
  - Disassemble `dm_op` / inlined `inject_event` in the built `xen-syms` binary (`CONFIG_SPECULATIVE_HARDEN_ARRAY=y`) to confirm the absence of an `sbb`/`and` index mask between the `cmp` against `d->max_vcpus` and the `mov (%r..,%r..,8),%r..` load from `d->vcpu`.
- **Duplicate search:**
  - `QubesOS/xen` `dev-qubes` (`119f9b8f47`): `inject_event` (`xen/arch/x86/hvm/dm.c:307`) still writes `if ( data->vcpuid >= d->max_vcpus || !(v = d->vcpu[data->vcpuid]) )` (interestingly, `EXP-U19/finding-05/report.md` mistakenly paraphrased line 307 as `domain_vcpu(d, data->vcpuid)`, so it missed this defect!).
  - `xsa-history.tsv`: not covered by `XSA-506`.
  - `/srv/qubes-lab/tracker`: no report of missing `array_index_nospec` / `domain_vcpu` in `inject_event`.
- **Comparison with `r43`:**
  - `r43` (`xen/arch/x86/hvm/dm.c:306`) has identical code.
- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/dm.c:inject_event`: checked `hvm_inject_event`, `pv_inject_event`, `vmx_inject_event`, `svm_inject_event` (all operate on `current`).
  - `xenidx.py query --tree r44 "index d->vcpu array with guest vcpuid without array_index_nospec or domain_vcpu"`: checked `domain_vcpu` (`xen/include/xen/sched.h:1091`, uses `array_index_nospec`), `choose_hwdom_vcpu` (`vpmu.c:151`, internal `idx % hwdom->max_vcpus`), `hvm_girq_dest_2_vcpu_id` (`vmsi.c:128`, `for_each_vcpu` loop), and `unit2vcpu_cpu` (`sched/core.c:142`).
- **Optional features / parameters and Qubes defaults:**
  - `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` (`xen/.config`, enabled by default in Qubes Xen builds; guest cannot change).
- **Ratings:**
  - `defect: medium` — clear omission of `domain_vcpu()` / `array_index_nospec()` on a 32-bit guest-supplied array index in a file that otherwise applies `nospec` helpers consistently.
  - `trigger under Qubes defaults: high` — directly reachable by any HVM stub domain (`sys-net-dm`, `sys-usb-dm`) via `XEN_DMOP_inject_event` (though `lock cmpxchg` right after the pointer load limits the speculative window after the first dereference).

---

## LEAD X44-0138-05 | xen/arch/x86/hvm/dm.c:315 | inject_event stores unvalidated event type, vector, error_code and insn_len, triggering debug ASSERT panics, VT-x VMCS console dumps, and wrong SVM event types

- **Path from attacker to line:**
  - PV64 stub domain hypercall `__HYPERVISOR_dm_op` -> `do_dm_op` (`xen/common/dm.c:41`) -> `dm_op` (`xen/arch/x86/hvm/dm.c:532`) -> `inject_event` (`xen/arch/x86/hvm/dm.c:315-320`) -> target HVM vCPU resume `hvm_do_resume` (`xen/arch/x86/hvm/hvm.c:540-548`) -> `hvm_inject_event` (`hvm.c:1767-1805`) -> `vmx_inject_event` (`xen/arch/x86/hvm/vmx/vmx.c:2071-2148`) or `svm_inject_event` (`xen/arch/x86/hvm/svm/svm.c:1233-1360`).
- **Attacker-controlled inputs and defect:**
  - The stub domain controls `uint8_t data->type`, `uint8_t data->vector`, `uint8_t data->insn_len`, `uint32_t data->error_code`, and `uint64_t data->cr2`.
  - Quoted code (`xen/arch/x86/hvm/dm.c:315-320`):
    ```c
        v->arch.hvm.inject_event.type = data->type;
        v->arch.hvm.inject_event.insn_len = data->insn_len;
        v->arch.hvm.inject_event.error_code = data->error_code;
        v->arch.hvm.inject_event.cr2 = data->cr2;
        smp_wmb();
        v->arch.hvm.inject_event.vector = data->vector;
    ```
  - `inject_event` performs zero validation on `type`, `vector`, `error_code`, or `insn_len` before publishing them to `hvm_inject_event`:
    1. In `hvm_inject_event` (`hvm.c:1775-1778`): `if ( has_ec ) ASSERT(event->error_code != X86_EVENT_NO_EC); else ASSERT(event->error_code == X86_EVENT_NO_EC);`.
    2. In `__vmx_inject_exception` (`vmx.c:2012`) and `svm_inject_event` (`svm.c:1352`): `ASSERT(error_code == (uint16_t)error_code)`.
    3. In `vmx_inject_event` (`vmx.c:2077, 2107-2108`) and `svm_inject_event` (`svm.c:1253, 1271-1272`): `case X86_EXC_PF: ASSERT(_event.type == X86_ET_HW_EXC);` (entered whenever `vector == 14` and `type != X86_ET_SW_INT`, e.g., `type = X86_ET_EXT_INTR`).
    4. In release builds on Intel VT-x: invalid VM-entry control fields (`VM_ENTRY_INTR_INFO`, `VM_ENTRY_INSTRUCTION_LEN > 15`, `VM_ENTRY_EXCEPTION_ERROR_CODE`) cause `VMRESUME` to fail with `VMX_INSN_INVALID_CONTROL_STATE`, calling `vmx_vmentry_failure()` (`xen/arch/x86/hvm/vmx/vmcs.c:1836-1850`), which calls `vmcs_dump_vcpu(curr)` (dumping the entire VMCS via non-ratelimited `printk`) and `domain_crash(curr->domain)`.
    5. In release builds on AMD SVM: `svm_inject_event` (`svm.c:1301-1340`) only has `switch` cases for `X86_ET_SW_INT`, `X86_ET_PRIV_SW_EXC`, and `X86_ET_SW_EXC`, mapping `default:` (including documented `XEN_DMOP_EVENT_ext_int = 0` and `XEN_DMOP_EVENT_nmi = 2` from `dm_op.h:306-307`) to `eventinj.type = X86_ET_HW_EXC` (`3`), which causes `VMEXIT_INVALID` when `vector >= 32` or `vector == 2`.
  - Consequences:
    - `shown`: Hypervisor `ASSERT()` panic (full host crash) in `CONFIG_DEBUG=y` builds via any of the 4 assertions above.
    - `shown`: In release builds (`# CONFIG_DEBUG is not set`), full `vmcs_dump_vcpu(curr)` console dump plus `domain_crash(d)` on Intel VT-x, and coercion of `XEN_DMOP_EVENT_ext_int` / `XEN_DMOP_EVENT_nmi` into `X86_ET_HW_EXC` (`VMEXIT_INVALID` -> `domain_crash(d)`) on AMD SVM.
- **Preconditions under Qubes defaults:**
  - Compromised PV64 stub domain (`sys-net-dm`, `sys-usb-dm`). Shipped Qubes Xen packages compile with `# CONFIG_DEBUG is not set`, so the host `ASSERT` panic occurs only on debug builds; release builds hit the `vmcs_dump_vcpu` console dump and target `domain_crash(d)`.
- **Decisive lab observation:**
  - From a stub domain, call `XEN_DMOP_inject_event` with `type = XEN_DMOP_EVENT_hw_exc (3)`, `vector = 13 (#GP)`, `error_code = ~0U`: observe `ASSERT(event->error_code != X86_EVENT_NO_EC)` panic on `CONFIG_DEBUG=y`, and `VMRESUME error: 0x7` + `vmcs_dump_vcpu` + target `domain_crash` on release Intel VT-x.
- **Duplicate search:**
  - `QubesOS/xen` `dev-qubes` (`119f9b8f47`): still unfixed (`e1060c760d` only renamed `cr2` to `data` in `struct x86_event`).
  - `xsa-history.tsv`: not covered by `XSA-506`.
  - `/srv/qubes-lab/tracker` and earlier reviews: **previously found in `EXP-U19` (`EXP-U19-05`, `EXP-U19/finding-05/report.md`)** for the debug `ASSERT` panics (note: `EXP-U19-05` did not note the AMD SVM `XEN_DMOP_EVENT_ext_int`/`nmi` -> `X86_ET_HW_EXC` bug in `svm.c:1335-1336` or the `vmcs_dump_vcpu` console dump in `vmcs.c:1845-1847`). No public GitHub issue or Xen advisory exists.
- **Comparison with `r43`:**
  - `r43` (`xen/arch/x86/hvm/dm.c:314-319`) has identical code.
- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/dm.c:inject_event` and `xenidx.py query --tree r44 "copy guest event type vector error_code for injection without validation"`: checked `hvm_inject_event` (`hvm.c:1767`), `vmx_inject_event` (`vmx.c:2071`), `svm_inject_event` (`svm.c:1233`), and `pv_inject_event` (`xen/arch/x86/pv/traps.c:25`, internal hypervisor callers only). Also checked `XEN_DMOP_inject_msi` -> `hvm_inject_msi` (`xen/arch/x86/hvm/irq.c:374`, properly masks MSI bitfields).
- **Optional features / parameters and Qubes defaults:**
  - `CONFIG_DEBUG`: disabled (`# CONFIG_DEBUG is not set`) in Qubes `xen/.config` and `xen.spec.in` release hypervisor build (guest cannot change).
- **Ratings:**
  - `defect: high` — untrusted hypercall inputs are passed unvalidated into internal event-injection routines that explicitly document their preconditions with `ASSERT()`s and write directly to hardware VMCS/VMCB control fields.
  - `trigger under Qubes defaults: high` (for release-build `vmcs_dump_vcpu` / SVM wrong-type injection / target crash) / `low` (for host `ASSERT` panic, which requires `CONFIG_DEBUG=y`, off in Qubes defaults).

---

## LEAD X44-0138-06 | xen/arch/x86/hvm/dm.c:409 | XEN_DMOP_map_mem_type_to_ioreq_server trusts caller-supplied non-zero data->opaque to bypass ioreq_server_map_mem_type validation

- **Path from attacker to line:**
  - PV64 stub domain hypercall `__HYPERVISOR_dm_op` -> `do_dm_op` (`xen/common/dm.c:41`) -> `dm_op` (`xen/arch/x86/hvm/dm.c:397-445`, `case XEN_DMOP_map_mem_type_to_ioreq_server`).
- **Attacker-controlled inputs and defect:**
  - The stub domain controls `data->id`, `data->type`, `data->flags`, and `uint64_t data->opaque` in `op_args->buf[0]`.
  - The public ABI (`xen/include/public/hvm/dm_op.h:359-360`) states:
    `uint64_t opaque; /* IN/OUT - only used for hypercall continuation, has to be set to zero by the caller */`
  - Quoted code (`xen/arch/x86/hvm/dm.c:399-428`):
    ```c
            struct xen_dm_op_map_mem_type_to_ioreq_server *data =
                &op.u.map_mem_type_to_ioreq_server;
            unsigned long first_gfn = data->opaque;
    ...
            if ( first_gfn == 0 )
                rc = ioreq_server_map_mem_type(d, data->id,
                                               data->type, data->flags);
            else
                rc = 0;

            if ( rc == 0 && data->flags == 0 )
            {
                struct p2m_domain *p2m = p2m_get_hostp2m(d);

                while ( read_atomic(&p2m->ioreq.entry_count) &&
                        first_gfn <= p2m->max_mapped_pfn )
                {
                    rc = p2m_finish_type_change(d, _gfn(first_gfn), 256);
    ```
  - `dm_op` never checks whether the call is actually a hypercall continuation when `data->opaque != 0`. Any initial call with `data->opaque != 0` sets `rc = 0` and completely skips `ioreq_server_map_mem_type` (`xen/common/ioreq.c:954-987`), bypassing:
    - `type == HVMMEM_ioreq_server` (`ioreq.c:960`),
    - `!(flags & ~XEN_DMOP_IOREQ_MEM_ACCESS_WRITE)` (`ioreq.c:963`),
    - `s != NULL` (`ioreq.c:971`),
    - `s->emulator == current->domain` (`ioreq.c:975`), and
    - `p2m->ioreq.server == s` (`p2m.c:191`).
  - Consequences:
    - `shown`: With `data->opaque != 0` and `data->flags != 0` (including invalid `type` or invalid `id` or another emulator's `id`), the hypercall falsely returns `0` (`rc = 0`) without binding any server.
    - `shown`: With `data->opaque != 0` and `data->flags == 0`, the caller bypasses `s->emulator == current->domain` and `p2m->ioreq.server == s` and invokes `p2m_finish_type_change(d, _gfn(first_gfn), 256)` across `[first_gfn, p2m->max_mapped_pfn]` whenever `p2m->ioreq.entry_count > 0` (note: `p2m_recalc_type_range` at `xen/arch/x86/include/asm/p2m.h:855` preserves `p2m_ioreq_server` while `p2m->ioreq.server != NULL`, so it forces EPT/P2M recalc walks under `p2m_lock` rather than stripping active `p2m_ioreq_server` entries from another server).
- **Preconditions under Qubes defaults:**
  - Compromised PV64 stub domain (`sys-net-dm`, `sys-usb-dm`) calling `XEN_DMOP_map_mem_type_to_ioreq_server` on its paired HAP-enabled HVM domain (`XSM_DM_PRIV`).
- **Decisive lab observation:**
  - Call `XEN_DMOP_map_mem_type_to_ioreq_server` from a stub domain on a fresh HVM target with `id = 0xffff`, `type = 0xffff`, `flags = XEN_DMOP_IOREQ_MEM_ACCESS_WRITE`, `opaque = 1`: observe `rc == 0` instead of `-EINVAL` / `-ENOENT`.
- **Duplicate search:**
  - `QubesOS/xen` `dev-qubes` (`119f9b8f47`): `xen/arch/x86/hvm/dm.c:397-445` is unchanged.
  - `xsa-history.tsv`: not covered by `XSA-506`.
  - `/srv/qubes-lab/tracker`: grep for `map_mem_type_to_ioreq_server` found no prior report.
- **Comparison with `r43`:**
  - `r43` (`xen/arch/x86/hvm/dm.c:396-444`) has identical code.
- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/dm.c:dm_op`: checked `modified_memory` (`dm.c:111-204`, validates `*pfns_done >= extent.nr` at `dm.c:151` even on initial non-zero `header->opaque`, though initial non-zero `opaque < extent.nr` skips the first `opaque` PFNs of the last extent for the caller's own request), `do_dm_op` (`xen/common/dm.c:22`), `do_domctl` (`domctl.c:315`), and `do_memory_op` (`memory.c:1550`).
  - `xenidx.py query --tree r44 "hypercall continuation opaque field supplied by guest skips initial validation"`: checked `hypercall_create_continuation` / `hypercall_xlat_continuation` (`xen/arch/x86/hypercall.c:26, 115`).
- **Optional features / parameters and Qubes defaults:**
  - `CONFIG_IOREQ_SERVER=y`, `# CONFIG_XSM is not set`, HAP enabled for HVM qubes (all on by default in Qubes; guest cannot change).
- **Ratings:**
  - `defect: medium` — directly violates the ABI contract (`"has to be set to zero by the caller"`) by trusting guest-writable `data->opaque` without tracking continuation state in hypervisor-owned state or re-validating `id`/`type`/`flags`.
  - `trigger under Qubes defaults: high` — trivially reachable by any HVM stub domain, though `xsm_dm_op(XSM_DM_PRIV, d)` already restricts `d` to the stub domain's own target HVM and `p2m_recalc_type_range` preserves `p2m_ioreq_server` when `p2m->ioreq.server != NULL`.

---

## LEAD X44-0138-07 | xen/arch/x86/hvm/dm.c:564 | XEN_DMOP_relocate_memory truncates 32-bit size to 16-bit xatp.size and double-advances src_gfn/dst_gfn across 64K-page continuations

- **Path from attacker to line:**
  - PV64 stub domain hypercall `__HYPERVISOR_dm_op` -> `do_dm_op` (`xen/common/dm.c:41`) -> `dm_op` (`xen/arch/x86/hvm/dm.c:559-592`, `case XEN_DMOP_relocate_memory`) -> `xenmem_add_to_physmap` (`xen/common/memory.c:959-1098`).
- **Attacker-controlled inputs and defect:**
  - The stub domain controls `uint32_t data->size`, `uint64_t data->src_gfn`, and `uint64_t data->dst_gfn`.
  - Quoted code (`xen/arch/x86/hvm/dm.c:559-592`):
    ```c
        case XEN_DMOP_relocate_memory:
        {
            struct xen_dm_op_relocate_memory *data = &op.u.relocate_memory;
            struct xen_add_to_physmap xatp = {
                .domid = op_args->domid,
                .size = data->size,
                .space = XENMAPSPACE_gmfn_range,
                .idx = data->src_gfn,
                .gpfn = data->dst_gfn,
            };
    ...
            rc = xenmem_add_to_physmap(d, &xatp, 0);
            if ( rc == 0 && data->size != xatp.size )
            {
                rc = xatp.size;
                xatp.idx += rc;
                xatp.gpfn += rc;
            }
            if ( rc > 0 )
            {
                data->size -= rc;
                data->src_gfn = xatp.idx;
                data->dst_gfn = xatp.gpfn;
                const_op = false;
                rc = -ERESTART;
            }
            break;
        }
    ```
  - Two distinct arithmetic errors occur whenever `data->size >= 0x10000` (`256 MiB` in 4 KiB pages) because `data->size` is `uint32_t` (`dm_op.h:386`) whereas `struct xen_add_to_physmap.size` is `uint16_t` (`xen/include/public/memory.h:233`):
    1. **Silent 16-bit truncation to zero:** When `(uint16_t)data->size == 0` (any non-zero multiple of `65536`, such as `data->size = 0x10000` = `256 MiB` VRAM BAR!), `.size = data->size` truncates `xatp.size` to `0`. `xenmem_add_to_physmap` sees `while ( xatp->size > done )` (`0 > 0`, false) and returns `rc = 0` after moving **0 pages**. Line 577 evaluates `rc == 0 && data->size != 0` (true), sets `rc = xatp.size` (**`0`**!), skips `if ( rc > 0 )`, and returns **`0` (success) to the stub domain having relocated 0 GFNs**!
    2. **Double-advancement (and wrong direction on backward overlap) when `rc == 0 && data->size != xatp.size`:** Suppose `data->size = 0x10005` (`xatp.size = 5`) and all 5 pages finish without preemption (`rc == 0`). Inside `xenmem_add_to_physmap` (`xen/common/memory.c:1036-1037`), the loop **already updated `xatp.idx` and `xatp.gpfn` on every iteration** (`xatp.idx == src_gfn + 5`, `xatp.gpfn == dst_gfn + 5` for forward moves, or `src_gfn - 1` / `dst_gfn - 1` for backward overlapping moves `dst_gfn > src_gfn && dst_gfn < src_gfn + 5`). Lines 580-581 then execute `xatp.idx += rc; xatp.gpfn += rc;`, adding `5` **a second time** (`src_gfn + 10`, skipping 5 GFNs completely on forward moves, and jumping to `src_gfn + 4` instead of the remaining range on backward moves!), and then the next continuation has `data->size = 0x10000`, which immediately hits defect (1) and silently drops the remaining `65536` pages!
  - Consequences:
    - `shown`: For `data->size = 65536 * k` (e.g. a `256 MiB` PCI/VRAM BAR relocation by QEMU in stubdom), `XEN_DMOP_relocate_memory` silently does nothing and returns `0`, leaving the guest's GFN physmap unrelocated while QEMU believes VRAM was moved.
    - `shown`: For `data->size > 65535` with `(data->size & 0xffff) != 0`, completing the low-16-bit sub-batch without preemption double-advances `src_gfn`/`dst_gfn` and then silently drops the remaining `65536 * k` pages on the `-ERESTART` continuation.
- **Preconditions under Qubes defaults:**
  - Any PV64 stub domain (`sys-net-dm`, `sys-usb-dm`, or an HVM qube with a large VRAM/PCI BAR or compromised QEMU) invoking `XEN_DMOP_relocate_memory` with `size >= 0x10000` on its paired HVM domain (`XSM_DM_PRIV`). Note that for a target HVM domain **with** an IOMMU (`is_iommu_enabled(d)`, e.g. `sys-net` or `sys-usb`), `xenmem_add_to_physmap` preempts after `ARRAY_SIZE(pages) == 16` GFNs (`memory.c:1044`) whenever `xatp.size > 16` (still hitting defect (1) immediately whenever `data->size` reaches a multiple of `65536`, including after `data->size` decrements down to `0x10000`, and hitting defect (2) whenever `(data->size & 0xffff) <= 16`!). For an HVM domain **without** an IOMMU (standard HVM AppVM/StandaloneVM without PCI passthrough), both defects trigger for any `(data->size & 0xffff)` that completes without timer preemption.
- **Decisive lab observation:**
  - From a stub domain targeting an HVM guest, populate GFN `0x100` with a marker value and invoke `XEN_DMOP_relocate_memory` with `size = 0x10000`, `src_gfn = 0x100`, `dst_gfn = 0x20100`: observe `rc == 0` while GFN `0x100` is unmoved and GFN `0x20100` remains unmapped; repeat with `size = 0x10001` (or `17` -> `0x10001`) and observe GFN `0x101` skipped due to double-increment and the remaining `0x10000` GFNs dropped.
- **Duplicate search:**
  - `QubesOS/xen` `dev-qubes` (`119f9b8f47`): confirmed present at HEAD! `git log -L 559,593:xen/arch/x86/hvm/dm.c` shows commit `7acc7dd36b9e` ("memory: overlapping XENMAPSPACE_gmfn_range requests", 13 May 2026) introduced the `xatp.idx += rc; xatp.gpfn += rc;` double-increment regression while leaving the original `6606cf3e2af0` 16-bit `xatp.size` truncation intact.
  - `xsa-history.tsv`: not covered by `XSA-506` (nor by `XSA-537`, which fixed IOMMU TLB flush args inside `xenmem_add_to_physmap`).
  - `/srv/qubes-lab/tracker`: grep for `relocate_memory` only mentions `XSA-537` reachability (`EXP-U60` / advisory 80) and `EXP-U19/SUMMARY.md` listed "`relocate_memory` backward-overlap fix" as clean without noticing the 16-bit truncation or double-increment in `7acc7dd36b9e`.
- **Comparison with `r43`:**
  - `r43` (`xen/arch/x86/hvm/dm.c:558-587`, prior to `7acc7dd36b9e`) has the **same 16-bit `xatp.size = data->size` truncation silent no-op at multiples of `65536`** (and fails to process overlapping `dst_gfn > src_gfn` backwards), while `r44` adds the `xatp.idx += rc; xatp.gpfn += rc;` double-increment regression from `7acc7dd36b9e`.
- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/dm.c:dm_op` and `xenidx.py query --tree r44 "truncate 32-bit guest size to 16-bit struct xen_add_to_physmap size"`: checked the other caller of `xenmem_add_to_physmap` at `xen/common/memory.c:1718` (`do_memory_op` `XENMEM_add_to_physmap`, where the guest ABI struct itself is `struct xen_add_to_physmap` with `uint16_t size`, so no 32->16 truncation or `dm.c` wrapper continuation exists there) and `xenmem_add_to_physmap_batch` (`memory.c:1100`, uses `uint16_t size` directly).
- **Optional features / parameters and Qubes defaults:**
  - `CONFIG_IOREQ_SERVER=y`, `# CONFIG_XSM is not set`, HVM with Linux PV64 stub domain (`templates/libvirt/xen.xml:187-247`; default video model is `vga` with `16 MiB` VRAM, while users/templates can configure larger BARs/VRAM or a compromised stubdom can pass arbitrary `data->size >= 0x10000`).
- **Ratings:**
  - `defect: high` — broken 32-bit-to-16-bit batching logic silently drops `65536`-page relocations with `rc = 0` and double-increments GFN pointers on `7acc7dd36b9e` (`r44`).
  - `trigger under Qubes defaults: high` — any HVM stub domain can invoke `XEN_DMOP_relocate_memory` with `size >= 0x10000` against its target HVM domain (note: impact is confined to corrupting the target HVM domain's own GFN-to-MFN physmap layout rather than escaping into Xen or another domain, because `xenmem_add_to_physmap_one` still validates every source and destination GFN against `d`).

---

## LEAD X44-0138-08 | xen/arch/x86/hvm/ioreq.c:198 | hvm_add_ioreq_gfn re-inserts unallocated legacy ioreq page into target P2M after enable-before-map and XENMEM_decrease_reservation (host domheap page UAF)

- **Path from attacker to line:**
  - PV64 stub domain hypercalls via `__HYPERVISOR_dm_op` (`do_dm_op` -> `dm_op` -> `ioreq_server_dm_op` in `xen/common/ioreq.c:1339`) and `__HYPERVISOR_memory_op`:
    1. `XEN_DMOP_create_ioreq_server` -> `ioreq_server_create` (`xen/common/ioreq.c:643`).
    2. `XEN_DMOP_set_ioreq_server_state(enabled=1)` -> `ioreq_server_enable` (`xen/common/ioreq.c:548`) -> `arch_ioreq_server_enable` (`xen/arch/x86/hvm/ioreq.c:226-230`) -> `hvm_remove_ioreq_gfn` (`ioreq.c:174-185`, returns early at line 180 because `iorp->gfn == INVALID_GFN`).
    3. `XEN_DMOP_get_ioreq_server_info` (without `XEN_DMOP_no_gfns`) -> `ioreq_server_get_info` (`xen/common/ioreq.c:766`) -> `arch_ioreq_server_map_pages` (`xen/arch/x86/hvm/ioreq.c:209`) -> `hvm_map_ioreq_gfn` (`ioreq.c:138-172`, maps legacy/server `iorp->gfn` onto the already-enabled server without removing it from `d`'s P2M).
    4. `XENMEM_decrease_reservation` on `iorp->gfn` -> `guest_remove_page` (removes `iorp->gfn` from `d`'s P2M, clears `PGC_allocated` on `iorp->page`, leaving only `prepare_ring_for_helper`'s single reference).
    5. `XEN_DMOP_destroy_ioreq_server` -> `ioreq_server_destroy` (`xen/common/ioreq.c:723, 729`) -> `ioreq_server_disable` -> `arch_ioreq_server_disable` (`xen/arch/x86/hvm/ioreq.c:235`) -> `hvm_add_ioreq_gfn` (`xen/arch/x86/hvm/ioreq.c:187-203`, line `198`), followed immediately by `ioreq_server_deinit` -> `arch_ioreq_server_unmap_pages` (`ioreq.c:223`) -> `hvm_unmap_ioreq_gfn` (`ioreq.c:131`) -> `destroy_ring_for_helper` (`xen/common/memory.c:2063`, `put_page_and_type` dropping the last reference `1 -> 0` and freeing `iorp->page` to Xen's domheap).
- **Attacker-controlled inputs and defect:**
  - The stub domain controls the order of `dm_op` and `memory_op` calls on its paired HVM domain `d`.
  - Quoted code (`xen/arch/x86/hvm/ioreq.c:144-166` and `187-203`):
    ```c
        if ( iorp->page )
        {
            if ( gfn_eq(iorp->gfn, INVALID_GFN) )
                return -EPERM;

            return 0;
        }
        ...
        iorp->gfn = hvm_alloc_ioreq_gfn(s);
        ...
        rc = prepare_ring_for_helper(d, gfn_x(iorp->gfn), &iorp->page,
                                     &iorp->va);
    ```
    ```c
    static int hvm_add_ioreq_gfn(struct ioreq_server *s, bool buf)
    {
        struct domain *d = s->target;
        struct ioreq_page *iorp = buf ? &s->bufioreq : &s->ioreq;
        int rc;

        if ( gfn_eq(iorp->gfn, INVALID_GFN) )
            return 0;

        clear_page(iorp->va);

        rc = p2m_add_page(d, iorp->gfn, page_to_mfn(iorp->page), 0, p2m_ram_rw);
        if ( rc == 0 )
            paging_mark_pfn_dirty(d, _pfn(gfn_x(iorp->gfn)));

        return rc;
    }
    ```
  - `hvm_map_ioreq_gfn` allows mapping a guest GFN onto an already-enabled server (`s->enabled == true`), leaving the GFN present in `d`'s P2M so `XENMEM_decrease_reservation` can clear `PGC_allocated` on `iorp->page`. On server disable/destroy, `hvm_add_ioreq_gfn` checks neither whether `hvm_remove_ioreq_gfn` ever removed `iorp->gfn` nor whether `iorp->page->count_info & PGC_allocated` is still set before calling `p2m_add_page(..., p2m_ram_rw)` (which takes no page reference). `destroy_ring_for_helper` then drops the sole remaining reference and returns the physical page to Xen's domheap while `iorp->gfn` stays mapped read/write in `d`'s EPT/NPT (and IOMMU tables if passthrough is enabled).
  - Consequences:
    - `shown`: Freed domheap `struct page_info` remains mapped `p2m_ram_rw` in target HVM domain `d`'s EPT/NPT and shared IOMMU page tables after `free_domheap_page()`.
    - `shown` (and previously proven live in tracker `00a-HIGH-xen-ioreq-p2m-host-page-uaf.md`): Once another domain allocates that freed domheap frame, the compromised stub domain / paired HVM domain retains direct physical read/write (and DMA) access to the other domain's memory page, crossing the Qubes domain isolation boundary.
- **Preconditions under Qubes defaults:**
  - Compromised PV64 stub domain (`sys-net-dm`, `sys-usb-dm`, or any HVM qube's `-dm` stub domain) holding `XSM_DM_PRIV` over its paired HVM domain under default Qubes configuration (`# CONFIG_XSM is not set`, `CONFIG_IOREQ_SERVER=y`).
- **Decisive lab observation:**
  - After the 5-hypercall sequence (`create` -> `set_state(1)` -> `get_info` -> `decrease_reservation(ioreq_gfn)` -> `destroy`) from a stub domain in an isolated test VM, inspect `p2m->get_entry` (or foreign-map `ioreq_gfn`) on the target HVM domain and observe that `ioreq_gfn` still resolves to a `p2m_ram_rw` MFN whose `count_info` is `0` (free on domheap) or owned by a newly allocated page.
- **Duplicate search:**
  - **KNOWN OPEN DUPLICATE OF OUR OWN SUBMISSION [`QubesOS/qubes-issues#11325`](https://github.com/QubesOS/qubes-issues/issues/11325)** (tracker advisory `advisories/01-in-qubes-threat-model-qsb/00a-HIGH-xen-ioreq-p2m-host-page-uaf.md`, patch `patches/verified/xen-qemu/11325-xen-419-ioreq-p2m-uaf.patch`, `xen-devel` RFC `<email>`). Do **not** file or send a duplicate report.
  - `QubesOS/xen` `dev-qubes` (`119f9b8f47`): still **unfixed** in upstream Xen `4.23-unstable` as well as `r44` (`4.22.0-1`) and `r43` (`4.19.6-9`).
  - `xsa-history.tsv`: `XSA-276` (`f6b6ae78679b`) fixed the analogous `XENMEM_decrease_reservation` page-reference underflow for `XENMEM_acquire_resource`-allocated ioreq pages (`hvm_alloc_ioreq_mfn` / `ioreq_server_alloc_mfn`), but missed the guest-GFN `hvm_map_ioreq_gfn` / `hvm_add_ioreq_gfn` lifecycle.
- **Comparison with `r43`:**
  - `r43` (`xen/arch/x86/hvm/ioreq.c:135-200`) has identical code and is equally affected.
- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/ioreq.c:hvm_add_ioreq_gfn`: checked `hvm_map_ioreq_gfn` (`ioreq.c:138`), `hvm_remove_ioreq_gfn` (`ioreq.c:174`), `hvm_unmap_ioreq_gfn` (`ioreq.c:124`), `hvm_alloc_ioreq_gfn` (`ioreq.c:74`), and `hvm_alloc_legacy_ioreq_gfn` (`ioreq.c:58`).
  - `xenidx.py query --tree r44 "p2m_add_page re-inserts guest frame without checking PGC_allocated"`: checked all other callers of `p2m_add_page` (`xenmem_add_to_physmap_one` at `p2m.c:2092` holds a validated `get_page_from_gfn` / `extra` reference; `guest_physmap_add_page` at `physmap.c:53` is called on freshly `assign_pages`-allocated `PGC_allocated` pages; `hvm_grant_table` at `hvm/grant_table.c:29` maps active grant frames). Also noted `EXP-U19-01` (`xen/common/ioreq.c` `ioreq_server_get_frame` error path calling `ioreq_server_free_mfn` on `-EPERM` when `hvm_map_ioreq_gfn` already mapped a guest GFN, in `xen/common/ioreq.c` outside this chunk).
- **Optional features / parameters and Qubes defaults:**
  - `CONFIG_IOREQ_SERVER=y`, `# CONFIG_XSM is not set`, HVM with Linux PV64 stub domain (`sys-net-dm`, `sys-usb-dm` by default; `templates/libvirt/xen.xml:187-200`; `tools/libs/guest/xg_dom_x86.c:655-710` populates both legacy and server ioreq GFNs for every HVM domain with a device model; guest cannot change).
- **Ratings:**
  - `defect: high` — critical host physical page use-after-free leaving a freed domheap page mapped read/write in guest EPT/NPT and IOMMU tables (already live-verified in `#11325`).
  - `trigger under Qubes defaults: high` — directly triggerable in 5 hypercalls from any default Qubes HVM stub domain (`sys-net-dm`, `sys-usb-dm`).

---

## LEAD X44-0138-09 | xen/arch/x86/hvm/ioreq.c:241 | arch_ioreq_server_destroy clears p2m->ioreq.server without scheduling global P2M recalc or resetting p2m_ioreq_server entries

- **Path from attacker to line:**
  - PV64 stub domain hypercall `__HYPERVISOR_dm_op` (`XEN_DMOP_destroy_ioreq_server`) -> `do_dm_op` (`xen/common/dm.c:41`) -> `dm_op` (`xen/arch/x86/hvm/dm.c:621`) -> `ioreq_server_dm_op` (`xen/common/ioreq.c:1432`) -> `ioreq_server_destroy` (`xen/common/ioreq.c:702-742`, line `721`) -> `arch_ioreq_server_destroy` (`xen/arch/x86/hvm/ioreq.c:239-242`).
- **Attacker-controlled inputs and defect:**
  - The stub domain creates an ioreq server `s`, maps it to `HVMMEM_ioreq_server` via `XEN_DMOP_map_mem_type_to_ioreq_server(flags = XEN_DMOP_IOREQ_MEM_ACCESS_WRITE)`, transitions one or more target RAM GFNs to `HVMMEM_ioreq_server` via `XEN_DMOP_set_mem_type` (incrementing `p2m->ioreq.entry_count > 0`), and then destroys `s` directly via `XEN_DMOP_destroy_ioreq_server` without first calling `XEN_DMOP_map_mem_type_to_ioreq_server(flags = 0)`.
  - Quoted code (`xen/arch/x86/hvm/ioreq.c:238-258`):
    ```c
    /* Called when target domain is paused */
    void arch_ioreq_server_destroy(struct ioreq_server *s)
    {
        p2m_set_ioreq_server(s->target, 0, s);
    }
    ...
    void arch_ioreq_server_map_mem_type_completed(struct domain *d,
                                                  struct ioreq_server *s,
                                                  uint32_t flags)
    {
        if ( flags == 0 && read_atomic(&p2m_get_hostp2m(d)->ioreq.entry_count) )
            p2m_change_entry_type_global(d, p2m_ioreq_server, p2m_ram_rw);
    }
    ```
  - Compare `arch_ioreq_server_destroy` (`ioreq.c:239-242`) with `ioreq_server_map_mem_type` (`xen/common/ioreq.c:978-985`) + `dm_op` (`dm.c:419-442`):
    - On explicit unmap (`flags == 0`), `ioreq_server_map_mem_type` calls `p2m_set_ioreq_server(d, 0, s)`, drops `d->ioreq_server.lock`, and calls `arch_ioreq_server_map_mem_type_completed(d, s, 0)` -> `p2m_change_entry_type_global(d, p2m_ioreq_server, p2m_ram_rw)` (which sets `recalc = 1` / `emt = MTRR_NUM_TYPES` on the EPT/NPT root so lazy faults convert `p2m_ioreq_server` back to `p2m_ram_rw`), and `dm_op` then sweeps the P2M with `p2m_finish_type_change` until `p2m->ioreq.entry_count == 0`.
    - On `XEN_DMOP_destroy_ioreq_server`, `arch_ioreq_server_destroy` calls **only** `p2m_set_ioreq_server(s->target, 0, s)` (ignoring its `0` return value when `p2m->ioreq.server == s`). Neither `p2m_change_entry_type_global` nor `p2m_finish_type_change` is ever called!
  - Consequences:
    - `shown`: Every `p2m_ioreq_server` leaf entry in `s->target`'s EPT/NPT remains read-only with `sa_p2mt == p2m_ioreq_server` and **`recalc == 0`** while `p2m->ioreq.server` is `NULL` and `p2m->ioreq.entry_count > 0`.
    - `shown`: When `ioreq_server_destroy` unpauses `s->target` (`xen/common/ioreq.c:732`), any write by a target HVM vCPU to one of those GFNs triggers an EPT write violation (`hvm_hap_nested_page_fault`, `xen/arch/x86/hvm/hvm.c:1997`), enters `hvmemul_do_io` (`xen/arch/x86/hvm/emulate.c:355-366`), finds `p2mt == p2m_ioreq_server` (because `recalc == 0`) and `p2m_get_ioreq_server() == NULL`, and returns `X86EMUL_RETRY` without modifying the EPT entry — putting the target vCPU into an **infinite EPT-violation / `X86EMUL_RETRY` livelock**.
    - `shown`: `p2m->ioreq.entry_count` remains `> 0`, causing dom0 `hap_enable_log_dirty(d)` (`xen/arch/x86/mm/hap/hap.c:183`) and any subsequent `p2m_set_ioreq_server(d, flags, s2)` (`xen/arch/x86/mm/p2m.c:209`) to fail permanently with `-EBUSY` (note: locking `p2m_lock` directly inside `arch_ioreq_server_destroy` while `d->ioreq_server.lock` is held would invert lock order against `is_ioreq_server_page`, so `p2m_change_entry_type_global` must run after `rspin_unlock(&d->ioreq_server.lock)` in `ioreq_server_destroy`, mirroring `ioreq_server_map_mem_type`).
- **Preconditions under Qubes defaults:**
  - Any 1-vCPU PV64 stub domain (`sys-net-dm`, `sys-usb-dm`) targeting its paired HAP-enabled HVM domain (`XSM_DM_PRIV`). No race is required.
- **Decisive lab observation:**
  - From a stub domain, execute `create_ioreq_server` -> `map_mem_type_to_ioreq_server(WRITE)` -> `set_mem_type(HVMMEM_ioreq_server)` on 1 target RAM GFN -> `destroy_ioreq_server`: observe `XEN_DMOP_map_mem_type_to_ioreq_server` on a new server (or dom0 log-dirty enable) failing with `-EBUSY`, and a target vCPU write to that GFN spinning continuously in VM-exits without advancing `RIP`.
- **Duplicate search:**
  - `QubesOS/xen` `dev-qubes` (`119f9b8f47`): `arch_ioreq_server_destroy` (`xen/arch/x86/hvm/ioreq.c:239-242`) and `ioreq_server_destroy` (`xen/common/ioreq.c:702-742`) are completely unchanged.
  - `xsa-history.tsv`: not covered by `XSA-222`, `XSA-238`, `XSA-262`, or `XSA-276`.
  - `/srv/qubes-lab/tracker`: grep for `arch_ioreq_server_destroy` found no prior report.
- **Comparison with `r43`:**
  - `r43` (`xen/arch/x86/hvm/ioreq.c:236-239`) has identical code.
- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/ioreq.c:arch_ioreq_server_destroy` and `xenidx.py query --tree r44 "clear p2m ioreq server pointer without resetting p2m_ioreq_server entries"`: checked `ioreq_server_destroy` (`xen/common/ioreq.c:702`), `ioreq_server_destroy_all` (`xen/common/ioreq.c:1071`, runs only during `hvm_domain_relinquish_resources` when the entire domain and its P2M are being destroyed), `p2m_set_ioreq_server` (`xen/arch/x86/mm/p2m.c:174`), and `arch_ioreq_server_map_mem_type_completed` (`xen/arch/x86/hvm/ioreq.c:252`).
- **Optional features / parameters and Qubes defaults:**
  - `CONFIG_IOREQ_SERVER=y`, `# CONFIG_XSM is not set`, HVM with Linux PV64 stub domain, HAP enabled (all enabled by default in Qubes; guest cannot change).
- **Ratings:**
  - `defect: high` — deterministic state-machine bug in `arch_ioreq_server_destroy`: destroying an ioreq server omits the `p2m_change_entry_type_global` / `p2m_finish_type_change` teardown required by `dm_op.h:164` ("Any registered I/O ranges will be automatically deregistered") and `emulate.c:327-329` (which assumes `s == NULL` is only a transient race resolved by lazy `recalc` on retry).
  - `trigger under Qubes defaults: high` — 100% deterministic in 4 hypercalls from a default 1-vCPU Qubes stub domain (impact is target-vCPU livelock and `-EBUSY` on dom0 log-dirty ops for that HVM domain, not cross-domain memory corruption).

---

## LEAD X44-0138-10 | xen/arch/x86/hvm/ioreq.c:249 | arch_ioreq_server_map_mem_type binds unmapped/disabled ioreq server (s->ioreq.va == NULL) as p2m->ioreq.server, causing Ring-0 hypervisor NULL dereference on guest write

- **Path from attacker to line:**
  - Setup from PV64 stub domain via `__HYPERVISOR_dm_op`:
    1. `XEN_DMOP_create_ioreq_server` -> `ioreq_server_create` (`xen/common/ioreq.c:643-692`, leaves `s->enabled = false` and `s->ioreq.va = NULL`).
    2. `XEN_DMOP_map_mem_type_to_ioreq_server(id, HVMMEM_ioreq_server, XEN_DMOP_IOREQ_MEM_ACCESS_WRITE)` -> `dm_op` (`xen/arch/x86/hvm/dm.c:410`) -> `ioreq_server_map_mem_type` (`xen/common/ioreq.c:978`) -> **`arch_ioreq_server_map_mem_type` (`xen/arch/x86/hvm/ioreq.c:245-250`, line `249`)** -> `p2m_set_ioreq_server` (`xen/arch/x86/mm/p2m.c:212`, sets `p2m->ioreq.server = s`).
    3. `XEN_DMOP_set_mem_type(HVMMEM_ioreq_server)` on a target HVM RAM GFN -> `set_mem_type` (`xen/arch/x86/hvm/dm.c:275`).
  - Trigger when target HVM vCPU writes to that GFN:
    4. EPT write violation -> `hvm_hap_nested_page_fault` (`xen/arch/x86/hvm/hvm.c:1997, 2002`) -> `handle_mmio_with_translation` -> `hvmemul_do_io` (`xen/arch/x86/hvm/emulate.c:355-360, 440`) -> `ioreq_send(s, &p, 0)` (`xen/common/ioreq.c:1275-1277`) -> `get_ioreq(s, curr)` (`xen/common/ioreq.c:96-104`).
- **Attacker-controlled inputs and defect:**
  - The stub domain controls the sequence of `dm_op` calls (`create_ioreq_server` -> `map_mem_type_to_ioreq_server` -> `set_mem_type` without ever calling `get_ioreq_server_info` or `XENMEM_acquire_resource`, and without even needing `set_ioreq_server_state(enabled=1)`).
  - Quoted code (`xen/arch/x86/hvm/ioreq.c:245-250`):
    ```c
    /* Called with ioreq_server lock held */
    int arch_ioreq_server_map_mem_type(struct domain *d,
                                       struct ioreq_server *s,
                                       uint32_t flags)
    {
        return p2m_set_ioreq_server(d, flags, s);
    }
    ```
  - And in `hvmemul_do_io` (`xen/arch/x86/hvm/emulate.c:355-366, 438-440`) -> `ioreq_send` / `get_ioreq` (`xen/common/ioreq.c:96-104, 1275-1277`):
    ```c
    static ioreq_t *get_ioreq(struct ioreq_server *s, struct vcpu *v)
    {
        shared_iopage_t *p = s->ioreq.va;

        ASSERT((v == current) || !vcpu_runnable(v));
        ASSERT(p != NULL);

        return &p->vcpu_ioreq[v->vcpu_id];
    }
    ...
            ioreq_t *p = get_ioreq(s, curr);

            if ( unlikely(p->state != STATE_IOREQ_NONE) )
    ```
  - Neither `ioreq_server_map_mem_type` (`xen/common/ioreq.c:954-987`), nor `arch_ioreq_server_map_mem_type` (`xen/arch/x86/hvm/ioreq.c:245-250`), nor `p2m_set_ioreq_server` (`xen/arch/x86/mm/p2m.c:174-222`) checks `s->ioreq.va != NULL` or `s->enabled`. Furthermore, unlike `ioreq_server_select` (`xen/common/ioreq.c:1115`, which skips `!s->enabled` servers for normal PIO/MMIO ranges), `hvmemul_do_io` (`emulate.c:359`) fetches `s = p2m_get_ioreq_server(currd, &flags)` directly and passes `s` straight to `ioreq_send(s, &p, 0)` without checking `s->enabled` or `s->ioreq.va != NULL`. `get_ioreq(s, curr)` computes `&((shared_iopage_t *)NULL)->vcpu_ioreq[v->vcpu_id]` and `ioreq_send` dereferences `p->state` at near-NULL (`v->vcpu_id * 32`) in Ring-0 Xen hypervisor context.
  - Consequences:
    - `shown`: In release builds (`# CONFIG_DEBUG is not set`, Qubes default), `p->state` at `xen/common/ioreq.c:1277` dereferences virtual address `0x0 + curr->vcpu_id * sizeof(ioreq_t)` inside the Xen hypervisor (unmapped in Xen's page tables), causing a **fatal hypervisor page fault and full physical host panic / reboot**.
    - `shown`: In debug builds (`CONFIG_DEBUG=y`), `ASSERT(p != NULL)` at `xen/common/ioreq.c:101` triggers an immediate **full physical host panic**.
- **Preconditions under Qubes defaults:**
  - Compromised PV64 stub domain (`sys-net-dm`, `sys-usb-dm`) targeting its paired HAP-enabled HVM domain (`XSM_DM_PRIV`) under default Qubes configuration (`CONFIG_IOREQ_SERVER=y`, `# CONFIG_XSM is not set`). Any active write by the target HVM kernel (e.g. marking a page currently used by the running HVM kernel/stack/ring as `HVMMEM_ioreq_server`, or after booting a minimal stub payload) triggers the hypervisor NULL dereference immediately.
- **Decisive lab observation:**
  - In an isolated nested Qubes/Xen VM (never on shared bare metal, as this panics the host hypervisor), have a stub domain execute `create_ioreq_server` -> `map_mem_type_to_ioreq_server(WRITE)` -> `set_mem_type(HVMMEM_ioreq_server)` on a page the target HVM guest writes to, and observe the Xen serial console fatal page fault in `ioreq_send` (`xen/common/ioreq.c:1277`, or `ASSERT(p != NULL)` at `ioreq.c:101` on debug Xen).
- **Duplicate search:**
  - `QubesOS/xen` `dev-qubes` (`119f9b8f47`, `4.23-unstable`): **confirmed STILL UNFIXED at HEAD**! Inspected `/srv/qubes-lab/repos/xen/xen/common/ioreq.c:1269-1285`: `ioreq_send` still calls `get_ioreq(s, curr)` and dereferences `p->state` without checking `s->ioreq.va` or `s->enabled`, and `arch_ioreq_server_map_mem_type` (`xen/arch/x86/hvm/ioreq.c:245-250`) still lacks any `s->ioreq.va` / `s->enabled` check.
  - `xsa-history.tsv`: not covered by any XSA on `ioreq.c` or `dm.c`.
  - `/srv/qubes-lab/tracker`: **related to tracker patch `11327-07-xen-419-ioreq-require-mapped-page.patch` (`WORKAROUNDS.md:295`, retracted umbrella `#11327`), with two critical new findings:**
    1. `WORKAROUNDS.md:295` noted the `ioreq_server_set_state(enabled=1)` -> `ioreq_send` NULL dereference path and stated that an upstream commit `fefe9682f9` existed "on `stable-4.22` only", whereas **`r44` (`RELEASE-4.22.0` + Qubes `main` patches), `r43` (`4.19.6-9`), and `QubesOS/xen` `dev-qubes` (`4.23-unstable` `119f9b8f47`) ALL LACK `fefe9682f9` and remain vulnerable**!
    2. Even more importantly, the `arch_ioreq_server_map_mem_type` (`p2m_ioreq_server`) path found here **never calls `ioreq_server_set_state(enabled=1)` at all**: any fix that only guards `ioreq_server_set_state` (without also guarding `ioreq_send` or `arch_ioreq_server_map_mem_type` / `hvmemul_do_io`) is bypassed by `XEN_DMOP_map_mem_type_to_ioreq_server`! (Note: `11327-07` in our tracker added `if (unlikely(!s->enabled || !s->ioreq.va)) return IOREQ_STATUS_UNHANDLED;` inside `ioreq_send` in addition to `ioreq_server_set_state`, which blocks the crash, though `arch_ioreq_server_map_mem_type` still allows binding an unmapped server.)
- **Comparison with `r43`:**
  - `r43` (`xen/arch/x86/hvm/ioreq.c:242-247` and `xen/common/ioreq.c:96-104, 1275-1277`) has identical code and is equally vulnerable.
- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/ioreq.c:arch_ioreq_server_map_mem_type` and `xenidx.py query --tree r44 "use ioreq server before shared ioreq page virtual address is mapped"`: checked `get_ioreq` (`xen/common/ioreq.c:96`, `ASSERT(p != NULL)` only), `ioreq_server_update_evtchn` (`xen/common/ioreq.c:353`, properly checks `if ( s->ioreq.va != NULL )`), `ioreq_send_buffered` (`xen/common/ioreq.c:1174`, properly checks `if ( !pg ) return IOREQ_STATUS_UNHANDLED;`), `vcpu_ioreq_handle_completion` (`xen/common/ioreq.c:220`, only iterates `sv->pending`, which can only be set after `ioreq_send` succeeded), and `acquire_ioreq_server` (`xen/common/memory.c:1314`, allocates pages on demand via `ioreq_server_get_frame`).
- **Optional features / parameters and Qubes defaults:**
  - `CONFIG_IOREQ_SERVER=y`, `# CONFIG_XSM is not set`, `# CONFIG_DEBUG is not set`, HVM with Linux PV64 stub domain, HAP enabled (all default in Qubes OS 4.3 and 4.4; guest cannot change).
- **Ratings:**
  - `defect: high` — unguarded Ring-0 hypervisor NULL pointer dereference in `ioreq_send` reachable without even enabling the ioreq server via `arch_ioreq_server_map_mem_type`.
  - `trigger under Qubes defaults: high` — 3 `dm_op` hypercalls from any default Qubes HVM stub domain (`sys-net-dm`, `sys-usb-dm`) followed by a target HVM write panic the entire physical host.

---

## LEAD X44-0138-11 | xen/arch/x86/hvm/ioreq.c:276 | arch_ioreq_server_get_type_addr translates unaligned and 0xcff-straddling PIO into IOREQ_TYPE_PCI_CONFIG without size/bounds validation

- **Path from attacker to line:**
  - HVM guest PIO instruction (`in`/`out`/`ins`/`outs`, e.g., `inl(0xcff)` or `outl(val, 0xcfd)`) -> VM-exit -> `handle_pio` (`xen/arch/x86/hvm/io.c:94-108`) -> `hvmemul_do_pio_buffer` (`xen/arch/x86/hvm/emulate.c:595-603`) -> `hvmemul_do_io` (`emulate.c:382`) -> `ioreq_server_select` (`xen/common/ioreq.c:1108`) -> `arch_ioreq_server_get_type_addr` (`xen/arch/x86/hvm/ioreq.c:265-309`, line `276`).
- **Attacker-controlled inputs and defect:**
  - Any HVM qube kernel (ring 0 inside the HVM qube) controls `d->arch.hvm.pci_cf8` (via `outl` to `0xcf8`) and issues a port I/O instruction with `p->type == IOREQ_TYPE_PIO`, `p->addr` in `0xcfd..0xcff`, and `p->size` in `{2, 4}` such that `(p->addr & 3) + p->size > 4` (or `(p->addr & (p->size - 1)) != 0`).
  - Quoted code (`xen/arch/x86/hvm/ioreq.c:275-286`):
    ```c
        if ( p->type == IOREQ_TYPE_PIO &&
             (p->addr & ~3) == 0xcfc &&
             CF8_ENABLED(cf8) )
        {
            unsigned int x86_fam, reg;
            pci_sbdf_t sbdf;

            reg = hvm_pci_decode_addr(cf8, p->addr, &sbdf);

            /* PCI config data cycle */
            *type = XEN_DMOP_IO_RANGE_PCI;
            *addr = ((uint64_t)sbdf.sbdf << 32) | reg;
    ```
  - Compare `vpci_portio_read` / `vpci_portio_write` (`xen/arch/x86/hvm/io.c:312-315, 343-346`), which call `vpci_access_allowed(reg, size)` (`xen/drivers/vpci/vpci.c:686-700`, enforcing `!(reg & (len - 1))`), and `hvm_portio_accept` (`xen/arch/x86/hvm/intercept.c:74`, enforcing `(p->addr + p->size) <= end`). `arch_ioreq_server_get_type_addr` checks only `(p->addr & ~3) == 0xcfc`, ignoring `p->size`!
  - Thus a 4-byte `inl(0xcff)` / `outl(..., 0xcff)` (spanning ports `0xcff..0xd02`, 3 bytes outside the `0xcfc..0xcff` PCI config data port!) is converted by `ioreq_server_select` (`xen/common/ioreq.c:1141-1147`) into an `IOREQ_TYPE_PCI_CONFIG` request with `p->size = 4` and register offset `reg = (cf8 & 0xfc) | 3` (e.g. `0xff..0x102`, or on AMD Fam10h-16h with `CF8_ADDR_HI`: `0xfff..0x1002`, 3 bytes past 4096-byte PCIe config space).
  - Consequences:
    - `shown`: Violates the `dm_op.h:115-116` range-containment rule ("unless an emulation request falls entirely within a range mapped by a secondary emulator, it will not be passed to that emulator") by routing a PIO spanning `0xcff..0xd02` to a PCI-range ioreq server instead of treating ports `0xd00..0xd02` as port I/O, and generates cross-dword / unaligned `IOREQ_TYPE_PCI_CONFIG` requests (`reg = 0xff` or `0xfff`, `size = 4`) impossible on real PCI Type-1 `0xcf8`/`0xcfc` hardware.
    - `inferred`: Any downstream `IOREQ_TYPE_PCI_CONFIG` handler in an emulator (stubdom QEMU or secondary emulator) that assumes `reg + size <= 0x100` (or `<= 0x1000`) because `reg` came from `0xcfc..0xcff` Type-1 decoding could read/write up to 3 bytes past the 256-byte / 4096-byte config array if it lacks its own bounds check (QEMU's `cpu_ioreq_config` / `pci_host_data_le_ops` could not be checked inside the `trees/r44` Xen tree).
- **Preconditions under Qubes defaults:**
  - Any HVM qube (`virt_mode='hvm'`, e.g., `sys-net`, `sys-usb`, or a standalone HVM qube) executing ring-0 port I/O `outl(0x800000fc, 0xcf8); inl(0xcff);`. (Note: PVH qubes have no ioreq server registered, so `ioreq_server_select` returns `NULL` and drops the PIO via `null_handler`.)
- **Decisive lab observation:**
  - Trace incoming `ioreq_t` packets in the stub domain emulator when an HVM guest executes `outl(0x800000fc, 0xcf8); inl(0xcff);` and observe `type == IOREQ_TYPE_PCI_CONFIG`, `addr & 0xff == 0xff`, `size == 4` delivered to the emulator, and check how stubdom QEMU handles `(addr & 0xfff) + size > 0x100` / `0x1000`.
- **Duplicate search:**
  - `QubesOS/xen` `dev-qubes` (`119f9b8f47`): `arch_ioreq_server_get_type_addr` (`xen/arch/x86/hvm/ioreq.c:265-309`) is unchanged.
  - `xsa-history.tsv`: `XSA-238` (`d59e55b018cf`) validated `start <= end` on `XEN_DMOP_{map,unmap}_io_range_to_ioreq_server`, not PIO size/alignment in `arch_ioreq_server_get_type_addr`.
  - `/srv/qubes-lab/tracker`: grep for `arch_ioreq_server_get_type_addr` found no prior report.
- **Comparison with `r43`:**
  - `r43` (`xen/arch/x86/hvm/ioreq.c:262-306`) has the same `(p->addr & ~3) == 0xcfc` check without size/alignment validation (differing only in the `rdmsr_safe` macro-to-C pointer signature change `d7c9d05cd1` at line 296).
- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/ioreq.c:arch_ioreq_server_get_type_addr` and `xenidx.py query --tree r44 "decode PCI 0xcfc port I/O without checking access size alignment"`: checked `vpci_portio_accept` / `vpci_portio_read` / `vpci_portio_write` (`xen/arch/x86/hvm/io.c:283-351`, where `vpci_portio_accept` also checks `(p->addr & ~3) == 0xcfc`, **but** `vpci_portio_read` and `vpci_portio_write` immediately call `if ( !vpci_access_allowed(reg, size) ) return X86EMUL_OKAY;`, rejecting unaligned/straddling accesses!), `ioreq_server_select` (`xen/common/ioreq.c:1100-1154`), and `guest_io_read` (`xen/arch/x86/pv/emul-priv-op.c:267`, PV dom0/hwdom PCI config emulation).
- **Optional features / parameters and Qubes defaults:**
  - HVM virtualization mode (`virt_mode='hvm'`): default for PCI-assigned driver domains (`sys-net`, `sys-usb`) and standalone HVM qubes (`qubes-core-admin/qubes/vm/qubesvm.py:187-192, 261-268`; AppVMs without PCI devices default to `pvh`; guest cannot change `virt_mode`).
  - AMD Fam10h-16h extended CF8 (`MSR_AMD64_NB_CFG` bit 46, needed only for `reg = 0xfff` vs `reg = 0xff` which occurs on all Intel and AMD hosts): hardware-dependent (AMD Zen / Fam17h+ has `x86_fam >= 0x17`, so `reg` maxes at `0xff` on Intel and AMD Zen, and `0xfff` on AMD Fam10h-16h; guest cannot change `d->arch.cpuid`).
- **Ratings:**
  - `defect: medium` — omits the `vpci_access_allowed` / `(p->addr & 3) + p->size <= 4` check that Xen's own vPCI `0xcfc` handler enforces in `xen/arch/x86/hvm/io.c:314,345`, forwarding malformed cross-dword / out-of-window `IOREQ_TYPE_PCI_CONFIG` cycles to emulators.
  - `trigger under Qubes defaults: high` — any HVM qube kernel (`sys-net`, `sys-usb`, HVM StandaloneVM) can directly execute `outl(..., 0xcf8); inl(0xcff);` (whether stubdom QEMU mishandles the resulting malformed `IOREQ_TYPE_PCI_CONFIG` request requires checking QEMU's ioreq config handler).
