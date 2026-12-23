# Bug-Class Sweep Checklist: Q43-D-0002 (`r43`)

Target: `qubes-gui-common/include/qubes-gui-protocol.h:1-330` (330 lines, 1 block `<header-defs>`, class `R43D`).

Comparison vs `r44`: `r43` ends at protocol 1.8 (`QUBES_GUID_PROTOCOL_VERSION = 0x00010008`). `r44` adds protocol 1.9 (`MSG_CLIPBOARD_DATA_IMAGE`, `struct msg_clipboard_image`, `MAX_CLIPBOARD_IMAGE_*`, `QUBES_GUID_MIN_CLIPBOARD_IMAGE`).

## a. C memory & integer safety
- Checked all arithmetic macros in `qubes-gui-protocol.h:68-123`:
  - `QUBES_GUID_PROTOCOL_VERSION` (line 72): `(1 << 16 | 8)` = `0x00010008`, fully parenthesized.
  - `MAX_WINDOW_WIDTH` (line 102, `16384`) and `MAX_WINDOW_HEIGHT` (line 103, `6144`): both fit in `int16_t` and `uint16_t` for X11/XCB coordinates and dimensions.
  - `MAX_WINDOW_MEM` (line 113): `((size_t)(6144 * 16384 * (32 / 8)))` = `402,653,184` (`0x18000000` < `INT32_MAX`, no 32-bit signed overflow prior to `(size_t)` cast). Hygiene note only: header does not `#include <stddef.h>` for `size_t`, relying on consumers to include it first.
  - `NUM_PAGES(x)` (line 114): `(((x)+4095)>>12)` evaluates `x` once and parenthesizes `(x)`. While `x + 4095` would wrap on a `uint32_t` near `UINT32_MAX`, grep across `r43` and `r44` confirms `NUM_PAGES` is invoked exclusively on compile-time constants (`qubes-gui-protocol.h:116,117,121` and `qubes-gui-daemon/include/shm-args.h:32`), never on untrusted runtime input.
  - `SIZEOF_SHARED_MFN` (line 112, `4`), `MAX_MFN_COUNT` (line 116, `98304`), `SHM_CMD_NUM_PAGES` (line 117, `97`), `MSG_WINDOW_DUMP_HDR_LEN` (line 119, `16`), `MAX_GRANT_REFS_COUNT` (line 121, `98304`), `SIZEOF_GRANT_REF` (line 122, `4`), `QUBES_MAX_MSG_WINDOW_DUMP_LEN` (line 123, `393244`): all overflow-free `size_t` values verified by `gcc -O2` test program and matching `static_assert(MAX_GRANT_REFS_COUNT < INT32_MAX / 4096)` in `xside.c:3921`.
- Checked all 23 wire structs (`qubes-gui-protocol.h:127-328`) for internal/trailing padding, alignment, and fixed-width ABI safety using `gcc -Wall -Wextra -Wpedantic -O2`:
  - Every struct uses only `uint32_t`, `int32_t`, or `char[N]` (zero `long`, `size_t`, pointer, or `enum` members).
  - Every struct has `pad == 0` (`sizeof(struct) == sum of field sizes`), preventing uninitialized struct-padding bytes from leaking across domains in `write_struct`/`write_message`.
  - Coordinate fields (`x`, `y`) are `int32_t`; dimensions, counts, flags, lengths, and IDs are `uint32_t`.
  - Fixed char buffers (`msg_execute.cmd[255]` line 244, `msg_wmname.data[128]` line 265, `msg_keymap_notify.keys[32]` line 269, `msg_wmclass.{res_class,res_name}[64]` lines 305-306) are checked by consumers (`xside.c:3227,3277,3279` force NUL termination at the last byte before string use).
  - Non-security portability notes: `struct msg_window_dump_grant_refs` uses GNU zero-length array `uint32_t refs[0]` (line 327; `xside.c:3917` asserts `sizeof == 0`), `struct msg_hdr` (lines 127-136) lacks `__attribute__((may_alias))` (no pointer casts to `struct msg_hdr *` exist in `r43/qubes-gui-daemon`), and lines 61-63 `#define __attribute__(x)` under `_WIN32` (never active on Linux dom0/GuiVM).
- Result: Clean.

