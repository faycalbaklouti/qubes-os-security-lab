# Audit Findings: Chunk X44-0051 (`r44`)

Scope note (`scope.tsv` check): `scope.tsv` classifies both `xen/arch/x86/hvm/viridian/synic.c` and `xen/arch/x86/hvm/viridian/time.c` as class `G` ("reached by every HVM or PVH qube"). Checking the code shows two corrections:
1. PVH qubes only run `viridian_*_{domain,vcpu}_{init,deinit}` during domain/vCPU setup and teardown. `libxl__arch_domain_create()` (`tools/libs/light/libxl_x86.c:471-474`) only calls `hvm_set_viridian_features()` when `info->type == LIBXL_DOMAIN_TYPE_HVM`, PVH qubes have no stub domain, and `hvm_allow_set_param()` (`xen/arch/x86/hvm/hvm.c:4176-4178`) rejects self-modification of `HVM_PARAM_VIRIDIAN` with `-EPERM`. PVH qubes cannot reach Viridian MSR, SynIC, APIC-assist, or stimer runtime paths under Qubes defaults.
2. For HVM qubes, `qubes-core-admin/templates/libvirt/xen.xml:83` sets `<viridian/>` without `<hyperv>`. Upstream `libvirt` `src/libxl/libxl_conf.c` (`v10.5.0` in Qubes 4.3 `origin/release4.3` and `v12.8.0` in Qubes 4.4 `origin/main`, with no Qubes patches adding `VIR_DOMAIN_FEATURE_VIRIDIAN`) does not read `VIR_DOMAIN_FEATURE_VIRIDIAN` in `libxlMakeDomBuildInfo()`, and `libxl_create.c:358` defaults `b_info->u.hvm.viridian` to `false`. Consequently `d->arch.hvm.params[HVM_PARAM_VIRIDIAN]` remains `0` at creation (note: live dom0 inspection was not performed in this source-only lane). When `HVM_PARAM_VIRIDIAN == 0`, a compromised stub domain targeting an HVM qube passes `xsm_hvm_param(XSM_TARGET, d, HVMOP_set_param)` (`xen/arch/x86/hvm/hvm.c:4137`, `xen/include/xsm/dummy.h:548-553`), bypasses `d == current->domain` (`hvm.c:4177`), bypasses `value != 0` (`hvm.c:4201`), and can set `HVM_PARAM_VIRIDIAN = HVMPV_feature_mask` (`hvm.c:4234-4239, 4376`), enabling all Viridian features (`HVMPV_synic`, `HVMPV_stimer`, `HVMPV_reference_tsc`, `HVMPV_apic_assist`) on its target HVM qube.

## LEAD X44-0051-01 | xen/arch/x86/hvm/viridian/time.c:175 | Unbounded guest vs->count and signed/32-bit expiration arithmetic in start_stimer()

### Entry point and call chain
1. Guest WRMSR to `HV_X64_MSR_STIMER0_CONFIG`..`HV_X64_MSR_STIMER3_COUNT` (`0x400000B0`..`0x400000B7`) traps into `guest_wrmsr()` (`xen/arch/x86/msr.c:613-615`), gated on `is_viridian_domain(d)`.
2. `guest_wrmsr_viridian()` (`xen/arch/x86/hvm/viridian/viridian.c:343-348`) dispatches to `viridian_time_wrmsr()` (`xen/arch/x86/hvm/viridian/time.c:332`).
3. `viridian_time_wrmsr()` (`time.c:359-409`) checks `viridian_feature_mask(d) & HVMPV_stimer` (`time.c:368, 393`), stores the guest 64-bit `val` into `vs->config` or `vs->count` (`time.c:373, 398`), and calls `start_stimer(vs)` (`time.c:379, 406`).
4. On subsequent periodic timer delivery, `vlapic_has_pending_irq()` (`xen/arch/x86/hvm/vlapic.c:1346`) -> `viridian_synic_poll()` (`xen/arch/x86/hvm/viridian/synic.c:319`) -> `viridian_time_poll_timers()` (`time.c:267`) -> `poll_stimer()` (`time.c:253`) re-invokes `start_stimer(vs)`.

