# Findings: Chunk X44-0117 (r44, redo)

## LEAD X44-0117R-01 | xen/arch/x86/mm/hap/hap.c:783 | hap_update_paging_modes() lock-order BUG() via 64-bit vs 32-bit CR3 mismatch with vmx_load_pdptrs() and ignored get_gfn() failure

### Path from attacker to the line
1. Untrusted HVM or PVH guest kernel executes a control-register write trapped to Xen:
   - `MOV CR0` (`vmx_cr_access` -> `hvm_set_cr0` at `xen/arch/x86/hvm/hvm.c:2396-2401` when `CR0.PG` changes) -> `paging_update_paging_modes(v)` (`xen/arch/x86/include/asm/paging.h:289`) -> `hap_update_paging_modes(v)` (`xen/arch/x86/mm/hap/hap.c:780`).
   - Or `MOV CR4` (`hvm_set_cr4` at `xen/arch/x86/hvm/hvm.c:2525-2533` when `CR4.{PSE,PGE,PAE,SMEP}` changes or `CR4.PCIDE` clears) -> `paging_update_paging_modes(v)` -> `hap_update_paging_modes(v)`.
   - Previously, the guest set `v->arch.hvm.guest_cr[3]` via `MOV CR3` (synced on VMEXIT at `xen/arch/x86/hvm/vmx/vmx.c:4204-4206`, or via `hvm_set_cr3` at `xen/arch/x86/hvm/hvm.c:2413`, which permits any bits below `maxphysaddr`).
2. `hap_update_paging_modes(v)` (`xen/arch/x86/mm/hap/hap.c:783-811`):
   - `hap.c:783`: computes 64-bit `cr3_gfn = v->arch.hvm.guest_cr[3] >> PAGE_SHIFT`.
   - `hap.c:790`: calls `(void)get_gfn(d, cr3_gfn, &t)` (acquires `p2m_lock(hostp2m)` at `MM_LOCK_ORDER_p2m = 16` and populates `cr3_gfn` with `P2M_ALLOC`, discarding the return value and `t`).
   - `hap.c:791`: calls `paging_lock(d)` (raises `this_cpu(mm_lock_level)` to `MM_LOCK_ORDER_paging = 64`, `xen/arch/x86/mm/mm-locks.h:389`).
   - `hap.c:807`: calls `hap_update_cr3(v, false)` (`hap.c:721-724`) -> `hvm_update_guest_cr3(v, false)` -> `vmx_update_guest_cr(v, 3, 0)` (`xen/arch/x86/hvm/vmx/vmx.c:1868`) -> `vmx_load_pdptrs(v)` (`xen/arch/x86/hvm/vmx/vmx.c:1639-1650`).
3. `vmx_load_pdptrs(v)` (`vmx.c:1641, 1650`):
   - Truncates `uint32_t cr3 = v->arch.hvm.guest_cr[3]` and calls `get_page_from_gfn(v->domain, cr3 >> PAGE_SHIFT, &p2mt, P2M_ALLOC)` -> `p2m_get_page_from_gfn` (`xen/arch/x86/mm/p2m.c:394, 414`, taking the slow path because `p2m_locked_by_me(p2m)` is true) -> `get_gfn_type_access(..., P2M_ALLOC)` -> `ept_get_entry(..., P2M_ALLOC)` (`xen/arch/x86/mm/p2m-ept.c:1050-1087`).
   - When the 32-bit GFN is a `p2m_populate_on_demand` entry, `ept_get_entry` invokes `p2m_pod_demand_populate()` (`xen/arch/x86/mm/p2m-pod.c:1158`) -> `pod_lock(p2m)` (`p2m-pod.c:1174`, `MM_LOCK_ORDER_pod = 48`) -> `_check_lock_level(d, 48)` (`xen/arch/x86/mm/mm-locks.h:61-69`), where `_get_lock_level() == 64 > 48` executes `BUG()`.

### What the attacker controls and what goes wrong
`xen/arch/x86/mm/hap/hap.c:780-812`:
```c
static void cf_check hap_update_paging_modes(struct vcpu *v)
{
    struct domain *d = v->domain;
    unsigned long cr3_gfn = v->arch.hvm.guest_cr[3] >> PAGE_SHIFT;
    p2m_type_t t;

    /* We hold onto the cr3 as it may be modified later, and
     * we need to respect lock ordering. No need for 
     * checks here as they are performed by vmx_load_pdptrs
     * (the potential user of the cr3) */
    (void)get_gfn(d, cr3_gfn, &t);
    paging_lock(d);
    ...
    /* CR3 is effectively updated by a mode change. Flush ASIDs, etc. */
    hap_update_cr3(v, false);

 unlock:
    paging_unlock(d);
    put_gfn(d, cr3_gfn);
}
```
`xen/arch/x86/hvm/vmx/vmx.c:1639-1651`:
```c
static void vmx_load_pdptrs(struct vcpu *v)
{
    uint32_t cr3 = v->arch.hvm.guest_cr[3];
    ...
    /* EPT needs to load PDPTRS into VMCS for PAE. */
    if ( !hvm_pae_enabled(v) || hvm_long_mode_active(v) )
        return;

    page = get_page_from_gfn(v->domain, cr3 >> PAGE_SHIFT, &p2mt, P2M_ALLOC);
```
`xen/arch/x86/mm/mm-locks.h:61-70`:
```c
static inline void _check_lock_level(const struct domain *d, int l)
{
    int lvl = _lock_level(d, l);

    if ( unlikely(_get_lock_level() > lvl) )
    {
        printk("mm locking order violation: %i > %i\n", _get_lock_level(), lvl);
        BUG();
    }
}
```
The guest controls `CR3` (including bits 63:32 up to `maxphysaddr`), `CR0.PG`, `CR4.PAE`, and `EFER.LME`. Two failure modes occur at the same site (`hap.c:783, 790`):
1. **64-bit vs 32-bit `cr3_gfn` mismatch (`shown`):** If `v->arch.hvm.guest_cr[3]` has any bit in `[maxphysaddr-1 : 32]` set (e.g., remaining after leaving 64-bit long mode or written while `CR0.PG=0`) while the low 32 bits address a PoD GFN, entering 32-bit PAE mode (`CR0.PG=1, CR4.PAE=1, EFER.LME=0`) causes `hap.c:790` to populate the 64-bit GFN (`guest_cr[3] >> 12`), leaving the 32-bit GFN (`(uint32_t)guest_cr[3] >> 12`) unpopulated. After `hap.c:791` raises `mm_lock_level` to 64 (`MM_LOCK_ORDER_paging`), `vmx_load_pdptrs()` resolves the truncated 32-bit GFN with `P2M_ALLOC`, entering `p2m_pod_demand_populate()` -> `pod_lock(p2m)` (`MM_LOCK_ORDER_pod = 48 < 64`) and hitting `BUG()` in `_check_lock_level()` (present in release builds; `CONFIG_DEBUG` is not required). If `CONFIG_MEM_SHARING` VM-forking were enabled, `mem_sharing_fork_page()` similarly acquires `page_alloc_lock` (56 < 64) and hits `BUG()`.
2. **Ignored `get_gfn()` failure (`shown`):** Even when bits 63:32 of `guest_cr[3]` are zero, if `get_gfn(d, cr3_gfn, &t)` at `hap.c:790` fails PoD demand population (e.g. PoD cache exhausted, or `d->is_dying` already set), `p2m_pod_demand_populate()` returns `false` leaving the entry as `p2m_populate_on_demand`. Because `hap.c:790` discards the result and does not check `t` or `d->is_dying`, `hap_update_paging_modes()` proceeds to `paging_lock(d)` and `vmx_load_pdptrs()`, which calls `p2m_pod_demand_populate()` -> `pod_lock(p2m)` (`p2m-pod.c:1174`, acquired before the `d->is_dying` check at line 1181) under `mm_lock_level == 64` and hits `BUG()`.

