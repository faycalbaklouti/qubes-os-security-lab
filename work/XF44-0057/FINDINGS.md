# Findings — Chunk X44-0057 (`xen/arch/x86/hvm/vmx/vmcs.c:1460-2207`)

## LEAD X44-0057-01 | xen/arch/x86/hvm/vmx/vmcs.c:1764 | AB-BA lock inversion between `vmcs_lock` and host `p2m_lock` in `vmx_domain_flush_pml_buffers()`

### Entry point and call chain
Two concurrent paths on the same HVM target domain `d` acquire `v->arch.hvm.vmx.vmcs_lock` and `p2m_get_hostp2m(d)->lock` in opposite orders:

- **Path A (`vmcs_lock(v)` -> `p2m_lock(hostp2m)`):**
  1. Stub domain `do_dm_op()` (`xen/arch/x86/hvm/dm.c:447–459`, `XEN_DMOP_track_dirty_vram`, authorized by `xsm_dm_op` `XSM_DM_PRIV`, holding only `rcu_lock_domain_by_id`) -> `track_dirty_vram()` (`dm.c:47–65`) -> `hap_track_dirty_vram()` (`xen/arch/x86/mm/hap/hap.c:54`, unchanged `(begin_pfn, nr_frames)` branch at lines 117–129; releases `paging_lock(d)` at line 119, calls `domain_pause(d)` at line 121) -> `p2m_flush_hardware_cached_dirty(d)` (`hap.c:124`) -> `ept_flush_pml_buffers()` (`xen/arch/x86/mm/p2m-ept.c:1371–1377`, does **not** take `p2m_lock(hostp2m)`).
     *(Alternative dom0 entry to Path A: `XEN_DOMCTL_SHADOW_OP_CLEAN`/`PEEK` -> `paging_log_dirty_op()` at `xen/arch/x86/mm/paging.c:427–434` -> `p2m_flush_hardware_cached_dirty(d)`.)*
  2. `vmx_domain_flush_pml_buffers(d)` (`xen/arch/x86/hvm/vmx/vmcs.c:1764–1775`) -> `ept_vcpu_flush_pml_buffer(v)` (`xen/arch/x86/mm/p2m-ept.c:1379–1442`).
  3. Because `v != current`, `vmx_vmcs_enter(v)` (`p2m-ept.c:1389` -> `vmcs.c:844–878`) acquires `spin_lock(&v->arch.hvm.vmx.vmcs_lock)` (`vmcs.c:867`).
  4. When at least one GPA was logged in `v`'s PML buffer (`pml_idx != NR_PML_ENTRIES - 1`, `p2m-ept.c:1394`), `ept_vcpu_flush_pml_buffer(v)` acquires `p2m_lock(p2m)` (`p2m-ept.c:1414`, `hostp2m`) while still holding `vmcs_lock(v)` until `vmx_vmcs_exit(v)` (`p2m-ept.c:1440`).

- **Path B (`p2m_lock(hostp2m)` -> `vmcs_lock(v)`):**
  1. Stub domain `do_dm_op()` (`XEN_DMOP_track_dirty_vram`, changed `(begin_pfn, nr_frames)` branch at `hap.c:87–100`; releases `paging_lock(d)` at line 96, calls `domain_pause(d)` at line 98) -> `p2m_enable_hardware_log_dirty(d)` (`hap.c:99`) -> `ept_enable_hardware_log_dirty()` (`xen/arch/x86/mm/p2m-ept.c:1353–1360`).
     *(Alternative dom0 entries to Path B: `XEN_DOMCTL_SHADOW_OP_ENABLE_LOGDIRTY` -> `hap_enable_log_dirty()` at `hap.c:192` -> `ept_enable_hardware_log_dirty()`; or `XEN_DOMCTL_SHADOW_OP_OFF` -> `hap_disable_log_dirty()` at `hap.c:211` -> `ept_disable_hardware_log_dirty()` at `p2m-ept.c:1362–1369` -> `ept_disable_pml()` -> `vmx_domain_disable_pml()` at `vmcs.c:1745–1758`.)*
  2. `ept_enable_hardware_log_dirty()` acquires `p2m_lock(hostp2m)` (`p2m-ept.c:1357`) and calls `ept_enable_pml(hostp2m)` (`p2m-ept.c:1323–1339`).
  3. `vmx_domain_enable_pml(d)` (`vmcs.c:1714–1737`) returns `0` immediately when PML is already enabled (line 1721), so `ept_enable_pml()` proceeds to `vmx_domain_update_eptp(d)` (`p2m-ept.c:1338` -> `vmcs.c:1788–1799`) -> `vmx_vcpu_update_eptp(v, ...)` (`vmcs.c:1777–1782`).
  4. `vmx_vmcs_enter(v)` (`vmcs.c:1779` -> `vmcs.c:867`) attempts to acquire `spin_lock(&v->arch.hvm.vmx.vmcs_lock)` while holding `p2m_lock(hostp2m)`.

