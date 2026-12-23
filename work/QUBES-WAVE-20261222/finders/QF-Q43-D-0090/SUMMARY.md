# Audit Summary: Q43-D-0090

- **Chunk:** `Q43-D-0090` (`tree r43`, class `R43D`, 410 lines)
- **Files audited:**
  - `qubes-core-agent-linux/init/functions:1-264` (25 functions/blocks)
  - `qubes-core-agent-linux/init/setup-rw.sh:1-96` (1 script block)
  - `qubes-core-agent-linux/init/setup-rwdev.sh:1-50` (1 script block)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0090 LEDGER.tsv` -> `OK Q43-D-0090 rows=27` (exit code `0`)

## Function Verdict Counts
- **Total functions:** 27
- **clean:** 20
- **lead:** 0
- **unreachable:** 7 (`systemd_version_changed`, `have_qrexec_agent`, `is_appvm`, `is_proxyvm`, `is_templatevm`, `is_rwonly_persistent`, `umount_retry` — zero callers in `r43`, `r44`, or default shipped Fedora templates; bodies audited and free of cross-boundary defects)
- **not-built:** 0

## Leads Grouped by Confidence
- **high:** 0
- **medium:** 0
- **low:** 0

No cross-boundary security leads were found under Qubes OS defaults. Non-security / intra-VM observations (missing `-h` on template-switch `chown`/`chgrp` at `init/functions:244,249`, missing `:` in `${enable_selinux+-Z}` at `init/functions:227`, and `is_protected_file` consulting `/rw/config/protected-files.d` when opt-in `custom-persist` is enabled at `init/functions:93`) are documented in `CHECKLIST.md`.
