# Findings — X44-0088

## LEAD X44-0088-01 | xen/arch/x86/pv/misc-hypercalls.c:60 | set_debugreg() uses caller's cpu_policy instead of target vCPU's cpu_policy

- **Path from entry point to line:**
  1. `do_domctl()` (`xen/common/domctl.c:550` `xsm_domctl(XSM_PRIV, d, op)`, `:602` `case XEN_DOMCTL_setvcpucontext`, `:609` requires `d != current->domain`)
  2. `arch_set_info_guest(v, c)` (`xen/common/domctl.c:645` -> `xen/arch/x86/domain.c:1122`, which fetches `const struct cpu_policy *p = d->arch.cpu_policy;` at `:1126`)
  3. `set_debugreg(v, 6, c(debugreg[6]))` and `set_debugreg(v, 7, c(debugreg[7]))` (`xen/arch/x86/domain.c:1427-1428`)
  4. `set_debugreg()` (`xen/arch/x86/pv/misc-hypercalls.c:60`): reads `curr->domain->arch.cpu_policy` instead of `v->domain->arch.cpu_policy`, and passes it to `x86_adj_dr6_rsvd(p, value)` (`:91`) and `x86_adj_dr7_rsvd(p, value)` (`:108`).
  - Note on other callers: `do_set_debugreg()` (`misc-hypercalls.c:18`), `x86emul_write_dr()` (`util-xen.c:214`), and `VCPUOP_initialise` (`common/domain.c:2007` -> `arch_set_info_guest()`) always have `v->domain == current->domain`, so `curr->domain == v->domain` on those paths. Only `XEN_DOMCTL_setvcpucontext` calls `set_debugreg()` with `v->domain != current->domain`.

- **What goes wrong (with code quoted):**
  In `xen/arch/x86/pv/misc-hypercalls.c:57-61,86-96,103-110`:
  ```c
  long set_debugreg(struct vcpu *v, unsigned int reg, unsigned long value)
  {
      struct vcpu *curr = current;
      const struct cpu_policy *p = curr->domain->arch.cpu_policy;
  ...
      case 6:
          /* The upper 32 bits are strictly reserved. */
          if ( value != (uint32_t)value )
              return -EINVAL;

          value = x86_adj_dr6_rsvd(p, value);

          v->arch.dr6 = value;
  ...
      case 7:
          /* The upper 32 bits are strictly reserved. */
          if ( value != (uint32_t)value )
              return -EINVAL;

          value = x86_adj_dr7_rsvd(p, value);
  ```
  `set_debugreg()` explicitly accepts a target `struct vcpu *v` that may differ from `current` (as demonstrated by `if ( v == curr )` guards at lines 69, 94, 140, and 148). However, line 60 obtains `p` from `curr->domain->arch.cpu_policy` rather than `v->domain->arch.cpu_policy`. In `xen/arch/x86/debug.c:54-89`, `x86_adj_dr6_rsvd(p, dr6)` checks `p->feat.rtm` and `p->feat.bld`, and `x86_adj_dr7_rsvd(p, dr7)` checks `p->feat.rtm`:
  - `shown`: When `XEN_DOMCTL_setvcpucontext` sets a PV vCPU's initial or migrated context from dom0 and dom0's `cpu_policy` disagrees with `v->domain->arch.cpu_policy` on `feat.rtm` or `feat.bld` (e.g., via `dom0-cpuid=`, `XEN_DOMCTL_set_cpu_policy`, or per-domain CPUID leveling), `v->arch.dr6` and `v->arch.dr7` are adjusted according to dom0's features instead of the target PV domain's features:
    - If `dom0` has `feat.rtm` (or `feat.bld`) enabled while the target PV domain `v->domain` has it disabled, `set_debugreg()` allows `DR6_RTM` (bit 16) / `DR6_BLD` (bit 11) to remain clear in `v->arch.dr6`, or `DR7_RTM` (bit 11) to remain set in `v->arch.dr7`, violating the target domain's architectural CPUID view.
    - Conversely, if `dom0` has `feat.rtm` (or `feat.bld`) disabled while the target PV domain has it enabled, `set_debugreg()` forces `DR6_RTM`/`DR6_BLD` to 1 and strips `DR7_RTM` to 0 during context load/restore, corrupting valid guest debug state.
  - `inferred`: If `DR7_RTM` is stored in `v->arch.dr7` for a PV guest on hardware where RTM is disabled in the guest policy (or vice versa), it only affects that PV guest's virtual DR6/DR7 state (not host memory or Xen privilege) because `x86_adj_dr7_rsvd()` only toggles `X86_DR7_RTM` (bit 11) and hardware ignores or reserves it according to host silicon, while `arch_set_info_guest()` is dom0-only (`XSM_PRIV`). Note also that `xen/arch/x86/debug.c:42` checks `ASSERT(!(dr6 & ~X86_DR6_KNOWN_MASK))` in `x86_merge_dr6()`, which still passes because `X86_DR6_RTM` and `X86_DR6_BLD` are in `X86_DR6_KNOWN_MASK`.

