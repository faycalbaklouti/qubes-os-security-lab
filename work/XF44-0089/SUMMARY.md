# Summary: XF44-0089 (Chunk X44-0089)

Chunk: `X44-0089` | tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main`) | class `G` | `xen/arch/x86/pv/ro-page-fault.c:1-490`, `xen/arch/x86/pv/traps.c:1-222`.

## Counts
- Total functions: 18
- `clean`: 12
- `lead`: 2 (`set_guest_nmi_trapbounce`, `set_guest_machinecheck_trapbounce`; 1 defect `X44-0089-01` in two sibling functions)
- `unreachable`: 4 (`mmcfg_intercept_write`, `mmio_ro_emulated_write`, `mmio_ro_do_page_fault` [dom0-only via `is_hardware_domain`], `pv_trap_init` [boot-only `__initcall`])
- `not-built`: 0

## Leads by confidence
- `X44-0089-01` (`xen/arch/x86/pv/traps.c:163`, sibling at `traps.c:148`): `defect: high`, `trigger under Qubes defaults: low`. `set_guest_nmi_trapbounce()` (and `set_guest_machinecheck_trapbounce()`) clears only `TBF_EXCEPTION` when returning `false` on `null_trap_bounce`, leaving `TBF_INTERRUPT` set in `curr->arch.pv.trap_bounce.flags`. A PV64 guest registering a zero-address NMI callback, sending a self-NMI via `VCPUOP_send_nmi`, and executing an emulated privileged instruction hits `ASSERT(!curr->arch.pv.trap_bounce.flags)` at `xen/arch/x86/pv/emul-priv-op.c:1411` in debug builds (`CONFIG_DEBUG=y`). In Qubes release builds (`# CONFIG_DEBUG is not set`), the `ASSERT` is compiled out and no release-build failure was found. Confirmed unfixed in `r43`, `r44`, and upstream `dev-qubes` (`119f9b8f47`).

## Reachability notes vs `scope.tsv`
- `xen/arch/x86/pv/ro-page-fault.c`: PV64 stub domains reach `pv_ro_page_fault` and `ptwr_*` after enabling `VMASST_TYPE_writable_pagetables`, while `mmio_ro_do_page_fault`, `mmcfg_intercept_write`, and `mmio_ro_emulated_write` are gated by `is_hardware_domain(currd)` (`ro-page-fault.c:439`, `arch/x86/traps.c:1719`) and are unreachable by untrusted domains. Upstream `XSA-551` (`CVE-2026-142568`) CS-descriptor/`addr_size` checking in `pv_ro_page_fault()` is not yet applied in `r44` or `r43`, though `ctxt.cpu_policy` is already populated at line 430 so no host crash occurs in this file.
- `xen/arch/x86/pv/traps.c`: PV64 stub domains reach `pv_inject_event`, `set_guest_nmi_trapbounce`, `set_guest_machinecheck_trapbounce` (on injected MCE), and `pv_inject_callback` (FRED-only; default on AMD non-shim hosts). `pv_trap_init` is boot-only (`__initcall`). `pv_raise_nmi` and `nmi_softirq` run on hardware NMI / passthrough PCI SERR when `opt_nmi="dom0"` (release default) targeting `hardware_domain->vcpu[0]`.

## Verification
- `python3 /srv/lanes/xenwave/ledger_check.py X44-0089 LEDGER.tsv`: `OK X44-0089 rows=18`

## Model disclosure
- Source audit, ledger, checklist, duplicate/variant checks, and summary: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; no refusal fallbacks occurred; verified from session transcript).
