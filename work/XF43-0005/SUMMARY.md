# Summary — XF43-0005 (Chunk X43-0005)

Chunk: `X43-0005` | tree `r43` (Xen 4.19.6 + Qubes `release4.3` rel 9) | class `G` | 1,175 lines | 50 functions across `xen/arch/x86/oprofile/{backtrace.c,nmi_int.c,op_model_athlon.c}`.

## Verdict Counts

- Total functions: 50
- `clean`: 4 (`passive_domain_do_wrmsr`, `passive_domain_destroy`, `nmi_oprofile_send_virq`, `xenoprof_arch_init`)
- `lead`: 2 (`passive_domain_msr_op_checks`, `passive_domain_do_rdmsr`)
- `unreachable`: 43 (5 in `backtrace.c`, 22 in `nmi_int.c`, 16 in `op_model_athlon.c`)
- `not-built`: 1 (`valid_hypervisor_stack` at `backtrace.c:114-122`, excluded because `CONFIG_FRAME_POINTER` is not set)

`ledger_check.py X43-0005 LEDGER.tsv`: `OK X43-0005 rows=50`.

## Leads by Confidence

1. **LEAD X43-0005-01** (`xen/arch/x86/oprofile/nmi_int.c:43`) — `defect: high`, `trigger under Qubes defaults: low` (already documented in `EXP-U26/finding-01/report.md`, callee half in `XF43-0006`; deleted upstream in `69e8aaf9cc` and absent in `r44`):
   `passive_domain_msr_op_checks()` omits `is_passive(current->domain)` and VPMU allocation checks. On Intel VMX hosts with `num_counters > 4` (standard on Qubes 4.3 with `smt=off` and `CONFIG_XENOPROF=y`), any unprivileged HVM/PVH guest executing `RDMSR` on `MSR_P6_EVNTSEL(4..7)` (`0x18a..0x18d`) falls past `vmx.c:3400` into `passive_domain_do_rdmsr()` and allocates `vpmu->context` via `ppro_allocate_msr()`. Under Qubes defaults (`vpmu` off), impact is bounded per-vCPU xenheap allocation, missing `#GP`, and enabling `LEAD X43-0005-02`. Under non-default `vpmu=1` (upstream "Not security supported"), `ppro_allocate_msr()` overwrites `vpmu->context` and calls `vpmu_clear()`, leaking `vpmu->context`/`priv_context`/`pmu_hvm_refcount` and leaving a dangling `per_cpu(last_vcpu, pcpu)` pointer dereferenced on CPU offline (`vpmu.c:788-795`).

2. **LEAD X43-0005-02** (`xen/arch/x86/oprofile/nmi_int.c:66`) — `defect: medium`, `trigger under Qubes defaults: high` (callee half in `XF43-0006`; deleted upstream in `69e8aaf9cc` and absent in `r44`):
   `passive_domain_do_rdmsr()` forwards the guest-MSR-derived `index` from `passive_domain_msr_op_checks()` -> `ppro_is_arch_pmu_msr()` directly to `model->load_msr()` (`ppro_load_msr` indexing `msrs[index]`) without `array_index_nospec()` or `evaluate_nospec()`, unlike Xen's other guest MSR array accesses (`msr.c:288,602`, `hvm.c:3620,3627,3637`, `synic.c:264`). Reachable on default Intel Qubes 4.3 hosts after `RDMSR(0x18a)` initializes `vpmu->context`; practical data disclosure depends on a downstream transient transmitter.

## Key Reachability and Non-Security Notes

- `scope.tsv` discrepancy: `HYPERVISOR_xenoprof_op` is PV64-only (`xen/include/hypercall-defs.c:269`; `CONFIG_PV32` unset), and all privileged xenoprof ops plus `nmi_enable_virq` are gated by `xenoprof_primary_profiler` (dom0 only, `xen/common/xenoprof.c:666-669,734,836`). `backtrace.c` and `op_model_athlon.c` are therefore unreachable by guests under Qubes defaults (effective class `D0`/`BOOT`). Conversely, `scope.tsv` omits the Intel VMX HVM/PVH MSR intercept and teardown hooks calling `nmi_int.c:59,70,81` (`vmx.c:3410,3725,681`; `svm.c:1152`).
- Disabling `CONFIG_XENOPROF` in `qubes-vmm-xen` `release4.3` (already recommended by `EXP-U26`) eliminates all xenoprof code and both leads in `r43`.
- Dom0-only defects noted in `FINDINGS.md`: `dump_guest_backtrace()` (`backtrace.c:64,69`) calls lock-acquiring HVM linear copy inside NMI context; `allocate_msrs()` (`nmi_int.c:162`) races with CPU hotplug; `nmi_cpu_stop()` (`nmi_int.c:297`) calls `mdelay(5000)` in an IPI; `CTRL_SET_EVENT` (`op_model_athlon.c:49`) mis-shifts high event bits.
- No PR, issue, comment, or mail was queued or prepared (source-only audit lane; `LEAD X43-0005-01` is a duplicate of `EXP-U26/finding-01` and both leads are already removed upstream in `69e8aaf9cc` and in `r44`).

## Model Record

From this session's transcript (`PI_SESSION_FILE`):
- Source review, ledgering, bug-class sweep, variant search, and findings write-up: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 0 refusal fallbacks).
- No submitted code or public prose was written in this session.