### What the attacker controls and what goes wrong
The guest controls the full 64-bit unsigned value `vs->count` (restricted only to `!= 0` at `time.c:375, 400, 158`) and the `periodic` and `lazy` bits of `vs->config`. `start_stimer()` mixes unsigned 64-bit `vs->count` with signed `int64_t now` and `int64_t expiration`, truncates the 64-bit missed-tick quotient to 32-bit `unsigned int missed`, divides `vs->count / missed` without ensuring a non-zero quotient, and then asserts `expiration - now > 0`:

```c
// xen/arch/x86/hvm/viridian/time.c:150-218
    int64_t now = time_ref_count(v->domain);
    int64_t expiration;
    s_time_t timeout;
...
    if ( vs->config.periodic )
    {
        if ( !vs->started || vs->config.lazy )
            expiration = now + vs->count;
        else
        {
            unsigned int missed = 0;

            expiration = vs->expiration + vs->count;

            /* Now check to see if any expirations have been missed */
            if ( expiration - now <= 0 )
                missed = ((now - expiration) / vs->count) + 1;

            if ( missed > 3 )
                expiration = now + vs->count;
            else if ( missed )
                expiration = now + (vs->count / missed);
        }
    }
    else
    {
        expiration = vs->count;
        if ( expiration - now <= 0 )
        {
            vs->expiration = expiration;
            stimer_expire(vs);
            return;
        }
    }
    ASSERT(expiration - now > 0);

    vs->expiration = expiration;
    timeout = (expiration - now) * 100ULL;
```

Four arithmetic defects break the invariant `expiration - now > 0`:
- Periodic initial or lazy start (`time.c:175, 200`): any `vs->count >= (1ULL << 63)` (for example `0x8000000000000000ULL` or `0xffffffffffffffffULL`) wraps `expiration = now + vs->count` so `expiration - now == (int64_t)vs->count < 0`.
- Periodic non-lazy catch-up division to zero (`time.c:202`): when `vs->count` is `1` and `missed` is `2` or `3` (or `vs->count` is `2` and `missed` is `3`), `vs->count / missed` truncates to `0`, giving `expiration == now` (`expiration - now == 0`).
- 64-bit to 32-bit truncation of `missed` (`time.c:178, 188`): `((now - expiration) / vs->count) + 1` is truncated to `unsigned int`. When the quotient equals `k * 2^32 - 1` (for example `vs->count == 1` and `now - expiration == 0xffffffff`, about 429.5 seconds), `missed` truncates to `0`, skipping both `if ( missed > 3 )` and `else if ( missed )` and leaving `expiration - now <= 0`.
- One-shot signed subtraction overflow (`time.c:207-208`): `expiration = vs->count` followed by signed `expiration - now <= 0` suffers signed 64-bit integer overflow when `|(uint64_t)vs->count - (uint64_t)now| > INT64_MAX`, misclassifying a count `>= (1ULL << 63)` above `now` as future instead of expired.

Consequences:
- `shown`: In debug builds (`CONFIG_DEBUG=y`, e.g., `xen-hypervisor-debug`), `ASSERT(expiration - now > 0)` at `time.c:215` fails and panics the host immediately when `vs->count >= (1ULL << 63)` in periodic mode, when `vs->count / missed == 0`, or when `missed` truncates to `0`.
- `shown`: In release builds (`# CONFIG_DEBUG is not set`), `ASSERT` is compiled out (`xen/include/xen/bug.h:145`), and execution continues into `time.c:218` with `expiration - now <= 0`, producing a zero or negative `s_time_t timeout` and scheduling an already-expired Xen timer (`<= NOW()`).
- `shown`: Signed 64-bit overflow in `expiration - now` and `now - expiration` is undefined behavior in C.