### What the attacker controls and what goes wrong
In `XEN_DMOP_track_dirty_vram`, a compromised stub domain controls `first_pfn` and `nr` (up to `1 GiB / PAGE_SIZE`, `dm.c:51`), choosing whether `hap_track_dirty_vram()` takes the `p2m_enable_hardware_log_dirty` branch (`hap.c:87–100`) or the `p2m_flush_hardware_cached_dirty` branch (`hap.c:117–129`), and can point the tracked range at any RAM pages actively written by its HVM guest so `GUEST_PML_INDEX < NR_PML_ENTRIES - 1`.

Quoted code (`xen/arch/x86/hvm/vmx/vmcs.c:1764–1775` and `xen/arch/x86/mm/p2m-ept.c:1353–1416`):
```c
/* xen/arch/x86/hvm/vmx/vmcs.c */
void vmx_domain_flush_pml_buffers(struct domain *d)
{
    struct vcpu *v;

    ASSERT(atomic_read(&d->pause_count));

    if ( !vmx_domain_pml_enabled(d) )
        return;

    for_each_vcpu ( d, v )
        ept_vcpu_flush_pml_buffer(v);
}

/* xen/arch/x86/mm/p2m-ept.c */
static void cf_check ept_enable_hardware_log_dirty(struct p2m_domain *p2m)
{
    struct p2m_domain *hostp2m = p2m_get_hostp2m(p2m->domain);

    p2m_lock(hostp2m);
    ept_enable_pml(hostp2m);
    p2m_unlock(hostp2m);
}

static void cf_check ept_flush_pml_buffers(struct p2m_domain *p2m)
{
    /* Domain must have been paused */
    ASSERT(atomic_read(&p2m->domain->pause_count));

    vmx_domain_flush_pml_buffers(p2m->domain);
}

void ept_vcpu_flush_pml_buffer(struct vcpu *v)
{
    ...
    vmx_vmcs_enter(v);
    __vmread(GUEST_PML_INDEX, &pml_idx);
    if ( pml_idx == (NR_PML_ENTRIES - 1) )
        goto out;
    ...
    p2m_lock(p2m);
```

Consequences:
1. **AB-BA spinlock/percpu-rwlock deadlock in Xen hypervisor context (`shown`):** If CPU A runs Path A (holds `vmcs_lock(v)` at `p2m-ept.c:1389`, spins on `p2m_lock(hostp2m)` at `p2m-ept.c:1414`) while CPU B runs Path B (holds `p2m_lock(hostp2m)` at `p2m-ept.c:1357` or `1366`, spins on `vmcs_lock(v)` at `vmcs.c:867`), both pCPUs deadlock permanently in hypervisor mode.
2. **Host-wide hang / RCU stall / watchdog panic (`inferred`):** Because both deadlocked pCPUs never return from hypervisor spin loops, they stop passing RCU quiescent states and hold `d->pause_count` and `hostp2m->lock` indefinitely, causing host-wide RCU/domain-management stalls or an NMI watchdog panic if enabled.
3. **Unlocked PML teardown race (`shown`):** Because `vmx_domain_flush_pml_buffers()` reads `vmx_domain_pml_enabled(d)` (`vmcs.c:1770`) without `p2m_lock(hostp2m)`, while `vmx_domain_disable_pml()` (`vmcs.c:1754–1757`) disables PML and frees `pml_pg` across all vCPUs *before* clearing `VMX_DOMAIN_PML_ENABLED`, a racing flush can enter `ept_vcpu_flush_pml_buffer(v)` after `vmx_vcpu_disable_pml(v)` completes (tripping `ASSERT(vmx_vcpu_pml_enabled(v))` at `p2m-ept.c:1387` in debug builds; in release builds `GUEST_PML_INDEX` was already reset to `511`, so line 1394 exits before mapping `pml_pg`).

### Preconditions under Qubes defaults and unknowns
- Intel VT-x host with EPT and Page Modification Logging (PML, Broadwell+ / 2015+): `opt_ept_pml` defaults to `true` (`vmcs.c:63`), and Qubes `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` (`qubes-vmm-xen/config:105`) leaves PML enabled.
- Target is an HVM qube (e.g., `sys-net`, `sys-usb`, or any HVM AppVM) with a PV64 Linux stub domain (`xsm_dm_op` grants `XSM_DM_PRIV` to the stubdom for its target domain).
- **Critical concurrency precondition under Qubes defaults:** `libxl_dm.c:2085` hardcodes `dm_config->b_info.max_vcpus = 1` for stub domains, so a single default Qubes stubdom cannot execute two simultaneous `XEN_DMOP_track_dirty_vram` hypercalls on two pCPUs by itself. Reproducing the deadlock under strict Qubes defaults therefore requires either:
  - a concurrent dom0 log-dirty domctl (`XEN_DOMCTL_SHADOW_OP_ENABLE_LOGDIRTY`, `OFF`, `CLEAN`, or `PEEK`, e.g., during VM save/snapshot/migration) racing with the stubdom's `XEN_DMOP_track_dirty_vram`, **or**
  - a non-default stubdom with `>= 2` vCPUs (or two concurrent dom0 threads invoking `XEN_DMOP_track_dirty_vram` / `SHADOW_OP_*`).
