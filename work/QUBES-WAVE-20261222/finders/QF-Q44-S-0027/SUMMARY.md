# Q44-S-0027 Audit Summary

- **Chunk:** `Q44-S-0027` (`tree=r44`, `class=S`, 523 lines across 7 files in `qubes-core-agent-linux/init/`)
- **Exact model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **r43 vs r44 delta:** 4 files identical (`control-printer-icon.sh`, `relabel-root.sh`, `relabel-rw.sh`, `resize-rootfs-if-needed.sh`); 3 files updated for R4.4 `ephemeral-storage` (`functions`, `setup-rw.sh`, `setup-rwdev.sh`).

## Function Verdict Counts
- **Total functions:** 34
- **clean:** 27
- **lead:** 0
- **unreachable:** 7 (`systemd_version_changed`, `have_qrexec_agent`, `is_appvm`, `is_proxyvm`, `is_templatevm`, `is_rwonly_persistent`, `umount_retry` — exported helpers in `init/functions` with zero callers in the `r44` tree)
- **not-built:** 0

## Leads Grouped by Confidence
- **High:** 0
- **Medium:** 0
- **Low:** 0

## Gate Verification
- `python3 /srv/lanes/qubeswave/ledger_check.py Q44-S-0027 LEDGER.tsv`: `OK Q44-S-0027 rows=34` (exit 0)
