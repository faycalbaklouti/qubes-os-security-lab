# Bug-Class Checklist: Chunk Q44-G-0014 (`qubes-gui-daemon/gui-daemon/xside.h:1-373`)

Scope reviewed: all 373 lines of `qubes-gui-daemon/gui-daemon/xside.h` in `r44`, compared against `r43` (`xside.h:1-360`), with cross-file caller/validation tracing into `gui-daemon/xside.c`, `gui-daemon/trayicon.c`, `include/util.h`, `shmoverride/shmoverride.c`, `qubes-gui-common/include/qubes-gui-protocol.h`, `common/90-default-gui-daemon.policy`, and `qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py`.

## a. C memory & integer safety
- **Checked locations**: `xside.h:121-145` (`struct windowdata`), `xside.h:149-167` (`struct extra_prop`, `struct ebuf_entry`, `union ebuf_rand`), `xside.h:172-286` (`struct _global_handles`), `xside.h:288-315` (`ASSERT_HEIGHT_UNSIGNED`, `ASSERT_WIDTH_UNSIGNED`, `ASSERT_HEIGHT`, `ASSERT_WIDTH`), `xside.h:317-347` (`put_shm_image`), `xside.h:352-371` (`struct clipboard_metadata`, `QUBES_NO_SHM_SEGMENT`).
- **Analysis**:
  - `ASSERT_*` macros evaluate their argument once (`__typeof__(h) _h = (h)`), wrap in `do { ... } while (0)`, enforce unsignedness at compile time on `ASSERT_*_UNSIGNED` via `static_assert`, and poison `_w`/`_h` (`xside.h:315`) to prevent macro-argument variable capture. `gui-daemon/Makefile` builds without `-DNDEBUG`, keeping assertions active, and all caller-side bounds checks execute before the assertions.
  - `put_shm_image` (`xside.h:317-347`) casts `vm_window->image_width` and `vm_window->image_height` (`int`) to `uint16_t`, and accepts `uint16_t src_x, src_y, w, h` and `int16_t dst_x, dst_y`. `MAX_WINDOW_WIDTH` (16384) and `MAX_WINDOW_HEIGHT` (6144) fit strictly inside both `int16_t` (max 32767) and `uint16_t` (max 65535), and `16384 * 6144 * 4 = 402,653,184 < INT_MAX`.
  - All four call sites (`xside.c:2780`, `xside.c:2784`, `trayicon.c:83`, `trayicon.c:252`) guarantee `1 <= w`, `1 <= h`, `0 <= src_x`, `0 <= src_y`, `src_x + w <= image_width`, `src_y + h <= image_height`, and `0 <= dst_x <= 16384`, `0 <= dst_y <= 6144`. In the `g->screen_window` branch (`xside.c:2728-2789`), if `vm_window->x > g->screen_window->image_width` makes `x` negative at `xside.c:2750`, `w` is clamped to `0` at `xside.c:2759` and `if (w > 0 && h > 0)` at `xside.c:2770` prevents calling `put_shm_image`.
  - Every `xcb_shm_put_image` argument in `xside.h:330-345` matches `/usr/include/xcb/shm.h:504-519` in type, order, and semantics (`depth=24`, `XCB_IMAGE_FORMAT_Z_PIXMAP`, `send_event=0`, `offset=0`).
  - No structs in `xside.h` are serialized directly over vchan or IPC, so struct alignment padding cannot leak dom0/GuiVM stack or heap bytes across domains.
  - `vmname[32]` (`xside.h:216,353`) matches Qubes' 31-character domain-name limit (`xside.c:1686`); `clipboard_image_buffer_size` (`xside.h:257`, `unsigned int`) easily holds `MAX_CLIPBOARD_IMAGE_BUFFER_SIZE` (67,108,864).
- **Result**: Clean.

## b. Shared memory & double-fetch
- **Checked locations**: `xside.h:136-138` (`shmseg`, `image_height`, `image_width`), `xside.h:209-212` (`shm_args`, `cmd_shmid`, `inter_appviewer_lock_fd`), `xside.h:317-347` (`put_shm_image`), `xside.h:371` (`QUBES_NO_SHM_SEGMENT`), traced to `xside.c:3963-4267` and `shmoverride/shmoverride.c:96-206,423-456`.
- **Analysis**:
  - `shmseg` is initialized to `QUBES_NO_SHM_SEGMENT` (`xside.c:3260`), reset on detach (`xside.c:3970`) and on failed `xcb_shm_attach_fd` (`xside.c:4051`), checked against `xcb_generate_id` exhaustion (`xside.c:3984`), and verified `!= QUBES_NO_SHM_SEGMENT` before every `put_shm_image` call (`xside.c:2779,2781`, `trayicon.c:51,238`).
  - `shmoverride.so` maps guest MFN/grant pages `PROT_READ` (`shmoverride.c:105,121`) with size `>= image_width * image_height * 4` verified before attach (`xside.c:4153-4154,4255-4257`). `xcb_shm_put_image` copies raw pixel bytes into a local X11 drawable; concurrent guest writes to granted pages cannot cause OOB access or control-flow corruption in Xorg or `qubes-guid`.
  - Xlib/XCB mixing (`XCreatePixmap` -> `put_shm_image` -> `XGetImage` in `trayicon.c:78-89,247-257`) shares the same `xcb_connection_t` (`XGetXCBConnection` at `xside.c:685`), where libX11's `xcb_take_socket`/`return_socket` protocol flushes queued requests across Xlib/XCB boundaries in order.
