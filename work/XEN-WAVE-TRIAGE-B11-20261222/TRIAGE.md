# XEN-WAVE-TRIAGE-B11-20261222: Triage Reasoning and Duplicate Checks

Read-only skeptical triage and priority review of Xen per-file wave finding `X44-0254-01` (`tools/xenstored/hashtable.c:89`, partnered with `tools/xenstored/core.c:2312`), reproduced 3/3 in `XL-034N` on `xen44` release with `KSM=0`. No code was edited, no VMs were started, no subagents were spawned, and nothing was pushed, posted, commented, queued, or mailed.

`skills loaded: clear-human-communication, qubes-description-quality 2026-12-22T17:16Z`

## Scope and sources checked

1. Read finder report `R/XF44-0254/FINDINGS.md`, cross-family verifier report `R/XV-026S/VERIFY.md` and `SUMMARY.md`, live reproduction `R/XL-034N/LAB.md`, `SUMMARY.md`, raw logs (`logs/x44-0254-01-run{1,2,3}.log`, `logs/x44-0254-01-normal-and-env.log`, `logs/xenlab-XL-034N-r44-info.txt`), and harness sources (`scripts/run_x44_0254_01.py`, `scripts/xl034n-writer/main.c`, `scripts/xl034n-reader/main.c`).
2. Read `R/XEN-DEVEL-PLAN-FIX2-SOL/REPORTS.md` and `xen.git` `AGENTS.md` section 5 (verified byte-identical between `R/XEN-X0075-MAIL-20261221/xen-AGENTS-28bd01fa26a3.md` and current `origin/staging:AGENTS.md`).
3. Inspected local wave trees `/srv/lanes/xenwave/trees/r44` (`RELEASE-4.22.0` + 64 `qubes-vmm-xen` `main` patches) and `/srv/lanes/xenwave/trees/r43` (`RELEASE-4.19.6` + 84 `qubes-vmm-xen` `release4.3` patches), plus `meta/{r44,r43}/patches.tsv`, `scope.tsv`, `r43-delta.tsv`, `earlier-reviews.tsv`, and `xsa-history.tsv`.
4. Created a fresh clone of upstream `https://xenbits.xen.org/git-http/xen.git` in local lane scratch (`tmp/xen-upstream`) and inspected:
   - `origin/staging`: `5f0b358185` (2026-12-22)
   - `origin/master`: `779c0514aa` (2026-12-21)
   - `origin/stable-4.22`: `59e7e39179` (2026-12-15)
   - `origin/stable-4.21`: `5304bfb157` (2026-12-15)
   - `origin/stable-4.20`: `fd2ecf4e2b` (2026-12-15)
   - `origin/stable-4.19`: `f671f965a5` (2026-12-15)
   - `origin/stable-4.18`: `8ebd3d9112` (2026-12-15)
   - `origin/stable-4.17`: `8c9ebf3f31` (2026-12-15)
   - Full `git log --follow` on `tools/xenstored/hashtable.c`, `git log -S hash_from_key_fn`, `git tag --contains`, `SUPPORT.md`, `MAINTAINERS`, and `tools/ocaml/xenstored/trie.ml`.
5. Checked all duplicate sources across `aws` and external archives (see Duplicate Searches table below).
6. Audited session transcripts directly on `aws2` for `XF44-0254`, `XV-026S`, `XL-034N`, and this lane.

## Code audit

`tools/xenstored/hashtable.c` (316 lines) is byte-identical across `r44`, `r43`, `origin/staging` (`5f0b358185`), and `origin/stable-4.18` through `origin/stable-4.22`. No Qubes patch touches `tools/xenstored/` in either `r44` or `r43`. Upstream `staging` contains no SipHash, no startup hash seed, and no keyed hashing anywhere in `tools/xenstored/`.

