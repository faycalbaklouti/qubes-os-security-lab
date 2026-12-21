# Bug-Class Checklist — X43-0020 (`xen/arch/x86/hvm/hvm.c:4247-5460`, tree `r43`)

Scope note cross-check: `scope.tsv` describes `xen/arch/x86/hvm/hvm.c` as reached by every HVM or PVH qube. That description omits PV64 stub domains: `HYPERVISOR_hvm_op` (`xen/include/hypercall-defs.c:274`) dispatches `do_hvm_op` for PV64 callers as well, and dummy XSM (`XSM_TARGET` / `XSM_DM_PRIV`) permits a stub domain to invoke `HVMOP_set_param`, `HVMOP_get_param`, `HVMOP_get_mem_type`, and (when altp2m is configured) `HVMOP_altp2m` against its target HVM domain.

## a. Sizes, counts, and indices from a guest
- Checked `hvmop_set_param` (`4435`) and `hvmop_get_param` (`4545`): `a.index` (`uint32_t`) checked `< HVM_NR_PARAMS` (39) before calling `hvm_set_param` / `hvm_get_param`.
- Checked `hvm_set_param` (`4261-4412`): `HVM_PARAM_TIMER_MODE` checked `<= HVMPTM_one_missed_tick_pending` (`4268`); `HVM_PARAM_VIRIDIAN` masked against `HVMPV_feature_mask` and requires `HVMPV_base_freq` (`4272-4273`); `HVM_PARAM_TRIPLE_FAULT_REASON` checked `<= SHUTDOWN_MAX` (`4334`); `HVM_PARAM_NR_IOREQ_SERVER_PAGES` checked `1..64` (`4344-4345`); `HVM_PARAM_X87_FIP_WIDTH` checked `{0,4,8}` (`4367`); `HVM_PARAM_VM86_TSS` checked `value == (uint32_t)value` (`4377`); `HVM_PARAM_VM86_TSS_SIZED` checked `(value >> 32) >= sizeof(struct tss32)` (`4390`) and clamped to `sizeof(struct tss32) + 32 + 8192 + 1` (`4401-4405`).
- Checked `do_hvm_op` (`HVMOP_xentrace`, `5164-5166`): `tr.extra_bytes % sizeof(uint32_t)`, `tr.extra_bytes > sizeof(tr.extra)`, and `tr.event >> TRC_SUBCLS_SHIFT`.
- Checked `hvm_fast_singlestep` (`5253`): `p2midx >= MAX_ALTP2M`.
- Checked `do_altp2m_op` (`4601,4720,4732,4742,4754,4789-4796,4835,4848-4861`):
  - `HVMOP_altp2m_vcpu_enable_notify` (`4720,4732`) and `HVMOP_altp2m_vcpu_disable_notify` (`4742,4754`) check `vcpu_id >= d->max_vcpus` but do not check `d->vcpu[vcpu_id] == NULL`, and line `4754` reads `a.u.enable_notify.vcpu_id` instead of `a.u.disable_notify.vcpu_id`.
  - `HVMOP_altp2m_set_mem_access_multi` (`4601,4848-4861`) assigns the `long` continuation index returned by `p2m_set_mem_access_multi` (a `uint32_t` up to `UINT32_MAX`) to 32-bit signed `int rc`, sign-flipping indices `>= 0x80000000`.
  - `HVMOP_altp2m_set_suppress_ve_multi` (`4789-4792`) clamps `last_gfn` (a page frame number) against `max_phys_addr = (1UL << d->arch.cpuid->extd.maxphysaddr) - 1` (a physical byte address, 4096x too large; also 0 if `maxphysaddr == 0`).
