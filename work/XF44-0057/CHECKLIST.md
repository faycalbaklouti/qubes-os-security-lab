# Bug-Class Checklist — Chunk X44-0057 (`xen/arch/x86/hvm/vmx/vmcs.c:1460-2207`)

Tree: `r44` (`xen/arch/x86/hvm/vmx/vmcs.c`, lines 1460–2207, 25 functions).

## Scope Note Cross-Check (`scope.tsv`)
`scope.tsv` lists `vmcs.c` as class `G` reached by HVM/PVH qubes (with nested virtualization and vPMU off by default). Code inspection shows two additional domain types in the threat model also reach lines 1460–2207:
- PV64 stub domains reach `vmx_domain_enable_pml` (1714), `vmx_vcpu_enable_pml` (1657), `vmx_vcpu_disable_pml` (1681, OOM unwind), `vmx_domain_flush_pml_buffers` (1764), `vmx_domain_update_eptp` (1788), and `vmx_vcpu_update_eptp` (1777) via `XEN_DMOP_track_dirty_vram` (`dm.c:447` -> `hap.c:54`).
- Driver domains with PCI passthrough (`has_arch_pdevs`) additionally execute the non-snoop cache-eviction path in `vmx_do_resume` (1886–1892).

## Per-Class Audit

### a. Sizes, counts, and indices from a guest
- Checked `vmx_add_msr` (1461–1571) and `vmx_del_msr` (1573–1636): `total == PAGE_SIZE / sizeof(*ent)` caps entries at 256 (within the Intel SDM >=512 minimum); `end - ent` and `end - ent - 1` stay non-negative; `memmove` stays within the 4096-byte page. Note: line 1532 (`ent < end`) and line 1611 (`ent == end`) check against `start + total` rather than `start + subend` on `VMX_MSR_GUEST`, reading `start[msr_save_count].index` (the first `VMX_MSR_GUEST_LOADONLY` entry) when `msr_save_count < msr_load_count`; all call sites pass hardcoded MSR indices from disjoint sets (`{0x48, 0x38f, 0x570, LBR}` vs `{0x10b, 0xc0000080}`), so no runtime collision or count underflow occurs.
- Checked `vmx_set_eoi_exit_bitmap` (1638–1643) and `vmx_clear_eoi_exit_bitmap` (1645–1650): `u8 vector` (0–255) matches `X86_IDT_VECTORS` (256), and `vector / BITS_PER_LONG` (0–3) fits `unsigned long eoi_exitmap_changed`.
- Checked `vmcs_dump_vcpu` (2104–2110): `n = vmr32(CR3_TARGET_COUNT)` is fixed at `0` by `construct_vmcs` (`vmcs.c:1278`) and never set non-zero (`vvmx.c:2323` also masks `VMX_MISC_CR3_TARGET`).
- Checked `vmx_vcpu_enable_pml` (1669): `NR_PML_ENTRIES - 1` (511) matches `struct page_info` 512x8B PML buffer.
- Checked `build_assertions` (2183–2197): compile-time `BUILD_BUG_ON` checks on `struct vmx_msr_bitmap` layout.
- Leads produced: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked `vmx_set_eoi_exit_bitmap` / `vmx_clear_eoi_exit_bitmap` (1638–1650): `vector` is `u8` (0–255) indexing a 256-bit bitmap (`DECLARE_BITMAP(..., X86_IDT_VECTORS)`), so every representable `u8` value is in bounds with no speculative OOB window.
- Checked `vmx_add_msr` / `vmx_del_msr` (1461–1636): `msr` is matched by binary search on value, not used as an array index, and callers pass fixed MSR constants.
- Checked remaining functions (1652–2197): no guest-controlled array indices.
- Leads produced: none.

### c. Guest memory double fetch and `copy_*_guest` / `guest_handle_okay`
- Audited all 25 functions (1460–2207): none access guest memory or accept guest handles.
- Leads produced: none.