In `tools/xenstored/core.c`:
- `hash_from_key_fn()` (`r44`/`staging`/`stable-4.22` lines `2312-2322`, `r43`/`stable-4.19` lines `2290-2300`, `stable-4.18` line `2406`) computes unkeyed 32-bit DJB2 (`hash = 5381`, `hash = ((hash << 5) + hash) + (unsigned int)c`).
- `setup_structure()` creates the global node store `nodes = create_hashtable(NULL, "nodes", hash_from_key_fn, keys_equal_fn, HASHTABLE_FREE_KEY | HASHTABLE_FREE_VALUE)` (`r44`/`staging`/`stable-4.22` line `2336`, `r43`/`stable-4.19` line `2309`, `stable-4.18` line `2425`).
- `check_store()` creates a second table `data.reachable = create_hashtable(NULL, "checkstore", hash_from_key_fn, keys_equal_fn, HASHTABLE_FREE_KEY)` (`r44`/`staging`/`stable-4.22` line `2470`, `r43`/`stable-4.19` line `2442`, `stable-4.18` line `2563`).
- `tools/xenstored/hashtable.c:hash()` (`lines 89-99`) applies a fixed, unkeyed bijective Java 1.4 bit-mixing step to `h->hashfn(k)`. Because DJB2 is linear modulo 2^32 with odd multiplier 33, equal-value 2-byte pairs (such as `"Ez"` and `"FY"`) and an 8-byte steering suffix let any unprivileged guest assign every leaf path under `/local/domain/<domid>/` the exact same 32-bit `hash_from_key_fn()` and `hashtable.c:hash()` output, including matching another domain's target path.
- Because `e->h` is identical for every colliding entry, `hashtable_expand()` (`lines 101-142`) keeps the entire chain in one bucket across resizes, and `hashtable_search_entry()` (`line 157`) and `hashtable_remove()` (`line 244`) always pass `hashvalue == e->h` and fall through to `strcmp(k, e->k)`. As a minor companion bug, `hashtable_remove()` (`lines 237-238`) also calls `hash(h, k)` twice instead of reusing `hashvalue`.

History and affected branches:
- `186f0e02a1c6` (2006-03-02, `RELEASE-4.0.0`) added `hashtable.c`, and `c84e1f2ac5` (2006-03-03, `RELEASE-4.0.0`) added `hash_from_key_fn()` for `check_store()`.
- `8bf435cdf2` (2023-08-18, `RELEASE-4.18.0`, "tools/xenstore: drop use of tdb") moved the primary XenStore node database `nodes` from `tdb` into `hashtable.c` using `hash_from_key_fn()`. On `stable-4.17` (`8c9ebf3f31`), `nodes` still lived in `tdb` (which used unkeyed `default_tdb_hash()` in `tools/xenstore/tdb.c:296` with 7,919 fixed buckets), while `hashtable.c` + DJB2 served only `check_store()`.
- From `RELEASE-4.18.0` through `RELEASE-4.22.1`, `stable-4.18`..`4.22`, and `staging` (`5f0b358185`), every XenStore lookup, insert, replace, delete, and `check_store()` run uses unkeyed DJB2 + `hashtable.c`.
- OCaml `oxenstored` (`tools/ocaml/xenstored/trie.ml`) stores XenStore nodes in a per-component balanced tree (`Map.Make(String)`), not a path hashtable, so `oxenstored` is not affected.
- Live update (`dump_state_nodes()` / `read_state_node()`, `core.c:3118-3304`) serializes node paths and rebuilds `nodes` on restore, so a per-process startup hash key does not break live update. Because C `xenstored` also builds as Mini-OS `xenstore-stubdom` (`#ifdef __MINIOS__`), key initialization must handle both POSIX and Mini-OS targets.

## Duplicate searches run