## b. Shared memory & double-fetch
- Checked `struct shm_cmd` (lines 293-302), `struct msg_window_dump_hdr` (lines 310-315), `struct msg_window_dump_grant_refs` (lines 326-328), `MAX_MFN_COUNT` (line 116), `MAX_GRANT_REFS_COUNT` (line 121), `SHM_CMD_NUM_PAGES` (line 117), and `QUBES_MAX_MSG_WINDOW_DUMP_LEN` (line 123).
- Traced consumers in `qubes-gui-daemon/include/shm-args.h:30-33`, `qubes-gui-daemon/shmoverride/shmoverride.c:125-139,190-204`, and `qubes-gui-daemon/gui-daemon/xside.c:3719-4013`:
  - `SHM_ARGS_MFNS_MAX_LEN` = `393232` and `SHM_ARGS_GRANT_REFS_MAX_LEN` = `393240`; `SHM_ARGS_SIZE` = `97 * 4096 = 397312` holds the maximum header + array cleanly without truncation.
  - `handle_window_dump_body_grant_refs` (`xside.c:3924`) and `shm_segsz_grant_refs` (`shmoverride.c:136`) both enforce `count <= MAX_GRANT_REFS_COUNT`.
  - `handle_mfndump` (`xside.c:3865-3905`) enforces `num_mfn <= MAX_MFN_COUNT`, `off < 4096`, `width <= MAX_WINDOW_WIDTH`, `height <= MAX_WINDOW_HEIGHT`, and `num_mfn * 4096 >= width * height * 4 + off`. A deprecated `MSG_MFNDUMP` for a maximum-size `16384x6144` window with non-zero `off` requires `MAX_MFN_COUNT + 1` MFNs and is rejected (fails closed, no OOB or wrap).
  - No shared-memory double-fetch defect originates in `qubes-gui-protocol.h`.
- Result: Clean.

## c. Path, filename & filesystem safety
- Inspected all 330 lines of `qubes-gui-protocol.h`: pure C wire-protocol header with no file paths, path macros, or filesystem operations.
- Result: Clean (no filesystem surface in chunk).

## d. Protocol framing & escaping
- Checked `struct msg_hdr` (lines 127-136): `untrusted_len` is explicitly named and documented (`NEVER trust this field!`); `xside.c:3810-3832,4059-4121` enforces exact payload lengths via `CHECK_LEN` (fatal for protocol >= 1.6, clamped to `sizeof(struct)` for < 1.6) and minimum/maximum bounds on variable-length `MSG_CLIPBOARD_DATA`, `MSG_MFNDUMP`, and `MSG_WINDOW_DUMP`.
- Checked `MSG_MIN`..`MSG_MAX` enum (lines 137-168): contiguous values 123..150, zero duplicates, all daemon-to-agent-only types rejected in `xside.c:4119-4120`.
- Checked clipboard limits (lines 90-100): `MAX_CLIPBOARD_SIZE` (`65000`, < 1.8), `MAX_CLIPBOARD_BUFFER_SIZE` (`256000`, >= 1.8, +1 sentinel byte allowed by `xside.c:1276`), `MIN_CLIPBOARD_BUFFER_SIZE` (`256`), `DEFAULT_CLIPBOARD_BUFFER_SIZE` (`64000`). All stay well under `BUFFER_SIZE_MAX` (`10000000`) in `gui-common/double-buffer.c:28`.
- Checked cursor bounds (lines 105-108): `CURSOR_DEFAULT` (`0`), `CURSOR_X11` (`0x100`), `CURSOR_X11_MAX` (`0x19a` == `0x100 + XC_num_glyphs` where `XC_num_glyphs == 154`), asserted at compile time (`xside.c:1540`) and validated at runtime (`xside.c:1551-1557`), with odd slots initialized to `None` (`xside.c:765`).
- Checked fixed-size string messages (`msg_wmname.data[128]`, `msg_wmclass.{res_class,res_name}[64]`): NUL-terminated and sanitized by `xside.c:3227-3241,3277-3282`.
- Result: Clean.

## e. Command & option injection
- Checked `MSG_EXECUTE` (line 154) and `struct msg_execute { char cmd[255]; }` (lines 243-245): documented `Daemon -> Agent` only; verified via grep across `r43/qubes-gui-daemon` that `MSG_EXECUTE` is never sent and is rejected by `xside.c:4119-4120` if sent by an untrusted guest.
- No shell, exec, or option-parsing code exists in `qubes-gui-protocol.h`.
- Result: Clean.

