# Audit Summary — Chunk Q44-S-0005

- **Chunk**: `Q44-S-0005`
- **Tree**: `r44` (class `S`, priority `S04`, identical to `r43`)
- **Target**: `qubes-core-qrexec/lib/qrexec-policy-agent-autostart:1-9` (9 lines, 188 bytes)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Counts

| Category | Count |
| --- | ---: |
| Total functions | 1 |
| `clean` | 1 |
| `lead` | 0 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads Grouped by Confidence

- **High confidence (0)**: none
- **Medium confidence (0)**: none
- **Low confidence (0)**: none

## Verification

- `python3 /srv/lanes/qubeswave/ledger_check.py Q44-S-0005 LEDGER.tsv`: `OK Q44-S-0005 rows=1` (exit code `0`)
- `sh -n`, `bash -n`, and `shellcheck -s sh` on target file: all exit code `0` with no warnings
- Cross-tree comparison (`r43` vs `r44`): identical (`0` added / `0` removed lines)
- Outcome: No cross-boundary security leads identified; `<script-main>` is a local-only XDG autostart wrapper gated on root-owned GuiVM/dom0 marker files with no untrusted cross-domain input.
