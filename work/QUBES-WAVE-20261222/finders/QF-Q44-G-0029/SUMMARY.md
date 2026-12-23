# Audit Summary — Q44-G-0029

- **Chunk:** `Q44-G-0029` (`r44`, class `G`, `qubes-core-qrexec/daemon/qrexec-daemon-common.h:1-156`)
- **Comparison (`r43`):** Byte-identical to `r44` (`+0/-0` lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`thinking=xhigh`)

## Counts

| Metric | Count |
| --- | ---: |
| Functions / blocks | 1 |
| Clean | 1 |
| Lead | 0 |
| Unreachable | 0 |
| Not-built | 0 |

## Leads by Confidence

- **High (0):** none
- **Medium (0):** none
- **Low (0):** none

## Conclusion

`qubes-core-qrexec/daemon/qrexec-daemon-common.h` contains only C declarations (12 `__attribute__((warn_unused_result))` prototypes, 2 dom0-local `extern` variables, and 1 stack-local `struct handshake_params`) with no executable code or macros, exact type agreement with `daemon/qrexec-daemon-common.c` and all three includers, and no cross-boundary security defects.
