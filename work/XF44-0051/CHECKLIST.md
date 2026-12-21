# Bug-Class Audit Checklist: Chunk X44-0051 (`r44`)

Files covered:
- `xen/arch/x86/hvm/viridian/synic.c:1-451`
- `xen/arch/x86/hvm/viridian/time.c:1-621`

## a. Sizes, counts, and indices from a guest
- Checked `viridian_synic_wrmsr` (`synic.c:150-180`) and `viridian_synic_rdmsr` (`synic.c:260-271`): `sintx = idx - HV_X64_MSR_SINT0` is bounded `0..15` by the `case HV_X64_MSR_SINT0 ... HV_X64_MSR_SINT15` range against `vv->sint[16]`. `new.vector` is `uint8_t` (`0..255`), checked `>= 0x10` on write (`synic.c:162`), indexing `vv->vector_to_sintx[256]`.
- Checked `viridian_synic_deliver_timer_msg` (`synic.c:322-369`): `sintx` comes from 4-bit bitfield `vs->config.sintx` (`hyperv-tlfs.h:806`, range `0..15`), indexing `vv->sint[16]` and `msg += sintx` where `sizeof(struct hv_message) == HV_MESSAGE_SIZE == 256` (`synic.c:23`), so `16 * 256 == 4096 == PAGE_SIZE`.
- Checked `viridian_synic_is_auto_eoi_sint` (`synic.c:371-383`): `vector` comes from `vlapic_ack_pending_irq` (`hvm_intack.vector` is `uint8_t`, `hvm.h:57`, or `intr_info & INTR_INFO_VECTOR_MASK` `0..255` in `vvmx.c:1391`), indexing `vv->vector_to_sintx[256]`; `sintx` is bounds-checked `sintx >= ARRAY_SIZE(vv->sint)` (`synic.c:379`).
- Checked `viridian_time_wrmsr` (`time.c:359-409`) and `viridian_time_rdmsr` (`time.c:464-502`): `stimerx = (idx - HV_X64_MSR_STIMER0_CONFIG) / 2` maps `0x400000B0..0x400000B7` to `0..3` against `vv->stimer[4]`.
- Checked `update_reference_tsc` (`time.c:73`), `trc_val` (`time.c:86`), and `viridian_time_rdmsr` (`time.c:432`): `d->arch.tsc_khz` is initialized non-zero in `tsc_set_info` (`x86/time.c:2957`) and is not guest-writable; `hv_scale_tsc` (`hyperv.h:26-40`) uses 128-bit `mulq` returning high 64 bits plus offset.
- Checked `start_stimer` (`time.c:145-224`): guest-controlled 64-bit `uint64_t vs->count` has no upper bound and is mixed with signed `int64_t` `now`/`expiration`, 32-bit `unsigned int missed`, truncating `vs->count / missed`, and `s_time_t` multiplication `(expiration - now) * 100ULL` plus `timeout + NOW()`.
- Leads produced: `X44-0051-01`, `X44-0051-02`.

## b. Guest-controlled array indices and speculation (`array_index_nospec` / `evaluate_nospec`)
- Checked every array indexing site in `synic.c` and `time.c`:
  - `synic.c:154`, `synic.c:264`, `synic.c:377`: `vv->sint[sintx]` uses `array_access_nospec(vv->sint, sintx)`.
  - `synic.c:170, 173`: `vv->vector_to_sintx[vector]` uses `uint8_t vector` (`0..255`) against a 256-entry array.
  - `synic.c:328, 352`: `vv->sint[sintx]` and `msg + sintx` use `sintx` extracted from 4-bit bitfield `vs->config.sintx` (`0..15`), matching 16 array entries and 16 256-byte page slots.
  - `synic.c:375`: `vv->vector_to_sintx[vector]` receives `vector` masked to `0..255` (`uint8_t` in `struct hvm_intack` / `& 0xff` in `nvmx_update_apicv`).
  - `time.c:366, 391, 471, 495`: `vv->stimer[stimerx]` uses `array_access_nospec(vv->stimer, stimerx)`.
  - `time.c:139, 149, 229, 281, 299, 519, 540, 567, 582`: indices come from fixed `0..ARRAY_SIZE(vv->stimer)-1` loops or pointer difference against `&vv->stimer[0]`.