| Source | Scope / Queries | Result |
|---|---|---|
| Upstream `xen.git` (`tmp/xen-upstream`) | `staging` (`5f0b358185`), `master` (`779c0514aa`), `stable-4.17..4.22`; `git log --follow tools/xenstored/hashtable.c`; `git log -S hash_from_key_fn`; `git grep -i 'siphash\|djb2\|hash_seed'` on `tools/xenstored/` | Unfixed across all branches. `hashtable.c` unchanged since `5c293058b1` (Aug 2023 directory move). No SipHash or keyed hash exists in `tools/xenstored/`. |
| `https://xenbits.xen.org/xsa/xsa.json` | All 550 XSAs through XSA-552 (2026-12-15); scanned all 34 XenStore/hash XSAs and read XSA-206, XSA-481, XSA-484 in full | 0 matching XSAs. None covers `hashtable.c`, `hash_from_key_fn`, DJB2, or hash collisions. |
| `/srv/lanes/xenwave/xsa-history.tsv` | All `tools/xenstored/*` rows | `tools/xenstored/hashtable.c` has `-` (0 XSAs). |
| `lists.xenproject.org/archives/html/xen-devel/` | `2023-06..09` (9,384 messages, including full `drop use of tdb` v1-v4 review threads `msg01335`..`msg02229`), `2024-01..2025-12` (42,540 messages), `2026-01..2026-12` (19,423 messages), plus web search for `xenstored` + `hashtable.c` / `djb2` / `siphash` / `hash_from_key_fn` | 0 matches for C `xenstored` DJB2 collisions or SipHash. The only `collisions` hits in 2023-06/07 quote the `8bf435cdf2` commit message about fixed 7,919-entry TDB overhead on 500-VM hosts. |
| `ACTIONS.md` (tracker `ops/completion-2026-12-12/ACTIONS.md` and `R/RESUBMIT-20261214/ACTIONS.md`) | `hashtable\|hash_from_key\|djb2\|siphash\|collision\|0254\|xenstored` | 0 matches. Only prior `xenstored` mails cover `XS_RELEASE` UAF, `send_event` `out_list` stall, and XSA-514 LU `pad`. |
| `R/JUDGE-QUEUE/{items,claimed,done,held,held-items}` | Recursive grep across 680 `items`, 42 `claimed`, 523 `done`, 165 `held`, 1 `held-items` | 0 matches for `X44-0254-01` or `xenstored` hashing. |
| `/srv/qubes-lab/tracker/{docs/submissions.md,advisories,proofs}` and `R/XEN-DEVEL-PLAN-FIX2-SOL/REPORTS.md` | Full grep and direct read of `REPORTS.md` (`N1..N19`, `T1..T3`, `S1..S8`) | 0 matches. |
| Prior wave triage batches (`B1..B10`), `R/XEN-RECHECK*`, and `r43-delta.tsv` | All `TRIAGE.tsv` files and wave scope manifests | Not triaged in `B1..B10`. `r43-delta.tsv:35` shows 0 lines changed in `hashtable.c`, so no `XF43-*` copy exists. `XV-026S/VERIFY.md` noted `X44-0254-01` amplifies `X44-0249-02`'s `check_store()`. |
| `QubesOS/qubes-issues` | Web search across open and closed issues for `xenstored` + `hashtable` / `djb2` / `check_store` / `collision` | 0 matching issues. |

## DoS threshold analysis against `XL-034N` verbatim measurements

`XL-034N` tested stock unmodified `xen44` release (`Xen 4.22.0`, `debug=n`, `build_id=1732212c769a56f201d9028c8c9b09debda9d5bd`, `KSM=0` on both `aws` host and nested dom0, QEMU `mem-merge=off`) across 3 fresh-boot runs (`run1` baseline-first, `run2` collide-first, `run3` baseline-first) with stock default Qubes and upstream quotas (`nodes=1000`, `memory=2621440`, `path-max=2048`, `node-size=2048`, `transactions=10`, `transaction-nodes=1024`). One unprivileged PV64 guest (`domA`) populated 980 nodes including 960 equal-length 1,854-byte leaves (`994/1000` nodes, `1,861,210` bytes memory, 0 errors), all colliding with `/local/domain/1/data/probe` (`djb2=0x8e4facd6`, `ht_hash=0x30cc8487`).

Observed timings across all 3 runs:

1. Cross-domain `domB` targeted `XS_READ` (10,000 interleaved reads of `/local/domain/1/data/probe` vs untargeted `data/ctrl`):
   - Run 1: `probe` `20,833 ns` (baseline) -> `28,112 ns` (collide, `ctrl` `21,438 ns`, delta `+6.67 us/read`, `+31.1%`). Colliding `ENOENT` `miss` vs `ctrl`: `+7.30 us/read` (`+34.1%`).
   - Run 2 (`collide-first`): `probe` `24,005 ns` vs `ctrl` `20,924 ns` (`+3.08 us/read`, `+14.7%`). Colliding `ENOENT` `miss` vs `ctrl`: `+5.81 us/read` (`+27.8%`). In Run 2's raw log, baseline `probe` (`27,404 ns`) exceeded baseline `ctrl` (`24,156 ns`) by `+3.25 us/read` due to nested jitter, overlapping with collide's `+3.08 us/read` on the hit path, while collide's `ENOENT` `miss - ctrl` (`+5.81 us`) still clearly exceeded baseline `miss - ctrl` (`+2.23 us`).
   - Run 3: `probe` `22,115 ns` (baseline) -> `29,293 ns` (collide, `ctrl` `23,480 ns`, delta `+5.81 us/read`, `+24.8%`). Colliding `ENOENT` `miss` vs `ctrl`: `+5.24 us/read` (`+22.3%`).
   - Dom0 `libxenstore` `xs_read` (5,000 interleaved reads of `data/probe` vs `data/ctrl`): Run 1 collide `target - ctrl` was `+1.26 us` wall / `+1.46 us` CPU (vs `+1.12 us` / `+1.02 us` baseline). Run 2 collide was `-1.37 us` wall / `-1.31 us` CPU (faster than `ctrl`). Run 3 collide was `+3.91 us` wall / `+3.91 us` CPU (vs `+0.12 us` / `+0.19 us` baseline).
   - Why it is only microseconds: cross-domain paths mismatch `strcmp()` at byte 14 (`'1'` vs `'2'` or `'3'`) on every entry of the 960-node chain. Adding `3` to `7 us` per read (`0.003` to `0.007 ms`) is not a DoS of another domain or dom0.

2. Same-domain long-prefix `domA` `self_read` (2,000 `XS_READ`s of a missing 1,854-byte path sharing the 1,825-byte prefix):
   - Run 1: wall `152.15 ms` (`76,073 ns/read`) -> `263.61 ms` (`131,803 ns/read`, `1.73x`). Daemon CPU: `117.63 ms` (`58.82 us/read`) -> `221.85 ms` (`110.93 us/read`, `1.89x`, `+52.11 us/read`).
   - Run 2: wall `121.89 ms` (`60,946 ns/read`) -> `261.38 ms` (`130,690 ns/read`, `2.14x`). Daemon CPU: `107.29 ms` (`53.64 us/read`) -> `231.46 ms` (`115.73 us/read`, `2.16x`, `+62.09 us/read`).
   - Run 3: wall `111.91 ms` (`55,954 ns/read`) -> `286.47 ms` (`143,234 ns/read`, `2.56x`). Daemon CPU: `107.86 ms` (`53.93 us/read`) -> `247.19 ms` (`123.59 us/read`, `2.29x`, `+69.66 us/read`).
   - Baseline comparison: even with zero hash collisions, baseline unthrottled 1,854-byte `XS_READ` already consumed `77.3%` to `96.4%` of the single `xenstored` CPU core (`117.63/152.15 ms`, `107.29/121.89 ms`, `107.86/111.91 ms`). Because `core.c:main()` (`lines 2859-2880`) services one request per ready connection per `poll()` iteration in round-robin, collisions raise the worst-case head-of-line delay per `self_read` from `~0.055 ms` to `~0.11-0.12 ms` (`+0.06 ms` net). `XL-034N` did not measure concurrent `domB` latency during `self_read`, and a `0.12 ms` per-request hold time (~2x baseline) is far below a DoS threshold.

3. Single recursive `XS_RM` of the 980-node tree (`WRITER rm_tree`):
   - Run 1: wall `8.71 ms` -> `39.10 ms` (`4.49x`, `+30.39 ms`). Daemon CPU: `9.02 ms` -> `39.32 ms` (`4.36x`, `+30.30 ms`).
   - Run 2: wall `10.04 ms` -> `20.37 ms` (`2.03x`, `+10.33 ms`). Daemon CPU: `10.14 ms` -> `20.65 ms` (`2.04x`, `+10.50 ms`).
   - Run 3: wall `12.42 ms` -> `37.92 ms` (`3.05x`, `+25.50 ms`). Daemon CPU: `12.75 ms` -> `37.99 ms` (`2.98x`, `+25.24 ms`).
   - Recreating the 980 nodes (`populate`) took `106.10-113.96 ms` CPU vs `65.12-69.15 ms` baseline (`1.53x-1.75x`). Also, `wrl_apply_debit_direct()` (`domain.c:369-384`) throttles direct writes and deletes at `200 writes/s` whenever any transaction is open (`wrl_ntransactions > 0`). Even when `wrl_ntransactions == 0`, an uninterrupted `20-39 ms` (`0.02-0.04 s`) operation is not a host or guest DoS.