Consequences:
- **Host panic (`BUG()` in release hypervisor) causing full-system DoS (`shown`):** `_check_lock_level()` executes `BUG()` unconditionally in non-debug builds (`xen/.config` has `# CONFIG_DEBUG is not set`).

### Preconditions under Qubes defaults
- **Domain type:** Any HVM qube without assigned PCI devices (default Qubes configuration has PoD enabled), or any PVH qube without `memory-hotplug` / `memory-hotplug-supported` where `memory < maxmem`. (PVH qubes using a dom0 kernel with `memory-hotplug-supported` and driver domains with PCI passthrough do not use PoD.)
- **CPU / virtualization mode:** Intel VT-x with EPT (`vmx_load_pdptrs` is VMX-only; AMD SVM NPT does not call `vmx_load_pdptrs`).
- **Config / XSM:** Default Qubes Xen config (`CONFIG_HVM=y`, `# CONFIG_XSM is not set`, `# CONFIG_DEBUG is not set`, `# CONFIG_MEM_SHARING is not set`). No special privilege or XSM permission is required; ordinary guest ring-0 control-register writes suffice.
- **What could not be established from source alone:** Whether a specific default Qubes HVM guest still retains unpopulated PoD GFNs below 4 GiB after Linux/firmware boot (depends on `memory` vs `maxmem` and guest ballooning/zeroing behavior at runtime, e.g., with default `memory=400` MiB and `maxmem=4000` MiB, GPAs between ~400 MiB and 3.5 GiB remain PoD until touched or reclaimed).

### Decisive observation for a lab test
In an Intel-hosted Qubes HVM qube started with default `memory < maxmem` (PoD active, e.g., 400 MiB / 4000 MiB, no PCI passthrough), triggering a transition into 32-bit PAE mode (`CR0.PG=1`, `CR4.PAE=1`, `EFER.LME=0`) with `CR3` having a non-zero upper-32-bit value and a lower-32-bit value pointing to an unpopulated PoD GFN (or exhausting PoD cache before setting a 32-bit PoD CR3) should produce a Xen console message `mm locking order violation: 64 > 48` followed immediately by a hypervisor `BUG` panic in `pod_lock` called from `p2m_pod_demand_populate` <- `ept_get_entry` <- `p2m_get_gfn_type_access` <- `p2m_get_page_from_gfn` <- `vmx_load_pdptrs` <- `vmx_update_guest_cr` <- `hap_update_cr3` <- `hap_update_paging_modes`.

### Duplicate search
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** Identical unfixed code at `xen/arch/x86/mm/hap/hap.c:780-812` and `xen/arch/x86/hvm/vmx/vmx.c:1639-1683`. `git blame` shows `hap.c:783,790` dates to `6b719c3d7a8` (2012) / `5cf6364289` (2012) / `f99b99ed63` (2018); `vmx.c:1641` was changed to `uint32_t cr3` in `1969576661f` (2020-07-14, "VT-x: simplify/clarify vmx_load_pdptrs()"), 25 days after `b67e859d082` (2020-06-19) relied on `hap_update_paging_modes()` pre-populating the exact GFN that `vmx_load_pdptrs()` looks up. Not fixed upstream.
- **`xsa-history.tsv`:** None of the XSAs on `hap.c` (`XSA-77, 97, 173, 248, 397, 409, 410, 438`) cover this lock-order violation (`XSA-410` commit `5b44a61180f` only added the `INVALID_MFN` check for `hap_make_monitor_table`).
- **Tracker (`/srv/qubes-lab/tracker`):** Not in `docs/submissions.md`. The `vmx_load_pdptrs` half of this chain was previously noted in `work/XF44-0059/LEDGER.tsv` (`X44-0059-01`) and flagged in `work/XV-013/REDO.tsv` as originating in `hap_update_paging_modes()`.

### Comparison with r43
`/srv/lanes/xenwave/trees/r43/xen/arch/x86/mm/hap/hap.c` (`hap_update_paging_modes`) and `/srv/lanes/xenwave/trees/r43/xen/arch/x86/hvm/vmx/vmx.c:1596-1607` (`vmx_load_pdptrs`) have the exact same code and defect.

