# XEN-DEVEL-PLAN-REV2-20261221: summary

Verdict: **changes** (`5` blocking items, `4` non-blocking cleanups). I re-reviewed `XEN-DEVEL-PLAN-FIX-20261221` (`REPORTS.md`, `PLAN.tsv`, `CHANGES.md`, `SUMMARY.md`, `style-check.txt`) against `XEN-DEVEL-PLAN-REV-20261221/REVIEW.md`, `xen-project/xen` (`staging`/`master` `28bd01fa26a3` and `stable-4.17` through `stable-4.22`, verified equal to GitHub), `scripts/get_maintainer.pl`, `lists.xenproject.org` `xen-devel` 2026-12 archives, `ACTIONS.md`, `submissions.md`, tracker proof commits, and `JUDGE-QUEUE`.

Nothing was posted, mailed, pushed, or queued, and no subagents were started.

## What was fixed cleanly

- All major structural changes from `REVIEW.md` were applied: patchless bug reports only (`REPORTS.md` replaces `SERIES.md`, no diffs/`Signed-off-by:`/`Tested-by:`, `S2 3/3` test commit and `Signed-off-by:` decision removed), stub-domain findings (including O1, O2, O4) routed to `xen-devel`, all `In-Reply-To` Message-IDs verified exact against `lists.xenproject.org`, the five already-complete RFC threads (`msg00936`, `msg00926`/`msg01164`, `msg00784`, `msg00937`) marked no-new-mail consistent with our `msg01164` promise, Rows 66/67/69/70 moved out of `security@`, Row 31 merged into `S8`, held `XEN-U39-03/05` conflicts flagged, and piloted send order adopted.
- All three `FIX` code-history corrections to our earlier review verified true in `xen.git`: Row 52 (`N17`) also affects `stable-4.17` via backport `a2a915b3960e`; `O1` (`T2`) was introduced by `85a787c97be0` (`4.5.0-rc1`, not the 2016 code move `108788e81706`); and `O4` (`T3`) was introduced by `fbe487b996b5` (`3.2.0-rc1`).

## Blocking items (5)

1. **`REPORTS.md` `S1`-`S8` missing required per-report metadata (and `PLAN.tsv` Rows 57-61):** `S1`-`S8` lack explicit `To`/`Cc`, verified introducing commits + subjects (`S1` `c7b091601998`, `S2` `abf5fb62f73d`, `S3` `7242e0dc2c6c` & `b8a7efe8528a`, `S4` subject, `S6` subjects, `S7` subjects + Item 23 Message-IDs, `S8` `84f04d8f0dbf` & `e850049bbc83`), explicit affected branches (`stable-4.17` to `stable-4.22`, `staging` on `S1`-`S7`), and `S1`'s proof link (`f5cc901d32d1`).
2. **`S6` (Row 64, Item 25) factual error on `stable-4.17`-`4.21`:** `CHANGES.md` and `PLAN.tsv` wrongly claim `4.17`-`4.21` lack `domain_tree_remove_sub()` and suggest `write_node_raw()` may protect them. Verified in `xen.git`: `domain_tree_remove_sub()` exists on `4.17`-`4.21`, `write_node_raw()` calls `domain_adjust_node_perms()` identically on every branch, and `finalize_transaction()` bypasses `write_node_raw()` on **all** six branches (`do_tdb_write()` on `4.17`, `db_write()` on `4.18`-`staging`). All of `4.17`-`4.22` + `staging` are affected.
3. **`Code` vs `get_maintainer.pl --no-git` `Cc` mismatches on `T3` and `N11`:** `T3` lists Daniel P. Smith (`xen/arch/x86/domctl.c` from `msg00879`, bug 1 still present on `staging`) while omitting `domctl.c` from `Code`; `N11` lists Teddy Astie (`xen/arch/x86/hvm/ioreq.c`) while naming only `xen/common/ioreq.c` in `Code`. Align `Code` and `Cc` on both.
4. **Stale/contradictory cells in `PLAN.tsv` (17 rows):** `stub-domain decision pending` / pre-decision text on Rows `45-49, 52, 55`; patch/commit-msg wording on Rows `2, 11, 13, 61`; Row `31` `step1`/`step3` (`boot-time input`) and Row `68` `step2`/`files` (`4.19 to 4.21`) contradicting their updated routes/releases; Row `60` `step3` (`40 lines per instruction`) contradicting `status`; Rows `66, 67, 69, 70` keeping `Xen Security Team` in `maintainers` and Rows `69-70` keeping false OOB claims in `step1`/`step3`; Row `79` `step2` omitting `4.17`/`4.18`.
5. **Stale live queue and Qubes-issue status in `REPORTS.md`:** `S1` (`XEN-X0020-mail`) already received `"decision": "send"` at `14:55:31Z` (`JQ-MAIL-XEN-X0020-20261221-R2`), `#11436` and `#11439` were already closed as `not_planned` at `14:11Z`, and the Qubes-issue section omits open `#11431` (`sec:low`) and conflicts with `XEN-WAVE-TRIAGE-B2-CL`'s `sec:mid` Qubes-issue route for `S1` (`X44-0020-01`).