## f. Policy, authorization & state machine
- Checked protocol version negotiation constants (`QUBES_GUID_PROTOCOL_VERSION` 1.8, `QUBES_GUID_MIN_CLIPBOARD_DATA_LEN_IN_LEN` 1.2, `QUBES_GUID_MIN_BIDIRECTIONAL_NEGOTIATION_VERSION` 1.4, `QUBES_GUID_MIN_BIDIRECTIONAL_MSG_DESTROY` 1.5, `QUBES_GUID_MIN_MSG_WINDOW_DUMP_ACK` 1.7, `QUBES_GUID_MIN_CLIPBOARD_4X` 1.8; lines 68-88) against `xside.c:74-81,1272,1653,3098,3787,3818,4081,4179,4194-4207`:
  - Version constants are monotonic and consistent; agent-selected protocol downgrade to `< 1.8` or `< 1.6` cannot bypass length checks (`CHECK_LEN` still overwrites `untrusted_len` with `_expected` and reads exact struct sizes; `handle_mfndump` reads `sizeof(struct shm_cmd)` unconditionally and checks `num_mfn <= MAX_MFN_COUNT`; `< 1.8` enforces stricter `MAX_CLIPBOARD_SIZE`).
- Checked `WINDOW_FLAG_FULLSCREEN` (`1<<0`), `WINDOW_FLAG_DEMANDS_ATTENTION` (`1<<1`), `WINDOW_FLAG_MINIMIZE` (`1<<2`) (lines 288-290): distinct bitmasks, explicitly masked in `xside.c:3381-3387`.
- Checked `override_redirect` wire fields (`msg_map_info`, `msg_create`, `msg_configure`): protocol header only carries the field; policy/border enforcement lives in `xside.c`.
- Result: Clean.

## g. Network & firewall
- Inspected all 330 lines of `qubes-gui-protocol.h`: no network sockets, interfaces, IP/DNS handling, or firewall rules exist in this header.
- Result: Clean (no network/firewall surface in chunk).

## h. Error paths & resource exhaustion
- Checked upper-bound constants intended to prevent guest-triggered dom0/GuiVM resource exhaustion:
  - Window framebuffer cap: `MAX_WINDOW_WIDTH * MAX_WINDOW_HEIGHT * 4` = `384 MiB` (`98304` pages), `QUBES_MAX_MSG_WINDOW_DUMP_LEN` = `393,244` bytes.
  - Clipboard cap: `MAX_CLIPBOARD_BUFFER_SIZE` = `256,000` bytes (default `64,000`, legacy `65,000`).
- No error-handling code or resource allocation lives in `qubes-gui-protocol.h`.
- Result: Clean.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `qubes-gui-common`, `qubes-gui-protocol.h`, `qubes-gui-daemon`, `xside`, `shm_cmd`, `window_dump`, `clipboard`, and `cursor`:
  - Prior QSBs (`QSB-010`, `QSB-011`, `QSB-013`, `QSB-026`, `QSB-034`, `QSB-072`, `QSB-073`, `QSB-127`, `QSB-128`, `QSB-132`) and tracker advisories (`ADV:02`, `ADV:04`, `ADV:08`, `ADV:09`, `ADV:23`, `ADV:27`, `ADV:29`, `ADV:30`, `ADV:43`, `ADV:47`, `ADV:54`, `ADV:90`, `ADV:91`) target daemon/agent/WM implementations (`xside.c`, `vmside.c`, `shmoverride.c`, `double-buffer.c`, `mirage-qubes`), not defects in `qubes-gui-protocol.h`.
  - Specifically verified `ADV:23` (`map_info.transient_for` 4-byte stack leak in `xside.c:2586`): caused by an uninitialized explicit `uint32_t transient_for` field in `xside.c`, not hidden padding in `struct msg_map_info`.
  - Verified open PR `QubesOS/qubes-gui-daemon#190` (`BUFFER_SIZE_MAX` for clipboard images) applies to `r44`'s protocol 1.9 (`MSG_CLIPBOARD_DATA_IMAGE`), which is absent in `r43`.
  - No incomplete QSB fixes or sibling variants found in `qubes-gui-protocol.h:1-330`.
- Result: Clean.
