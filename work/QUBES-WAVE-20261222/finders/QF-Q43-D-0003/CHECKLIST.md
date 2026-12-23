# Whole-Chunk Bug-Class Sweep — Q43-D-0003 (`qubes-gui-daemon/gui-daemon/xside.c:1-892`)

Target tree: `/srv/lanes/qubeswave/trees/r43`  
Comparison tree: `/srv/lanes/qubeswave/trees/r44`  
Scope: `qubes-gui-daemon/gui-daemon/xside.c:1-892` (18 functions, plus headers/macros at lines 1-123).

---

## (a) C Memory & Integer Safety

Checked across all 18 functions and top-level macros:
- `show_message` (`xside.c:124-146`): `char message[1024]` formatted with `snprintf(message, sizeof message, "%s(%s): %s", prefix, g->vmname, msg)` (`xside.c:135`). Format strings are compile-time literals; `g->vmname` is NUL-terminated and `< 32` bytes (`xside.c:4546-4550`). Clean.
- `ask_whether_verify_failed` (`xside.c:154-228`): `char text[1024]` and `char dontagain_param[128]` populated with `snprintf` using literal formats, validated `g->vmname`, and compile-time `__STRING(x)` (`xside.c:175-185`). No buffer overflow or format-string issue.
- `qubes_xcb_handler` (`xside.c:230-248`): copies fields from non-NULL `xcb_generic_error_t *error` into `XErrorEvent` and passes to `dummy_handler()` (`gui-common/error.c:29-95`, which uses bounded `buf[256]` / `request[256]`). Clean.
- `parse_color` (`xside.c:297-338`): `strtoul` result truncated to `unsigned int rgb`, then masked `& 0xff` and multiplied by `257` into `unsigned short` (`0..65535`, no overflow). Input is dom0/GuiVM-only (`-c` / `guid.conf`). Clean.
- `mkwindow` (`xside.c:358-461`):
  - **Local memory-safety observations (non-security / no cross-boundary impact):**
    1. `XSizeHints my_size_hints` (`xside.c:362`) is not zero-initialized before setting only `.flags`, `.width`, `.height` (`xside.c:366-368`) and passing to `XSetStandardProperties` (`xside.c:382-384`); Xlib only sends fields enabled by `flags` (`PSize`), so uninitialized fields are not leaked across trust boundaries (and properties live only on the local dom0/GuiVM X server).
    2. `XChangeProperty(..., 32, ..., (unsigned char *)&g->pid, 1)` (`xside.c:398-400`) and `XChangeProperty(..., 32, ..., (unsigned char *)&g->label_color_rgb, 1)` (`xside.c:427-429`) pass pointers to 4-byte fields (`pid_t` and `uint32_t`) to Xlib's format-32 API, which reads `sizeof(long)` (8 bytes on x86_64) via `Data32`. Because both fields live inside the static zero-initialized `ghandles` struct (followed by `int screen` and 4-byte struct padding respectively), this does not cross object bounds or leak memory to guests, and on little-endian x86_64 the low 32 bits are written correctly.
    3. `XChangeProperty(..., 8, ..., (unsigned char *)&g->label_index, 1)` (`xside.c:422-424`) relies on little-endian byte order for `int label_index`.