- **Result**: Clean.

## c. Path, filename & filesystem safety
- **Checked locations**: `xside.h:25-37` (`GUID_CONFIG_FILE`, `GUID_CONFIG_DIR`, `QUBES_CLIPBOARD_FILENAME`, `QUBES_CLIPBOARD_IMAGE_FILENAME`, `QREXEC_CLIENT*`, `QVM_KILL_PATH`, `KDIALOG_PATH`, `ZENITY_PATH`, `QUBES_RELEASE`), `xside.h:97` (`QUBES_POLICY_EVAL_SIMPLE_SOCKET`), `xside.h:242` (`config_path[64]`).
- **Analysis**:
  - All helper executable and socket/state paths are fixed absolute paths under `/usr/bin/`, `/usr/lib/qubes/`, `/etc/qubes/`, `/etc/qubes-rpc/`, and `/var/run/qubes/`. No relative paths or world-writable `/tmp` paths are defined in `xside.h`.
  - `QUBES_POLICY_EVAL_SIMPLE_SOCKET` length is compile-time verified against `struct sockaddr_un.sun_path` (`xside.c:1664-1666`).
  - `QUBES_CLIPBOARD_IMAGE_FILENAME` (`"/var/run/qubes/qubes-clipboard.bin.image"`, added in `r44`) resides in `/var/run/qubes/` alongside the existing text clipboard file and is accessed under `inter_appviewer_lock` with `umask(0007)` (`xside.c:1532-1583`).
- **Result**: Clean.

## d. Protocol framing & escaping
- **Checked locations**: `xside.h:41-54` (`QUBES_POLICY_ACCESS_*`, `QREXEC_COMMAND_PREFIX`, `QUBES_SERVICE_*`), `xside.h:97-101` (`QREXEC_PRELUDE_CLIPBOARD_PASTE_{TEXT,IMAGE}`, `QREXEC_EVAL_GUI_CLIPBOARD_PASTE_{TEXT,IMAGE}`), `xside.h:352-369` (`struct clipboard_metadata`).
- **Analysis**:
  - `QUBES_POLICY_ACCESS_ALLOWED_LEN` and `QUBES_POLICY_ACCESS_DENIED_LEN` use `(sizeof ... - 1)` properly parenthesized and include the trailing `\n`, matching `qrexec_policy_daemon.py:271`.
  - The new `r44` clipboard policy strings (`QREXEC_PRELUDE_CLIPBOARD_PASTE_{TEXT,IMAGE}` and `QREXEC_EVAL_GUI_CLIPBOARD_PASTE_{TEXT,IMAGE}`) pass `qubes.ClipboardPaste+text` and `qubes.ClipboardPaste+image` as the service argument to `policy.EvalSimple` / `policy.EvalGUI`. Verified in `qrexec_policy_daemon.py:168` that `_extract_qrexec_parameters` uses `split(b"+", 1)`, preserving the `+text`/`+image` suffix, and `90-default-gui-daemon.policy:9-10` uses `*` to match both. `xside.c:1653-1654` uses `sizeof(...)` (including the trailing NUL) as required by the `policy.EvalSimple` wire format.
  - `struct clipboard_metadata` holds fixed-size `vmname[32]` and numeric/boolean fields written by `save_clipboard_metadata` (`xside.c:861-895`); no untrusted string fields exist in the struct.
- **Result**: Clean.

## e. Command & option injection (Shell/C/Python)
- **Checked locations**: `xside.h:31-36` (`QREXEC_CLIENT*`, `QVM_KILL_PATH`, `KDIALOG_PATH`, `ZENITY_PATH`), `xside.h:98-101` (`QREXEC_EVAL_GUI_CLIPBOARD_PASTE_*`).
- **Analysis**:
  - Header defines constant executable paths and service strings only; no shell commands, format strings, or dynamic command builders exist in `xside.h`. Callers invoke `execl` directly with fixed argument vectors and `--` separators (`xside.c:1248,1607`).
- **Result**: Clean.

