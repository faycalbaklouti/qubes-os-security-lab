# Summary — XF44-0019 (Chunk X44-0019)

Chunk: `X44-0019` | tree `r44` | class `G` | `xen/common/kernel.c:1-769;xen/common/multicall.c:1-135` | 904 lines | 19 functions.

## Counts

| Metric | Count |
|---|---:|
| Functions | 19 |
| `clean` | 4 |
| `lead` (functions) | 1 (`do_multicall`) |
| `unreachable` | 13 |
| `not-built` | 1 (`__trace_multicall_call`, `CONFIG_TRACEBUFFER=n`) |
| Leads in `FINDINGS.md` | 4 |

Ledger verification: `python3 /srv/lanes/xenwave/ledger_check.py X44-0019 LEDGER.tsv` -> `OK X44-0019 rows=19` (exit 0).

## Leads by Confidence

All four leads are in `do_multicall` (`xen/common/multicall.c:36-125`). None breaks Xen memory safety, isolation, or host availability; all four affect only the calling guest's own return value or continuation handling.

| Lead ID | Location | Summary | Defect | Trigger (Qubes defaults) | Duplicate / Upstream status |
|---|---|---|---|---|---|
| `X44-0019-01` | `xen/common/multicall.c:94` | Missing `hypercall_cancel_continuation(curr)` when `__copy_field_to_guest()` fails after sub-call preemption; returns `-EFAULT` with `curr->hcall_preempted == true`, causing RIP rewind/re-execution with `rax = -EFAULT` (`-ENOSYS`) | `high` | `high` | New (not in tracker); unfixed in `r44`, `r43`, and upstream `119f9b8f47a2` (regression from `b26c93fb1b`) |
| `X44-0019-02` | `xen/common/multicall.c:124` | Passes 64-bit `unsigned long` `nr_calls - i` with `"hi"` (`unsigned int`) format to `hypercall_create_continuation()`, truncating counts `>= 2^32` on preemption | `high` | `high` | Duplicate of tracker `EXP-U56-N04` (non-security `bug:low`); unfixed in `r44` and upstream `119f9b8f47a2` (introduced by `d2bbb0d4554`; not present in `r43`) |
| `X44-0019-03` | `xen/common/multicall.c:42` | `int rc` (32-bit signed) truncates 64-bit `mcs->call.result` (`iret_saved.rax` from `do_iret()`) on `disp == mc_exit` in PV64 multicalls | `medium` | `high` | Briefly noted out-of-chunk in `XF44-0012/CHECKLIST.md:71`, no prior finding; unfixed in `r44`, `r43`, and upstream `119f9b8f47a2` (introduced by XSA-213 `22c096c99d8`) |
| `X44-0019-04` | `xen/common/multicall.c:113` | `if ( unlikely(disp == mc_preempt) && i < nr_calls )` omits `!rc`, discarding `-EFAULT` and creating a misaligned continuation (`call_list` not advanced, `nr_calls - i` decremented) | `medium` | `low` | New (not in tracker); unfixed in `r44`, `r43`, and upstream `119f9b8f47a2` (introduced by XSA-213 `22c096c99d8`) |

## Clean / Unreachable / Not-Built Overview

- `xen/common/kernel.c`: `do_xen_version` (`:566-759`), `xenver_varbuf_op` (`:508-564`), and `print_tainted` (`:388-406`) are `clean`. XSA-122 zeroing and XSA-254/dummy XSM gating (`XSM_PRIV` on `XENVER_commandline`, `XENVER_commandline2`, `XENVER_build_id`) hold across all paths. The other 13 functions are `unreachable` from untrusted domains under Qubes defaults (boot `__init`, `XSM_PRIV` hypfs runtime parameters, or `CONFIG_HVM_FEP=n`).
- `xen/common/multicall.c`: `__trace_multicall_call` (`:22-25`) is `not-built` (`CONFIG_TRACEBUFFER=n`); `trace_multicall_call` (`:28-34`) is `clean` (immediate no-op return on compile-time `tb_init_done == false`).

## Model Record (from session transcript)

- Transcript: `/root/.omo/agent/sessions/--srv-lanes-XF44-0019--/2026-12-20T23-59-57-390Z_01a295e5-d5ce-743f-9075-ca45d04b808d.jsonl`
- Source review, ledger construction, bug-class checklist, duplicate/r43/variant checks, and summary: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant turns; no refusal fallbacks occurred).
- No fix code, patches, PR/issue prose, or user-facing docs were written (source review only; no judge queue items created).
