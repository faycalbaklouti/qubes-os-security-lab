# Bug-Class Audit Checklist: Q44-G-0003

Chunk scope:
- `qubes-gui-common/include/qubes-gui-protocol.h:1-355` (`<header-defs>`)
- `qubes-gui-common/include/qubes-xorg-tray-defs.h:1-43` (`<header-defs>`)
- Tree: `r44` (compared against `r43`)

## a. C memory & integer safety
- **Checked**:
  - Struct layouts, sizes, alignment, and implicit internal/trailing padding across all 24 wire-protocol structs in `qubes-gui-common/include/qubes-gui-protocol.h:142-353`, compiled and verified with `gcc -Wall -Wextra -Wpedantic -Wconversion`.
  - All numeric/size macros: `QUBES_GUID_PROTOCOL_VERSION` (line 72), `MAX_CLIPBOARD_SIZE` / `MAX_CLIPBOARD_BUFFER_SIZE` / `MIN_CLIPBOARD_BUFFER_SIZE` / `DEFAULT_CLIPBOARD_BUFFER_SIZE` (lines 95-105), `MAX_CLIPBOARD_IMAGE_WIDTH` / `MAX_CLIPBOARD_IMAGE_HEIGHT` / `MAX_CLIPBOARD_IMAGE_BUFFER_SIZE` / `MIN_CLIPBOARD_IMAGE_BUFFER_SIZE` / `DEFAULT_CLIPBOARD_IMAGE_BUFFER_SIZE` (lines 112-116), `MAX_WINDOW_WIDTH` / `MAX_WINDOW_HEIGHT` (lines 118-119), `CURSOR_DEFAULT` / `CURSOR_X11` / `CURSOR_X11_MAX` (lines 121-123), `DUMMY_DRV_FB_BPP`, `SIZEOF_SHARED_MFN`, `MAX_WINDOW_MEM`, `NUM_PAGES(x)`, `MAX_MFN_COUNT`, `SHM_CMD_NUM_PAGES`, `MSG_WINDOW_DUMP_HDR_LEN`, `MAX_GRANT_REFS_COUNT`, `SIZEOF_GRANT_REF`, `QUBES_MAX_MSG_WINDOW_DUMP_LEN` (lines 127-139), `WINDOW_FLAG_*` (lines 302-304), and all 12 macros in `qubes-xorg-tray-defs.h:27-40`.
  - Fixed-size string buffers (`msg_execute.cmd[255]` line 261, `msg_wmname.data[128]` line 281, `msg_keymap_notify.keys[32]` line 285, `msg_wmclass.res_class[64]` / `res_name[64]` lines 319-320) and consumers (`xside.c:3481, 3531, 3533`).
  - `_WIN32` `#define __attribute__(x)` macro (lines 62-65), `__attribute__((may_alias))` coverage, and GCC zero-length array `uint32_t refs[0]` (line 352).
