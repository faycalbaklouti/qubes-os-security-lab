# Summary: X44-0252 (`tools/xenstored/domain.c:1-1446`, tree `r44`)

## Counts
- Functions reviewed: 60
- Clean: 43
- Lead: 5
- Unreachable: 12
- Not-built: 0
- `ledger_check.py`: `OK X44-0252 rows=60`

## Scope note check (`scope.tsv`)
- `scope.tsv` marks `tools/xenstored/domain.c` as class `G` (C `xenstored`, reached by every qube's xenbus ring messages and per-domain state). Class `G` is accurate: PVH, HVM, driver domains, and PV64 stubdoms all reach ring I/O (`readchn`/`writechn`), WRL, quotas/accounting, `do_get_domain_path`, `do_reset_watches`, `do_get_feature`, and `@releaseDomain` special watches.
- Minor precision note: most `XS_*` payload parsing lives in `core.c`, while lines 1-1446 of `domain.c` implement raw ring chunk I/O, WRL, quotas/accounting, domain lifecycle/teardown, special-watch dispatch, and `XS_GET_DOMAIN_PATH`/`XS_RESET_WATCHES`/`XS_GET_FEATURE` alongside `XS_FLAG_PRIV` dom0 lifecycle handlers (`do_introduce`, `do_release`, `do_resume`, `do_set_target`, `do_is_domain_introduced`, `do_set_feature`).

## Leads by confidence
- **High defect / low trigger under Qubes defaults:**
  - `X44-0252-01` (`tools/xenstored/domain.c:1275`, `do_release`): `talloc_free(domain->conn)` drops a stubdom's `talloc_reference` instead of unlinking autofree ownership, leaving `stubdom->conn->target` dangling after subsequent free (UAF in `perm_allows_conn()` / double-free in `destroy_conn()`). Duplicate of tracker `01-xenstored-release-stubdom-uaf` (`[RFC PATCH 1/2]`); still unfixed in `r44`, `r43`, and upstream `dev-qubes` HEAD `ce17dc6742`.
  - `X44-0252-02` (`tools/xenstored/domain.c:1073`, `domain_conn_reset`): `talloc_free(conn->in)` without `conn->in = NULL` leaves a dangling pointer dereferenced in `handle_input()` after domain re-introduction. Duplicate of tracker `01-xenstored-release-stubdom-uaf` (`[RFC PATCH 2/2]`); still unfixed in `r44`, `r43`, and upstream `dev-qubes` HEAD `ce17dc6742`.
- **Medium defect / high trigger under Qubes defaults (r44 only):**
  - `X44-0252-03` (`tools/xenstored/domain.c:652`, `fire_special_watches`): broadcasts `@releaseDomain/<domid>` against the world-readable `@releaseDomain` node with `XENSTORE_SERVER_FEATURE_WATCHDEPTH` enabled for all domains by default, leaking all domains' domids and shutdown/destroy timing to any unprivileged qube. Duplicate of tracker `ENTRY-XEN-20261217` / `PRIORITY-ENTRY-XEN-F02-20261217`; unfixed in `r44` and upstream `dev-qubes` HEAD `ce17dc6742`, absent in `r43`.
- **Medium defect / medium trigger under Qubes defaults (new):**
  - `X44-0252-05` (`tools/xenstored/domain.c:318`, `wrl_check_timeout`): signed 32-bit integer overflow in `(-domain->wrl_credit * 1000)` before widening to `uint64_t` when a single non-transactional `XS_RM` debits `> 2147` times (e.g. stubdom + HVM deleting `>= 1074` nodes in a shared writable subtree under default `ACC_NODES = 1000`). Not in tracker; unfixed in `r44`, `r43`, and upstream `dev-qubes` HEAD `ce17dc6742`.
- **Medium defect / low trigger under Qubes defaults (new details):**
  - `X44-0252-04` (`tools/xenstored/domain.c:723`, `do_check_domain`): clears `domain->conn = NULL` and forces `*notify = false` even when a stubdom `talloc_reference` keeps `conn` alive and `destroy_domain()` does not run, suppressing `@releaseDomain` (`WATCH_NODOM`) for concurrent shutdowns and leaving a `domain->conn == NULL` crash hazard in `do_introduce` -> `domain_conn_reset`. Unfixed in `r44`, `r43`, and upstream `dev-qubes` HEAD `ce17dc6742`.

## Models used (from transcript)
- Source review, ledger, checklist, variant/duplicate analysis, and summary: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; no refusal fallbacks occurred).
- No public posts, patches, or queue items were created (source-review lane only).
