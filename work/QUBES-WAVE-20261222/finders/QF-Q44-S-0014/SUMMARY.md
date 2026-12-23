# Audit Summary: Q44-S-0014

- **Chunk**: `Q44-S-0014` (`r44`, class `S`, priority `S06 qubes-linux-utils`)
- **Target**: `qubes-linux-utils/initramfs-tools/qubes_vm:1-22` (22 lines)
- **r43 comparison**: Identical (`diff -u` exit 0; `r43-delta.tsv`: `+0/-0`)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Counts

| Metric | Count |
|---|---:|
| Total functions | 1 |
| `clean` | 1 |
| `lead` | 0 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

- **High**: 0
- **Medium**: 0
- **Low**: 0

No security leads were identified. `qubes-linux-utils/initramfs-tools/qubes_vm` is a Debian-only `initramfs-tools` build hook packaged in `qubes-kernel-vm-support` that runs inside a Debian domU during local initramfs generation using only hardcoded system paths and module names, with no untrusted cross-boundary input.
