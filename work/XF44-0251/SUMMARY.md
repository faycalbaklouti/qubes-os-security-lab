# Summary — XF44-0251 (`X44-0251`, `tools/xenstored/core.h:1-497`, tree `r44`)

## Counts

- Functions reviewed: 6
- Clean: 6
- Lead: 0
- Unreachable: 0
- Not-built: 0

## Leads by confidence

- High: 0
- Medium: 0
- Low: 0

No leads were found in `tools/xenstored/core.h:1-497`. All 6 inline functions (`get_node_owner`, `node_to_node_perms`, `perm_for_conn_from_node`, `node_perms_to_node`, `domid_is_unprivileged`, `domain_is_unprivileged`), macros (`log`, `trace_tdb`, `DEFAULT_BUFFER_SIZE`, `WALK_TREE_*`), and struct definitions were audited in source order against all callers in `r44/tools/xenstored/`, XSA history (XSA-115, 206, 322, 325, 326, 415, 418, 419), `r43`, and newest upstream `dev-qubes`.

`scope.tsv` classification (`G`) and reachability note are confirmed accurate: all 6 functions are compiled into dom0 C `xenstored` and reached by unprivileged qubes, stub domains, and driver domains over xenbus ring requests.

## Ledger verification

`python3 /srv/lanes/xenwave/ledger_check.py X44-0251 /srv/lanes/XF44-0251/LEDGER.tsv` -> `OK X44-0251 rows=6` (exit 0).

## Model record

From this session's transcript (`PI_SESSION_FILE`):
- Source review, caller/invariant tracing, bug-class audit, ledger and report writing: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). No refusal fallback occurred.
