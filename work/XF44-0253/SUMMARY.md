# Summary — Lane XF44-0253 (Chunk X44-0253)

- **Chunk:** `X44-0253` | tree `r44` (Xen 4.22.0 + Qubes `main` queue) | class `G` (`G11 dom0 tools`) | `tools/xenstored/domain.c:1447-2506` (1,060 lines, 49 functions, all `built=yes`, no Qubes patches touching `domain.c`).
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0253 LEDGER.tsv` -> `OK X44-0253 rows=49`.

## Function Verdict Counts

| Metric | Count |
|---|---:|
| Total functions | 49 |
| `clean` | 22 |
| `lead` | 6 |
| `unreachable` | 21 |
| `not-built` | 0 |

## Leads by Confidence

Ranked by `(defect, trigger under Qubes defaults)`:

1. **`X44-0253-01` (`tools/xenstored/domain.c:1789`, `domain_alloc_permrefs`)** — `defect: high`, `trigger under Qubes defaults: high` (new finding, present in r43 and r44, unfixed in `dev-qubes`): `do_set_perms()` calls `domain_alloc_permrefs()` before `get_node()` and before unprivileged owner-change rejection, giving any unprivileged qube a cross-domain domid existence oracle (`ENOENT` vs `EPERM`/`EACCES`, bypassing XSA-115 `XS_IS_DOMAIN_INTRODUCED`), unthrottled `XEN_DOMCTL_get_domain_state` hypercall amplification (zero WRL debit), and unintroduced `struct domain` insertion in `domhash` that aborts `read_state_domain()` (`barf`) on dom0 live update (r44 only).
2. **`X44-0253-05` (`tools/xenstored/domain.c:2004`, `domain_nbentry_inc` / `core.c:1551`)** — `defect: high`, `trigger under Qubes defaults: high` (new finding, **r44-only regression** from commit `70fcc2531c`, not in r43, unfixed in `dev-qubes`): `create_node()` checks `domain_quota_add_exceeds(conn->domain, ACC_NODES, 1)` against committed `d->acc_val[ACC_NODES]` while `domain_nbentry_inc()` stages `+1` in `conn->acc_list` and discards the returned total, allowing a single deep non-transactional `XS_WRITE`/`XS_MKDIR` to exceed the `ACC_NODES` hard quota by up to ~1022 nodes (>2x quota, bounded by `ACC_PATHLEN` and `ACC_MEM`).
3. **`X44-0253-04` (`tools/xenstored/domain.c:1884`, `domain_acc_add`)** — `defect: high`, `trigger under Qubes defaults: medium` (new finding, present in r43 and r44, unfixed in `dev-qubes`): deleting a transaction-cached node owned by a since-destroyed peer domain via `XS_RM` calls `domain_nbentry_dec()` -> `domain_acc_add(..., no_dom_alloc=true)` -> `corrupt()` (full `check_store()` walk + `syslog`) before `db_delete()`, and `rm_node()` calls `corrupt()` a second time while leaving the transaction node intact and unthrottled by WRL; requires write permission on another domain's node (e.g., two cooperating qubes; default `libxl` peer perms are read-only).
4. **`X44-0253-06` (`tools/xenstored/domain.c:2084`, `domain_memory_add` / `domain_chk_quota`)** — `defect: medium`, `trigger under Qubes defaults: medium` (new finding, present in r43 and r44, unfixed in `dev-qubes`): `domain_memory_add()` fetches `domid`'s `ACC_MEM` but checks `ret + mem` against `conn->domain`'s quota and logs `conn->domain->domid` (misattributing quota warnings for Qubes HVM stubdomains modifying target-owned nodes, enabling quota bypass when per-domain quotas differ in r44, and breaking guest writes to dom0-owned writable nodes once dom0 `ACC_MEM >= 2.5 MB`), wraps negative `ret + mem` to `unsigned int` in `domain_chk_quota()`, and returns `-ret` (`EPERM`) instead of `errno` (`ENOENT`).
5. **`X44-0253-03` (`tools/xenstored/domain.c:1806`, `domain_adjust_node_perms`)** — `defect: high`, `trigger under Qubes defaults: low` (new finding, present in r43 and r44, unfixed in `dev-qubes`): `domain_tree_remove_sub()` does not increment `node->hdr.generation` and `finalize_transaction()` commits cached transaction copies with a fresh `++generation` without calling `domain_adjust_node_perms()`, bypassing XSA-322/418/440 stale-permission revocation on upstream Xen domid reuse; **mitigated under Qubes defaults** by Qubes Patch `1011` (`xen/common/domid.c:35-76`), which forbids domid reuse.
6. **`X44-0253-02` (`tools/xenstored/domain.c:1784`, `domain_alloc_permrefs`)** — `defect: high`, `trigger under Qubes defaults: low` (**duplicate of `ENTRY-XEN-20261217 FINDING-03` and 11 Dec xen-devel RFC**, r44-only, dom0-only clear bug): unchecked `conn->domain->features` dereference crashes `xenstored` with `SIGSEGV` when a dom0 Unix-socket client sends `XS_SET_PERMS` with `DOMID_ANY` (`32757`); unreachable by guests because ring connections always have `conn->domain != NULL`.

## Verification of `scope.tsv` Reachability Note

`scope.tsv` marks `r44 tools/xenstored/domain.c` as class `G` with note: *"C xenstored (what Qubes runs, OCaml tools are off): parses every qube's xenbus ring messages and keeps the per-domain nodes, watches, transactions and quotas."*

- **Confirmed accurate at file level:** Qubes ships and enables C `xenstored` (`qubes-vmm-xen/xen.spec.in:622, 710`), and every PVH/HVM qube, stub domain, and driver domain reaches 28 of the 49 functions in lines 1447–2506 directly via Xenstore ring commands (or indirectly via `corrupt()` -> `check_store()`).
- **Refinements within lines 1447–2506:** 21 of the 49 functions in this chunk are dom0-only (`do_get_quota`, `do_set_quota`, `domain_reset_global_acc*` gated by `XS_FLAG_PRIV`), boot/shutdown-only (`init_domain*`, `stubdom_init`, `domain_early_init`, `domain_init`, `domain_deinit`, `close_xgt_handle`), or dom0 live-update-only (`dump_state_*`, `read_state_*`, `get_quota_size`, `build_quota_data`, `parse_quota_data`). Wire message parsing itself lives in `core.c`, while `domain.c:1447-2506` implements permission tracking, per-domain accounting/quotas, startup, and live-update state serialization.

## Model Record (from Session Transcript)

Session transcript: `/root/.omo/agent/sessions/--srv-lanes-XF44-0253--/2026-12-21T04-37-03-676Z_01a296e3-883c-791c-a525-135b5d2b43c8.jsonl`

- **Model used for all steps** (source reading, caller tracing, function-by-function ledger, bug-class pass, r43/upstream/tracker duplicate checks, `xenidx.py` variant analysis, and report writing): `ai-gateway/gemini/gemini-4-neon` (`reasoning_level: xhigh`), 100% of assistant turns (no refusal fallbacks; no patches or public prose written, defensive source review only).
