# Bug-Class Sweep Checklist: Q44-G-0007 (`qubes-gui-daemon/gui-daemon/xside.c:1-895`)

Whole-chunk second pass across all 895 lines (headers/macros `xside.c:1-123` and 18 static functions `xside.c:124-895`) in `r44`, checking each required bug class.

## (a) C Memory & Integer Safety
- **Checked locations:**
  - `show_message` (`xside.c:124-146`): `char message[1024]`, `snprintf(message, sizeof message, "%s(%s): %s", ...)` (`xside.c:135`), literal `"%s\n"` format (`xside.c:130`). Bounded and NUL-terminated.
  - `ask_whether_verify_failed` (`xside.c:154-228`): `char text[1024]`, `char dontagain_param[128]`, `snprintf` bounded (`xside.c:175-185`). `cond` is always compile-time `__STRING(x)`.
  - `qubes_xcb_handler` (`xside.c:230-248`): designated-initializer `XErrorEvent err` zero-fills omitted fields (`xside.c:238-246`); caller guarantees `error != NULL` (`xside.c:4048`).
  - `parse_color` (`xside.c:297-338`): `rgb = strtoul(trimmed, &endptr, 16)` truncates `unsigned long` to `unsigned int` and accepts trailing garbage when `rgb != 0` (`xside.c:309,317`), and shifts 8-bit channels multiplied by 257 into `unsigned short` (`xside.c:322-326`). Trusted dom0 CLI/config input only (`xside.c:4815,4949,5078`).
  - `mkwindow` (`xside.c:358-461`):
    - **Non-security C type-width overread:** `XChangeProperty(..., XA_CARDINAL, 32, ..., (unsigned char *)&g->pid, 1)` (`xside.c:398-400`) and `XChangeProperty(..., XA_CARDINAL, 32, ..., (unsigned char *)&g->label_color_rgb, 1)` (`xside.c:427-429`) pass 4-byte fields (`pid_t`, `uint32_t`) to Xlib `format=32`, which reads `sizeof(long)` = 8 bytes on LP64 x86_64 (reading adjacent `g->screen` and 4-byte struct padding inside static `Ghandles ghandles`). On little-endian x86_64 `_XData32` truncates each `long` to its low 32 bits, so wire output is intact and no cross-boundary leak or crash occurs. Noted as a C hygiene bug (sibling of `parse_cmdline_prop` PR #191) with no cross-boundary security impact on Qubes OS x86_64.
    - `_QUBES_LABEL` (`xside.c:422-424`) passes `&g->label_index` (`int *`) with `format=8` (safe on little-endian; no OOB read).
    - `my_size_hints` (`xside.c:365-367`): only `.flags = PSize`, `.width`, `.height` set; libX11 zeroes the wire property buffer before reading fields selected by `.flags`.
    - `vm_window->width == 0 || vm_window->height == 0`: `handle_create` (`xside.c:3268-3269`) checks `>= 0` instead of `> 0`, so `0` reaches `XCreateWindow` (`xside.c:372-377`) and triggers `BadValue` -> `x11_error_handler` -> `exit(1)` of only the attacking VM's own `qubes-guid` (self-DoS only).
  - `update_work_area` (`xside.c:473-583`): `*scratch > max_display_width` (`1UL << 20`, `xside.c:499`) prevents overflow in `current_desktop * desktop_coordinates_size` (`xside.c:509`); all four work-area values checked `<= max_display_width` (`xside.c:544`) before narrowing to `int`.
  - `intern_global_atoms` (`xside.c:589-638`): `snprintf` return cast to `unsigned` and checked `>= sizeof(tray_sel_atom_name)` -> `abort()` (`xside.c:591-594`).
  - `qubes_get_all_atom_properties` (`xside.c:640-665`): does not validate `act_type == XA_ATOM` or `act_fmt == 32` (`xside.c:651-664`), and retry length `(10 * 4 + bytesleft + 3) / 4` can oscillate forever if property grows above 10 atoms (see bug class (h)). Not reachable by untrusted guest input.
  - `mkghandles` (`xside.c:669-798`): `gethostname(buf, sizeof(buf))` (`xside.c:674`, safe on Linux where `HOST_NAME_MAX == 64 < 256`); `malloc(sizeof(Cursor) * XC_num_glyphs)` checked (`xside.c:756-760`); `list_new()` (`xside.c:731-732`) unchecked on startup OOM; `state_list` from `qubes_get_all_atom_properties` (`xside.c:770`) not `XFree`'d (one-time startup leak).
  - `save_clipboard_metadata` (`xside.c:861-895`): uses `%d` for `unsigned int` fields `sent_size`, `buffer_size`, `data_type`, `image_width`, `image_height`, `protocol_version_xside`, `protocol_version_vmside` (`xside.c:884-890`). Verified every caller clamps `sent_size <= 256001` (text, `xside.c:1357`) or `<= 67108864` (image, `xside.c:1486`), `image_width`/`image_height <= 4096` (`xside.c:1494-1495`), `buffer_size <= 67108864` (`xside.c:4880-5049`), and `protocol_version` in `[0x10000, 0x10009]` (`xside.c:4463`), all far below `INT_MAX`.
- **Result:** No cross-boundary memory/integer security leads in lines 1-895. Two minor non-security C type-width overreads at `xside.c:398-400,427-429`.

## (b) Shared Memory & Double-Fetch
- **Checked locations:**
  - Chunk `xside.c:1-895` does not directly map or dereference Xen grant rings, vchan buffers, or `g->shm_args`.
  - `mkghandles` (`xside.c:687-690`) opens `/dev/xen` and `gntdev` with `O_DIRECTORY|O_CLOEXEC|O_NOCTTY` and `O_PATH|O_CLOEXEC|O_NOCTTY` (pinned directory FD prevents path swap races when later reopening `gntdev` at `xside.c:4004`).
  - `qubes_xcb_handler` (`xside.c:230-248`) only logs XCB errors after `inter_appviewer_lock(g, 0)` (`xside.c:4039`).
- **Result:** Clean.

## (c) Path, Filename & Filesystem Safety
- **Checked locations:**
  - `mkghandles` (`xside.c:687-690`): `/dev/xen` and `openat(..., "gntdev", O_PATH|O_CLOEXEC|O_NOCTTY)` are race-safe and close-on-exec.
  - `mkghandles` (`xside.c:740-746`): `load_png(g->cmdline_icon, ...)` uses trusted dom0 `-i` CLI path.
  - `mkghandles` (`xside.c:747-754`): `open("/run/qubes/appviewer.lock", O_RDWR | O_CREAT, 0660)` **omits `O_CLOEXEC` (and `O_NOFOLLOW`)**. Missing `O_CLOEXEC` is **LEAD Q44-G-0007-01** (causes inherited exclusive `flock` across `fork`/`exec` into `qrexec-client`/`qrexec-client-vm`, persisting cross-qube deadlock after `qubes-guid` exit/kill). Missing `O_NOFOLLOW` while `qubes-guid` (`4750 root:qubes`) still holds euid 0 before `setgid`/`setuid` drop (`xside.c:5363-5370`) is noted as a dom0/GuiVM-local hardening gap only (requires `qubes` group membership inside dom0/GuiVM).
  - `save_clipboard_file_xevent_timestamp` (`xside.c:827-841`), `save_clipboard_source_vmname` (`xside.c:844-858`), `save_clipboard_metadata` (`xside.c:861-895`): write fixed paths under `/var/run/qubes/qubes-clipboard.bin.{xevent,source,metadata}` under `inter_appviewer_lock(g, 1)` with `umask(0002)` (leaving metadata files `0664` inside single-user dom0/GuiVM; actual clipboard payload uses `umask(0007)` at `xside.c:1395,1534`). No guest-controlled path components.
- **Result:** 1 lead (`mkghandles` `xside.c:747` missing `O_CLOEXEC`).

## (d) Protocol Framing & Escaping
- **Checked locations:**
  - `show_message` (`xside.c:124-146`): `notify_notification_new(prefix, message, g->cmdline_icon)` passes body to libnotify/Pango; verified all callers pass only trusted compile-time strings and dom0-validated `g->vmname` / `.source` (written from `g->vmname`), never guest-controlled text.
  - `save_clipboard_metadata` (`xside.c:861-895`): writes JSON by `fprintf`; `"vmname":"%s"` only receives trusted `g->vmname` (alphanumeric/`_`/`-`, max 31 chars), never guest strings; all numeric fields are bounded non-negative integers.
  - `mkwindow` (`xside.c:411-435`): sets `_QUBES_VMNAME` and `WM_CLASS` from trusted `g->vmname` / `g->cmdline_icon`, never from guest window title/class.
- **Result:** Clean.

## (e) Command & Option Injection (Shell/C/Python)
- **Checked locations:**
  - `ask_whether_verify_failed` (`xside.c:187-220`): uses `fork()` + `execlp(KDIALOG_PATH, ...)` / `execlp(ZENITY_PATH, ...)` / `execl(QVM_KILL_PATH, "qvm-kill", g->vmname, (char*)NULL)` (no shell). Because `KDIALOG_PATH` (`/usr/bin/kdialog`) and `ZENITY_PATH` (`/usr/bin/zenity`) contain `/`, `execlp` does not search `PATH`. Arguments interpolate only trusted `g->vmname` (validated by `qubesd`, cannot start with `-`) and compile-time `__STRING(x)`.
  - No `system()` or `popen()` calls exist in `xside.c:1-895`.
- **Result:** Clean.

## (f) Policy, Authorization & State Machine
- **Checked locations:**
  - `VERIFY` macro (`xside.c:88`) and `ask_whether_verify_failed` (`xside.c:154-228`): `ask_whether_verify_failed` never returns `0` (either returns `1` to drop the invalid message, execs `qvm-kill`, or exits/aborts). Even if `zenity` fails to exec (`_exit(1)` -> `ret ^= 1` -> `0`), it returns `1` and still rejects the invalid request.
  - `mkwindow` (`xside.c:358-461`): creates window parented to `g->root_win` with `vm_window->override_redirect` already validated by `validate_override_redirect` (`xside.c:3278-3279`); sets `_QUBES_LABEL`, `_QUBES_LABEL_COLOR`, `_QUBES_VMNAME`, `_QUBES_VMWINDOWID` on every window; sets `g->screen_window = vm_window` only for `FULLSCREEN_WINDOW_ID` (`0`), where duplicate creation is blocked in `handle_message:4296-4302` and cleared on destroy in `handle_destroy:3347-3348`.
  - `check_nonmanaged_window` (`xside.c:814-824`): strictly checks `g->wid2windowdata`, returning `NULL` for unknown/destroyed X11 windows.
  - `x11_error_handler` (`xside.c:250-279`): ignores only specific `BadWindow` race opcodes (never `root_win` for `X_GetWindowAttributes`) and fails closed (`exit(1)`) on all other X11 errors.
- **Result:** Clean.

## (g) Network & Firewall
- **Checked locations:** Not applicable (`xside.c:1-895` is the X11/vchan GUI daemon initialization, window-creation, error-handling, and clipboard-metadata code; no network, nftables, routing, or socket code in lines 1-895).
- **Result:** Clean (N/A for this chunk).

## (h) Error Paths & Resource Exhaustion
- **Checked locations:**
  - `mkghandles` (`xside.c:747`): **LEAD Q44-G-0007-01** — missing `O_CLOEXEC` on `g->inter_appviewer_lock_fd` (`/run/qubes/appviewer.lock`). When `qubes-guid` holds `inter_appviewer_lock(g, 1)` and forks/execs `qrexec-client` (`xside.c:1210,1246`) or `qrexec-client-vm` (`xside.c:1210,1248`, `1598,1607`), neither `xside.c` nor `qrexec-client.c`/`qrexec-client-vm.c` closes inherited FDs >= 3. Killing or crashing a `qubes-guid` stalled by an untrusted qube's `qubes.ClipboardCopy`/`qubes.ClipboardPaste` leaves the exclusive `flock` held by the orphaned child, persistently wedging all other qubes' `qubes-guid` daemons and `qui-clipboard`.
  - `qubes_get_all_atom_properties` (`xside.c:640-665`): **Non-security reliability bug** — `(10 * 4 + bytesleft + 3) / 4` does not accumulate prior `nitems`, causing a permanent 2-cycle infinite loop if a property with `N > 10` atoms grows between pass 1 and pass 2, and unchecked `act_type != XA_ATOM` causes an immediate infinite loop whenever `bytesleft > 0`. Neither caller (`mkghandles:770` reading `_NET_SUPPORTED`, `process_xevent_propertynotify:2890` reading `_NET_WM_STATE`) allows an untrusted guest to set a non-`XA_ATOM` type or >10 atoms on the property under Qubes OS defaults.
  - `update_work_area` (`xside.c:473-583`): known dom0-only crash when `_NET_WORKAREA` has fewer than `(current_desktop + 1) * 4` items (`ADV:47` / PR #196); not guest-triggerable.
  - `ask_whether_verify_failed` (`xside.c:154-228`): verified none of the four `VERIFY` call sites (`xside.c:1779,1782,2422,3268,3634`) hold `inter_appviewer_lock`; `waitpid` serializes prompts to one at a time per VM. `WIFEXITED` and `waitpid` error return are unchecked (mitigated by glibc `_GNU_SOURCE` `signal()` setting `SA_RESTART`, and `ask_whether_verify_failed` can never return `0`).
  - `save_clipboard_*` (`xside.c:827-895`): `fprintf`/`fwrite`/`fclose` return values unchecked (only matters on dom0 `/var/run` tmpfs exhaustion).
  - `show_message` (`xside.c:124-146`): only VM-triggerable path (`validate_override_redirect:2318`) is gated by `static int warning_shown`, preventing notification flooding.
- **Result:** 1 lead (`mkghandles:747` missing `O_CLOEXEC`), plus 1 non-security dom0 reliability bug (`qubes_get_all_atom_properties:651-662`).

## (i) Historical QSB & Duplicate Check
- **Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `qubes-gui-daemon` / `xside.c`:**
  - `QSB-011`, `QSB-013`, `QSB-127`, `ADV:04` (clipboard truncation / stale clipboard injection): checked `save_clipboard_*` (`xside.c:827-895`) and callers (`xside.c:1397-1584`) — all update metadata/timestamps under `inter_appviewer_lock` with timestamp wrap check intact.
  - `QSB-026`, `QSB-072`, `QSB-073`, `QSB-128`, `QSB-132`, `ADV:02`, `ADV:08`, `PR #193` (override-redirect border bypass / state confusion): checked `mkwindow` (`xside.c:358-461`) — validates `override_redirect` before creation, sets `_QUBES_LABEL`/`_QUBES_LABEL_COLOR`/`_QUBES_VMNAME` unconditionally, and `handle_map:3883-3886` forces border draw even without SHM.
  - `ADV:27` / `QubesOS/qubes-gui-daemon#191` (`parse_cmdline_prop` 4-byte allocation for `format=32` `XChangeProperty`): checked sibling `XChangeProperty(..., 32, ...)` calls in `mkwindow` (`xside.c:398-400,427-429`) — found 4-byte intra-struct reads of `&g->pid` and `&g->label_color_rgb` (no heap corruption or cross-boundary impact on x86_64).
  - `ADV:47` / `QubesOS/qubes-gui-daemon#196` (`update_work_area` short `_NET_WORKAREA` crash): confirmed present in `r44` at `xside.c:508-515`, already reported as non-security dom0-only bug.
  - `ENTRY-GUI-AUDIO-20261217` L1 (`ref/tracker/work/ENTRY-GUI-AUDIO-20261217/FINDINGS.md`): reported holding `inter_appviewer_lock` across `run_clipboard_rpc` (`xside.c:1184-1285`, outside this chunk); did **not** identify the missing `O_CLOEXEC` on `g->inter_appviewer_lock_fd` at `mkghandles` (`xside.c:747`), which causes the cross-qube `flock` deadlock to persist in the orphaned `qrexec-client`/`qrexec-client-vm` child even after `qubes-guid` is terminated.
- **Result:** `LEAD Q44-G-0007-01` (`xside.c:747`) is a distinct, previously unreported defect that compounds `ENTRY-GUI-AUDIO-20261217` L1 and also affects GuiVM `evaluate_clipboard_policy_domU`.
