# Findings — X43-0105 (`xen/arch/x86/cpu/mwait-idle.c:1478-1930`, tree `r43`)

No security vulnerabilities reachable by an untrusted HVM/PVH qube, PV stub domain, or PCI driver domain were found in chunk `X43-0105`. All 10 functions are restricted to Xen boot (`BOOT`, 6 functions) or dom0-only `XSM_PRIV` hypercalls (`D0`, 4 functions).

Two clear dom0/boot-option-triggered memory-safety defects (`code-note`, not security) were found in the runtime ACPI fallback path introduced by Qubes patch `0627-x86-mwait-idle-Use-ACPI-for-CPUs-without-hardcoded-C.patch`.

## LEAD X43-0105-01 | xen/arch/x86/cpu/mwait-idle.c:1742 | [code-note] Runtime write to __ro_after_init preferred_states_mask in mwait_idle_probe(true)

- Classification: `code-note` (dom0-only runtime memory-safety bug; not a security issue under the Qubes threat model).
- Path:
  1. `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:170-183`) / `compat_platform_op()` (`xen/arch/x86/x86_64/platform_hypercall.c:48`) -> `xsm_platform_op(XSM_PRIV, op->cmd)` (`platform_hypercall.c:181`, dom0-only via `is_control_domain()` in `xen/include/xsm/dummy.h:89-99,611-615`).
  2. `case XENPF_set_processor_pminfo:` -> `case XEN_PM_CX:` -> `set_cx_pminfo()` (`xen/arch/x86/platform_hypercall.c:541`; compat wrapper `xen/arch/x86/x86_64/cpu_idle.c:110`).
  3. `set_cx_pminfo()` (`xen/arch/x86/acpi/cpu_idle.c:1395-1398`): when `cpu_id == 0 && pm_idle_save == NULL`, calls `mwait_idle_init(&cpu_nfb, true)`.
  4. `mwait_idle_init()` (`xen/arch/x86/cpu/mwait-idle.c:1887-1895`): when `opt_mwait_idle_acpi` is true and `pm_idle_save == NULL`, calls `mwait_idle_probe(true)`.
  5. `mwait_idle_probe()` (`xen/arch/x86/cpu/mwait-idle.c:1740-1760`): writes `preferred_states_mask` at line `1742` and line `1758`.
- Defect:
  `preferred_states_mask` is placed in `.data.ro_after_init` (`xen/arch/x86/cpu/mwait-idle.c:88`), which `xen/arch/x86/xen.lds.S:110-115` links inside `[__2M_rodata_start, __2M_rodata_end)`:
  ```c
  static unsigned int __ro_after_init preferred_states_mask;
  static char preferred_states[64];
  string_param("preferred-cstates", preferred_states);
  ```
  Qubes patch `0627` removed `__init` from `mwait_idle_init()` and `mwait_idle_probe()` and removed `__initdata` from `preferred_states[64]`, but left `__ro_after_init` on `preferred_states_mask`. During `init_done()` (`xen/arch/x86/setup.c:775-777`), Xen remaps `[__2M_rodata_start, __2M_rodata_end)` as `PAGE_HYPERVISOR_RO` (with `X86_CR0_WP` enforced) before dom0 boots and submits ACPI C-states. When `mwait_idle_probe(true)` executes at runtime with a non-empty `preferred-cstates=` command-line option, lines `1742` or `1758` write to read-only memory:
  ```c
  str = preferred_states;
  if (isdigit(str[0]))
      preferred_states_mask = simple_strtoul(str, &str, 0);
  else if (str[0])
  {
      ...
      for (; state->name[0]; ++state) {
          bit <<= 1;
          if (!cmdline_strcmp(str, state->name)) {
              preferred_states_mask |= bit;
              break;
          }
      }
  ```
  That write triggers a fatal supervisor write-protection `#PF` in Xen (host crash). Furthermore, `mwait_idle_probe(true)` never uses `preferred_states_mask` because `if (!from_acpi)` skips `mwait_idle_state_table_update()` at line `1773`.
