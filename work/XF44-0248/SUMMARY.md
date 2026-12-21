# Summary: XF44-0248 (Chunk X44-0248)

- **Chunk**: `X44-0248` | tree `r44` | class `G` | `tools/xenstored/core.c:1-1500`
- **LEDGER counts** (`ledger_check.py`: `OK X44-0248 rows=59`):
  - Total functions: 59
  - `clean`: 54
  - `lead`: 2 (`db_write` lines 594-658, `write_node_raw` lines 815-859, corresponding to 1 defect)
  - `unreachable`: 3 (`absolute_filename`, `close_log`, `reopen_log` — dom0 startup, SIGHUP, or privileged `XS_CONTROL` only)
  - `not-built`: 0
- **`scope.tsv` reachability check**: Accurate at file level (Qubes runs C `xenstored` with `OCAML_TOOLS=n` and parses every qube's xenbus ring messages). Within lines 1-1500, 56 of 59 functions are guest-reachable and 3 (`absolute_filename`, `close_log`, `reopen_log`) are dom0-only.

## Leads by confidence
1. **High confidence (`defect: high`, `trigger under Qubes defaults: high`)**:
   - `LEAD X44-0248-01` (`tools/xenstored/core.c:628`, `tools/xenstored/core.c:856`): `db_write()` returns `ENOMEM` from `domain_memory_add()` without setting `errno`, and `write_node_raw()` returns `EIO` without setting `errno`. Callers `do_set_perms()` (`core.c:1868`, immediately after `acc_add_changed_dom()` sets `errno = 0` at `domain.c:1057`) and `do_write()` (`core.c:1622`) return `errno` (`0`) without calling `send_ack()`/`send_reply()`, leaving `conn->in != NULL` and aborting `xenstored` at `consider_message()` (`core.c:2158: assert(conn->in == NULL)`). Same bug class as `XSA-481` / `CVE-2026-23555`, introduced in `XSA-326`, present in `r43`, `r44`, and upstream `HEAD` (`119f9b8f47`), and not previously recorded in the tracker.

## Model record
- **Session model (from transcript `PI_SESSION_FILE`)**: `ai-gateway/gemini/gemini-4-neon` (`xhigh`) — performed all steps (source review, ledger recording, bug-class checklist, duplicate/variant/XSA checks, and report drafting); no refusal fallback occurred and no fix code or external submission prose was written.
