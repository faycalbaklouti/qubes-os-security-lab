# Summary - Chunk X44-0327 (Lane XF44-0327)

## Scope
- Tree: `r44` (`/srv/lanes/xenwave/trees/r44`), Xen 4.22.0 + qubes-vmm-xen `main` queue (no Qubes patches touch `xen/arch/x86/cpu/shanghai.c`; file is identical in `r43` and newest upstream `/srv/qubes-lab/repos/xen`).
- File reviewed: `xen/arch/x86/cpu/shanghai.c:1-20` (1 function, 20 lines, `obj-y += shanghai.o` in `xen/arch/x86/cpu/Makefile:12`).
- XSA history: none (`xsa-history.tsv:104`).
- `ledger_check.py X44-0327 LEDGER.tsv`: `OK X44-0327 rows=1` (exit 0).
- `LEDGER.times`: 1 timestamp recorded (`init_shanghai` at `2026-12-21T07:29:31Z`).

## Counts
- Total functions: 1
- `clean`: 0
- `lead`: 0
- `unreachable`: 1 (`init_shanghai`)
- `not-built`: 0
- Class changes: 0 (remains `BOOT`; boot and dom0-only `XSM_PRIV` S3 resume / CPU online paths with hardware CPUID input only)
- Leads: 0

## Model Record
- Every step of this lane (input inspection, source review, caller and XSM reachability verification across `r44`, `r43`, and upstream `xen`, ledger recording and validation, and report writing) ran on `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`), verified from the session transcript (`/root/.omo/agent/sessions/--srv-lanes-XF44-0327--/2026-12-21T07-22-41-989Z_01a2977b-2dc5-7a47-b9b1-86cc9a1db88e.jsonl`; no refusal fallback occurred).
- No fix code, patches, PRs, issues, mails, or public proof folders were written or queued (source-review finder lane only).
