# Findings — Chunk X44-0109 (`r44`)

## LEAD X44-0109-01 | xen/arch/x86/include/asm/shadow.h:208 | pv_l1tf_check_pte returns true after domain_crash() under !CONFIG_SHADOW_PAGING, causing infinite hypercall continuation loop in foreign callers

### Entry points and call chains

Three foreign-domain (`current->domain != d`) hypercall paths reach `pv_l1tf_check_pte()` on a PV domain `d` and convert its `true` return value into a hypercall continuation on `current`:

1. **`__HYPERVISOR_mmuext_op` (`MMUEXT_PIN_L[1-4]_TABLE`)**:
   - `do_mmuext_op()` (`xen/arch/x86/mm.c:3495,3548-3585`) calls `get_page_type_preemptible(page, type)` (`mm.c:3580`)
   - -> `_get_page_type()` (`mm.c:3124`) -> `validate_page()` (`mm.c:2619-2633`)
   - -> `promote_l1_table()` (`mm.c:1330`) / `promote_l2_table()` (`mm.c:1436`) / `promote_l3_table()` (`mm.c:1574`) / `promote_l4_table()` (`mm.c:1776`)
   - -> `pv_l1tf_check_l[1-4]e()` (`xen/arch/x86/include/asm/shadow.h:220-238`)
   - -> `pv_l1tf_check_pte(d, level, pte)` (`xen/arch/x86/include/asm/shadow.h:183-218`)
   - On `true`: `promote_l*_table()` returns `-EINTR` (or `-ERESTART` when `i > 0` in L2/L3/L4); `do_mmuext_op()` converts `-EINTR` to `-ERESTART` (`mm.c:3583-3584`) and calls `hypercall_create_continuation(__HYPERVISOR_mmuext_op, ...)` (`mm.c:3945-3947`).

2. **`__HYPERVISOR_domctl` (`XEN_DOMCTL_setvcpucontext`)**:
   - `do_domctl()` (`xen/common/domctl.c:602-652`) calls `arch_set_info_guest(v, c)` (`domctl.c:645`)
   - -> `get_page_type_preemptible(cr3_page, PGT_root_page_table)` (`xen/arch/x86/domain.c:1519,1553`)
   - -> `_get_page_type()` -> `validate_page()` -> `promote_l4/l3/l2/l1_table()` -> `pv_l1tf_check_l[1-4]e()` -> `pv_l1tf_check_pte()`
   - On `true`: `arch_set_info_guest()` converts `-EINTR` to `-ERESTART` (`domain.c:1524-1525, 1556-1557`); `do_domctl()` calls `hypercall_create_continuation(__HYPERVISOR_domctl, "h", u_domctl)` (`common/domctl.c:649-651`).

3. **`__HYPERVISOR_mmu_update` (foreign `pt_owner` via `foreigndom >> 16`)**:
   - `do_mmu_update()` (`xen/arch/x86/mm.c:4037-4265`) resolves `pt_owner` (`mm.c:4037-4048`) and calls `mod_l[1-4]_entry()` (`mm.c:4142,4149,4158,4167`)
   - -> `pv_l1tf_check_l[1-4]e()` (`mm.c:2247,2311,2374,2436`) -> `pv_l1tf_check_pte()`
   - On `true`: `mod_l[1-4]_entry()` returns `-ERESTART` directly; `do_mmu_update()` calls `hypercall_create_continuation(__HYPERVISOR_mmu_update, ...)` (`mm.c:4261-4264`).

(Note: when `current->domain == d`, `domain_crash(d)` pauses `current`, so the self-triggered continuation does not re-execute.)

### What is controlled and what goes wrong

In `xen/arch/x86/include/asm/shadow.h:183-218`:

```c
static inline bool pv_l1tf_check_pte(struct domain *d, unsigned int level,
                                     intpte_t pte)
{
    ASSERT(is_pv_domain(d));
    ASSERT(!(pte & _PAGE_PRESENT));

    if ( d->arch.pv.check_l1tf && !paging_mode_sh_forced(d) &&
         (((level > 1) && (pte & _PAGE_PSE)) || !is_l1tf_safe_maddr(pte)) )
    {
#ifdef CONFIG_SHADOW_PAGING
        struct tasklet *t = &d->arch.paging.shadow.pv_l1tf_tasklet;

        printk(XENLOG_G_WARNING
               "d%d L1TF-vulnerable L%ue %016"PRIx64" - Shadowing\n",
               d->domain_id, level, pte);
        smp_rmb();
        if ( !tasklet_is_scheduled(t) )
            tasklet_schedule(t);
#else
        printk(XENLOG_G_ERR
               "d%d L1TF-vulnerable L%ue %016"PRIx64" - Crashing\n",
               d->domain_id, level, pte);
        domain_crash(d);
#endif
        return true;
    }

    return false;
}
```