- Leads produced: none.

## c. Guest memory reads (double fetch) and guest copy helpers
- Checked for `copy_from_guest`, `copy_to_guest`, `__copy_*`, and `guest_handle_okay`: none are used in `synic.c` or `time.c`.
- Checked all dereferences of guest-mapped pages (`vp->ptr`):
  - `vv->vp_assist.ptr` (`synic.c:43, 54, 72`): `ptr->apic_assist` is read once in `viridian_apic_assist_completed` (`!ptr->apic_assist`) and written with constants `1`/`0` in `set`/`clear`.
  - `vv->simp.ptr` (`synic.c:355-363`): `msg->header.message_type` is read once (`!= HVMSG_NONE`) before overwriting `header` fields and copying 24-byte `payload`.
  - `vd->reference_tsc.ptr` (`time.c:34, 55, 73-78`): `p->tsc_sequence` is read once (`seq = p->tsc_sequence + 1`) and written back (`seq ? seq : 1`), with `smp_wmb()` before updating `tsc_sequence`.
- Leads produced: none.

## d. Locking, lock ordering, RCU, races with vCPU/domain teardown, and UAF
- Checked `vd->lock` in `time.c:111-114` (`time_ref_count_thaw`) and `time.c:344-353` (`viridian_time_wrmsr` for `HV_X64_MSR_REFERENCE_TSC`): serializes concurrent vCPU WRMSRs and domain thaw updates to `vd->reference_tsc`. Verified `spin_lock(&vd->lock)` leaves local IRQs enabled so `vunmap`/`flush_tlb_all` inside `viridian_unmap_guest_page` and `get_page_from_gfn`/`vmap` inside `viridian_map_guest_page` cannot deadlock with `vd->lock` (neither `p2m_lock`, `vm_lock`, `heap_lock`, nor any IPI handler acquires `vd->lock`).
- Checked per-vCPU page mappings `vv->vp_assist` and `vv->simp`: modified only in `viridian_synic_wrmsr` (`v == current` or paused dom0, `synic.c:81`), dom0 `viridian_synic_load_vcpu_ctxt` (under `domain_pause`), and `viridian_synic_vcpu_deinit` (vCPU teardown). Dereferenced only on `v == current` (`vlapic` interrupt/EOI paths and `viridian_synic_deliver_timer_msg`).
- Checked `stimer_expire` (`time.c:134-143`) races with `stop_stimer`, `time_vcpu_freeze`, and teardown: `stimer_expire` only reads invariant `vs->v` and `v->arch.hvm.viridian`, atomically sets bit `stimerx` in 32-bit `vv->stimer_pending` (`lock btsl`), and calls `vcpu_kick(v)`. `viridian_time_vcpu_deinit` (`time.c:544`) calls synchronous `kill_timer(&vs->timer)` before `viridian_vcpu_deinit` frees `v->arch.hvm.viridian`.
- Checked dynamic enablement of `HVM_PARAM_VIRIDIAN` on a running HVM domain (by a stubdom via `HVMOP_set_param`): `viridian_domain_init` and `viridian_vcpu_init` run unconditionally during `hvm_domain_initialise` (`hvm.c:714`) and `hvm_vcpu_initialise` (`hvm.c:1653`), so `vd`, `vd->lock`, `vv`, `vv->sint`, `vv->vector_to_sintx`, and `vv->stimer[].timer` are already initialized before vCPUs execute.
- Leads produced: none.

