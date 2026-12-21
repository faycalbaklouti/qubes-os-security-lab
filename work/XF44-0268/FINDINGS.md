# Findings — X44-0268

No guest-reachable security vulnerabilities were found in chunk `X44-0268` (`xen/arch/x86/cpu/mcheck/mce.c:1262-1910`, tree `r44`). All 8 functions remain non-G (dom0, host hardware `#MC`, or BSP boot only).

Three clear memory-safety defects reachable only by dom0 or host hardware `#MC` are recorded below as `code-note` leads (not security issues under the Qubes OS threat model).

## LEAD X44-0268-01 | xen/arch/x86/cpu/mcheck/mce.c:1453 | code-note: do_mca(XEN_MC_physcpuinfo) overflows log_cpus heap buffer when ncpus < num_online_cpus()

**Classification:** `code-note` (not security; dom0 only).

**Defect description:**
In `do_mca()` under `case XEN_MC_physcpuinfo`, `log_cpus` is allocated with `nlcpu = min(num_online_cpus(), (int)mc_physcpuinfo.nat->ncpus)` elements of `xen_mc_logical_cpu_t` (304 bytes each on x86_64), and then `on_each_cpu()` invokes `do_mc_get_cpu_info(log_cpus)` across all `num_online_cpus()` online CPUs without passing `nlcpu` or holding `get_cpu_maps()`:

```c
/* xen/arch/x86/cpu/mcheck/mce.c:1441-1463 */
    case XEN_MC_physcpuinfo:
        mc_physcpuinfo.nat = &op->u.mc_physcpuinfo;
        nlcpu = num_online_cpus();

        if ( !is_pv_32bit_vcpu(v)
             ? !guest_handle_is_null(mc_physcpuinfo.nat->info)
             : !compat_handle_is_null(mc_physcpuinfo.cmp->info) )
        {
            xen_mc_logical_cpu_t *log_cpus;

            if ( mc_physcpuinfo.nat->ncpus <= 0 )
                return x86_mcerr("do_mca cpuinfo: ncpus <= 0",
                                 -EINVAL);
            nlcpu = min(nlcpu, (int)mc_physcpuinfo.nat->ncpus);
            log_cpus = xzalloc_array(xen_mc_logical_cpu_t, nlcpu);
            if ( log_cpus == NULL )
                return x86_mcerr("do_mca cpuinfo", -ENOMEM);
            on_each_cpu(do_mc_get_cpu_info, log_cpus, 1);
            if ( !is_pv_32bit_vcpu(v)
                 ? copy_to_guest(mc_physcpuinfo.nat->info, log_cpus, nlcpu)
                 : copy_to_compat(mc_physcpuinfo.cmp->info, log_cpus, nlcpu) )
                ret = -EFAULT;
            xfree(log_cpus);
        }
```

In `do_mc_get_cpu_info()` (`xen/arch/x86/cpu/mcheck/mce.c:949-1011`), each online CPU counts all lower-numbered online CPUs into `cindex` (`0 .. num_online_cpus() - 1`) and writes a full 304-byte `xen_mc_logical_cpu_t` record to `&log_cpus[cindex]` without any upper-bound check:

```c
/* xen/arch/x86/cpu/mcheck/mce.c:962-971 */
    while ( cpn >= 0 )
    {
        if ( cpu_online(cpn) )
            cindex++;
        cpn--;
    }

    xcp = &log_cpus[cindex];
    c = &cpu_data[cpu];
    xcp->mc_cpunr = cpu;
```

Two out-of-bounds Xen heap write conditions result:
1. **Deterministic mismatch:** On any SMP host (`num_online_cpus() >= 2`), if dom0 supplies a non-NULL `info` handle and `0 < mc_physcpuinfo.ncpus < num_online_cpus()`, `log_cpus` has only `ncpus` slots while `on_each_cpu()` writes `num_online_cpus()` slots, overflowing the Xen heap buffer by `(num_online_cpus() - ncpus) * 304` bytes.
2. **CPU hotplug race:** `do_mca()` does not call `get_cpu_maps()` across `num_online_cpus()` (`mce.c:1443`) and `on_each_cpu()` (`mce.c:1457`), so a concurrent CPU online between those lines increases the number of CPUs executing `do_mc_get_cpu_info()` past `nlcpu`, causing the same out-of-bounds heap write even when dom0 passed `ncpus >= num_online_cpus()`.

