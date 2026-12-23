# Audit Summary — Chunk `Q44-G-0168`

- **Chunk**: `Q44-G-0168` (`r44`, class `G`, `qubes-app-linux-split-gpg2`, 68 lines across 3 shell scripts: `gpg-agent-placeholder:1-16`, `qubes.Gpg2.service:1-21`, `split-gpg2-client:1-31`)
- **Comparison tree (`r43`)**: `qubes-app-linux-split-gpg2` is not present in `/srv/lanes/qubeswave/trees/r43` or `/srv/lanes/qubeswave/r43-delta.tsv`.
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning/thinking: `xhigh`)

## Function Counts

| Metric | Count |
|---|---:|
| Total functions | 3 |
| `clean` | 3 |
| `lead` | 0 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

- **High**: 0
- **Medium**: 0
- **Low**: 0

No cross-boundary security leads were found in chunk `Q44-G-0168`. Two intra-VM fail-closed functional bugs in `split-gpg2-client` (unescaped `:` in `socat` `exec:` breaking `@dispvm:`/`@tag:` targets, and rejected `.` in VM names) and minor hardening notes (`exec` in `qubes.Gpg2.service`, fragile `--homedir` matching in `gpg-agent-placeholder`) are recorded separately in `FINDINGS.md` and `CHECKLIST.md`.