### Preconditions under Qubes defaults
- Domain type: HVM qube with `HVMPV_stimer` enabled. Not reachable by PV or PVH qubes.
- Config: `CONFIG_VIRIDIAN` defaults to `y` (`xen/arch/x86/hvm/Kconfig:77-79`) and is built into Qubes Xen (`built=yes`). However, Qubes ships release Xen (`# CONFIG_DEBUG is not set` in `xen/.config`), where `ASSERT(expiration - now > 0)` is a no-op; the host panic only occurs on debug builds (`xen-hypervisor-debug`).
- Feature enablement / XSM: `HVMPV_stimer` is not set by `qubes-core-admin/templates/libvirt/xen.xml:83`. Because libvirt `v10.5.0`/`v12.8.0` `libxl_conf.c` ignores `<viridian/>`, `HVM_PARAM_VIRIDIAN` remains `0` at creation (not live-verified on dom0 in this lane), allowing a compromised stub domain to enable `HVMPV_stimer` on its target HVM qube via `HVMOP_set_param` (`xsm_hvm_param` uses `XSM_TARGET`, `dummy.h:551`).
- Could not establish from source alone: whether any runtime path outside `libxlMakeDomBuildInfo()` sets `HVM_PARAM_VIRIDIAN != 0` on live Qubes dom0 HVM domains.

### Decisive observation for a lab test
1. On a debug build (`CONFIG_DEBUG=y`) with an HVM domain having `HVMPV_stimer` enabled (either via config or via a target-privileged stubdom calling `HVMOP_set_param` when `HVM_PARAM_VIRIDIAN == 0`), observe Xen serial output after the guest writes `HV_X64_MSR_STIMER0_COUNT` = `0x8000000000000000` (or `1` in non-lazy periodic mode with >100 ns delay) and enables `STIMER0` in periodic mode: the host panics with `Assertion 'expiration - now > 0' failed at arch/x86/hvm/viridian/time.c:215`.
2. On a release build (`CONFIG_DEBUG=n`), verify via `xl`/hypervisor logging or guest stimer delivery behavior that `vs->count = 0xffffffffffffffff` in periodic mode wraps `timeout` negative (`-100` ns) and expires immediately rather than waiting, and confirm on a default Qubes HVM qube whether `HVM_PARAM_VIRIDIAN` starts at `0` (allowing a stubdom to set `HVMPV_stimer`).

### Duplicate search
- Newest upstream tree (`/srv/qubes-lab/repos/xen`, 4.23-unstable): `git log -L 145,224:xen/arch/x86/hvm/viridian/time.c` shows the last change to `start_stimer()` was `ff7d9aa77e4d` (XSA-504, 10 Jul 2026, fixing only `vs->count == 0` division by zero). **Still unfixed upstream.**
- `xsa-history.tsv`: lists `XSA-472` (`5776a2e9db01`, `45729a510a35`) and `XSA-504` (`ff7d9aa77e4d`); neither fixes these arithmetic defects.
- Tracker (`/srv/qubes-lab/tracker`) and earlier lanes: **DUPLICATE of `EXP-U4-02`**. Previously analyzed in `EXP-U4`, `EXP-U4-ver`, and `EXP-U4-xen-e2e`; published at `proofs/xenproject__xen__viridian-stimer-overflow/README.md` (commit `435f9e1c623b`) and sent as a public `xen-devel` RFC on 12 Dec 2026 (`https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00923.html`, tracked in `advisories/UPSTREAM-STATUS.md:152`). Note that `EXP-U4`/`EXP-U4-ver` assumed `<viridian/>` enabled libxl defaults (non-zero `HVM_PARAM_VIRIDIAN`) without `stimer`; this audit additionally identified the libvirt `libxl_conf.c` `<viridian/>` omission and stubdom `HVMOP_set_param` enablement path.

### Comparison with r43
`diff -u /srv/lanes/xenwave/trees/r43/xen/arch/x86/hvm/viridian/time.c /srv/lanes/xenwave/trees/r44/xen/arch/x86/hvm/viridian/time.c` is empty. **`r43` (Xen 4.19.6-9) has the exact same code**, and `r43`'s `hvm_allow_set_param` (`xen/arch/x86/hvm/hvm.c:4232, 4271`) has the same `HVM_PARAM_VIRIDIAN` check.

