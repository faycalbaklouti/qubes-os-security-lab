# Bug-Class Checklist — Chunk X44-0038 (`xen/arch/x86/hvm/hvm.c:4457-5464`, tree `r44`)

## Reachability Note Check vs `scope.tsv`
- `scope.tsv` lists `xen/arch/x86/hvm/hvm.c` as class `G` with note: *"HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default"*.
- Checked against `xen/include/hypercall-defs.c:272` (`hvm_op do do do do do`) and `xen/include/xsm/dummy.h:84-95,548-580`:
  - `do_hvm_op` (`hvm.c:5081`) is also registered in the PV64 hypercall table, so PV64 stub domains (which Qubes runs for every HVM qube) reach `hvmop_get_param` (`hvm.c:4496`), `hvmop_get_mem_type` (`hvm.c:5026`), and `do_altp2m_op` (`hvm.c:4557`) on their target HVM domain (`XSM_TARGET` / `XSM_DM_PRIV`), not only HVM and PVH qubes.
  - Under Qubes defaults (`r44` `xen/.config` + `tools/libs/light/libxl_types.idl:584` + `libxl_create.c:485-492`), in addition to nested virtualisation and vPMU, `altp2m` (`HVM_PARAM_ALTP2M == XEN_ALTP2M_disabled`, `d->nr_altp2m == 0`) and `vm_event` monitor rings are disabled by default, while `CONFIG_MEM_SHARING`, `CONFIG_SHADOW_PAGING`, and `CONFIG_TRACEBUFFER` are unset at build time (`CONFIG_ALTP2M` and `CONFIG_VM_EVENT` are built in by Kconfig default).

---

## Bug-Class Pass (a–l)

### a. Sizes, counts and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `hvm_get_param` / `hvmop_get_param` (`hvm.c:4458-4524`): `a.index` (`uint32_t`) is bounds-checked against `HVM_NR_PARAMS` (39) at `hvm.c:4506` before indexing `d->arch.hvm.params[index]` (`hvm.c:4489`, allocated with `HVM_NR_PARAMS` elements at `hvm.c:635`).
- Checked `do_altp2m_op` (`hvm.c:4557-4924`):
  - `a.u.enable_notify.vcpu_id` and `a.u.disable_notify.vcpu_id` (`uint32_t`) checked `>= d->max_vcpus` at `hvm.c:4688,4710`, but `d->vcpu[...]` is indexed without checking whether the slot is NULL (`hvm.c:4700,4722`); `HVMOP_altp2m_get_p2m_idx` uses `domain_vcpu()` (`hvm.c:4886`).
  - `HVMOP_altp2m_set_suppress_ve_multi` (`hvm.c:4757-4764`): computes `max_phys_addr = (1UL << d->arch.cpuid->extd.maxphysaddr) - 1` (a physical byte address, omitting `- PAGE_SHIFT`) and clamps `a.u.suppress_ve_multi.last_gfn` against it (`hvm.c:4759-4760`), leaving `last_gfn` 4096x above max architectural GFN (`cpu-policy.c:1031-1035` bounds `maxphysaddr` to `[32, domain_max_paddr_bits]`, avoiding shift UB).
  - `HVMOP_altp2m_set_mem_access_multi` (`hvm.c:4563,4814-4841`): `a.u.set_mem_access_multi.nr` is `uint32_t` and `opaque` (`uint64_t`) is checked `<= nr` (`hvm.c:4815`), so `p2m_set_mem_access_multi()` can return `long` values in `[0x80000000, 0xFFFFFFFF]` on preemption (`mem_access.c:410-413`), which are stored in signed 32-bit `int rc` (`hvm.c:4563,4828`) and wrap negative so `if ( rc > 0 )` (`hvm.c:4834`) fails.
  - `HVMOP_altp2m_set_visibility` / `create_p2m` / `destroy_p2m` / `switch_p2m` / `set_suppress_ve` / `get_suppress_ve` / `set_mem_access` / `get_mem_access` / `change_gfn`: `view`/`altp2m_idx` (`uint16_t`) bounds-checked inside `xen/arch/x86/mm/altp2m.c` and `mem_access.c` against `d->nr_altp2m`.
