# Findings — X43-0004 (`xen/arch/x86/include/asm/xenoprof.h:1-95`)

No leads.

## Why the bug-class pass found nothing

`xen/arch/x86/include/asm/xenoprof.h` (95 lines) is a small x86 architecture header containing only extern prototypes (lines 19-27, 36-46, 53-60), seven zero-argument forwarding macros (`xenoprof_arch_*` -> `nmi_*`, lines 28-34), one compiled inline constant function, and four `#else` stubs excluded by `CONFIG_XENOPROF=y`:

- `xenoprof_backtrace_supported` (lines 48-51, `built=yes`) takes `void` and returns constant `1`. Its only call site (`xen/common/xenoprof.c:932`, plus `compat_xenoprof_op` via `xen/common/compat/xenoprof.c:32`) sits under `case XENOPROF_set_backtrace:`, which is unreachable by untrusted domains under Qubes defaults (`HYPERVISOR_xenoprof_op` is PV-only per `xen/include/hypercall-defs.c:269`, `CONFIG_PV32` is unset, and `do_xenoprof_op` at `xen/common/xenoprof.c:734` rejects non-`NONPRIV_OP` ops unless `current->domain == xenoprof_primary_profiler`, restricted to `is_hardware_domain(d)` at `xen/common/xenoprof.c:666-669`).
- `passive_domain_do_rdmsr` (64-68), `passive_domain_do_wrmsr` (70-74), `passive_domain_destroy` (76), and `nmi_oprofile_send_virq` (78-81) are all inside `#else` of `#ifdef CONFIG_XENOPROF` (lines 15, 62) and are not compiled in `r43` (`CONFIG_XENOPROF=y`, `built=no`). Even if compiled, they ignore inputs and return `0`, `0`, nothing, and `false` respectively.
- All extern prototypes and forwarding macros match their out-of-line definitions in `xen/arch/x86/oprofile/{nmi_int.c,xenoprof.c,op_model_athlon.c,backtrace.c}` (audited in separate chunks).

## `scope.tsv` reachability note check

`scope.tsv` classifies `xen/arch/x86/include/asm/xenoprof.h` as `G` with note: `xenoprof_op (CONFIG_XENOPROF=y, r43 only): the dummy XSM allows the call (XSM_HOOK); xenoprof's own active and passive domain lists then gate each op`. Two details do not match the code for this header:

1. `HYPERVISOR_xenoprof_op` is PV-only (`xen/include/hypercall-defs.c:269`; `hvm32`/`hvm64` are `-`, `CONFIG_PV32` is unset), so HVM/PVH qubes and HVM driver domains cannot invoke it, and this header's sole compiled function (`xenoprof_backtrace_supported`) is gated by `xenoprof_primary_profiler` (dom0 only, `xen/common/xenoprof.c:666-669,734`), not active/passive lists.
2. `scope.tsv` omits the non-hypercall include sites (`xen/arch/x86/hvm/vmx/vmx.c:41`, `xen/arch/x86/hvm/svm/svm.c:39`, `xen/arch/x86/traps.c:58`), where HVM/PVH VMX MSR intercepts, vCPU teardown, and NMI continuations resolve lines 56-60 to out-of-line implementations in `xen/arch/x86/oprofile/nmi_int.c` under `CONFIG_XENOPROF=y`.

## Cross-tree and upstream status

- `r44`: `xen/arch/x86/include/asm/xenoprof.h` does not exist (removed).
- Upstream `QubesOS/xen`: removed in commit `69e8aaf9cc` ("xen: Drop xenoprofile support").
- `xsa-history.tsv`: no XSAs touch this header (`-`).
