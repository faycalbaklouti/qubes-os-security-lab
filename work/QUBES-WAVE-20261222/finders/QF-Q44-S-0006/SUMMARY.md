# Audit Summary: Q44-S-0006

- **Chunk:** `Q44-S-0006` (`r44`, class `S`, 676 lines)
- **Files audited:**
  - `qubes-core-qrexec/qrexec/tools/qrexec_legacy_convert.py:1-339` (9 functions)
  - `qubes-core-qrexec/qrexec/tools/qrexec_policy_graph.py:1-244` (3 functions)
  - `qubes-core-qrexec/qrexec/tools/qrexec_policy_restore.py:1-93` (2 functions)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Counts
- **Total functions:** 14
- **clean:** 14
- **lead:** 0
- **unreachable:** 0
- **not-built:** 0

## Leads by Confidence
- **High:** 0
- **Medium:** 0
- **Low:** 0

## Notes
- No cross-boundary security defects were found under Qubes OS defaults; all three scripts are dom0-only administrative CLI tools with no untrusted guest input path.
- Dom0-only functional and reliability bugs observed during the line-by-line review (broken `parser.toposort` call and missing `return 1` in `qrexec_policy_restore.py`; `split_input_rules`, `is_rule_compatible`, and revert bugs in `qrexec_legacy_convert.py`; `startswith("uuid")` and wildcard `--service` edge cases in `qrexec_policy_graph.py`) are documented in `LEDGER.tsv`, `CHECKLIST.md`, and `FINDINGS.md`.
- Mechanical check: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-S-0006 LEDGER.tsv` exited `0` (`OK Q44-S-0006 rows=14`).