- `update_work_area` (`xside.c:473-583`): `*scratch > max_display_width` (`1UL << 20`, `xside.c:498`) bounds `current_desktop * desktop_coordinates_size` (`<= 4 * 2^20`, no overflow). `scratch[0..3]` is only dereferenced after `ret == Success`, `act_fmt == 32`, `act_type == XA_CARDINAL`, and `nitems == 4` (`xside.c:525`). Clean (see (i) for the known dom0-local `BadValue` issue `#11356`).
- `intern_global_atoms` (`xside.c:589-638`): `snprintf` into `tray_sel_atom_name[64]` checked with `>= sizeof(...)` -> `abort()` (`xside.c:591-594`). `labels` and `names` sized with `QUBES_ARRAY_SIZE(atoms_to_intern)`. Clean.
- `qubes_get_all_atom_properties` (`xside.c:640-665`): **LEAD (`Q43-D-0003-02`)** — `act_type` and `act_fmt` from `XGetWindowProperty` (`xside.c:651-653`) are never checked. If `act_fmt != 32` (8 or 16) with `act_type == XA_ATOM`, `XGetWindowProperty` allocates `nitems * 1` or `nitems * 2` bytes while callers (`mkghandles:776`, `process_xevent_propertynotify:2647`) index `*state_list` as `long[nitems]` (8 bytes per item on LP64), causing a heap out-of-bounds read. Additionally, if `act_type != XA_ATOM`, `bytesleft` remains non-zero on every retry, causing an infinite loop; and if a valid `XA_ATOM` property has `> 10` atoms and grows between calls, `(10 * 4 + bytesleft + 3) / 4` oscillates infinitely. (Requires a local X11 client/WM setting a malformed or concurrently growing property, so low cross-boundary confidence, documented as a lead for completeness.)
- `mkghandles` (`xside.c:669-798`): `malloc(sizeof(Cursor) * XC_num_glyphs)` (`xside.c:756`, `XC_num_glyphs == 154`) cannot overflow. `state_list` returned by `qubes_get_all_atom_properties` (`xside.c:770`) is never passed to `XFree(state_list)` (one-time startup leak). Clean for integer overflow; see (h) for `O_CLOEXEC` lead.
- `save_clipboard_metadata` (`xside.c:861-892`): prints `unsigned int` / `uint32_t` fields `sent_size`, `buffer_size`, `protocol_version_xside`, `protocol_version_vmside` with `%d` (`xside.c:884-887`), but callers strictly bound `sent_size <= 256001`, `buffer_size <= 256000`, and `protocol_version_* <= 0x10008`, well under `INT_MAX`. Clean.

---

## (b) Shared Memory & Double-Fetch

- `xside.c:1-892` contains no Xen grant-ring or X11 SHM pixel-read loops; shared memory is set up in `main()` (`xside.c:4985-4997`) and written in `qubes_xcb_send_xen_fd()` (`xside.c:3719-3799`).
- `mkghandles()` (`xside.c:687-690`) opens `/dev/xen` (`O_DIRECTORY|O_CLOEXEC|O_NOCTTY|O_RDONLY`) and `gntdev` (`O_PATH|O_CLOEXEC|O_NOCTTY`) safely with `O_CLOEXEC`.
- `mkghandles()` (`xside.c:747-754`) opens `/run/qubes/appviewer.lock` (used to serialize access to `g->shm_args` shared memory and the global clipboard files) **without `O_CLOEXEC`** — see Lead `Q43-D-0003-01` under (h).
- `qubes_xcb_handler()` (`xside.c:230-248`) only logs XCB errors after `inter_appviewer_lock(g, 0)` has already been released (`xside.c:3785`) and its caller resets `vm_window->shmseg = QUBES_NO_SHM_SEGMENT` (`xside.c:3797`). Clean.

---

## (c) Path, Filename & Filesystem Safety

- `mkghandles()` (`xside.c:740-746`): passes `g->cmdline_icon` (if starting with `'/'`) to `load_png()`. `g->cmdline_icon` originates exclusively from dom0/GuiVM CLI `-i` (trusted in Qubes threat model; note `mkghandles` executes before privilege drop at `xside.c:5074-5081`, already documented in Advisory 27 / `qubes-issues#11330`).
- `mkghandles()` (`xside.c:747-754`): `open("/run/qubes/appviewer.lock", O_RDWR | O_CREAT, 0660)` omits `O_NOFOLLOW` while `EUID == 0` (unlike `get_boot_lock` at `xside.c:4895` and `shmid_filename` at `xside.c:4985`). Because `/run/qubes` is `0775 root:qubes` in dom0/GuiVM, no untrusted guest can plant a symlink there (same local-only root/qubes trust domain as Advisory 27).
- `save_clipboard_file_xevent_timestamp` (`xside.c:827-841`), `save_clipboard_source_vmname` (`xside.c:844-858`), `save_clipboard_metadata` (`xside.c:861-892`): use fixed paths under `/var/run/qubes/` (`QUBES_CLIPBOARD_FILENAME` + fixed suffix) while holding `inter_appviewer_lock` after dropping privileges. Note they use `umask(0002)` (yielding mode `0664`, world-readable metadata in dom0/GuiVM) whereas `handle_clipboard_data` (`xside.c:1314`) and `run_clipboard_rpc` (`xside.c:1139`) use `umask(0007)` (`0660`/`0640`). World-readable clipboard metadata (not data) in dom0/GuiVM is local-only hygiene, not cross-boundary.