- Unknown: whether any Qubes dom0 service or management path invokes `XEN_DOMCTL_SHADOW_OP_*` on a running HVM qube with an active stubdom during routine operation (e.g., VM suspend/resume or backup) — not checked outside `qubes-core-admin` / `libxl`.

### Decisive observation for a lab test
On an Intel host with PML active (`xl dmesg | grep "Page Modification Logging"`):
- Configure an HVM guest writing to a tracked GFN range so PML logs entries (`GUEST_PML_INDEX < 511`), and race Path A (`XEN_DMOP_track_dirty_vram` on the same range, or `SHADOW_OP_CLEAN`/`PEEK`) against Path B (`XEN_DMOP_track_dirty_vram` on a changed range from a second vCPU, or `SHADOW_OP_ENABLE_LOGDIRTY`/`OFF` from dom0).
- Expected faulty observation: two pCPUs lock up in Xen (`ept_vcpu_flush_pml_buffer` waiting in `_percpu_write_lock` while `vmx_domain_update_eptp`/`vmx_domain_disable_pml` waits in `vmx_vmcs_try_enter` -> `_spin_lock`), triggering Xen NMI watchdog panic or permanent host/domain hang (and in a `CONFIG_DEBUG_LOCKS` build, immediate lock-order / spinlock-timeout report).
- Expected post-fix observation (e.g., taking `p2m_lock(hostp2m)` in `ept_flush_pml_buffers()` before `vmx_domain_flush_pml_buffers()`, or releasing `vmx_vmcs_exit(v)` before `p2m_lock(p2m)` in `ept_vcpu_flush_pml_buffer()`): repeated concurrent calls complete cleanly with zero lockups.

