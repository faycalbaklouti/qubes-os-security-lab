# Audit Summary: Q44-G-0003

- **Chunk**: `Q44-G-0003` (`tree: r44`, `class: G`, `398 lines`)
- **Files**:
  - `qubes-gui-common/include/qubes-gui-protocol.h` (lines 1-355, `<header-defs>`)
  - `qubes-gui-common/include/qubes-xorg-tray-defs.h` (lines 1-43, `<header-defs>`)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger check**: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0003 LEDGER.tsv` -> `OK Q44-G-0003 rows=2` (exit `0`)

## Function Counts
- Total functions: 2
- Clean: 2
- Lead: 0
- Unreachable: 0
- Not-built: 0

## Leads by Confidence
- High: 0
- Medium: 0
- Low: 0

## Key Verification Notes
- Compared `r44` against `r43`: `qubes-gui-protocol.h` adds GUI protocol 1.9 (`MSG_CLIPBOARD_DATA_IMAGE`, `QUBES_GUID_MIN_CLIPBOARD_IMAGE = 0x00010009`, `MAX/MIN/DEFAULT_CLIPBOARD_IMAGE_*`, `struct msg_clipboard_image`); `qubes-xorg-tray-defs.h` is identical to `r43`.
- Verified all 24 wire-protocol structs in `qubes-gui-protocol.h` via `gcc -Wall -Wextra -Wpedantic -Wconversion`: 0 bytes of implicit internal or trailing padding across all structs, and exact non-overflowing macro constants (`MAX_CLIPBOARD_IMAGE_BUFFER_SIZE = 67108864`, `MAX_WINDOW_MEM = 402653184`, `MAX_MFN_COUNT = MAX_GRANT_REFS_COUNT = 98304`, `QUBES_MAX_MSG_WINDOW_DUMP_LEN = 393244`).
- Traced all `r44` consumers (`qubes-gui-daemon/gui-daemon/xside.h`, `xside.c`, `include/shm-args.h`, `shmoverride/shmoverride.c`) and checked `history.tsv`, `ref/tracker/`, and `qubesidx.py` queries/similar hits. Related consumer issues (`QubesOS/qubes-gui-daemon#190` in `double-buffer.c`, `ADV:23` in `xside.c:2841-2845`) lie outside `qubes-gui-common` and are already tracked.
