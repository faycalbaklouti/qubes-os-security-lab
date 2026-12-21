# Class check for chunk X44-0343 (`xen/arch/x86/spec_ctrl.c:1451-2528`)

Original chunk class: `BOOT`

## Functions moved to another class

### `spec_ctrl_init_domain` (`xen/arch/x86/spec_ctrl.c:1847-1869`): `BOOT` -> `D0`

- **Path:** `do_domctl()` (`xen/common/domctl.c:547,684`, gated by `xsm_domctl(XSM_PRIV, d, op)` -> `xsm_default_action(XSM_PRIV, current->domain, NULL)` -> `is_control_domain(current->domain)` in `xen/include/xsm/dummy.h:99-101,151-174` under `CONFIG_XSM=n`) -> `domain_create()` (`xen/common/domain.c:1034`) -> `arch_domain_create()` (`xen/arch/x86/domain.c:875`) -> `spec_ctrl_init_domain()` (`xen/arch/x86/spec_ctrl.c:1847`). Also called once at boot from `create_dom0()` (`xen/arch/x86/setup.c:1076`).
- **Justification:** Unlike the other eight functions in this chunk, `spec_ctrl_init_domain()` is not `__init` and executes at runtime whenever dom0 creates a domain via `XEN_DOMCTL_createdomain`. Under Qubes defaults (`CONFIG_XSM=n`), `XSM_PRIV` restricts that hypercall strictly to dom0, and every input read (`d->options` via `is_pv_domain`/`is_iommu_enabled`, `d->domain_id`, `is_hardware_domain`, and `__ro_after_init` boot globals) comes from dom0 or Xen boot state rather than an untrusted guest, stub domain, or driver domain. Therefore it moves from `BOOT` to `D0` (not `G`).

## Functions remaining in `BOOT` (8)

- `tsa_calculations`, `cpu_has_gds`, `gds_calculations`, `cpu_has_bug_bhi`, `bhi_calculations`, `its_calculations`, `init_speculation_mitigations`: all marked `__init` (section `.init.text` zeroed and freed in `init_done()` at `xen/arch/x86/setup.c:852-867`) and called only once during BSP boot from `__start_xen()` (`setup.c:2088`). No attacker-controlled input reaches them directly; the three leads reported in `FINDINGS.md` (`X44-0343-01`, `X44-0343-02`, `X44-0343-03`) are boot-time mitigation configuration bugs (incomplete XSA fixes) whose misconfigured runtime state is triggered by untrusted guests at runtime.
- `build_assertions`: `__init __maybe_unused` compile-time assertion wrapper (`built=no`), never called or emitted into `xen-syms`.
