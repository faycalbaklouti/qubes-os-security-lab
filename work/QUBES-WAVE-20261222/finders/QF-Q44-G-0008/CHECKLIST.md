# Bug-Class Checklist Sweep: Q44-G-0008

Target: `qubes-gui-daemon/gui-daemon/xside.c:896-1765` (`r44`, 17 functions, 870 lines).

## a. C Memory & Integer Safety

- **`load_clipboard_metadata` (`xside.c:897-991`)**:
  - `line[256]`, `key[256]`, `value[256]` (`L899-901`): `fgets` caps `line` at 255 bytes + NUL, so `sscanf` at `L928` cannot overflow `key` or `value`.
  - `vmname` (`L935-944`): rejects `vlen >= 34` or `vlen < 2`, then copies `vlen - 2 <= 31` bytes via `strncpy(metadata->vmname, value + 1, strlen(value) - 2)` without explicit NUL termination; safe only because both callers (`get_clipboard_xevent_timestamp` `L1019`, `clipboard_holds_image` `L1119`) zero-initialize `struct clipboard_metadata metadata = {0}`.
  - Signed/unsigned mismatch in `save_clipboard_metadata` (`L884-890`, `%d`) vs `load_clipboard_metadata` (`L949`, `%lu` accepts `-`): verified all fields (`sent_size <= 64 MiB`, `buffer_size <= 64 MiB`, `image_width/height <= 4096`, `protocol_version <= 0x00010009`) stay well below `INT_MAX`, and `xevent_timestamp` uses `PRIu32`.
- **`get_qubes_clipboard` (`xside.c:1048-1114`)**:
  - `*len = ftell(file)` (`L1068`) narrows `long` to `int`; safe because clipboard files are bounded by `MAX_CLIPBOARD_BUFFER_SIZE` (`256000`) or `RLIMIT_FSIZE`.
  - `L1099-1100`: `*len = fread(*data, 1, *len, file); if (*len < 0)` is a dead error check because `fread` returns `size_t` (should check `ferror(file)` or short read). Not cross-boundary exploitable.
- **`get_qubes_clipboard_image` (`xside.c:1131-1181`)**:
  - `L1135`: `size_t expected = (size_t)width * height * 4;` theoretically overflows 64-bit `size_t` for arbitrary `uint32_t` inputs (e.g., `0x7fff0001 * 0x80010001 * 4 == 4 (mod 2^64)`), but untrusted VM dimensions are validated against `MAX_CLIPBOARD_IMAGE_WIDTH/HEIGHT` (`4096`) in `handle_clipboard_data_image` (`L1493-1495`) before reaching `.metadata`. Exact file length is enforced at `L1168` (`fread == expected && fgetc == EOF`).
  - Note on paste crash outside this chunk: `get_qubes_clipboard_image` returns up to `64 MiB` (`DEFAULT_CLIPBOARD_IMAGE_BUFFER_SIZE = 32 MiB`) to `is_special_keypress` (`L1881`), which passes it to `write_data` -> `double_buffer_append` (`gui-common/double-buffer.c:30,48-53`) where `BUFFER_SIZE_MAX = 10000000`, killing `qubes-guid` (already reported in open PR `QubesOS/qubes-gui-daemon#190`).
- **`run_clipboard_rpc` (`xside.c:1184-1255`)**:
  - `L1190,1253-1254`: `int status;` is uninitialized and `waitpid(pid, &status, 0)` ignores its return value; if `waitpid` fails (e.g., `EINTR` without `SA_RESTART`), `WIFEXITED(status)` reads uninitialized stack memory (mitigated on glibc because `#define _GNU_SOURCE 1` causes `signal()` to set `SA_RESTART`, but still defective compared to `evaluate_clipboard_policy_domU:1621`).
  - `L1245`: `snprintf(domid_str, sizeof(domid_str), "%d", g->target_domid)` properly checks truncation.