### Variants
- `xenidx.py similar r44:xen/arch/x86/hvm/viridian/time.c:start_stimer -k 15`: top non-self hits checked: `stop_stimer`, `poll_stimer`, `stimer_expire`, `time_vcpu_thaw`, `time_vcpu_freeze`, `viridian_time_load_vcpu_ctxt` (all in `time.c`, no similar expiration arithmetic), `xen/common/sched/core.c:do_set_timer_op` (`2044-2078`, explicitly guards `timeout < 0` and `(offset > 0) && ((uint32_t)(offset >> 50) != 0)`), `xen/common/sched/core.c:vcpu_set_periodic_timer` (`2179-2190`, caller checks `period_ns >= MILLISECS(1)`), `xen/arch/x86/hvm/vpt.c:pt_save_timer` (`226-243`, only stops timers).
- `xenidx.py query --tree r44 "guest-controlled timer count or period multiplied to nanoseconds passed to set_timer without overflow check" -k 15`: checked `do_set_timer_op` (safe, clamped at `2^50` ns), `align_timer` (`xen/common/timer.c:543-549`, no `ASSERT`), `hpet_set_timer` (`xen/arch/x86/hvm/hpet.c:228-317`, scales 64-bit `diff` via `hpet_tick_to_ns` without a debug `ASSERT` crash, though relevant to Lead 02 below).

### Optional features / modes and Qubes defaults
- `CONFIG_VIRIDIAN`: default `y` in `xen/arch/x86/hvm/Kconfig:77-79`; built in Qubes `xen/.config` (`built=yes`). Guest cannot change.
- `CONFIG_DEBUG`: `# CONFIG_DEBUG is not set` in Qubes `xen/.config` (default `xen-hypervisor` package is release; `xen-hypervisor-debug` is an optional package in `qubes-vmm-xen/xen.spec.in:323`). Guest cannot change.
- `HVM_PARAM_VIRIDIAN` / `HVMPV_stimer`: `qubes-core-admin/templates/libvirt/xen.xml:83` emits `<viridian/>` for non-PV VMs; `libvirt` `v10.5.0`/`v12.8.0` `src/libxl/libxl_conf.c` ignores `VIR_DOMAIN_FEATURE_VIRIDIAN` and `libxl_create.c:358` defaults `u.hvm.viridian` to `false` (leaving `HVM_PARAM_VIRIDIAN == 0`, not yet confirmed on live dom0). An HVM guest itself cannot set `HVM_PARAM_VIRIDIAN` (`-EPERM` in `hvm.c:4177`), but a compromised stub domain targeting an HVM qube can set `HVMPV_stimer` when `HVM_PARAM_VIRIDIAN == 0` (`hvm.c:4137, 4195-4202, 4234-4239`).

### Ratings
- `defect: high` — Multiple concrete, guest-triggerable integer overflow, 32-bit truncation, and zero-division-result bugs in `start_stimer()` directly violate `ASSERT(expiration - now > 0)` (host panic on debug builds) and corrupt timer timeouts on release builds.
- `trigger under Qubes defaults: low` — Qubes ships release Xen (`CONFIG_DEBUG=n`), so the host `ASSERT` panic does not trigger on default installations (only guest-visible negative/immediate timer firing occurs on release builds), and enabling `HVMPV_stimer` additionally requires either a compromised HVM stub domain setting `HVM_PARAM_VIRIDIAN` (when initially 0) or manual `<hyperv><stimer/>` configuration.

---

## LEAD X44-0051-02 | xen/arch/x86/hvm/viridian/time.c:218 | Unchecked timeout multiplication and unbounded far-future deadline in start_stimer()

### Entry point and call chain
1. Guest WRMSR to `HV_X64_MSR_STIMER0_CONFIG`..`HV_X64_MSR_STIMER3_COUNT` -> `guest_wrmsr()` (`xen/arch/x86/msr.c:613-615`) -> `guest_wrmsr_viridian()` (`xen/arch/x86/hvm/viridian/viridian.c:348`) -> `viridian_time_wrmsr()` (`xen/arch/x86/hvm/viridian/time.c:379, 406`) -> `start_stimer()` (`time.c:145-224`).
2. `start_stimer()` (`time.c:218-223`) computes `timeout` and installs the deadline on `v->processor` via `migrate_timer(&vs->timer, v->processor)` and `set_timer(&vs->timer, timeout + NOW())` (`xen/common/timer.c:314-329`).
3. On timer softirq (`timer_softirq_action()`, `xen/common/timer.c:525-536`), if `vs->timer` is the earliest timer on that pCPU (`heap[1]`), Xen calls `reprogram_timer(this_cpu(timer_deadline))` (`xen/arch/x86/apic.c:1211-1224`), which in TSC-deadline mode (`tdt_enabled`) calls `wrmsrl(MSR_IA32_TSC_DEADLINE, stime2tsc(timeout))` (`xen/arch/x86/time.c:1179-1199` -> `scale_delta()`, `xen/arch/x86/time.c:136-151`).

