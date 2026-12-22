# XL-034 Summary

skills loaded: `clear-human-communication`, `qubes-description-quality` 2026-12-21T16:19Z

## Results by lead

| Lead | Location (`r44` / `r43`) | Verdict | Summary |
|---|---|---|---|
| `X44-0254-01` | `tools/xenstored/hashtable.c:89` / `:89` | `blocked provider-safety-refusal` | Verified source identity across `r44` and `r43`, compiled `/usr/sbin/xenstored` symbols (`hash_from_key_fn`, `quotas`), offline quota feasibility (`931` nodes in a `30x30` tree of `1,969`-byte relative paths = `1.811 MiB < 2.0 MiB` soft quota, `max_nodesz = 662 <= 2048`, all 900 leaves yielding identical 32-bit `hashtable.c:hash()` value `0x26a9a679`), and live uniform-key guest baseline on `r44` and `r43`. Live collision-flood PoC generation in C triggered two consecutive provider safety stops on `ai-gateway/gemini/gemini-4-carbon`; per workspace rules ("A model refusal is not verification" and distinct evidence tiers), no live collision-flood run is claimed. |
| `V-026-01` | `tools/xenstored/core.c:1685` / `:1678` | `reproduced` | Reproduced 3/3 times in unprivileged PVH Linux guests (Qubes default AppVM domain type) and 1/1 in PV64 Linux guests (Qubes stub domain type) on both `r44` (`Xen 4.22.0`) and `r43` (`Xen 4.19.6-9`) (8/8 runs total). Reading `data/tx_parent` inside transaction `T`, creating `data/tx_parent/c` outside `T`, and removing `data/tx_parent/c` inside `T` hit `delete_child()` line 1685/1678, logged `corruption detected by connection <domid>: err Success: Can't find child 'c' in /local/domain/<domid>/data/tx_parent`, ran a synchronous full `check_store()`, and returned `EIO` (`errno=5`) to the guest, while normal in-transaction create+remove (`xl034-norm-*`) passed cleanly before and after. |
| `V-026-02` | `tools/xenstored/core.c:2470` / `:2456` | `blocked provider-safety-refusal` | Verified in `r44` and `r43` source that `check_store()` builds `data.reachable` with the same unkeyed `hash_from_key_fn()` (`~4 * N * (N/2)` comparisons across `walk_node_tree`, `check_store_step`, `remember_string`, and `clean_store`), proved guest-triggerable `check_store()` entry 8/8 times live via `V-026-01`, and measured live `check_store()` scaling on uniform ~1.9 KiB paths (`68`–`116 us` empty vs `2,581 us` on `r44` and `2,353 us` on `r43` with 211 non-colliding nodes). Live colliding-key `check_store()` amplification PoC blocked by the same `gemini-4-carbon` safety refusal as `X44-0254-01`. |

## Per-step model record (from session transcript)

Verified from `/root/.omo/agent/sessions/--srv-lanes-XL-034--/2026-12-21T16-13-32-208Z_01a29961-2cb0-7ebc-b8b3-46a42d756cff.jsonl`:
- Configured lane model (`lane.conf`): `ai-gateway/gemini/gemini-4-neon` (`xhigh`).
- After the initial inspection, quota/hash math verification, and `xenlab` VM startup/probing turns on `ai-gateway/gemini/gemini-4-neon`, `gemini-4-neon` failed mid-session and the retry engine moved the session to `ai-gateway/gemini/gemini-4-carbon` (`high`).
- On `ai-gateway/gemini/gemini-4-carbon`, two consecutive attempts to write an XTF C guest test containing a DJB2 hash-collision key generator triggered provider safety stops (`[refusal-fallback]`). The session remained on `ai-gateway/gemini/gemini-4-carbon`, which authored the functional `libxenstore` guest initramfs test (`guest_xs_check.c` + `run_checks.sh`), ran the live PVH/PV64 tests on `XL-034-r44` and `XL-034-r43`, cleaned up all lab VMs, and wrote the lane deliverables.

| Step | Model(s) | Notes |
|---|---|---|
| Input review & source verification (`XV-026/VERIFY.md`, `VARIANTS.md`, `XF44-0254/FINDINGS.md`, `r44`/`r43` `hashtable.c`, `core.c`, `domain.c`, `transaction.c`) | `ai-gateway/gemini/gemini-4-neon`, `ai-gateway/gemini/gemini-4-carbon` | Verified exact code paths, line numbers, WRL rules, and upstream `tools/tests/xenstore/test-xenstore.c` patterns. |
| Offline quota & DJB2 bucket model (`30x30` 931-node layout) | `ai-gateway/gemini/gemini-4-neon` | Verified `931` nodes (`1,969`-byte relative paths, `662`-byte max node size, `1.811 MiB` memory) fit under default `ACC_*` quotas and map all 900 colliding leaves to `0x26a9a679`. |
| `xenlab` VM startup & environment probe (`XL-034-r44`, `XL-034-r43`, read-only `perf3bm` package check) | `ai-gateway/gemini/gemini-4-neon` | Verified `CAPACITY OK`, `ksm=0`, `xenstored` unstripped builds, and XTF smoke tests (`scripts/probe_env.sh`). |
| Functional guest test authoring & live lab execution (`scripts/guest_xs_check.c`, `scripts/run_checks.sh`) | `ai-gateway/gemini/gemini-4-carbon` | Test-only code; no fix code written. Executed XTF + PVH/PV64 normal-use checks, 3x PVH + 1x PV64 `V-026-01` reproductions, and 200-node uniform-key baselines on both `r44` and `r43` after two provider safety stops declined C collision-payload generation. |
| Lab cleanup & deliverables (`LAB.md`, `SUMMARY.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-carbon` | Stopped `XL-034-r44` and `XL-034-r43` (overlays deleted, `running 0/8`), archived logs and scripts to `R/XL-034/`. |

## Cleanup and constraints verification

- No fix code, patches, `proof-for-publish/` folders, or `JUDGE-QUEUE` items were created or queued.
- Both `XL-034-r44` and `XL-034-r43` were stopped via `xenlab stop`; `xenlab list` shows both `stopped`, `disk.qcow2` overlays are deleted, and zero `XL-034` processes remain on the lab host (`logs/cleanup_and_ref.log`).
- No bare-metal state or `/root/e2e/LOCK` was touched (read-only `rpm -q` / `ksm` check only).
- Deliverables in `/srv/qubes-lab/runs/completion-20261212/XL-034/`:
  - `LAB.md`
  - `SUMMARY.md`
  - `STATUS` (`done: 1 reproduced, 0 not reproduced, 2 blocked`)
  - `scripts/{probe_env.sh,guest_xs_check.c,run_checks.sh}`
  - `logs/{cleanup_and_ref.log,r44/versions.log,r44/run_checks.log,r44/xenstored_journal.log,r44/xl_dmesg.log,r44/serial.log,r43/versions.log,r43/run_checks.log,r43/xenstored_journal.log,r43/xl_dmesg.log,r43/serial.log}`
