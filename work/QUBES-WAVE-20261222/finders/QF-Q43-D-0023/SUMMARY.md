# Audit Summary — Chunk Q43-D-0023

- **Chunk:** `Q43-D-0023` (`r43`, class `R43D`, 375 lines)
- **Files audited:**
  - `qubes-core-qrexec/qrexec/client.py:1-118` (3 functions)
  - `qubes-core-qrexec/qrexec/exc.py:1-67` (4 functions)
  - `qubes-core-qrexec/qrexec/utils.py:1-190` (8 functions)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0023 LEDGER.tsv` -> `OK Q43-D-0023 rows=15` (exit 0)

## Exact Function Counts
- **Total functions:** 15
- **clean:** 13
- **lead:** 1
- **unreachable:** 1 (`qubes-core-qrexec/qrexec/exc.py:PolicyNotFound.__init__`, zero callers across `r43`)
- **not-built:** 0

## Leads Grouped by Confidence

### High (0)
- None.

### Medium (1)
- **LEAD Q43-D-0023-01** (`qubes-core-qrexec/qrexec/client.py:90`, `call_async`): In opt-in non-dom0 GuiVM setups (`sys-gui*`), dom0 `qrexec-policy-daemon` invokes `call_async()` for `policy.Notify` and `policy.Ask` over `qrexec-client -d <guivm>`. `await process.communicate(to_communicate)` buffers unbounded remote stdout with no timeout and inherits raw remote stderr (no `-T`), letting a compromised GuiVM OOM-kill dom0's non-restarting `qrexec-policy-daemon`, flood dom0 journald, or pin pending policy subprocesses/tasks indefinitely. Same unbounded `communicate()` defect is present in `r44` (which also pipes `stderr=subprocess.PIPE`, making both stdout and stderr unbounded RAM buffers). Status: New (not in `history.tsv` or `ref/tracker/`).

### Low (0)
- None.