### Variants
- `xenidx.py similar r44:xen/arch/x86/mm/hap/hap.c:hap_update_paging_modes -k 15`:
  - `hap_update_cr3` (`hap.c:721-727`): calls `hvm_update_guest_cr3` directly without holding `paging_lock` (except when called from `hap_update_paging_modes`); no `paging_lock` violation when called from `hvm_set_cr3`.
  - `vmx_restore_cr0_cr3` (`vmx.c:993-1022`): only calls `get_page_from_gfn` under `paging_mode_shadow` (disabled in Qubes) and without holding `paging_lock`.
  - `paging_update_nestedmode` (`paging.c:932-942`): does not take `paging_lock` or call `vmx_load_pdptrs`.
  - `update_cr3` (`mm.c:559-574`): calls `paging_update_cr3` without holding `paging_lock`.
- `xenidx.py query --tree r44 "acquire p2m or gfn lock before paging_lock for cr3 or pdptr update" -k 15`:
  - `p2m_get_page_from_gfn` (`p2m.c:381-419`): takes `p2m_read_lock` when unlocked, or slow path `get_gfn_type_access` when `p2m_locked_by_me(p2m)` (which is why `vmx_load_pdptrs` triggers `pod_lock` under `paging_lock` when `hap_update_paging_modes` holds both `p2m_lock` and `paging_lock`).
  - `hvmemul_acquire_page` (`emulate.c:491-522`), `new_guest_cr3` (`mm.c:3295-3406`, PV): neither holds `paging_lock` across `P2M_ALLOC`.
- Related non-host-impact variant inside this chunk: `hap_gva_to_gfn_3_levels` (`guest_walk.c:31,48`) also shifts full 64-bit `guest_cr[3] >> PAGE_SHIFT` in 32-bit PAE mode rather than truncating to `uint32_t`, causing guest-only translation divergence if bits 63:32 remain non-zero after leaving long mode (no lock-order violation or host crash because `paging_lock` is not held).

### Optional features / Qubes defaults
- **PoD (`populate-on-demand`):** Enabled by default for Qubes HVM qubes without PCI devices (and PVH qubes without memory-hotplug). Source: `qubes-core-admin/qubes/config.py:69-70` (`memory=400`, `hvm_memory=400`), `qubes-core-admin/qubes/vm/qubesvm.py:291-308,880-884` (`_default_maxmem` = `min(memory*10 or 4000, half host RAM)`), `qubes-core-admin/qubes/vm/qubesvm.py:2488-2489` (`use_memory_hotplug` returns `False` for `virt_mode == "hvm"`), `qubes-core-admin/templates/libvirt/xen.xml:10-19` (`<memory>` = `maxmem`, `<currentMemory>` = `memory`), and `xen/tools/libs/light/libxl_create.c:1226-1227` (`pod_enabled = (type != PV) && (target_memkb < max_memkb)`). Guest cannot enable PoD itself, but inherits it by default. (Note: `scope.tsv` incorrectly states PoD is off unless configured.)
- **Intel VMX + EPT:** Enabled by default on Intel Qubes hosts (`CONFIG_HVM=y`). Guest cannot change host CPU vendor.
- **`CONFIG_MEM_SHARING`:** Off in Qubes (`r44/xen/.config`: `# CONFIG_MEM_SHARING is not set`). Guest cannot change.

### Ratings
- `defect: high` — Unconditional release-build `BUG()` host panic via lock-order violation (`64 > 48`) directly proven by the code in `hap.c:783,790-791,807`, `vmx.c:1641,1650`, `p2m-pod.c:1174`, and `mm-locks.h:65-68`.
- `trigger under Qubes defaults: high` — Default Qubes HVM qubes without PCI passthrough run on Intel EPT with PoD enabled by default (`maxmem > memory` and `use_memory_hotplug == False`), and guest ring 0 controls `CR3`, `CR0`, `CR4`, and `EFER`.

---

## LEAD X44-0117R-02 | xen/arch/x86/mm/hap/hap.c:96 | hap_track_dirty_vram() drops paging_lock before p2m_change_type_range(), leaking unbounded p2m->logdirty_ranges heap entries on concurrent calls

### Path from attacker to the line
1. Compromised stub domain invokes `HYPERVISOR_dm_op` (`XEN_DMOP_track_dirty_vram`) targeting its HVM domain `d`: `do_dm_op` (`xen/arch/x86/hvm/dm.c:355-365`, `rcu_lock_remote_domain_by_id` + `xsm_dm_op(XSM_DM_PRIV, d)`) -> `dm.c:447-459` -> `track_dirty_vram()` (`dm.c:47-65`) -> `hap_track_dirty_vram()` (`xen/arch/x86/mm/hap/hap.c:54`).
2. `hap_track_dirty_vram()` (`hap.c:72-116`):
   - Takes `paging_lock(d)` (line 72), records `ostart = dirty_vram->begin_pfn`, `oend = dirty_vram->end_pfn`, overwrites `dirty_vram->begin_pfn = begin_pfn` and `dirty_vram->end_pfn = begin_pfn + nr_frames` (lines 90-94), then drops `paging_lock(d)` at line 96.
   - Outside `paging_lock(d)`, calls `p2m_change_type_range(d, ostart, oend, p2m_ram_logdirty, p2m_ram_rw)` (lines 102-104) and `p2m_change_type_range(d, begin_pfn, begin_pfn + nr_frames, p2m_ram_rw, p2m_ram_logdirty)` (lines 110-111).
   - Inside `change_type_range()` (`xen/arch/x86/mm/p2m.c:917, 921`), `rangeset_remove_range(p2m->logdirty_ranges, ...)` and `rangeset_add_range(p2m->logdirty_ranges, ...)` manipulate `p2m->logdirty_ranges`, created with no range limit (`xen/arch/x86/mm/p2m.c:52-53`).