### d. Locking, lock order, RCU, teardown races, and use-after-free
- Checked `vmx_domain_flush_pml_buffers` (1764–1775) with `ept_flush_pml_buffers` (`p2m-ept.c:1371–1377`), `ept_vcpu_flush_pml_buffer` (`p2m-ept.c:1379–1442`), `ept_enable_hardware_log_dirty` (`p2m-ept.c:1353–1360`), `ept_disable_hardware_log_dirty` (`p2m-ept.c:1362–1369`), `vmx_domain_enable_pml` (1714–1737), `vmx_domain_disable_pml` (1745–1758), and `vmx_domain_update_eptp` (1788–1799): found AB-BA lock inversion (`vmcs_lock(v)` -> `p2m_lock(hostp2m)` vs `p2m_lock(hostp2m)` -> `vmcs_lock(v)`) and unlocked check of `VMX_DOMAIN_PML_ENABLED` against `vmx_domain_disable_pml` (`vmcs.c:1754–1757`).
- Checked `vmx_del_msr` (1614–1616): `memmove` runs before `vmx_vmcs_enter(v)`, but all callers (`vmx.c:861, 1945–1946, 2677–2678`) already hold `vmx_vmcs_enter(v)` or `vcpu_pause(v)` under domctl.
- Checked `vmx_set_eoi_exit_bitmap` / `vmx_clear_eoi_exit_bitmap` (1638–1650): atomic bitop ordering pairs with `clear_bit` before read in `vmx_sync_exit_bitmap` (`intr.c:218–221`).
- Checked `vmx_do_resume` (1866–1927): `v == current` and `v->is_running` prevent concurrent foreign `vmx_vmcs_enter(v)`; `active_cpu` is read once into a local `int cpu` before `cpu != -1` check.
- Checked `vmcs_dump` (2123–2154): holds `rcu_read_lock(&domlist_read_lock)` across domain/vCPU traversal before calling `vmcs_dump_vcpu(v)`.
- Leads produced: `LEAD X44-0057-01`.

