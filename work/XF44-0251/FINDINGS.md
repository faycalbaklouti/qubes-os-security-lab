# Findings — X44-0251 (`tools/xenstored/core.h:1-497`, tree `r44`)

No leads.

## Why the bug-class pass found nothing

`tools/xenstored/core.h` is an internal header for the single-threaded C `xenstored` daemon in dom0. Its executable content consists of 6 short `static inline` helper functions (`get_node_owner`, `node_to_node_perms`, `perm_for_conn_from_node`, `node_perms_to_node`, `domid_is_unprivileged`, `domain_is_unprivileged`) and 2 logging macros (`log`, `trace_tdb`), alongside struct definitions, constants, and prototypes.

Every function and macro in the chunk was audited in source order against all callers in `r44/tools/xenstored/` and across all 12 bug classes (a–l):

1. **Permission helpers (`get_node_owner`, `node_to_node_perms`, `perm_for_conn_from_node`, `node_perms_to_node`):** All callers maintain `node != NULL`, `node->perms != NULL`, and `node->hdr.num_perms >= 1`. In `node_perms_to_node` (`core.h:286`), assigning `unsigned int perms->num` to `uint16_t node->hdr.num_perms` cannot truncate because `do_set_perms` (`core.c:1828-1863`) only parses messages bounded by `XENSTORE_PAYLOAD_MAX` (4096, `core.c:2200`) and additionally enforces `ACC_NPERM` (default 5, `domain.c:105`) for unprivileged domains. Shallow pointer transfers in `node_to_node_perms` and `node_perms_to_node` remain valid across `do_set_perms` (`old_perms.p` stays attached to `node`/`ctx` through `fire_watches`) and `perm_for_conn_from_node` (stack-local `struct node_perms`).
2. **Privilege helpers (`domid_is_unprivileged`, `domain_is_unprivileged`):** `priv_domid` is initialized during startup (`core.c:2777,2798`, `domain.c:1624-1648`, dom0 = 0 under Qubes defaults; `barf()` if undetermined) before any guest traffic is served. All HVM/PVH AppVMs, PV64 stub domains, and driver domains (`sys-net`, `sys-usb`) have `conn != NULL` and daemon-assigned `conn->id != priv_domid`, so all 13 callers of `domain_is_unprivileged` and 4 callers of `domid_is_unprivileged` enforce unprivileged quotas and `EACCES`/`EPERM` restrictions.
3. **Macros and structs:** `DEFAULT_BUFFER_SIZE` (16) exceeds every `xsd_errors` string (max 10 bytes with NUL) and is bounds-checked at every copy site. `log(...)` preserves `errno`, checks `talloc_asprintf` for `NULL`, and always passes `"%s\n", s` to `trace`/`syslog` (no format-string bug). All 8 historical XSAs touching `core.h` only updated struct fields, constants, or prototypes whose implementation resides in `.c` files outside this chunk.

## Reachability check (`scope.tsv`)

`scope.tsv` marks `tools/xenstored/core.h` as class `G` ("C xenstored (what Qubes runs, OCaml tools are off): parses every qube's xenbus ring messages and keeps the per-domain nodes, watches, transactions and quotas"). This note is accurate: all 6 inline functions are compiled (`built=yes`) into `tools/xenstored/xenstored` and are directly executed on xenbus ring requests from unprivileged HVM/PVH qubes, stub domains, and driver domains.

## Tree comparison (`r43` and newest upstream `dev-qubes`)

- **Newest upstream (`aws:/srv/qubes-lab/repos/xen/tools/xenstored/core.h`):** identical to `r44` (empty diff).
- **`r43` comparison (`trees/r43/tools/xenstored/core.h`):** `r44` renamed `dom0_domid` to `store_domid`, removed `xenbus_master_domid()`, and narrowed `domid_is_unprivileged(domid)` from `domid != dom0_domid && domid != priv_domid` to `domid != priv_domid` (plus live-update/stubdom header declarations). Under Qubes OS defaults, `xenstored` runs in dom0 (`store_domid == priv_domid == 0`), so both trees classify every non-dom0 domain identically; in non-Qubes xenstore-stubdom setups, `r44` is strictly tighter (`store_domid` is no longer treated as privileged).