### What the attacker controls and what goes wrong
`xen/arch/x86/mm/hap/hap.c:87-115`:
```c
        if ( begin_pfn != dirty_vram->begin_pfn ||
             begin_pfn + nr_frames != dirty_vram->end_pfn )
        {
            unsigned long ostart = dirty_vram->begin_pfn;
            unsigned long oend = dirty_vram->end_pfn;

            dirty_vram->begin_pfn = begin_pfn;
            dirty_vram->end_pfn = begin_pfn + nr_frames;

            paging_unlock(d);

            domain_pause(d);
            p2m_enable_hardware_log_dirty(d);
            domain_unpause(d);

            if ( oend > ostart )
                p2m_change_type_range(d, ostart, oend,
                                      p2m_ram_logdirty, p2m_ram_rw);

            p2m_change_type_range(d, begin_pfn, begin_pfn + nr_frames,
                                  p2m_ram_rw, p2m_ram_logdirty);
```
Because `paging_lock(d)` is released before the two `p2m_change_type_range()` calls (and likewise at line 153 on the `nr_frames == 0` stop path), two concurrent callers changing the tracked range from `A` to `B` (Call 1) and from `B` to `C` (Call 2) can execute in the order:
1. Call 1 updates `dirty_vram` from `A` to `B`, releases `paging_lock(d)`.
2. Call 2 reads `ostart/oend = B`, updates `dirty_vram` from `B` to `C`, releases `paging_lock(d)`.
3. Call 2 executes `p2m_change_type_range` first: removing `B` from `p2m->logdirty_ranges` (not yet present: no-op), then adding `C`.
4. Call 1 executes `p2m_change_type_range` second: removing `A`, then adding `B`.

Consequences:
- **Orphaned ranges and unbounded Xen heap growth in `p2m->logdirty_ranges` (`shown`):** Range `B` remains in `p2m->logdirty_ranges` (a Xen heap `struct range` allocation via `rangeset_add_range`, with no `rangeset_limit` set at `p2m.c:52`) while `dirty_vram` only tracks `C`; repeating with disjoint GFNs leaks unbounded Xen heap memory until domain destruction and degrades `p2m_recalc_type` lookup time.
- **Stale `p2m_ram_logdirty` mappings after stop (`shown`):** A concurrent `nr_frames == 0` stop call (lines 138-157) can remove range `B` before Call 1 adds it, leaving `dirty_vram == NULL` while `B` remains marked `p2m_ram_logdirty`.

### Preconditions under Qubes defaults
- **Domain type:** Compromised PV64 stub domain targeting its HVM domain via `XEN_DMOP_track_dirty_vram` (`xsm_dm_op(XSM_DM_PRIV, d)`).
- **Concurrency requirement:** Requires two concurrent callers targeting the same HVM domain `d`. Under default Qubes configuration, `xen/tools/libs/light/libxl_dm.c:2082` hardcodes `dm_config->b_info.max_vcpus = 1` for stub domains, preventing a single default stubdom from issuing two simultaneous hypercalls on two pCPUs unless either stubdom vCPUs are raised above 1 or dom0 concurrently invokes `XEN_DMOP_track_dirty_vram`.
- **What could not be established:** Whether any Qubes stubdom override or future config allows `> 1` vCPU on a stubdom.

### Decisive observation for a lab test
With two concurrent threads issuing `XEN_DMOP_track_dirty_vram` with disjoint ranges (e.g. from a 2-vCPU stubdom or two dom0 threads) against a HAP HVM domain, dumping Xen rangesets (debug key `'r'`) or inspecting `p2m->logdirty_ranges` shows orphaned disjoint ranges accumulating beyond the single active `dirty_vram` range even after calling `XEN_DMOP_track_dirty_vram` with `nr = 0`.

### Duplicate search
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** Same code at `xen/arch/x86/mm/hap/hap.c:87-158` (`git log -L` shows only `17492a0801` renaming `sh_dirty_vram` -> `hap_dirty_vram` and `240bde75cb` renaming `paging_log_dirty_range` -> `p2m_log_dirty_range`). Not fixed upstream.
- **`xsa-history.tsv`:** `XSA-397` (`4f4db53784d9`) removed `paging_log_dirty_enable()` from `hap_track_dirty_vram()` but did not serialize concurrent `hap_track_dirty_vram()` range updates.
- **Tracker (`/srv/qubes-lab/tracker`):** Not in `docs/submissions.md`. Related concurrency in `hap_track_dirty_vram()` against PML locking was reported in `work/XF44-0057/FINDINGS.md` (`X44-0057-01`), which targets the `vmcs_lock`/`p2m_lock` inversion in `vmx_domain_flush_pml_buffers`, not this `p2m->logdirty_ranges` leak.

### Comparison with r43
`/srv/lanes/xenwave/trees/r43/xen/arch/x86/mm/hap/hap.c:82-153` has the exact same unlocked `p2m_change_type_range()` sequence (only using `d->arch.hvm.dirty_vram` instead of `.hap`).

### Variants
- `xenidx.py similar r44:xen/arch/x86/mm/hap/hap.c:hap_track_dirty_vram -k 15` and `xenidx.py query --tree r44 "release paging_lock before p2m range update or dirty vram tracking" -k 15`:
  - `shadow_track_dirty_vram` (`xen/arch/x86/mm/shadow/hvm.c:998-1195`, disabled in Qubes): acquires `p2m_lock` then `paging_lock` up front (`hvm.c:1016-1017`) and holds both across teardown/setup, so it does NOT have this range-reordering leak.
  - `hap_enable_log_dirty` / `hap_disable_log_dirty` (`hap.c:175-219`): dom0-only domctl serialized by `domctl_lock` and `domain_pause(d)`.

