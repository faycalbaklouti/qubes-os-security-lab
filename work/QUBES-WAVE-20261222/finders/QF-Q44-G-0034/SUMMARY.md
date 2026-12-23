# Audit Summary: Q44-G-0034

- **Chunk**: `Q44-G-0034` (`r44`, class `G`, `qubes-core-qrexec/libqrexec/buffer.c:1-131`)
- **Comparison tree (`r43`)**: Identical (`diff -u` empty)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Counts
- Total functions: 8
- Clean: 8
- Lead: 0
- Unreachable: 0
- Not-built: 0

## Leads by Confidence
- High: 0
- Medium: 0
- Low: 0

## Notes
All 8 functions in `qubes-core-qrexec/libqrexec/buffer.c` (`limited_malloc`, `limited_free`, `buffer_init`, `buffer_free`, `buffer_append`, `buffer_remove`, `buffer_len`, `buffer_data`) were audited in source order alongside all internal callers (`libqrexec/write-stdin.c`, `libqrexec/remote.c`, `libqrexec/process_io.c`, `libqrexec/exec.c`) and process entry points (`daemon/qrexec-daemon.c`, `daemon/qrexec-daemon-common.c`, `daemon/qrexec-client.c`, `agent/qrexec-agent-data.c`, `agent/qrexec-agent.c`, `agent/qrexec-client-vm.c`, `agent/qrexec-fork-server.c`). No cross-boundary security defects were found. Only a benign diagnostic log typo (`buffer.c:85` logs `len` instead of `b->buflen` on an unreachable abort path) was noted in `CHECKLIST.md`.
