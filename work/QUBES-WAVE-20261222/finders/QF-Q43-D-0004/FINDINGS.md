# Findings — Q43-D-0004

Chunk: `qubes-gui-daemon/gui-daemon/xside.c:893-1786` (tree `r43`, 22 functions).

## LEAD Q43-D-0004-01 | qubes-gui-daemon/gui-daemon/xside.c:1177 | `fetch_qubes_clipboard_using_qrexec` omits QSB-13/QSB-127 xevent timestamp check, enabling stale clipboard injection and timestamp rewind

- **Trust boundary:** `guest (or stubdom) -> GuiVM/dom0 -> peer qube (e.g., VaultVM)`
- **Call chain:**
  - `qubes-gui-daemon/gui-daemon/xside.c:5139` (`main` -> `process_xevent`)
  - `qubes-gui-daemon/gui-daemon/xside.c:2966` (`process_xevent` -> `process_xevent_core`, or delayed via `ebuf_queue_xevent` / `ebuf_release_xevents` at `2962`/`2937` when `events_max_delay > 0`)
  - `qubes-gui-daemon/gui-daemon/xside.c:2843` (`process_xevent_core` -> `process_xevent_keypress`)
  - `qubes-gui-daemon/gui-daemon/xside.c:1689` (`process_xevent_keypress` -> `is_special_keypress`)
  - `qubes-gui-daemon/gui-daemon/xside.c:1593-1595` (`is_special_keypress` sets `g->last_copy_xevent_time = ev->time;` and calls `fetch_qubes_clipboard_using_qrexec(g)` when `g->qrexec_clipboard != 0`)
  - `qubes-gui-daemon/gui-daemon/xside.c:1190-1202` (`fetch_qubes_clipboard_using_qrexec` locks, calls `run_clipboard_rpc(g, CLIPBOARD_COPY)`, and overwrites `.source`, `.xevent`, and `.metadata` — or calls `clear_clipboard(&metadata)` on failure — without ever calling `get_clipboard_xevent_timestamp()`)
