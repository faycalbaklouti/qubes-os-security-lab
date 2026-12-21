# Summary — Chunk X44-0258

- **Chunk**: `X44-0258` | tree `r44` (Xen `4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`) | initial class `D0`
- **Files**: `tools/xenstored/control.c:1-365` (13 functions), `tools/xenstored/lu.c:1-531` (20 functions), `tools/xenstored/lu_daemon.c:1-59` (3 functions) — 955 lines, 36 functions total (all `built=yes`).

## Counts

| Metric | Count |
|---|---:|
| Total functions | 36 |
| `clean` | 7 |
| `lead` | 3 |
| `unreachable` | 26 |
| `not-built` | 0 |
| Class changes (`D0 -> G`) | 8 |
| Remaining `D0` | 28 |

## Class Changes Summary

8 functions in `tools/xenstored/lu.c` were moved from `D0` to `G` (details in `CLASS.md`):
- Directly invoked on every guest Xenstore message: `lu_is_pending`.
- Invoked on or processing guest-controlled connections, transactions, watches, buffered data, or Xenstore nodes during dom0 live-update: `lu_get_connection`, `lu_read_data`, `lu_read_state`, `lu_check_lu_allowed`, `lu_reject_reason`, `lu_dump_state`, `do_lu_start`.

All 13 functions in `tools/xenstored/control.c`, the remaining 12 functions in `tools/xenstored/lu.c`, and all 3 functions in `tools/xenstored/lu_daemon.c` remain `D0` (strictly gated by `XS_FLAG_PRIV` / `domain_is_unprivileged(conn)` or dom0-only root files and arguments).

## Leads Summary

| Lead ID | Location | Class / Kind | Defect | Trigger (Qubes defaults) | Upstream (`dev-qubes` `119f9b8f47`) / Tracker Status |
|---|---|---|---|---|---|
| `X44-0258-01` | `tools/xenstored/lu.c:168` (`lu_read_state`) | `G` / Security | `high` | `low` | Unfixed in `dev-qubes` (`watch.c:357` trigger fixed upstream via XSA-514 `6b30eca0e388`); `lu_read_state` validation gap & forged-record/early-END impact not previously tracked (related `watch.c:357` DoS tracked in `X44-0256-01` / Advisory 60). |
| `X44-0258-02` | `tools/xenstored/lu.c:399` (`lu_activate_binary`) | `D0` / `code-note` | `high` | `low` | Unfixed in `dev-qubes` (regression from `42630ceddf` in `r44`); **new**, not previously in tracker. |
| `X44-0258-03` | `tools/xenstored/lu.c:110` (`lu_get_dump_state`) | `D0` / `code-note` | `low` | `low` | Unfixed in `dev-qubes` (regression from `b29e3a26c2` in `r44`); duplicate of tracker patch `patches/verified/final-completion-20261212/20-xen-xenstored-live-update-fdopen-check.diff`. |

## Gate Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0258 LEDGER.tsv`: `OK X44-0258 rows=36` (exit 0).
- `LEDGER.times`: 36 timestamped rows matching `LEDGER.tsv` in source order.

## Model Record (from session transcript)

- Transcript: `/root/.omo/agent/sessions/--srv-lanes-XF44-0258--/2026-12-21T06-18-47-103Z_01a29740-a9bf-70e2-bee7-1074e275a6d2.jsonl`
- All steps (class check, full source review of 36 functions, bug-class checklist, upstream/tracker duplicate search, variant queries, ledger and report generation): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant turns; no refusal fallbacks).
- No subagents were started, no lab tests or PoC code were written, and nothing was pushed, posted, or mailed.
