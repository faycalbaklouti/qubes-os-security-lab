# Audit Summary — Q44-G-0120

- **Chunk:** `Q44-G-0120` (`r44`, class `G`, 243 lines)
- **File:** `qubes-core-admin/qubes/storage/kernels.py:1-243` (identical to `r43`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`thinking=xhigh`)

## Function Verdict Counts

| Category | Count |
| --- | ---: |
| Total functions | 35 |
| `clean` | 33 |
| `lead` | 0 |
| `unreachable` | 2 |
| `not-built` | 0 |

Unreachable functions (no callers across `r44`):
- `LinuxModules.initramfs` (`kernels.py:75-80`)
- `LinuxKernel.import_volume` (`kernels.py:200-201`)

## Leads by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0

No cross-boundary security defects were found in `qubes-core-admin/qubes/storage/kernels.py`.
