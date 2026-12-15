# Item 3: xenoprof (review notes)

Tree: Xen 4.19.6 + Qubes `release4.3` `9a0e6ec`; `CONFIG_XENOPROF=y` in Qubes' `config` (line 82). Files: `common/xenoprof.c` 1-977, `common/compat/xenoprof.c` 1-42 (included from `xenoprof.c:964-967`; `compat_xenoprof_op` is compiled but unreachable: `xenoprof_op` is `-` for HVM in `hypercall-defs.c:269` and PV32 isn't built), `arch/x86/oprofile/xenoprof.c` 1-106, `nmi_int.c` 1-483, `backtrace.c` 1-145, `op_model_ppro.c` 1-346; `op_model_athlon.c` (547) and `op_model_p4.c` (721) were skimmed for guest-controlled inputs only (they act during a dom0 profiling session or in the passive hooks, which only VMX calls). Upstream removed xenoprof in `staging` `69e8aaf9cc`; Qubes `main` (4.22) has no xenoprof.

## What an unprivileged PV domain (a stubdomain) can do

No profiling session ever runs on Qubes (dom0 would have to start one), so `xenoprof_state` stays `XENOPROF_IDLE` and `xenoprof_primary_profiler` stays NULL.

| Sub-op | Gate | Effect for a stubdomain |
|---|---|---|
| any non-`NONPRIV_OP` | `current->domain == xenoprof_primary_profiler` (`xenoprof.c:719-738`) | `-EPERM` |
| `XENOPROF_init` | NONPRIV | copies a CPU-type string, bounded `strlcpy` to 64 bytes (`nmi_int.c:476-483`); `is_primary` only for the hardware domain (`xenoprof.c:665-669`) |
| `XENOPROF_get_buffer` | NONPRIV | first call allocates the domain's buffer, at most 32 xenheap pages plus small structs (`xenoprof.c:239-326`, cap at `:282-285`), cleared before sharing (`:299-300`, the XSA-313 info-leak fix), shared RW with the domain once (`:183-206`; a second share fails `-EBUSY`); also takes global PMU ownership (`:756-759`) |
| `XENOPROF_enable_virq` | NONPRIV | `xenoprof_reset_buf(current->domain)`: unthrottled `printk` if no buffer (`:165-170`; known, advisory 45 patch `0003`), otherwise zeroes its own head/tail; `set_active` returns `-EPERM` unless dom0 put it on the active list (`:359-377`) |
| `XENOPROF_disable_virq` | NONPRIV | `reset_active` returns `-EPERM` for a domain not on the active list (`:379-402`, `:897-898`), so nothing is unshared or released |

Samples are written only into buffers of profiled (active or passive) domains (`xenoprof_log_event`, `:582-642`), which needs dom0. Even then Xen uses its own copy of `event_size` and bounds-checks head/tail read from the shared page (`:535-544`, `:610-612`), which is the XSA-313 "limit consumption of shared buffer data" fix. With `max_samples <= 0` the clamp and `event_size = 0` make every sample a "corrupted buffer" no-op (`:540-544`).

## Observations (tracker-only, no security impact demonstrated)

1. PMU ownership: `XENOPROF_get_buffer` sets the global `pmu_owner` to `PMU_OWNER_XENOPROF` when free (`xenoprof.c:100-119`, `:756`), and a domain that isn't on the active list can never release it (`disable_virq` returns before `release_pmu_ownership`, `:897-901`). Any PV domain can therefore keep HVM vPMU from being used for the rest of the boot. vPMU is off by default in Qubes (`opt_vpmu_enabled`, `cpu/vpmu.c:33`, `:647`) and upstream marks it "Supported, Not security supported" (`SUPPORT.md:847-851`). DoS of an optional feature only.
2. HVM/PVH-reachable passive-domain MSR path on Intel: `vmx_msr_read_intercept` sends reads of `MSR_P6_EVNTSEL(4..7)` to `default:` because its explicit vPMU cases stop at `EVNTSEL(3)` (`hvm/vmx/vmx.c:3400` vs the write side's `EVNTSEL(7)` at `:3715`); `default:` calls `passive_domain_do_rdmsr` (`:3410`). On CPUs whose arch-perfmon leaf reports more than 4 counters (`nmi_int.c:378-387`, `op_model_ppro.c:297-317`, `OP_MAX_COUNTER` 8), `passive_domain_msr_op_checks` (`nmi_int.c:43-57`) runs `ppro_allocate_msr` for that vCPU: it allocates `num_counters` pairs, sets `vpmu->context` to them and clears the vPMU flags (`op_model_ppro.c:229-240`). With vPMU off (the Qubes default) the array is only used by the passive load/save hooks, the guest reads 0, and it is freed in `vmx_vcpu_destroy` (`vmx.c:681`). With vPMU on it overwrites an existing vPMU context pointer (a leak; vPMU is not security supported). `staging` has the same read/write range asymmetry (`vmx.c:3501` vs `:3812`) but no passive hook (xenoprof removed), so this path exists only in xenoprof builds such as Qubes 4.19.
3. The `printk` in `xenoprof_reset_buf` is advisory 45 patch `0003` (known).

Recommendation already in the tracker (advisory 45, verify-carbon-p1 review): build Qubes R4.3 Xen with `CONFIG_XENOPROF=n`. This lane adds two concrete reasons: the PV surface above, and the HVM/PVH MSR path in observation 2, which the hypercall table alone doesn't show.

## XSA-313 comparison

XSA-313 ("multiple xenoprof issues", in the 4.19.6 base per EXP-U24's table) fixed (a) uncleared buffers shared with unprivileged guests and (b) trust in guest-writable head/tail/size. Both fixes are present in the shipped tree (`xenoprof.c:299-300`, `:535-544`). No new variant found.