- **Found**:
  - Zero implicit padding bytes in all 24 structs (every struct contains only 32-bit fixed-width `uint32_t`/`int32_t` fields or `char[]` arrays), so serializing initialized wire structs cannot leak hidden padding bytes across domains.
  - All constant expressions evaluate without overflow or truncation (`MAX_CLIPBOARD_IMAGE_BUFFER_SIZE = 67108864`, `MAX_WINDOW_MEM = 402653184`, `MAX_MFN_COUNT = MAX_GRANT_REFS_COUNT = 98304`, `SHM_CMD_NUM_PAGES = 97`, `QUBES_MAX_MSG_WINDOW_DUMP_LEN = 393244`).
  - `xside.c:4175` static-asserts `MAX_GRANT_REFS_COUNT < INT32_MAX / 4096`; `xside.c:1767` static-asserts `CURSOR_X11_MAX == CURSOR_X11 + XC_num_glyphs`; `xside.c:4171` static-asserts `sizeof(struct msg_window_dump_grant_refs) == 0`.
  - `xside.c:3481, 3531, 3533` explicitly NUL-terminate `msg_wmname.data` and `msg_wmclass.res_class`/`res_name` before string operations.
  - Non-security C hygiene observations (not leads):
    - `MAX_WINDOW_MEM` (`qubes-gui-protocol.h:129`) performs `MAX_WINDOW_HEIGHT*MAX_WINDOW_WIDTH*(DUMMY_DRV_FB_BPP/8)` in signed `int` before casting to `size_t` (currently `402,653,184 < INT_MAX`, no overflow).
    - `NUM_PAGES(x)` (`qubes-gui-protocol.h:130`, `(((x)+4095)>>12)`) would wrap on `uint32_t >= 0xFFFFF001` or arithmetic-shift on negative `int`, but in `r44` it is only called with compile-time constants (`qubes-gui-protocol.h:132,133,137`, `qubes-gui-daemon/include/shm-args.h:32`).
    - `#ifdef _WIN32 #define __attribute__(x)` (`qubes-gui-protocol.h:62-65`) is inactive on Linux dom0/GuiVM/guests; only a Windows/MinGW portability quirk.
    - `uint32_t refs[0]` (`qubes-gui-protocol.h:352`) emits `-Wpedantic` warning (`ISO C forbids zero-size array`), required by `static_assert(sizeof(struct msg_window_dump_grant_refs) == 0)` in `xside.c:4171`.
  - No security leads in chunk `Q44-G-0003`.

## b. Shared memory & double-fetch
- **Checked**:
  - SHM/MFN/grant-ref protocol definitions in `qubes-gui-protocol.h:126-139, 306-316, 323-330, 347-353` (`struct shm_cmd`, `struct msg_window_dump_hdr`, `WINDOW_DUMP_TYPE_GRANT_REFS`, `struct msg_window_dump_grant_refs`, `MAX_MFN_COUNT`, `MAX_GRANT_REFS_COUNT`, `SHM_CMD_NUM_PAGES`, `QUBES_MAX_MSG_WINDOW_DUMP_LEN`).
  - Downstream shared-memory header and consumer checks in `qubes-gui-daemon/include/shm-args.h:30-56`, `qubes-gui-daemon/shmoverride/shmoverride.c:91-139, 194-209`, and `qubes-gui-daemon/gui-daemon/xside.c:4092-4267`.
- **Found**:
  - These headers define only immutable compile-time constants and wire layouts read once from vchan into local daemon structures (`read_struct`/`read_data`); no shared-memory rings or guest-writable memory are dereferenced by header code.
  - `SHM_ARGS_MFNS_MAX_LEN` (393232 B) and `SHM_ARGS_GRANT_REFS_MAX_LEN` (393240 B) derived from `MAX_MFN_COUNT`/`MAX_GRANT_REFS_COUNT` fit inside `SHM_ARGS_SIZE = SHM_ARGS_NUM_PAGES * 4096 = 397312` B (`shm-args.h:30-33`).
  - `handle_mfndump` (`xside.c:4119-4159`) and `handle_window_dump_body_grant_refs` (`xside.c:4178-4201`) validate bounds before mapping; `shmoverride.c:128,136` re-check `count <= MAX_MFN_COUNT` / `MAX_GRANT_REFS_COUNT`.
  - No security leads in chunk `Q44-G-0003`.

## c. Path, filename & filesystem safety
- **Checked**:
  - All lines of `qubes-gui-protocol.h:1-355` and `qubes-xorg-tray-defs.h:1-43`.
- **Found**:
  - Neither header defines any filesystem paths, filenames, temp files, or file operations. Not applicable / clean.

