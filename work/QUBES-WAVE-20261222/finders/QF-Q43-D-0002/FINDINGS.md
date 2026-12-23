No leads

All 330 lines of `qubes-gui-common/include/qubes-gui-protocol.h` (tree `r43`, chunk `Q43-D-0002`, single `<header-defs>` block) were audited line by line and traced into all `r43` consumers (`qubes-gui-daemon/gui-daemon/xside.h`, `qubes-gui-daemon/gui-daemon/xside.c`, `qubes-gui-daemon/include/shm-args.h`, `qubes-gui-daemon/shmoverride/shmoverride.c`, `qubes-gui-daemon/gui-common/double-buffer.c`, `qubes-gui-daemon/gui-common/txrx-vchan.c`), as well as diffed against `r44`.

Why each bug-class sweep came back clean:
- **C memory & integer safety (a):** All size and count macros (`MAX_WINDOW_MEM`, `NUM_PAGES`, `MAX_MFN_COUNT`, `SHM_CMD_NUM_PAGES`, `MAX_GRANT_REFS_COUNT`, `QUBES_MAX_MSG_WINDOW_DUMP_LEN`) evaluate without overflow on compile-time constants (`MAX_WINDOW_MEM = 402653184 < INT32_MAX`, `MAX_GRANT_REFS_COUNT = 98304 < INT32_MAX / 4096`), and `NUM_PAGES(x)` is never called on untrusted runtime input in `r43` or `r44`. Compiler verification (`gcc -Wall -Wextra -Wpedantic -O2`) confirmed all 23 wire structs use fixed-width types and have zero internal or trailing padding (`pad == 0`).
- **Shared memory & double-fetch (b):** `MAX_MFN_COUNT`, `MAX_GRANT_REFS_COUNT`, `struct shm_cmd`, `struct msg_window_dump_hdr`, and `struct msg_window_dump_grant_refs` align with `SHM_ARGS_SIZE` (`397312 >= 393240`) and consumer bounds checks in `xside.c` and `shmoverride.c`; an unaligned max-size deprecated `MSG_MFNDUMP` fails closed.
- **Path, filename & filesystem safety (c):** Pure protocol header with no filesystem paths or I/O.
- **Protocol framing & escaping (d):** `struct msg_hdr` explicitly flags `untrusted_len`, `MSG_*` enum values (123..150) have no collisions, clipboard bounds (`65000` / `256000`) and cursor bounds (`CURSOR_X11_MAX = 0x19a == 0x100 + XC_num_glyphs`) match `xside.c` checks and `double-buffer.c` limits, and fixed-size char arrays (`msg_wmname`, `msg_wmclass`) are forcibly NUL-terminated by `xside.c`.
- **Command & option injection (e):** `MSG_EXECUTE` / `struct msg_execute` is unused by `qubes-gui-daemon` and rejected if sent by a guest; no command execution exists in this header.
- **Policy, authorization & state machine (f):** Protocol version constants (`1.2`, `1.4`, `1.5`, `1.7`, `1.8`) and `WINDOW_FLAG_*` bitmasks are consistent and monotonic; agent version downgrade cannot weaken length or clipboard bounds.
- **Network & firewall (g):** No network or firewall surface in this header.
- **Error paths & resource exhaustion (h):** Upper-bound constants cap per-window shared memory (`384 MiB`, `98304` grant refs) and clipboard payload size (`256000` bytes).
- **Historical QSB & duplicate check (i):** Checked `history.tsv` and `ref/tracker`; all prior GUI QSBs and advisories reside in daemon/agent/WM code rather than `qubes-gui-protocol.h`, and `r44`'s only code delta is adding protocol 1.9 (`MSG_CLIPBOARD_DATA_IMAGE`).

Non-security header hygiene notes (not leads, no cross-boundary security impact):
1. `qubes-gui-protocol.h:61-63` defines `#define __attribute__(x)` under `_WIN32` (existing `// TODO` comment; never active on Linux dom0/GuiVM).
2. `qubes-gui-protocol.h:327` uses GNU zero-length array `uint32_t refs[0]` (triggers `-Wpedantic`; `xside.c:3917` relies on `sizeof == 0`).
3. `qubes-gui-protocol.h:113` casts to `size_t` in `MAX_WINDOW_MEM` without `#include <stddef.h>` (relies on callers including `<stddef.h>` or `<stdlib.h>` first).
4. `qubes-gui-protocol.h:127` omits `__attribute__((may_alias))` on `struct msg_hdr` (no pointer casts to `struct msg_hdr *` exist in `r43/qubes-gui-daemon`).
