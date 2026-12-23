# Findings: Chunk Q44-G-0008

Target: `qubes-gui-daemon/gui-daemon/xside.c:896-1765` (`r44`, 17 functions, 870 lines).

## LEAD Q44-G-0008-01 | qubes-gui-daemon/gui-daemon/xside.c:1258 | Missing QSB-13/QSB-127 xevent timestamp check in fetch_qubes_clipboard_using_qrexec allows stale global clipboard overwrite and timestamp rewind

- **Trust boundary & call chain**:
  - Boundary: `guest -> dom0/GuiVM -> target qube` (cross-qube clipboard integrity bypass / QSB-13 & QSB-127 regression in the qrexec-clipboard path; also `stubdom -> dom0/GuiVM -> target qube`).
  - Call chain:
    - `main` (`qubes-gui-daemon/gui-daemon/xside.c:5428`) -> `process_xevent` -> `process_xevent_keypress` (`xside.c:1938`) -> `is_special_keypress` (`xside.c:1815-1825`, sets `g->last_copy_xevent_time = ev->time` at `L1820` without checking existing clipboard timestamp) -> `fetch_qubes_clipboard_using_qrexec` (`xside.c:1258-1285`) -> `run_clipboard_rpc(g, CLIPBOARD_COPY)` (`xside.c:1184-1255`).
    - Stalling mechanism (direct vchan with `-Q` or compromised stubdom): `main` (`xside.c:5432`) -> `handle_message` (`xside.c:4277`) -> `read_data` (`gui-common/txrx-vchan.c:94-108`) -> `wait_for_vchan_or_argfd_once(vchan, -1, 1000)` (`txrx-vchan.c:99`, passes `fd = -1`, stopping X11 `xfd` event draining while X11 `KeyPress` events queue in the socket).
    - Self-enabling `-Q` (`g->qrexec_clipboard = 1`) for standalone/template qubes: `qubes-core-admin/qubes/ext/windows.py:29-51` accepts `os=Windows` + `qrexec=1` via `qubes.FeaturesRequest` from any VM without a template and sets `vm.features["rpc-clipboard"] = True`, causing dom0 to launch `qubes-guid -Q` with a direct guest vchan (`xside.c:4831`). HVM stubdom qubes also enable `g->qrexec_clipboard = 1` automatically at `xside.c:735-736` (`if (g->domid != g->target_domid)`).