- Checked `hvmop_get_mem_type` (`hvm.c:5026-5079`): `a.pfn` (`uint64_t`) passed to `get_gfn_query_unlocked(d, a.pfn, &t)` (`hvm.c:5054`), where `ept_get_entry` (`p2m-ept.c:1029`) and `p2m_pt_get_entry` (`p2m-pt.c:794`) check `gfn > p2m->max_mapped_pfn`.
- Checked `do_hvm_op` (`hvm.c:5081-5188`): `HVMOP_xentrace` checks `tr.extra_bytes % sizeof(uint32_t)`, `tr.extra_bytes > sizeof(tr.extra)`, and `tr.event >> TRC_SUBCLS_SHIFT` (`hvm.c:5157-5160`).
- Checked `hvm_fast_singlestep` (`hvm.c:5252`): checks `p2midx >= v->domain->nr_altp2m`.
- Checked `hvm_get_segment_register` / `hvm_set_segment_register` (`hvm.c:5268-5419`): `seg` is an internal `enum x86_segment`, `limit >> 20` is bounded on `uint32_t`.
- Leads produced: `LEAD X44-0038-04`, `LEAD X44-0038-05`, `LEAD X44-0038-06`.

### b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked `hvm_get_param` (`hvm.c:4467,4489`): `block_speculation()` precedes `d->arch.hvm.params[index]`.
- Checked `do_altp2m_op`:
  - `HVMOP_altp2m_vcpu_enable_notify` (`hvm.c:4688,4700`) and `HVMOP_altp2m_vcpu_disable_notify` (`hvm.c:4710,4722`): index `d->vcpu[a.u.enable_notify.vcpu_id]` directly after `vcpu_id >= d->max_vcpus` without `array_index_nospec()` (whereas `HVMOP_altp2m_get_p2m_idx` at `hvm.c:4886` uses `domain_vcpu()`, which applies `array_index_nospec(vcpu_id, d->max_vcpus)` at `xen/include/xen/sched.h:1094`).
  - `HVMOP_altp2m_*` view indices (`altp2m_p2m[...]`, `altp2m_eptp[...]`) are indexed in `altp2m.c` / `mem_access.c`.
- Checked `hvmop_get_mem_type`, `do_hvm_op`, `hvm_debug_op`, `hvm_toggle_singlestep`, `hvm_fast_singlestep`, `hvm_get_segment_register`, `hvm_set_segment_register`: no guest-indexed array lookups in these functions.
- Leads produced: `LEAD X44-0038-04`.

### c. Guest memory read twice (double fetch), used after check without private copy, `copy_from_guest`/`copy_to_guest`/`__copy_*`, `guest_handle_okay`
- Checked `hvmop_get_param` (`hvm.c:4503,4516`): single `copy_from_guest(&a, arg, 1)` validates `arg`; `__copy_to_guest(arg, &a, 1)` writes back to the validated handle.
- Checked `do_altp2m_op` (`hvm.c:4569,4640,4731,4768,4787,4838,4862,4893`): single `copy_from_guest(&a, arg, 1)` validates `arg` for `sizeof(struct xen_hvm_altp2m_op)` before `__copy_to_guest`/`__copy_field_to_guest`; `pfn_list` and `access_list` in `p2m_set_mem_access_multi` (`mem_access.c:391-392`) use checked `copy_from_guest_offset`.
- Checked `compat_altp2m_op` (`hvm.c:4968,4991,5001,5010`): copies `a` from `arg` at `hvm.c:4968`, checks `a.cmd`, and on the `default:` branch calls `do_altp2m_op(arg)` (`hvm.c:4991`) with the raw guest handle `arg`, causing `do_altp2m_op` (`hvm.c:4569`) to fetch `a` a second time from guest memory (double fetch bypassing `XLAT_hvm_altp2m_set_mem_access_multi` if `arg->cmd` changes between fetches). On the translated branch, `__copy_field_to_guest` at `hvm.c:5010` writes back to the `arg` validated by `copy_from_guest` at `hvm.c:4968`.
- Checked `hvmop_get_mem_type` (`hvm.c:5034,5071`): single `copy_from_guest` validates `arg` before `__copy_to_guest`.
- Checked `do_hvm_op` (`hvm.c:5123,5146,5154`): `HVMOP_pagetable_dying`, `HVMOP_get_time`, and `HVMOP_xentrace` each use checked `copy_from_guest` / `copy_to_guest` once.
- Leads produced: `LEAD X44-0038-07`.

