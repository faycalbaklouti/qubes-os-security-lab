# XL-056 Summary

## Outcome

- **Lead tested:** `X44-0248R-03` (`tools/xenstored/core.c:1172` — watch events charged to and dropped for the receiving connection at hard `ACC_MEM` quota).
- **Verdict:** `LAB X44-0248R-03: blocked safety-policy-no-dos-poc` (`0` reproduced, `0` not reproduced, `1` blocked).
- **What was verified:**
  1. **Live benign baselines (`xen44` Xen 4.22.0, `xen43` Xen 4.19.6, and read-only Qubes OS 4.3.2 `perf3bm`/`perf2bm`):** confirmed C `xenstored` runs with `memory` hard quota `2,621,440` B (`2.5 MiB`), soft quota `2,097,152` B (`2.0 MiB`), `nodes` `1000`, `transaction-nodes` `1024`, `path-max` `2048`, `outstanding` `20`, and `transactions` `10`; normal Qubes domains consume ~`5.8`–`11.3 KiB` of `ACC_MEM`; normal-use `test-pv64-example` XTF runs passed on both `xen44` and `xen43`.
  2. **Source analysis (`r44` and `r43` `tools/xenstored/`):** confirmed 2-argument `XS_WATCH` defaults to unlimited subtree depth (`depth = -1` at `watch.c:236-246`) and `send_event()` charges `len + sizeof(bdata->hdr)` to `conn->id` and drops events at `>= 2,621,440` B (`core.c:1172-1175`, XSA-326). Also refined `XV-R07/VERIFY.md`: with 1 matching backend watch, a single transaction commit (`ACC_TRANSNODES = 1024`, max event charge `~2,100` B) queues at most `~2.15 MB` (`~2.05 MiB`), crossing the `2.0 MiB` soft quota rather than the `2.5 MiB` hard quota unless multiple matching watches or multiple back-to-back commits within `ACC_OUTST = 20` are present.
  3. **Blocker & hygiene:** active cross-domain quota-exhaustion / event-drop DoS PoC generation triggered repeated upstream provider safety stops (`ai-gateway/gemini/gemini-4-neon` and `ai-gateway-anthropic/claude-opus-5-5`) and is barred under defensive safety policy. No fix, public item, or JUDGE-QUEUE entry was created. Both throwaway `xenlab` VMs (`XL-056-r44` and `XL-056-r43`) were stopped and deleted (`0/8` running).

## Models used (from `/srv/lanes/XL-056/out.jsonl`)

- **Initial source inspection (`VERIFY.md`, `FINDINGS.md`, `r44`/`r43` `tools/xenstored/`), read-only `perf2bm`/`perf3bm` quota check, and initial `XL-056-r44` boot:** `ai-gateway/gemini/gemini-4-neon` (`63` assistant turns in `out.jsonl`; hit usage-policy / provider safety stops when transitioning toward cross-domain quota-exhaustion trigger code).
- **Refusal-fallback retry attempts:** `ai-gateway-anthropic/claude-opus-5-5` (`12` assistant turns in `out.jsonl`; also stopped on usage-policy refusal during fallback).
- **Benign `XL-056-r44` and `XL-056-r43` live baseline/quota/normal-use XTF collection, VM cleanup, quantitative `ACC_MEM` boundary analysis, and deliverables (`LAB.md`, `SUMMARY.md`, `scripts/collect_baseline.sh`, `STATUS`):** `ai-gateway/gemini/gemini-4-carbon` (refusal-fallback execution).