## e. Reference counts (`get_page`/`put_page`, page types, domain refs)
- Checked every call site of `viridian_map_guest_page` and `viridian_unmap_guest_page`:
  - `synic.c:109, 113` (`VP_ASSIST_PAGE`) and `synic.c:137, 141` (`SIMP`): unmap previous page before updating MSR and mapping new page; `viridian_synic_vcpu_deinit` (`synic.c:309-310`) unmaps both on teardown.
  - `time.c:345, 350` (`REFERENCE_TSC`): unmaps previous page and maps new page under `vd->lock`; `viridian_time_domain_deinit` (`time.c:551`) unmaps on teardown.
  - `viridian_unmap_guest_page` (`viridian.c:1080-1093`) NULL-checks `vp->ptr`, unmaps, clears `vp->ptr = NULL`, and releases both page and `PGT_writable_page` type references via `put_page_and_type`.
  - Checked dom0-only `viridian_synic_load_vcpu_ctxt` (`synic.c:411, 417`) and `viridian_time_load_domain_ctxt` (`time.c:610`): if dom0 invoked `XEN_DOMCTL_sethvmcontext` twice on a domain with already-mapped pages, `viridian_map_guest_page` returns early on `if ( vp->ptr ) return;` (no refcount leak, though the prior mapping would remain until subsequent WRMSR or deinit).
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked `VP_ASSIST_PAGE` (`synic.c:107-114`), `SIMP` (`synic.c:133-142`), and `REFERENCE_TSC` (`time.c:340-354`) when `viridian_map_guest_page` fails (invalid/non-writable GFN): `vp->msr.enabled` remains 1 while `vp->ptr` is `NULL`; all readers (`viridian_apic_assist_*`, `viridian_synic_deliver_timer_msg`, `update_reference_tsc`, `viridian_unmap_guest_page`) check for `NULL`.
- Checked `synic.c:162`: invalid `new.vector < 0x10` returns `X86EMUL_EXCEPTION` before modifying `vv->vector_to_sintx` or `vv->sint[sintx]`.
- Checked `time.c:398-406` (`HV_X64_MSR_STIMER*_COUNT`): `else if ( vs->config.auto_enable ) vs->config.enable = 1;` does not check `vs->config.sintx != 0`, whereas `STIMER*_CONFIG` (`time.c:375`) clears `enable` when `sintx == 0`; this allows `sintx == 0` delivery (still in-bounds on `vv->sint[0]` and `simp` slot 0, minor Hyper-V TLFS spec mismatch only).
- Checked `viridian_time_vcpu_init` / `viridian_time_vcpu_deinit` (`time.c:512-547`): `deinit` skips slots with `!vs->v`, safely handling partial init failure.
- Checked `synic.c:107-114` remap of `VP_ASSIST_PAGE` while `vv->apic_assist_pending` is true: does not reset `apic_assist_pending`, which can only affect the guest's own vlapic EOI or self-crash `v->domain`.
- Leads produced: none.

## g. Hypercall continuations, preemption, and unbounded work
- Checked for hypercall handlers: neither `synic.c` nor `time.c` handles hypercalls; all loops have small constant bounds (`16`, `256`, `4`) or iterate `for_each_vcpu` on domain pause/unpause.
- Checked periodic stimer re-arming frequency (`time.c:145-256`): `stimer_expire` only sets `vv->stimer_pending` and calls `vcpu_kick(v)` without re-arming inside timer softirq; re-arming happens in `poll_stimer` on guest VM-entry only after the guest clears `HVMSG_NONE`.
- Checked large positive timer deadlines passed from `start_stimer` (`time.c:218, 223`) to `set_timer(&vs->timer, timeout + NOW())`: when `vs->timer` is the earliest deadline on a non-zero pCPU (where `calibration_timer` does not run, `x86/time.c:1909, 2618`) with `tdt_enabled`, `reprogram_timer` -> `stime2tsc` -> `scale_delta` (`x86/time.c:143, 146`) overflows on `delta <<= scale->shift` / `shrd $32` and programs a past `MSR_IA32_TSC_DEADLINE`, triggering continuous LAPIC timer interrupts while `vs->timer->expires > now` remains unpopped on the heap.
- Leads produced: `X44-0051-02`.