- Leads: `X43-0020-04`, `X43-0020-05`, `X43-0020-06`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked `hvm_set_param` (`4259`), `hvm_allow_set_param` (`4226`), and `hvm_get_param` (`4506`): each executes `block_speculation()` before indexing `d->arch.hvm.params[index]`.
- Checked `do_altp2m_op` (`4900`, `HVMOP_altp2m_get_p2m_idx`): uses `domain_vcpu()`, which applies `array_index_nospec(vcpu_id, d->max_vcpus)` (`xen/include/xen/sched.h:1048`).
- Checked `do_altp2m_op` (`4732`, `4754`): `HVMOP_altp2m_vcpu_enable_notify` and `HVMOP_altp2m_vcpu_disable_notify` index `d->vcpu[a.u.enable_notify.vcpu_id]` directly without `array_index_nospec()`.
- Checked `hvmop_get_mem_type` (`5048`): `xsm_hvm_param` (`dummy.h:85,94`) uses `evaluate_nospec()`; no guest-indexed array access occurs inside `hvmop_get_mem_type`.
- Leads: `X43-0020-04`.

## c. Guest memory double fetch and guest handle copies
- Checked `hvmop_set_param` (`4432`), `hvmop_get_param` (`4542,4555`), `hvmop_get_mem_type` (`5041,5078`), `do_hvm_op` (`5130,5153,5161`): single `copy_from_guest` / `copy_to_guest`; `__copy_to_guest` is called only after `copy_from_guest` validated the exact handle and element count `1`.
- Checked `do_altp2m_op` (`4607,4672,4763,4800,4819,4858,4876,4907`): `__copy_to_guest` / `__copy_field_to_guest` only run after `copy_from_guest(&a, arg, 1)` validated `arg`.
- Checked `compat_altp2m_op` (`4977,5000,5019`): reads `struct compat_hvm_altp2m_op a` via `copy_from_guest(&a, arg, 1)` at `4977`, then on `default:` calls `do_altp2m_op(arg)` at `5000`, which performs a second `copy_from_guest(&a, arg, 1)` at `4607`. A concurrent 32-bit guest vCPU can change `arg->cmd` to `HVMOP_altp2m_set_mem_access_multi` between the two reads, bypassing 32-bit handle translation while `current->hcall_compat == true`.
- Leads: `X43-0020-07`.