### Optional features / Qubes defaults
- **Linux stubdom (`linux-stubdom`):** Enabled by default for HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:196`, `check_with_template('linux-stubdom', True)`). Guest cannot change.
- **Stubdom vCPU count:** Hardcoded to `1` in `xen/tools/libs/light/libxl_dm.c:2082` (`dm_config->b_info.max_vcpus = 1`). Guest/stubdom cannot change.

### Ratings
- `defect: medium` — Clear lock-drop concurrency defect causing orphaned `p2m_ram_logdirty` ranges and unbounded Xen heap allocation in `p2m->logdirty_ranges` (freed only on domain destroy).
- `trigger under Qubes defaults: low` — Default Qubes stubdoms are hardcoded to 1 vCPU (`libxl_dm.c:2082`), so a single compromised stubdom cannot race two hypercalls autonomously under strict defaults.

---

## LEAD X44-0117R-03 | xen/arch/x86/mm/hap/hap.c:78 | hap_track_dirty_vram() omits locked d->is_dying check, leaking d->arch.hvm.dirty_vram.hap on race with hap_teardown()

### Path from attacker to the line
1. Compromised stub domain calls `HYPERVISOR_dm_op` (`XEN_DMOP_track_dirty_vram`) on its target HVM domain `d`: `do_dm_op` (`dm.c:355`, RCU-only reference via `rcu_lock_remote_domain_by_id`) -> `track_dirty_vram()` (`dm.c:54`: unlocked `if ( d->is_dying ) return -ESRCH;`) -> `hap_track_dirty_vram()` (`hap.c:54`).
2. `hap_track_dirty_vram()` allocates `dirty_bitmap = vzalloc(size)` (`hap.c:68`) and then acquires `paging_lock(d)` (`hap.c:72`).
3. Concurrently, dom0 destroys `d`: `domain_kill(d)` sets `d->is_dying = DOMDYING_dying` -> `domain_relinquish_resources(d)` (`xen/arch/x86/domain.c:2529`) -> `paging_teardown(d)` (`xen/arch/x86/mm/paging.c:790`) -> `hap_teardown(d, &preempted)` (`hap.c:578-642`), which drains `d->arch.paging.total_pages` to `0` (`hap.c:628`) and frees `d->arch.hvm.dirty_vram.hap` (`hap.c:638`) under `paging_lock(d)` while `do_dm_op` still holds its RCU read lock.
4. `hap_track_dirty_vram()` acquires `paging_lock(d)` after `hap_teardown()` completes, sees `d->arch.hvm.dirty_vram.hap == NULL`, does not re-check `d->is_dying`, and allocates a fresh `struct hap_dirty_vram` via `xzalloc` (`hap.c:78, 84`).
5. Later, after the RCU grace period, `arch_domain_destroy(d)` -> `paging_final_teardown(d)` (`paging.c:820, 826-829`) calls `hap_final_teardown(d)` (`hap.c:543-557`, which does not free `dirty_vram.hap`) and skips `hap_teardown(d, NULL)` because `d->arch.paging.total_pages == 0`.

### What the attacker controls and what goes wrong
`xen/arch/x86/hvm/dm.c:54-55`:
```c
    if ( d->is_dying )
        return -ESRCH;
```
`xen/arch/x86/mm/hap/hap.c:68-85`:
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
            {
                paging_unlock(d);
                goto out;
            }

            d->arch.hvm.dirty_vram.hap = dirty_vram;
        }
```
`xen/arch/x86/mm/hap/hap.c:626-639`:
```c
    if ( d->arch.paging.total_pages != 0 )
    {
        hap_set_allocation(d, 0, preempted);
        ...
    }
    d->arch.paging.mode &= ~PG_log_dirty;
    XFREE(d->arch.hvm.dirty_vram.hap);
```
`xen/arch/x86/mm/paging.c:819-832`:
```c
    if ( hap )
        hap_final_teardown(d);

    if ( d->arch.paging.total_pages )
    {
        if ( hap )
            hap_teardown(d, NULL);
        ...
    }
```
Consequences:
- **Permanent Xen heap leak of `struct hap_dirty_vram` (`shown`):** `d->arch.hvm.dirty_vram.hap` (16 bytes) is allocated after `hap_teardown()` has freed it and zeroed `total_pages`, and is never freed by `hap_final_teardown()` or `paging_final_teardown()`.
- **Post-teardown P2M type-change call (`shown`):** `hap_track_dirty_vram()` continues after `paging_unlock(d)` to call `p2m_enable_hardware_log_dirty(d)` (which fails cleanly because `hap_alloc()` at `hap.c:240` checks `d->is_dying`) and `p2m_change_type_range()` on the cleared host P2M root (safe from UAF because XSA-410 preserved the root P2M page until `paging_final_teardown()`).

### Preconditions under Qubes defaults
- **Domain type:** Default 1-vCPU PV64 stub domain targeting its HVM qube via `XEN_DMOP_track_dirty_vram` (`xsm_dm_op(XSM_DM_PRIV, d)`).
- **Timing:** Stubdom must be calling `XEN_DMOP_track_dirty_vram` (crossing `dm.c:54` before `d->is_dying` is set and reaching `hap.c:72` after `hap_teardown()` finishes) concurrently with dom0 destroying the target HVM domain.
- **What could not be established:** Exact probability of hitting the window between `dm.c:54` and `hap.c:72` in practice (widened by `vzalloc(size)` at `hap.c:68` when `nr_frames` is large).

### Decisive observation for a lab test
With a stubdom repeatedly issuing `XEN_DMOP_track_dirty_vram` (with large `nr_frames` to widen the `vzalloc` window before `paging_lock(d)`) while dom0 destroys the target HVM domain, instrumenting `paging_final_teardown()` shows `d->arch.hvm.dirty_vram.hap != NULL` with `d->arch.paging.total_pages == 0`, so `dirty_vram.hap` is leaked when `d` is freed.

