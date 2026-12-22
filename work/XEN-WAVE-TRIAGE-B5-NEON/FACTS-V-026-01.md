# FACTS-V-026-01: C xenstored delete_child() calls corrupt() and full check_store() when a transaction removes a child created outside the transaction

Approved by XEN-WAVE-TRIAGE-B5-NEON (`ai-gateway/gemini/gemini-4-neon`), 22 Dec 2026. Writers use only the facts on this sheet. Each fact was checked against the source trees and the lab verdict lines named below. The names under "Internal notes" never go into a mail or an issue.

Routes:

1. A patchless bug report to `security@xenproject.org`, with the fix described in words and no patch or exploit code. Under Xen `AGENTS.md` section 5.1, any single unprivileged guest (PVH, PV, or HVM — no stub-domain privileges needed) can trigger `corrupt()` (dom0 syslog error + synchronous full-database `check_store()` across all domains) inside the security-supported C `xenstored` daemon (`SUPPORT.md`), violating `core.c`'s own security invariant that unprivileged guests must not trigger `corrupt()`. Remind the team in the opening lines that this report is public from the start and that no embargo applies.
2. No `QubesOS/qubes-issues` ticket: under the Qubes OS threat model this is an availability / log-spam bug (`bug:low`, throttled by write rate limiting for each new child created outside the transaction, with no memory corruption or cross-domain data leak), and the 21 Dec Qubes rule restricts `QubesOS/qubes-issues` to `sec:*` items.

## Summary

When an unprivileged guest opens transaction `T`, reads a directory `P` inside `T` (caching `P` in `T`'s transaction view without child `C`), creates `P/C` outside `T`, and then sends `XS_RM` on `P/C` inside `T`, `do_rm()` fetches the global `P/C` into `T`, `walk_node_tree()` deletes `C` in `T`, and `rm_node()` calls `delete_child()` on `T`'s stale cached copy of `P`. Because `C` is absent from `T`'s stale `P->children`, `delete_child()` calls `corrupt("Can't find child ...")`, writing a corruption alert to dom0 syslog, running a synchronous full-database `check_store()` across all domains in single-threaded `xenstored`, and returning `EIO`.

## The code

| What | r44 (`Xen 4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`) | r43 (`Xen 4.19.6` + `release4.3` `60777e871b5a`, rel 9) | `staging` (`779c0514aa`) | `stable-4.22` (`59e7e39179`) | `stable-4.19` (`f671f965a5`) |
|---|---|---|---|---|---|
| `delete_child()` calling `corrupt()` when `childname` is missing from `node->children` (`tools/xenstored/core.c`) | 1673-1689 (line 1685) | 1666-1682 (line 1678) | 1673-1689 (line 1685) | 1673-1689 (line 1685) | 1666-1682 (line 1678) |
| `rm_node()` reading `parent` via transaction, walking `name`, then calling `delete_child()` (`tools/xenstored/core.c`) | 1721-1755 (lines 1731, 1735, 1751) | 1714-1748 (lines 1724, 1728, 1744) | 1721-1755 | 1721-1755 | 1714-1748 |
| `do_rm()` fetching `name` from global DB if not yet accessed in `T` (`tools/xenstored/core.c`) | 1758-1795 (line 1766) | 1751-1790 (line 1759) | 1758-1795 | 1758-1795 | 1751-1790 |
| `access_node()` caching a read node's snapshot in `T`'s DB copy (`tools/xenstored/transaction.c`) | 285-295 | same logic | 285-295 | 285-295 | same logic |
| `corrupt()` logging to syslog and calling `check_store()` (`tools/xenstored/core.c`) | 2502-2521 | 2488-2507 | 2502-2521 | 2502-2521 | 2488-2507 |

Qubes patches: none touch `tools/xenstored/core.c` or `tools/xenstored/transaction.c`. This is upstream code.

## What is wrong

- Inside an active transaction `T`, `read_node()` returns `T`'s own DB snapshot for any node already read in `T` (`transaction.c:285-295`), while falling back to the live global database for nodes `T` has not yet accessed.
- When a guest reads `P` inside `T` (caching `P` without child `C`), creates `P/C` outside `T` (`XBT_NULL`), and then runs `XS_RM("P/C")` inside `T`:
  1. `do_rm()` -> `get_node()` finds `P/C` in the global database because `T` has not seen `P/C` yet.
  2. `rm_node()` reads `P` from `T`'s stale cached snapshot (`parent->children` does not list `C`).
  3. `walk_node_tree()` deletes `P/C` in `T` (`delnode_sub()` returns `WALK_TREE_RM_CHILDENTRY`, which the root walk converts to `WALK_TREE_OK`).
  4. `rm_node()` calls `delete_child(conn, parent, "C")`, which scans `T`'s stale `parent->children`, does not find `"C"`, and calls `corrupt(conn, "Can't find child '%s' in %s", ...)` -> full synchronous `check_store()` across all domains and `EIO`.
- This is a normal concurrent-modification conflict between `T`'s snapshot of `P` and the global tree, not database corruption. Note that `core.c:1739` in the same function explicitly assumes unprivileged guests cannot trigger `corrupt()`.
- Fix in words: when `conn->transaction != NULL`, do not treat a child missing from a transaction-cached parent's `children` list as store corruption (`corrupt()`); instead, recognize the stale transaction view (for example, check whether `parent`'s generation differs from the live global node or mark the transaction conflicted/failed and return `EAGAIN` or `ENOENT`/`EIO` without calling `corrupt()`). (Sibling `rm_node()` `WALK_TREE_ERROR_STOP` paths at `core.c:1737-1744` have the same transaction-snapshot mismatch when a child is removed outside `T` or `ACC_TRANSNODES` is hit, and warrant checking together.)