- **`discard_vchan_data` (`xside.c:1321-1326`)**:
  - Uses fixed 256-byte stack buffer; `read_data` (`gui-common/txrx-vchan.c:94-108`) either returns exact requested `size` or terminates via `handle_vchan_error` (`txrx-vchan.c:45-53`), so `len -= read_data(...)` cannot underflow or loop infinitely.
- **`handle_clipboard_data` (`xside.c:1332-1452`) & `handle_clipboard_data_image` (`xside.c:1457-1586`)**:
  - `handle_clipboard_data` (`L1353-1371`): checks `untrusted_len` against `MAX_CLIPBOARD_SIZE` (`65000`, protocol `<1.8`) and `MAX_CLIPBOARD_BUFFER_SIZE + 1` (`256001`, protocol `>=1.8`) before allocating.
  - `handle_clipboard_data_image` (`L1485-1499`): checks `untrusted_len < sizeof(untrusted_img)` before subtraction (no underflow), caps payload at `MAX_CLIPBOARD_IMAGE_BUFFER_SIZE` (`64 MiB`), caps `width`/`height` in `[1, 4096]`, and checks `(uint64_t)width * height * 4 == untrusted_data_sz` (no overflow).
- **`write_all` (`xside.c:1631-1645`) & `evaluate_clipboard_policy_socket` (`xside.c:1681-1727`)**:
  - `write_all` handles partial writes, `EINTR`, and `MSG_NOSIGNAL` cleanly.
  - `evaluate_clipboard_policy_socket` enforces `source_vm_len <= 31` and `dst_vm_len <= 31`, packing exactly `<= 63` bytes (`source_vm + '\0' + g->vmname`) into `char buf[63]` (`L1683-1692`). Receive loop (`L1699-1715`) zeroes `buf`, caps reads to `sizeof(buf) - bytes_received - 1` (preserving trailing NUL for `L1724` `%s`), and handles `EINTR`.
- **`evaluate_clipboard_policy` (`xside.c:1729-1765`)**:
  - `read(fd, source_vm, sizeof(source_vm)-1)` + `source_vm[len] = 0` (`L1740-1750`); `snprintf` into `error_msg[1024]` (`L1757-1761`) is bounded.

## b. Shared Memory & Double-Fetch

- No Xen grant rings or X11 SHM segments are accessed directly inside `xside.c:896-1765`; all vchan reads copy once into local buffers (`read_data` / `read_struct`).
- Global `/var/run/qubes/qubes-clipboard.bin*` files are serialized across `qubes-guid` instances by `inter_appviewer_lock` (`flock` on `/run/qubes/appviewer.lock`, `xside.c:3949-3960`), which is ALSO the shared lock guarding Xorg SHM attachment in `qubes_xcb_send_xen_fd` (`xside.c:3991-4039`).
- **Finding (`LEAD Q44-G-0008-02`)**: `fetch_qubes_clipboard_using_qrexec` (`L1271-1272`) and `paste_qubes_clipboard_using_qrexec` (called under lock at `L1842,1896`) hold `/run/qubes/appviewer.lock` while waiting indefinitely on untrusted VM qrexec RPCs (`run_clipboard_rpc`), freezing SHM window mapping (`qubes_xcb_send_xen_fd`) for every other qube.
- `get_clipboard_xevent_timestamp` (`L1023-1036`) has a double `fopen` (existence check then `load_clipboard_metadata`), but all callers hold `inter_appviewer_lock` and `.metadata` is dom0/GuiVM-owned.

## c. Path, Filename & Filesystem Safety

- All file paths in this chunk are compile-time constants under `/var/run/qubes/qubes-clipboard.bin*` or `/etc/qubes-rpc/policy.EvalSimple` (`xside.h:29-30,90`); no attacker-controlled path components exist.
- `run_clipboard_rpc` (`L1221-1226`): uses `umask(0007)` with `open(path_stdout, ..., 0644)`, resulting in mode `0640` despite `/* grant group write */` comment (functional/permission mismatch only, not a privilege escalation).
- `fetch_qubes_clipboard_using_qrexec` (`L1273-1278`): unlike `handle_clipboard_data` (`L1426`), does **not** truncate `QUBES_CLIPBOARD_IMAGE_FILENAME` on successful text copy, leaving previously copied image bytes on disk in `/var/run/qubes/qubes-clipboard.bin.image` until a subsequent `clear_clipboard` or image copy (documented in `LEAD Q44-G-0008-01`).

