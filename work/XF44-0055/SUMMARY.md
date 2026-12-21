# Summary: XF44-0055 (`X44-0055`, tree `r44`)

## Scope
- Chunk: `X44-0055` | Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) | Class: `G` | 870 lines
- Files reviewed:
  - `xen/arch/x86/hvm/vmx/entry.S:1-205` (3 functions)
  - `xen/arch/x86/hvm/vmx/intr.c:1-421` (5 functions)
  - `xen/arch/x86/hvm/vmx/realmode.c:1-244` (3 functions)

## Counts
- Total functions: 11
- `clean`: 10
- `lead`: 1
- `unreachable`: 0
- `not-built`: 0

## Leads by Confidence
- **High confidence (`defect: high`, `trigger under Qubes defaults: high`)**:
  - `LEAD X44-0055-01` | `xen/arch/x86/hvm/vmx/entry.S:172` | Missing `GET_CURRENT(bx)` on `.Lvmx_vmentry_fail` causes ring-0 NULL dereference at `entry.S:89` (`mov VCPU_processor(%rbx), %eax`). Triggered deterministically on Intel VMX release builds (`# CONFIG_DEBUG is not set`) by a compromised PV64 HVM stub domain combining `XEN_DMOP_inject_event` (invalid `insn_len=16`), two-stage `outs` (MMIO read + PIO write) re-arming `v->defer_shutdown=1`, `XEN_DMOP_remote_shutdown(SHUTDOWN_poweroff)`, and an invalid shared-page `ioreq.state` causing `wait_for_io()` to skip `vcpu_end_shutdown_deferral()` while `domain_shutdown(d, SHUTDOWN_crash)` returns early without pausing `v` or raising `SCHEDULE_SOFTIRQ`. Present in `r44`, `r43`, and newest upstream `QubesOS/xen` `dev-qubes` (`119f9b8f47`); not covered by any existing XSA, upstream patch, or tracker entry (distinct from `EXP-U19-05` / `X44-0035-01` which only noted debug-only `ASSERT()` crashes from `XEN_DMOP_inject_event`).

## `scope.tsv` Reachability Notes
- `entry.S` and `intr.c`: Reached by every HVM and PVH qube on Intel VMX hosts, and also influenced/reached by PV64 Linux stub domains (`XEN_DMOP_inject_event`, `XEN_DMOP_remote_shutdown`, `XEN_DMOP_inject_msi`, shared ioreq page) and PCI-passthrough driver domains (pirq injection), which `scope.tsv` omits. `nvmx_intr_intercept()` and `nvmx_intr_blocked()` are called unconditionally from `vmx_intr_assist()` on pending IRQs, though their nested-guest-mode branches are unreachable under Qubes defaults.
- `realmode.c` (and `arch/x86/hvm/vmx/entry.o.unlikely` in `entry.S:101-105`): `scope.tsv` overstates reachability as "every HVM or PVH qube"; all three functions in `realmode.c` are only executed when `!vmx_unrestricted_guest(v)` (`vmx.c:1737`), i.e., legacy Intel CPUs lacking Unrestricted Guest or explicit `unrestricted_guest=0` boot config (`CONFIG_SHADOW_PAGING` is disabled in Qubes).

## Verification
- `python3 /srv/lanes/xenwave/ledger_check.py X44-0055 LEDGER.tsv`: `OK X44-0055 rows=11`
- `LEDGER.times`: 11 incremental per-function UTC timestamps recorded in source order.
- Source review only (no lab tests, no PoC/exploit code, no patches written or queued).

## Models Used
- Finding, source review, bug-class pass, duplicate/variant checks, and lane notes (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`, verified from session transcript; no fallback model used).