---

## (d) Protocol Framing & Escaping

- `save_clipboard_metadata` (`xside.c:874-889`): writes hand-formatted JSON with `"vmname":"%s"`. `metadata->vmname` is always copied from `g->vmname`, which `parse_cmdline` (`xside.c:4546-4550`) validates via `qubes_pure_is_valid_qube_name()` (`[A-Za-z][A-Za-z0-9_-]*`, `< 32` bytes), so no quotes, backslashes, or newlines can break JSON framing. All numeric fields are bounded integers. Clean.
- `show_message` (`xside.c:135-136`) and `ask_whether_verify_failed` (`xside.c:164-198`): `libnotify` / `zenity` may interpret Pango markup, but no guest-controlled strings are interpolated (`g->vmname` is strictly alphanumeric/`_`/`-`, `prefix` and `msg` are dom0/GuiVM strings or compile-time literals). Clean.
- `mkwindow` (`xside.c:432-435`): sets `_QUBES_VMNAME` from validated `g->vmname`, and `_QUBES_LABEL` / `_QUBES_LABEL_COLOR` / `_QUBES_VMWINDOWID` / `WM_CLIENT_MACHINE` / `_NET_WM_PID` from daemon-owned values. Clean.

---

## (e) Command & Option Injection (Shell/C/Python)

- `ask_whether_verify_failed` (`xside.c:187-225`):
  - Uses `execlp(KDIALOG_PATH, ...)` (`"/usr/bin/kdialog"`), `execlp(ZENITY_PATH, ...)` (`"/usr/bin/zenity"`), and `execl(QVM_KILL_PATH, "qvm-kill", g->vmname, (char*)NULL)` (`"/usr/bin/qvm-kill"`). Because all paths contain `'/'`, `execlp` does not search `PATH`. No shell is invoked.
  - `g->vmname` cannot start with `'-'` (`qubes_pure_is_valid_qube_name` requires leading letter/digit per Qubes naming rules, preventing option injection to `qvm-kill`).
  - `dontagain_param` is prefixed `"qubes-quid-%s:%s"` (cannot start with `'-'`) and `cond` is a compile-time stringified C expression (`__STRING(x)`).
  - Clean for command/option injection.
- No other function in `xside.c:1-892` executes external programs.

---

## (f) Policy, Authorization & State Machine

- `ask_whether_verify_failed` (`xside.c:154-228`):
  - Can never return `0`; every return path returns `1` (making `VERIFY(x)` return immediately from the caller without executing post-check code) or terminates/kills the VM.
  - Minor fail-open-to-Ignore defect noted: when `!g->use_kdialog` (default XFCE), if `execlp(ZENITY_PATH, ...)` fails, the child calls `_exit(1)`, parent computes `ret = WEXITSTATUS(ret) == 1`, then `ret ^= 1` turns `1` into `0` (`case 0: return 1`), silently ignoring the verification failure instead of exiting with `"Problems executing zenity ?"`. However, `VERIFY(x)` still rejects the invalid GUI request (returns early) and `/usr/bin/zenity` is installed in Qubes dom0/GuiVM, so no security boundary is crossed.