### Duplicate search
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** Identical code in `dm.c:54`, `hap.c:72-85, 543-557, 638`, and `paging.c:819-832`. Not fixed upstream.
- **`xsa-history.tsv`:** Neither `XSA-397` nor `XSA-410` added a locked `d->is_dying` check in `hap_track_dirty_vram()` or `XFREE(d->arch.hvm.dirty_vram.hap)` in `hap_final_teardown()`.
- **Tracker (`/srv/qubes-lab/tracker`):** Not in `docs/submissions.md`. Noted during verification of the earlier `XF44-0117` run in `work/XV-013/VERIFY.md:102`.

### Comparison with r43
`/srv/lanes/xenwave/trees/r43/xen/arch/x86/mm/hap/hap.c:66-85, 537-550, 629` and `dm.c:54` have the exact same defect (with `struct sh_dirty_vram` instead of `struct hap_dirty_vram`).

### Variants
- `xenidx.py similar r44:xen/arch/x86/mm/hap/hap.c:hap_track_dirty_vram -k 15`:
  - `shadow_track_dirty_vram` (`xen/arch/x86/mm/shadow/hvm.c:1016-1068`, disabled in Qubes): shares the exact same missing `d->is_dying` check under `paging_lock(d)` and allocates `dirty_vram.sh`, `sl1ma`, and `dirty_bitmap` (`shadow/common.c:2320` only frees them in `shadow_teardown`).
  - `hap_alloc` (`hap.c:240`): properly checks `if ( unlikely(d->is_dying) ) return NULL;` under `paging_lock(d)`.
  - `relinquish_p2m_mapping` (`p2m.c:2141`): asserts `d->is_dying` and runs only during teardown.

### Optional features / Qubes defaults
- **Linux stubdom (`linux-stubdom`):** On by default for HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:196`). Guest cannot change.
- **HAP:** Always enabled for HVM/PVH qubes (`CONFIG_HVM=y`, `# CONFIG_SHADOW_PAGING is not set`). Guest cannot change.

### Ratings
- `defect: medium` — Proven permanent Xen heap memory leak on a genuine teardown race, though bounded to 16 bytes per raced HVM domain destruction.
- `trigger under Qubes defaults: medium` — Reachable by a default 1-vCPU Qubes stubdom during target HVM domain destruction without any non-default configuration, though impact per trigger is tiny (16 bytes).

---

## LEAD X44-0117R-04 | xen/arch/x86/mm/hap/hap.c:127 | hap_track_dirty_vram() runs up to 262,144 non-preemptible P2M type changes under domain_pause and p2m_lock

### Path from attacker to the line
1. Compromised stub domain calls `HYPERVISOR_dm_op` (`XEN_DMOP_track_dirty_vram`) with `nr = 262144` (`GB(1) >> PAGE_SHIFT`, the maximum permitted by `dm.c:51`): `do_dm_op` (`dm.c:459`) -> `track_dirty_vram()` (`dm.c:47-65`) -> `hap_track_dirty_vram()` (`hap.c:54`).
2. First call for `(begin_pfn, nr_frames)` enters `hap.c:87-116` and runs `p2m_change_type_range(d, begin_pfn, begin_pfn + nr_frames, p2m_ram_rw, p2m_ram_logdirty)` (`hap.c:110`, unpreemptible under `p2m_lock`).
3. Second call for the same `(begin_pfn, nr_frames)` enters `hap.c:117-130`: calls `domain_pause(d)` (line 121), `p2m_flush_hardware_cached_dirty(d)` (line 124), and `p2m_log_dirty_range(d, begin_pfn, nr_frames, dirty_bitmap)` (`hap.c:127` -> `xen/arch/x86/mm/p2m.c:2192-2218`), which acquires `p2m_lock(p2m)` and loops `nr` (up to 262,144) times calling `p2m_change_type_one(d, pfn, p2m_ram_rw, p2m_ram_logdirty)` (`p2m.c:2211-2213`) with no preemption check.

### What the attacker controls and what goes wrong
`xen/arch/x86/mm/hap/hap.c:117-130`:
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
`xen/arch/x86/mm/p2m.c:2209-2215`:
```c
    p2m_lock(p2m);

    for ( i = 0, pfn = begin_pfn; pfn < begin_pfn + nr; i++, pfn++ )
        if ( !p2m_change_type_one(d, pfn, p2m_ram_rw, p2m_ram_logdirty) )
            dirty_bitmap[i >> 3] |= (1 << (i & 7));

    p2m_unlock(p2m);
```
The stub domain controls `begin_pfn` and `nr_frames` up to 262,144 (`dm.c:51`), and can point the range at RAM actively written by its HVM guest (or split superpages) so every iteration performs a full EPT lookup and `p2m_set_entry` update without yielding the pCPU or releasing `p2m_lock(p2m)`.

Consequences:
- **Extended pCPU hold / latency spike under `p2m_lock` (`inferred`):** Up to 262,144 unpreemptible `p2m_change_type_one()` iterations per hypercall can tie up a physical CPU for tens of milliseconds (or longer if IOMMU/VT-d flush or superpage splitting occurs per entry); note that `dm.c:51`'s 1 GiB cap was explicitly chosen by XSA-27 (`24ff9723e0`) as a non-preemptible bound, so whether this reaches watchdog timeout depends on host speed and IOMMU/EPT cost.

### Preconditions under Qubes defaults
- **Domain type:** Default 1-vCPU Qubes PV64 stub domain targeting an HVM qube with >= 1 GiB RAM via `XEN_DMOP_track_dirty_vram`.
- **What could not be established:** Actual wall-clock duration of 262,144 `p2m_change_type_one()` transitions on Qubes hardware (especially when all 262,144 pages were dirtied between calls vs clean).

### Decisive observation for a lab test
Measure single-hypercall pCPU residency (or check for Xen soft-lockup / scheduling latency warnings) when a stub domain repeatedly invokes `XEN_DMOP_track_dirty_vram` with `nr = 262144` over a 1 GiB RAM range actively dirtied by its HVM guest.