### e. Reference counts and page allocation/free lifecycles
- Audited all 25 functions: no `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, or grant refcount manipulation occurs in this chunk.
- Verified page ownership and error frees in `vmx_add_msr` (1506, freed at `vmx_destroy_vmcs:1831–1832`), `vmx_vcpu_enable_pml` / `vmx_vcpu_disable_pml` (1662, 1697, error unwind at 1732–1736 and `vmx_vcpu_destroy` at `vmx.c:694`), and `vmx_create_vmcs` / `vmx_destroy_vmcs` (1806–1834; `hvm_vcpu_initialise` at `hvm.c:1631–1632` skips `vcpu_destroy` on init failure so no double free occurs).
- Leads produced: none.

### f. Error paths leaving state half-updated
- Checked `vmx_add_msr` (1502–1540): `-ENOMEM` leaves `*ptr == NULL` and VMCS fields untouched; `-ENOSPC` returns before mutating entries or counts.
- Checked `vmx_vcpu_enable_pml` (1662–1664): `-ENOMEM` returns before touching VMCS or `secondary_exec_control`.
- Checked `vmx_domain_enable_pml` (1724–1736): rolls back PML on every already-enabled vCPU via `vmx_vcpu_disable_pml` and leaves `VMX_DOMAIN_PML_ENABLED` clear.
- Checked `vmx_create_vmcs` (1806–1818): calls `vmx_destroy_vmcs(v)` if `construct_vmcs` fails.
- Checked `vmx_vmcs_init` (2165–2178): clears `X86_FEATURE_VMX` and zeroes `vmx_caps` if `_vmx_cpu_up(true)` fails.
- Leads produced: none.

### g. Hypercall continuations and preemption
- No hypercall continuations exist in this chunk.
- Checked all loops: `for_each_vcpu` in PML/EPTP helpers (1724, 1733, 1754, 1773, 1795) is bounded by dom0-configured `d->max_vcpus`; `locate_msr_entry` binary search is bounded by <=256 entries; `vmcs_dump` (2132–2149, dom0-only) invokes `process_pending_softirqs()` per vCPU; `vmcs_dump_vcpu` CR3 target loop (2104–2110) has `n == 0`.
- Leads produced: none.

### h. `ASSERT()`-only checks and guest-reachable `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()`
- Checked `ASSERT(v == current || !vcpu_runnable(v))` (1469, 1580): callers enforce `v == current`, `vmx_vmcs_enter(v)`, or `vcpu_pause(v)`.
- Checked `ASSERT_UNREACHABLE()` (1495, 1601): guarded by `return -EINVAL;` and compile-time enum arguments.
- Checked `ASSERT(atomic_read(&d->pause_count))` (1719, 1749, 1768, 1793): all callers invoke `domain_pause(d)` beforehand.
- Checked `ept_vcpu_flush_pml_buffer` (`p2m-ept.c:1387`, callee of `vmx_domain_flush_pml_buffers`): `ASSERT(vmx_vcpu_pml_enabled(v))` is absent in release builds and reachable in debug builds under the `LEAD X44-0057-01` race with `vmx_domain_disable_pml`.
- Checked `vmx_vmentry_failure` (1849): calls `domain_crash(curr->domain)` (affects only the failing domain). `vmr()` (1933) uses `vmread_safe` instead of `BUG()`-inducing `__vmread`.
- Leads produced: `LEAD X44-0057-01` (debug `ASSERT` consequence under same missing-lock defect).

### i. Uninitialised data copied to a guest
- Audited all 25 functions: none copy data to guest memory. `vmx_add_msr` (1544–1545, 1564) initializes all 16 bytes of `struct vmx_msr_entry` (`index`, `mbz = 0`, `data`). `vmcs_dump_vcpu` and `vmcs_dump` log only to the hypervisor console.
- Leads produced: none.

### j. 32-bit compat translation, PV/HVM/PVH differences, and cross-vCPU state
- No 32-bit compat code (`CONFIG_PV32` disabled in Qubes).
- Checked cross-domain PV64 stubdom -> HVM vCPU paths (`XEN_DMOP_track_dirty_vram` -> `vmx_domain_enable_pml` / `vmx_domain_flush_pml_buffers` / `vmx_domain_update_eptp`): because `v != current`, `vmx_vmcs_enter(v)` takes `v->arch.hvm.vmx.vmcs_lock`, which triggers `LEAD X44-0057-01` (whereas self-flushes on `EXIT_REASON_PML_FULL` have `v == current` and take no `vmcs_lock`).
- Checked PVH/HVM and passthrough driver-domain paths in `vmx_do_resume` (1866–1927): `has_arch_pdevs` cache-eviction path guarded by `!iommu_snoop && !cpu_has_wbinvd_exiting` and `cpu != -1`.
- Leads produced: `LEAD X44-0057-01`.

### k. XSM checks for stub domains and driver domains
- Checked hypercall entry points reaching this chunk: `xsm_dm_op` (`dummy.h:712–716`, `XSM_DM_PRIV`) allows a stubdom to target its own HVM domain for `XEN_DMOP_track_dirty_vram`; `XEN_DOMCTL_SHADOW_OP_*`, `XEN_DOMCTL_max_vcpus`, `XEN_DOMCTL_setdebugging`, `XEN_DOMCTL_vmtrace_op`, and `XEN_SYSCTL_debug_keys` require `XSM_PRIV` (dom0 only under Qubes dummy XSM).
- Leads produced: none.

### l. Chunk XSA history (`XSA-60, 156, 267, 273, 304, 348, 407, 455`)
- Inspected all 8 commits in `/srv/qubes-lab/repos/xen`:
  - `XSA-60` (`c13b0d65dded`), `XSA-156` (`573279cde1c4`), `XSA-267` (`488efc29e4e9`), `XSA-304` (`59e89cdabc71`), `XSA-407` (`53a570b28569`), `XSA-455` (`c62673c4334b`) modified `construct_vmcs` / `parse_ept_param` / `vmx_init_vmcs_config` (outside lines 1460–2207).
  - `XSA-273` (`3bd36952dab6`) added `vmx_add_msr(v, MSR_FLUSH_CMD, FLUSH_CMD_L1D, VMX_MSR_GUEST_LOADONLY)` in `construct_vmcs`; verified guest MSR operations cannot overwrite or remove `MSR_FLUSH_CMD` via `vmx_add_msr` / `vmx_del_msr` (disjoint MSR index sets; `msr.c:131,508` intercepts `MSR_FLUSH_CMD`).
  - `XSA-348` (`e6ebd394385d`) changed `vmx_do_resume(struct vcpu *v)` to `vmx_do_resume(void)` (`vmcs.c:1866`); verified `vmx_do_resume` is only wired into `vmx_ctxt_switch.tail` (`vmx.c:580`) with no direct callers remaining.
- Leads produced: none.
