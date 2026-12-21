# Summary — Lane XF44-0256 (Chunk X44-0256)

## Scope and Counts

- Chunk: `X44-0256` (`r44`, Xen `4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`, class `G`, priority `G11 dom0 tools`)
- Files audited (1,202 lines total):
  - `tools/xenstored/transaction.c` (lines 1-625, 15 functions)
  - `tools/xenstored/utils.c` (lines 1-81, 4 functions)
  - `tools/xenstored/utils.h` (lines 1-74, 4 functions)
  - `tools/xenstored/watch.c` (lines 1-422, 14 functions)
- Function ledger counts (`ledger_check.py`: `OK X44-0256 rows=37`):
  - Total functions: `37`
  - `clean`: `30`
  - `lead`: `7` (`access_node`, `finalize_transaction`, `is_child`, `fire_watches`, `do_watch`, `dump_state_watches`, `read_state_watch_ext`)
  - `unreachable`: `0`
  - `not-built`: `0`
- Distinct leads recorded in `FINDINGS.md`: `6` (`X44-0256-01` through `X44-0256-06`).

## Leads by Confidence (Defect Rating / Trigger Under Qubes Defaults)

1. **`X44-0256-01`** (`tools/xenstored/watch.c:357`, `dump_state_watches` / `read_state_watch_ext` / `xenstore_state.h:106-113`) — `defect: high`, `trigger under Qubes defaults: low`:
   - `r44` still lacks XSA-514 (`6b30eca0e388`, writing `sizeof(sw)` = 8B instead of `swe`), and even after XSA-514 `struct xs_state_watch_ext` omits the 2-byte `pad` field (`sizeof(swe) == 12` vs `offsetof(swe, data) == 10`), leaves 2 stack bytes uninitialized, truncates `depth` to `uint16_t`, and fails to map `0xffff` back to `-1`. Any guest depth watch corrupts live-update state and crashes `xenstored` via `barf()`, but Qubes does not use `xenstored` live update by default.
   - Duplicate status: **duplicate** of XSA-514 (`6b30eca0e388`) + tracker Advisory 60 / patch `08-xen-staging-xenstored-0006-xs-state-watch-ext-pad-v2.patch` / `qubes-vmm-xen#229` (closed) / `ENTRY-XEN-20261217`. Not in `r43`.
2. **`X44-0256-02`** (`tools/xenstored/watch.c:164`, `fire_watches` / `do_watch`) — `defect: medium`, `trigger under Qubes defaults: high` (R4.4 only):
   - Unprivileged guests can watch `@releaseDomain` with `depth >= 1` (`MATCH_DEPTH`) or exact `@releaseDomain/<domid>` because `@releaseDomain` has `DOMID_ANY: XS_PERM_READ` (`core.c:2331-2348`) and `WATCHDEPTH` is enabled by default (`domain.c:47, 884`), exposing exact domids and shutdown/destruction timestamps of unrelated qubes.
   - Duplicate status: **duplicate** of `ENTRY-XEN-20261217` FINDING-02 / `PRIORITY-ENTRY-XEN-F02-20261217`. Not in `r43`.
3. **`X44-0256-03`** (`tools/xenstored/transaction.c:406`, `finalize_transaction`) — `defect: medium`, `trigger under Qubes defaults: low`:
   - `finalize_transaction()` overwrites `own->generation = ++generation` and calls `db_write()` directly without running `domain_adjust_node_perms()` against the pre-commit generation (while `domain_tree_remove_sub()` strips dead domains without incrementing `hdr->generation`), resurrecting stale ACL entries on domid reuse; also passes unsanitized `i->perms` to `fire_watches()` at line 425 and triggers `corrupt()` + `own` memory leak on dead owners under non-default `-K` (`keep_orphans`).
   - Duplicate status: **partial duplicate** of tracker patch `06-xen-staging-xenstored-0004-prune-stale-domain-permissions.patch` (unfixed upstream, in both `r43` and `r44`); `i->perms` sanitization at line 425 and `-K` dead-owner failure are additional consequences not covered by patch `06`.