- **Attacker control, vulnerable code, and impact**:
  - Attacker controls vchan read pacing (for `-Q` standalone/template VMs or compromised stubdoms) and the stdout payload and exit status of `qubes.ClipboardCopy`.
  - Vulnerable code (`qubes-gui-daemon/gui-daemon/xside.c:1258-1285`):
    ```c
    /* This is specific to Microsoft Windows and non-X11 compliant OS */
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
  - Unlike `handle_clipboard_data` (`xside.c:1398-1413`) and `handle_clipboard_data_image` (`xside.c:1537-1551`), `fetch_qubes_clipboard_using_qrexec` never calls `get_clipboard_xevent_timestamp()` before truncating/overwriting `QUBES_CLIPBOARD_FILENAME` (via `run_clipboard_rpc`, `xside.c:1222`), updating `.source`/`.metadata`, or calling `clear_clipboard(&metadata)` on error (`xside.c:1280`).
  - If a compromised `-Q` qube (or compromised stubdom) stalls its GUI vchan mid-message when the user presses `Ctrl+Shift+C` at X11 time `T1`, that `KeyPress` remains buffered on `xfd` while the user switches to a trusted qube and copies at `T2 > T1` (or pastes/clears at `T3 > T2`). When the attacker releases the withheld vchan byte, `qubes-guid` processes the stale `T1` keypress and calls `fetch_qubes_clipboard_using_qrexec`:
    1. On `ret != 0`, it overwrites `/var/run/qubes/qubes-clipboard.bin` with attacker-chosen data, replaces `.source`, and rewinds `.metadata`'s `xevent_timestamp` backwards from `T2`/`T3` to `T1`, so the user's subsequent paste at `T4 > T1` passes `is_special_keypress`'s timestamp check (`T1 - T4 >= 2^31`) and pastes the attacker's text into the destination qube (subject to `qubes.ClipboardPaste` policy, which defaults to `ask` -> allowed on `Ctrl+Shift+V` in `common/90-default-gui-daemon.policy:10`).
    2. On `ret == 0`, it calls `clear_clipboard(&metadata)` with stale `T1`, wiping the newer `T2` clipboard and rewinding `.metadata`'s `xevent_timestamp` backwards to `T1`.
  - Secondary defects in the same function:
    - On success (`xside.c:1273-1278`), it does not truncate `QUBES_CLIPBOARD_IMAGE_FILENAME` (unlike `handle_clipboard_data` at `xside.c:1426-1429`), leaving any previously copied sensitive image bytes on disk in `/var/run/qubes/qubes-clipboard.bin.image`.
    - It never populates `metadata.sent_size` and does not call `clear_clipboard` when `qubes.ClipboardCopy` exits 0 with 0 bytes.

- **Preconditions & unverified assumptions**:
  - Target qube uses `g->qrexec_clipboard = 1` (default for HVM stubdom qubes via `xside.c:735-736`; also reachable by any standalone/template qube on Qubes defaults by setting `os=Windows` + `qrexec=1` via `qubes.FeaturesRequest` and waiting for next VM start, as confirmed in `qubes/ext/windows.py:29-51`).
  - User presses `Ctrl+Shift+C` in the attacker qube while its vchan is stalled (or while `inter_appviewer_lock` delays lock acquisition past a newer copy), then copies from another qube (or pastes) before the attacker releases its vchan stall, and subsequently pastes into a victim qube allowed by `qubes.ClipboardPaste` policy (note dom0 shows a clipboard notification naming the source qube).
  - Unverified assumption: for an HVM stubdom qube where the stubdom itself is not compromised, the HVM guest does not directly control the GUI vchan (only `inter_appviewer_lock` contention could reorder lock acquisition); for `-Q` standalone/template VMs with direct guest vchan, the guest directly controls vchan pacing.

- **Decisive verification observation**:
  - With a `-Q` qube's `qubes-guid` paused in `read_data()` on a partial vchan message, send a `Ctrl+Shift+C` X11 event with timestamp `T1`, complete a normal copy from a second qube at `T2 > T1` (verifying `.metadata` has `xevent_timestamp = T2` and `.bin` has the second qube's text), then finish the stalled vchan message. Observe that `/var/run/qubes/qubes-clipboard.bin` is overwritten by the first qube's `qubes.ClipboardCopy` output and `.metadata`'s `xevent_timestamp` rewinds from `T2` back to `T1` (whereas `handle_clipboard_data` discards the stale `T1` copy and preserves `T2`). Also observe that when `.image` previously held non-empty bytes, a successful `fetch_qubes_clipboard_using_qrexec` leaves `.image` non-zero in size.

- **Duplicate check**:
  - **New** (`0` hits for `fetch_qubes_clipboard_using_qrexec` in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`). QSB-013 and QSB-127 fixed this timestamp-injection class in `handle_clipboard_data` and `handle_clipboard_data_image` (and `is_special_keypress` paste), but missed `fetch_qubes_clipboard_using_qrexec`.

- **`r43` parity**:
  - **Yes**: `r43` has identical vulnerable code in `qubes-gui-daemon/gui-daemon/xside.c:1177-1204` (the missing `.image` truncation is `r44`-only because image clipboard was added in `r44`).

- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-gui-daemon/gui-daemon/xside.c:fetch_qubes_clipboard_using_qrexec` checked top hits: `paste_qubes_clipboard_using_qrexec` (`xside.c:1288`, caller `is_special_keypress:1843` already checks `get_clipboard_xevent_timestamp`), `get_qubes_clipboard` (`xside.c:1048`, paste-side, checked by `is_special_keypress:1843`), `run_clipboard_rpc` (`xside.c:1184`), `get_qubes_clipboard_image` (`xside.c:1131`, checked by `is_special_keypress:1843`), `handle_clipboard_data` (`xside.c:1332`, has check at `L1398`), `evaluate_clipboard_policy*`.
  - `qubesidx.py query "clipboard metadata xevent timestamp ordering QSB-13 QSB-127 overwrite"` checked top hits: all 8 hits are in `qubes-gui-daemon/gui-daemon/xside.c`; `handle_clipboard_data` (`L1398`) and `handle_clipboard_data_image` (`L1537`) and `is_special_keypress` (`L1843`) all perform the check; `fetch_qubes_clipboard_using_qrexec` (`L1258`) is the sole omission.

- **Confidence**:
  - **high** — direct source verification shows the missing `get_clipboard_xevent_timestamp()` check in `fetch_qubes_clipboard_using_qrexec`, the `read_data(..., fd=-1)` X11-stalling behavior in `txrx-vchan.c:99`, and the `qubes.FeaturesRequest` `-Q` enablement in `qubes-core-admin/qubes/ext/windows.py:29-51`.

---

## LEAD Q44-G-0008-02 | qubes-gui-daemon/gui-daemon/xside.c:1184 | Holding global inter_appviewer_lock across unbounded waitpid in run_clipboard_rpc lets an untrusted VM deadlock GUI window mapping and clipboard across all qubes

- **Trust boundary & call chain**:
  - Boundary: `guest -> dom0/GuiVM` (cross-boundary persistent denial of service freezing window creation/resizing and global clipboard for all other qubes).
  - Call chains:
    - Copy: `is_special_keypress` (`xside.c:1822`) -> `fetch_qubes_clipboard_using_qrexec` (`xside.c:1271`, acquires `inter_appviewer_lock(g, 1)`) -> `run_clipboard_rpc(g, CLIPBOARD_COPY)` (`xside.c:1184-1255`, blocks at `waitpid(pid, &status, 0)` `L1253`).
    - Paste: `is_special_keypress` (`xside.c:1842`, acquires `inter_appviewer_lock(g, 1)` -> `L1896`) -> `paste_qubes_clipboard_using_qrexec` (`xside.c:1288-1319`) -> `run_clipboard_rpc(g, CLIPBOARD_PASTE)` (`xside.c:1184-1255`, blocks at `waitpid` `L1253`).
    - Contended victim paths in EVERY other qube's `qubes-guid`: `qubes_xcb_send_xen_fd` (`xside.c:3991`, called on every `MSG_MFNDUMP`/`MSG_WINDOW_DUMP` window map/resize), `handle_clipboard_data` (`xside.c:1397`), `handle_clipboard_data_image` (`xside.c:1536`), `is_special_keypress` paste (`xside.c:1842`), all blocking in `flock(g->inter_appviewer_lock_fd, LOCK_EX)` (`xside.c:3956`) on `/run/qubes/appviewer.lock`.

- **Attacker control, vulnerable code, and impact**:
  - An untrusted HVM/stubdom qube (or standalone/template qube with `rpc-clipboard=1` / `-Q`) controls its `qubes.ClipboardCopy` and `qubes.ClipboardPaste` qrexec service handlers and can hold the qrexec data vchan open indefinitely without exiting.
  - Vulnerable code (`qubes-gui-daemon/gui-daemon/xside.c:1244-1255`, `1271-1283`, `1310-1318`):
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
    and `fetch_qubes_clipboard_using_qrexec` (`xside.c:1271-1272`):
    ```c
    inter_appviewer_lock(g, 1);
    ret = run_clipboard_rpc(g, CLIPBOARD_COPY);
    ```
    and `paste_qubes_clipboard_using_qrexec` (`xside.c:1310`, entered with `inter_appviewer_lock` held from `xside.c:1842`):
    ```c
    ret = run_clipboard_rpc(g, CLIPBOARD_PASTE);
    ```
  - Verified in `qubes-core-qrexec/daemon/qrexec-client.c:406-423` and `qubes-core-qrexec/libqrexec/process_io.c:207-383`: `connection_timeout` (10s) only bounds initial vchan handshake; once the VM's `qrexec-agent` accepts the connection, `qrexec_process_io` runs with no execution timeout until the remote service exits.
  - While `run_clipboard_rpc` waits indefinitely in `waitpid`, `/run/qubes/appviewer.lock` stays exclusively locked (and the lock FD is also inherited across `fork`/`exec` by `qrexec-client` because `open("/run/qubes/appviewer.lock", ...)` at `xside.c:747` omits `O_CLOEXEC`). Every other qube's `qubes-guid` deadlocks in `qubes_xcb_send_xen_fd` (`xside.c:3991`) on its next window open/resize and on any global clipboard operation until the stalling qube or `qrexec-client` is manually killed.
  - Secondary code defects in `run_clipboard_rpc`:
    - `int status;` (`xside.c:1190`) is uninitialized and `waitpid(pid, &status, 0)` (`xside.c:1253`) does not check its return value or retry on `EINTR` (contrast `evaluate_clipboard_policy_domU` `xside.c:1621`); on any `waitpid` error, `WIFEXITED(status)` reads uninitialized stack memory and returns while `qrexec-client` is still running and writing to `QUBES_CLIPBOARD_FILENAME`.
    - `open(path_stdout, ..., 0644)` under `umask(0007)` (`xside.c:1221-1222`) yields `0640` instead of group-writable `0660`/`0664`.

- **Preconditions & unverified assumptions**:
  - Target qube uses `g->qrexec_clipboard = 1` (default for HVM stubdom qubes, Windows/QWT qubes, or any standalone/template qube that requests `rpc-clipboard=1` via `qubes.FeaturesRequest`).
  - User presses `Ctrl+Shift+C` or `Ctrl+Shift+V` once while a window of the compromised qube has focus.
  - Killing the hanging qube or `qrexec-client` releases the lock (availability-only impact).

- **Decisive verification observation**:
  - Configure a `qubes.ClipboardCopy` or `qubes.ClipboardPaste` handler inside a `-Q` / HVM qube to sleep without exiting; press `Ctrl+Shift+C` (or `Ctrl+Shift+V`) in that qube; then attempt to launch a new GUI window in an unrelated AppVM (e.g. `work`). Observe `qubes-guid` of the attacker qube blocked in `do_wait` holding `FLOCK WRITE` on `/run/qubes/appviewer.lock` (also open in child `qrexec-client`), and `qubes-guid` of the unrelated AppVM blocked in `flock` (`locks_lock_inode_wait`) so its new window never maps until the attacker qube's RPC exits or is killed.

- **Duplicate check**:
  - **Already recorded in tracker, unfixed in `r44` and `r43`**: `/srv/lanes/qubeswave/ref/tracker/docs/audits/entry-points-2026-12-17.md:81-112` ("A qube can hold the shared GUI lock", rated `bug:low`, verified live on Qubes OS 4.3.2 on the copy path). The paste path (`paste_qubes_clipboard_using_qrexec`), inherited `inter_appviewer_lock_fd` without `O_CLOEXEC`, and uninitialized `status` / unchecked `waitpid` are newly detailed here.

- **`r43` parity**:
  - **Yes**: `r43` has identical code in `qubes-gui-daemon/gui-daemon/xside.c:1103-1238`.

- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-gui-daemon/gui-daemon/xside.c:run_clipboard_rpc` checked top hits: `fetch_qubes_clipboard_using_qrexec` (`xside.c:1258`, affected), `paste_qubes_clipboard_using_qrexec` (`xside.c:1288`, affected), `evaluate_clipboard_policy_dom0` (`xside.c:1647`, talks only to trusted dom0 `policy.EvalSimple`), `evaluate_clipboard_policy_domU` (`xside.c:1590`, talks only to trusted `@adminvm` `policy.EvalGUI` and retries `waitpid` on `EINTR`), `libqrexec/exec.c:execute_qubes_rpc_command` / `execute_parsed_qubes_rpc_command` (no shared lock).
  - `qubesidx.py query "flock lock held across blocking waitpid fork qrexec untrusted VM"` checked top hits: `inter_appviewer_lock` (`xside.c:3949`), `get_boot_lock` (`xside.c:5180`, per-domid boot lock), `policy.RegisterArgument:_lock` (dom0-only local lock), `do_fork_exec` / `handle_just_exec` (no shared lock held across untrusted VM I/O). Also note the sibling lock-hold path in `is_special_keypress` (`xside.c:1842,1891`) -> `double_buffer_append` (`gui-common/double-buffer.c:48-67`, already noted in `entry-points-2026-12-17.md:89` and `QubesOS/qubes-gui-daemon#190`).