When `CONFIG_SHADOW_PAGING` is disabled (as in Qubes OS `r44` and `r43`), `PG_SH_forced` is defined as `0` (`xen/arch/x86/include/asm/paging.h:34`), so `!paging_mode_sh_forced(d)` is unconditionally `true`. When a non-present PTE in PV domain `d` fails the L1TF check (either `(level > 1) && (pte & _PAGE_PSE)`, or `0 < (pte & l1tf_addr_mask) < l1tf_safe_maddr`) and `d->arch.pv.check_l1tf` is `true`:

1. `pv_l1tf_check_pte()` calls `domain_crash(d)` (`shadow.h:212`) and returns `true` (`shadow.h:214`), which is the same return value used under `CONFIG_SHADOW_PAGING` to tell callers to restart the hypercall while `pv_l1tf_tasklet` enables `PG_SH_forced`.
2. `domain_crash(d)` -> `domain_shutdown(d, SHUTDOWN_crash)` (`xen/common/domain.c:1377-1425`) sets `d->is_shutting_down = 1` and pauses `d`'s vCPUs, but does **not** set `d->is_dying`, does **not** clear `d->arch.pv.check_l1tf`, and does **not** pause `current` when `current->domain != d`.
3. Every caller in `mm.c` and `domain.c` translates `true` into `-EINTR` / `-ERESTART` and schedules a hypercall continuation on `current` (`dom0`).
4. On the continuation re-entry, `rcu_lock_domain_by_id()` / `get_pg_owner()` still succeeds because `d->is_dying` is still `DOMDYING_alive`. `pv_l1tf_check_pte()` re-checks the exact same PTE, finds `d->arch.pv.check_l1tf == true` and `!paging_mode_sh_forced(d) == true`, calls `domain_crash(d)` (now a no-op since `d->is_shutting_down` is already 1), and returns `true` again.

Consequences:
- **Infinite hypercall continuation livelock in the foreign caller (dom0 vCPU hangs at 100% CPU in kernel/hypervisor mode, never returning from the hypercall)** (`shown` — proved by `shadow.h:189-214`, `paging.h:34`, `mm.c:1330,1436,1574,1776,2247,2311,2374,2436,3583-3584,3945-3947,4261-4264`, `domain.c:1524-1525,1556-1557`, `common/domctl.c:649-651`, `common/domain.c:1361-1425`).
- **Repeated `domctl_lock` acquisition/release and `domain_pause`/`domain_unpause` churn on the `XEN_DOMCTL_setvcpucontext` path, preventing clean completion of the toolstack operation** (`shown` — `common/domctl.c:644-652`).
- **Unrecoverable hang of dom0 toolstack operation (e.g., PV domain restore/migration `xg_sr_restore_x86_pv.c:92-121,359`, PV page offlining `xg_offline_page.c:667-687`, or PV domain creation/pinning on an untrusted image) until host reboot or external destruction of `d`** (`inferred`).

### Preconditions under Qubes defaults

