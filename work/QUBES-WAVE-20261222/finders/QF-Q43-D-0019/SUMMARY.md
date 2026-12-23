# Audit Summary: Chunk Q43-D-0019

- Chunk: `Q43-D-0019` (`tree=r43`, `class=R43D`, `qubes-core-qrexec/daemon/qrexec-daemon.c:1697-1821`, 125 lines)
- Model run: `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Ledger Counts
- Total functions: `1`
- `clean`: `0`
- `lead`: `1` (`main`, lines 1698-1819)
- `unreachable`: `0`
- `not-built`: `0`

## Leads Grouped by Confidence (2 total)

### High confidence (1)
- `Q43-D-0019-01` (`qubes-core-qrexec/daemon/qrexec-daemon.c:1753`): Guest-controlled `SIGCHLD` starvation in `main()` enables unbounded dom0 zombie accumulation and `qubesd.service` task exhaustion (`guest -> dom0`; identical in `r44`).

### Medium confidence (1)
- `Q43-D-0019-02` (`qubes-core-qrexec/daemon/qrexec-daemon.c:1806`): Unbounded `libvchan_data_ready()` drain loop in `main()` starves `SIGTERM`, `reap_children()`, and local clients (`guest -> dom0`; identical in `r44`).

### Low confidence (0)
- None.