- Preconditions (with Qubes defaults):
  - Trusted caller / boot configuration: dom0 issues `XENPF_set_processor_pminfo` (`XEN_PM_CX`, `cpu_id == 0`) under `CONFIG_XSM=n` (Qubes default); untrusted domains receive `-EPERM`.
  - Xen command line includes `mwait-idle-acpi=1` (Qubes default: `opt_mwait_idle_acpi = false`).
  - Xen command line includes `preferred-cstates=<val>` starting with a digit (hits line `1742`) or matching an ACPI state name such as `C1` (hits line `1758`) (Qubes default: `""`).
  - Host CPU is an Intel family 6 processor with `X86_FEATURE_MONITOR`, CPUID leaf 5 extensions and interrupt-break, whose model is absent from `intel_idle_ids` (leaving `pm_idle_save == NULL` after boot), and whose CPU0 ACPI C-states all use `ACPI_CSTATE_EM_FFH`.
- Duplicate search:
  - `xsa-history.tsv`: no XSAs recorded for `xen/arch/x86/cpu/mwait-idle.c`.
  - Newest upstream `QubesOS/xen` (`dev-qubes` HEAD `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`) and tree `r44`: upstream commit `217db3fe62` ("x86/mwait-idle: Remove the 'preferred_cstates' parameter") removed `preferred_states_mask` and `preferred-cstates`, so this exact write is absent in `r44`/`dev-qubes`. However, the `r44`/`dev-qubes` forward-port of Qubes patch `0625` (`b80d15b058`) exhibits strictly broader section-lifetime defects on the same `mwait_idle_probe(true)` path (`idle_cpu_acpi` is `__initdata`, `icpu` is `__ro_after_init`, and `cmdline_table_adjust()` is `__init`).
  - Tracker (`/srv/qubes-lab/tracker/docs/` and `advisories/`): no prior entry for `mwait-idle` / `preferred_states_mask`.
- Variants checked (`xenidx.py similar r43:xen/arch/x86/cpu/mwait-idle.c:mwait_idle_probe` and `query`): checked `mwait_idle_state_table_from_acpi` (`idle_cpu_acpi` is `__read_mostly` in `r43`, safe here; `__initdata` in `r44`), `mwait_idle_init` (see `X43-0105-02`), and `mwait_idle_cpu_init` (`setup_clear_cpu_cap` is guarded by always-false `!pm_idle_save`).
- Ratings:
  - `defect: high` — Deterministic fatal hypervisor `#PF` (write to read-only `.data.ro_after_init`) when the preconditions are met.
  - `trigger under Qubes defaults: low` — Not reachable by any untrusted domain (dom0-only hypercall plus trusted Xen boot options) and requires two non-default Xen boot parameters (`mwait-idle-acpi=1` and `preferred-cstates=...`) on a CPU model missing from `intel_idle_ids`.

## LEAD X43-0105-02 | xen/arch/x86/cpu/mwait-idle.c:1897 | [code-note] Runtime call to freed __init hpet_broadcast_init() in mwait_idle_init(..., true)

- Classification: `code-note` (dom0-only runtime memory-safety bug; not a security issue under the Qubes threat model).
- Path:
  1. `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:170-183`) / `compat_platform_op()` (`xen/arch/x86/x86_64/platform_hypercall.c:48`) -> `xsm_platform_op(XSM_PRIV, op->cmd)` (`platform_hypercall.c:181`, dom0-only under `CONFIG_XSM=n`).
  2. `case XENPF_set_processor_pminfo:` -> `case XEN_PM_CX:` -> `set_cx_pminfo()` (`xen/arch/x86/platform_hypercall.c:541`; compat wrapper `xen/arch/x86/x86_64/cpu_idle.c:110`).
  3. `set_cx_pminfo()` (`xen/arch/x86/acpi/cpu_idle.c:1395-1398`): when `cpu_id == 0 && pm_idle_save == NULL`, calls `mwait_idle_init(&cpu_nfb, true)`.
  4. `mwait_idle_init()` (`xen/arch/x86/cpu/mwait-idle.c:1895-1897`): after `mwait_idle_probe(true)` returns `0`, when `!boot_cpu_has(X86_FEATURE_ARAT)`, calls `hpet_broadcast_init()`.