4. `check_store()` (`xenstore-control check`):
   - Idle (20 nodes): journal `72 / 80 / 66 us` (`0.066-0.080 ms`), CPU `172 / 165 / 155 us`.
   - Run 1: journal `9.60 ms` -> `66.36 ms` (`6.91x`, `+56.75 ms`). CPU: `9.76 ms` -> `66.52 ms` (`6.82x`). Wall: `12.93 ms` -> `70.05 ms`.
   - Run 2: journal `7.74 ms` -> `89.33 ms` (`11.54x`, `+81.59 ms`). CPU: `7.90 ms` -> `89.50 ms` (`11.32x`). Wall: `10.50 ms` -> `93.20 ms`.
   - Run 3: journal `9.38 ms` -> `69.78 ms` (`7.44x`, `+60.40 ms`). CPU: `9.55 ms` -> `69.95 ms` (`7.32x`). Wall: `12.35 ms` -> `75.42 ms`.
   - Even this largest quadratic `O(N^2)` slowdown stays under **0.09 seconds (`89.33 ms`)**, and an unprivileged guest **cannot invoke `check_store()` directly** on a healthy store (`check_store()` runs only at daemon startup, on dom0 `xenstore-control check`, or inside `corrupt()`, which is only guest-reachable through separate bugs `X44-0249-02` and `X44-0253-04` already routed to `xen-security` in `XEN-WAVE-TRIAGE-B8-20261222`).

