# Bug-Class Audit Checklist — Q43-D-0004

Chunk: `qubes-gui-daemon/gui-daemon/xside.c:893-1786` (tree `r43`, 894 lines, 22 functions).

## a. C memory & integer safety
- **Checked**:
  - `load_clipboard_metadata` (`xside.c:894-982`): `line[256]`, `key[256]`, `value[256]` bounded by `fgets(line, sizeof(line), file)`; `strlen(line) == 0` guards `line[strlen(line) - 1]`; `vmname` checks `2 <= vlen < 34` and surrounding quotes before `strncpy(..., vlen - 2)` into zero-initialized `metadata->vmname[32]`. Clean.
  - `get_qubes_clipboard` (`xside.c:1034-1100`): `ftell()` result stored in `int *len`, checked `< 0` and `== 0`; source clipboard is capped at `MAX_CLIPBOARD_BUFFER_SIZE` (`256000`) on VM copy. **Minor non-security quirk**: `fread()` returns unsigned `size_t`, so `if (*len < 0)` (`xside.c:1085-1086`) is dead code; on tmpfs read failure returning 0, `*data` is leaked and `metadata.successful = true` is written (not guest-triggerable).
  - `run_clipboard_rpc` (`xside.c:1103-1174`): `snprintf(domid_str, sizeof(domid_str), "%d", g->target_domid)` bounds-checked with `abort()` (`xside.c:1162-1164`). **Defect (part of `Q43-D-0004-03`)**: `int status;` (`xside.c:1109`) is uninitialized and `waitpid(pid, &status, 0)` (`xside.c:1171`) return value is unchecked, so an error return reads uninitialized stack memory at `xside.c:1173`.
  - `discard_vchan_data` (`xside.c:1240-1245`): `min(len, sizeof(discard))` with `len <= 256001` and exact-read `read_data()` (`gui-common/txrx-vchan.c:91-104`) prevents underflow and stack overflow. Clean.
  - `handle_clipboard_data` (`xside.c:1251-1367`): `unsigned int untrusted_len` checked against `MAX_CLIPBOARD_SIZE` (`65000` for protocol `< 1.8`) and `MAX_CLIPBOARD_BUFFER_SIZE + 1` (`256001` for `1.8`) before `discard_vchan_data` or `malloc`; `untrusted_data` is freed on every exit (`xside.c:1306,1366`). `malloc(0)` on `untrusted_len == 0` is safe on glibc. Clean.
  - `evaluate_clipboard_policy_socket` (`xside.c:1455-1501`): `source_vm_len > 31 || dst_vm_len > 31` guarantees `source_vm_len + 1 + dst_vm_len <= 63 == sizeof(buf)` (`xside.c:1460-1465`); `recv()` loop leaves 1 trailing NUL byte (`sizeof buf - bytes_received - 1`) before logging `'%s'` (`xside.c:1475-1499`). Clean.
  - `handle_cursor` (`xside.c:1543-1576`): `_Static_assert(CURSOR_X11_MAX == CURSOR_X11 + XC_num_glyphs)` (`xside.c:1540`) and `VERIFY(untrusted_msg.cursor < CURSOR_X11_MAX)` (`xside.c:1553`) ensure `0 <= cursor_id < XC_num_glyphs` before `g->cursors[cursor_id]` (`xside.c:1573`). Clean.
  - Uninitialized stack padding to guest: `struct msg_hdr` (3x `uint32_t`, 12B), `struct msg_keypress` (20B), `struct msg_button` (20B) have zero padding and every field is initialized in `is_special_keypress` (`xside.c:1600-1606,1647-1660`), `process_xevent_keypress` (`xside.c:1691-1698`), `process_xevent_button` (`xside.c:1732-1741`), and `process_xevent_close` (`xside.c:1760-1763`). Clean.
  - Format strings: all `fprintf`/`snprintf` calls in `xside.c:893-1786` use constant literal format strings. Clean.

