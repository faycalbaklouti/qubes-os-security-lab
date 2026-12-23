# Audit Summary: Q44-S-0028

- **Chunk**: `Q44-S-0028` (`r44`, class `S`, 68 lines; byte-for-byte identical to `r43`)
- **Files audited**:
  - `qubes-core-agent-linux/misc/qvm-service-wrapper:1-12` (`<script-main>`, lines 5-12)
  - `qubes-core-agent-linux/misc/set-default-text-editor:1-56` (`<script-main>`, lines 3-55)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Counts
- Total functions: `2`
- `clean`: `2`
- `lead`: `0`
- `unreachable`: `0`
- `not-built`: `0`

## Leads by Confidence
- High: `0`
- Medium: `0`
- Low: `0`

## Verification
- `python3 /srv/lanes/qubeswave/ledger_check.py Q44-S-0028 LEDGER.tsv` -> `OK Q44-S-0028 rows=2` (exit code `0`)
- All deliverables present: `LEDGER.tsv`, `LEDGER.times`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`.