## Who can reach it, with what values

- Any single unprivileged guest (PVH, HVM, or PV — every default Qubes OS AppVM and stub domain) operating solely on its own `/local/domain/<domid>/...` subtree under default C `xenstored` (no special privileges, no non-default options, no quota exhaustion needed).
- Repeating the trigger requires creating a fresh child name outside `T` each time, which incurs one direct-write debit under C `xenstored`'s write rate limit while `T` is open (`transaction.c:236-237`; burst 10, 200 writes/s shared across domains). The `XS_RM` inside `T` itself is not debited.

## Effect

- Demonstrated: on every trigger, C `xenstored` logs `corruption detected by connection <domid>: err Success: Can't find child 'c' in /local/domain/<domid>/data/tx_parent`, runs a synchronous full-database `check_store()` (`Checking store ...` / `Checking store complete.`) inside single-threaded dom0 `xenstored`, and returns `EIO` (`errno=5`) to the guest.
- Measured single-call `check_store()` duration in `XL-034`: `68-116 us` on an empty guest store; `2.35-2.58 ms` with 211 non-colliding ~1.9 KiB guest nodes.
- Availability / syslog-spam impact only; `xenstored` remains alive and no memory corruption or cross-domain data leak occurs.

## Versions affected and upstream status

- Affected: Xen `4.19.6` (Qubes R4.3 `4.19.6-9`), Xen `4.22.0` (Qubes R4.4 `main` `4.22.0-1`), and upstream `staging` (`779c0514aa`), `stable-4.22` (`59e7e39179`), and `stable-4.19` (`f671f965a5`).
- Distinct from the 11 Dec `xenstored` RFCs (`send_event` scan, `ACC_MEM` missing-node reads, `XS_RELEASE` UAF, `DOMID_ANY`, XSA-514 pad). No XSA, `xen-devel` patch, or `QubesOS/qubes-issues` ticket covers `delete_child()` calling `corrupt()`.

## Security grounds

