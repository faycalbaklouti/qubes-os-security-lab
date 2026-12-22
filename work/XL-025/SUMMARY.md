# XL-025 summary

Lab verification of Xen per-file audit leads `X44-0190-02` and `V-020-01` (from `XV-020/VERIFY.md` and `XV-020/VARIANTS.md`). No fix code was written, no upstream submission or judge queue item was created, and no Matrix posts were made.

## Verdicts

- `X44-0190-02`: **reproduced** (`LAB.md`, `logs/X44-0190-02-full.log`, `logs/X44-0190-02-partB-stubdom.log`, `logs/XL-025-rcu-r44.serial.log`). Confirmed all RCU-idle windows under `acpi_processor_idle()` on `xen44 debug` without delay; reproduced premature RCU frees and poisoned/reallocated node reads in 3/3 runs with a 5 ms injected delay (`72`, `106`, `93` hits) vs `0` hits on the active-CPU control (`746` delayed lookups, `4,016,128` node frees); bounded unassisted zero-delay hit rate (`0` hits over 60 s across `11,348,992` `PHYSDEVOP_map_pirq` calls and `100,105` idle `do_IRQ_guest()` calls); and verified unprivileged PV64 stub-domain reachability (`500/500` `-ENODEV`, `+1,500` `call_rcu` frees on an HVM64 target).
- `V-020-01`: **reproduced** (`LAB.md`, `logs/V-020-01-r44-run{1,2,3}.log`, `logs/V-020-01-r43-control.log`, `logs/V-020-01-debug-probe.serial.log`). Reproduced live host hang 3/3 on unmodified `xen44 release` (`16 s`, `40 s`, `16 s`) with `arat=0 hpetbroadcast` and C2 uploaded via `XENPF_set_processor_pminfo`, verified via two QMP snapshots 5 s apart showing CPU#2 stuck in `reprogram_hpet_evt_channel` (`RDX=0`, `R9=1`, `IF=0`) and CPU#0 deadlocked in `_spin_lock` inside `handle_hpet_broadcast` (`IF=0`). Unmodified `xen43 release` completed all 250,000 iterations (`1,052,090` C2 entries) with no hang.

## Lab cleanup

All `xenlab` VMs created by `XL-025` on `aws` (`XL-025-hpet-r44`, `XL-025-hpet-r44-r1`, `XL-025-hpet-r44-run1`, `XL-025-v020-r1`, `XL-025-v020-run1`, `XL-025-v020-r44-1`, `XL-025-v020-r44-2`, `XL-025-v020-r44-3`, `XL-025-v020-r43`, `XL-025-rcu-r44`) were stopped via `xenlab stop` and their qcow2 overlays deleted (`xenlab list`: `running 0/8`, `MemAvailable 112 GB`, zero `xenlab-XL-025` QEMU processes).

## Models used (from session transcript)

- `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`): primary model across the session (123+ assistant messages) — source inspection, test planning, harness/test writing (`upload_cx.c`, `xl025-hpet-wrap`, `qmp_capture.py`, `apply_rcu_obs.py`, `pirq_churn.c`, `set_target.c`, `xl025-tgt`, `xl025-stub-pirq`), live lab execution, cleanup, and writing `LAB.md`, `SUMMARY.md`, and `STATUS`.
- `ai-gateway/gemini/gemini-4-carbon`: 5 assistant messages during brief automatic fallback (read-only inspection of `xmalloc_tlsf.c`, `radix-tree.h`, and `XL-025-rcu-r44` diagnostic counters after a provider error/refusal on `gemini-4-neon`).
- `ai-gateway-anthropic/claude-opus-5-5`: 2 assistant messages during brief automatic fallback when `gemini-4-carbon` returned an error during monitor event delivery; wrote no code or files.