### Duplicate search
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** Same code (`hap.c:127`, `p2m.c:2196-2218`, `dm.c:51`). Commit `24ff9723e0` (XSA-27, 2012) intentionally imposed the 1 GiB cap instead of adding preemption.
- **`xsa-history.tsv`:** Related to `XSA-27` (`24ff9723e0`) and `XSA-77`/`XSA-97` (`95e6d8222468`, which made dom0 log-dirty ops preemptible but not `hap_track_dirty_vram`).
- **Tracker (`/srv/qubes-lab/tracker`):** Not in `docs/submissions.md`. Discussed in `work/XV-013/VERIFY.md:106` and `work/XV-014/SPOTCHECK.tsv:2` (where it was judged a latency issue bounded by XSA-27's 1 GiB cap rather than a functional bug).

### Comparison with r43
`/srv/lanes/xenwave/trees/r43/xen/arch/x86/mm/hap/hap.c:122` calls `paging_log_dirty_range()` (`r43/xen/arch/x86/mm/paging.c:587-612`) with the identical unpreemptible 262,144-page loop and `dm.c:51` 1 GiB cap.

### Variants
- `xenidx.py similar r44:xen/arch/x86/mm/hap/hap.c:hap_track_dirty_vram -k 15` and `xenidx.py query --tree r44 "release paging_lock before p2m range update or dirty vram tracking" -k 15`:
  - `p2m_log_dirty_range` (`p2m.c:2192-2218`): the exact callee implementing the unpreemptible loop.
  - `hap_enable_log_dirty` / `hap_clean_dirty_bitmap` (`hap.c:175,221`): dom0-only; use `p2m_change_entry_type_global` (O(1) deferred recalc mark).

### Optional features / Qubes defaults
- **Linux stubdom (`linux-stubdom`):** On by default for HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:196`). Guest cannot change.
- **PML (`opt_ept_pml`):** On by default (`vmcs.c:63`, `true`) on Intel CPUs supporting PML, reducing per-write faults but not removing the `p2m_log_dirty_range` scan loop. Guest cannot change.

### Ratings
- `defect: low` — Known XSA-27 trade-off (bounded at 262,144 GFNs in `dm.c:51`), only a potential latency/pCPU-hog issue rather than memory corruption or unbounded DoS.
- `trigger under Qubes defaults: medium` — Directly reachable by a default 1-vCPU stubdom on any HVM qube with >= 1 GiB RAM, though capped at 1 GiB per call.

---

## LEAD X44-0117R-05 | xen/arch/x86/mm/hap/hap.c:807 | hap_update_paging_modes() acquires p2m_lock -> paging_lock -> vmcs_lock on foreign vCPUs, inverting vmcs_lock -> p2m_lock order

### Path from attacker to the line
1. Untrusted HVM or PVH guest with `>= 2` vCPUs triggers `paging_update_paging_modes(v)` on another vCPU (`v != current`):
   - `HYPERVISOR_vcpu_op(VCPUOP_initialise, vcpuid, &ctxt)` -> `arch_initialise_vcpu()` (`xen/arch/x86/domain.c:1637-1638`, takes `domain_lock(d)`) -> `arch_set_info_hvm_guest(v, &ctxt)` (`xen/arch/x86/hvm/domain.c:317`) -> `paging_update_paging_modes(v)` -> `hap_update_paging_modes(v)` (`hap.c:780`).
   - Or LAPIC SIPI IPI (`vlapic_init_sipi_one` at `xen/arch/x86/hvm/vlapic.c:274,300`, calls `vcpu_pause(target)`) -> `hvm_vcpu_reset_state(target, ...)` (`xen/arch/x86/hvm/hvm.c:3966,4030`, takes `domain_lock(d)`) -> `paging_update_paging_modes(target)` -> `hap_update_paging_modes(target)`.
2. Inside `hap_update_paging_modes(v)` (`hap.c:790-811`):
   - Acquires `p2m_lock(hostp2m)` via `get_gfn(d, cr3_gfn, &t)` (`hap.c:790`) and `paging_lock(d)` (`hap.c:791`).
   - Calls `hvm_update_host_cr3(v)` (`hap.c:803`, on first monitor table setup) and `hap_update_cr3(v, false)` (`hap.c:807`) -> `vmx_update_guest_cr(v, 3, 0)` (`vmx.c:1695`) -> `vmx_vmcs_enter(v)` (`xen/arch/x86/hvm/vmx/vmcs.c:866-870`), which when `v != current` calls `vcpu_pause(v)`, acquires `spin_lock(&v->arch.hvm.vmx.vmcs_lock)`, and runs `vmx_clear_vmcs(v)` (`on_selected_cpus`).
3. Reverse lock order (`vmcs_lock(v)` -> `p2m_read_lock` / `p2m_lock`):
   - `vcpu_show_execution_state(v)` (`xen/arch/x86/traps.c:948-964`, dom0 debug key `'d'`/`'0'` via `keyhandler.c:219,249`, no `domain_lock`): acquires `vmcs_lock(v)` via `vmx_vmcs_enter(v)` then `p2m_read_lock(hostp2m)` via `show_hvm_stack(v)`.
   - `vmx_update_guest_cr(v, 3, 0)` (`vmx.c:1695, 1868, 1650`, called from `arch_set_info_hvm_guest` at `hvm/domain.c:286` under `domain_lock`): acquires `vmcs_lock(v)` then `p2m_read_lock`/`p2m_lock` in `vmx_load_pdptrs(v)`.
   - `ept_vcpu_flush_pml_buffer(v)` (`xen/arch/x86/mm/p2m-ept.c:1389, 1414`): acquires `vmcs_lock(v)` then `p2m_lock(p2m)` (when invoked without `p2m_lock` already held).
   - `construct_vmcs(v)` (`vmcs.c:1114, 1376`): acquires `vmcs_lock(v)` then calls `paging_update_paging_modes(v)` (`p2m_lock` -> `paging_lock`).

### What the attacker controls and what goes wrong
`xen/arch/x86/mm/hap/hap.c:790-811`:
```c
    (void)get_gfn(d, cr3_gfn, &t);
    paging_lock(d);
    ...
        hvm_update_host_cr3(v);
    }

    /* CR3 is effectively updated by a mode change. Flush ASIDs, etc. */
    hap_update_cr3(v, false);

 unlock:
    paging_unlock(d);
    put_gfn(d, cr3_gfn);
