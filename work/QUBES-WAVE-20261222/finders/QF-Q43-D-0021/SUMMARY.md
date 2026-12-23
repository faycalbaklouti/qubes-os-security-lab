# Audit Summary — Chunk Q43-D-0021

- **Chunk:** `Q43-D-0021` (`r43`, class `R43D`)
- **Scope:** `qubes-core-qrexec/libqrexec/exec.c:775-950` (176 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger check:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0021 LEDGER.tsv` -> `OK Q43-D-0021 rows=2`

## Function Counts

- **Total functions:** 2
- **clean:** 1 (`exec_wait_for_session`)
- **lead:** 1 (`find_qrexec_service`)
- **unreachable:** 0
- **not-built:** 0

## Leads by Confidence

### High (0)
- None.

### Medium (1)
- `Q43-D-0021-01` (`qubes-core-qrexec/libqrexec/exec.c:857`, `find_qrexec_service`): Non-canonical IPv4/IPv6 host encodings (octal `0177.0.0.1`, hex `0x7f000001`, shorthand `127.1`, integer `2130706433`, uncompressed/IPv4-mapped IPv6 `0+0+0+0+0+0+0+1` / `++ffff+127.0.0.1`) in `/dev/tcp` qrexec service arguments are accepted by `getaddrinfo(..., AI_NUMERICHOST)` without canonicalization, bypassing exact-argument qrexec policy deny rules on opt-in `/dev/tcp` symlink services (plus in-place mutation of `cmd->arg`/`cmd->service_descriptor` before return). Identical in `r44`.

### Low (0)
- None.

## Notes Outside Chunk Scope
- `daemon/qrexec-daemon-common.c:407` (`wait_for_session_maybe`, caller of `exec_wait_for_session`): calls `waitpid(local_pid, &status, 0)` instead of `waitpid(pid, &status, 0)` where `local_pid` is `0`. Recorded in `CHECKLIST.md` for reference only (outside chunk `Q43-D-0021`).