### What the attacker controls and what goes wrong
Even when `expiration - now > 0` holds cleanly, `start_stimer()` performs an unchecked multiplication by `100ULL` into signed `s_time_t` (`int64_t`) and passes `timeout + NOW()` directly to `set_timer()` without overflow checks or upper-bound clamping:

```c
// xen/arch/x86/hvm/viridian/time.c:215-224
    ASSERT(expiration - now > 0);

    vs->expiration = expiration;
    timeout = (expiration - now) * 100ULL;

    vs->started = true;
    clear_bit(stimerx, &vv->stimer_pending);
    migrate_timer(&vs->timer, v->processor);
    set_timer(&vs->timer, timeout + NOW());
```

Downstream in `xen/arch/x86/time.c:136-151, 156-176, 1179-1199`:
```c
// xen/arch/x86/time.c:136-151
static uint64_t scale_delta(uint64_t delta, const struct time_scale *scale)
{
    uint64_t product;

    if ( scale->shift < 0 )
        delta >>= -scale->shift;
    else
        delta <<= scale->shift;

    asm (
        "mulq %2 ; shrd $32,%1,%0"
        : "=a" (product), "=d" (delta)
        : "rm" (delta), "0" ((u64)scale->mul_frac) );

    return product;
}
```
```c
// xen/arch/x86/time.c:1179-1199
uint64_t stime2tsc(s_time_t stime)
{
    const struct cpu_time *t = &this_cpu(cpu_time);
    s_time_t stime_delta = stime - t->stamp.local_stime;
    uint64_t delta = 0;

    if ( stime_delta > 0 )
    {
        struct time_scale sys_to_tsc = scale_reciprocal(t->tsc_scale);

        delta = scale_delta(stime_delta, &sys_to_tsc);
    }

    return t->stamp.local_tsc + delta;
}
```

Two distinct failure modes occur:
- `s_time_t` overflow in `start_stimer()` (`time.c:218, 223`): any `expiration - now > INT64_MAX / 100` (`0x0147ae147ae147aeULL`) overflows `(expiration - now) * 100ULL` modulo `2^64` into negative or wrapped `s_time_t`, and any positive `timeout > STIME_MAX - NOW()` overflows `timeout + NOW()` (signed 64-bit overflow UB).
- Unbounded far-future positive deadline (`< STIME_MAX`) wrapping `stime2tsc()` -> `scale_delta()`: a guest chooses `vs->count` so `expiration - now` is e.g. `0x00a3d70a3d70a3d7ULL` (`(1ULL << 62) / 100`), giving `timeout ≈ 2^62` ns and `expires = timeout + NOW() < STIME_MAX` (no overflow in `start_stimer()` itself). On any CPU running >1 GHz, `t->tsc_scale.shift <= -1`, so `scale_reciprocal()` (`x86/time.c:163-168`) yields `sys_to_tsc.shift >= +2`. When `vs->timer` is the earliest timer on a non-zero pCPU (note `calibration_timer` is pinned to CPU 0 at `x86/time.c:1909, 2618`), `scale_delta(stime_delta, &sys_to_tsc)` executes `delta <<= scale->shift` (`x86/time.c:143`), shifting off the high bits so `delta` becomes `0` (or very small) and `stime2tsc()` returns `t->stamp.local_tsc + delta <= current TSC`. Writing that past TSC value to `MSR_IA32_TSC_DEADLINE` (`apic.c:1222`) raises an immediate LAPIC timer interrupt; `timer_softirq_action()` sees `vs->timer.expires > now`, leaves it on the heap, and calls `reprogram_timer()` with the same `deadline` again.