- Defect:
  `hpet_broadcast_init()` is defined as `void __init hpet_broadcast_init(void)` (`xen/arch/x86/hpet.c:593`), and calls `__init` helpers `hpet_setup()` (`hpet.c:902`) and `hpet_fsb_cap_lookup()` (`hpet.c:400`). In `init_done()` (`xen/arch/x86/setup.c:754-771`), Xen zeroes `[__init_begin, __init_end)`, unmaps the init range via `destroy_xen_mappings()`, and returns its physical frames to the Xen heap via `init_xenheap_pages()`. Qubes patch `0627` removed `__init` from `mwait_idle_init()` so `set_cx_pminfo()` can call it after `init_done()`, leaving the call to `__init hpet_broadcast_init()` intact:
  ```c
  err = mwait_idle_probe(from_acpi);
  if (!err && !boot_cpu_has(X86_FEATURE_ARAT)) {
      hpet_broadcast_init();
      if (xen_cpuidle < 0 && !hpet_broadcast_is_available())
          err = -ENODEV;
      else if(!lapic_timer_init())
          err = -EINVAL;
  ```
  When invoked at runtime (`from_acpi == true`) on a system without `X86_FEATURE_ARAT` (or with `arat=0`), line `1897` jumps directly into unmapped/freed `.init.text`, causing an immediate fatal hypervisor `#PF` (use-after-free of freed init code).
- Preconditions (with Qubes defaults):
  - Trusted caller / boot configuration: dom0 issues `XENPF_set_processor_pminfo` (`XEN_PM_CX`, `cpu_id == 0`) under `CONFIG_XSM=n` (Qubes default); untrusted domains receive `-EPERM`.
  - Xen command line includes `mwait-idle-acpi=1` (Qubes default: `opt_mwait_idle_acpi = false`).
  - `!boot_cpu_has(X86_FEATURE_ARAT)`: either Xen command line includes `arat=0` (Qubes default: `opt_arat = true` in `xen/arch/x86/cpu/common.c:29-30`) or the host/virtual Intel CPU lacks ARAT (modern bare-metal Intel CPUs since Westmere have ARAT).
  - Host CPU is an Intel family 6 processor with `X86_FEATURE_MONITOR`, CPUID leaf 5 extensions and interrupt-break, whose model is absent from `intel_idle_ids` (`pm_idle_save == NULL`), and whose CPU0 ACPI C-states all use `ACPI_CSTATE_EM_FFH`.
- Duplicate search:
  - `xsa-history.tsv`: no XSAs recorded for `xen/arch/x86/cpu/mwait-idle.c` or `xen/arch/x86/hpet.c`.
  - Newest upstream `QubesOS/xen` (`dev-qubes` HEAD `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, commit `b80d15b058`, `xen/arch/x86/cpu/mwait-idle.c:2028-2029`) and tree `r44` (`mwait-idle.c:2028-2029`): still present. `hpet_broadcast_init()` remains `void __init` (`xen/arch/x86/hpet.c:579`) and `mwait_idle_init(..., true)` still calls it when `!boot_cpu_has(X86_FEATURE_XEN_ARAT)`.
  - Tracker (`/srv/qubes-lab/tracker/docs/` and `advisories/`): no prior entry for `hpet_broadcast_init` / `mwait_idle_init`.
- Variants checked (`xenidx.py similar r43:xen/arch/x86/cpu/mwait-idle.c:mwait_idle_init` and `query`):
  - `amd_cpuidle_init()` (`xen/arch/x86/acpi/cpu_idle.c:1513`, outside this chunk) also calls `__init hpet_broadcast_init()`, but only inside `if (!vendor_override)`, which is set to `1` or `-1` during boot-time `cpuidle_presmp_init()` on CPU 0 before `init_done()`.
  - `mwait_idle_cpu_init()` (`mwait-idle.c:1841`) calls `__init setup_clear_cpu_cap()`, but only inside `if (... && !pm_idle_save)`; since `pm_idle` is statically initialized to `default_idle` (`xen/arch/x86/domain.c:78`) and never set to `NULL`, `pm_idle_save` is always non-NULL whenever `mwait_idle_cpu_init` is registered and called.
- Ratings:
  - `defect: high` — Deterministic jump into unmapped/freed `.init.text` (fatal hypervisor `#PF` / init-memory use-after-free) when the preconditions hold.
  - `trigger under Qubes defaults: low` — Not reachable by any untrusted domain (dom0-only hypercall plus trusted boot configuration), requires non-default `mwait-idle-acpi=1`, a CPU model missing from `intel_idle_ids`, and `!X86_FEATURE_ARAT` (either non-default `arat=0` or hardware/virtual CPU lacking ARAT).