- **Preconditions under Qubes defaults:**
  - **Domain type / XSM:** Reachable only via `XEN_DOMCTL_setvcpucontext` (`xen/common/domctl.c:550` `xsm_domctl(XSM_PRIV, d, op)`), which requires a privileged domain (`dom0`) under Qubes defaults (`CONFIG_XSM=n`, dummy policy `XSM_PRIV`). An untrusted PV64 stub domain, HVM/PVH qube, or driver domain cannot trigger `v->domain != current->domain` because `do_set_debugreg()`, `x86emul_write_dr()`, and `VCPUOP_initialise` operate only on `current->domain`. Therefore this is a **dom0-only correctness bug**, not a security vulnerability under the Qubes threat model (recorded because the task asks to note clear dom0-only bugs).
  - **Policy divergence precondition:** Requires `dom0->arch.cpu_policy` and target PV domain's `cpu_policy` to differ in `feat.rtm` or `feat.bld`. Under Qubes defaults on hardware with `tsx=0` (or no RTM/BLD), both dom0 and PV stub domains have `rtm=0` and `bld=0` (`BLD` is not exposed to PV or HVM in `cpufeatureset.h:238` — no `P`/`H`/`A` tag — so `p->feat.bld` is currently 0 for all domains; `RTM` has `!A` and can differ if `dom0-cpuid=` or toolstack `cpuid=` alters `rtm` on one domain but not the other).
  - **Could not establish:** Whether Qubes `libxl`/libvirt toolstack ever sets differing `rtm` CPUID overrides between dom0 and PV stub domains under custom configurations.

- **Decisive observation for a lab test:**
  Configure a host where `dom0` and a target PV64 domain have different `feat.rtm` values in their `cpu_policy` (for example via `dom0-cpuid=no-rtm` vs guest `rtm=1`, or vice versa, on RTM-capable hardware), invoke `XEN_DOMCTL_setvcpucontext` on the PV64 domain with `debugreg[6] = 0` and `debugreg[7] = X86_DR7_RTM` (0x800), and then read back the context with `XEN_DOMCTL_getvcpucontext`. Before fix (`curr->domain->arch.cpu_policy`), `DR6` bit 16 (`X86_DR6_RTM`) and `DR7` bit 11 (`X86_DR7_RTM`) follow dom0's policy instead of the target PV domain's policy; after changing line 60 to `v->domain->arch.cpu_policy`, they match the target PV domain's policy.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`dev-qubes`, checked on `aws` `/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`): **unfixed**. Line 61 is still `const struct cpu_policy *p = curr->domain->arch.cpu_policy;`.
  - `git log -L 57,65:xen/arch/x86/pv/misc-hypercalls.c`: introduced in commit `4d6b0c2ac78f` ("x86: Fix calculation of %dr6/dr7 reserved bits", 2018-05-31) when `x86_adj_dr{6,7}_rsvd()` replaced fixed masks. No subsequent commit modified that line.
  - `xsa-history.tsv`: `xen/arch/x86/pv/misc-hypercalls.c` only lists `XSA-444` (`dc9d9aa62dde`, breakpoint address check); unrelated.
  - Tracker grep (`/srv/qubes-lab/tracker` for `set_debugreg`): only lists historical XSA-12 (2012) and wave metadata/hypercall inventory; no prior finding for line 60.

