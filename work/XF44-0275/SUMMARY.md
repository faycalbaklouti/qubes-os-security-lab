# Summary: XF44-0275 (chunk X44-0275)

- **Chunk:** `X44-0275` | tree `r44` | setup class `D0` -> verified class `G` | `xen/arch/x86/debug.c:1-121`
- **Model used (from session transcript `/srv/lanes/XF44-0275/out.jsonl`):** `ai-gateway/gemini/gemini-4-neon` (all steps: class verification, source review, checklist pass, duplicate/variant checks, and internal lane notes; no submitted code or user-facing prose written).

## Counts

- **Functions:** 4
- **clean:** 3 (`x86_merge_dr6`, `x86_adj_dr6_rsvd`, `x86_adj_dr7_rsvd`)
- **lead:** 1 (`activate_debugregs`)
- **unreachable:** 0
- **not-built:** 0
- **Class changes:** 4 (`D0` -> `G` for all 4 functions; `scope.tsv`'s `D0` note reflected the pre-2023 `gdbsx` code renamed to `xen/arch/x86/gdbsx.c`, whereas the current `xen/arch/x86/debug.c` holds guest debug-register helpers directly reachable by PV64 stub domains under Qubes OS defaults)

## Leads by confidence

- **High confidence (1):**
  - `LEAD X44-0275-01` (`xen/arch/x86/debug.c:99`, `activate_debugregs`): `activate_debugregs()` loads `curr->arch.dr6` into physical hardware `%dr6` (and `set_debugreg()` writes it at `pv/misc-hypercalls.c:95`; Intel VMX `vmx_save_dr()` saves it without resetting at `vmx.c:937`), while neither `paravirt_ctxt_switch_from()` nor `vmx_save_dr()` resets physical `%dr6` to `X86_DR6_DEFAULT`, and `paravirt_ctxt_switch_to()` skips `activate_debugregs()` when `!(v->arch.dr7 & DR7_ACTIVE_MASK)`. Under IDT delivery (`handle_DB_IDT()` -> `handle_DB()` -> `x86_merge_dr6()`), sticky `%dr6` bits (`BD`, `BS`, `BT`, plus `BLD`/`RTM` where supported, plus `B0..B3` on AMD `ICEBP`) leak and can be injected across domain boundaries (HVM/PVH -> PV64 on Intel VMX; PV64 <-> PV64 including dom0 <-> stubdom on Intel and AMD). Present in `r44`, `r43`, and upstream `QubesOS/xen` `dev-qubes` (`119f9b8f47`). Ratings: `defect: low`, `trigger under Qubes defaults: high`.

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0275 LEDGER.tsv`: `OK X44-0275 rows=4`.
- Deliverables copied to `/srv/qubes-lab/runs/completion-20261212/XF44-0275/` on `aws`: `LEDGER.tsv`, `LEDGER.times`, `CLASS.md`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`.
