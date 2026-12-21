# Summary — XF44-0026 (Chunk X44-0026)

- Chunk: `X44-0026` | tree `r44` | class `G` | `xen/arch/x86/cpu/mcheck/vmce.c:1-559` (559 lines, 14 functions, all `built=yes`, no Qubes patches).
- Deliverable directory: `/srv/qubes-lab/runs/completion-20261212/XF44-0026/` (`LEDGER.tsv`, `LEDGER.times`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`).

## Function Counts (from `LEDGER.tsv`)

| Category | Count |
|---|---:|
| Total functions | 14 |
| `clean` | 7 |
| `lead` | 3 (2 distinct defects in `FINDINGS.md`) |
| `unreachable` | 4 |
| `not-built` | 0 |

`ledger_check.py X44-0026 LEDGER.tsv`: `OK X44-0026 rows=14` (exit 0).

## Leads by Confidence / Ratings

1. **`X44-0026-01`** (`xen/arch/x86/cpu/mcheck/vmce.c:111`, also lines `121`, `131` in `bank_mce_rdmsr()` and lines `254`, `263`, `272` in `bank_mce_wrmsr()`) — Missing `array_index_nospec()` on guest-controlled MSR bank index `(msr - MSR_IA32_MC0_CTL) / 4` accessing `v->arch.vmce.bank[bank]` (plus missing `evaluate_nospec()` in `mce_bank_msr()` and variants in `mce_intel.c:1012, 1044`).
   - `defect: medium`
   - `trigger under Qubes defaults: high` (every HVM, PVH, and PV64 guest reaches `0x400..0x47f` via `RDMSR`/`WRMSR` with no optional features required; whether the release binary exhibits an exploitable microarchitectural side channel requires lab verification).
2. **`X44-0026-02`** (`xen/arch/x86/cpu/mcheck/vmce.c:536`, with `P2M_UNMAP_TYPES` at line `506` and debug-only `ASSERT(mfn_eq(r_mfn, mfn))` at line `535`) — `unmmap_broken_page()` explicitly includes `p2m_mmio_direct` in `P2M_UNMAP_TYPES` and passes it to `p2m_change_type_one(d, gfn, pt, p2m_ram_broken)`, which unconditionally triggers `BUG_ON(p2m_is_special(ot) || p2m_is_special(nt))` at `xen/arch/x86/mm/p2m.c:829` (introduced by XSA-378 commit `0bf755e2c8`), crashing the host in release builds.
   - `defect: high`
   - `trigger under Qubes defaults: low` (only invoked from `mce_softirq()` on an Intel hardware SRAO/SRAR `#MC` or dom0-only `do_mca()`, and no direct guest method to point a domain-owned page's M2P entry at a `p2m_mmio_direct` GFN was established).

## Reachability Note Check (`scope.tsv`)

- `scope.tsv` lists `vmce.c` as reached by every HVM or PVH qube via HVM/PVH emulation and VM exits. In `r44`, PV64 domains (including Qubes PV64 stub domains) also reach `vmce_rdmsr()` / `vmce_wrmsr()` via `priv_op_read_msr()` (`xen/arch/x86/pv/emul-priv-op.c:903`) and `priv_op_write_msr()` (`xen/arch/x86/pv/emul-priv-op.c:1072`) -> `guest_{rd,wr}msr()`.
- A PV64 stub domain can also reach `vmce_enable_mca_cap()` for its target HVM domain via `HVMOP_set_param(HVM_PARAM_MCA_CAP)` (`xen/arch/x86/hvm/hvm.c:4137, 4180, 4371`), because `xsm_hvm_param(XSM_TARGET)` falls through to `XSM_DM_PRIV` (`xen/include/xsm/dummy.h:84-96`).
- Four functions (`vmce_restore_vcpu`, `vmce_save_vcpu_ctxt`, `vmce_load_vcpu_ctxt`, `__hvm_register_VMCE_VCPU_save_and_restore`) are unreachable by untrusted guests under Qubes defaults (dom0-only `XSM_PRIV` domctls with `CONFIG_MEM_SHARING` unset, or boot-time `__initcall`).

## Model Record (from session transcript)

- Session transcript (`PI_SESSION_FILE`): all assistant turns ran on `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`); zero refusal fallbacks occurred.
- Steps performed by `ai-gateway/gemini/gemini-4-neon` (`xhigh`): source reading and caller/input tracing (`LEDGER.tsv`, `LEDGER.times`), bug-class audit (`CHECKLIST.md`), duplicate/variant analysis (`FINDINGS.md`), ledger gate validation (`ledger_check.py`), and lane summary (`SUMMARY.md`). No patches, PRs, issues, or public prose were written or queued (source review only).