4. **`X44-0256-04`** (`tools/xenstored/transaction.c:255`, `access_node`) — `defect: medium`, `trigger under Qubes defaults: high`:
   - Negative reads (`NO_GENERATION`) allocate `struct accessed_node` and `i->trans_name` without charging `ACC_MEM`, letting a single guest pin ~22-24 MiB across 10 transactions x 1024 max-length paths while `ACC_MEM` remains 0 (vs 2.5 MiB hard cap).
   - Duplicate status: **duplicate** of tracker patch `04-xen-staging-xenstored-0002-account-transaction-accessed-node.patch` (unfixed upstream, in both `r43` and `r44`).
5. **`X44-0256-05`** (`tools/xenstored/watch.c:242`, `do_watch`) — `defect: low`, `trigger under Qubes defaults: high` (R4.4 only):
   - Parses guest-supplied `depth` string via `atoi(vec[2])` checking only `depth < 0`: accepts non-numeric strings as `0`, invokes C UB on signed `int` overflow, imposes no `UINT16_MAX` upper bound (truncating `depth >= 65536` in `dump_state_watches:342` and colliding with `0xffff`), and accepts arbitrary depths on `<wspecial>` paths contrary to `docs/misc/xenstore.txt:284-285`.
   - Duplicate status: **new** (not in tracker advisories/patches or `ENTRY-XEN-20261217`; unfixed in `r44` and upstream `dev-qubes`). Not in `r43`.
6. **`X44-0256-06`** (`tools/xenstored/watch.c:50`, `is_child`) — `defect: low`, `trigger under Qubes defaults: high` (R4.4 only):
   - Regression from `r43`: `is_child()` assumes `strlen(parent) == 1` implies `parent` is `"/"`, bypassing the `'/'` delimiter check at line 56 when a guest registers a watch on 1-char `"@"` (accepted by `canonicalize(..., allow_special=true)`), so `"@"` with `depth >= 2` matches `"@releaseDomain/<domid>"`. `watch_permitted()` still blocks `@introduceDomain`.
   - Duplicate status: **new** (not in tracker advisories/patches or `ENTRY-XEN-20261217`; unfixed in `r44` and upstream `dev-qubes`). Not in `r43`.

## Review of `scope.tsv` Reachability Notes

- `tools/xenstored/transaction.c` (class `G`): accurate overall; 14 of 15 functions are guest-reachable via xenbus transaction operations, while `check_transactions` is only reached from dom0 `XS_CONTROL check` or `corrupt()`.
- `tools/xenstored/utils.c` (class `G`): overstated for 3 of 4 functions; only `default_xprintf` is directly reached by guests (via `core.c:2075` unknown opcode `eprintf`), whereas `barf`, `barf_perror`, and `dump_state_align` are dom0 daemon lifecycle / live-update helpers (only reached indirectly by guests if dom0 runs live update).
- `tools/xenstored/utils.h` (class `G`): accurate (`strends` runs on every guest path in `canonicalize`; `ERR_PTR`/`PTR_ERR`/`IS_ERR` run on every guest `tx_id` lookup).
- `tools/xenstored/watch.c` (class `G`): accurate for the 10 runtime watch functions; the 4 live-update functions (`dump_state_watches`, `process_state_watch`, `read_state_watch`, `read_state_watch_ext`) operate on guest-supplied watch state only when dom0 runs `xenstore-control live-update` (unused in Qubes OS defaults).

## Models Used (from Session Transcript)

| Step | Model |
|---|---|
| Source audit (`LEDGER.tsv`, `LEDGER.times`), bug-class review (`CHECKLIST.md`), duplicate/variant analysis (`FINDINGS.md`), and summary (`SUMMARY.md`) | `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 0 fallbacks/refusals; verified from `PI_SESSION_FILE`) |

## Hosts

- `aws2`: `boot_id` `e8ad5338-df7d-4ce8-b79d-67546ebeb636`
- `aws`: `boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`