- **Comparison with r43:**
  `r43` (`xen/arch/x86/pv/misc-hypercalls.c:59`) has the exact same bug:
  `const struct cpu_policy *p = curr->domain->arch.cpu_policy;`

- **Variants checked:**
  - `xenidx.py similar r44:xen/arch/x86/pv/misc-hypercalls.c:set_debugreg -k 15`: checked `activate_debugregs`, `do_set_debugreg`, `do_get_debugreg`, `x86emul_write_dr`, `pv_set_reg`, `handle_DB`, `hvm_debug_op`, `vmx`/`svm` `__restore_debug_registers` — none use `curr->domain->arch.cpu_policy` on a foreign `v`. In particular, `handle_DB` (`traps.c:2182`) uses `v->domain->arch.cpu_policy`, `arch_set_info_guest()` HVM branch (`domain.c:1126,1323-1324`) uses `d->arch.cpu_policy` (`v->domain`), and `hvm_load_cpu_ctxt()` (`hvm.c:1026,1213-1214`) uses `d->arch.cpu_policy`.
  - `xenidx.py query --tree r44 "uses current domain cpu_policy instead of target vcpu domain cpu_policy" -k 15` plus direct grep for `curr->domain->arch.cpu_policy` and `current->domain->arch.cpu_policy` across `xen/arch/x86/`: only 4 occurrences exist:
    1. `xen/arch/x86/mm/shadow/hvm.c:323` — operates on `curr` (`current`), clean.
    2. `xen/arch/x86/hvm/emulate.c:2944` — operates on `curr` (`current`), clean.
    3. `xen/arch/x86/pv/traps.c:73` — `pv_inject_event()` operates strictly on `curr = current`, clean.
    4. `xen/arch/x86/pv/misc-hypercalls.c:60` — `set_debugreg(struct vcpu *v, ...)`, this defect.

- **Optional features / parameters:**
  - `XEN_DOMCTL_setvcpucontext`: dom0-only (`XSM_PRIV`, `xen/common/domctl.c:550`); guest cannot invoke it.
  - `feat.rtm` (`tsx=` Xen command-line option, `xen/arch/x86/tsx.c:25` `opt_tsx = -1` auto-default: disabled on TAA-vulnerable Intel CPUs unless `tsx=1` is passed; `dom0-cpuid=` / toolstack `cpuid=`): Qubes default for `tsx=` is Xen's auto-default (`opt_tsx = -1`, disabling TSX on TAA-vulnerable CPUs; no `tsx=` override found in `qubes-core-admin` or `qubes-vmm-xen`); guest cannot change its own `cpu_policy`.
  - `feat.bld` (`cpufeatureset.h:238`): not exposed to guests (`/*   */` no `P`/`H`/`A` flags) in r44 or r43; guest cannot change it.

- **Ratings:**
  - `defect: low` — Unambiguous code bug (`curr->domain` instead of `v->domain` in a function parameterized by `struct vcpu *v`), but its effect is confined to `X86_DR6_RTM`, `X86_DR6_BLD`, and `X86_DR7_RTM` reserved-bit normalization when `XEN_DOMCTL_setvcpucontext` runs on a PV domain with a different RTM/BLD policy than dom0.
  - `trigger under Qubes defaults: low` — Not reachable by any untrusted domain in the threat model (only `dom0` can call `XEN_DOMCTL_setvcpucontext` with `v->domain != current->domain`), and under Qubes defaults dom0 and PV stub domains share the same `feat.rtm`/`feat.bld` settings unless explicitly overridden.