5. Structural quota bound and untested amplifiers:
   - Why single-guest overhead stays bounded to microseconds per read and tens of milliseconds per batch operation: `db_write()` (`core.c:621`) accounts `size + strlen(db_name)` against `ACC_MEM = 2,621,440` bytes (`2.5 MiB`) alongside `ACC_NODES = 1000`. Thus for a single unprivileged domain, total colliding key bytes satisfy `N * L <= 2.5 MiB` (even with `X44-0249-04`'s 2x node-count overshoot on `r44`, `ACC_MEM = 2.5 MiB` still caps total key bytes). Scanning `<= 2.5 MiB` of cached paths with `strcmp()` takes ~`0.1 ms` per lookup and `< 90 ms` for a quadratic `check_store()` pass.
   - Possible amplifiers that were **not** tested in `XL-034N`:
     - Transaction copies (`ACC_TRANS = 10`, `ACC_TRANSNODES = 1024`, `transaction.c:289-290` `write_node_raw(..., no_quota_check = true)`): each transaction prepends a distinct `<trans->generation>/` prefix, so copies collide within their own transaction bucket (~960 entries) unless the guest predicts `generation` values, and distinct `<gen>/` prefixes still mismatch `strcmp()` at byte 0 across transactions.
     - Multiple cooperating guests (`K` domains writing under one shared writable long-prefix directory): would scale `O(K)` per lookup and `O(K^2)` for `check_store()` or recursive `XS_RM` of that shared directory, whereas independent guests mismatch at byte 14 (`/local/domain/<domid>/`). Not tested in `XL-034N`, and default Qubes domains do not share writable XenStore directories.
     - Composition with `X44-0249-02` (`corrupt()` -> `check_store()` loop): `X44-0249-02` is already a standalone `xen-security` finding in `B8`. Fixing `X44-0249-02` and `X44-0253-04` removes the guest-reachable `check_store()` trigger completely.
     - Non-default enlarged quotas (`--entry-nb` / `--mem`): not Qubes or Xen defaults and not tested.

## Policy classification and routing

### Xen `AGENTS.md` section 5.1 / 5.5
- Step 1 (who can trigger): `yes`. Any unprivileged PV, PVH, or HVM guest under default permissions and quotas reaches the hash table.
- Step 2 (security supported): `yes`. `C xenstored daemon`, `C xenstore stubdom PV`, and `C xenstore stubdom PVH` are `Status: Supported` in `SUPPORT.md:270-283`, and the defect exists in all released versions `4.18.0` through `4.22.1` (and `4.0.0+` for `check_store()`).
- Step 3 (effect / DoS threshold): `no` under stock default quotas. `AGENTS.md` section 5.1 Step 3 defines host or cross-domain DoS as a crash, reachable `BUG()`/`panic()`/fatal fault, deadlock, livelock, unbounded loop without preemption, or exhaustion of a shared resource. Compare with our `xen-security` DoS items in `B8`: `X44-0226-02` (60.9-75.0 s hard `CTX_LOCK` stall), `X44-0229-01` (70.9-300.9 s hard stall and `+83.7 MiB` RSS), `X44-0249-02` (unthrottled `corrupt()` and syslog flood violating `core.c:1739`), `X44-0253-04`/`X44-0249R-06` (permanent uncharged heap leak), and Advisory 60 (~30 s single-request `send_event` stall). Here, single-guest quotas structurally cap the slowdown to `+3.1-6.7 us/read` cross-domain, `~2x` (`+52-70 us/read`) on an already-unthrottled `self_read`, `20.4-39.1 ms` on recursive `XS_RM`, and `66.4-89.3 ms` on dom0-only `check_store()`, with zero crash, hang, leak, or unbounded loop.
- Xen classification: ordinary public defense-in-depth hardening under `AGENTS.md` section 5.5 (which welcomes defense-in-depth fixes in public when described as such), not `security@xenproject.org`.

### Qubes OS threat model and 21 Dec rule
- Kind and priority: `bug:low`. No memory corruption, privilege escalation, crash, or cross-domain data read/write occurs, and worst-case single-guest latency under Qubes defaults stays under `0.09 s` (and `3-7 us` on cross-domain reads).
- `QubesOS/qubes-issues`: no ticket. Under the user's 21 Dec rule, DoS-only / availability Xen bugs tagged `[bug:*]` under Qubes' threat model do not get `QubesOS/qubes-issues` tickets.

### Final route: `tracker-note`
- Under the standing 14 Dec and 15 Dec rules ("Non-security submissions are stopped ... non-security Xen bugs stay in our tracker") and `R/XEN-DEVEL-PLAN-FIX2-SOL/REPORTS.md` ("Non-security submissions stay paused"), non-security upstream Xen bugs stay in our tracker rather than being sent to `xen-devel` now (consistent with `B8` routing non-security tools findings `X44-0231-01` and `X44-0247-01` to `tracker-note`).
- If public non-security `xen-devel` reporting later resumes, `FACTS-X44-0254-01.md` can serve as a low-priority Wave 3/4 defense-in-depth hardening report under `AGENTS.md` section 5.5 (suggesting a per-process startup-keyed hash such as SipHash-2-4 plus removing the duplicate `hash()` call in `hashtable_remove()`), keeping the `B8` `X44-0249-02` / `X44-0253-04` `corrupt()` triggers out of any public `xen-devel` mail until resolved.

## Disagreements and nuances with earlier lanes

- `XF44-0254/FINDINGS.md`: predicted a `~100x-1000x` jump in `xenstored` CPU time per lookup and per recursive `XS_RM`. `XL-034N` measured `1.89x-2.29x` on long-prefix `self_read`, `2.03x-4.49x` on recursive `XS_RM`, `+14.7%-31.1%` on cross-domain `domB` reads, and `6.91x-11.54x` on dom0-only `check_store()`, because fixed IPC/path-processing overhead (~`21-59 us`) and the `ACC_NODES=1000` / `ACC_MEM=2.5 MiB` quota cap bound the chain scan to `<= 2.5 MiB`.
- `XL-034N/LAB.md`: accurately reported all three runs. Triage adds three context points from the raw logs: (1) baseline `self_read` already saturated `77.3%-96.4%` of `xenstored` CPU without any collisions, (2) in Run 2 (`collide-first`), baseline `probe - ctrl` (`+3.25 us`) overlapped with collide `probe - ctrl` (`+3.08 us`) and `DOM0_XS_READ` collide was `-1.37 us` faster than `ctrl` due to nested jitter (while `ENOENT` `miss` stayed consistently `+5.24 to +7.30 us`), and (3) `check_store()` was invoked by dom0 `xenstore-control check`, not directly by the unprivileged guest.