(Separately, because `mc_physcpuinfo.nat->ncpus` is `uint32_t`, values `>= 0x80000000U` pass `ncpus <= 0`, wrap negative on `(int)mc_physcpuinfo.nat->ncpus`, and fail `_xzalloc_array()`'s `num > UINT_MAX / size` overflow check with `-ENOMEM` instead of `-EINVAL`.)

**Path:**
- `pv_hypercall()` (`xen/arch/x86/pv/hypercall.c:22`, `call_handlers_pv64`, `xen/include/hypercall-defs.c:294`)
- `do_mca()` (`xen/arch/x86/cpu/mcheck/mce.c:1337`), gated by `xsm_do_mca(XSM_PRIV)` (`mce.c:1362`)
- `case XEN_MC_physcpuinfo:` (`mce.c:1441-1463`) -> `on_each_cpu(do_mc_get_cpu_info, log_cpus, 1)` (`mce.c:1457`)
- `do_mc_get_cpu_info()` (`mce.c:949-1011`, writes `&log_cpus[cindex]` at `:969-1010`).

**Preconditions and Qubes OS defaults:**
- `CONFIG_PV=y` (enabled in Qubes `xen/.config`).
- `CONFIG_XSM` is disabled (`# CONFIG_XSM is not set` in Qubes `xen/.config`), so `xsm_do_mca(XSM_PRIV)` (`xen/include/xsm/dummy.h:613-617`) requires `is_control_domain(current->domain)` (dom0 only).
- Host must have at least 2 online CPUs (`num_online_cpus() >= 2`), and dom0 must invoke `XEN_MC_physcpuinfo` with a non-NULL `info` handle and `0 < ncpus < num_online_cpus()` (or race CPU hot-add).
- Standard dom0 Linux (`drivers/xen/mcelog.c`) queries `ncpus` with a NULL `info` handle first and passes back the returned count; `tools/misc/xen-mceinj.c:167-179` passes a NULL `info` handle.

**Duplicate search and variants:**
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`):** lines `1441-1470` are byte-identical to `r44` (`git log -L 1441,1470:xen/arch/x86/cpu/mcheck/mce.c` shows last modification `9fdad93087`, `x86/MCE: avoid leaking stack data`). Bug is still present upstream.
- **`r43` tree:** identical code in `do_mca()` `XEN_MC_physcpuinfo` and `do_mc_get_cpu_info()`.
- **`xsa-history.tsv`:** no XSAs recorded for `xen/arch/x86/cpu/mcheck/mce.c` (`-`).
- **Tracker (`/srv/qubes-lab/tracker`):** no existing advisory or lead for `XEN_MC_physcpuinfo` or `do_mc_get_cpu_info` (only access-control probe logs confirming `-EPERM` for unprivileged domains).
- **Variant search (`xenidx.py`):** checked `xenidx.py similar r44:xen/arch/x86/cpu/mcheck/mce.c:do_mca` and `xenidx.py query --tree r44 "on_each_cpu writes into array allocated smaller than num_online_cpus"` (top hits: `on_each_cpu`, `on_selected_cpus`, `init_percpu_area`, `numa_init_array`, `cpu_percpu_callback`); none share this `min(num_online_cpus(), caller_count)` allocation-vs-`on_each_cpu` mismatch.

**Ratings:**
- `defect: high` — deterministic out-of-bounds Xen heap write (`304` bytes per excess online CPU) past an `xzalloc_array()` buffer.
- `trigger under Qubes defaults: low` — strictly dom0-only (`xsm_do_mca(XSM_PRIV)`), unreachable by HVM/PVH qubes, PV64 stub domains, or driver domains, and normal dom0 callers do not pass a truncated `ncpus` with a non-NULL `info` buffer.
- Confidence: `high` (directly verified in `mce.c:949-1011,1441-1463` and x86_64 struct size `sizeof(xen_mc_logical_cpu_t) == 304`).

---

## LEAD X44-0268-02 | xen/arch/x86/cpu/mcheck/mce.c:1490 | code-note: do_mca(XEN_MC_msrinject) lacks upper bound on mcinj_count, causing stack overflow and over-read

**Classification:** `code-note` (not security; dom0 only).

**Defect description:**
In `do_mca()` under `case XEN_MC_msrinject`, `mc_msrinject` aliases `&op->u.mc_msrinject` inside stack-local `struct xen_mc curop` (`mce.c:1340`). On x86_64, `sizeof(struct xen_mc) == 152`, and `u.mc_msrinject.mcinj_msr[MC_MSRINJ_MAXMSRS]` (`MC_MSRINJ_MAXMSRS == 8`, `128` bytes) ends at byte `152` — the exact end of `curop` on `do_mca()`'s stack frame.

`do_mca()` checks only `mcinj_count == 0` (`mce.c:1490`) and never validates `mcinj_count <= MC_MSRINJ_MAXMSRS`:

```c
/* xen/arch/x86/cpu/mcheck/mce.c:1490-1544 */
        if ( mc_msrinject->mcinj_count == 0 )
            return 0;

        if ( mc_msrinject->mcinj_flags & MC_MSRINJ_F_GPADDR )
        {
            ...
            for ( i = 0, msr = &mc_msrinject->mcinj_msr[0];
                  i < mc_msrinject->mcinj_count;
                  i++, msr++ )
            {
                gaddr = msr->value;
                gfn = PFN_DOWN(gaddr);
                mfn = mfn_x(get_gfn(d, gfn, &t));

                if ( mfn == mfn_x(INVALID_MFN) )
                {
                    put_gfn(d, gfn);
                    rcu_unlock_domain(d);
                    return x86_mcerr("do_mca inject: bad gfn %#lx of domain %d",
                                     -EINVAL, gfn, domid);
                }

                msr->value = pfn_to_paddr(mfn) | (gaddr & (PAGE_SIZE - 1));

                put_gfn(d, gfn);
            }

            rcu_unlock_domain(d);
        }

        if ( !x86_mc_msrinject_verify(mc_msrinject) )
            return x86_mcerr("do_mca inject: illegal MSR", -EINVAL);

        add_taint(TAINT_ERROR_INJECT);

        on_selected_cpus(cpumask_of(target), x86_mc_msrinject,
                         mc_msrinject, 1);
```

Neither `x86_mc_msrinject_verify()` (`mce.c:1132`) nor `x86_mc_msrinject()` (`mce.c:1239`) checks `mci->mcinj_count <= MC_MSRINJ_MAXMSRS` either. When dom0 supplies `mcinj_count > 8`:
1. **Out-of-bounds Xen stack WRITE:** With `MC_MSRINJ_F_GPADDR` set, the loop at `mce.c:1512-1531` walks `msr++` past `curop` across `do_mca()`'s stack frame and caller frames, reading each 16-byte out-of-bounds slot's `.value` as a GFN of `mcinj_domid` and overwriting `msr->value` in place on the Xen stack at `mce.c:1528` whenever `get_gfn()` returns a valid MFN.
2. **Out-of-bounds Xen stack READ:** Even without `MC_MSRINJ_F_GPADDR`, `x86_mc_msrinject_verify()` (`mce.c:1132-1197`) reads `mci->mcinj_msr[i].reg` out of bounds past `curop` (printing rejected 64-bit stack words via `printk` at `mce.c:1196`, or faulting off the end of the Xen stack page for large `mcinj_count`), and if out-of-bounds entries pass verification, `x86_mc_msrinject()` (`mce.c:1239-1251`) also reads out-of-bounds stack words and passes them to `wrmsrl()` or `intpose_add()`.

**Path:**
- `pv_hypercall()` (`xen/arch/x86/pv/hypercall.c:22`, `xen/include/hypercall-defs.c:294`)
- `do_mca()` (`xen/arch/x86/cpu/mcheck/mce.c:1337`), gated by `xsm_do_mca(XSM_PRIV)` (`mce.c:1362`)
- `case XEN_MC_msrinject:` (`mce.c:1472-1545`) -> loop at `mce.c:1512-1531` (stack OOB read/write with `MC_MSRINJ_F_GPADDR`), `x86_mc_msrinject_verify()` (`mce.c:1132`, stack OOB read), and `x86_mc_msrinject()` (`mce.c:1239`, stack OOB read).

**Preconditions and Qubes OS defaults:**
- `CONFIG_PV=y` (enabled in Qubes `xen/.config`).
- `CONFIG_XSM` is disabled (`# CONFIG_XSM is not set`), so `xsm_do_mca(XSM_PRIV)` restricts the call to dom0 (`is_control_domain`).
- Host must have MCE initialized (`mca_allbanks && mca_allbanks->num`, true by default since `opt_mce = true` at `mce.c:33`) and an online target CPU with `nr_mce_banks > 0`.
- Dom0 must pass `mcinj_count > MC_MSRINJ_MAXMSRS` (`8`). The only caller in Xen `tools/` is the manual root test utility `tools/misc/xen-mceinj.c`, which flushes when `mcinj_count == MC_MSRINJ_MAXMSRS` (`xen-mceinj.c:270`).

**Duplicate search and variants:**
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`):** lines `1472-1545` are byte-identical to `r44` (`git log -L 1472,1545` last touched in `37c709a16f`, `x86: don't pointlessly use get_domain_by_id()`). Bug is still present upstream.
- **`r43` tree:** identical missing upper-bound check in `do_mca()`, `x86_mc_msrinject_verify()`, and `x86_mc_msrinject()`.
- **`xsa-history.tsv`:** no XSAs recorded for `xen/arch/x86/cpu/mcheck/mce.c` (`-`).
- **Tracker (`/srv/qubes-lab/tracker`):** no existing advisory or lead mentioning `mcinj_count` or `MC_MSRINJ_MAXMSRS`.
- **Variant search (`xenidx.py`):** checked `xenidx.py similar r44:xen/arch/x86/cpu/mcheck/mce.c:do_mca` (flagged the sibling helpers `x86_mc_msrinject_verify` at `:1132` and `x86_mc_msrinject` at `:1239`, both sharing the unbounded `mci->mcinj_count` loop) and `xenidx.py query --tree r44 "loop over fixed size array in hypercall struct without upper bound check on count"`. No other `do_mca()` subcommand has a caller-supplied count indexing a fixed-size inline array.

**Ratings:**
- `defect: high` — missing upper-bound validation on a 32-bit caller count indexing an 8-element array at the end of a stack-local hypercall union (`curop`), yielding both stack buffer over-read and (under `MC_MSRINJ_F_GPADDR`) in-place Xen stack corruption.
- `trigger under Qubes defaults: low` — strictly dom0-only (`xsm_do_mca(XSM_PRIV)`), unreachable by HVM/PVH qubes, PV64 stub domains, or driver domains, and no automated Qubes service calls `XEN_MC_msrinject`.
- Confidence: `high` (directly verified in `mce.c:1132,1239,1340,1490-1544` and `xen-mca.h:352-360` with `sizeof(struct xen_mc) == 152` and `endof(u.mc_msrinject) == 152`).

---

## LEAD X44-0268-03 | xen/arch/x86/cpu/mcheck/mce.c:1762 | code-note: mce_action walks mc_info by mic->size without entry count, reading past mc_info into uninitialized memory

**Classification:** `code-note` (not security; host hardware `#MC` / dom0 only).

**Defect description:**
`mce_action()` walks `struct mc_info` entries by advancing `mic = x86_mcinfo_next(mic)` until `mic->size == 0`, without tracking `x86_mcinfo_nentries(local_mi)` or checking that `mic` remains within `local_mi`:

```c
/* xen/arch/x86/cpu/mcheck/mce.c:1760-1765 */
    /* Processing bank information */
    x86_mcinfo_lookup(mic, local_mi, MC_TYPE_BANK);

    for ( ; bank_result != MCER_RESET && mic && mic->size;
          mic = x86_mcinfo_next(mic) )
    {
```

Unlike `x86_mcinfo_lookup()` (`xen/include/public/arch-x86/xen-mca.h:295`), which bounds traversal by `x86_mcinfo_nentries(mi)`, this loop relies on a trailing zero `mic->size` sentinel after the final entry. That sentinel is absent in valid telemetry produced by `x86_mcinfo_reserve()` (`mce.c:829-858`, chunk `X44-0267`) and `mctelem_init()` (`mctelem.c:324-352`):

1. `sizeof(struct mc_info) == 768` (`offsetof(mi_data) == 8`, `sizeof(mi_data) == 760`).
2. `mctelem_init(sizeof(struct mc_info))` rounds `datasz = (768 & ~0xf) + 0x10 = 784` bytes (`mctelem.c:330`) and allocates `datarr = xvmalloc_array(char, MC_NENT, datasz)` (`mctelem.c:334`), which does **not** zero the backing memory.
3. `mcinfo_clear(mci)` (`mce.c:824`) zeroes only `sizeof(struct mc_info)` = `768` bytes (`0..767`), leaving bytes `768..783` of `tep->mcte_data` uninitialized.
4. `x86_mcinfo_reserve()` (`mce.c:842`) computes `end1 = (uint8_t *)mic_base + sizeof(struct mc_info)` where `mic_base = (uint8_t *)mi + 8` (`mi->mi_data`), placing `end1` at **`mi + 776`** (8 bytes past `sizeof(struct mc_info)`).
5. On Intel systems with `MCG_EXT_P` (`nr_intel_ext_msrs > 0`) and `MCG_STATUS_EIPV` set, `mcheck_mca_logout()` populates `mcinfo_global` (`32` bytes, `mi + 8..40`), `mcinfo_extended` (`520` bytes, `mi + 40..560`), and 4 `mcinfo_bank` entries (`4 * 48 = 192` bytes, `mi + 560..752`). During `mce_delayed_action()` -> `mce_action()`, if a recoverable SRAO/SRAR memory error runs `mc_memerr_dhandler()` -> `mci_action_add_pageoffline()` (`mcaction.c:16`), `x86_mcinfo_reserve(mi, sizeof(struct mcinfo_recovery) [24], MC_TYPE_RECOVERY)` checks `end2 = mi + 752 + 24 = mi + 776 <= end1 (mi + 776)` and succeeds — writing 8 bytes past `struct mc_info` into `mcte_data[768..775]`.
6. When `mce_action()` steps past that `mcinfo_recovery` entry, `mic = x86_mcinfo_next(mic)` advances `mic` to `mi + 776` (8 bytes beyond `struct mc_info`, into the unzeroed `mcte_data[776..783]` tail) and dereferences `mic->size` (`mce.c:1762`). If the uninitialized `uint16_t` at `mi + 778` is non-zero, `mce_action()` continues walking out of bounds across adjacent `mctelem` slots or past the end of `datarr`.

(Note: `x86_mcinfo_dump()` at `mce.c:943-944`, outside this chunk, uses the same `mic->size == 0` sentinel without checking `mi_nentries`.)

**Path:**
- Hardware `#MC` (`do_machine_check()` -> `mcheck_cmn_handler()` at `mce.c:440`) or dom0 `do_mca(XEN_MC_msrinject + XEN_MC_mceinject / XEN_MC_inject_v2)` (`mce.c:1337,1362`)
- `raise_softirq(MACHINE_CHECK_SOFTIRQ)` (`mce.c:540`) -> `mce_softirq()` (`mce.c:1826,1871,1874`)
- `mctelem_process_deferred()` (`mctelem.c:207,252`) -> `mce_delayed_action()` (`mce.c:1790,1795`)
- `mce_action()` (`mce.c:1727,1762-1763`) calling `intel_srao_dhandler()`/`intel_srar_dhandler()` -> `mc_memerr_dhandler()` -> `mci_action_add_pageoffline()` -> `x86_mcinfo_reserve()` (`mce.c:842`).

**Preconditions and Qubes OS defaults:**
- Host hardware `#MC` (with `opt_mce = true`, the default) or dom0 `do_mca` injection (`xsm_do_mca(XSM_PRIV)`). Unreachable by HVM/PVH qubes, PV64 stub domains, or driver domains under Qubes defaults.
- Requires Intel CPU with `MCG_EXT_P` (`nr_intel_ext_msrs > 0`), `MCG_STATUS_EIPV` set, 4 valid error banks logged in the same `#MC`, and at least one recoverable SRAO/SRAR memory error appending a `mcinfo_recovery` entry (`32 + 520 + 4*48 + 24 = 768` bytes in `mi_data`, reaching `mi + 776`).

**Duplicate search and variants:**
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`):** `mce_action()` (`mce.c:1727-1783`), `x86_mcinfo_reserve()` (`mce.c:829-858`), and `mctelem_init()` (`mctelem.c:324-352`) are unchanged from `r44`. Bug is still present upstream.
- **`r43` tree:** identical code in `mce_action()`, `x86_mcinfo_reserve()`, and `mctelem_init()`.
- **`xsa-history.tsv`:** no XSAs recorded for `xen/arch/x86/cpu/mcheck/mce.c` (`-`).
- **Tracker (`/srv/qubes-lab/tracker`):** no existing advisory or lead for `mce_action` or `x86_mcinfo_reserve` bounds mismatch.
- **Variant:** `x86_mcinfo_dump()` (`mce.c:943-944`, chunk `X44-0267`) uses the same unbounded `mic->size == 0` traversal.

**Ratings:**
- `defect: medium` — out-of-bounds read past `struct mc_info` into uninitialized `xvmalloc_array` slack bytes (and potentially across subsequent `mctelem` buffers if non-zero), triggered by the combination of `mce_action()` omitting `mi_nentries` bounds checking, `x86_mcinfo_reserve()` (`mce.c:842`) over-calculating `end1` by 8 bytes, and `mctelem_init()` (`mctelem.c:334`) not zero-initializing `datarr`.
- `trigger under Qubes defaults: low` — hardware `#MC` / dom0-only path, unreachable by untrusted guests, and requires a rare multi-bank Intel `#MC` with `EIPV` and SRAO/SRAR recovery filling `mi_data` to exactly 768 bytes (`mi + 776`).
- Confidence: `high` (all struct sizes verified with `gcc` on x86_64: `mcinfo_global=32`, `mcinfo_extended=520`, `mcinfo_bank=48`, `mcinfo_recovery=24`, `mc_info=768`, `offsetof(mi_data)=8`, `mctelem datasz=784`).

---

## Non-lead dom0-only code hygiene notes

The following dom0-only / host-only defects were observed during the line-by-line review of `mce.c:1262-1910` and excluded from `## LEAD` because they are neither guest-reachable nor memory-safety bugs (or belong to another file):

1. `mce.c:1600-1607` (`do_mca`, `XEN_MC_inject_v2`): leaks `cpumask_var_t cmv` when `!broadcast` and an online CPU in `cpumap` has `!per_cpu(nr_mce_banks, target)`, because `if ( ret ) break;` exits the `switch` before `free_cpumask_var(cmv)` at line 1657.
2. `mce.c:1595-1597,1615,1626` (`do_mca`, `XEN_MC_inject_v2`): when `cpumap` intersects `&cpu_online_map` but also includes offline CPUs (`!cpumask_subset(cpumap, &cpu_online_map)`), `do_mca()` logs a `dprintk` and passes the unmasked `cpumap` to `on_selected_cpus()` (`XEN_MC_INJECT_TYPE_MCE`), hitting `ASSERT(cpumask_subset(selected, &cpu_online_map))` in debug builds (`xen/common/smp.c:54`) and spinning forever in `while ( !cpumask_empty(&call_data.selected) )` in release builds (and sends CMCI IPIs to offline CPUs in `XEN_MC_INJECT_TYPE_CMCI`). `XEN_MC_msrinject` (`mce.c:1482,1542`) and `XEN_MC_mceinject` (`mce.c:1557,1568`) also check `cpu_online(target)` without `get_cpu_maps()`.
3. `mce.c:1572-1660` (`do_mca`, `XEN_MC_inject_v2`): omits `add_taint(TAINT_ERROR_INJECT)` (unlike `XEN_MC_msrinject` and `XEN_MC_mceinject`) and calls `send_IPI_self(cmci_apic_vector)` with IRQs enabled (already noted in `XF44-0185`).
4. `mce.c:1505,1509,1525` (`do_mca`, `XEN_MC_msrinject`): pass undeclared identifier `domid` to `x86_mcerr()` (compiles only because `x86_mcerr` is stubbed out under `#if 0` at `mce.c:56`).
5. `mce.c:1278-1326,1460` (`do_mca`, `XEN_MC_physcpuinfo` compat): `struct mcinfo_logical_cpu` has no `CHECK_mcinfo_logical_cpu` assertion in `mce.c` (dead under Qubes since `CONFIG_PV32` is disabled).
6. `mce.c:1395-1425` (`do_mca`, `XEN_MC_fetch`) + `mctelem.c:312-322,509-545`: a concurrent `XEN_MC_fetch` holding `mcte_refcnt == 2` across `copy_to_guest()` (with `processing_lock` released) racing with two `XEN_MC_ACK` calls for the same `fetch_id` decrements `mcte_refcnt` to 0 in `mctelem_ack()`, returning the static pool slot to `mctc_free` mid-copy and tripping `BUG_ON(tep != mctctl.mctc_processing_head[which])` in `mctelem_consume_oldest_end()` (`mctelem.c:315`; root cause in `mctelem.c`).
7. `mce.c:1749` (`mce_action`): calls `printk(KERN_ERR ...)` when `MC_TYPE_GLOBAL` is absent despite the `/* Maybe called in MCE context, no lock, no printk */` comment above the function.