```
`xen/arch/x86/hvm/vmx/vmcs.c:866-870`:
```c
        vcpu_pause(v);
        spin_lock(&v->arch.hvm.vmx.vmcs_lock);

        vmx_clear_vmcs(v);
        vmx_load_vmcs(v);
```
`xen/arch/x86/traps.c:948, 964`:
```c
        vmx_vmcs_enter(v);
    ...
        show_hvm_stack(v, &v->arch.user_regs);
```
An HVM or PVH guest with `>= 2` vCPUs can repeatedly invoke LAPIC INIT/SIPI (`vlapic_init_sipi_one` -> `hvm_vcpu_reset_state`) or `VCPUOP_initialise` on another vCPU `v`, taking `p2m_lock(hostp2m) -> paging_lock(d) -> vmcs_lock(v)`.

Consequences:
- **AB-BA deadlock with concurrent foreign `vmcs_lock -> p2m_read_lock` caller (`shown`):** If CPU A runs `hap_update_paging_modes(v)` (`p2m_lock` write lock -> `paging_lock` -> waits on `vmcs_lock(v)`) while CPU B runs `vcpu_show_execution_state(v)` (dom0 debug key `'d'`/`'0'`, holds `vmcs_lock(v)` -> waits on `p2m_read_lock(hostp2m)`), both CPUs deadlock permanently (`hostp2m` write lock blocks readers and is held by CPU A).
- **No autonomous guest-only trigger found (`shown`):** All guest-reachable reverse paths either serialize on `domain_lock(d)` (`arch_set_info_hvm_guest` at `hvm/domain.c:286`), pause the domain before locking (`ept_flush_pml_buffers`), or operate on `v == current` where `vmx_vmcs_enter(v)` does not acquire `vmcs_lock`.

### Preconditions under Qubes defaults
- **Domain type:** Any `>= 2`-vCPU HVM or PVH qube (Qubes defaults to `vcpus = 2`) on an Intel VMX host.
- **External trigger needed:** Requires a concurrent dom0 debug-key `'d'`/`'0'` dump (`vcpu_show_execution_state`) on the same foreign vCPU `v` to form a live deadlock.
- **What could not be established:** Whether any other non-`domain_lock` foreign `vmcs_lock -> p2m_lock` path exists in hypercalls outside the audited callers.

### Decisive observation for a lab test
In a `>= 2`-vCPU Intel HVM/PVH qube, racing repeated LAPIC INIT+SIPI sequences targeting vCPU 1 against dom0 issuing Xen debug key `'0'` (`xl debug-keys 0`) should deadlock when one pCPU stalls in `vmx_vmcs_try_enter` inside `hap_update_paging_modes` (holding `p2m_lock` and `paging_lock`) while another pCPU stalls in `p2m_read_lock` inside `show_hvm_stack` <- `vcpu_show_execution_state` (holding `v1->arch.hvm.vmx.vmcs_lock`).

### Duplicate search
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** Same code at `hap.c:790-811`, `vmcs.c:866-870`, and `traps.c:948-964`. Not fixed upstream.
- **`xsa-history.tsv`:** No XSA on `hap.c` covers this `p2m_lock`/`vmcs_lock` inversion.
- **Tracker (`/srv/qubes-lab/tracker`):** Not in `docs/submissions.md`. Related `p2m_lock`/`vmcs_lock` inversion in the PML flush path (`vmx_domain_flush_pml_buffers` vs `ept_enable_pml` and `vcpu_show_execution_state`) was filed as `work/XF44-0057/FINDINGS.md` (`X44-0057-01`); `hap_update_paging_modes()` is a distinct `p2m_lock -> paging_lock -> vmcs_lock` site reachable directly by HVM/PVH guests.

### Comparison with r43
`/srv/lanes/xenwave/trees/r43/xen/arch/x86/mm/hap/hap.c` (`hap_update_paging_modes`), `vmcs.c` (`vmx_vmcs_try_enter`), and `traps.c` (`vcpu_show_execution_state`) have the exact same locking order.

### Variants
- `xenidx.py similar r44:xen/arch/x86/mm/hap/hap.c:hap_update_paging_modes -k 15` and `xenidx.py query --tree r44 "acquire p2m or gfn lock before paging_lock for cr3 or pdptr update" -k 15`:
  - `hap_update_cr3` (`hap.c:721-727`): calls `vmx_update_guest_cr(v, 3, ...)` (`vmx_vmcs_enter`), only holds `p2m_lock`+`paging_lock` when called from `hap_update_paging_modes`.
  - `vmx_domain_update_eptp` (`vmcs.c:1788-1799`): takes `p2m_lock -> vmcs_lock` under `domain_pause(d)` (covered by `X44-0057-01`).

### Optional features / Qubes defaults
- **Multi-vCPU HVM/PVH qubes:** Qubes defaults to `vcpus = 2` (`qubes-core-admin/templates/libvirt/xen.xml:20`). Guest cannot change vCPU count.
- **Intel VMX:** Enabled on Intel Qubes hosts (`CONFIG_HVM=y`). Guest cannot change.
- **Xen debug keys (`'d'`/`'0'`):** Dom0-only (`XEN_SYSCTL_debug_keys`, `XSM_PRIV`). Guest cannot trigger.

### Ratings
- `defect: medium` — Real AB-BA lock-order inversion between `hostp2m->lock` and `v->arch.hvm.vmx.vmcs_lock` in `hap_update_paging_modes()` on foreign vCPUs.
- `trigger under Qubes defaults: low` — Cannot be triggered by an untrusted guest alone under Qubes defaults; requires a concurrent dom0 debug-key dump (`'d'`/`'0'`) targeting the same vCPU.