Consequences:
- `shown`: On release builds (`# CONFIG_DEBUG is not set`) as well as debug builds, `timeout = (expiration - now) * 100ULL` and `timeout + NOW()` overflow `s_time_t` without clamping, and un-clamped positive deadlines around `2^62` ns (`2^(64 - sys_to_tsc.shift)`) shift to zero/small values in `scale_delta()` (`x86/time.c:143, 146`), causing `stime2tsc()` to return a past TSC deadline.
- `inferred` (and corroborated by earlier live E2E evidence in `EXP-U4-xen-e2e/SUMMARY.md:10`): when `vs->timer` is the earliest timer on a non-zero pCPU in TSC-deadline mode, the pCPU enters a continuous LAPIC timer interrupt storm / livelock (host DoS) until an earlier timer is placed on that pCPU's heap.

### Preconditions under Qubes defaults
- Domain type: HVM qube with `HVMPV_stimer` enabled, running a vCPU on a non-zero pCPU (`cpu != 0`, since `calibration_timer` runs every 1 s on CPU 0). Not reachable by PV or PVH qubes via this Viridian path.
- Host hardware / config: x86-64 host with TSC-deadline timer enabled (`tdt_enabled`, default on modern Intel/AMD CPUs) and CPU frequency >1 GHz (`sys_to_tsc.shift >= 2`, or `shrd $32` overflow at any frequency >1 GHz); affects shipped release Xen (`# CONFIG_DEBUG is not set`).
- Feature enablement / XSM: Same as `X44-0051-01` — `HVMPV_stimer` is not set by `templates/libvirt/xen.xml:83`; because libvirt `v10.5.0`/`v12.8.0` `libxl_conf.c` ignores `<viridian/>`, `HVM_PARAM_VIRIDIAN` starts at `0` (not live-verified on dom0 in this lane), allowing a compromised stub domain targeting an HVM qube to enable `HVMPV_stimer` via `HVMOP_set_param` (`xsm_hvm_param` uses `XSM_TARGET`, `dummy.h:551`).
- Could not establish from source alone: whether `HVM_PARAM_VIRIDIAN` is indeed `0` on live Qubes HVM domains (confirming stubdom enablement), and exact scheduler tick/timer presence on idle non-zero pCPUs under Qubes' credit2 scheduler configuration.

### Decisive observation for a lab test
1. On a release build (`CONFIG_DEBUG=n`) with `tdt_enabled` on a >1 GHz multi-core host and an HVM domain with `HVMPV_stimer` enabled, run a guest vCPU on pCPU `k != 0`, arm a Viridian stimer with a one-shot or periodic count producing `timeout ≈ 1ULL << (64 - sys_to_tsc.shift)` ns (e.g., `count ≈ (1ULL << 62) / 100` for a 2–4 GHz CPU where `shift == 2`), and halt/block the vCPU so `vs->timer` becomes `heap[1]` on pCPU `k`.
2. Observe whether pCPU `k` enters a continuous APIC timer interrupt livelock (spiking `apic_timer` perfcounter / watchdog soft lockup on pCPU `k`) and confirm on a default Qubes HVM qube whether a stubdom can set `HVM_PARAM_VIRIDIAN` to include `HVMPV_stimer`.

### Duplicate search
- Newest upstream tree (`/srv/qubes-lab/repos/xen`, 4.23-unstable): `git log -L 145,224:xen/arch/x86/hvm/viridian/time.c` shows `start_stimer()` lines 218 and 223 are unchanged since `a22f0de322` (2023) / `26fba3c85571` (2019). **Still unfixed upstream.**
- `xsa-history.tsv`: lists `XSA-472` and `XSA-504` on `time.c`; neither clamps `timeout` or prevents `stime2tsc()` overflow.
- Tracker (`/srv/qubes-lab/tracker`) and earlier lanes: **DUPLICATE / OVERLAP of `EXP-U4-02` (Viridian `start_stimer` clamp) and `EXP-U19-02` / `XEN-KITS-stime2tsc` (root-cause `stime2tsc()` overflow)**. Already documented at `proofs/xenproject__xen__viridian-stimer-overflow/README.md` (commit `435f9e1c623b`), `proofs/xenproject__xen__stime2tsc-overflow` (commit `6c56d05b5e2e`), `xen-devel` `msg00923` (12 Dec 2026), and queued as `XEN-KITS-stime2tsc` to `security@xenproject.org`.

