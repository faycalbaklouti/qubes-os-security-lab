# Summary — XF44-0088 (Chunk X44-0088)

## Scope & Counts

- **Chunk:** `X44-0088` (`r44`, class `G`, priority `G03 PV emulation`, 1035 lines across 7 files under `xen/arch/x86/pv/`)
- **Files reviewed:**
  - `xen/arch/x86/pv/emulate.c:1-142` (4 functions)
  - `xen/arch/x86/pv/emulate.h:1-26` (1 function)
  - `xen/arch/x86/pv/gpr_switch.S:1-52` (2 asm functions)
  - `xen/arch/x86/pv/iret.c:1-240` (3 functions)
  - `xen/arch/x86/pv/misc-hypercalls.c:1-276` (6 functions)
  - `xen/arch/x86/pv/mm.c:1-115` (3 functions)
  - `xen/arch/x86/pv/mm.h:1-184` (9 functions)
- **Ledger counts (`ledger_check.py` result: `OK X44-0088 rows=28`):**
  - Total functions: `28`
  - `clean`: `25`
  - `lead`: `1`
  - `unreachable`: `0`
  - `not-built`: `2` (`compat_iret` and `init_xen_pae_l2_slots`, both under `#ifdef CONFIG_PV32` with `# CONFIG_PV32 is not set` in `xen/.config`)

## Leads by Confidence

- **Low defect / Low trigger under Qubes defaults (dom0-only correctness bug, non-security):**
  - `LEAD X44-0088-01` — `xen/arch/x86/pv/misc-hypercalls.c:60` (`set_debugreg()`): reads `curr->domain->arch.cpu_policy` instead of `v->domain->arch.cpu_policy` when adjusting DR6/DR7 reserved bits (`x86_adj_dr6_rsvd` / `x86_adj_dr7_rsvd`). When `XEN_DOMCTL_setvcpucontext` (`XSM_PRIV`, dom0-only) configures a foreign PV domain's vCPU via `arch_set_info_guest()`, DR6/DR7 RTM/BLD bit sanitization follows dom0's policy rather than the target domain's policy. Present in both `r44` and `r43`, and still unfixed in newest upstream `QubesOS/xen` (`dev-qubes` `119f9b8f47`). Not reachable by untrusted domains in the Qubes threat model (no security impact; no PR/issue queued per non-security submission stop rule).

## Reachability & XSA History Verification

- `scope.tsv` class `G` is accurate for PV64 stub domains across all 7 files, with `compat_iret` and `init_xen_pae_l2_slots` compiled out (`CONFIG_PV32=n`) and `gpr_switch.S` (`load_guest_gprs`/`save_guest_gprs`) only invoked when `admin_io_okay()` permits direct hardware port I/O.
- Historical XSAs touching this chunk (`XSA-243`, `XSA-298`, `XSA-444`, `XSA-469`) were re-checked at their fix sites and across sibling paths in `r44`; all four fixes remain complete in this chunk.

## Model Record

- Session model (verified from session transcript `/root/.omo/agent/sessions/--srv-lanes-XF44-0088--/2026-12-21T01-29-45-997Z_01a29638-0f0d-7206-8957-63d3fa085825.jsonl`):
  - Source audit, caller tracing, bug-class review, duplicate/variant checks, and internal deliverable authoring (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (`xhigh` reasoning; 100% of assistant turns, no refusal fallbacks).
- No submitted code or public prose was generated or queued.