## h. Debug-only `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()`
- Checked all 12 occurrences across `synic.c` and `time.c`:
  - `synic.c:23, 362, 391`, `time.c:560, 562`: compile-time `BUILD_BUG_ON`.
  - `synic.c:40`: `domain_crash(v->domain)` when `vv->apic_assist_pending` already set (self-domain crash only).
  - `synic.c:83, 92`: `ASSERT_UNREACHABLE()` with `return X86EMUL_EXCEPTION` for `v != current` cases; not guest-reachable since HVM WRMSR trap passes `v == current`.
  - `synic.c:350`: `ASSERT(v == current)` in `viridian_synic_deliver_timer_msg`; only called from `vlapic_has_pending_irq` on `current`.
  - `time.c:161-162`: `ASSERT_UNREACHABLE(); domain_crash(v->domain);` when `!vs->count`; unreachable after XSA-504 checks in `viridian_time_wrmsr` (`time.c:375, 400`) and `viridian_time_load_vcpu_ctxt` (`time.c:586`).
  - `time.c:215`: `ASSERT(expiration - now > 0)` in `start_stimer` — directly reachable and falsifiable by an HVM guest with `HVMPV_stimer` via periodic `vs->count >= 2^63`, non-lazy periodic `vs->count` of 1 or 2 with `missed > vs->count`, or 32-bit truncation of `missed` to 0 (`time.c:175, 188, 200, 202`). Panics debug builds (`xen-hypervisor-debug`) and falls through to negative/zero `timeout` in release builds.
- Leads produced: `X44-0051-01`.

## i. Uninitialized data copied to a guest
- Checked `synic.c:330-339` (`viridian_synic_deliver_timer_msg`): anonymous `payload` struct (`uint32_t TimerIndex; uint32_t Reserved; uint64_t ExpirationTime; uint64_t DeliveryTime;`) has no padding holes and uses a designated initializer, zeroing `.Reserved`.
- Checked `viridian_synic_rdmsr` (`synic.c:191-279`) and `viridian_time_rdmsr` (`time.c:420-510`): every case assigns the full 64-bit `*val` from initialized fields or constants.
- Checked `viridian_synic_save_vcpu_ctxt`, `viridian_time_save_vcpu_ctxt`, `viridian_time_save_domain_ctxt`: callers in `viridian.c:1100, 1138` zero-initialize `ctxt = {}`.
- Checked guest page mappings: `viridian_map_guest_page` (`viridian.c:1072`) and `update_reference_tsc` (`time.c:34`) call `clear_page()`.
- Leads produced: none.

## j. 32-bit compat; PV vs HVM vs PVH; state of other vCPUs
- Checked 32-bit vs 64-bit HVM guests: MSR indices and 64-bit values arrive uniformly via `guest_wrmsr`/`guest_rdmsr`; no 32-bit compat structure translation exists in `synic.c` or `time.c`.
- Checked PV vs HVM vs PVH reachability against `scope.tsv`:
  - PV domains cannot reach Viridian (`is_viridian_domain` requires `is_hvm_domain(d)`).
  - PVH domains run `viridian_*_init`/`deinit` but `libxl__arch_domain_create` (`libxl_x86.c:472`) only calls `hvm_set_viridian_features` for `LIBXL_DOMAIN_TYPE_HVM`, and PVH domains have no stubdom and receive `-EPERM` from `hvm_allow_set_param` (`hvm.c:4177`). Thus `scope.tsv` ("reached by every HVM or PVH qube") is inaccurate for PVH runtime MSR/SynIC/timer paths.
  - HVM domains: Qubes `templates/libvirt/xen.xml:83` emits `<viridian/>` without `<hyperv>`, which libvirt 12.8.0 (`src/libxl/libxl_conf.c`) ignores, leaving `HVM_PARAM_VIRIDIAN == 0`. However, a compromised stub domain can call `HVMOP_set_param(target_domid, HVM_PARAM_VIRIDIAN, HVMPV_feature_mask)` (allowed by `xsm_hvm_param(XSM_TARGET, d, ...)` and `value == 0` in `hvm.c:4137, 4195-4202`), enabling all Viridian enlightenments including `HVMPV_synic`, `HVMPV_stimer`, and `HVMPV_reference_tsc` on its target HVM qube.