## Non-blocking cleanups (4)

1. Point the `REPORTS.md` line 11 non-mention warning for `S5` (`__do_iommu_page_fault`) at VT-d siblings (Row 6 if reopened, `N5`, `N12`) instead of AMD-Vi `N4`.
2. Bump `T2`'s `00a-HIGH` advisory permalink from `ae2035092bfd` to `7aa976581772` (includes the 21 Dec `01aab43240` update).
3. Note inline on `N9` that Marek Marczykowski-Górecki is added as author of `14fe3ace50c3` (outside `get_maintainer.pl --no-git`).
4. List the four held `XKe2e2-xen-*` RFC manifests still in `JUDGE-QUEUE/items/` overlapping `N1`, `N8`, `N9`, and `N19` alongside `XEN-U39-03/05` and `XEN-11325-RFC`.

## Lane rules and provenance

- `skills loaded: qubes-description-quality, clear-human-communication, qubes-code-quality (references/repos/xen.md) 2026-12-21T15:17:08Z`. No context compaction occurred.
- Cross-family check: `XEN-DEVEL-PLAN-FIX-20261221` ran `201/201` assistant messages on `claude-opus-5-5` (verified in `/srv/lanes/XEN-DEVEL-PLAN-FIX-20261221/out.jsonl`, zero fallback).

## Model record

| Step | Model |
|---|---|
| Loading skills, inspecting `XEN-DEVEL-PLAN-REV-20261221` and `XEN-DEVEL-PLAN-FIX-20261221`, auditing `XEN-DEVEL-PLAN-FIX-20261221/out.jsonl` (`201/201` `claude-opus-5-5`), verifying upstream `xen-project/xen` heads (`staging`/`master` `28bd01fa26a3` and `stable-4.17`..`4.22`), running `scripts/get_maintainer.pl --no-git`, checking every Fixes commit, branch, and line number across `stable-4.17`..`4.22` + `staging`, verifying `lists.xenproject.org` `xen-devel` archives and Message-IDs, checking `ACTIONS.md`, `submissions.md`, tracker proofs, and `JUDGE-QUEUE`, and writing `REVIEW.md`, `SUMMARY.md`, and `STATUS` | `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). Assistant messages in `/srv/lanes/XEN-DEVEL-PLAN-REV2-20261221/out.jsonl` before final upload: `77/77` `gemini/gemini-4-neon`, zero refusal fallbacks, zero subagents. |

## Deliverables in `R/XEN-DEVEL-PLAN-REV2-20261221/` on `aws`

`REVIEW.md`, `SUMMARY.md`, `STATUS`.
