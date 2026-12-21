# Summary — XF44-0250 (`tools/xenstored/core.c:2930-3341`, tree `r44`)

## Counts

- Functions reviewed: 11
- Clean: 10
- Lead: 1
- Unreachable: 0
- Not-built: 0
- Gate check (`ledger_check.py X44-0250 LEDGER.tsv`): `OK X44-0250 rows=11`

## Leads by confidence

- **High defect / Low trigger under Qubes defaults**:
  - `X44-0250-01` (`tools/xenstored/core.c:2956`, paired with `dump_input_buffered_data` at `core.c:2920`): Unprivileged guest racing `intf->req_prod` between `domain_can_read` (`domain.c:540`) and `readchn` (`domain.c:498`) leaves `conn->in` allocated with `inhdr = true, used = 0`. During a dom0-initiated `xenstore-control live-update`, `dump_state_buffered_data:2956` calls `dump_input_buffered_data` which calls `fwrite(&in->hdr, 0, 1, fp) != 1`, returning `"Dump read data error"` and aborting live-update (even with `-F`). Present in `r44`, `r43`, and upstream `QubesOS/xen` `dev-qubes` HEAD (`119f9b8f47`). Trigger under Qubes defaults is low because Qubes OS does not run `xenstore-control live-update` automatically and no crash, memory corruption, or isolation break occurs.

## Clear dom0-only bugs noted (non-security, not leads)

- `read_state_node` (`tools/xenstored/core.c:3323-3328`): `write_node_raw(NULL, name, node, ..., true)` calls `domain_memory_add` -> `domain_acc_add(..., no_dom_alloc = true)` before `domain_nbentry_inc(&conn, get_node_owner(node))` (which uses `no_dom_alloc = false` -> `find_or_alloc_existing_domain`), causing `corrupt()` and `barf("write node error restoring node")` if dom0 live-updates while a node is owned by an existing non-introduced domain. Also leaves `node->acc.domid` uninitialized at line 3275 (`db_write:611` reads it, unused because `old_acc.memory == 0`) and performs redundant `get_parent`/`add_child("/")` + minor `priv_domid` accounting drift when `name == "/"`.
- `dump_state_buffered_data` (`tools/xenstored/core.c:2960`): `sc->data_in_len = len` truncates `unsigned int` to `uint16_t` without bounds checking (only reachable by privileged dom0 with >15 delayed 4 KiB requests; unprivileged guests are capped at 1 delayed request in `delay_request:380`, max 8224 bytes).

## Scope note cross-check

`scope.tsv` marks `tools/xenstored/core.c` as class `G`. All 11 functions in chunk `X44-0250` (`core.c:2930-3341`) are C `xenstored` live-update state dump/restore routines (`NO_LIVE_UPDATE` is unset on Linux because `O_CLOEXEC` is defined). They process guest-controlled buffered data and store nodes, but only run when dom0 invokes `xenstore-control live-update`.

## Model record (from session transcript)

- Source review, bug-class checklist, upstream/tracker duplicate search, variant analysis, and report writing: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant turns; no refusal fallback triggered).
- No fix code or user-facing public prose was written (source-only finder lane; nothing queued, pushed, posted, or mailed).
