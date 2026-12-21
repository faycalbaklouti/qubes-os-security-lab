# Class check for chunk X43-0112 (`xen/arch/x86/spec_ctrl.c:1474-2661`)

Original chunk class: `BOOT` (tree `r43`, Xen 4.19.6 + Qubes `release4.3` rel 9, 11 functions, 1,188 lines)

## Functions moved to another class (1)

### `spec_ctrl_init_domain` (`xen/arch/x86/spec_ctrl.c:1978-1996`): `BOOT` -> `D0`

- **Path:** `do_domctl()` (`xen/common/domctl.c:568,674`, gated by `xsm_domctl(XSM_OTHER, d, op)` -> `default: xsm_default_action(XSM_PRIV, current->domain, d)` -> `is_control_domain(current->domain)` in `xen/include/xsm/dummy.h:99-101,151-170` under `CONFIG_XSM=n`) -> `domain_create()` (`xen/common/domain.c:712`) -> `arch_domain_create()` (`xen/arch/x86/domain.c:907`) -> `spec_ctrl_init_domain()` (`xen/arch/x86/spec_ctrl.c:1978`). Also called once at boot from `create_dom0()` (`xen/arch/x86/setup.c:923`). `DOMID_XEN`/`DOMID_IO`/`DOMID_COW` return early in `domain_create()` (`domain.c:695`), and `DOMID_IDLE` returns early in `arch_domain_create()` (`domain.c:795`).
- **Justification:** Unlike the other 10 functions in this chunk, `spec_ctrl_init_domain()` is not `__init` and executes at runtime whenever dom0 creates a domain via `XEN_DOMCTL_createdomain`. Under Qubes defaults (`CONFIG_XSM=n`), `XSM_PRIV` restricts `XEN_DOMCTL_createdomain` strictly to dom0 (`is_control_domain(current->domain)`). Every value it reads (`d->options` via `is_pv_domain()` and `is_iommu_enabled()`, `d->domain_id`, and `__ro_after_init` boot globals `opt_verw_{pv,hvm,mmio}`, `opt_ibpb_entry_{pv,hvm,dom0}`, `opt_bhb_entry_{pv,hvm,dom0}`) originates from dom0 or Xen boot state rather than an untrusted HVM/PVH qube, PV stub domain, or PCI driver domain. It therefore moves from `BOOT` to `D0` (not `G`).

## Functions remaining in `BOOT` (10)

- `rfds_calculations` (`spec_ctrl.c:1493-1550`), `tsa_sq_l1_calculations` (`:1557-1625`), `tsa_fill_calculations` (`:1632-1652`), `cpu_has_gds` (`:1654-1710`), `gds_calculations` (`:1712-1804`), `cpu_has_bug_bhi` (`:1809-1823`), `bhi_calculations` (`:1825-1892`), `its_calculations` (`:1897-1976`), and `init_speculation_mitigations` (`:1998-2645`): all marked `__init` (`.init.text` zeroed, unmapped, and freed in `init_done()` at `xen/arch/x86/setup.c:734-760`) and called solely once on the BSP during early boot from `__start_xen()` (`xen/arch/x86/setup.c:1923`) before `init_idle_domain()` (`:1925`) and `create_dom0()` (`:2035`). No attacker-controlled input reaches them directly; the three leads reported in `FINDINGS.md` (`X43-0112-01`, `X43-0112-02`, `X43-0112-03`) are boot-time mitigation configuration defects (incomplete XSA fixes) whose misconfigured runtime state (`cpu_info.xen_spec_ctrl`, `MSR_TSX_CTRL` + `d->arch.scf`, and host/guest `AVX` + `GDS_NO`) is directly exercised by untrusted guests at runtime.
- `build_assertions` (`spec_ctrl.c:2647-2651`): `static void __init __maybe_unused` compile-time assertion wrapper (`built=no`), unreferenced and not emitted into `xen-syms`.