- Checked other-vCPU state: `vv` is strictly per-vCPU; `vd->reference_tsc` is domain-shared and locked by `vd->lock`; `vd->time_ref_count` is domain-shared and updated under domain pause/shutdown/unpause transitions.
- Checked `pt_global_vcpu_target(d)` (`vpt.h:156-159`) called by `trc_val` (`time.c:85`): returns `NULL` only if a domain has `d->vcpu == NULL` or `d->vcpu[0] == NULL`, which cannot occur once a stubdom exists or any vCPU runs (dom0-only edge case during domain construction).
- Leads produced: none (reachability context applies to `X44-0051-01` and `X44-0051-02`).

## k. XSM checks (stub domain and driver domain)
- Checked for privileged operations in `synic.c` and `time.c`: no `xsm_*` calls exist inside these files.
- Checked callers of save/load helpers (`viridian_synic_{save,load}_{vcpu,domain}_ctxt`, `viridian_time_{save,load}_{vcpu,domain}_ctxt`): all enter via `XEN_DOMCTL_gethvmcontext`, `XEN_DOMCTL_gethvmcontext_partial`, or `XEN_DOMCTL_sethvmcontext`, gated by `xsm_domctl` with `XSM_PRIV` (`xen/include/xsm/dummy.h:154`), blocking guests, stub domains, and driver domains.
- Checked `HVM_PARAM_VIRIDIAN` gating in `hvm_allow_set_param` (`hvm.c:4137-4205`): uses `xsm_hvm_param(XSM_TARGET, d, HVMOP_set_param)`, which permits a compromised stub domain to set `HVM_PARAM_VIRIDIAN` on its target HVM domain when currently 0.
- Leads produced: none inside chunk (stubdom reachability feeds into `X44-0051-01` and `X44-0051-02`).

## l. Chunk XSA history (`XSA-472`, `XSA-504`)
- Checked `XSA-472` (`3a7b4f2897a3` on `synic.c`, `5776a2e9db01` and `45729a510a35` on `time.c`): added NULL checks for `simp.ptr` in `viridian_synic_deliver_timer_msg` (`synic.c:342`) and `reference_tsc.ptr` in `update_reference_tsc` (`time.c:30`), plus `vd->lock` around `vd->reference_tsc` in `viridian_time_wrmsr` (`time.c:344-353`) and `time_ref_count_thaw` (`time.c:111-114`). Verified all three mapped guest pages (`vp_assist`, `simp`, `reference_tsc`) are NULL-checked before dereference and properly serialized on guest-reachable paths.
- Checked `XSA-504` (`ff7d9aa77e4d` on `time.c`): fixed division by zero when `vs->count == 0` in `start_stimer` (`time.c:158-164`), `viridian_time_wrmsr` (`time.c:375`), and `viridian_time_load_vcpu_ctxt` (`time.c:586`). Re-auditing the fixed site (`start_stimer`, `time.c:145-224`) revealed remaining unfixed arithmetic defects in the same function: signed wraparound on `vs->count >= 2^63`, 32-bit `missed` truncation, truncating `vs->count / missed == 0`, guest-reachable `ASSERT(expiration - now > 0)`, and unchecked `timeout = (expiration - now) * 100ULL` / `timeout + NOW()` overflow and unbounded deadline propagation into `set_timer`/`stime2tsc`.
- Leads produced: `X44-0051-01`, `X44-0051-02`.
