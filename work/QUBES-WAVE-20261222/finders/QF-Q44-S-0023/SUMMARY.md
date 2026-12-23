# Audit Summary: Q44-S-0023

- **Chunk:** `Q44-S-0023` (`r44`, class `S`)
- **Target:** `qubes-core-admin/qvm-tools/qubes-hcl-report:1-540` (540 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Verdict Counts
- **Total functions:** 1
- **clean:** 1 (`<script-main>`, lines 20-540)
- **lead:** 0
- **unreachable:** 0
- **not-built:** 0

## Leads by Confidence
- **high:** 0
- **medium:** 0
- **low:** 0

## Conclusion
`qubes-hcl-report` is a dom0-only Bash utility invoked directly by the dom0 user, `qubes_config` (`thisdevice_handler.py`), and `tests/dispvm_perf.py`, with no qrexec RPC or `qubesd` Admin API exposure. All 540 lines were reviewed in source order alongside the `r43` diff (per-boot `--yaml-only` cache), caller sites, `qvm-run` / `qrexec-client` escape filtering, and `awk` `shellquote()` behavior. No cross-boundary security defects were found under the Qubes OS threat model. Five minor dom0-local functional/reliability quirks (e.g., `$TEMP_DIR` not cleaned on `--yaml-only` early exit, dead `if ! [[ "$YAML_ONLY" ]]` warning check, dead `if [[ "$#" -gt 0 ]]` mutual-exclusion check, duplicate `ThinkPad X230` certified check for NitroPad T430, and multi-NVMe overwrite) are recorded in `FINDINGS.md` for completeness only.
