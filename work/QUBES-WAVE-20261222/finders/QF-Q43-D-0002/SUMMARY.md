# Audit Summary: Q43-D-0002

- **Chunk:** `Q43-D-0002` (`r43`, class `R43D`)
- **File:** `qubes-gui-common/include/qubes-gui-protocol.h:1-330` (330 lines)
- **Model:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Counts
- Total functions: 1 (`<header-defs>`)
- `clean`: 1
- `lead`: 0
- `unreachable`: 0
- `not-built`: 0

## Leads by Confidence
- `high`: 0
- `medium`: 0
- `low`: 0

## Overview & Verification
- Inspected all 330 lines of `qubes-gui-common/include/qubes-gui-protocol.h` in source order (lines 1-200 and 201-330) and diffed against `r44` (where `r44` only adds protocol 1.9 `MSG_CLIPBOARD_DATA_IMAGE` definitions).
- Traced every macro, enum, and struct into its `r43` consumers (`qubes-gui-daemon/gui-daemon/xside.h`, `xside.c`, `include/shm-args.h`, `shmoverride/shmoverride.c`, `gui-common/double-buffer.c`, `txrx-vchan.c`) and checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
- Compiled a layout verification harness with `gcc -Wall -Wextra -Wpedantic -O2` confirming zero internal or trailing padding across all 23 wire structs and overflow-free constant values (`MAX_WINDOW_MEM = 402653184`, `MAX_MFN_COUNT = MAX_GRANT_REFS_COUNT = 98304`, `SHM_CMD_NUM_PAGES = 97`, `QUBES_MAX_MSG_WINDOW_DUMP_LEN = 393244`).
- Verified `LEDGER.tsv` with `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0002 LEDGER.tsv` (exit 0, `OK`).