- `mkwindow` (`xside.c:358-461`):
  - Sets `attr.override_redirect = vm_window->override_redirect` (already checked by `validate_override_redirect` in `handle_create:3024-3025`).
  - Unconditionally sets `_QUBES_LABEL`, `_QUBES_LABEL_COLOR`, `_QUBES_VMNAME`, `_QUBES_VMWINDOWID` before returning `child_win`.
  - Records `g->screen_window = vm_window` when `vm_window->remote_winid == FULLSCREEN_WINDOW_ID` (`xside.c:455-458`); `handle_message:4038-4044` rejects duplicate `MSG_CREATE` for an existing `remote_winid`, and `handle_destroy:3093-3094` clears `g->screen_window` on destroy.
  - Historical QSB-128 (`mkwindow` creating `border_width=0` windows paired with `do_shm_update` 1x1 SHM early return) and QSB-132 (`override_redirect` state confusion on minimized windows) are fixed in `r43` (`xside.c:2040-2042`, `2381-2548`, `3657`).
- `x11_error_handler` (`xside.c:250-279`): suppresses only `BadWindow` on `X_DestroyWindow`, `X_UnmapWindow`, `X_ConfigureWindow`, `X_GetProperty`, `X_SendEvent`, and `X_GetWindowAttributes` (strictly excluding `ghandles.root_win`), failing closed (`exit(1)`) on all other X11 errors (`MAKE_X11_ERRORS_FATAL` defined in `xside.h:61`). Clean.
- `check_nonmanaged_window` (`xside.c:814-824`): strictly validates local XID membership in `g->wid2windowdata` before any X event is forwarded to the guest. Clean.

---

## (g) Network & Firewall

- Not applicable: `qubes-gui-daemon/gui-daemon/xside.c:1-892` has no networking, nftables/iptables, DNS, routing, or socket-proxy logic (only X11/XCB, libnotify, local files, and Xen `/dev/xen/gntdev` descriptors).

---

## (h) Error Paths & Resource Exhaustion

- **LEAD (`Q43-D-0003-01`) — `mkghandles()` (`xside.c:747-748`) opens `/run/qubes/appviewer.lock` without `O_CLOEXEC`:**
  - `g->inter_appviewer_lock_fd` is opened with `O_RDWR | O_CREAT` (no `O_CLOEXEC`).
  - When `g->qrexec_clipboard` is enabled (Windows qubes, stubdomain-GUI HVMs via `mkghandles:735-736`, or standalone HVMs that request Windows/rpc-clipboard features via `qubes.FeaturesRequest`/`qubes.NotifyTools`), `fetch_qubes_clipboard_using_qrexec` (`xside.c:1190`) and `is_special_keypress` -> `paste_qubes_clipboard_using_qrexec` (`xside.c:1615,1642`) acquire `flock(g->inter_appviewer_lock_fd, LOCK_EX)` and then call `run_clipboard_rpc()` (`xside.c:1129`), which forks and execs `qrexec-client` (dom0) or `qrexec-client-vm` (GuiVM).
  - Neither `run_clipboard_rpc()` nor `qrexec-client`/`qrexec-client-vm` closes inherited file descriptors. Consequently, the exec'd child holds a duplicate reference to the locked open file description.
  - Even if the user terminates the wedged `qubes-guid` (e.g., via `qvm-xkill`, `SIGTERM`, or `SIGKILL`), the orphaned `qrexec-client` child continues holding `flock(LOCK_EX)` on `/run/qubes/appviewer.lock` until the untrusted qube finishes or the entire qube is killed, persistently deadlocking SHM window attachment (`qubes_xcb_send_xen_fd:3737`) and global clipboard operations for **every other qube** in dom0/GuiVM. (Same inheritance also happens during `evaluate_clipboard_policy_domU` at `xside.c:1378` while holding the lock.)
- **LEAD (`Q43-D-0003-02`) — `qubes_get_all_atom_properties()` (`xside.c:640-665`):**
  - Unbounded `goto retry` loop on `bytesleft != 0` with both a type-mismatch infinite loop (`act_type != XA_ATOM`) and a concurrent-growth oscillation infinite loop (`(10 * 4 + bytesleft + 3) / 4`), plus missing `act_fmt == 32` check.