## d. Protocol Framing & Escaping

- `load_clipboard_metadata` (`L910-989`): custom line-oriented JSON parser strictly expects `{`, `"key":value`, `}` with `[A-Za-z0-9_-]` keys and `["A-Za-z0-9_.-]` values; fails closed (`open_braces != 0`) on truncated or malformed lines.
- `evaluate_clipboard_policy_dom0` (`L1651-1674`): sends NUL-terminated `policy.EvalSimple+qubes.ClipboardPaste+{text|image} dom0 keyword adminvm\0` followed by `source_vm\0dst_vm` and `shutdown(SHUT_WR)`, matching `qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:167-240`.
- `evaluate_clipboard_policy_domU` (`L1606-1609`): invokes `policy.EvalGUI+qubes.ClipboardPaste+{text|image}`; verified `+` is in `RPCNAME_ALLOWED_CHARSET` (`qubes-core-qrexec/qrexec/__init__.py:50-52`) and `qrexec_policy_daemon.py:167` splits on first `+` only (`split(b"+", 1)`).
- `evaluate_clipboard_policy_socket` (`L1716-1725`): checks exact `result=allow\n` prefix from trusted policy daemon; fails closed on any other response.
- `evaluate_clipboard_policy` (`L1755-1763`): passes `source_vm` and `g->vmname` to `show_message` (`libnotify`); both are dom0/GuiVM-validated VM names (`[A-Za-z0-9_-]`), so no Pango markup injection from untrusted VMs.

## e. Command & Option Injection (Shell/C/Python)

- `run_clipboard_rpc` (`L1244-1249`): uses `execl` directly (no shell); passes numeric `domid_str` in dom0 and `--` option terminator before `g->vmname` in domU (`qrexec-client-vm -T -- <vmname> <service>`).
- `evaluate_clipboard_policy_domU` (`L1606-1609`): uses `execl` directly with `--`, hardcoded `@adminvm`, and hardcoded `QREXEC_EVAL_GUI_CLIPBOARD_PASTE_{TEXT|IMAGE}`.
- No `system()`, `popen()`, or untrusted env smuggling occurs inside `xside.c:896-1765`.

## f. Policy, Authorization & State Machine

- **Finding (`LEAD Q44-G-0008-01`)**: `fetch_qubes_clipboard_using_qrexec` (`xside.c:1258-1285`) completely omits the QSB-13 / QSB-127 `get_clipboard_xevent_timestamp()` check performed by `handle_clipboard_data` (`L1398-1413`) and `handle_clipboard_data_image` (`L1537-1551`). A `-Q` guest (including any standalone/template qube that requests `rpc-clipboard=1` via `qubes.FeaturesRequest` in `qubes/ext/windows.py:29-51`) or compromised stubdom can stall `qubes-guid` in `read_data()` (`txrx-vchan.c:99`, polling with `fd=-1`), wait for a newer copy/paste from another qube, then unblock so the stale queued `Ctrl+Shift+C` overwrites the newer global clipboard and rewinds `.metadata`'s `xevent_timestamp`.
- `handle_clipboard_data` (`L1387-1425`) and `handle_clipboard_data_image` (`L1525-1559`): both verify `g->clipboard_requested`, reset it to 0, acquire `inter_appviewer_lock`, and check wrap-safe `clipboard_file_xevent_time - g->last_copy_xevent_time < (1U << 31)` **before** any `clear_clipboard` or file write (QSB-127 fixes are intact here).
- Image vs text policy alignment: `is_special_keypress` (`L1865-1881`) reads `is_image` once under `inter_appviewer_lock`, evaluates `qubes.ClipboardPaste+{image|text}` with that flag, and reads the matching file; an untrusted VM cannot toggle type between policy check and paste.
- `get_qubes_clipboard_image` (`L1152`) does not re-check destination `g->clipboard_image_buffer_size`, which matches documentation (`xside.c:4598`, `guid.conf:94`: send/copy limit only).