## d. Locking, RCU, teardown races, and use-after-free
- Checked `hvmop_get_mem_type` (`5044,5061`): acquires `d` via `rcu_lock_domain_by_any_id(a.domid)` without checking `d->is_dying`, and calls `get_gfn_query_unlocked(d, a.pfn, &t)` (`locked = 0`, no `p2m_lock` or `p2m_read_lock`). Races with `hap_teardown` -> `p2m_teardown` -> `hap_free_p2m_page` -> `hap_free` -> `free_domheap_page` (freeing intermediate EPT/NPT tables back to global domheap while unlocked walk reads them) and with concurrent `p2m_pt_set_entry` superpage replacement on AMD NPT (`p2m-pt.c:874-906` non-atomic L2 reads).
- Checked `do_altp2m_op` (`4638,4649-4713`): acquires `d` via `rcu_lock_domain_by_any_id(a.domain)` without checking `d->is_dying`. Races with `hap_teardown` (`hap.c:588-591`), which clears `d->arch.altp2m_active` and runs `FREE_XENHEAP_PAGE(d->arch.altp2m_eptp)` / `FREE_XENHEAP_PAGE(d->arch.altp2m_visible_eptp)` without `altp2m_list_lock`.
- Checked `do_altp2m_op` (`HVMOP_altp2m_set_domain_state`, `4675-4713`): calls `domain_pause_except_self(d)` without acquiring `altp2m_list_lock(d)` or any serialization lock. When called concurrently from foreign callers (e.g., stubdom or external tool in `external`/`limited`/`mixed` mode), `domain_pause_except_self(d)` only pauses `d`, not the callers; `d->arch.altp2m_active` is also set to `true` (`4691`) before `p2m_init_altp2m_by_id(d, 0)` and `altp2m_vcpu_initialise(v)` run.
- Checked `hvm_set_param`:
  - `HVM_PARAM_IDENT_PT` (`4293-4303`): takes `domctl_lock_acquire()` and pauses `d` before updating CR3.
  - `HVM_PARAM_ACPI_IOPORTS_LOCATION` (`4323`): calls `pmtimer_change_ioport(d, value)` with no lock around reading `params[19]`, relocating two portio handlers, and storing `params[19]` (affects only `d`'s own PM timer ports).
  - `HVM_PARAM_ACPI_S_STATE` (`4315-4317`): calls `hvm_s3_suspend` / `hvm_s3_resume` (defined at `4077-4123`, outside chunk); `hvm_s3_resume` does not take `domain_lock(d)`, though `vcpu_reset` pauses each vCPU and Qubes stubdoms run with 1 vCPU.
  - `HVM_PARAM_NR_IOREQ_SERVER_PAGES` / `HVM_PARAM_IOREQ_PFN` / `HVM_PARAM_BUFIOREQ_PFN` (`4340-4364`): re-setting the same value passes `hvm_allow_set_param` (`4238`) and re-sets bits in `ioreq_gfn.mask` / `legacy_mask`; `ioreq_gfn.base` is fixed by libxl (`xg_dom_x86.c:707`) before the stubdom starts, so `hvm_free_ioreq_gfn` bit indices remain in-bounds (`0..7`).
- Leads: `X43-0020-01`, `X43-0020-02`, `X43-0020-03`.

## e. Reference counts
- Checked `rcu_lock_domain_by_any_id` / `rcu_unlock_domain` pairing in `hvmop_set_param` (`4438/4446`), `hvmop_get_param` (`4548/4561`), `do_altp2m_op` (`4638/4930`), `hvmop_get_mem_type` (`5044/5083`), and `do_hvm_op` (`HVMOP_pagetable_dying`, `5133/5145`): balanced on all paths.
- Checked `domain_pause` / `domain_unpause` (`4297/4301`), `domain_pause_except_self` / `domain_unpause_except_self` (`4686/4711`), and `vcpu_pause` / `vcpu_unpause` (`5212/5231`): balanced on all reachable paths.
- Checked `vmalloc` / `vfree` in `hvm_copy_context_and_params` (`5425/5446`): balanced on all exit paths.
- Checked `veinfo_pg` page refcount and `p2m->active_vcpus` refcount under concurrent `HVMOP_altp2m_set_domain_state` and `HVMOP_altp2m_vcpu_enable_notify`: unprotected against concurrent `set_domain_state` transitions (covered by `X43-0020-03`).
- Leads: `X43-0020-03`.

## f. Error paths leaving state half-updated
- Checked `hvm_set_param` (`4414-4420`): `d->arch.hvm.params[index]` is updated only if `!rc`; `HVM_PARAM_IDENT_PT` writes only after `domctl_lock_acquire()` succeeds; `HVM_PARAM_NR_IOREQ_SERVER_PAGES` and `HVM_PARAM_X87_FIP_WIDTH` validate before mutating state.
- Checked `do_altp2m_op` (`4690-4709`): `d->arch.altp2m_active` is set to `true` at `4691` before `p2m_init_altp2m_by_id(d, 0)` runs and only restored to `false` at `4709` if `rc != 0`, transiently exposing an uninitialized active state to concurrent callers (`X43-0020-03`).
- Checked `hvm_copy_context_and_params` (`5431-5440`): on error mid-loop, leaves previously copied params on `dst` (dom0-only and `!CONFIG_MEM_SHARING`).
- Leads: `X43-0020-03`.

## g. Hypercall continuations and preemption
- Checked `do_hvm_op` (`5190-5192`): converts `-ERESTART` into `hypercall_create_continuation(__HYPERVISOR_hvm_op, "lh", op, arg)`.
- Checked `hvm_set_param` (`HVM_PARAM_IDENT_PT`, `4292-4294`): returns `-ERESTART` on `domctl_lock` contention; stateless retry.
- Checked `do_altp2m_op` (`HVMOP_altp2m_set_suppress_ve_multi`, `4799-4801`): writes updated `a.u.suppress_ve_multi.first_gfn` back to guest on `(!rc || rc == -ERESTART)` before continuation; upper bound clamp at `4789` uses byte address instead of max GFN (`X43-0020-06`).
- Checked `do_altp2m_op` (`HVMOP_altp2m_set_mem_access_multi`, `4834-4861`): checks `opaque > nr` (`4835`), calls `p2m_set_mem_access_multi` with stride mask `0x3F`, but truncates `long` return value into `int rc` (`4601`), breaking continuation when `start >= 0x80000000` (`X43-0020-05`).
- Checked `compat_altp2m_op` (`5015-5023`): copies updated `opaque` from `nat.altp2m_op` back into 32-bit guest `arg` on `-ERESTART`.
- Checked loops in `hvm_set_param` (`4299`, `4350` bounded by `max_vcpus` and `<= 64`) and `do_altp2m_op` (`4697` bounded by `max_vcpus`): no unbounded unpreempted loops.
- Leads: `X43-0020-05`, `X43-0020-06`.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked `hvm_set_param` (`4380`, `4393`): `domain_crash(d)` only when `d == curr_d` (caller crashing itself on invalid VM86 TSS).
- Checked `do_altp2m_op` (`4926`), `compat_altp2m_op` (`5027`), `hvm_debug_op` (`5227`): `ASSERT_UNREACHABLE()` on `default:` arms excluded by earlier switches.
- Checked `hvm_toggle_singlestep` (`5238`) and `hvm_fast_singlestep` (`5248`): `ASSERT(atomic_read(&v->pause_count))`; callers hold vCPU paused.
- Checked `hvm_set_segment_register` (`5346-5412`): debug-only `ASSERT()` checks on caller-validated segment registers (`# CONFIG_DEBUG is not set` in Qubes `r43`), with safe `return` on invalid `seg` default (`5413`).
- Checked indirect `BUG_ON(!orig)` in `p2m_set_altp2m` (`xen/arch/x86/include/asm/p2m.h:905`) reachable via `HVMOP_altp2m_set_domain_state` racing `HVMOP_altp2m_switch_p2m` (`X43-0020-03`).
- Leads: `X43-0020-03`.

## i. Uninitialized data copied to a guest
- Checked `hvmop_get_param` (`4542,4555`), `do_altp2m_op` (`4607,4672,4763,4800,4819,4876,4907`), and `hvmop_get_mem_type` (`5041,5078`): all initialize the entire stack struct via `copy_from_guest` before updating output fields and copying back.
- Checked `do_hvm_op` (`HVMOP_get_time`, `5150-5154`): `xen_hvm_get_time_t` contains only `uint64_t now`, initialized by `NOW()`.
- Checked `compat_altp2m_op` (`5019-5021`): uses `__copy_field_to_guest` on the single initialized `opaque` field.
- Leads: none.

## j. 32-bit compat translation; PV vs HVM vs PVH; state of other vCPUs
- Checked 32-bit vs 64-bit ABI layouts in `xen/include/public/hvm/hvm_op.h` for `xen_hvm_param`, `xen_hvm_get_mem_type`, `xen_hvm_pagetable_dying`, `xen_hvm_get_time`, `xen_hvm_xentrace`, `xen_hvm_evtchn_upcall_vector`, and all union arms of `xen_hvm_altp2m_op` (only `set_mem_access_multi` carries guest handle pointers needing translation).
- Checked `compat_altp2m_op` (`4977,5000`): TOCTOU double-fetch bypasses 32-bit handle translation for `HVMOP_altp2m_set_mem_access_multi` (`X43-0020-07`).
- Checked PV vs HVM vs PVH paths: PV64 stubdoms reach `do_hvm_op` (`hypercall-defs.c:274`) and can invoke `HVMOP_set_param`, `HVMOP_get_param`, `HVMOP_get_mem_type` (`X43-0020-01`), and `HVMOP_altp2m` (`X43-0020-02`, `X43-0020-03`) targeting their HVM guest. `HVMOP_guest_request_vm_event` (`5174`) lacks an `is_hvm_domain` check but `monitor_guest_request()` checks `d->monitor.guest_request_enabled` (false unless enabled by dom0).
- Checked cross-vCPU state: `hvmop_get_mem_type` unlocked P2M walk races concurrent vCPU P2M updates on AMD NPT (`X43-0020-01`); `HVMOP_altp2m_set_domain_state` fails to serialize concurrent foreign vCPUs (`X43-0020-03`); `hvm_set_param(HVM_PARAM_IDENT_PT)` pauses `d`; `hvm_debug_op` pauses `v` (`v != curr` checked by caller).
- Leads: `X43-0020-01`, `X43-0020-02`, `X43-0020-03`, `X43-0020-07`.

## k. XSM checks
- Checked `hvm_set_param` -> `hvm_allow_set_param` (`4174`): `xsm_hvm_param(XSM_TARGET, d, HVMOP_set_param)` permits stubdoms on target `d`; `HVM_PARAM_ALTP2M` is blocked as `-EEXIST` (`4192`) and also gated by `xsm_hvm_param_altp2mhvm(XSM_PRIV, d)` (`4326`).
- Checked `hvm_allow_get_param` (`4455`): `xsm_hvm_param(XSM_TARGET, d, HVMOP_get_param)` plus explicit guest-readable allowlist.
- Checked `hvmop_get_mem_type` (`5048`): `xsm_hvm_param(XSM_TARGET, d, HVMOP_get_mem_type)` permits stubdoms on target `d` (`X43-0020-01`).
- Checked `do_altp2m_op` (`4665`): `xsm_hvm_altp2mhvm_op(XSM_OTHER, d, mode, a.cmd)` (`dummy.h:572-584`) grants `XSM_DM_PRIV` (stubdoms and dom0) for `external` and `limited` modes and `XSM_TARGET` for `mixed` mode and `limited`/`enable_notify` (`X43-0020-02`, `X43-0020-03`, `X43-0020-04`, `X43-0020-05`, `X43-0020-06`, `X43-0020-07`).
- Checked `do_hvm_op` (`HVMOP_pagetable_dying`, `5138-5141`): requires `d == current->domain`, `paging_mode_shadow(d)` (disabled), and `xsm_hvm_param(XSM_TARGET)`.
- Checked `hvm_debug_op`, `hvm_toggle_singlestep`, `hvm_fast_singlestep`, `hvm_copy_context_and_params`: gated by `XSM_PRIV` domctls or `!CONFIG_MEM_SHARING`.
- Leads: `X43-0020-01`, `X43-0020-02`, `X43-0020-03`, `X43-0020-04`, `X43-0020-05`, `X43-0020-06`, `X43-0020-07`.

## l. Chunk XSA history
- Reviewed the 29 XSAs listed in `xsa-history.tsv` for `xen/arch/x86/hvm/hvm.c` and checked commits touching `4247-5460` and related helpers:
  - `XSA-27` (`24ff9723e039`) and `XSA-89` (`0fe53c4f279e`, batching/preemption in HVM ops): preemption was added to `p2m_set_mem_access_multi` and `p2m_set_suppress_ve_multi`, but `do_altp2m_op` truncates `long` continuation progress into signed `int rc` (`X43-0020-05`) and over-bounds `last_gfn` with a byte address (`X43-0020-06`).
  - `XSA-35` (`3fc87c0c65f8`, disallow guest `HVM_PARAM_NESTEDHVM`): `HVM_PARAM_NESTEDHVM` is deprecated (`-EINVAL` at `4203`); all remaining guest-writable params in `hvm_allow_set_param` and `hvm_set_param` were checked.
  - `XSA-92` (`83bb5eb4d340`, `HVMOP_set_mem_type`): `set_mem_type` moved to `dm.c` using locked `get_gfn_unshare`, whereas `hvmop_get_mem_type` (`5061`) remained in `hvm.c` using unlocked `get_gfn_query_unlocked` (`X43-0020-01`).
  - `XSA-116` (`d3c151fd3a43`, UAF during domain destruction) and `XSA-410` (`1df52a270225`, keep root P2M table in `p2m_teardown`): incomplete against unlocked `get_gfn_query_unlocked` in `hvmop_get_mem_type` (`X43-0020-01`) and missing `d->is_dying` check in `do_altp2m_op` against `hap_teardown` freeing `altp2m_eptp` (`X43-0020-02`).
  - `XSA-166` (`b452430a4cdf`, double-fetch of guest memory): same bug class recurs in `compat_altp2m_op` (`4977,5000` -> `do_altp2m_op:4607`) (`X43-0020-07`).
  - `XSA-191`, `XSA-192`, `XSA-273`, `XSA-305` (segment register / task switch validation): checked `hvm_get_segment_register` (`5267-5334`) and `hvm_set_segment_register` (`5336-5417`); no regression found.
- Leads: `X43-0020-01`, `X43-0020-02`, `X43-0020-05`, `X43-0020-06`, `X43-0020-07`.
