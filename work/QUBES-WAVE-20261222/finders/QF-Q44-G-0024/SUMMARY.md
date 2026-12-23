# Audit Summary — Chunk Q44-G-0024

- **Chunk**: `Q44-G-0024` (`r44`, class `G`, `qubes-core-qrexec/agent/qrexec-agent.c:1-886`)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning: `high`)

## Function Counts
- **Total functions**: 22
- **clean**: 19
- **lead**: 3
- **unreachable**: 0
- **not-built**: 0

## Leads Grouped by Confidence

### High confidence (2)
- `LEAD Q44-G-0024-01` (`qubes-core-qrexec/agent/qrexec-agent.c:704`, `handle_server_exec_request_do`): Unchecked `handle_new_process()` `-1` return on `fork()` failure stores `{pid = -1, fd = -1}` into `connection_info[256]`, permanently leaking both the `connection_info` slot in `qrexec-agent` and the allocated `used_vchan_ports[]` entry in dom0 `qrexec-daemon` (new).
- `LEAD Q44-G-0024-03` (`qubes-core-qrexec/agent/qrexec-agent.c:606`, `handle_server_exec_request_init`): Single-shot `libvchan_recv` on the 4096-byte `ctrl_vchan` ring exits `qrexec-agent` on `> 4096`-byte exec requests (already tracked in `ref/tracker`, companion to `qrexec-daemon.c:681, 1501, 1546`).

### Medium confidence (1)
- `LEAD Q44-G-0024-02` (`qubes-core-qrexec/agent/qrexec-agent.c:527`, `register_vchan_connection`): When shared `connection_info[MAX_FDS]` (256 slots across inbound + outbound `MSG_SERVICE_CONNECT` + leaked slots) is full, `register_vchan_connection()` drops tracking without closing `fd` or sending `MSG_CONNECTION_TERMINATED`, permanently leaking socket FDs in `qrexec-agent` and `used_vchan_ports[]` slots in dom0 `qrexec-daemon` (new).

### Low confidence (0)
- None.