- **Confidence**:
  - **high** — verified end-to-end across `xside.c`, `qrexec-client.c`, and `libqrexec/process_io.c`, and previously confirmed live on Qubes OS 4.3.2 (`entry-points-2026-12-17.md:93-110`).

---

## LEAD Q44-G-0008-03 | qubes-gui-daemon/gui-daemon/xside.c:1517 | Unsolicited MSG_CLIPBOARD_DATA_IMAGE allocates and reads up to 32-64 MiB in dom0/GuiVM before checking g->clipboard_requested

- **Trust boundary & call chain**:
  - Boundary: `guest -> dom0/GuiVM` (unsolicited per-qube memory pinning and allocation churn in dom0 or a memory-constrained GuiVM, zero user interaction).
  - Call chain: `main` (`xside.c:5432`) -> `handle_message` (`xside.c:4291-4293`) -> `handle_clipboard_data_image` (`xside.c:1457-1586`).

- **Attacker control, vulnerable code, and impact**:
  - Any untrusted qube negotiating GUI protocol 1.9 (`QUBES_GUID_MIN_CLIPBOARD_IMAGE`, default on R4.4) can send unsolicited `MSG_CLIPBOARD_DATA_IMAGE` messages at any time with `g->clipboard_requested == 0`, controlling `untrusted_len`, `untrusted_img.width`, `untrusted_img.height`, payload bytes, and vchan transmission pace.
  - Vulnerable code (`qubes-gui-daemon/gui-daemon/xside.c:1506-1529`):
    ```c
    if (untrusted_data_sz > g->clipboard_image_buffer_size) {
        metadata.oversized_request = true;
        if (g->log_level > 0)
            fprintf(stderr, "clipboard image len %zu exceeds VM's allowed!\n",
                untrusted_data_sz);
    }

    if (metadata.oversized_request) {
        discard_vchan_data(g->vchan, untrusted_data_sz);
        untrusted_data = NULL;
        untrusted_data_sz = 0;
    } else {
        untrusted_data = malloc(untrusted_data_sz);
        if (!untrusted_data) {
            perror("malloc");
            exit(1);
        }
        read_data(g->vchan, untrusted_data, untrusted_data_sz);
    }

    if (!g->clipboard_requested) {
        free(untrusted_data);
        fprintf(stderr, "received clipboard image data when not requested\n");
        return;
    }
    ```
  - Because `if (!g->clipboard_requested)` is checked only **after** `malloc(untrusted_data_sz)` and `read_data()`, a compromised qube can send a `MSG_CLIPBOARD_DATA_IMAGE` header for e.g. `4096x2048` (`untrusted_data_sz = 33,554,432` = `32 MiB`, the default `DEFAULT_CLIPBOARD_IMAGE_BUFFER_SIZE`, or up to `64 MiB` if `max_clipboard_image_size` is raised), write `33,554,431` non-zero bytes to fault in all 8,192 physical pages in dom0/GuiVM RAM, and withhold the last byte indefinitely so `qubes-guid` holds 32-64 MiB of resident physical RAM permanently per qube without any user clipboard copy. Alternatively, it can stream unsolicited 32 MiB images in a tight loop to churn dom0/GuiVM `mmap`/page-fault/`munmap` bandwidth.
  - Checking `if (metadata.oversized_request || !g->clipboard_requested)` before allocating would drain unsolicited image payloads through `discard_vchan_data` (`xside.c:1321-1326`) using a 256-byte stack buffer (zero heap allocation).
  - Note: `handle_clipboard_data` (`xside.c:1373-1391`) has the same ordering bug, but only at 64 KB default / 256 KB max (`512x` smaller footprint).