## g. Network & Firewall

- Not applicable: `qubes-gui-daemon/gui-daemon/xside.c:896-1765` contains no network, routing, or nftables/iptables firewall code.

## h. Error Paths & Resource Exhaustion

- **Finding (`LEAD Q44-G-0008-02`)**: `run_clipboard_rpc` (`L1253`) blocks indefinitely in `waitpid(pid, &status, 0)` with no timeout while holding `/run/qubes/appviewer.lock` (also inherited by child `qrexec-client` because `open` at `xside.c:747` lacks `O_CLOEXEC`). Verified in `qrexec-client.c:406-423` and `libqrexec/process_io.c:207-383` that `qrexec-client` has no execution timeout after vchan connect.
- **Finding (`LEAD Q44-G-0008-03`)**: `handle_clipboard_data_image` (`L1517-1528`) calls `malloc(untrusted_data_sz)` (up to `32 MiB` default / `64 MiB` max) and blocks in `read_data()` **before** checking `if (!g->clipboard_requested)`, letting any protocol-1.9 qube pin 32-64 MiB of dirty physical RAM in dom0/GuiVM indefinitely with zero user interaction. (`handle_clipboard_data` at `L1378-1391` has the same ordering at 64-256 KB scale.)
- `evaluate_clipboard_policy_domU` (`L1599-1600`): leaks `sockets[0]` and `sockets[1]` only if `fork()` fails (dom0/GuiVM failure path).
- `run_clipboard_rpc` (`L1235-1236,1242-1243`): `dup2(fd, 1); close(fd)` / `dup2(fd, 0); close(fd)` lack `fd != 1`/`fd != 0` guards (benign while stdio fds stay open).
- `handle_clipboard_data` (`L1435-1444`) and `handle_clipboard_data_image` (`L1569-1578`): if `fwrite`/`fclose` fails after truncating the clipboard file (dom0 `/var/run` `ENOSPC`), `.source`/`.metadata` are not updated/cleared; requires dom0 tmpfs exhaustion.

## i. Historical QSB & Duplicate Check

- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - **QSB-011** (Windows clipboard file truncation leak): fixed in `run_clipboard_rpc` (`O_TRUNC` at `L1222`); sibling hygiene gap found in `fetch_qubes_clipboard_using_qrexec` (`L1273-1278`) not truncating `.image` on text copy.
  - **QSB-013 & QSB-127** (clipboard timing injection & timestamp wrap): fixed in `handle_clipboard_data` (`L1398-1425`) and `handle_clipboard_data_image` (`L1537-1559`), **missing in sibling path `fetch_qubes_clipboard_using_qrexec`** (`LEAD Q44-G-0008-01`, new).
  - **`entry-points-2026-12-17.md:81-112`** ("A qube can hold the shared GUI lock"): previously recorded the `inter_appviewer_lock` stall on the copy path (`LEAD Q44-G-0008-02`); still unfixed in `r44` and `r43`, and this review additionally details the paste path (`paste_qubes_clipboard_using_qrexec`), inherited lock FD without `O_CLOEXEC`, and uninitialized `status` on `waitpid` error.
  - **`QubesOS/qubes-gui-daemon#190`**: open PR addressing `BUFFER_SIZE_MAX = 10000000` crash on large image paste (`double-buffer.c:30`, outside this chunk).
  - **`QubesOS/qubes-desktop-linux-manager#365` & `QubesOS/qubes-manager#484`**: open PRs for dom0 copy metadata updates (outside this repo).
  - **`handle_clipboard_data_image` unsolicited 32-64 MiB allocation (`LEAD Q44-G-0008-03`)**: new, no prior report in `history.tsv` or `ref/tracker/`.
