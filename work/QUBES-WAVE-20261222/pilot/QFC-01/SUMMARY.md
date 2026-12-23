# Audit Summary - QC-01

- **Chunk:** `QC-01` (`calib/QC-01/daemon/qrexec-daemon.c:571-1239`, 669 lines, `qubes-core-qrexec`)
- **Isolation mode:** Blind calibration isolation (`calib/QC-01/` only; `trees/`, `history.tsv`, `ref/`, git history, and `qubesidx.py` not accessed)
- **Model run:** `ai-gateway/gemini/gemini-4-neon:xhigh`

## Function Verdict Counts (`LEDGER.tsv`)
- **Total functions:** 18
- **clean:** 14
- **lead:** 4 (`sanitize_message_from_agent`, `handle_message_from_agent`, `handle_agent_restart`, `main`)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md`, 3 distinct leads)

### High confidence (1)
- **LEAD QC-01-01** (`calib/QC-01/daemon/qrexec-daemon.c:926`, `990-1008` — `sanitize_message_from_agent`, `handle_message_from_agent`): Off-by-one `<` check allows `MSG_TRIGGER_SERVICE3` with `service_name_len == 0`, causing `malloc(0)`, a 1-byte heap buffer underflow write at `untrusted_service_name[-1] = 0`, unbounded heap OOB read/overwrite in `sanitize_name()`, and heap data disclosure across `guest -> dom0`.

### Medium confidence (1)
- **LEAD QC-01-02** (`calib/QC-01/daemon/qrexec-daemon.c:1085` — `handle_agent_restart`): Clears `policy_pending[]` without killing live forked policy children or rate-limiting reconnects, allowing an untrusted guest to bypass the `MAX_CLIENTS` cap and exhaust dom0 processes, `qrexec-policy-daemon` connections/prompts, and fallback `qrexec-policy-exec` Python processes across `guest -> dom0`.

### Low confidence (1)
- **LEAD QC-01-03** (`calib/QC-01/daemon/qrexec-daemon.c:1226` — `main`): Unbounded `while (libvchan_data_ready(vchan))` loop lets a guest flooding valid vchan messages spin 100% of one dom0 CPU core while starving `SIGTERM`, `reap_children()`, and local dom0 clients.