- **Preconditions & unverified assumptions**:
  - Qubes OS R4.4 default (`qubes-gui-daemon` protocol 1.9, `DEFAULT_CLIPBOARD_IMAGE_BUFFER_SIZE = 33554432`, `qubes-gui-common/include/qubes-gui-protocol.h:116`).
  - Zero user interaction required.
  - Impact depends on available memory in dom0/GuiVM: a single qube is capped at `g->clipboard_image_buffer_size` (32 MiB default, 64 MiB max), so causing OOM requires either a low-RAM GuiVM (typically ~400 MiB) or multiple compromised qubes pinning 32 MiB each.

- **Decisive verification observation**:
  - Without pressing `Ctrl+Shift+C` (`g->clipboard_requested == 0`), send a `MSG_CLIPBOARD_DATA_IMAGE` header (`4096x2048`, `untrusted_len = 33554440`) followed by `33,554,431` non-zero bytes from a test guest over GUI vchan and pause before the last byte. Observe `VmRSS` of the target `qubes-guid` process in dom0/GuiVM jump by ~32 MiB and stay pinned indefinitely until the final byte is sent, whereas after gating allocation on `g->clipboard_requested` (draining via `discard_vchan_data`), `VmRSS` does not increase.

- **Duplicate check**:
  - **New** (`0` hits for `handle_clipboard_data_image` or `clipboard_image_buffer_size` in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`). Distinct from `QubesOS/qubes-gui-daemon#190`, which addresses `BUFFER_SIZE_MAX = 10000000` crashing paste in `double-buffer.c`.

- **`r43` parity**:
  - **No**: `handle_clipboard_data_image` and protocol 1.9 image clipboard do not exist in `r43` (only the 64-256 KB text `handle_clipboard_data` variant exists in `r43`).

- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-gui-daemon/gui-daemon/xside.c:handle_clipboard_data_image` checked top hits: `handle_clipboard_data` (`xside.c:1332`, same ordering at 64-256 KB scale), `get_qubes_clipboard_image` (`xside.c:1131`, paste-side, user-triggered), `clipboard_holds_image` (`xside.c:1117`), `get_qubes_clipboard` (`xside.c:1048`), `clear_clipboard` (`xside.c:994`).
  - `qubesidx.py query "malloc untrusted_len read_data vchan before checking requested flag discard"` checked top hits: `discard_vchan_data` (`xside.c:1321`), `txrx-vchan.c:read_data`, `qubes-linux-utils/qrexec-lib/unpack.c:discard_data` (fixed buffer drain), `qubes-core-qubesdb/daemon/db-cmds.c:discard_data` (fixed buffer drain), `vchan-socket-proxy.c:discard_buffers` (ring buffer); none of the other checked handlers allocate multi-megabyte buffers for unsolicited/discarded messages.

- **Confidence**:
  - **medium** — the unsolicited 32-64 MiB allocation before `!g->clipboard_requested` is directly verified in source, while overall security impact is moderate because per-qube RSS pinning is bounded by `g->clipboard_image_buffer_size` (32 MiB default) rather than unbounded.
