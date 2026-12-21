# Findings - X44-0278

No guest-reachable security vulnerabilities were found in chunk `X44-0278` (`xen/arch/x86/hvm/monitor.c:1-383`, `xen/arch/x86/hvm/save.c:1-478`, `xen/arch/x86/hvm/vm_event.c:1-141`, tree `r44`). All 26 functions remain outside `G`-class (25 `D0` dom0-only, 1 `BOOT` `__init`, 0 moved to `G`).

One clear dom0-only memory-safety defect in `xen/arch/x86/hvm/save.c` (unpatched in both `r44` and `r43`, already fixed in newest upstream Xen by commit `811d4c7a283b`) is recorded below as a `code-note` lead, not a security issue under the Qubes OS threat model.

## LEAD X44-0278-01 | xen/arch/x86/hvm/save.c:142 | code-note: hvm_save_one(), hvm_save(), and hvm_load() dereference NULL d->vcpu[0] on HVM domains with no vCPUs created yet (fixed upstream in 811d4c7a28)

- **Classification:** `code-note` (clear memory-safety defect: NULL pointer dereference causing a Xen host fatal page fault / panic; not a security issue under the Qubes OS threat model because only trusted dom0 can invoke the entry-point domctls).
- **Affected sites in `r44`:**
  - `xen/arch/x86/hvm/save.c:142-143` (`hvm_save_one`)
  - `xen/arch/x86/hvm/save.c:205,258` (`hvm_save`)
  - `xen/arch/x86/hvm/save.c:294` (`hvm_load`)
- **Path from caller to defect:**
  1. Dom0 creates an HVM domain with `XEN_DOMCTL_createdomain` (`xen/common/domctl.c:674-697` -> `domain_create()` at `xen/common/domain.c:983`), which allocates the zeroed pointer array `d->vcpu = xzalloc_array(struct vcpu *, config->max_vcpus)` (`max_vcpus >= 1` enforced at `domain.c:822`) but does not create any `struct vcpu` objects yet; `d->vcpu[0]` remains `NULL` until `XEN_DOMCTL_max_vcpus` calls `vcpu_create(d, i)` (`xen/common/domctl.c:699-720`).
  2. Before `XEN_DOMCTL_max_vcpus` runs (or if `vcpu_create(d, 0)` failed), dom0 invokes `do_domctl()` (`xen/common/domctl.c:550`, `xsm_domctl(XSM_PRIV, d, op)`) -> `arch_do_domctl()` (`xen/arch/x86/domctl.c`) with one of:
     - `XEN_DOMCTL_gethvmcontext_partial` (`x86/domctl.c:528-538`) -> `hvm_save_one()` (`save.c:142-143`): for any `HVMSR_PER_DOM` typecode (`PIC`, `PIT`, `HPET`, `RTC`, `IOAPIC`, `PMTIMER`, `PCI_IRQ`, `ISA_IRQ`, `PCI_LINK`, `VIRIDIAN_DOMAIN`), line 143 sets `v = d->vcpu[0]` (`NULL`) without checking `if ( !v )` and calls `hvm_sr_handlers[typecode].save(v, &ctxt)` at line 157; handlers such as `vpic_save()` (`xen/arch/x86/hvm/vpic.c:407`), `pit_save()` (`xen/arch/x86/emul-i8254.c:415`), and `hpet_save()` (`xen/arch/x86/hvm/hpet.c:587`) immediately dereference `v->domain`.
     - `XEN_DOMCTL_gethvmcontext` (`x86/domctl.c:485-516`) -> `hvm_save()` (`save.c:205,258`): line 205 checks only `d->is_dying`, not `!d->vcpu[0]`, and line 258 calls `handler(d->vcpu[0], h)` with `NULL` for every `HVMSR_PER_DOM` handler.
     - `XEN_DOMCTL_sethvmcontext` (`x86/domctl.c:455-478`) -> `hvm_load()` (`save.c:294`): line 294 checks only `d->is_dying`, not `!d->vcpu[0]`, so `hvm_load(d, true, &c)` invokes per-domain load handlers such as `pit_load()` (`xen/arch/x86/emul-i8254.c:501`, `get_guest_time(d->vcpu[0])`) and `hpet_load()` (`xen/arch/x86/hvm/hpet.c:691`, `guest_time_hpet()` -> `pt_global_vcpu_target(d)` -> `d->vcpu[0]`), dereferencing `NULL`.
- **Code in `r44`:**
  ```c
  /* xen/arch/x86/hvm/save.c:142-146 (hvm_save_one) */
  if ( hvm_sr_handlers[typecode].kind != HVMSR_PER_VCPU )
      v = d->vcpu[0];
  else if ( instance >= d->max_vcpus || !d->vcpu[instance] )
      return -ENOENT;
  else
      v = d->vcpu[instance];

  /* xen/arch/x86/hvm/save.c:205, 258 (hvm_save) */
  if ( d->is_dying )
      return -EINVAL;
  ...
  if ( handler(d->vcpu[0], h) != 0 )

  /* xen/arch/x86/hvm/save.c:294 (hvm_load) */
  if ( d->is_dying )
      return -EINVAL;
  ```