## b. Shared memory & double-fetch / TOCTOU
- **Checked**:
  - No direct Xen grant-page or X11 SHM memory dereferences occur inside `xside.c:893-1786`, but `/run/qubes/appviewer.lock` (`inter_appviewer_lock`) serializes BOTH Xorg SHM mapping (`qubes_xcb_send_xen_fd`, `xside.c:3737`) and global clipboard file access (`xside.c:1190,1316,1615`).
  - **Finding (`Q43-D-0004-02`)**: `run_clipboard_rpc(g, CLIPBOARD_COPY)` (`xside.c:1115,1140-1167`) called by `fetch_qubes_clipboard_using_qrexec` (`xside.c:1191`) truncates and overwrites `/var/run/qubes/qubes-clipboard.bin` directly with untrusted guest stdout BEFORE `.source` and `.metadata` are cleared or updated (`xside.c:1193-1200`). Termination of `qubes-guid` mid-hang leaves `.bin` containing attacker data attributed to the previous trusted qube in `.source` and `.metadata`.
  - `get_clipboard_xevent_timestamp` (`xside.c:1009-1022`) opens `.metadata`, closes it, and calls `load_clipboard_metadata` to reopen it; safe because all callers hold `inter_appviewer_lock`.
  - `paste_qubes_clipboard_using_qrexec` (`xside.c:1222-1229`) calls `stat(QUBES_CLIPBOARD_FILENAME)` before `run_clipboard_rpc(CLIPBOARD_PASTE)`; safe under `inter_appviewer_lock`.

## c. Path, filename & filesystem safety
- **Checked**:
  - All opened paths are fixed compile-time constants in dom0/GuiVM-controlled directories (`/var/run/qubes/qubes-clipboard.bin{,.source,.metadata,.xevent}`, `/etc/qubes-rpc/policy.EvalSimple`, `/dev/null`). No untrusted path components, `..` traversal, or guest-controlled symlink targets.
  - **Minor non-security defect**: `run_clipboard_rpc` (`xside.c:1139-1140`) sets `umask(0007)` with comment `/* grant group write */` but calls `open(..., 0644)`, yielding mode `0640` (group-read only, not group-write; never world-readable).
  - `handle_clipboard_data` (`xside.c:1314,1345,1364`) sets `umask(0007)` (`0660`) and restores `old_umask` on `error:`. Clean.

## d. Protocol framing & escaping
- **Checked**:
  - `evaluate_clipboard_policy_dom0` (`xside.c:1447`) and `evaluate_clipboard_policy_socket` (`xside.c:1460-1466`) frame `"policy.EvalSimple+qubes.ClipboardPaste dom0 keyword adminvm\0" + source_vm + "\0" + dst_vm`, matching `_extract_qrexec_parameters` and `qrexec_policy_eval` (`qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:165-225`). Both VM names are validated against `qubes_pure_is_valid_qube_name` (`xside.c:4544-4549`) and `sanitize_domain_name` in `qrexec-policy-daemon`. Clean.
  - `load_clipboard_metadata` (`xside.c:924`) uses restricted character classes matching `save_clipboard_metadata` (`xside.c:875-889`). Minor parser quirk: garbage lines after a closing `}` break out with `open_braces == 0` and still return `true`; unreachable from untrusted guests because `.metadata` is dom0/GuiVM-owned.
  - `evaluate_clipboard_policy` (`xside.c:1530-1535`) passes `source_vm` and `g->vmname` (validated VM names without markup characters) to `show_message`. Clean.
  - `is_special_keypress` (`xside.c:1653-1657`) handles protocol `< 1.2` length placement in `hdr.window` vs `hdr.untrusted_len`. Clean.

