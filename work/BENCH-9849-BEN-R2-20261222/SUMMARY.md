# Lane Summary: `BENCH-9849-BEN-R2-20261222`

Paired live performance benchmark, `qubesd` profiling, merge-compatibility check, and policy-denied fallback verification for `QubesOS/qubes-core-admin#1052` + `QubesOS/qubes-core-admin-client#561` on Qubes OS R4.4 with 306 qubes (`KSM=0`), answering `@ben-grande`'s 22 Dec 2026 16:01 UTC follow-up (`#issuecomment-7957866812`) on `QubesOS/qubes-issues#9849`. No public prose, GitHub comments, or upstream patches were written, pushed, or posted.

## Steps Performed

1. **Exact Round-1 PR Inventory:** Verified exact PR numbers, GitHub URLs, titles, branch names, head commit SHAs, and all individual commit SHAs for all 5 `qubes-core-admin` PRs (`#1046`, `#1047`, `#1049`, `#1050`, `#1051`) and `qubes-core-admin-client#541`, and confirmed 6/6 production diffs matched Round 1 byte-for-byte.
2. **Fetched & Inspected `#1052` and `#561`:** Inspected exact diffs and head SHAs (`qubes-core-admin#1052` `c93b0eea715a`, `qubes-core-admin-client#561` `c7df027c6f47`). Documented the new `admin.vm.GetAllData` service, `91-admin-default-deny.policy` (`deny notify=no`), `90-admin-default.policy` (`admin-global-ro`), `filter_bulk_properties` in `qubes/ext/admin.py`, and `#561`'s `prefetch_properties()` fallback (`QubesDaemonAccessError`, `ProtocolError`, `PermissionDenied`). Found that `#561` invokes `prefetch_properties()` only in `qubesadmin/tools/qvm_ls.py` (not in `QubesUpdater` or `_get_derived_vms()`), and documented trivial merge conflicts between `#1051`+`#1052` (`qubes/api/admin.py`, `qubes/tests/api_admin.py`) and `#541`+`#561` (`qubesadmin/app.py`, where `#541` must sit inside `_update_vms()` so `prefetch_properties()` refills empty `_power_state_cache` entries on existing VMs).
3. **Paired Live Benchmarks on Nested R4.4 (`N=306`, 15 running, `KSM=0` host & dom0, `mem-merge=off`, working `gbulb` event loop fix):**
   - **Arm A (Stock baseline sanity re-check):** `1,126.6 ms` warm (`1,090.1..1,152.0 ms`, 3 trials), `1,993.7 ms` cold, `637` RPCs.
   - **Arm D (Our 6 PRs only, same-boot reference):** `482.9 ms` warm (`478.9..510.8 ms`, 3 trials), `816.0 ms` cold, `334` RPCs.
   - **Arm E (`#1052` + `#561` ONLY, policy allowed):**
     - Verbatim (unmodified `QubesUpdater`): `1,247.6 ms` warm (`1,150.6..1,275.5 ms`, `0` `GetAllData`, `637` RPCs).
     - Wired (`--prefetch-next` calling `domains.prefetch_properties()`): **`1,197.1 ms` warm (`1,127.9..1,317.6 ms`, 5 trials)**, `1,324.2 ms` cold, `332` RPCs (`1x GetAllData` `595.0 ms` + `303x CurrentState` `532.8 ms` without `#541` + `28x feature.Get`).
   - **Arm F (`#1052` + `#561` + our 6 PRs combined, policy allowed):**
     - Verbatim: `481.6 ms` warm (`t2/t3: 481.6 / 479.4 ms`, `0` `GetAllData`, `334` RPCs).
     - Wired (`--prefetch-next`): **`395.6 ms` warm (`361.2..410.4 ms`, 5 trials)**, `404.6 ms` (2 templates), `756.6 ms` cold, **`29` RPCs** (`1x GetAllData` `341.5 ms` + `28x feature.Get` `8.2 ms`; `0` `List`, `0` `GetAll`, `0` `CurrentState`).
     - Still **~4.0x above `@ben-grande`'s `<100 ms` threshold** because `qubesd` spends `326.4 ms` serializing all ~55 properties across all 306 qubes (645.5 KB) and the client spends `~42 ms` parsing them.
   - **Arm G (Policy-denied non-dom0 interface-qube fallback):** Clean fallback with zero crashes and identical `12` restart rows under both `PermissionDenied` (**Arm G-E:** `1,540.8 ms` warm / `2,495.2 ms` cold, `638` RPCs; **Arm G-F:** `524.9 ms` warm / `951.1 ms` cold, `335` RPCs) and `QubesDaemonAccessError` (**Arm G-F-QrexecDeny:** `505.8 ms` warm, `335` RPCs). Confirmed real R4.4 `FilePolicy` denies non-dom0 callers at `91-admin-default-deny.policy:8`, and confirmed byte-for-byte `qvm-ls` parity across all arms (`722.4 ms -> 617.9 ms` Arm E -> `452.3 ms` Arm F, `307 -> 1` RPC).
4. **Cleanup:** Restored stock site-packages and policies in dom0, stopped QEMU VM `qubes-BENCH-9849-R2` (PID `2406985`), deleted `/srv/e2e/BENCH-9849-R2`, and verified `NO_QEMU_RUNNING` and host `KSM=0`.

## Deliverables in `R/BENCH-9849-BEN-R2-20261222/` on `aws`

- `RESULTS.md` — full technical benchmark results, PR inventory table with URLs & SHAs, `#1052`/`#561` analysis & merge notes, warm/cold/policy-denied latency + RPC tables, `qubesd` server profile, `<100 ms` verdict, and `KSM=0` proof
- `logs/` — verbatim host logs, dom0 env record, 47 per-trial JSON profiles, in-process `qubesd` JSONL traces, `qvm-ls` parity logs, and real R4.4 policy evaluation output
- `scripts/` — all reproducible benchmark, pool, server-profiling, and policy-test scripts plus `#1052`/`#561` patches
- `SUMMARY.md` — this summary
- `STATUS` — final status line

## Models Used (from Session Transcript)

- **PR inspection, merge compatibility checks, nested R4.4 VM setup, live benchmarking, in-process `qubesd` profiling, policy-denied fallback & `qvm-ls` verification, cleanup, and internal records (`RESULTS.md`, `SUMMARY.md`, `STATUS`):** `ai-gateway/gemini/gemini-4-neon` (100% of assistant turns; zero fallback to other models).
- **Submitted code / public prose:** None.