### d. Locking (missing lock, wrong order, lock dropped while state reused, RCU, races with vCPU/domain teardown, UAF)
- Checked `hvmop_get_param` (`hvm.c:4509-4522`): `rcu_lock_domain_by_any_id` protects `d` until `rcu_unlock_domain`; `d->arch.hvm.params` is only freed in `hvm_domain_destroy` (`hvm.c:780`, post-RCU).
- Checked `do_altp2m_op` (`hvm.c:4600-4919`):
  - Acquires `d = rcu_lock_domain_by_any_id(a.domain)` (`hvm.c:4600`) without checking `d->is_dying`. Meanwhile `hap_teardown` (`xen/arch/x86/mm/hap/hap.c:594-608`) runs during `domain_kill` while `d` remains in `domlist`, sets `d->arch.altp2m_active = false`, and calls `FREE_XENHEAP_PAGE(d->arch.altp2m_eptp)` and `FREE_XENHEAP_PAGE(d->arch.altp2m_visible_eptp)` without holding `altp2m_list_lock(d)`.
  - `HVMOP_altp2m_set_domain_state` (`hvm.c:4654-4679`) calls `domain_pause_except_self(d)` without any lock serializing concurrent callers (e.g., two stubdom vCPUs on target `d`); `d->arch.altp2m_active` is read/written unsynchronized against concurrent `set_domain_state` and against `vcpu_enable_notify` (which checks `!d->arch.altp2m_active` unlocked at `hvm.c:4613`).
- Checked `hvmop_get_mem_type` (`hvm.c:5037-5076`): calls `rcu_lock_domain_by_any_id(a.domid)` without checking `d->is_dying` and calls `get_gfn_query_unlocked(d, a.pfn, &t)` (`hvm.c:5054`) without `p2m_read_lock`, racing with `p2m_teardown` (`p2m-basic.c:174-187`) -> `hap_free` (`hap.c:265-270`, which immediately calls `free_domheap_page` on dying domains) and on AMD NPT with concurrent live order-9 `XENMEM_populate_physmap` modifying `*l2e` while `p2m_pt_get_entry` (`p2m-pt.c:873-906`) performs unsynchronized non-atomic reads of `*l2e`.
- Checked `hvm_debug_op` (`hvm.c:5205-5228`): `vcpu_pause(v)` / `vcpu_unpause(v)` wraps state updates (except unreachable `default:` at `hvm.c:5225`, excluded by `hvm.c:5194-5203`).
- Checked `hvm_get_segment_register` / `hvm_set_segment_register` (`hvm.c:5268-5419`): VMX uses `vmx_vmcs_try_enter`/`vmx_vmcs_enter` (`vmcs.c:844-885`), SVM asserts `v == current || !vcpu_runnable(v)`.
- Leads produced: `LEAD X44-0038-01`, `LEAD X44-0038-02`, `LEAD X44-0038-03`.