## f. Policy, authorization & state machine
- **Checked locations**: `xside.h:41-54`, `xside.h:56-70` (`BORDER_WIDTH`, `MAX_OVERRIDE_REDIRECT_PERCENTAGE`, `SPECIAL_KEYS_MASK`, `FULLSCREEN_WINDOW_ID`), `xside.h:97-118`, `xside.h:125-145` (`is_mapped`, `map_request_pending`, `map_request_serial`, `is_docked`, `override_redirect`, `flags_set`), `xside.h:247-278` (`allow_fullscreen`, `override_redirect_protection`, `disable_override_redirect`, `in_dom0`, `permit_subwindows`).
- **Analysis**:
  - `QUBES_POLICY_ACCESS_ALLOWED`/`DENIED` and `QREXEC_PRELUDE_CLIPBOARD_PASTE_*` / `QREXEC_EVAL_GUI_CLIPBOARD_PASTE_*` enforce distinct `+text` vs `+image` policy evaluation and fail closed on mismatch (`xside.c:1716-1727`).
  - `SPECIAL_KEYS_MASK` (`xside.h:67`) masks out `Mod2Mask` (NumLock) and `LockMask` (CapsLock) while preserving `Mod1|Mod3|Mod4|Shift|Control`, matching secure clipboard hotkey checks (`xside.c:1816,1838`).
  - `map_request_pending` and `map_request_serial` (`xside.h:129-130`) support the QSB-132 / PR #193 managed-window override-redirect invariant.
- **Result**: Clean.

## g. Network & firewall
- **Checked locations**: Entire `xside.h:1-373`.
- **Analysis**: Not applicable to this file; `xside.h` contains only X11/XCB GUI daemon definitions, local UNIX socket paths, and inter-VM clipboard/SHM metadata, with no network sockets, packet parsing, or firewall/nftables rules.
- **Result**: Clean (no network/firewall surface).

## h. Error paths & resource exhaustion
- **Checked locations**: `xside.h:61-64` (`MAKE_X11_ERRORS_FATAL`), `xside.h:317-347` (`put_shm_image`), `include/util.h:10-18` (`check_xcb_void`).
- **Analysis**:
  - `put_shm_image` wraps `xcb_shm_put_image` in `check_xcb_void`, terminating cleanly on XCB transport failure (`cookie.sequence == 0`), and allocates no heap memory, FDs, or X11 resources of its own.
  - Note on external caller (outside chunk `Q44-G-0014`): `trayicon.c:78-87` (`fill_tray_bg_and_update`) and `trayicon.c:247-256` (`tint_tray_and_update`, chunk `Q44-G-0006`) create a temporary Xorg `Pixmap` sized to full `vm_window->image_width x vm_window->image_height` and pass the entire image rectangle to `put_shm_image` rather than only `(x, y, w, h)`. That behavior originates in `trayicon.c`; `put_shm_image` itself already supports sub-rectangle coordinates cleanly.
- **Result**: Clean in `xside.h`.

## i. Historical QSB & duplicate check
- **Checked locations**: `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/tracker/`, and `diff -u` of `r43` vs `r44` `qubes-gui-daemon/gui-daemon/xside.h`.
- **Analysis**:
  - Reviewed all `qubes-gui-daemon` QSBs in `history.tsv` (`QSB-001`, `QSB-010`, `QSB-011`, `QSB-013`, `QSB-026`, `QSB-034`, `QSB-039`, `QSB-072`, `QSB-073`, `QSB-127`, `QSB-128`, `QSB-132`) and prior tracker advisories/PRs (`ADV:02-HIGH`, `ADV:04-MEDIUM`, `ADV:08-MEDIUM`, `ADV:23-MEDIUM`, `ADV:27-LOW`, `ADV:43-LOW`, `ADV:47-MEDIUM`, `ADV:90-MEDIUM`, `ADV:91-MEDIUM`, `qubes-gui-daemon#190`–`#201`).
  - `QSB-128` (`ADV:02-HIGH`) referenced `put_shm_image` only as the blit helper reached when `do_shm_update` skipped border redrawing (`xside.c`, fixed); `QSB-132` (`qubes-gui-daemon#193`) added `map_request_pending` and `map_request_serial` (`xside.h:129-130`), both present in `r44`.
  - The `r43` -> `r44` delta in `xside.h` (+13 lines) adds only the clipboard image filename, policy prelude/eval strings, `enum clipboard_data_type`, `clipboard_image_buffer_size`, and `clipboard_metadata` image fields; all were verified against `xside.c` and `qrexec_policy_daemon.py` with no regressions or sibling variants found.
  - Ran `qubesidx.py similar r44:put_shm_image` and `qubesidx.py query "xcb_shm_put_image shared memory image dimensions clamp"` — confirmed no unreviewed siblings or caller bypasses of `put_shm_image`.
- **Result**: Clean.