## e. Command & option injection (Shell/C/Python)
- **Checked**:
  - `run_clipboard_rpc` (`xside.c:1165,1167`) uses `execl` directly (no shell), passes `-T -d <domid_str>` in dom0 and `-T -- <g->vmname>` in GuiVM (explicit `--` option terminator; `g->vmname` validated by `qubes_pure_is_valid_qube_name`). Clean against command/option injection.
  - `evaluate_clipboard_policy_domU` (`xside.c:1387-1389`) uses `execl` with `--` and hardcoded `@adminvm` and `policy.EvalGUI+qubes.ClipboardPaste`. Clean.
  - No `system()` or `popen()` inside `xside.c:893-1786` (indirect call via `is_special_keypress` -> `real_write_message` -> `double_buffer_append` uses a constant `xmessage` string, covered under error-path/lock DoS in `Q43-D-0004-03`).

## f. Policy, authorization & state machine
- **Checked**:
  - **Finding (`Q43-D-0004-01`, NEW)**: `fetch_qubes_clipboard_using_qrexec` (`xside.c:1177-1204`) and its caller `is_special_keypress` (`xside.c:1593-1598`) completely omit the QSB-013/QSB-127 `get_clipboard_xevent_timestamp()` freshness check enforced by `handle_clipboard_data` (`xside.c:1317-1333`) and `is_special_keypress` paste (`xside.c:1616-1636`). An untrusted `qrexec_clipboard=1` qube (any stubdom-GUI HVM by default via `xside.c:735-736`, Windows qube, or standalone qube that self-enables `rpc-clipboard=1` via `qubes.FeaturesRequest` at `qubes/ext/windows.py:50-51`) can stall its GUI vchan during `Ctrl+Shift+C` (`T1`), wait for a newer copy in another qube (`T2 > T1`), and release the vchan to overwrite or wipe the global clipboard AND rewind `.metadata`/`.xevent` timestamps backwards to `T1`. Additionally `metadata.sent_size` is never set (always written as `0`).
  - **Finding (`Q43-D-0004-02`, NEW)**: Unatomic overwrite of `qubes-clipboard.bin` in `run_clipboard_rpc(CLIPBOARD_COPY)` before updating `.source`/`.metadata` enables `qubes.ClipboardPaste` policy bypass and source-qube spoofing when `qubes-guid` exits (`SIGTERM` -> `dummy_signal_handler` -> `_exit(0)` at `xside.c:4140-4144`, or `SIGKILL`) while the attacker hangs `qubes.ClipboardCopy`.
  - `handle_clipboard_data` (`xside.c:1328`) and `is_special_keypress` (`xside.c:1628`): 32-bit unsigned timestamp wrap check `clipboard_file_xevent_time - ts < (1U<<31)` works across 49.7-day wrap for active sessions; known limitation: `g->clipboard_requested` has no expiry timeout (`ADV:04`), and after `>= 2^31 ms` (~24.85 days) of continuous uptime an unanswered request wraps past `1U<<31` and passes the check.
  - `process_xevent_reparent` (`xside.c:1768-1786`): bypasses `ebuf` delay (`xside.c:2957`) and tracks `local_frame_winid` accurately for `force_override_redirect_off` (`xside.c:2040-2042`). Clean.
  - `process_xevent_button` (`xside.c:1725-1752`): `XSetInputFocus` requires `vm_window->is_docked && ev->type == ButtonPress`; `handle_map` (`xside.c:3598`) forbids mapping docked windows as regular windows. Clean (WM-04 tray focus already tracked as non-security `bug:low`).
  - `update_wm_user_time` (`xside.c:1670-1678`): no untrusted input (WM-01/WM-02 opt-in xfwm4 focus-stealing-prevention quirk already tracked as non-security `bug:low`). Clean.

## g. Network & firewall
- **Checked**: Not applicable — `qubes-gui-daemon/gui-daemon/xside.c` handles X11/vchan/qrexec GUI/clipboard IPC only and defines no network interfaces, routing, or nftables/conntrack rules.