- **Preconditions under Qubes OS defaults:**
  - `CONFIG_HVM=y` (default in Qubes `xen/.config`), `CONFIG_XSM` disabled (default).
  - `XEN_DOMCTL_gethvmcontext`, `XEN_DOMCTL_gethvmcontext_partial`, and `XEN_DOMCTL_sethvmcontext` are all gated by `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:550`), which under the dummy policy (`xen/include/xsm/dummy.h:97-100,173`) permits only dom0 (`is_control_domain(current->domain)`). Neither HVM/PVH qubes, PV64 stub domains, nor driver domains can invoke them.
  - `CONFIG_MEM_SHARING` is disabled in Qubes `xen/.config`, so `hvm_copy_context_and_params()` is not built.
  - Triggering requires a privileged dom0 tool (such as `xen-hvmctx` polling domains concurrently with domain creation) to issue one of the three domctls on an HVM domain in the window between `XEN_DOMCTL_createdomain` and `XEN_DOMCTL_max_vcpus` (or after a failed `vcpu_create(d, 0)`).
- **Duplicate search:**
  - **Newest upstream Xen (`aws:/srv/qubes-lab/repos/xen`):** Already fixed by commit `811d4c7a283b81ab18c42edceeb2173f86e64e8b` ("x86/hvm: Don't save or load HVM context of a domain with no vCPUs", 2026-11-19), which uses `domain_vcpu(d, kind == HVMSR_PER_VCPU ? instance : 0)` with `if ( !v ) return -ENOENT;` in `hvm_save_one()` and adds `|| !d->vcpu[0]` to the `d->is_dying` guards in `hvm_save()` and `hvm_load()`. Neither `r44` (`RELEASE-4.22.0` + qubes-vmm-xen `main`) nor `r43` (`RELEASE-4.19.6` + `release4.3`) has this commit yet.
  - **`xsa-history.tsv`:** Lists only `XSA-463` for `xen/arch/x86/hvm/save.c` (unrelated `stdvga` caching issue, later removed in `53b7246bdf`). No XSA covers this NULL dereference because it is dom0-only.
  - **Tracker (`/srv/qubes-lab/tracker`):** No advisory or issue mentions `hvm_save_one`, `hvm_save`, or `hvm_load` NULL dereference.
  - **Other tree (`r43`):** `xen/arch/x86/hvm/save.c` is byte-identical between `r43` and `r44` (`r43-delta.tsv`: 0 lines changed), so `r43` has the same defect.
- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/hvm/save.c:hvm_save_one`, `hvm_save`, and `hvm_load` returned the sibling functions in `save.c` (all checked: `hvm_save_size` uses `for_each_vcpu(d, v)` which safely stops at `d->vcpu[0] == NULL`; `_hvm_*` helpers only operate on `hvm_domain_context_t`) and HVM save/load callbacks (`viridian_save_domain_ctxt`, `hvm_save_cpu_xsave_states`, `hvm_load_cpu_xsave_states`, `vmce_load_vcpu_ctxt`, which are all invoked through `hvm_save`/`hvm_save_one`/`hvm_load`).
  - `xenidx.py query --tree r44 "dereferencing d->vcpu[0] in domctl without checking whether vCPU 0 has been created"` returned `domain_vcpu`, `alloc_dom0_vcpu0`, `choose_hwdom_vcpu`, `do_domctl`, and `arch_initialise_vcpu` (outside this chunk).
- **Ratings:**
  - `defect: medium` — Confirmed NULL pointer dereference in Xen hypervisor causing a host fatal page fault / panic in both `r44` and `r43` (fixed upstream in `811d4c7a283b`), kept `code-note` (not security) because dom0 is trusted.
  - `trigger under Qubes defaults: low` — Dom0-only (`XSM_PRIV`); normal Qubes domain startup (`libxl`) calls `XEN_DOMCTL_max_vcpus` before `xc_domain_hvm_getcontext`/`setcontext`, so triggering requires a concurrent dom0 caller (e.g., `xen-hvmctx`) racing domain creation before `max_vcpus`.
  - **Confidence:** `high` (directly confirmed by code inspection and upstream fix `811d4c7a283b` with host crash trace).

## Non-lead review summary for `monitor.c`, `vm_event.c`, and remaining `save.c` functions

- `xen/arch/x86/hvm/monitor.c` (12 functions) and `xen/arch/x86/hvm/vm_event.c` (2 functions): Every call site gates on `vm_event_is_enabled(v)` (`v->arch.vm_event != NULL`), which is allocated solely via dom0 `XEN_DOMCTL_vm_event_op` (`XSM_PRIV`). No memory-safety bugs were found in any of the 14 functions. `r44` matches upstream `HEAD` identically on both files; `r43` differs only by 5 lines in `monitor.c` (unconditional `altp2m_vcpu_idx()` guard and `XENMEM_access_r_pw` handling).
- Remaining 9 functions in `xen/arch/x86/hvm/save.c` (`arch_hvm_save`, `arch_hvm_check`, `arch_hvm_load`, `hvm_register_savevm`, `hvm_save_size`, `_hvm_init_entry`, `_hvm_write_entry`, `_hvm_check_entry`, `_hvm_read_entry`): All bounds checks in `_hvm_init_entry` (64-bit `size_t` promotion on `len + sizeof(*d)`), `_hvm_check_entry` (header and payload length checks before advancing `h->cur`), and `_hvm_read_entry` (`BUG_ON(d->length > dest_len)` satisfied by preceding `_hvm_check_entry`) were checked and no memory-safety bug was found.
