# Audit Summary: Q44-G-0025

- **Chunk:** `Q44-G-0025` (`r44`, class `G`, `qubes-core-qrexec/agent/qrexec-agent.c:887-1147`, 261 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Counts
- **Total functions:** 5
- **clean:** 4 (`handle_trigger_client_io`, `handle_trigger_io`, `handle_terminated_fork_client`, `usage`)
- **lead:** 1 (`main`)
- **unreachable:** 0
- **not-built:** 0

## Leads by Confidence
- **high:** 0
- **medium:** 0
- **low:** 1
  - `LEAD Q44-G-0025-01` (`qubes-core-qrexec/agent/qrexec-agent.c:1066`): Bidirectional 4 KiB control-vchan AB-BA deadlock wedges victim qube qrexec (`main` runs `reap_children()` without checking `libvchan_buffer_space`, gates up to 512 blocking writes in `handle_terminated_fork_client()` and `handle_trigger_client_io()` on a single `> 8`-byte pre-check, and runs all of them before draining `ctrl_vchan` via `handle_server_cmd()`; paired with the symmetric client loop in `daemon/qrexec-daemon.c:1768-1803`). Also present identically in `r43` (`agent/qrexec-agent.c:885-1145`).

## Gate Verification
- `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0025 LEDGER.tsv`: `OK Q44-G-0025 rows=5` (exit 0)
