# Findings - X44-0345

No leads.

## Why no leads are reported

1. **No attacker reachability (both functions remain `BOOT`):**
   - `parse_tsx()` (`xen/arch/x86/tsx.c:28-38`) is `static int __init cf_check`, registered solely via `custom_param("tsx", parse_tsx)` (`tsx.c:39`) in `.init.setup`, invoked once on the BSP during early boot by `__start_xen()` (`xen/arch/x86/setup.c:1217`) -> `cmdline_parse()`, and freed by `init_done()` (`setup.c:833-868`) before any guest runs.
   - `tsx_init()` (`xen/arch/x86/tsx.c:41-310`) takes no arguments and runs during early BSP/AP boot (`__start_xen()` at `setup.c:2046`, `init_speculation_mitigations()` at `spec_ctrl.c:2382`, `start_secondary()` at `smpboot.c:383`) and on post-boot dom0-only S3 resume / CPU hotplug / core-parking paths (`enter_state()` at `acpi/power.c:268`, `start_secondary()` via `cpu_up()`), all gated by `xsm_platform_op(XSM_PRIV, ...)` (`platform_hypercall.c:254`) or `xsm_sysctl(XSM_PRIV, ...)` (`common/sysctl.c:45`). Under Qubes OS defaults (`!CONFIG_XSM`), `xsm_default_action(XSM_PRIV, ...)` (`xen/include/xsm/dummy.h:81-106`) allows only dom0 (`is_control_domain`). Guest access to `MSR_TSX_FORCE_ABORT`, `MSR_TSX_CTRL`, and `MSR_MCU_OPT_CTRL` injects `#GP` (`xen/arch/x86/msr.c:136-138,438-440`).

2. **No memory-safety defects found (`code-note` bar):**
   - `parse_tsx()` receives a NUL-terminated stack copy `opt[MAX_PARAM_SIZE]` from `parse_params()` (`xen/common/kernel.c:74-96,174`), delegates parsing to `parse_bool(s, NULL)` (`kernel.c:235`, returning `0`, `1`, or `-1`), stores `val` into `int8_t opt_tsx` only when `val >= 0`, and otherwise returns `-EINVAL`. No pointer arithmetic, buffers, allocations, or overflows.
   - `tsx_init()` guards its one-time probe block (`tsx.c:53-227`) with `static bool __read_mostly once`, setting `once = true` unconditionally on line 57 before any branch or `goto done_probe`. Because `__start_xen()` calls `tsx_init()` unconditionally on the BSP at `setup.c:2046` before AP bringup (`setup.c:2150`) and before `init_done()` frees `.init`, the `__init` callees inside that block (`set_in_mcu_opt_ctrl` at `:104`, `setup_clear_cpu_cap` at `:154-155`, `setup_force_cpu_cap` at `:202,224-225`) can never execute after `.init` is unmapped.
   - Local `uint64_t val` (`:45`) and `bool has_rtm_always_abort` (`:55`) are initialized before every read on every path.
   - Every MSR access is guarded by its enumerating CPU feature flag (`cpu_has_tsx_ctrl && cpu_has_srbds_ctrl` at `:61`, `cpu_has_tsx_force_abort` at `:119,263`, `cpu_has_tsx_ctrl` at `:236`), and MSR writes use read-modify-write preserving reserved bits.
   - The `printk` call at `:149-152` matches `%02x-%02x-%02x, ucode 0x%08x` to `boot_cpu_data.{family,model,stepping}` (`uint8_t`) and `this_cpu(cpu_sig).rev` (`uint32_t`).
   - Post-boot `rtm_disabled = !(opt_tsx & 1)` writes (`:255,272`) target `.data.read_mostly` (writable) and are idempotent because `opt_tsx` is never modified after BSP `init_speculation_mitigations()`.

3. **Duplicate, XSA-history, and cross-tree checks:**
   - Newest upstream `QubesOS/xen` (`aws:/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47`): `xen/arch/x86/tsx.c` is byte-identical to `r44` (`diff -u` empty).
   - `r43` vs `r44`: differs only in `rdmsr()`/`wrmsrns()` API refactoring (`ba342df56a`, `5ea2d0952e`) and `boot_cpu_data.{family,model,stepping}` rename (`bfb33fa6d4`); control flow and checks are identical. No Qubes patches touch `xen/arch/x86/tsx.c` in either tree.
   - `xsa-history.tsv`: lists `XSA-305` (`8c4330818f6e`, TAA mitigation) for `xen/arch/x86/tsx.c` (and `XSA-377` `8cf276cb2e0b` added the BSP S3 resume `tsx_init()` call in `xen/arch/x86/acpi/power.c:268`). Both fixes are present and complete in `r44`; on BSP S3 resume, `update_mcu_opt_ctrl()` runs at `power.c:282` before `enable_nonboot_cpus()` (`:308`) or domain thaw, and `recheck_cpu_features(0)` (`:270`) applies `forced_caps` inside `identify_cpu()`.
   - Tracker grep (`/srv/qubes-lab/tracker`): no open leads or issues against `xen/arch/x86/tsx.c`.
