# Summary — XF44-0014

Chunk: `X44-0014` (`r44`, class `G`, 1,429 lines, 57 functions)
Files reviewed:
- `xen/arch/x86/x86_64/entry.S:1-1335` (57 assembly symbols)
- `xen/arch/x86/x86_64/physdev.c:1-94` (0 standalone symbols in `chunks/X44-0014.tsv`; compat macro/CHECK wrapper compiling `compat_physdev_op()` via `#include "../physdev.c"`, reviewed in full)

## Counts

| Metric | Count |
|---|---:|
| Functions | 57 |
| clean | 53 |
| lead | 2 (`restore_all_guest`, `create_bounce_frame`) |
| unreachable | 2 (`early_page_fault`, `trap_nop`) |
| not-built | 0 |
| Leads in `FINDINGS.md` | 4 |

Ledger gate: `python3 /srv/lanes/xenwave/ledger_check.py X44-0014 LEDGER.tsv` -> `OK X44-0014 rows=57`.

## Leads by Confidence

### High defect confidence
1. **`X44-0014-01`** (`xen/arch/x86/x86_64/entry.S:184`, `restore_all_guest`) — `defect: high`, `trigger under Qubes defaults: low`
   - FRED exit jump to `eretu_exit_to_guest` bypasses IDT `EFLAGS.IF` enforcement (XSA-202 regression), letting FRED `SYSENTER` (`traps.c:2458`) return to a Ring-3 PV64 guest with hardware `IF == 0` (pCPU lockup/hang on release, `ASSERT` panic on debug).
   - Status: duplicate of `EXP-U71/finding-01` (already verified in Bochs; still unpatched in newest upstream `119f9b8f47`; Intel FRED + opt-in `fred=1` only; `r43` unaffected).
2. **`X44-0014-03`** (`xen/arch/x86/x86_64/entry.S:200`, `restore_all_guest`) — `defect: high`, `trigger under Qubes defaults: low`
   - Unpatched **XSA-516 / CVE-2026-79609** in both Qubes `r44` (Xen 4.22.0-1) and `r43` (Xen 4.19.6-9): the XPTI L4 page-table copy indexes `DIRECTMAP_VIRT_START` with raw `VCPU_cr3`, overflowing past the 5 TB PV directmap ceiling (`HYPERVISOR_VIRT_END`) into guest-controlled virtual address space if a PV64 guest's L4 page table sits above 5 TB RAM.
   - Status: fixed upstream in commit `288fb615858e` (2026-09-29), missing backport in `qubes-vmm-xen` `main` (`r44`) and `release4.3` (`r43`). Not a novel upstream Xen bug; noted as missing Qubes security backport (rare on desktop hardware since it requires >5 TB physical RAM).

### Medium defect confidence
3. **`X44-0014-02`** (`xen/arch/x86/x86_64/entry.S:184`, `restore_all_guest`) — `defect: medium`, `trigger under Qubes defaults: low`
   - FRED exit jump to `eretu_exit_to_guest` bypasses PV `MSR_SPEC_CTRL`, `VERW` (`spec-ctrl=unpriv-mmio`), and `XPTI` CR3 switching (paired with `entry-fred.S` omitting `SPEC_CTRL_ENTRY_FROM_PV`, and `spec_ctrl.c:1138` disabling `opt_ibpb_ctxt_switch` when `ibpb-entry` is active).
   - Status: duplicate of `EXP-U71/finding-02` (already reported to the Xen security team and closed/retracted on 2026-12-17 as intended current FRED behavior; `r43` unaffected).

### Low defect confidence (non-security ABI note)
4. **`X44-0014-04`** (`xen/arch/x86/x86_64/entry.S:573`, `create_bounce_frame`) — `defect: low`, `trigger under Qubes defaults: medium`
   - 64-bit `movq UREGS_ss+8(%rsp), %rax` pushes FRED upper-48-bit event metadata onto the PV64 guest stack in the `SS` slot (non-security ABI inconsistency; only the guest's own event metadata, and `do_iret` uses only the low 16 bits).
   - Status: duplicate of `EXP-U71-N02` (classified `bug:low`, non-security; `r43` unaffected).

## Duplicate & Submission Status

- No new unfiled security bugs remain for upstream submission from this chunk:
  - `X44-0014-01`, `X44-0014-02`, and `X44-0014-04` are duplicates of earlier lane `EXP-U71` (`finding-01`, `finding-02`, and `note-fred-bounce-ss.md`).
  - `X44-0014-03` is already fixed upstream as **XSA-516 / CVE-2026-79609** (`288fb615858e`), though not yet backported into `qubes-vmm-xen` `r44` or `r43`.
- No judge queue items or proof-for-publish folders were created (source-review-only wave lane; no credentials used).

## Model Record

From this session's transcript (`/root/.omo/agent/sessions/--srv-lanes-XF44-0014--/2026-12-20T23-49-02-468Z_01a295db-d784-7838-9786-f685bca50e44.jsonl`):
- Source audit, ledger construction, bug-class checklist, duplicate checks, variant searches, and findings write-up: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant turns; no refusal fallbacks; no fix code or submitted prose written).