## d. Protocol framing & escaping
- **Checked**:
  - `struct msg_hdr` (`qubes-gui-protocol.h:142-150`), including explicit `untrusted_len` warning comment and consumer dispatch (`xside.c:4277-4380`, `CHECK_LEN` at `xside.c:4080-4086`).
  - Message enum values (`MSG_MIN=123` through `MSG_CLIPBOARD_DATA_IMAGE=150`, `MSG_MAX=151`, lines 151-182) for collisions, gaps, or signedness issues.
  - `r44` protocol 1.9 framing: `MSG_CLIPBOARD_DATA_IMAGE`, `QUBES_GUID_MIN_CLIPBOARD_IMAGE` (`0x00010009`), `struct msg_clipboard_image` (`width`, `height`, `pixels[]`, lines 339-345), and consumers (`xside.c:1457-1586, 1874-1894`).
  - Protocol 1.8 clipboard framing (`MAX_CLIPBOARD_BUFFER_SIZE=256000` + 1-byte oversize sentinel in `xside.c:1357`) vs 1.9 image framing (`untrusted_len - sizeof(struct msg_clipboard_image) <= MAX_CLIPBOARD_IMAGE_BUFFER_SIZE` and exact `width * height * 4 == untrusted_data_sz` check at `xside.c:1485-1501`).
  - `MSG_WINDOW_DUMP` framing (`MSG_WINDOW_DUMP_HDR_LEN = 16`, `QUBES_MAX_MSG_WINDOW_DUMP_LEN = 393244`).
  - X11 System Tray / XEmbed constants (`qubes-xorg-tray-defs.h:27-40`) vs freedesktop.org specification and `xside.c:2943-3003`.
- **Found**:
  - All enum values are unique and contiguous from 123 to 151.
  - Header structs have deterministic sizes on both 32-bit and 64-bit targets (`sizeof(struct msg_clipboard_image) == 8`, `sizeof(struct msg_window_dump_hdr) == 16`, `sizeof(struct msg_hdr) == 12`).
  - Out-of-chunk note (already tracked): `qubes-gui-daemon/gui-common/double-buffer.c:34` still caps `BUFFER_SIZE_MAX` at `10000000` (10 MB) while `qubes-gui-protocol.h:114-116` sets `DEFAULT_CLIPBOARD_IMAGE_BUFFER_SIZE = 33554432` (32 MiB) and `MAX_CLIPBOARD_IMAGE_BUFFER_SIZE = 67108864` (64 MiB). That mismatch is in `double-buffer.c` (outside this chunk) and is already submitted as open PR `QubesOS/qubes-gui-daemon#190`.
  - No security leads in chunk `Q44-G-0003`.

## e. Command & option injection (Shell/C/Python)
- **Checked**:
  - All lines of `qubes-gui-protocol.h:1-355` and `qubes-xorg-tray-defs.h:1-43`, specifically `MSG_EXECUTE` (line 170) and `struct msg_execute` (`char cmd[255]`, lines 260-262).
- **Found**:
  - Neither header executes commands or constructs shell strings. `MSG_EXECUTE` / `struct msg_execute` is a Daemon -> Agent legacy message definition unused in `qubes-gui-daemon` in `r44`. Clean.

## f. Policy, authorization & state machine
- **Checked**:
  - Protocol version negotiation constants (`qubes-gui-protocol.h:70-92`) and `get_protocol_version()` (`xside.c:4452-4465`).
  - Window flags (`WINDOW_FLAG_FULLSCREEN`, `WINDOW_FLAG_DEMANDS_ATTENTION`, `WINDOW_FLAG_MINIMIZE`, lines 302-304) and `override_redirect` fields in `msg_map_info`, `msg_create`, `msg_configure`.
  - Clipboard image protocol gate (`QUBES_GUID_MIN_CLIPBOARD_IMAGE`, line 92) and policy/version checks in `xside.c:1479, 1867, 1874`.
- **Found**:
  - Protocol version macros are strictly monotonic (`0x00010002` .. `0x00010009`) and match `xside.c:74-81` (`PROTOCOL_VERSION_MAJOR=1`, `PROTOCOL_VERSION_MINOR=9`).
  - Bitmasks (`WINDOW_FLAG_*` bits 0..2, `XEMBED_MAPPED` bit 0) do not overlap or shift out of bounds.
  - No policy or state-machine logic resides in these headers. Clean.

