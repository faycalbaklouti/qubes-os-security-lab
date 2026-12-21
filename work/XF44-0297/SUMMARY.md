# Summary - XF44-0297 (Chunk X44-0297)

## Scope

- **Chunk:** `X44-0297`
- **Tree:** `r44` (`RELEASE-4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`, 4.22.0-1)
- **Comparison trees:** `r43` (`RELEASE-4.19.6` + `release4.3` rel 9) and upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD `119f9b8f47`)
- **Span:** `xen/common/sched/rt.c:1396-1645` (250 lines, 2 functions: `rt_dom_cntl`, `repl_timer_handler`, plus `sched_rtds_def` and `REGISTER_SCHEDULER`)
- **Initial class:** `D0`
- **Final class:** `D0` (`0` class changes; both functions remain dom0 only under Qubes OS defaults)

## Counts

| Metric | Count |
|---|---:|
| Total functions | 2 |
| `clean` | 0 |
| `lead` | 1 (`rt_dom_cntl` - dom0-only memory-safety `code-note`) |
| `unreachable` | 1 (`repl_timer_handler` - dom0 only, non-default RTDS) |
| `not-built` | 0 |
| Distinct leads in `FINDINGS.md` | 1 (0 security, 1 `code-note`) |
| Class changes (`D0 -> G`) | 0 |

## Leads

| Lead ID | Location | Type | Defect | Trigger under Qubes defaults | Confidence | Summary |
|---|---|---|---|---|---|---|
| `X44-0297-01` | `xen/common/sched/rt.c:1479` | `code-note` | `high` | `low` | `high` | `rt_dom_cntl()` (`:1428, 1456, 1479`) races with concurrent dom0 `XEN_SYSCTL_CPUPOOL_OP_MOVEDOMAIN` -> `sched_move_domain()`, causing UAF via synchronous `sched_move_domain_cleanup()`, cross-scheduler type confusion, up to 72-byte heap OOB read/write (`struct null_unit`), and `q_remove()`/`runq_insert()` heap corruption (`struct csched2_unit`); unfixed in `r44`, `r43`, and `dev-qubes` |

## Gate verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0297 LEDGER.tsv`: `OK X44-0297 rows=2` (exit code 0).
- `FINDINGS.md` `## LEAD` header verified against `wave_status.py`'s `LEAD_RE` regex: 1/1 matched, 0 malformed.
- No guest-reachable security paths found; no `JUDGE-QUEUE` items queued (source review only, non-security submissions stopped).

## Model record

From the session transcript (`/root/.omo/agent/sessions/--srv-lanes-XF44-0297--/2026-12-21T06-42-25-423Z_01a29756-4e0f-7edf-9410-95e09ad726f7.jsonl`):

- **Model used across all assistant turns:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), no refusal fallback triggered.
- **Steps performed by this model:** xenwave input inspection, class check and XSM/toolstack reachability trace, exhaustive line-by-line audit of `rt.c:1396-1645` and bug-class checklist (a-l), x86_64 struct offset verification, upstream (`dev-qubes`) / `r43` / tracker duplicate checks, `xenidx.py` caller/callee/similar/query variant search, deliverable generation (`LEDGER.tsv`, `LEDGER.times`, `CLASS.md`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`), and `ledger_check.py` validation.