### e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`/`rcu_unlock_domain`, grant map counts)
- Checked `hvmop_get_param` (`hvm.c:4509-4522`), `do_altp2m_op` (`hvm.c:4600-4918`), `hvmop_get_mem_type` (`hvm.c:5037-5076`), `do_hvm_op` (`HVMOP_pagetable_dying`, `hvm.c:5126-5138`): every `rcu_lock_domain_by_any_id` has a matching `rcu_unlock_domain` on all exit paths.
- Checked `veinfo_pg` page reference lifetime across `do_altp2m_op` (`hvm.c:4613,4658-4675,4702`), `altp2m_vcpu_enable_ve` (`altp2m.c:69-95`), `altp2m_vcpu_disable_ve` (`altp2m.c:117-122`), and `hap_teardown` (`hap.c:594-596`): because `HVMOP_altp2m_set_domain_state(0)` is not locked against `HVMOP_altp2m_vcpu_enable_notify`, a racing `altp2m_vcpu_enable_ve` can install `veinfo_pg` (taking a `get_page` ref) after `altp2m_vcpu_destroy` ran and while `d->arch.altp2m_active == false`, causing `hap_teardown`'s `if ( altp2m_active(d) )` guard to skip `altp2m_vcpu_disable_ve(v)` and leak the `struct page_info` reference permanently.
- Checked `p2m->active_vcpus` counter in `HVMOP_altp2m_set_domain_state` (`hvm.c:4658-4675`) -> `altp2m_vcpu_initialise`/`altp2m_vcpu_destroy` (`altp2m.c:26,45-46`): unsynchronized concurrent `set_domain_state(0)` calls can double-decrement `active_vcpus`.
- Leads produced: `LEAD X44-0038-03`.

### f. Error paths that leave state half-updated
- Checked `do_altp2m_op` `HVMOP_altp2m_set_domain_state` (`hvm.c:4658-4679`): single-caller error handling (`else if ( rc ) d->arch.altp2m_active = false;`, added by commit `5e97b97bc2`) resets `altp2m_active` when `p2m_init_altp2m_by_id(d, 0)` fails, but under concurrent `set_domain_state(1)` calls the losing caller's error path clears `d->arch.altp2m_active` back to `false` after the winning caller has already initialized view 0 and vCPUs.
- Checked `do_altp2m_op` `HVMOP_altp2m_set_mem_access_multi` (`hvm.c:4828-4841`): when `p2m_set_mem_access_multi` returns a continuation index `>= 0x80000000`, `int rc` turns negative so `opaque` is not updated in guest memory despite partial P2M access updates already applied.
- Checked `hvm_debug_op` (`hvm.c:5205-5228`): `default:` at `hvm.c:5225` returns without `vcpu_unpause(v)`, but is unreachable because the switch at `hvm.c:5194-5203` rejects all other `op` values before `vcpu_pause(v)`.
- Checked `hvm_copy_context_and_params` (`hvm.c:5422-5452`, not built): frees `c.data` via `vfree` on all paths.
- Leads produced: `LEAD X44-0038-03`, `LEAD X44-0038-05`.

### g. Hypercall continuations and preemption (guest-controlled counters, progress, unbounded work)
- Checked `do_hvm_op` (`hvm.c:5183-5185`): creates continuation with `hypercall_create_continuation(__HYPERVISOR_hvm_op, "lh", op, arg)` whenever `rc == -ERESTART`.
- Checked `do_altp2m_op`:
  - `HVMOP_altp2m_set_suppress_ve_multi` (`hvm.c:4755-4772`): calls `p2m_set_suppress_ve_multi` (`altp2m.c:666-729`), which checks `hypercall_preempt_check()` every iteration and updates `sve->first_gfn`; `hvm.c:4768` copies updated `a` back on `!rc || rc == -ERESTART`. However `hvm.c:4757` clamps `last_gfn` to byte `max_phys_addr` rather than max GFN.
  - `HVMOP_altp2m_set_mem_access_multi` (`hvm.c:4807-4842`): validates `opaque <= nr` (`hvm.c:4815`), passes stride mask `0x3F` (64 pages per preemption check) to `p2m_set_mem_access_multi`, and copies `opaque` back on `rc > 0`, but truncates `long` return value into `int rc` (`hvm.c:4563,4828`), breaking continuation when `start >= 0x80000000`.
  - `HVMOP_altp2m_set_domain_state` (`hvm.c:4654-4679`): `domain_pause_except_self(d)` returns `-ERESTART` on contention (`domain.c:1749`); `for_each_vcpu` is bounded by `d->max_vcpus`; `p2m_flush_altp2m(d)` loops over `d->nr_altp2m` (<= `MAX_NR_ALTP2M`).