- Attacker and controlled inputs: any single unprivileged guest (PVH, PV, or HVM) issuing four ordinary XenStore operations on its own subtree (`XS_WRITE`, `XS_TRANSACTION_START`, `XS_DIRECTORY`, `XS_WRITE`, `XS_RM`).
- Boundary crossed: unprivileged guest -> single-threaded dom0 C `xenstored` availability and dom0 syslog shared by dom0 and all domains.
- Precondition: none beyond a running guest on default C `xenstored`. Repeated triggers are bounded by the write rate limit on the out-of-transaction child creation.
- Effect: guest-triggered spurious `corrupt()` syslog alerts and synchronous full-database `check_store()` scans across all domains (DoS / log spam only).
- Grades: Qubes threat model `bug:low` (availability / syslog spam only, rate-limited by WRL per new child, no memory corruption or data leak). Xen `AGENTS.md` 5.1: `yes` (unprivileged guest triggers repeated synchronous full-DB `check_store()` scans and corruption alerts in security-supported C `xenstored`, violating the daemon's invariant that unprivileged guests cannot reach `corrupt()`).

## Evidence tier and claim limits

- Evidence tier: **reproduced live in a nested lab** (`XL-034`) from unmodified unprivileged PVH and PV64 Linux guests against unmodified `r44` (`Xen 4.22.0`) and `r43` (`Xen 4.19.6-9`) C `xenstored` (8/8 runs total: 3/3 PVH + 1/1 PV64 on each tree).
- Builds and KSM state:
  - `xen44 release` (`Xen 4.22.0`, `build_id` `4d65352013e26a85327393fa0e6cd257e0600d1b`, `/usr/sbin/xenstored` `BuildID` `22bb01b03e7207f2d239aae434d7d8eeb110c94b`), host KSM `0`, dom0 KSM `0`, QEMU `mem-merge=off`.
  - `xen43 release` (`Xen 4.19.6-9`, `build_id` `2b40b081744b307f192b91d250575de2a446fa9b`, `/usr/sbin/xenstored` `BuildID` `b88a934a3c69cc24b2d769da6d71117787ba8621`), host KSM `0`, dom0 KSM `0`, QEMU `mem-merge=off`.
- Observed results (8/8 runs):
  - Every PVH and PV64 run on both `r44` and `r43` returned `ok=0 errno=5 (Input/output error)` and logged in dom0 `xenstored`:
    `corruption detected by connection <domid>: err Success: Can't find child 'c' in /local/domain/<domid>/data/tx_parent`, followed by `Checking store ...` and `Checking store complete.`.
  - Normal-use checks: creating and removing a child inside the same transaction and committing passed with zero `xenstored` syslog errors on PVH and PV64 guests before and after the tests; `xenstored` remained alive.
- Claim limits (do not overclaim): `XL-034` proved the unprivileged guest trigger into `delete_child()` -> `corrupt()` -> `check_store()` and measured uniform-key `check_store()` latency (`68-116 us` empty, `2.35-2.58 ms` with 211 non-colliding ~1.9 KiB nodes). No colliding-key hash-amplification stall benchmark (`X44-0254-01` / `V-026-02`) was run.

## Verification steps

1. From an unprivileged PVH or PV64 guest under unmodified C `xenstored`, create `data/tx_parent` (`XBT_NULL`), start a transaction `T`, read `data/tx_parent` inside `T` (`xs_directory`), create `data/tx_parent/c` outside `T` (`XBT_NULL`), and call `xs_rm(xsh, T, "data/tx_parent/c")` inside `T`.
2. Inspect `journalctl -t xenstored` in dom0 and the return code of `xs_rm()`.
3. Pre-fix expected result: `xs_rm()` returns `EIO` (`errno=5`) and dom0 logs `corruption detected by connection <domid>: err Success: Can't find child 'c' in /local/domain/<domid>/data/tx_parent`, `Checking store ...`, and `Checking store complete.`.
4. Post-fix expected result: `xs_rm()` fails or resolves cleanly as a transaction conflict without logging `corruption detected` or running `check_store()`, while normal in-transaction create+remove+commit continues to succeed.

## Internal notes (do not include in public mail or issue)

- Wave lead: `V-026-01` (variant found by `XV-026`, also independently noted as `V-026S-01` by `XV-026S`, lab `XL-034`).
- Sibling lead: `X44-0249-02` (`tools/xenstored/core.c:1737-1744`, `rm_node()` `WALK_TREE_ERROR_STOP` -> `corrupt()`, reproduced in `XL-033B`, unthrottled by WRL). The orchestrator may coordinate or combine the upstream `security@xenproject.org` report for both `rm_node()`/`delete_child()` `corrupt()` sites if `X44-0249-02` is also routed to `xen-security`.
- Lab logs: `R/XL-034/LAB.md`, `R/XL-034/logs/r44/run_checks.log`, `R/XL-034/logs/r44/xenstored_journal.log`, `R/XL-034/logs/r43/run_checks.log`, `R/XL-034/logs/r43/xenstored_journal.log`.
