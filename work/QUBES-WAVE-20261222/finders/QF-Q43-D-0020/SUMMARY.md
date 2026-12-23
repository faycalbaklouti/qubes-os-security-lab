# Audit Summary - Chunk Q43-D-0020

- **Chunk:** `Q43-D-0020` (`r43`, class `R43D`)
- **Scope:** `qubes-core-qrexec/libqrexec/exec.c:1-774` (774 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)

## Function Counts
- **Total functions:** 18
- **clean:** 16
- **lead:** 0
- **unreachable:** 2 (`load_service_config`, `execute_qubes_rpc_command`)
- **not-built:** 0

## Leads by Confidence
- **high:** 0
- **medium:** 0
- **low:** 0

## Notable Non-Security / Unreachable Observations
- `load_service_config` (`exec.c:510-518`, marked `unreachable`): deprecated public API with zero callers in Qubes OS `r43` and `r44`; line `exec.c:515` calls `free(user)` on the `char **` out-parameter instead of leaving `*user` to the caller.
- `load_service_config_v2` (`exec.c:484-508`, marked `clean`): minor memory leak of `tmp_user` on the three error returns rejecting invalid admin `rpc-config` combinations (`force-user` paired with `skip-service-descriptor=true`, `exit-on-client-eof=true`, or `exit-on-service-eof=true`), not triggerable under Qubes OS defaults.
- `r43` vs `r44` delta: only `exec.c:227` differs (`_exit(125)` in `r43` vs `_exit(QREXEC_EXIT_PROBLEM)` in `r44`, identical runtime behavior).