- Checked `compat_altp2m_op` (`hvm.c:5005-5015`): propagates `opaque` from `COMPAT_ARG_XLAT_VIRT_BASE` back to guest `arg` on `rc == -ERESTART`.
- Leads produced: `LEAD X44-0038-05`, `LEAD X44-0038-06`.

### h. Checks that exist only as `ASSERT()` (gone in release builds), and `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` paths a guest can reach
- Checked all `ASSERT` / `ASSERT_UNREACHABLE` in chunk:
  - `do_altp2m_op` (`hvm.c:4912`) and `compat_altp2m_op` (`hvm.c:5018`): `ASSERT_UNREACHABLE()` followed by `rc = -EOPNOTSUPP; break;` (safe fallback in release builds).
  - `hvm_debug_op` (`hvm.c:5224`): `ASSERT_UNREACHABLE()` excluded by earlier switch at `hvm.c:5194`.
  - `hvm_toggle_singlestep` (`hvm.c:5236`) and `hvm_fast_singlestep` (`hvm.c:5247`): `ASSERT(atomic_read(&v->pause_count))`, guarded by caller (`vm_event.c:71`) and unreachable under Qubes defaults.
  - `hvm_set_segment_register` (`hvm.c:5348-5414`): debug `ASSERT`s verify segment-register invariants checked by callers (`arch_set_info_hvm_guest`, `task_switch_load_seg`, `x86_emulate` `0f01.c`/`0fae.c`, `hvm_vcpu_reset_state`, `hvm_load_cpu_ctxt`); `default:` at `hvm.c:5414` returns safely.
- Checked downstream `ASSERT`s/crashes reachable from chunk:
  - `hvmop_get_mem_type` (`hvm.c:5054`) -> `p2m_pt_get_entry` (`p2m-pt.c:932`): live AMD NPT double-read race can make `l1e` map guest RAM and trip `ASSERT(mfn_valid(mfn) || !p2m_is_any_ram(*t) || p2m_is_paging(*t))` on debug builds, and teardown UAF can cause Ring-0 `#PF` panic on release builds.
  - `do_altp2m_op` (`hvm.c:4600,4663,4700,4722`): NULL-pointer dereference in Xen Ring 0 (host panic) on freed `d->arch.altp2m_eptp` or NULL `d->vcpu[vcpu_id]`.
- Leads produced: `LEAD X44-0038-01`, `LEAD X44-0038-02`, `LEAD X44-0038-04`.

### i. Data copied to a guest that was not fully initialised (padding, partial structures)
- Checked `hvmop_get_param` (`hvm.c:4503,4516`): `a` is fully initialized by `copy_from_guest(&a, arg, 1)`; only `a.value` is overwritten before `__copy_to_guest`.
- Checked `do_altp2m_op` (`hvm.c:4569,4640,4731,4768,4787,4838,4862,4893`): `a` is fully initialized by `copy_from_guest(&a, arg, 1)`; only output fields are overwritten before copying back.
- Checked `compat_altp2m_op` (`hvm.c:4968,5008-5013`): copies back only the single `u.set_mem_access_multi.opaque` field via `__copy_field_to_guest`; `setup_compat_arg_xlat` -> `create_perdomain_mapping` (`xen/arch/x86/mm.c:6376`) zeroes newly allocated arg-xlat pages with `clear_domain_page`.
- Checked `hvmop_get_mem_type` (`hvm.c:5034,5071`): `a` is fully initialized by `copy_from_guest(&a, arg, 1)`; only `a.mem_type` is overwritten before `__copy_to_guest`.
- Checked `do_hvm_op` `HVMOP_get_time` (`hvm.c:5143-5146`): `xen_hvm_get_time_t` contains only `uint64_t now` (no padding), initialized before `copy_to_guest`.
- Leads produced: none.