## h. Error paths & resource exhaustion
- **Checked**:
  - **Finding (`Q43-D-0004-03`, partially known in tracker with new compounding details)**: `fetch_qubes_clipboard_using_qrexec` (`xside.c:1190-1202`), `paste_qubes_clipboard_using_qrexec` (`xside.c:1207-1238`), `is_special_keypress` (`xside.c:1615-1663`), and `run_clipboard_rpc` (`xside.c:1103-1174`) hold the global `/run/qubes/appviewer.lock` across unbounded synchronous guest RPC waits (`qrexec-client` has no execution timeout after vchan handshake in `daemon/qrexec-client.c:423`) and across `real_write_message` (`double_buffer_append` blocks in `system("xmessage ...")` past 10 MB). **New compounding details**: (1) `g->inter_appviewer_lock_fd` is opened without `O_CLOEXEC` (`xside.c:747`), so the forked `qrexec-client`/`qrexec-client-vm` child inherits the held `flock`, keeping every other qube's GUI deadlocked even after `qubes-guid` is killed; (2) `paste_qubes_clipboard_using_qrexec` triggers the same deadlock on `Ctrl+Shift+V` and skips `clear_clipboard()` if killed mid-hang; (3) unchecked `waitpid` with uninitialized `status` (`xside.c:1109,1171-1173`).
  - `run_clipboard_rpc` (`xside.c:1146-1151`): `setrlimit(RLIMIT_FSIZE, g->clipboard_buffer_size)` also limits `stderr` (`/var/log/qubes/guid.<vm>.log`), which can fail `CLIPBOARD_COPY` with `SIGXFSZ` once the log exceeds 64 KB.
  - `run_clipboard_rpc` (`xside.c:1152-1160`): `dup2(fd, 1); close(fd);` and `dup2(fd, 0); close(fd);` lack `if (fd != 1)` / `if (fd != 0)` guards (benign in normal daemonized startup where fds 0/1/2 are open at `xside.c:5019-5050`).
  - `evaluate_clipboard_policy_domU` (`xside.c:1379-1381`): leaks `sockets[0]` and `sockets[1]` on `fork() == -1`.
  - `handle_clipboard_data` (`xside.c:1350-1358`): on `fwrite`/`fclose` error (`ENOSPC`), exits via `goto error;` without `clear_clipboard()`, leaving partial `.bin` with previous `.source`.

## i. Historical QSB & duplicate check
- **Checked**: `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/qubes-secpack/QSBs/` (`QSB-011`, `QSB-013`, `QSB-026`, `QSB-034`, `QSB-072`, `QSB-073`, `QSB-127`, `QSB-128`, `QSB-132`), and `/srv/lanes/qubeswave/ref/tracker/` (`ADV:04`, `ADV:23`, `ADV:27`, `ADV:43`, `ADV:47`, `ADV:91`, `docs/audits/entry-points-2026-12-17.md`, `docs/audits/input-diversion-2026-12-18.md`).
- **Results**:
  - `QSB-013` and `QSB-127` (`qubes-gui-daemon 4.3.20`) patched `handle_clipboard_data()` and `get_qubes_clipboard()`, but **missed `fetch_qubes_clipboard_using_qrexec()`** (`Q43-D-0004-01`, **new**) and the **unatomic `run_clipboard_rpc()` `.bin` overwrite / policy bypass** (`Q43-D-0004-02`, **new**).
  - `docs/audits/entry-points-2026-12-17.md` already reported the `/run/qubes/appviewer.lock` global DoS on `fetch_qubes_clipboard_using_qrexec` (copy) and `double_buffer_append` `xmessage` stall under lock (`bug:low`, unfixed upstream in both `r43` and `r44`); `Q43-D-0004-03` documents it with the newly identified `O_CLOEXEC` lock-FD inheritance in `qrexec-client`, paste-direction reachability, and unchecked `waitpid`/uninitialized `status`.
  - `docs/audits/input-diversion-2026-12-18.md` already documented non-security `WM-01`/`WM-02` (`update_wm_user_time`) and `WM-04` (`process_xevent_button` tray focus).
  - No regressions of `QSB-011`, `QSB-072`, `QSB-073`, `QSB-128`, or `QSB-132` found in `xside.c:893-1786`.