## g. Network & firewall
- **Checked**:
  - All lines of `qubes-gui-protocol.h:1-355` and `qubes-xorg-tray-defs.h:1-43`.
- **Found**:
  - Neither header involves networking, routing, or nftables/iptables rules. Not applicable / clean.

## h. Error paths & resource exhaustion
- **Checked**:
  - Upper-bound constants that govern daemon memory allocations in `qubes-gui-protocol.h:95-139`: `MAX_CLIPBOARD_BUFFER_SIZE` (256,000 B), `MAX_CLIPBOARD_IMAGE_BUFFER_SIZE` (64 MiB), `DEFAULT_CLIPBOARD_IMAGE_BUFFER_SIZE` (32 MiB), `MAX_WINDOW_WIDTH` x `MAX_WINDOW_HEIGHT` (16384x6144, `MAX_WINDOW_MEM` = 384 MiB), `MAX_MFN_COUNT` / `MAX_GRANT_REFS_COUNT` (98,304 pages -> ~384 KiB ref list).
- **Found**:
  - All upper bounds in `qubes-gui-protocol.h` are explicitly finite and prevent integer wraparound in downstream allocations (`xside.c:1485-1523, 4119-4152, 4175-4201`).
  - Headers contain no executable error paths, file descriptors, locks, or grant handles. Clean.

## i. Historical QSB & duplicate check
- **Checked**:
  - Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `qubes-gui-common`, `qubes-gui-protocol.h`, `qubes-xorg-tray-defs.h`, `qubes-gui-daemon`, `clipboard`, `window_dump`, `shmoverride`, and `tray`.
  - Compared `r44` against `r43` via `diff -u` and `/srv/lanes/qubeswave/r43-delta.tsv`:
    - `qubes-gui-protocol.h`: differs from `r43` only in the protocol 1.9 additions (`QUBES_GUID_PROTOCOL_VERSION_MINOR` 8 -> 9, `QUBES_GUID_MIN_CLIPBOARD_IMAGE`, `MAX/MIN/DEFAULT_CLIPBOARD_IMAGE_*`, `MSG_CLIPBOARD_DATA_IMAGE`, `struct msg_clipboard_image`).
    - `qubes-xorg-tray-defs.h`: byte-for-byte identical between `r43` and `r44`.
- **Found**:
  - Historical GUI QSBs (`QSB-010`, `QSB-011`, `QSB-013`, `QSB-026`, `QSB-034`, `QSB-072`, `QSB-073`, `QSB-127`, `QSB-128`, `QSB-132`) and tracker advisories (`ADV:02`, `ADV:04`, `ADV:08`, `ADV:23`, `ADV:27`, `ADV:29`, `ADV:43`, `ADV:47`, `ADV:90`, `ADV:91`) target runtime parser/WM/clipboard logic in `qubes-gui-daemon` (`xside.c`, `double-buffer.c`, `shmoverride.c`, `trayicon.c`) or agents (`vmside.c`), not defects in `qubes-gui-common` headers.
  - Related items cross-checked during consumer tracing:
    - `ADV:23` (`map_info.transient_for` uninitialized stack leak in `qubes-gui-daemon/gui-daemon/xside.c:2841-2845`): caller bug in `xside.c`, not hidden padding in `struct msg_map_info`.
    - `QubesOS/qubes-gui-daemon#190` (`BUFFER_SIZE_MAX = 10000000` in `qubes-gui-daemon/gui-common/double-buffer.c:34` vs protocol 1.9 image sizes): caller bug in `double-buffer.c`, already open upstream.
  - No unfixed QSB sibling variants or regressions exist in `qubes-gui-common/include/qubes-gui-protocol.h` or `qubes-gui-common/include/qubes-xorg-tray-defs.h`.
