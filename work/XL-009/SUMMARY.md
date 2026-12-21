# XL-009 summary: live lab test of X44-0075-01

## Results

| Lead | Verdict | Summary |
|---|---|---|
| `X44-0075-01` | `reproduced` | Reproduced 3/3 with `fsts (%rbx)` (`d9 13`) and 1/1 with `fnstcw (%rbx)` (`d9 3b`, FPU-control path) on stock `xen44` release (Xen 4.22.0, `debug=n`, KSM=0), and 3/3 with `fsts (%rbx)` and 1/1 with `fnstcw (%rbx)` on stock `xen43` release (Xen 4.19.6-9, `debug=n`, KSM=0). A PV64 XTF guest with `VMASST_TYPE_writable_pagetables` enabled executing `fsts` or `fnstcw` against a read-only mapping of its own L1 page table deterministically panicked Xen in Ring 0 (`FATAL PAGE FAULT`, `RIP: e008:[<0000000000000000>]`, `cr2: 0000000000000000`, `error_code=0010`) through `x86_emulate.c#put_fpu` <- `x86_emulate` <- `pv_ro_page_fault` on SMEP/SMAP-enabled hardware (`cr4=0x003426e0`, `CET_IBT=0`). Both normal-use checks (`test-pv64-example` and `test-pv64-xl009-fpu-ptwr~normal`, proving `ptwr` `movq` updates and normal x87 stores work cleanly) passed on all 8 boots before the trigger. No fix was written. |

## Models used, from the session transcript

Checked from `PI_SESSION_FILE` (`/root/.omo/agent/sessions/--srv-lanes-XL-009--/2026-12-21T09-41-04-528Z_01a297f9-dd90-79cd-8126-6ca9f6f666c7.jsonl`). No refusal fallback or secondary model answered any turn. No fixes or user-facing documents were written (only the minimal XTF observation test harness and internal lane notes).

| Step | Model (from transcript) |
|---|---|
| Input review (`XV-008/VERIFY.md`, `XF44-0075/FINDINGS.md`, `XF44-0077/FINDINGS.md`, `r44`/`r43` Xen source verification, `xenlab/README.md`) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, `xhigh`) |
| Minimal XTF PV64 observation test (`scripts/xl009-fpu-ptwr/`) and driver script (`scripts/run_xl009_one.sh`) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, `xhigh`) |
| Live lab runs on `xen44` release (3x `fsts` + 1x `fnstcw`) and `xen43` release (3x `fsts` + 1x `fnstcw`), normal-use checks, and VM cleanup | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, `xhigh`) |
| Deliverables (`LAB.md`, `SUMMARY.md`, `STATUS`) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, `xhigh`) |

## Deliverables in `R/XL-009/` on `aws`

- `LAB.md` — `LAB X44-0075-01: reproduced`, environment/versions/KSM/CPU features (SMEP/SMAP/CET-IBT), commands for fix verification, verbatim decisive console traces, normal-use checks, and evidence tier.
- `SUMMARY.md` — this summary and transcript-verified model record.
- `STATUS` — `done: 1 reproduced, 0 not reproduced, 0 blocked`.
- `scripts/` — `xl009-fpu-ptwr/{Makefile,main.c,normal.cfg.in,fsts.cfg.in,fnstcw.cfg.in}`, `run_xl009_one.sh`, `SHA256SUMS`.
- `logs/` — `xen44-release-fsts-run{1,2,3}.{log,serial.log}`, `xen44-release-fnstcw-run1.{log,serial.log}`, `xen43-release-fsts-run{1,2,3}.{log,serial.log}`, `xen43-release-fnstcw-run1.{log,serial.log}`.