### j. 32-bit compat translation; differences between PV, HVM and PVH paths; state of other vCPUs
- Checked `compat_altp2m_op` (`hvm.c:4954-5024`) and `CHECK_hvm_altp2m_op` / `CHECK_hvm_altp2m_set_mem_access_multi` (`hvm.c:4933-4952`):
  - `HVMOP_altp2m_set_mem_access_multi` is the only subop with guest handles inside the union; `compat_altp2m_op` translates it via `COMPAT_ARG_XLAT_VIRT_BASE` (allocated for every HVM vCPU at `hvm.c:1643`). However, the `default:` branch (`hvm.c:4991`) passes raw `arg` to `do_altp2m_op(arg)` causing a double-fetch TOCTOU that lets a 32-bit/compat HVM/PVH caller bypass translation and pass 64-bit handles (including `COMPAT_ARG_XLAT_VIRT_BASE`, accepted by `copy_from_user_hvm` at `hvm.c:3486` when `current->hcall_compat` is true).
  - Lines `hvm.c:4980,4982` contain stray semicolons after macro parameter lists (`#define XLAT_...(_d_, _s_); \`), benign inside `do { ... } while (0)`.
- Checked PV vs HVM vs PVH paths for `do_hvm_op` (`hvm.c:5081-5188`):
  - `hvmop_get_param`, `do_altp2m_op`, `hvmop_get_mem_type` all check `is_hvm_domain(d)` (which is true for both HVM and PVH, false for PV), while allowing PV64 stubdoms to operate on their HVM target domain `d`.
  - `HVMOP_pagetable_dying` restricts to `d == current->domain && is_hvm_domain(d) && paging_mode_shadow(d)`.
  - `HVMOP_flush_tlbs` (`hvmop_flush_tlb_all`, `hvm.c:4090`) and `HVMOP_set_evtchn_upcall_vector` (`hvm.c:4103`) check `is_hvm_domain(current->domain)`.
- Checked other vCPUs' state:
  - `HVMOP_altp2m_vcpu_enable_notify` / `disable_notify` operate on arbitrary `v = d->vcpu[vcpu_id]` (`v != current`); `vmx_vcpu_update_vmfunc_ve` (`vmx.c:2483`) enters foreign VMCS via `vmx_vmcs_enter(v)` which calls `vcpu_pause(v)` and takes `vmcs_lock` (`vmcs.c:866-867`).
  - `HVMOP_altp2m_set_domain_state` calls `domain_pause_except_self(d)` (`hvm.c:4654`), pausing `d`'s other vCPUs, but NOT pausing concurrent remote callers (e.g. stubdom vCPUs).
- Leads produced: `LEAD X44-0038-03`, `LEAD X44-0038-07`.

### k. XSM (privileged operation reachable by stub domain or driver domain without right `xsm_*` check)
- Checked `hvm_get_param` -> `hvm_allow_get_param` (`hvm.c:4416-4455`): calls `xsm_hvm_param(XSM_TARGET, d, HVMOP_get_param)`; stubdom (`src->target == d`) is permitted by `XSM_TARGET` -> `XSM_DM_PRIV` to read params of its target HVM domain (by design for device model); non-target guests are rejected; self-reads are restricted to the allowlist at `hvm.c:4423-4434`.
- Checked `do_altp2m_op` (`hvm.c:4633`): calls `xsm_hvm_altp2mhvm_op(XSM_OTHER, d, mode, a.cmd)` (`dummy.h:562-580`), which grants `XSM_TARGET` for `mixed` (and for `vcpu_enable_notify` in `limited`) and `XSM_DM_PRIV` (stubdom or dom0) for `external` and other `limited` ops. Note that in `external` and `limited` modes a stubdom (`XSM_DM_PRIV`) passes this check for its target domain `d` (including `set_domain_state`), which is what makes `LEAD X44-0038-02` and `LEAD X44-0038-03` reachable by a compromised stubdom whenever altp2m is enabled.
- Checked `hvmop_get_mem_type` (`hvm.c:5041`): calls `xsm_hvm_param(XSM_TARGET, d, HVMOP_get_mem_type)` (allows guest self and stubdom -> target).
- Checked `do_hvm_op` (`hvm.c:5134,5142,5151,5167`): `HVMOP_pagetable_dying` checks `d == current->domain` and `xsm_hvm_param(XSM_TARGET)`; `HVMOP_get_time` returns `NOW()`; `HVMOP_xentrace` is compiled out (`CONFIG_TRACEBUFFER` unset); `HVMOP_guest_request_vm_event` is gated by dom0-controlled `d->monitor.guest_request_enabled`.
- Checked `hvm_debug_op` (`domctl.c:930`) and `hvm_toggle_singlestep`/`hvm_fast_singlestep` (`vm_event.c:74,76`): gated by `xsm_domctl(XSM_PRIV)` (dom0 only).
- Leads produced: none (XSM checks themselves match Xen dummy policy; `XSM_DM_PRIV`/`XSM_TARGET` reachability amplifies `LEAD X44-0038-01`, `LEAD X44-0038-02`, `LEAD X44-0038-03`).

### l. Chunk's own XSA history (checking for incomplete fixes or same bug class recurring)
- Checked all 29 XSAs listed in `xsa-history.tsv` for `xen/arch/x86/hvm/hvm.c` against lines 4457-5464:
  - XSAs touching `do_hvm_op` / HVMOPs in this range:
    - **XSA-27** (`24ff9723e039`, large HVM op batches / preemption): checked preemption across all multi-page loops in `do_altp2m_op` (`set_suppress_ve_multi`, `set_mem_access_multi`) — found `LEAD X44-0038-05` (`int rc` truncation breaks continuation on `set_mem_access_multi`) and `LEAD X44-0038-06` (`max_phys_addr` byte-vs-GFN clamp causes 4096x over-iteration in `set_suppress_ve_multi`).
    - **XSA-35** (`3fc87c0c65f8`, disallow guest enabling nested HVM): `HVM_PARAM_NESTEDHVM` is now deprecated and rejected with `-EINVAL` in `hvm_allow_get_param` (`hvm.c:4442`) and `hvm_allow_set_param` (`hvm.c:4166`). Fix complete.
    - **XSA-89** (`0fe53c4f279e`, enforce preemption in `HVM_set_mem_access` / `p2m_set_mem_access`): `HVMOP_set_mem_access` was removed/moved to `XENMEM_access_op` and `HVMOP_altp2m_set_mem_access*`; checking the altp2m successor found `LEAD X44-0038-05`.
    - **XSA-92** (`83bb5eb4d340`, restrict `HVMOP_set_mem_type`): `HVMOP_set_mem_type` moved to `dm.c:set_mem_type` (which uses locked `get_gfn_unshare`/`put_gfn`), while sibling `hvmop_get_mem_type` (`hvm.c:5054`) remained in `hvm.c` using unlocked `get_gfn_query_unlocked` (`LEAD X44-0038-01`).
  - XSAs touching earlier parts of `hvm.c` (checked for recurring bug classes in this chunk):
    - **XSA-116** (`d3c151fd3a43`, UAF when destroying a domain): same bug class recurs in `do_altp2m_op` (`LEAD X44-0038-02`, missing `d->is_dying` check vs `hap_teardown`) and `hvmop_get_mem_type` (`LEAD X44-0038-01`, unlocked P2M walk vs `p2m_teardown`/`hap_free`).
    - **XSA-166** (`b452430a4cdf`, double fetch of guest memory): same bug class recurs in `compat_altp2m_op` (`LEAD X44-0038-07`, double fetch of `arg` across `hvm.c:4968` and `hvm.c:4569`).
    - **XSA-191 / XSA-192** (`04beafa8e6c6`, `93aa42b85ae0`, segment handling / non-present segments): checked `hvm_get_segment_register` and `hvm_set_segment_register` (`hvm.c:5268-5419`) — cooking and ASSERT invariants are consistent with callers.
    - **XSA-336 / XSA-491** (`8e76aef72820`, `7787f8e9396d`, missing locking on concurrent HVM state): same bug class recurs in `do_altp2m_op` `HVMOP_altp2m_set_domain_state` (`LEAD X44-0038-03`) and `hvmop_get_mem_type` (`LEAD X44-0038-01`).
- Leads produced: `LEAD X44-0038-01`, `LEAD X44-0038-02`, `LEAD X44-0038-03`, `LEAD X44-0038-05`, `LEAD X44-0038-06`, `LEAD X44-0038-07`.