### Comparison with r43
`diff -u` of `xen/arch/x86/hvm/viridian/time.c` between `r43` and `r44` is empty; `r43` has identical `start_stimer()` code. In `r43`, `stime2tsc()` (`xen/arch/x86/time.c:1153-1167`) has slightly older layout (`if ( stime_delta < 0 ) stime_delta = 0;`) but calls the same unchecked `scale_delta(stime_delta, &sys_to_tsc)` with `delta <<= scale->shift`, so **`r43` (Xen 4.19.6-9) is equally affected**.

### Variants
- `xenidx.py similar r44:xen/arch/x86/hvm/viridian/time.c:start_stimer -k 15`:
  - `xen/common/sched/core.c:do_set_timer_op` (`2044-2078`): checks `timeout < 0` and `(offset > 0) && ((uint32_t)(offset >> 50) != 0)`, clamping huge timeouts to `NOW() + MILLISECS(100)` — **safe** against `stime2tsc()` overflow.
  - `xen/common/sched/core.c:vcpu_set_periodic_timer` (`2179-2190`): caller validates minimum period `MILLISECS(1)`, does not clamp upper bound of `period_ns` (worth checking in sched chunk; outside X44-0051).
  - `xen/common/timer.c:set_timer` (`314-329`): stores arbitrary `s_time_t expires` without clamping.
- `xenidx.py query --tree r44 "guest-controlled timer count or period multiplied to nanoseconds passed to set_timer without overflow check" -k 15`:
  - `xen/arch/x86/apic.c:reprogram_timer` (`1211-1239`): sink calling `stime2tsc(timeout)` at line 1222 without checking whether `timeout - NOW()` exceeds `scale_delta()`'s non-overflowing range.
  - `xen/arch/x86/hvm/hpet.c:hpet_set_timer` (`228-317`): converts 64-bit guest `diff` via `hpet_tick_to_ns()` into `s_time_t diff_ns` and passes it to `create_periodic_time()` without a `2^50` ns cap (outside chunk X44-0051; note `EXP-U19-02` also identified `VCPUOP_set_singleshot_timer` as a default-guest path to `stime2tsc()`).

### Optional features / modes and Qubes defaults
- `CONFIG_VIRIDIAN`: default `y` (`xen/arch/x86/hvm/Kconfig:77-79`), built in Qubes `xen/.config`. Guest cannot change.
- `tdt_enabled` (APIC TSC-deadline mode): enabled by default on modern Intel/AMD x86-64 CPUs unless Xen is booted with `tdt=off`. Guest cannot change.
- `HVM_PARAM_VIRIDIAN` / `HVMPV_stimer`: `qubes-core-admin/templates/libvirt/xen.xml:83` emits `<viridian/>` for non-PV VMs; `libvirt` `v10.5.0`/`v12.8.0` `src/libxl/libxl_conf.c` ignores `VIR_DOMAIN_FEATURE_VIRIDIAN` and `libxl_create.c:358` defaults `u.hvm.viridian` to `false` (leaving `HVM_PARAM_VIRIDIAN == 0`, not live-verified on dom0). An HVM guest itself cannot set `HVM_PARAM_VIRIDIAN` (`-EPERM` at `hvm.c:4177`), but a compromised stub domain targeting an HVM qube can set `HVMPV_stimer` when `HVM_PARAM_VIRIDIAN == 0` (`hvm.c:4137, 4195-4202, 4234-4239`).

### Ratings
- `defect: high` — Unchecked multiplication overflow and unbounded far-future deadlines from `start_stimer()` reach `stime2tsc()`/`scale_delta()` on release Xen builds, causing a host pCPU LAPIC timer interrupt livelock (host DoS).
- `trigger under Qubes defaults: medium` — Affects shipped release Xen (`CONFIG_DEBUG=n`) on standard >1 GHz x86-64 hardware with `tdt_enabled`, but reaching this Viridian path under Qubes defaults requires a compromised HVM stub domain enabling `HVMPV_stimer` via `HVMOP_set_param` (contingent on `HVM_PARAM_VIRIDIAN == 0` at domain creation) together with a cooperating HVM guest, or an explicit `<hyperv><stimer state='on'/>` config.