- `mkghandles()` (`xside.c:770-798`): never calls `XFree(state_list)` after `qubes_get_all_atom_properties` (one-time startup leak only, not guest-repeatable).
- `ask_whether_verify_failed()` (`xside.c:187-207`): no shared lock (`inter_appviewer_lock`) is held at any `VERIFY()` site (`xside.c:1552,1555,2168,3014,3380`). The 88-byte `vm_window` leak in `handle_create` on `VERIFY` failure + Ignore is outside this chunk (`xside.c:3000-3015`) and already tracked (`EXP-U22/finding-03`).
- `mkwindow()` (`xside.c:372`): `handle_create` imposes no upper limit on window count per VM (note `qvm_start_daemon.py` has `windows_count_limit`, though `xside.c` in r43 does not even parse `windows_count_limit` — wait: window-count bounding belongs to `handle_create`, outside lines 1-892).

---

## (i) Historical QSB & Duplicate Check

Checked `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/qubes-secpack/QSBs/`, and `/srv/lanes/qubeswave/ref/tracker/`:
- **QSB-011 (2014)** — clipboard truncation on Windows copy: fixed; `run_clipboard_rpc` uses `O_TRUNC`, `clear_clipboard` truncates.
- **QSB-013 (2015) & QSB-127 (2026)** — clipboard timing/stale injection: fixed in r43 (`xside.c:1311-1344`), `save_clipboard_*` functions in this chunk always run under `inter_appviewer_lock`.
- **QSB-026 (2016), QSB-034 (2017), QSB-072 (2021), QSB-073 (2021), QSB-128 (2026), QSB-132 (2026)** — override-redirect border/frame bypasses: `mkwindow` (`xside.c:358-461`) and `do_shm_update`/`validate_override_redirect`/`handle_unmap` in `r43` contain the fixes for QSB-072, QSB-073, QSB-128, and QSB-132 (`map_request_pending`, `local_frame_winid`, `XWithdrawWindow`, border clamp reorder).
- **Tracker Advisory 27 / `qubes-issues#11330` / `qubes-gui-daemon#191`** — `parse_cmdline_prop` heap overflow and broad `EUID == 0` startup surface in `mkghandles()` (`XOpenDisplay`, `parse_cmdline_prop`, `load_png`): already reported; local dom0/GuiVM only.
- **Tracker Advisory 47 / `qubes-issues#11356` / `qubes-gui-daemon#196`** — `update_work_area()` (`xside.c:508`) `BadValue` exit when `_NET_CURRENT_DESKTOP` exceeds `_NET_WORKAREA` entries: already reported; dom0-local only.
- **Tracker `docs/audits/entry-points-2026-12-17.md` ("A qube can hold the shared GUI lock")** — documented that `fetch_qubes_clipboard_using_qrexec` / `paste_qubes_clipboard_using_qrexec` holds `/run/qubes/appviewer.lock` during `run_clipboard_rpc`, but did **not** identify the missing `O_CLOEXEC` in `mkghandles()` (`xside.c:747-748`) that causes the lock hold to **survive killing `qubes-guid`** (e.g. via `qvm-xkill`). Lead `Q43-D-0003-01` is new/distinct (root cause inside chunk `Q43-D-0003`).
- **Tracker `advisories/02-outside-threat-model-worth-fixing/29-LOW-OPTIN-gui-agent-sys-gui-clipboard-and-window-flags-overflows.md`** — documented missing `act_type == XA_ATOM && act_fmt == 32` in `qubes-gui-agent-linux/gui-agent/vmside.c`, not in `qubes-gui-daemon/gui-daemon/xside.c:qubes_get_all_atom_properties()`, and did not document the infinite retry loop bug in `qubes_get_all_atom_properties()`. Lead `Q43-D-0003-02` is new in `qubes-gui-daemon`.