- **Attacker control and vulnerable code:**
  An untrusted qube using qrexec clipboard (`g->qrexec_clipboard == 1`) controls both the `qubes.ClipboardCopy` RPC output/exit status AND, via its GUI vchan connection (`handle_message` / `read_data` in `gui-common/txrx-vchan.c:91-104`), when its single-threaded `qubes-guid` instance returns to the main loop to read queued X11 events (the exact QSB-013 vchan-stall technique; on HVM stubdom GUI the compromised stubdom controls the vchan, and on standalone qubes that self-enable `rpc-clipboard=1` via `qubes.FeaturesRequest` at `qubes-core-admin/qubes/ext/windows.py:50-51`, the compromised guest directly controls its own GUI vchan).

  Verbatim vulnerable code (`qubes-gui-daemon/gui-daemon/xside.c:1177-1204` and `1589-1598`):
  ```c
  static int fetch_qubes_clipboard_using_qrexec(Ghandles * g) {
      int ret;
      struct clipboard_metadata metadata = {0};

      strcpy(metadata.vmname, g->vmname);
      metadata.copy_action = true;
      metadata.qrexec_clipboard = true;
      metadata.xevent_timestamp = g->last_copy_xevent_time;
      metadata.buffer_size = g->clipboard_buffer_size;
      metadata.protocol_version_vmside = g->protocol_version;
      metadata.protocol_version_xside = PROTOCOL_VERSION(
          PROTOCOL_VERSION_MAJOR, PROTOCOL_VERSION_MINOR);

      inter_appviewer_lock(g, 1);
      ret = run_clipboard_rpc(g, CLIPBOARD_COPY);
      if (ret) {
          save_clipboard_source_vmname(g->vmname);
          save_clipboard_file_xevent_timestamp(g->last_copy_xevent_time);
          metadata.successful = true;
          save_clipboard_metadata(&metadata);
      } else {
          metadata.successful = false;
          clear_clipboard(&metadata);
      }

      inter_appviewer_lock(g, 0);
      return ret;
  }
  ```
  ```c
      /* copy */
      if (((int)ev->state & SPECIAL_KEYS_MASK) == g->copy_seq_mask
          && ev->keycode == XKeysymToKeycode(g->display, g->copy_seq_key)) {
          if (ev->type != KeyPress)
              return 1;
          g->last_copy_xevent_time = ev->time;
          if (g->qrexec_clipboard) {
              int ret = fetch_qubes_clipboard_using_qrexec(g);
  ```

  Contrast `handle_clipboard_data()` (`xside.c:1316-1333`) and `is_special_keypress()` paste (`xside.c:1615-1636`), both of which call `get_clipboard_xevent_timestamp()` under `inter_appviewer_lock` and discard the operation if `clipboard_file_xevent_time - ev_time < (1U<<31)`. Because `fetch_qubes_clipboard_using_qrexec()` omits `get_clipboard_xevent_timestamp()` completely:
  1. When the attacking qube stalls its GUI vchan while the user presses `Ctrl+Shift+C` (`T1`), the X server queues `KeyPress(ev->time = T1)`. If the user then copies sensitive/trusted data from another qube at `T2 > T1` (or pastes at `T2 > T1`), releasing the vchan causes `fetch_qubes_clipboard_using_qrexec()` to unconditionally overwrite `/var/run/qubes/qubes-clipboard.bin` with attacker data via `qubes.ClipboardCopy` (or wipe the newer clipboard via `clear_clipboard` if `qubes.ClipboardCopy` fails).
  2. Both the success and failure paths write `metadata.xevent_timestamp = g->last_copy_xevent_time` (`T1 < T2`) into `.metadata` (and `.xevent` on success), rewinding the global clipboard timestamp backwards in time. This also weakens the freshness check for other delayed clipboard operations whose timestamps lie between `T1` and `T2`.
  3. Additionally, `metadata.sent_size` is never populated in `fetch_qubes_clipboard_using_qrexec()` (unlike `paste_qubes_clipboard_using_qrexec()` which calls `stat()` at `xside.c:1222-1227`), so `.metadata` always records `"sent_size":0` even when non-empty attacker data is written.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - `g->qrexec_clipboard == 1` is enabled automatically under Qubes OS defaults for: (a) any HVM with stubdom GUI (`g->domid != g->target_domid` at `xside.c:735-736`), (b) Windows qubes (`rpc-clipboard=1` -> `qubes-guid -Q`), and (c) any standalone qube (Linux PVH or HVM without a template), which can self-enable `rpc-clipboard=1` via `qubes.FeaturesRequest` / `qubes.NotifyTools` (`qubes-core-admin/qubes/ext/windows.py:50-51`, verified live in tracker `docs/audits/entry-points-2026-12-17.md:83`) effective on its next start. Template-based Linux AppVMs cannot self-enable `rpc-clipboard=1` (`qubes/ext/windows.py:32-34`).
  - Requires the user to press `Ctrl+Shift+C` while a window of the attacking qube is focused (while its vchan is stalled, or with `events_max_delay > 0`), followed by a newer clipboard operation in another qube before the attacking qube releases its vchan (same user-interaction bar as QSB-013 and QSB-127).
  - Unverified assumption: `qui/clipboard.py` (`qubes-desktop-linux-manager`) is not included in `/srv/lanes/qubeswave/trees/r43`, so how the dom0 Global Clipboard widget notifies the user when `metadata.sent_size == 0` with `successful == 1` and `qrexec_clipboard == 1` has not been verified from source.
