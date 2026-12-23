# Summary: Chunk Q43-D-0016

- **Chunk**: `Q43-D-0016` (`qubes-core-qrexec/daemon/qrexec-daemon-common.c:1-583`, tree `r43`, class `R43D`)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Ledger Counts

- **Total functions**: `16`
- **clean**: `14`
- **lead**: `2` (`run_qrexec_to_dom0`, `handshake_and_go` — both part of 1 root-cause finding, `LEAD Q43-D-0016-01`)
- **unreachable**: `0`
- **not-built**: `0`

## Leads Grouped by Confidence

- **Total leads in `FINDINGS.md`**: `1`
- **High (`1`)**:
  - `LEAD Q43-D-0016-01` (`qubes-core-qrexec/daemon/qrexec-daemon-common.c:530`, `run_qrexec_to_dom0:530-555` and `handshake_and_go:558-583`): Pre-handshake dom0 RPC execution without child cleanup on vchan/handshake error bypasses `qrexec-daemon` `MAX_CLIENTS` (`256`) concurrency cap (`guest -> dom0` unbounded orphaned dom0 RPC process spawning; new, also present in `r44`, sibling variant in `qrexec-client.c:389-423`).
- **Medium (`0`)**: none
- **Low (`0`)**: none

## Notable Non-Security / Functional Bugs Recorded

- `wait_for_session_maybe` (`qubes-core-qrexec/daemon/qrexec-daemon-common.c:407`): `r43`-only bug calling `waitpid(local_pid, &status, 0)` (where `local_pid == 0`) instead of `waitpid(pid, &status, 0)` (fixed in `r44`), plus missing `EINTR` retry.
- `wait_for_session_maybe` (`qubes-core-qrexec/daemon/qrexec-daemon-common.c:377`): `if (cmd->nogui) return true;` short-circuits before `load_service_config_v2(cmd)` (dom0-only `qrexec-client` callers; not guest-reachable).
- `r43` does **not** contain the `r44`-only `cmd->cmdline` NULL dereference in `handshake_and_go` (`r44:579`, previously reported in `ADV:16`/`ADV:31`).