- **Build config**: `CONFIG_PV=y` and `# CONFIG_SHADOW_PAGING is not set` — **active by default** in Qubes OS (`qubes-vmm-xen/config:22,28`, both `r44` and `r43`).
- **Host CPU / `pv-l1tf`**: `d->arch.pv.check_l1tf` is `true` for non-hwdom PV domains when `opt_pv_l1tf_domu != 0`, which defaults to `!pv_shim && cpu_has_bug_l1tf` (`xen/arch/x86/spec_ctrl.c:2174-2175`). Active by default on L1TF-vulnerable Intel Family 6 CPUs without `RDCL_NO` (Penryn through Kaby Lake / Coffee Lake pre-stepping-C/D) or when `pv-l1tf=domu=1` is passed. Not active on AMD CPUs or `RDCL_NO` Intel CPUs unless `pv-l1tf=domu=1` is explicitly set.
- **XSM**: Dummy XSM (`# CONFIG_XSM is not set`). A PV stubdom cannot target another PV domain (`xsm_mmuext_op` / `xsm_mmu_update` use `XSM_TARGET`, and a stubdom's target is an HVM domain rejected by `is_pv_domain(pg_owner)` at `mm.c:3498` and `paging_mode_refcounts(pt_owner)` at `mm.c:4087`). Thus **dom0** (`XSM_PRIV` / control domain) must be the caller executing a foreign `MMUEXT_PIN_L*_TABLE`, `XEN_DOMCTL_setvcpucontext`, or foreign `do_mmu_update` against a PV domain `d`.
- **Untrusted trigger gap under Qubes defaults**: Under Qubes OS defaults, AppVMs run in PVH mode (`qubes-core-admin/qubes/vm/qubesvm.py:261-269`), while HVM device models run as PV64 Linux stub domains whose kernel/initrd come from dom0 (`/usr/libexec/xen/boot/qemu-stubdom-linux-*`, `templates/libvirt/xen.xml:223-224`). Qubes's stubdom suspend/resume patch (`0610-libxl-Properly-suspend-stubdomains.patch`) calls `domain_resume_raw()` -> `xg_resume.c:78` (`xc_vcpu_setcontext`), but on an already-initialized vCPU 0 `arch_set_info_guest()` exits early at `if ( v->is_initialised ) goto out;` (`xen/arch/x86/domain.c:1430`) without re-validating `cr3_page`. What could **not** be established is any default Qubes OS dom0 workflow that invokes `MMUEXT_PIN_L*_TABLE`, foreign `do_mmu_update`, or `XEN_DOMCTL_setvcpucontext` on an uninitialized vCPU of a PV domain whose page-table pages contain untrusted guest-controlled bytes after the stubdom has started (save/restore migration of PV guests via `xg_sr_restore_x86_pv.c` is not part of standard Qubes defaults, and `xg_offline_page.c` is only invoked for host ECC page offlining).

### Decisive observation for a lab test

On a Xen host built with `CONFIG_PV=y` and `# CONFIG_SHADOW_PAGING is not set` (stock Qubes Xen) booted on an L1TF-vulnerable Intel CPU (or with `pv-l1tf=domu=1` on any CPU):
- Create a paused PV64 domU `d` containing a page filled with a non-present L1TF-unsafe PTE (e.g., `0x2000` — bit 0 clear, `0 < maddr < l1tf_safe_maddr`).
- From dom0, invoke a single `xc_mmuext_op(MMUEXT_PIN_L1_TABLE)` (or `xc_vcpu_setcontext` referencing an L4->L3->L2->L1 chain containing that entry) targeting `d`.
- Observe:
  1. `xl dmesg` logs `d<id> L1TF-vulnerable L1e 0000000000002000 - Crashing` (repeatedly, subject to `XENLOG_G_ERR` ratelimiting) and `Domain <id> reported crashed by domain 0`.
  2. Domain `d` enters crashed (`---s--` / `-----c`) state while the dom0 process executing the hypercall **never returns** and pins one dom0 vCPU at 100% CPU in an infinite hypercall continuation loop until `d` is externally destroyed from another shell (`xl destroy <id>`).

### Duplicate search

- **Newest upstream tree (`aws:/srv/qubes-lab/repos/xen`, `QubesOS/xen` `dev-qubes` at `119f9b8f47`)**: `git log -L 183,218:xen/arch/x86/include/asm/shadow.h` shows `pv_l1tf_check_pte()` has had only two commits: original introduction in XSA-273 (`06e8b622d3f3`, 2018-07-23) and field rename `pv_domain` -> `pv` (`091fcec52b42`, 2018-08-28). **Not fixed upstream.**
- **`xsa-history.tsv`**: `xen/arch/x86/include/asm/shadow.h` lists `XSA-273, XSA-280, XSA-409, XSA-438`; XSA-273 (`06e8b622d3f3`) introduced the buggy `#else` branch.
- **Tracker grep (`/srv/qubes-lab/tracker`)**: grep for `pv_l1tf` returned zero existing advisories or bug reports for this livelock. `work/XEN-CPU-SIDECHAN-EVAL-20261217/ANALYSIS.md:85` only noted that `!CONFIG_SHADOW_PAGING` crashes PV domUs on L1TF-unsafe PTEs and did not identify the foreign-caller continuation livelock.

### Comparison with `r43`

`diff -u trees/r43/xen/arch/x86/include/asm/shadow.h trees/r44/xen/arch/x86/include/asm/shadow.h` shows only a parameter-name change in `shadow_track_dirty_vram` (`first_pfn` -> `begin_pfn` at line 66). `pv_l1tf_check_pte()` and `r43/xen/.config` (`# CONFIG_SHADOW_PAGING is not set`) are **identical** in `r43` (Qubes OS 4.3, Xen 4.19.6-9).

### Variants

- **`xenidx.py similar r44:xen/arch/x86/include/asm/shadow.h:pv_l1tf_check_pte -k 15`**:
  - Hits 2–7 (`pv_l1tf_check_l[1-4]e`, `is_l1tf_safe_maddr`, `pv_l1tf_domain_init`): thin wrappers / helpers around `pv_l1tf_check_pte`.
  - Hit 8 (`xen/arch/x86/pv/mm.c:pv_map_ldt_shadow_page`): operates only on `current`, returns `false` (no continuation loop).
  - Hits 9–15 (`safe_write_pte`, `l1tf_calculations`, `virt_to_xen_l1e`, `toggle_guest_pt`, `perdomain_l1e_needs_freeing`, `parse_pv_l1tf`, `shadow/none.c:_invlpg`): no continuation/crash loop.
- **`xenidx.py query --tree r44 "domain_crash then return ERESTART or EINTR hypercall continuation" -k 15`** + grep of `domain_crash(` near `ERESTART`/`EINTR`/`return true`:
  - `xen/common/domain.c:domain_soft_reset`: calls `domain_crash(d)` only on non-zero `rc` from `arch_domain_soft_reset` and returns `rc` (does not return `-ERESTART`).
  - `xen/arch/x86/mm/altp2m.c:310`: crashes `current->domain` during EPT violation, not a foreign continuation.
  - `xen/arch/x86/hvm/vmx/vmx.c:vmx_handle_xrstors`, `xen/arch/x86/hvm/svm/svm.c:svm_crash_or_fault`, `xen/arch/x86/hvm/io.c:139`: crash `current->domain` without foreign continuation.
  - **Related variant found in `xen/arch/x86/mm/shadow/common.c:2653-2676` (`pv_l1tf_tasklet`, `#ifdef CONFIG_SHADOW_PAGING`, not built in Qubes)**: if `shadow_one_bit_enable(d, PG_SH_forced)` fails (e.g., OOM), `pv_l1tf_tasklet` calls `domain_crash(d)` without setting `PG_SH_forced` or clearing `d->arch.pv.check_l1tf`, producing the same infinite continuation loop for a foreign caller waiting on `pv_l1tf_check_pte()`.

### Optional features, modes, and parameters

| Feature / parameter | Qubes default | Source | Guest-changeable? |
|---|---|---|---|
| `CONFIG_SHADOW_PAGING` | Off (`# CONFIG_SHADOW_PAGING is not set`) | `qubes-vmm-xen/config:28` (both `r44` and `r43`) | No (compile-time) |
| `CONFIG_PV` | On (`CONFIG_PV=y`) | `qubes-vmm-xen/config:22` | No (compile-time) |
| `pv-l1tf` (`opt_pv_l1tf_domu`) | On (`1`) on L1TF-vulnerable Intel CPUs (`!RDCL_NO`), Off (`0`) on AMD / `RDCL_NO` Intel; not overridden in `CONFIG_CMDLINE` (`"ept=exec-sp spec-ctrl=unpriv-mmio"`) | `xen/arch/x86/spec_ctrl.c:2174-2175`, `qubes-vmm-xen/config:105` | No (boot-time `__ro_after_init`) |
| `virt_mode` (AppVMs) | `pvh` (HVM if PCI attached) | `qubes-core-admin/qubes/vm/qubesvm.py:261-269` | No (dom0 property) |
| HVM Linux stubdom (`linux-stubdom`) | On (`True`), PV64 domain booted from dom0 `/usr/libexec/xen/boot/qemu-stubdom-linux-*` | `qubes-core-admin/templates/libvirt/xen.xml:196-224` | No (dom0 template/libxl) |
| XSM (`CONFIG_XSM`) | Off (dummy policy) | `r44/xen/.config` (`# CONFIG_XSM is not set`) | No (compile-time) |

### Ratings

- **`defect: high`** — Unconditional logic error in the `#else /* !CONFIG_SHADOW_PAGING */` path of `pv_l1tf_check_pte()`: it crashes `d` and returns `true` (retry), which every caller turns into an infinite hypercall continuation loop whenever `current->domain != d`.
- **`trigger under Qubes defaults: low`** — Triggering the infinite loop requires dom0 (`current->domain != d`) to issue a foreign `MMUEXT_PIN_L*_TABLE`, foreign `do_mmu_update`, or uninitialized-vCPU `XEN_DOMCTL_setvcpucontext` against a PV domain whose page tables contain an L1TF-unsafe non-present PTE on an L1TF-vulnerable Intel CPU. Under Qubes defaults, AppVMs are PVH, PV64 stubdoms are built from trusted dom0 kernels without untrusted save/restore streams, and stubdom suspend/resume (`0610-libxl-Properly-suspend-stubdomains.patch`) hits `v->is_initialised` early-exit in `arch_set_info_guest()`. It becomes immediately triggerable if dom0 restores/migrates a PV guest checkpoint, boots a user-configured PV qube with guest-controlled kernel/page tables, or runs `xg_offline_page` re-pinning on a PV domain.