- **Decisive observation for verification:**
  With a `qrexec_clipboard=1` qube (`A`) whose GUI vchan is temporarily stalled while `Ctrl+Shift+C` is delivered at X11 timestamp `T1`, perform a newer copy from qube `B` at `T2 > T1` (so `.bin` holds `B`'s payload and `.metadata` records `xevent_timestamp = T2`). Unblock `A`'s vchan and observe that `/var/run/qubes/qubes-clipboard.bin` is overwritten with `A`'s `qubes.ClipboardCopy` payload (or cleared on non-zero exit), `.metadata` `xevent_timestamp` rewinds from `T2` back to `T1`, and `.metadata` reports `sent_size: 0` despite non-empty `.bin`. After fixing `fetch_qubes_clipboard_using_qrexec()` to check `get_clipboard_xevent_timestamp()` before calling `run_clipboard_rpc()`, the stale `T1` copy must be discarded leaving `B`'s `.bin`, `.source`, and `T2` metadata intact.
- **Duplicate check:**
  - **NEW** (not fixed and not previously reported). Checked `/srv/lanes/qubeswave/history.tsv`, `QSB-013`, `QSB-127`, `ADV:04-MEDIUM-gui-daemon-stale-clipboard-injection.md`, and `/srv/lanes/qubeswave/ref/tracker/docs/audits/entry-points-2026-12-17.md`. QSB-013 and QSB-127 (`qubes-gui-daemon` 4.3.20) fixed `handle_clipboard_data()` and `get_qubes_clipboard()`, but neither bulletin nor any tracker advisory or audit note identified the missing `get_clipboard_xevent_timestamp()` check (or missing `sent_size`) in `fetch_qubes_clipboard_using_qrexec()`.
- **Other tree (`r44`) check:**
  - **YES — same vulnerable code in `r44`** at `qubes-gui-daemon/gui-daemon/xside.c:1258-1285` (`fetch_qubes_clipboard_using_qrexec`) and `1818-1827` (`is_special_keypress`). Additionally in `r44`, `fetch_qubes_clipboard_using_qrexec()` also fails to truncate `QUBES_CLIPBOARD_IMAGE_FILENAME` on text copy (unlike `handle_clipboard_data()` at `r44:1426`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-gui-daemon/gui-daemon/xside.c:fetch_qubes_clipboard_using_qrexec`: checked top hits `paste_qubes_clipboard_using_qrexec` (`xside.c:1207`, protected by caller `is_special_keypress:1616`), `get_qubes_clipboard` (`xside.c:1034`, protected by `is_special_keypress:1616`), `handle_clipboard_data` (`xside.c:1251`, checks `get_clipboard_xevent_timestamp` at `1317`), and `r44` `handle_clipboard_data_image` (`r44/xside.c:1457`, checks `get_clipboard_xevent_timestamp` at `1537`).
  - `qubesidx.py query --tree r43 "clipboard copy overwrite xevent timestamp metadata source file"`: all clipboard timestamp/file writers live exclusively in `qubes-gui-daemon/gui-daemon/xside.c`; `fetch_qubes_clipboard_using_qrexec` is the only clipboard copy/paste path in `xside.c` that omits `get_clipboard_xevent_timestamp()`.
- **Confidence:** `high` — direct, unambiguous omission in source verified against QSB-013/QSB-127 fix in the sibling `handle_clipboard_data()` function in the same file, with both stubdom-GUI HVM default and standalone `FeaturesRequest` paths verified in `r43` and `r44`.

---

## LEAD Q43-D-0004-02 | qubes-gui-daemon/gui-daemon/xside.c:1140 | Unatomic overwrite of `qubes-clipboard.bin` in `run_clipboard_rpc` before updating `.source`/`.metadata` allows `qubes.ClipboardPaste` policy bypass and source-qube spoofing

- **Trust boundary:** `guest -> GuiVM/dom0 -> higher-trust peer qube (e.g., VaultVM/WorkVM)`
- **Call chain:**
  - `qubes-gui-daemon/gui-daemon/xside.c:1595` (`is_special_keypress` -> `fetch_qubes_clipboard_using_qrexec`)
  - `qubes-gui-daemon/gui-daemon/xside.c:1190-1202` (`fetch_qubes_clipboard_using_qrexec` acquires `inter_appviewer_lock`, calls `run_clipboard_rpc(g, CLIPBOARD_COPY)`, and only updates `.source`/`.metadata` or clears clipboard AFTER `run_clipboard_rpc` returns)
  - `qubes-gui-daemon/gui-daemon/xside.c:1113-1174` (`run_clipboard_rpc` immediately opens `/var/run/qubes/qubes-clipboard.bin` with `O_WRONLY|O_CREAT|O_TRUNC` as `qrexec-client` stdout and blocks in `waitpid`)
  - `qubes-gui-daemon/gui-daemon/xside.c:4140-4144` (`dummy_signal_handler` on `SIGTERM`/`SIGUSR1` calls `unset_alive_flag(); _exit(0);` without clearing clipboard or updating `.source`)
  - `qubes-gui-daemon/gui-daemon/xside.c:1503-1538` (`evaluate_clipboard_policy` on later `Ctrl+Shift+V` reads the stale `.source` naming the previous trusted qube)
- **Attacker control and vulnerable code:**
  During `CLIPBOARD_COPY`, `run_clipboard_rpc()` redirects `qrexec-client`'s stdout directly to `/var/run/qubes/qubes-clipboard.bin` (`O_WRONLY|O_CREAT|O_TRUNC`) BEFORE `fetch_qubes_clipboard_using_qrexec()` clears or updates `/var/run/qubes/qubes-clipboard.bin.source` and `.metadata`. The compromised `qrexec_clipboard=1` qube (`A`) controls the bytes written to `qubes.ClipboardCopy`'s stdout and can block indefinitely without exiting.

  Verbatim vulnerable code (`qubes-gui-daemon/gui-daemon/xside.c:1113-1118, 1138-1174, 1190-1202`):
  ```c
        case CLIPBOARD_COPY:
            path_stdin = "/dev/null";
            path_stdout = QUBES_CLIPBOARD_FILENAME;
            service_call = g->in_dom0 ? QREXEC_COMMAND_PREFIX QUBES_SERVICE_CLIPBOARD_COPY :
                QUBES_SERVICE_CLIPBOARD_COPY;
            break;
  ```
  ```c
            /* grant group write */
            old_umask = umask(0007);
            fd = open(path_stdout, O_WRONLY|O_CREAT|O_TRUNC|O_NOCTTY, 0644);
            if (fd < 0) {
                perror("open");
                _exit(1);
            }
            umask(old_umask);
            if (op == CLIPBOARD_COPY) {
                // TODO: Handle qrexec clipboard buffer size overflow gracefully
                rl.rlim_cur = g->clipboard_buffer_size;
                rl.rlim_max = g->clipboard_buffer_size;
                setrlimit(RLIMIT_FSIZE, &rl);
            }
            dup2(fd, 1);
            close(fd);
            ...
            if (g->in_dom0) {
                if ((unsigned)snprintf(domid_str, sizeof(domid_str), "%d", g->target_domid)
                    >= sizeof(domid_str))
                    abort();
                execl(QREXEC_CLIENT_PATH, QREXEC_CLIENT, "-T", "-d", domid_str, service_call, (char*)NULL);
            } else
                execl(QREXEC_CLIENT_VM_PATH, QREXEC_CLIENT_VM, "-T", "--", g->vmname, service_call, (char*)NULL);
            perror("execl");
            _exit(1);
        default:
            waitpid(pid, &status, 0);
  ```
  ```c
    inter_appviewer_lock(g, 1);
    ret = run_clipboard_rpc(g, CLIPBOARD_COPY);
    if (ret) {
        save_clipboard_source_vmname(g->vmname);
        save_clipboard_file_xevent_timestamp(g->last_copy_xevent_time);
        metadata.successful = true;
        save_clipboard_metadata(&metadata);
    } else {
        metadata.successful = false;
        clear_clipboard(&metadata);
    }

    inter_appviewer_lock(g, 0);
  ```

  What goes wrong:
  1. User copies text from a trusted qube `B` (e.g., `personal` or `dom0`). Now `.bin` holds `B`'s text, `.source` holds `"personal"`, and `.metadata` records `vmname: "personal"`, `xevent_timestamp: T_B`, `cleared: 0`. Suppose `qubes.ClipboardPaste` policy allows `personal -> vault` but denies `untrusted-hvm -> vault`.
  2. User presses `Ctrl+Shift+C` in compromised `qrexec_clipboard=1` qube `A` (`untrusted-hvm` or a standalone qube with `rpc-clipboard=1`). `run_clipboard_rpc()` truncates `/var/run/qubes/qubes-clipboard.bin` and streams `A`'s attacker payload directly into it, while `.source` and `.metadata` STILL name `"personal"`.
  3. `A`'s `qubes.ClipboardCopy` flushes its payload to stdout and hangs indefinitely, simultaneously holding `/run/qubes/appviewer.lock` (freezing new/resized windows for all other qubes, Lead `Q43-D-0004-03`) and inducing the user or system to kill `A` or its `qubes-guid`.
  4. When `qubes-guid` receives `SIGTERM` (handled by `dummy_signal_handler` -> `_exit(0)` at `xside.c:4140-4144`) or `SIGKILL` before `waitpid()` returns, neither `save_clipboard_source_vmname(g->vmname)` nor `clear_clipboard(&metadata)` ever executes. Once `A` / `qrexec-client` exits and releases `appviewer.lock`, `/var/run/qubes/qubes-clipboard.bin` contains **`A`'s attacker payload** while `.source` and `.metadata` still attribute it to **`B` (`"personal"` or `"dom0"`)** with timestamp `T_B` and `cleared: 0` (and no new clipboard notification fired).
  5. When the user later presses `Ctrl+Shift+V` in `vault`, `get_clipboard_xevent_timestamp()` accepts `T_B < T_paste`, `evaluate_clipboard_policy()` reads `.source = "personal"` and evaluates `personal -> vault` (**ALLOW** — bypassing the `untrusted-hvm -> vault` **DENY** rule!), and `get_qubes_clipboard()` delivers `A`'s payload to `vault`!
  6. Note a weaker sibling error path in `handle_clipboard_data()` (`xside.c:1345-1358`): if `fwrite` or `fclose` fails (e.g., `/run` `ENOSPC`), it jumps to `goto error;` without calling `clear_clipboard()`, leaving truncated/partial `.bin` paired with the old `.source`.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Requires `A` to have `g->qrexec_clipboard == 1` (default for stubdom-GUI HVMs, Windows qubes, or standalone qubes that self-enable `rpc-clipboard=1` via `qubes.FeaturesRequest`).
  - Requires a prior unpasted copy from trusted qube `B` in `/var/run/qubes/qubes-clipboard.bin` (so `.source` = `B` and `.metadata` is non-cleared), followed by user `Ctrl+Shift+C` in `A`, followed by `qubes-guid` for `A` being terminated (`SIGTERM`/`SIGKILL`) while `qrexec-client` is still running (before `qrexec-client` exits with non-zero status).
  - Unverified assumption: On `qvm-kill A`, whether `qvm-start-daemon` sends `SIGTERM` to `qubes-guid` before Xen domain destruction closes `qrexec-client`'s vchan (race window) vs. manual `kill`/`pkill qubes-guid` (deterministic) has not been verified live because `qvm-start-daemon` (in `qubes-core-admin-client`) is not present in `/srv/lanes/qubeswave/trees/r43`. Likewise, whether `qui-clipboard` reads `qubes-clipboard.bin` without taking `/run/qubes/appviewer.lock` (which would expose the `.bin`/`.source` mismatch immediately even without killing `qubes-guid`) is unverified because `qui/clipboard.py` is not in the tree.
- **Decisive observation for verification:**
  Copy `"trusted"` from qube `B` (verify `.source` == `B`). Trigger `Ctrl+Shift+C` in `qrexec_clipboard=1` qube `A` whose `qubes.ClipboardCopy` writes `"attacker-payload"` to stdout, flushes, and sleeps. Confirm `/var/run/qubes/qubes-clipboard.bin` now contains `"attacker-payload"` while `.source` still contains `B` and `.metadata` still names `B`. Send `SIGTERM` to `A`'s `qubes-guid` and kill `A` (releasing `appviewer.lock`). Press `Ctrl+Shift+V` in target qube `C` where `qubes.ClipboardPaste` policy allows `B -> C` and denies `A -> C`: observe that `evaluate_clipboard_policy()` permits the paste and `C` receives `"attacker-payload"`. After fixing `run_clipboard_rpc()` / `fetch_qubes_clipboard_using_qrexec()` to write into a temporary file (or clear `.source`/`.bin` first) and atomically rename only after `run_clipboard_rpc` succeeds, killing `qubes-guid` mid-RPC must never leave `A`'s bytes paired with `B`'s `.source`.
- **Duplicate check:**
  - **NEW** (not fixed and not previously reported). Checked `/srv/lanes/qubeswave/history.tsv`, all QSBs, and `/srv/lanes/qubeswave/ref/tracker/`. Neither `docs/audits/entry-points-2026-12-17.md` nor `ADV:04` noted the unatomic `.bin` overwrite vs `.source`/`.metadata` desynchronization or the resulting `qubes.ClipboardPaste` policy bypass when `qubes-guid` terminates during a hung `run_clipboard_rpc(CLIPBOARD_COPY)`.
- **Other tree (`r44`) check:**
  - **YES — same vulnerable code in `r44`** at `qubes-gui-daemon/gui-daemon/xside.c:1184-1285` (`run_clipboard_rpc` and `fetch_qubes_clipboard_using_qrexec`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-gui-daemon/gui-daemon/xside.c:run_clipboard_rpc`: checked `handle_clipboard_data` (`xside.c:1345-1362`, same write-`.bin`-before-updating-`.source` ordering on `fwrite`/`fclose` error, though in-memory write does not wait on guest RPC), `r44` `handle_clipboard_data_image` (`r44/xside.c:1559-1581`, same non-atomic ordering on I/O error), and `qubes-core-qrexec/libqrexec/exec.c:execute_qubes_rpc_command` (no shared clipboard state).
  - `qubesidx.py query --tree r43 "open O_TRUNC write file before saving metadata or source vmname"`: checked top hits `save_clipboard_source_vmname` (`xside.c:844`), `save_clipboard_metadata` (`xside.c:861`), `clear_clipboard` (`xside.c:985`), and `qubes-core-admin/qubes/utils.py:replace_file` (`qubes/utils.py:244`, uses safe temp-file + atomic `os.replace`, showing the expected pattern absent in `xside.c`).
- **Confidence:** `medium` — the inconsistent on-disk state (`.bin` holding `A`'s bytes while `.source`/`.metadata` hold `B`) and `SIGTERM -> _exit(0)` skipping cleanup are 100% certain from source in both `r43` and `r44`; confidence is `medium` rather than `high` only because whether `qvm-kill` wins the `SIGTERM`-vs-vchan-EOF race against `qrexec-client` (or whether `qui-clipboard` reads `.bin` without `appviewer.lock`) requires checking `qvm-start-daemon` / `qui-clipboard` outside this source tree.

---

## LEAD Q43-D-0004-03 | qubes-gui-daemon/gui-daemon/xside.c:1190 | Global `/run/qubes/appviewer.lock` held across unbounded guest clipboard RPC (copy and paste) and inherited without `O_CLOEXEC`, deadlocking all qubes' GUIs

- **Trust boundary:** `guest -> GuiVM/dom0 -> all other running qubes (cross-qube GUI availability)`
- **Call chain:**
  - Copy path: `is_special_keypress` (`xside.c:1595`) -> `fetch_qubes_clipboard_using_qrexec` (`xside.c:1190` takes `inter_appviewer_lock(g, 1)`, line `1191` calls `run_clipboard_rpc(g, CLIPBOARD_COPY)`) -> `run_clipboard_rpc` (`xside.c:1129-1173` forks `qrexec-client` / `qrexec-client-vm` and blocks in `waitpid(pid, &status, 0)`).
  - Paste path: `is_special_keypress` (`xside.c:1615` takes `inter_appviewer_lock(g, 1)`, line `1642` calls `paste_qubes_clipboard_using_qrexec(g, ev->time)`) -> `paste_qubes_clipboard_using_qrexec` (`xside.c:1229` calls `run_clipboard_rpc(g, CLIPBOARD_PASTE)`) -> `run_clipboard_rpc` (`xside.c:1129-1173` blocks in `waitpid`).
  - Non-qrexec paste path: `is_special_keypress` (`xside.c:1615-1663` holds `inter_appviewer_lock(g, 1)` across `real_write_message` at `xside.c:1658-1659` -> `write_data` -> `double_buffer_append` in `gui-common/double-buffer.c:48-70`, which calls blocking `system("/usr/bin/xmessage ...")` if the target qube stops reading its vchan and the buffer exceeds `BUFFER_SIZE_MAX = 10000000`).
  - Victim contention site: every other qube's `qubes-guid` blocks on `flock(g->inter_appviewer_lock_fd, LOCK_EX)` in `qubes_xcb_send_xen_fd` (`xside.c:3737`, called on every `MSG_WINDOW_DUMP` / `MSG_MFNDUMP` when creating or resizing windows) and in `handle_clipboard_data` / `is_special_keypress` (`xside.c:1316, 1615`).
  - Lock FD inheritance site: `mkghandles` (`xside.c:747-748`) opens `/run/qubes/appviewer.lock` with `O_RDWR | O_CREAT` (**no `O_CLOEXEC`**).
- **Attacker control and vulnerable code:**
  A compromised HVM/Windows/standalone qube with `g->qrexec_clipboard == 1` accepts the qrexec data vchan connection (bypassing `qrexec-client`'s 10-second `connection_timeout` at `qubes-core-qrexec/daemon/qrexec-client.c:175,406-423`, after which `handshake_and_go` has no timeout) and keeps `qubes.ClipboardCopy` or `qubes.ClipboardPaste` open indefinitely.

  Verbatim vulnerable code (`qubes-gui-daemon/gui-daemon/xside.c:1165-1174`, `1190-1203`, `1229-1237`, `1615-1665`):
  ```c
            if (g->in_dom0) {
                if ((unsigned)snprintf(domid_str, sizeof(domid_str), "%d", g->target_domid)
                    >= sizeof(domid_str))
                    abort();
                execl(QREXEC_CLIENT_PATH, QREXEC_CLIENT, "-T", "-d", domid_str, service_call, (char*)NULL);
            } else
                execl(QREXEC_CLIENT_VM_PATH, QREXEC_CLIENT_VM, "-T", "--", g->vmname, service_call, (char*)NULL);
            perror("execl");
            _exit(1);
        default:
            waitpid(pid, &status, 0);
    }
    return WIFEXITED(status) && WEXITSTATUS(status) == 0;
  ```
  ```c
    inter_appviewer_lock(g, 1);
    ret = run_clipboard_rpc(g, CLIPBOARD_COPY);
    ...
    inter_appviewer_lock(g, 0);
  ```
  ```c
        inter_appviewer_lock(g, 1);
        ...
        if (g->qrexec_clipboard) {
            int ret = paste_qubes_clipboard_using_qrexec(g, ev->time);
            ...
        } else {
            ...
            get_qubes_clipboard(g, &data, &len, ev->time);
            if (len > 0) {
                ...
                real_write_message(g->vchan, (char *) &hdr, sizeof(hdr),
                        data, len);
                free(data);
            }
        }
        inter_appviewer_lock(g, 0);
  ```

  What goes wrong:
  1. **Cross-qube GUI deadlock:** While `run_clipboard_rpc` blocks in `waitpid`, every other qube's `qubes-guid` deadlocks in `inter_appviewer_lock(g, 1)` on its next window map, resize, or clipboard operation.
  2. **New compounding detail — `O_CLOEXEC` missing on `inter_appviewer_lock_fd` (`xside.c:747`):** Because `g->inter_appviewer_lock_fd` is opened without `O_CLOEXEC` and never closed in `run_clipboard_rpc`'s child branch, `qrexec-client` (or `qrexec-client-vm`) inherits the open file description holding the `flock(LOCK_EX)`. Consequently, killing the hung `qubes-guid` alone does **not** release `/run/qubes/appviewer.lock`; the global deadlock persists until the orphaned `qrexec-client` process is also terminated or the attacking VM is destroyed.
  3. **New compounding detail — unchecked `waitpid` and uninitialized `status` (`xside.c:1109, 1171-1173`):** `int status;` is uninitialized and `waitpid(pid, &status, 0)` return value is not checked or retried on `EINTR` (unlike `evaluate_clipboard_policy_domU` at `xside.c:1400-1401`), reading uninitialized stack memory if `waitpid` fails.
  4. **Paste-direction uncleared clipboard:** On `CLIPBOARD_PASTE`, `paste_qubes_clipboard_using_qrexec()` only calls `clear_clipboard(&metadata)` after `run_clipboard_rpc()` returns (`xside.c:1229-1236`), so if `qubes-guid` is killed while the paste hangs, the sensitive clipboard remains uncleared on disk.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - For the qrexec-clipboard deadlock: attacking qube has `g->qrexec_clipboard == 1` (default for stubdom-GUI HVMs via `xside.c:735-736`, Windows qubes, or any standalone qube self-enabling `rpc-clipboard=1` via `qubes.FeaturesRequest` at `qubes/ext/windows.py:50-51`), and the user presses `Ctrl+Shift+C` or `Ctrl+Shift+V` in that qube.
  - For the non-qrexec paste `xmessage` deadlock: any GUI qube stops reading its vchan until dom0's `double-buffer` exceeds 10 MB and the user presses `Ctrl+Shift+V` into it.
  - Availability-only impact (no confidentiality or integrity break on its own, though the deadlock directly triggers the user/system kill condition exploited by Lead `Q43-D-0004-02`).
- **Decisive observation for verification:**
  Trigger `Ctrl+Shift+C` (or `Ctrl+Shift+V`) on a `qrexec_clipboard=1` qube whose `qubes.ClipboardCopy`/`qubes.ClipboardPaste` hangs; verify in dom0 that `/proc/<qrexec-client-pid>/fd` inherits `/run/qubes/appviewer.lock`, that sending `SIGKILL` to `qubes-guid` alone leaves the `FLOCK` held by `qrexec-client` in `/proc/locks`, and that opening a new window in an unrelated AppVM remains blocked in `flock` until `qrexec-client` is terminated. After fixing (opening `appviewer.lock` with `O_CLOEXEC`, not holding `inter_appviewer_lock` across `run_clipboard_rpc` or `real_write_message`, adding a bounded RPC timeout, and checking `waitpid`), new windows in other qubes must map immediately even while the guest's clipboard RPC hangs.
- **Duplicate check:**
  - **PARTIALLY REPORTED IN TRACKER, UNFIXED UPSTREAM.** The copy-direction `/run/qubes/appviewer.lock` stall (including standalone `FeaturesRequest` escalation to `rpc-clipboard=1`) and the `double_buffer_append` `xmessage` stall under lock were previously documented and live-verified in `/srv/lanes/qubeswave/ref/tracker/docs/audits/entry-points-2026-12-17.md:83-90` (classified `bug:low`, availability only, not yet patched upstream). The missing `O_CLOEXEC` lock-FD inheritance in `qrexec-client` (surviving `qubes-guid` kill), unchecked `waitpid`/uninitialized `status`, and paste-direction uncleared clipboard on kill are new details.
- **Other tree (`r44`) check:**
  - **YES — same vulnerable code in `r44`** at `qubes-gui-daemon/gui-daemon/xside.c:747` (no `O_CLOEXEC`), `1184-1255` (`run_clipboard_rpc`), `1258-1285` (`fetch_qubes_clipboard_using_qrexec`), `1288-1319` (`paste_qubes_clipboard_using_qrexec`), and `1842-1917` (`is_special_keypress`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-gui-daemon/gui-daemon/xside.c:paste_qubes_clipboard_using_qrexec`: checked `evaluate_clipboard_policy_domU` (`xside.c:1371-1408`, forks `qrexec-client-vm` under `inter_appviewer_lock` and inherits `appviewer.lock` FD too, but talks to trusted `@adminvm` `policy.EvalGUI` which returns immediately with `just_evaluate=True` rather than to an untrusted guest) and `qubes_xcb_send_xen_fd` (`xside.c:3737-3785`, holds `inter_appviewer_lock` only across local Xorg `xcb_shm_attach_fd_checked` sync).
  - `qubesidx.py query --tree r43 "flock lock held across fork waitpid qrexec-client"`: checked `qubes-core-qrexec/libqrexec/exec.c:do_fork_exec` (`exec.c:249-300`, uses `SOCK_CLOEXEC`/`O_CLOEXEC` and holds no cross-VM flock) and `qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:_lock` (holds flock only over local policy file write, no guest wait). No sibling cross-VM lock-over-guest-RPC pattern found in other `r43` repos.
- **Confidence:** `high` — lock hold verified directly in source (and copy direction previously reproduced live on bare-metal Qubes 4.3.2 in `entry-points-2026-12-17.md`), and missing `O_CLOEXEC` on `open("/run/qubes/appviewer.lock", O_RDWR | O_CREAT, 0660)` at `xside.c:747` plus unchecked `waitpid` at `xside.c:1171` are directly confirmed in both `r43` and `r44`.