### Duplicate search
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47`, 2026-03-12):** Unfixed. `git log -L` shows `vmx_domain_flush_pml_buffers()` introduced in `d445df7d9a` (2015-05-04), wired into `ept_flush_pml_buffers()` in `191b3f3344` (2015-05-04), callee moved to `p2m-ept.c` in `cca662dea7` (2025-07-08), and `p2m_lock(p2m)` hoisted outside the loop in `060e9ab6e4` (2025-07-08); `ept_flush_pml_buffers()` at `HEAD:xen/arch/x86/mm/p2m-ept.c:1373–1379` still omits `p2m_lock(hostp2m)`.
- **`xsa-history.tsv`:** None of the 8 XSAs on `vmcs.c` (`XSA-60, 156, 267, 273, 304, 348, 407, 455`) or historical `XSA-104` (2014, pre-PML `HVMOP_track_dirty_vram`) cover this PML `vmcs_lock`/`p2m_lock` inversion.
- **Tracker (`/srv/qubes-lab/tracker`):** Grep for `vmx_domain_flush_pml_buffers`, `ept_flush_pml_buffers`, `ept_vcpu_flush_pml_buffer`, `vmx_domain_enable_pml`, `vmx_domain_update_eptp`, and `vmcs_lock` found no existing advisory, proof, or finding (only raw commit-list entries for `cca662dea7` in `proofs/xenproject__xen__4.22-guest-reachable-source-review/scope/{mm,hvm}.tsv`).

### Comparison with `r43`
Identical defect present in `r43`:
- `r43/xen/arch/x86/hvm/vmx/vmcs.c:1764–1775` (`vmx_domain_flush_pml_buffers`), `1788–1799` (`vmx_domain_update_eptp`), `1745–1758` (`vmx_domain_disable_pml`).
- `r43/xen/arch/x86/mm/p2m-ept.c:1347–1436` (`ept_enable_hardware_log_dirty` / `ept_disable_hardware_log_dirty` acquire `p2m_lock(hostp2m)` before `vmx_vmcs_enter(v)`, while `ept_flush_pml_buffers` omits `p2m_lock` and `ept_vcpu_flush_pml_buffer` calls `vmx_vmcs_enter(v)` at line 1383 before `p2m_lock(p2m)` at line 1408).

### Variants checked
- `xenidx.py similar r44:xen/arch/x86/hvm/vmx/vmcs.c:vmx_domain_flush_pml_buffers -k 15`:
  - `ept_flush_pml_buffers` (`p2m-ept.c:1371–1377`): direct caller missing `p2m_lock(hostp2m)` (part of this lead).
  - `ept_vcpu_flush_pml_buffer` (`p2m-ept.c:1379–1442`): direct callee holding `vmcs_lock(v)` across `p2m_lock(p2m)` (part of this lead).
  - `vmx_domain_enable_pml` (`vmcs.c:1714–1737`), `ept_enable_pml` (`p2m-ept.c:1323–1339`), `vmx_domain_update_eptp` (`vmcs.c:1788–1799`), `vmx_domain_disable_pml` (`vmcs.c:1745–1758`), `ept_disable_pml` (`p2m-ept.c:1341–1351`), `vmx_vcpu_enable_pml` (`vmcs.c:1657–1679`), `vmx_vcpu_disable_pml` (`vmcs.c:1681–1699`): all run under `p2m_lock(hostp2m)` (`p2m-ept.c:1357,1366`) and form the opposing `p2m_lock -> vmcs_lock` side.
  - `ept_sync_domain`, `p2m_flush`, `ept_tlb_flush`, `hap_p2m_tlb_flush`: do not call `vmx_vmcs_enter(v)`.
- `xenidx.py query --tree r44 "flush PML buffers or enter VMCS across domain vCPUs without holding p2m lock causing lock order inversion" -k 15` plus grep of all `vmx_vmcs_enter` call sites:
  - `p2m_flush` (`p2m.c:1438`), `p2m_flush_table` (`p2m.c:1430`), `nvcpu_flush` (`p2m.c:1500`), `nestedhvm_vmcx_flushtlb` (`nestedhvm.c:95`): do not take `vmcs_lock`.
  - `p2m_switch_vcpu_altp2m_by_id` / `p2m_switch_domain_altp2m_by_id` (`altp2m.c:215,503`): hold `altp2m_list_lock` (`MM_LOCK_ORDER_altp2mlist = 32 > MM_LOCK_ORDER_p2m = 16`) -> `vmx_vmcs_enter(v)`, consistent with `p2m_lock -> vmcs_lock`.
  - **Related variant outside chunk:** `vcpu_show_execution_state()` (`xen/arch/x86/traps.c:948–964`, dom0 debug key) also acquires `vmcs_lock(v)` via `vmx_vmcs_enter(v)` before `show_hvm_stack()`, which takes `p2m_read_lock(hostp2m)` (deadlocks against `p2m_lock(hostp2m) -> vmcs_lock(v)` if dom0 dumps execution state during `XEN_DMOP_track_dirty_vram` range change).

### Optional features / modes / parameters and Qubes defaults
- **EPT PML (`opt_ept_pml`, Xen command line `ept=pml`):** Default `true` in `xen/arch/x86/hvm/vmx/vmcs.c:63`; Qubes `qubes-vmm-xen/config:105` sets `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` (leaves PML enabled on Intel Broadwell+ CPUs). Guest cannot change it.
- **HVM with PV64 Linux stubdom (`linux-stubdom`):** Default `True` for HVM qubes (`sys-net`, `sys-usb`, HVM AppVMs) in `qubes-core-admin/templates/libvirt/xen.xml:196–199`. Guest cannot change it.
- **Stubdom vCPU count (`dm_config->b_info.max_vcpus`):** Hardcoded to `1` in `tools/libs/light/libxl_dm.c:2085` (not overridden by Qubes `libvirt` or `qubes-vmm-xen` patches). Stubdom cannot change it.
- **Dom0 concurrent `XEN_DOMCTL_SHADOW_OP_*` on an HVM with active stubdom:** `unknown` whether any routine Qubes dom0 operation triggers `SHADOW_OP_*` while a stubdom is running.

### Ratings
- **defect: high** — Clear AB-BA lock-order inversion (`vmcs_lock(v) -> p2m_lock(hostp2m)` vs `p2m_lock(hostp2m) -> vmcs_lock(v)`) in Xen hypervisor context causing a permanent 2-pCPU spinlock deadlock / host hang (plus an unlocked `VMX_DOMAIN_PML_ENABLED` teardown race with `vmx_domain_disable_pml`), present identically in `r43`, `r44`, and upstream `HEAD`.
- **trigger under Qubes defaults: low** — Although PML is on by default and a compromised stubdom can invoke `XEN_DMOP_track_dirty_vram` to reach both code paths, `libxl_dm.c:2085` limits Qubes stubdoms to 1 vCPU, so a compromised stubdom alone cannot issue two concurrent hypercalls; triggering under Qubes defaults requires a concurrent dom0 `XEN_DOMCTL_SHADOW_OP_*` (or debug-key `'0'`) call on the same HVM domain, or a non-default multi-vCPU stubdom.
