# Findings: Chunk Q44-G-0053 (`qubes-core-qubesdb/client/qdb-client.c:1-818`)

---

## LEAD Q44-G-0053-01 | qubes-core-qubesdb/client/qdb-client.c:800 | Partial AF_UNIX read in qdb_read_watch() desynchronizes stream and aborts dom0 qubesd via assert()

- **Trust boundary:** `guest -> dom0` (any unprivileged user or compromised root inside any AppVM, DispVM, TemplateVM, or USBVM -> `qubesd` running as root in dom0 via per-VM `qubesdb-daemon` and `libqubesdb.so`).
- **Exact call chain:**
  1. Guest writes to a watched QubesDB key (e.g., `/audio-input-request/x`, `/qubes-block-devices`, or `/qubes-usb-devices`) via local `/var/run/qubes/qubesdb.sock` (mode `0666` by default, `qubes-core-qubesdb/daemon/db-daemon.c:41`, `daemon/qubes-db.service:8`).
  2. Guest `qubesdb-daemon` replicates `QDB_CMD_WRITE` over Xen vchan to dom0's `qubesdb-daemon` -> `mainloop()` (`daemon/db-daemon.c:536-554`) -> `handle_vchan_data()` (`daemon/db-cmds.c:740`) -> `handle_write()` (`daemon/db-cmds.c:429-443`) -> `qubesdb_fire_watches()` (`daemon/db-core.c:244-275`) -> `write_client_buffered()` (`daemon/db-cmds.c:334-379`).
  3. On `domain-init` / `domain-load`, `qubesd` registers watches on every VM for `/audio-input-request/` (`qubes-gui-daemon/qubesguidaemon/mic.py:248`), `/qubes-block-devices` (`qubes-core-admin/qubes/ext/block.py:340`), and `/qubes-usb-devices` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:564`), and registers `vm._qdb_connection_watch.watch_fd()` in its asyncio loop (`qubes-core-admin/qubes/vm/__init__.py:687-694`).
  4. When `h->fd` is readable, `qubesd` calls `LocalVM._qdb_watch_reader()` (`qubes-core-admin/qubes/vm/__init__.py:650-670`) -> `qdbpy_read_watch()` (`qubes-core-qubesdb/python/qubesdb.c:325`) -> `qdb_read_watch()` (`qubes-core-qubesdb/client/qdb-client.c:780-812`).
- **Attacker-controlled input, vulnerable code, and failure mode:**
  - The attacker controls the burst timing, volume, and path suffix of `QDB_CMD_WRITE` messages sent over vchan (overwriting a single key repeatedly, requiring zero DB entry growth and bypassing entry quotas), as well as writes to unwatched keys that keep dom0's `qubesdb-daemon` inside `while (libvchan_data_ready(d->vchan))` (`daemon/db-daemon.c:536`).
  - Vulnerable code (`qubes-core-qubesdb/client/qdb-client.c:795-810`):
    ```c
    } else {
    #ifdef _WIN32
        len = sizeof(hdr);
        if (!QioReadBuffer(h->read_pipe, &hdr, sizeof(hdr))) {
    #else
        if ((len=read(h->fd, &hdr, sizeof(hdr))) < (int)sizeof(hdr)) {
    #endif
            if (len==0)
                errno = EPIPE;
            return NULL;
        }
        /* only MULTIREAD is handled with multiple qdb_* calls, so if this
         * isn't WATCH we missed something */
        assert(hdr.type == QDB_RESP_WATCH);
        ret = strdup(hdr.path);
    }
    ```
  - What goes wrong:
    1. Only ~278 rapid 72-byte `QDB_RESP_WATCH` writes from `write_client_buffered()` fill the Linux `AF_UNIX` `SOCK_STREAM` send buffer (`EAGAIN`), causing subsequent watch headers to accumulate contiguously in `client->write_queue` (`daemon/db-cmds.c:346,363`).
    2. When `qubesd` drains enough of the socket for `POLLOUT` to fire, `qubesdb-daemon` calls `write_client_buffered(client, NULL, 0)` (`daemon/db-daemon.c:560`), issuing a single non-blocking `write(client->fd, buffer_data(write_queue), buf_datacount)` (`daemon/db-cmds.c:342`).
    3. On Linux `AF_UNIX` `SOCK_STREAM`, a large non-blocking `write()` returns a kernel buffer-bounded byte count that is not a multiple of `sizeof(struct qdb_hdr)` (72 bytes) (verified on Linux 6.8: `219,264 % 72 = 24` on empty buffer; `182,720 % 72 = 56` on partially drained buffer), leaving `r` bytes (`1 <= r <= 71`) of a split header in `client->fd` and `72 - r` bytes at the head of `client->write_queue`.
    4. While the guest streams writes to an unwatched key (pinning `qubesdb-daemon` in `while (libvchan_data_ready(d->vchan))` before line 560 `POLLOUT`), `qubesd` drains all complete 72-byte `/audio-input-request/x` events (`mic.py:267-272` returns immediately on `KeyError` without contacting `qubesdb-daemon`) and reaches the trailing `r` bytes.
    5. Blocking `read(h->fd, &hdr, 72)` at `qdb-client.c:800` returns `r < 72`. `qdb_read_watch()` discards those `r` bytes, does not loop to read the remainder, does not close `h->fd` or clear `h->connected`, and leaves `errno != EPIPE`. `qdbpy_read_watch()` raises `qubesdb.Error` rather than `qubesdb.DisconnectedError`; `_qdb_watch_reader()` (`qubes/vm/__init__.py:657`) catches only `DisconnectedError`, leaving `h->fd` registered in `qubesd`'s event loop.
    6. Once the guest stops the unwatched flood, `qubesdb-daemon` flushes the remaining `72 - r` tail bytes plus the next header into `client->fd`. The next `_qdb_watch_reader()` call reads a shifted 72-byte window where `hdr.type` is byte `r` of the split header's `path` (guaranteed `!= QDB_RESP_WATCH (13)` because `daemon/db-cmds.c:verify_path()` allows only `[a-zA-Z0-9_.:/@-]` and NUL padding).
    7. Because `client/Makefile` and `rpm_spec/qubes-db.spec.in` compile without `-DNDEBUG`, `assert(hdr.type == QDB_RESP_WATCH)` at `qdb-client.c:808` aborts `qubesd` with `SIGABRT`. Repeating 5 times within 10 seconds hits systemd's default `StartLimitBurst=5` on `qubesd.service` (`Restart=on-failure`, `RestartSec=1s`), permanently halting `qubesd` in dom0 across all qubes.
    8. Even if built with `-DNDEBUG`, `strdup(hdr.path)` at `qdb-client.c:809` lacks forced NUL termination at `hdr.path[QDB_MAX_PATH - 1]`, allowing stack over-read when shifted bytes contain non-NUL data.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: default Qubes OS 4.3 / 4.4 dom0 (`qubesd` + `qubes-db-libs` + `qubes-gui-daemon` `mic.py` extension loaded, or `block.py` / `core3ext.py`) and any running qube. No special configuration, privileges, or user interaction required.
  - Unverified assumption: verified `AF_UNIX` non-blocking short-write remainder mod 72 (`24` and `56` bytes) on Linux 6.8 host kernel; live timing against dom0's Fedora kernel (`SO_SNDBUF` / vchan throughput) has not been executed because this is a source-only review.
- **Decisive observation for verification:**
  - Connect a client using `libqubesdb.so` (`qdb_watch` + `qdb_read_watch`) to a local `qubesdb-daemon` (or live `qubesd` watching a throwaway qube), burst writes to `/audio-input-request/nonexistent` until `client->write_queue` exceeds `SO_SNDBUF`, hold `qubesdb-daemon` briefly in vchan reads of an unwatched key while the client drains `h->fd`, then release. Observe `qdb_read_watch()` returning `NULL` with `len` between 1 and 71 (`errno != EPIPE`), followed immediately on the next `qdb_read_watch()` call by `Assertion 'hdr.type == QDB_RESP_WATCH' failed` and `SIGABRT` terminating the client / `qubesd`.
- **Duplicate check:**
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **New**. Not covered by `#11322`/PR `#86` (uninit padding leak), Advisory 06/PR `#88` (daemon DB entry quotas — bypassed here because only one key is overwritten), Advisory 17/PR `#89` (daemon memory hygiene), or `EXP-U7` (`qubes.FeaturesRequest` list/read loop).
- **`r43` comparison:** Identical vulnerable code exists in `/srv/lanes/qubeswave/trees/r43/qubes-core-qubesdb/client/qdb-client.c` (`diff -u` is empty).
- **Cross-repo variant check:**
  - `qubesidx.py similar -k 10 r44:qubes-core-qubesdb/client/qdb-client.c:qdb_read_watch`: hits were within `qubes-core-qubesdb` (`get_response` at `qdb-client.c:321-361` shares the exact same partial-read defect -> Lead 02; `python/qubesdb.c:qdbpy_read_watch`, `client/qubesdb-cmd.c:cmd_watch`, `daemon/db-core.c:qubesdb_fire_watches` are callers/peers without raw partial header reads).
  - `qubesidx.py query --tree r44 -k 10 'partial read header unix socket stream assert desync'`: inspected top hits — `qubes-core-qrexec/daemon/qrexec-daemon-common.c:handle_daemon_handshake` (uses `read_all()`, safe), `qubes-linux-utils/qrexec-lib/unpack.c:read_all_with_crc` (loops to read full count, safe), `qubes-gui-daemon/pulse/pacat-simple-vchan.c:stream_read_callback` (PulseAudio callback, not stream header framing), `qubes-core-qubesdb/daemon/db-cmds.c:verify_hdr` (daemon reads via looping `read_vchan_or_client`, safe), and `qubes-core-qubesdb/client/qdb-client.c:get_response` (vulnerable -> Lead 02).
- **Confidence:** `high`. Every step of the trigger chain is verified in source (`mic.py:248,267-272`, `db-daemon.c:536,560`, `db-cmds.c:342`, `qdb-client.c:800-808`, `qubes/vm/__init__.py:657`, `qubes-db.spec.in` lacking `-DNDEBUG`), and Linux `AF_UNIX` `SOCK_STREAM` non-blocking short-write remainder mod 72 + blocking short-read semantics were directly confirmed on Linux 6.8.

---

## LEAD Q44-G-0053-02 | qubes-core-qubesdb/client/qdb-client.c:325 | Partial read desync and unbounded QDB_RESP_WATCH drain loop in get_response() hang, OOM, or abort dom0 qubesd

- **Trust boundary:** `guest -> dom0` (any running qube -> `qubesd` or dom0 `libqubesdb` clients such as `qubesdb-read -d <vm> -w`).
- **Exact call chain:**
  1. Guest continuously writes to an already-watched path (e.g., `/audio-input-request/x`, `/qubes-block-devices`, or `/qubes-usb-devices`).
  2. In dom0, `qubesd` registers multiple watches in sequence in `LocalVM.start_qdb_watch()` (`qubes-core-admin/qubes/vm/__init__.py:693-694`: `for path in self._qdb_watch_paths: self._qdb_connection_watch.watch(path)`, invoked on VM start and on `qubesd` restart for already-running VMs) or dynamically via `LocalVM.watch_qdb_path()` (`qubes/vm/__init__.py:648`), OR a dom0 tool calls `qubesdb-read -d <vm> -w` (`client/qubesdb-cmd.c:89-105`).
  3. `QubesDB.watch()` -> `qdbpy_watch()` (`python/qubesdb.c:301`) -> `qdb_watch()` (`qdb-client.c:746`) -> `qdb__simple_cmd()` (`qdb-client.c:729`) -> `get_response()` (`qdb-client.c:321-361`). Also reached from `qdb_read()`, `qdb_list()`, `qdb_multiread()`, `qdb_write()`, `qdb_unwatch()`, `qdb_rm()`.
- **Attacker-controlled input, vulnerable code, and failure mode:**
  - The guest controls the continuous stream and burst size of `QDB_RESP_WATCH` headers pushed by dom0's `qubesdb-daemon` onto the client socket ahead of `QDB_RESP_OK`.
  - Vulnerable code (`qubes-core-qubesdb/client/qdb-client.c:325-360`):
    ```c
    do {
    #ifdef _WIN32
        if (!ReadFile(h->read_pipe, hdr, sizeof(*hdr), &len, NULL))
            return 0;
    #else
        len = read(h->fd, hdr, sizeof(*hdr));
    #endif
        if (len <= 0) {
            if (len == 0) {
                h->connected = 0;
    #ifdef _WIN32
                CloseHandle(h->read_pipe);
                h->read_pipe = INVALID_HANDLE_VALUE;
    #else
                close(h->fd);
                h->fd = -1;
    #endif
                errno = EPIPE;
            }
            return 0;
        }
        if (len < (int)sizeof(*hdr)) {
            /* partial read?! */
            return 0;
        }
        if (hdr->type == QDB_RESP_WATCH) {
            assert(hdr->data_len == 0);
            w = malloc(sizeof(*w));
            if (!w)
                return 0;
            w->path = strdup(hdr->path);
            w->next = h->watch_list;
            h->watch_list = w;
        }
    } while (hdr->type == QDB_RESP_WATCH);
    ```
  - What goes wrong (two coupled defects):
    1. **Unbounded synchronous watch drain & OOM (`qdb-client.c:325-359`)**: When `qubesd` registers its second/third watch in `start_qdb_watch()` on an already-running VM (e.g., right after `qubesd` restarts) while the guest continuously writes to the first watched path, `qubesdb-daemon` processes vchan writes before client sockets (`daemon/db-daemon.c:536-573`) and suppresses `POLLIN` on `client->fd` whenever `client->write_queue` is non-empty (`daemon/db-daemon.c:461`). As a result, `qubesdb-daemon` never reads the pending `QDB_CMD_WATCH` command and instead continuously feeds `QDB_RESP_WATCH` frames. `get_response()` loops synchronously inside `qubesd`'s main thread without any count/memory bound, calling `malloc(sizeof(*w))` and unchecked `strdup(hdr->path)` on every frame until `qubesd` freezes indefinitely or exhausts dom0 RAM. Moreover, if `malloc` fails (`line 353`), `get_response()` returns `0` without closing `h->fd`, leaving the unread reply desynchronized.
    2. **Partial-read & `EINTR` stream desynchronization (`qdb-client.c:332-349`)**: Identical to Lead 01, if `read()` returns `0 < len < 72` (triggered when `write_client_buffered()` flushes a `>SO_SNDBUF` `write_queue` in a non-multiple-of-72 chunk) or `-1` with `EINTR`, `get_response()` returns `0` without looping and without closing `h->fd` or clearing `h->connected`. All subsequent calls on `h` read shifted bytes from the socket, triggering `assert()` `SIGABRT` crashes (`qdb-client.c:351,405,408,475,694,697,737,740,808`), stack over-read in `strdup(hdr->path)` (`qdb-client.c:355`), or — on handles that also call `qdb_read`/`qdb_multiread` — arbitrary `hdr.data_len` parsing (Lead 03).
    3. Additionally, `w->path = strdup(hdr->path)` (`qdb-client.c:355`) lacks a `NULL` check and forced NUL termination, and on `_WIN32` (`qdb-client.c:336-337`) EOF leaks `h->write_pipe`.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions for watch-drain hang/OOM: a running guest writing to a watched path when `qubesd` executes `start_qdb_watch()` (triggered on any `qubesd` restart — including after a single Lead 01 crash — or any dynamic `watch_qdb_path()` call).
  - Preconditions for partial-read desync: any client calling `qdb_watch`/`qdb_unwatch`/`qdb_read` on a handle with an active watch while the guest bursts watched-key writes past `SO_SNDBUF`.
  - Unverified assumption: exact watch-flood rate needed to keep `client->write_queue` non-empty across `ppoll()` iterations on live Qubes OS hardware has not been measured in this source-only audit.
- **Decisive observation for verification:**
  - With a running qube continuously writing `/audio-input-request/x` and `/qubes-block-devices`, restart `qubesd` (or call `qdb_watch` for a second path on a handle already watching `/audio-input-request/`). Observe `get_response()` remaining blocked in its `do ... while (hdr->type == QDB_RESP_WATCH)` loop with monotonically growing RSS (`h->watch_list`) and `qubesd` failing to complete startup / answer admin requests, OR encountering a `0 < len < 72` return that leaves `h->connected == 1` and triggers `assert()` on the next call.
- **Duplicate check:**
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **New**. Distinct from PR `#88` (daemon DB quotas) and `EXP-U7` (`qubes.FeaturesRequest`).
- **`r43` comparison:** Identical vulnerable code exists in `/srv/lanes/qubeswave/trees/r43/qubes-core-qubesdb/client/qdb-client.c`.
- **Cross-repo variant check:**
  - `qubesidx.py similar -k 10 r44:qubes-core-qubesdb/client/qdb-client.c:get_response`: sibling `qdb_read_watch` (`qdb-client.c:780-812`) has the same partial-read desync (-> Lead 01); `qdb_read`, `qdb_multiread`, `qdb_list` call `get_response` and have their own mid-stream error desyncs (-> Leads 03, 04); daemon handlers (`handle_read`, `handle_multiread`, `handle_vchan_multiread_resp`) read via looping `read_vchan_or_client`/`libvchan_recv` and do not buffer watches in a loop.
  - `qubesidx.py query --tree r44 -k 10 'unbounded watch event loop malloc queue while response'`: checked `qubes-core-admin/qubes/tools/qmemmand.py:XSWatcher.watch_loop` (XenStore watch loop, dispatches each event immediately without unbounded client queueing), `qubes-core-admin/qubes/vm/__init__.py:LocalVM.start_qdb_watch` (the exact dom0 caller of `qdb_watch` -> `get_response`), and `qubes-core-qubesdb/client/qubesdb-cmd.c:cmd_watch` (caller of `qdb_read_watch`). No other C client implements an unbounded in-band watch-buffering loop.
- **Confidence:** `high`. The unbounded `do ... while (hdr->type == QDB_RESP_WATCH)` loop, missing partial-read retry/disconnect, and `daemon/db-daemon.c:461` `POLLIN` suppression while `write_queue` is non-empty are all directly confirmed in source.

---

## LEAD Q44-G-0053-03 | qubes-core-qubesdb/client/qdb-client.c:410 | uint32_t overflow in malloc(hdr.data_len+1) and unclosed socket on mid-payload read/OOM error in qdb_read() and qdb_multiread() cause heap buffer overflow on desync

- **Trust boundary:** `guest -> dom0` (compromised qube controlling QubesDB entry values up to 3,071 non-NUL bytes -> dom0 `libqubesdb.so` client such as `qubesd` via `python3-qubesdb` or `qubesdb-read`/`qubesdb-multiread -d <vm>`).
- **Exact call chain:**
  1. Guest writes a QubesDB value containing a crafted 72-byte fake `struct qdb_hdr` with zero NUL bytes (passing `daemon/db-cmds.c:79-89` `verify_data()`): e.g., `type = 0x0a` (`QDB_RESP_READ`) or `0x0b` (`QDB_RESP_MULTIREAD`), 64 non-NUL `path` bytes, 3 non-NUL `padding` bytes, and `data_len = 0xFFFFFFFF` (`\xff\xff\xff\xff`), followed by up to 2,999 bytes of arbitrary non-NUL overflow payload.
  2. Dom0 client calls `qdb_read()` (`qubes-core-admin/qubes/api/misc.py:59,102`, `qubes/ext/block.py:106,138,158,215`, `qubesusbproxy/core3ext.py:250,278,367`, `client/qubesdb-cmd.c:79,92`) or `qdb_multiread()` (`client/qubesdb-cmd.c:142`, `python/qubesdb.c:225`) on a `qdb_handle_t` whose stream becomes desynchronized into unread guest value bytes.
- **Attacker-controlled input, vulnerable code, and failure mode:**
  - The attacker controls all non-NUL bytes of QubesDB values read by dom0 (up to `QDB_MAX_DATA - 1 = 3071` bytes per key).
  - Vulnerable code in `qdb_read()` (`qubes-core-qubesdb/client/qdb-client.c:408-427`):
    ```c
    assert(hdr.type == QDB_RESP_READ);
    /* +1 for terminating \0 */
    value = malloc(hdr.data_len+1);
    if (!value)
        goto fail;
    got_data = 0;
    while (got_data < hdr.data_len) {
    #ifdef _WIN32
        ret = hdr.data_len - got_data; // this function always reads the requested size
        if (!QioReadBuffer(h->read_pipe, value+got_data, hdr.data_len-got_data)) {
    #else
        ret = read(h->fd, value+got_data, hdr.data_len-got_data);
        if (ret <= 0) {
    #endif
            free(value);
            goto fail;
        }
        got_data += ret;
    }
    value[got_data] = '\0';
    ```
  - Identical vulnerable pattern in `qdb_multiread()` (`qubes-core-qubesdb/client/qdb-client.c:590-613,638`):
    ```c
        /* +1 for terminating \0 */
        value = malloc(hdr.data_len+1);
        if (!value) {
            free_multiread_entries(ret, count);
            free(len_ret);
            return NULL;
        }
        got_data = 0;
        while (got_data < hdr.data_len) {
    #ifdef _WIN32
            read_ret = hdr.data_len - got_data; // this function always reads the requested size
            if (!QioReadBuffer(h->read_pipe, value+got_data, hdr.data_len-got_data)) {
    #else
            read_ret = read(h->fd, value+got_data, hdr.data_len-got_data);
            if (read_ret <= 0) {
    #endif
                free(value);
                free_multiread_entries(ret, count);
                free(len_ret);
                return NULL;
            }
            got_data += read_ret;
        }
        value[got_data] = '\0';
    ```
    and line 638: `ret[2*count] = strdup(hdr.path);` (no forced NUL terminator).
  - What goes wrong:
    1. **Mid-payload desynchronization**: Once `get_response()` consumes the 72-byte response header, if `malloc()` fails (`qdb-client.c:411,592`), `read()` returns `<= 0` (`EINTR` or `EOF`, `qdb-client.c:420,604`), or `realloc`/`strdup` fails in `qdb_multiread` (`qdb-client.c:618,628,639`), neither function closes `h->fd`, clears `h->connected`, nor drains the remaining `hdr.data_len - got_data` bytes (nor sets `errno = EPIPE` on `read() == 0` EOF). The handle stays open (`h->connected == 1`) with unread guest-controlled value bytes at the head of `h->fd`.
    2. **`uint32_t` wraparound -> `malloc(0)` -> arbitrary-length heap buffer overflow**: On the next command over that handle, `get_response()` reads 72 bytes of guest-controlled value data as `struct qdb_hdr`. Neither `qdb_read()` nor `qdb_multiread()` validates `hdr.data_len < QDB_MAX_DATA` (3072). Because `hdr.data_len` is `uint32_t` (`include/qubesdb.h:131`), `hdr.data_len + 1` is computed in 32-bit unsigned arithmetic: `0xFFFFFFFFu + 1u == 0u`. `malloc(0)` succeeds on glibc and returns a minimum-sized (~24-byte) heap chunk. Then `while (got_data < 0xFFFFFFFFu)` invokes `read(h->fd, value + got_data, 0xFFFFFFFFu - got_data)`, writing up to ~3,000+ guest-controlled bytes directly past the end of the 24-byte heap allocation in the dom0 process.
    3. Furthermore, in `qdb_multiread`, `strdup(hdr.path)` (`qdb-client.c:638`) over-reads the stack if 64 non-NUL bytes populate `hdr.path`, and per-entry `realloc` (`qdb-client.c:617,627`) incurs O(N^2) copy overhead on large guest-populated subtrees.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Precondition: the `qdb_handle_t` used for `qdb_read()` or `qdb_multiread()` must first become desynchronized into unread guest value bytes.
  - Concrete desync vectors:
    - Any client that shares a single `qdb_handle_t` for watches and reads (such as `qubesdb-read -d <vm> -w`, `client/qubesdb-cmd.c:89-105`) can be deterministically desynchronized by a guest via Leads 01/02 (`write_client_buffered` non-multiple-of-72 flush).
    - On `qubesd`'s `vm._qdb_connection` (which does not register watches because `qubesd` uses a separate `_qdb_connection_watch`), desync requires either an interrupting non-`SA_RESTART` signal (`EINTR`) during `qdb_read()`'s payload `read()`, or a `malloc()` failure after `get_response()` consumed the header. Note that `qubesd.py:87-95` installs `SIGINT`/`SIGTERM` via `asyncio.add_signal_handler()`, which sets `SA_RESTART` (`signal.siginterrupt(sig, False)`), so `EINTR` is not trivially triggered by `SIGINT`/`SIGTERM` in stock `qubesd`; whether any extension/library signal handler in `qubesd` clears `SA_RESTART` is unverified in this source-only audit.
    - Also note `qubesd` calls `untrusted_qdb.read()` and `.list()` (not `.multiread()`), while `qubesagent/firewall.py` calls `.multiread()` only on dom0-written keys inside `sys-firewall`.
- **Decisive observation for verification:**
  - Under ASan, drive a `qdb_handle_t` into desync (either via a partial header read on a watched handle calling `qdb_read()`, or by interrupting `qdb_read()`/`qdb_multiread()` mid-payload with `EINTR` on a guest key containing `\x0a` + 67 `'A'` bytes + `\xff\xff\xff\xff` + 256 `'B'` bytes), then issue a second `qdb_read()` on the same handle. Observe `malloc(0)` returning a 0-byte (24-byte chunk) allocation followed immediately by ASan `heap-buffer-overflow` WRITE in `read()` at `qdb-client.c:419` (or `603` for `qdb_multiread` with `type = 0x0b`).
- **Duplicate check:**
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **New**. Not previously reported in `#11322`, PR `#86`, PR `#88`, PR `#89`, or any tracker advisory.
- **`r43` comparison:** Identical vulnerable code exists in `/srv/lanes/qubeswave/trees/r43/qubes-core-qubesdb/client/qdb-client.c`.
- **Cross-repo variant check:**
  - `qubesidx.py similar -k 10 r44:qubes-core-qubesdb/client/qdb-client.c:qdb_read` and `qdb_multiread`: confirmed both `qdb_read` (`qdb-client.c:410`) and `qdb_multiread` (`qdb-client.c:591`) share the exact `malloc(hdr.data_len+1)` pattern; checked `daemon/db-cmds.c:handle_vchan_multiread_resp` (uses fixed stack `char data[QDB_MAX_DATA]` after `verify_hdr` checks `data_len < QDB_MAX_DATA`, safe) and `python/qubesdb.c:qdbpy_read`/`qdbpy_multiread` (wrappers around `qdb_read`/`qdb_multiread`).
  - `qubesidx.py query --tree r44 -k 10 'malloc data_len plus 1 uint32 overflow read loop'`: checked top hits — `qubes-core-qrexec/libqrexec/ioall.c:qubes_read_all_to_malloc` (bounds `max_bytes <= INT_MAX` and retries `EINTR`, safe), `qubes-core-qrexec/libqrexec/buffer.c:limited_malloc` (enforces memory limit, safe), `qubes-gui-daemon/gui-daemon/xside.c:bad_length` (explicit length validator, safe), `qubes-app-linux-input-proxy/src/common.c:read_all` (loops until full count, safe).
- **Confidence:** `medium`. The `uint32_t` wraparound heap buffer overflow and missing disconnect-on-error are 100% confirmed in source, but reaching them in dom0 `qubesd` (as opposed to a client mixing watches and reads such as `qubesdb-read -d <vm> -w`) requires triggering a mid-payload `EINTR` or `malloc` failure on `vm._qdb_connection` because `qubesd` isolates watches on a separate handle and sets `SA_RESTART` on `SIGINT`/`SIGTERM`.

---

## LEAD Q44-G-0053-04 | qubes-core-qubesdb/client/qdb-client.c:466 | Mid-stream error in qdb_list() leaves h->fd open with unread QDB_RESP_LIST frames, desynchronizing dom0 qubesd into assert() crash

- **Trust boundary:** `guest -> dom0` (any running qube populating large QubesDB subtrees under `/qubes-block-devices/`, `/qubes-usb-devices/`, or `/features-request/` -> `qubesd` in dom0).
- **Exact call chain:**
  1. Guest writes thousands of keys under `/qubes-block-devices/`, `/qubes-usb-devices/`, or `/features-request/` (e.g., triggering `qubes.FeaturesRequest`, allowed by default policy `90-default.policy:25`, or writing `/qubes-block-devices`).
  2. In dom0, `qubesd` calls `vm.untrusted_qdb.list(...)` (`qubes/api/misc.py:56`, `qubes/ext/block.py:401,416`, `qubesusbproxy/core3ext.py:624,644`) -> `qdbpy_list()` (`python/qubesdb.c:169`) -> `qdb_list()` (`qubes-core-qubesdb/client/qdb-client.c:440-520`).
- **Attacker-controlled input, vulnerable code, and failure mode:**
  - The guest controls the number of entries and every key path returned in `QDB_RESP_LIST` headers by `daemon/db-cmds.c:handle_list()`.
  - Vulnerable code (`qubes-core-qubesdb/client/qdb-client.c:466-503`):
    ```c
    while (1) {
        if (!get_response(h, &hdr)) {
            free_path_list(plist);
            return NULL;
        }
        if (hdr.type == QDB_RESP_ERROR) {
            free_path_list(plist);
            return NULL;
        }
        assert(hdr.type == QDB_RESP_LIST);
        if (!hdr.path[0])
            /* end of list */
            break;

        plist_tmp = malloc(sizeof(*plist_tmp));
        if (!plist_tmp) {
            /* OOM */
            free_path_list(plist);
            return NULL;
        }

        plist_tmp->path = strdup(hdr.path);
        if (!plist_tmp->path) {
            /* OOM */
            free(plist_tmp);
            free_path_list(plist);
            return NULL;
        }
        plist_tmp->next = plist;
        plist = plist_tmp;
        count++;
    }
    ret = malloc((count+1) * sizeof(char*));
    ```
  - What goes wrong:
    1. `qdb_list()` imposes no upper bound on the number of guest-supplied `QDB_RESP_LIST` entries it accumulates in `plist` and copies into `ret`.
    2. If `get_response()` fails mid-list (e.g., `EINTR` or partial read, `qdb-client.c:467`) or `malloc()` / `strdup()` fails on OOM mid-list (`qdb-client.c:481,488`) while `qubesdb-daemon` is still streaming the remaining `QDB_RESP_LIST` entries in `handle_list()` (`daemon/db-cmds.c:622-635`), `qdb_list()` frees `plist` and returns `NULL` **without closing `h->fd` or clearing `h->connected`**.
    3. All remaining `QDB_RESP_LIST` frames remain queued in `h->fd` (and `qubesdb-daemon` remains blocked writing them until drained). On the very next `vm.untrusted_qdb.read()` / `.write()` / `.rm()` call in `qubesd`, `get_response()` reads one of the leftover `QDB_RESP_LIST` headers and immediately triggers `assert(hdr.type == QDB_RESP_READ)` (`qdb-client.c:408`) or `assert(hdr.type == QDB_RESP_OK)` (`qdb-client.c:697,739`), crashing `qubesd` with `SIGABRT`.
    4. Additionally, `strdup(hdr.path)` (`qdb-client.c:487`) lacks forced NUL termination at `hdr.path[QDB_MAX_PATH - 1]`, and `verify_path()` failure (`qdb-client.c:449`) does not set `errno`, so stale `errno == ENOENT` makes `qdbpy_list()` (`python/qubesdb.c:186`) return `None` instead of raising `qubesdb.Error`.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: default Qubes OS 4.3 / 4.4 dom0 where a guest populates many keys under `/features-request/`, `/qubes-block-devices/`, or `/qubes-usb-devices/` AND either a signal (`EINTR`), partial header read (on a watched handle), or dom0 memory pressure (`malloc` failure) interrupts `qdb_list()` before the terminating empty-path `QDB_RESP_LIST` frame arrives.
  - Note: on `qubesd`'s `vm._qdb_connection` (unwatched handle, `SA_RESTART` on `SIGINT`/`SIGTERM`), triggering `EINTR` or transient `malloc` failure mid-list is harder than Lead 01's deterministic watch-socket crash, unless combined with dom0 memory exhaustion or a watched handle.
- **Decisive observation for verification:**
  - Populate 10,000 keys under `/features-request/`, call `qdb_list(h, "/features-request/", &n)` and inject a single `EINTR` or `malloc` failure after 100 entries, then call `qdb_read(h, "/name", NULL)` on the same handle `h`. Observe `h->connected` remaining `1`, `qdb_read()` receiving a leftover `QDB_RESP_LIST` header, and `Assertion 'hdr.type == QDB_RESP_READ' failed` aborting the client with `SIGABRT`.
- **Duplicate check:**
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **New** (distinct from `EXP-U7`, which examined `qubes/api/misc.py`'s per-key latency stall without identifying `qdb_list()`'s mid-stream unclosed-socket desynchronization or `assert()` crash; also distinct from PR `#88` daemon entry quotas).
- **`r43` comparison:** Identical vulnerable code exists in `/srv/lanes/qubeswave/trees/r43/qubes-core-qubesdb/client/qdb-client.c`.
- **Cross-repo variant check:**
  - `qubesidx.py similar -k 10 r44:qubes-core-qubesdb/client/qdb-client.c:qdb_list`: sibling `qdb_multiread` (`qdb-client.c:532-663`) has the exact same mid-stream unclosed-socket desync (-> Lead 03); `python/qubesdb.c:qdbpy_list` and `client/qubesdb-cmd.c:cmd_list` are wrappers; `daemon/db-cmds.c:handle_list` returns `0` on write failure, causing `mainloop()` to call `disconnect_client()`, so the daemon side properly closes the socket on mid-list error.
  - `qubesidx.py query --tree r44 -k 10 'multi response read loop malloc error leaves unread socket data'`: checked `qubes-core-qrexec/libqrexec/ioall.c:qubes_read_all_to_malloc` (aborts or closes cleanly, retries `EINTR`), `qubes-linux-utils/qrexec-lib/ioall.c:read_all`, `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:data_loop`, and `qubes-gui-daemon/gui-common/txrx-vchan.c:read_data` (all disconnect or loop properly on partial I/O).
- **Confidence:** `medium`. The mid-stream desynchronization and subsequent `assert()` abort are 100% confirmed in `qdb_list()`, while triggering `EINTR` or mid-list OOM on `qubesd`'s dedicated unwatched `vm._qdb_connection` requires signal/memory-pressure conditions beyond a normal guest write burst.
