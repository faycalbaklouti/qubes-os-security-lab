# Security Audit Findings: Chunk Q44-G-0056

Target: `qubes-core-qubesdb/daemon/db-core.c:1-275` (`tree r44`, class `G`, 9 functions)

---

## LEAD Q44-G-0056-01 | qubes-core-qubesdb/daemon/db-core.c:244 | Uncoalesced guest watch flood grows dom0 watcher write_queue without bound, wedges qubesd, and ignores send_watch_notify errors

- **Trust boundary & call chain:** `guest -> dom0` (any compromised AppVM, DispVM, or TemplateVM -> its per-VM dom0 `qubesdb-daemon` and dom0 `qubesd`).
  1. Guest sends repeated `QDB_CMD_WRITE` messages over Xen vchan port 111 for a single watched key (e.g. `path = "/qubes-block-devices"`, `data_len = 0`) while draining `QDB_RESP_OK` replies.
  2. `qubes-core-qubesdb/daemon/db-daemon.c:540-541` (`mainloop`: `while (libvchan_data_ready(d->vchan))`) -> `db-cmds.c:760` (`handle_vchan_data`) -> `db-cmds.c:429` (`handle_write` -> `qubesdb_write`, overwriting the single entry) -> `db-cmds.c:447` (`qubesdb_fire_watches(d->db, hdr->path)`).
  3. `qubes-core-qubesdb/daemon/db-core.c:244-275` (`qubesdb_fire_watches`) -> `db-core.c:263` (`db->send_watch_notify(watch->client, (char*)&hdr, sizeof(hdr))`) -> `db-cmds.c:340-386` (`write_client_buffered`) -> `db-cmds.c:354,373` (`buffer_append(client->write_queue, ...)`) -> `daemon/buffer.c:60-76` (`buffer_append`).
  4. On the dom0 watcher side, `qubesd` connects to every running VM's `qubesdb-daemon` via `qubes-core-admin/qubes/vm/qubesvm.py:1361,1706` (`start_qdb_watch`) -> `qubes/vm/__init__.py:671-695` and registers watches on `/qubes-block-devices` (`qubes/ext/block.py:340`), `/qubes-usb-devices` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:564`), and `/audio-input-request/` (`qubes-gui-daemon/qubesguidaemon/mic.py:248`). Each `QDB_RESP_WATCH` triggers `LocalVM._qdb_watch_reader` (`qubes/vm/__init__.py:650-669`) -> `BlockDeviceExtension.on_qdb_change` (`qubes/ext/block.py:358-365`) -> `get_device_attachments` (`qubes/ext/block.py:367-385`), which synchronously calls `vm.libvirt_domain.XMLDesc()` and `lxml.etree.fromstring()` for every running VM on the host.

- **Attacker control, vulnerable code, and failure mode:**
  The untrusted guest controls the rate and path of `QDB_CMD_WRITE` messages sent over vchan (using a single key `/qubes-block-devices` with a 0-byte value).

  Vulnerable code (`qubes-core-qubesdb/daemon/db-core.c:244-275`):
  ```c
  int qubesdb_fire_watches(struct qubesdb *db, char *path) {
      struct qubesdb_watch *watch;
      int fired_anything = 0;

      watch = db->watches;
      while (watch) {
          if (strncmp(watch->path, path, watch->cmp_len) == 0) {
              struct qdb_hdr hdr = { 0 };
              hdr.type = QDB_RESP_WATCH;
  #ifndef _WIN32
              strncpy(hdr.path, path, sizeof(hdr.path) - 1);
              hdr.path[sizeof(hdr.path) - 1] = '\0';
  #else
              StringCbCopyA(hdr.path, sizeof(hdr.path), path);
  #endif
              hdr.data_len = 0;

  #ifndef _WIN32
              if (db->send_watch_notify && db->send_watch_notify(watch->client, (char*)&hdr, sizeof(hdr)) < 0)
                  fprintf(stderr, "Failed to fire watch on %s for client " CLIENT_SOCKET_FORMAT "\n",
                          path, watch->client->fd);
  #else
              if (db->send_watch_notify && db->send_watch_notify(watch->client, (char*)&hdr, sizeof(hdr), db->pipe_server) < 0)
                  fprintf(stderr, "Failed to fire watch on %s for client " CLIENT_SOCKET_FORMAT "\n",
                          path, watch->client->id);
  #endif
              fired_anything = 1;
          }
          watch = watch->next;
      }
      return fired_anything;
  }
  ```

  What goes wrong:
  1. **Uncoalesced, unbounded watch-queue DoS bypassing both DB quotas (#88) and vchan reply caps (#80):** `qubesdb_fire_watches()` emits a fresh 72-byte `QDB_RESP_WATCH` on every write with no per-(client, path) coalescing, no rate limit, and no queue cap. Because overwriting a single key `/qubes-block-devices` with 0 bytes keeps the database at 1 entry / 0 value bytes and the guest drains `QDB_RESP_OK` replies, neither PR `#88` (DB entry/byte quota) nor PR `#80` (`vchan_buffer` cap) triggers. Meanwhile, each watch event stalls single-threaded dom0 `qubesd` in synchronous `libvirt_domain.XMLDesc()` calls across all running VMs, filling `qubesd`'s Unix socket buffer (~212 KiB). Once `write()` returns `EAGAIN`, `write_client_buffered()` appends every subsequent 72-byte `QDB_RESP_WATCH` into `watch->client->write_queue` via `buffer_append()` (`daemon/buffer.c:60-76`), which has no upper bound and grows linearly in `BUFFER_SIZE_MIN` (8 KiB) reallocations — causing quadratic O(M^2) `malloc`/`memcpy`/`explicit_bzero`/`free` CPU burn and unbounded dom0 heap exhaustion (note `qubesvm.py:2657` spawns `qubesdb-daemon` directly without a systemd memory limit). Additionally, `mainloop()` (`db-daemon.c:540`) loops `while (libvchan_data_ready(d->vchan))`, starving `POLLOUT` draining on `client_list` while the guest continues writing.
  2. **Broken return-value contract (`< 0` vs `0`/`1`) and silent frame truncation risking `qubesd` abort:** `qubesdb_fire_watches()` checks `db->send_watch_notify(...) < 0` (lines 263 and 267), but `write_client_buffered()` (`db-cmds.c:340-386`) returns `0` on `fcntl` failure and hard `write()` errors (`EPIPE`/`ECONNRESET`), `1` on full write, and accidentally `-1` only on the first `EAGAIN` transition in its second `write()` loop (`db-cmds.c:372-374`, where `ret` stays `-1` from `write()` before `goto out`); Windows `send_watch_notify()` (`db-cmds.c:388-394`) only returns `0` or `1`. Thus genuine write errors are never logged or handled (the client is never disconnected). Worse, `write_client_buffered()` ignores the `0` return from `buffer_append()` (`db-cmds.c:354,373`): if a partial socket `write()` (e.g. 36 of 72 bytes) is followed by `buffer_append()` failing on OOM or signed `int` overflow (`buffer.c:61`: `int newsize = b->data_count + size + BUFFER_SIZE_MIN;`), the trailing bytes of the 72-byte header are silently dropped while the socket stays open. The next `QDB_RESP_WATCH` is misaligned, causing dom0 `qubesd`'s `qdb_read_watch()` (`client/qdb-client.c:805`) to abort the entire `qubesd` daemon via `assert(hdr.type == QDB_RESP_WATCH)`.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: Any default running AppVM, DispVM, or TemplateVM (no user interaction, no extra devices attached). By default, `qubesd` loads `BlockDeviceExtension`, `USBDeviceExtension`, and `MicExtension` and calls `start_qdb_watch()` on every running VM (`qubesvm.py:1361,1706`). Inside a Linux guest, `qubes-db.service` starts `qubesdb-daemon 0` with default `rw_socket_mode = 0666` (`db-daemon.c:43`), so even an unprivileged user inside the guest can write `/qubes-block-devices`, or root in the guest can write directly over vchan port 111.
  - Unverified assumptions (source-only review): Actual throughput ratio between guest vchan writes and dom0 `qubesd`'s `XMLDesc()` loop and the exact time-to-OOM / `qubesd` unresponsiveness latency on live Qubes OS 4.3/4.4 hardware have not been measured here. Also note `qubes-core-admin` PR `#1047` (in flight) optimizes `qvm-block ls`, not `qubesdb_fire_watches` coalescing or `client->write_queue` capping; even with a faster `qubesd`, a paused/busy `qubesd` or continuous `while (libvchan_data_ready(d->vchan))` starvation in `db-daemon.c:540` still grows `client->write_queue` without bound.

- **Decisive observation for verification:**
  In a controlled test harness or isolated Qubes test environment with a dom0 watcher registered on `/qubes-block-devices` whose socket read is slowed or paused, send N repeated `QDB_CMD_WRITE` frames for `/qubes-block-devices` (0-byte value) over vchan while draining `QDB_RESP_OK`. Observe: (1) DB entry count stays constant at 1 and `d->vchan_buffer` stays at 0, while `watch->client->write_queue->buffer_size` and daemon RSS grow monotonically with N (confirming bypass of DB and vchan quotas); (2) under an injected `buffer_append` failure after a partial socket `write()`, verify the watcher receives a misaligned header and `qdb_read_watch()` aborts on `assert(hdr.type == QDB_RESP_WATCH)`; (3) verify `qubesdb_fire_watches` logs on normal first-`EAGAIN` buffering (`ret == -1`) yet stays silent on `EPIPE` (`ret == 0`).

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  **NEW.** Not in `history.tsv`, not in `audit/phase1/qubesdb.md` (which noted `buffer_append` OOM loss generically in #4 without tracing the `qubesdb_fire_watches` single-key guest flood -> default `qubesd` `/qubes-block-devices` `XMLDesc()` stall -> bypass of PR `#88` & PR `#80` -> `qdb_read_watch` `assert()` abort, and did not identify the `< 0` vs `0`/`1` return mismatch at `db-core.c:263,267`). Neither open PR `QubesOS/qubes-core-qubesdb#80` (which caps `vchan_buffer`), `#88` (which caps DB entry/value bytes), nor `#89` (`qubesdb_write` NULL check) fixes this.

- **`r43` parity:**
  **Same vulnerable code in `r43`.** `qubes-core-qubesdb/daemon/db-core.c`, `db-cmds.c`, `db-daemon.c`, `buffer.c`, and `client/qdb-client.c` are byte-for-byte identical between `r44` and `r43`.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-qubesdb/daemon/db-core.c:qubesdb_fire_watches`: checked top hits `daemon/db-cmds.c:send_watch_notify` (returns `0`/`1` on Windows — same `< 0` mismatch at `db-core.c:267`), `client/qdb-client.c:qdb_read_watch` (confirmed `assert(hdr.type == QDB_RESP_WATCH)` at line 805 aborts on stream desync), `qubes-core-admin/qubes/vm/__init__.py:LocalVM.start_qdb_watch` & `_qdb_watch_reader` (confirmed default per-VM watch attachment in `qubesd`).
  - `qubesidx.py query "fire watch notification write_queue buffer_append unbounded slow client coalescing"`: checked `daemon/db-cmds.c:write_client_buffered` (confirmed `ret` stays `-1` on second-loop `EAGAIN`, returns `0` on hard errors, ignores `buffer_append` failure), `qubes-gui-daemon/gui-common/double-buffer.c:double_buffer_append` (by contrast, enforces `BUFFER_SIZE_MAX 10000000` and exits on overflow), and `qubes-core-qrexec/libqrexec/buffer.c:buffer_append` (enforces `BUFFER_LIMIT 50000000` with `__builtin_add_overflow`). Note `xenstored` (`tools/xenstored/core.c:send_event`, outside this chunk) explicitly deduplicates/coalesces identical pending watch events on `conn->out_list`, whereas `qubesdb_fire_watches` does not.

- **Confidence:** **High.** Every step of the call chain — default per-VM `qubesd` watches on `/qubes-block-devices`, uncoalesced `qubesdb_fire_watches` -> `write_client_buffered` -> unbounded `buffer_append`, the `< 0` vs `0`/`1` return mismatch at `db-core.c:263,267`, and `qdb_read_watch`'s `assert()` — is directly verified in the `r44` and `r43` sources. (Note: under Qubes OS's XSA policy, availability-only DoS is typically classified outside strict QSB scope, though crashing `qubesd` via stream desync or wedging `qubesd` for all qubes from any default guest is a high-impact cross-boundary persistent DoS.)

---

## LEAD Q44-G-0056-02 | qubes-core-qubesdb/daemon/db-core.c:92 | Unbounded entry and value allocation in qubesdb_insert/qubesdb_write enables guest-to-dom0 memory and O(N^2) CPU exhaustion

- **Trust boundary & call chain:** `guest -> dom0` (any compromised AppVM, DispVM, or TemplateVM -> its per-VM dom0 `qubesdb-daemon`).
  1. Guest sends `QDB_CMD_WRITE` messages over Xen vchan port 111 with distinct valid keys (up to 63 bytes) and values up to `QDB_MAX_DATA - 1 = 3071` bytes.
  2. `qubes-core-qubesdb/daemon/db-daemon.c:541` (`mainloop`) -> `db-cmds.c:760` (`handle_vchan_data`) -> `db-cmds.c:429` (`handle_write`) -> `db-core.c:132-155` (`qubesdb_write`) -> `db-core.c:92-130` (`qubesdb_insert`) -> `db-core.c:68-90` (`qubesdb_search`).

- **Attacker control, vulnerable code, and failure mode:**
  The untrusted guest controls the number of distinct paths written (up to 63 ASCII chars, >10^100 possible keys) and each value's size (`0..3071` bytes).

  Vulnerable code (`qubes-core-qubesdb/daemon/db-core.c:106-129, 135-148`):
  ```c
      entry = qubesdb_search(db, path, 0);
      if (!entry)
          /* shouldn't happen */
          return NULL;
      if (strcmp(entry->path, path)==0) {
          /* entry already exists */
          return entry;
      } else {
          new_entry = calloc(1,sizeof(*new_entry));
          if (!new_entry)
              return NULL;
  ...
          new_entry->value = NULL;
          new_entry->next = entry;
          new_entry->prev = entry->prev;
          entry->prev->next = new_entry;
          entry->prev = new_entry;
          return new_entry;
      }
  ```
  ```c
      if (data_len) {
          db_entry->value = malloc(data_len);
          memcpy(db_entry->value, data, data_len);
      } else {
          db_entry->value = strdup("");
      }
  ```

  What goes wrong: Neither `qubesdb_insert()` nor `qubesdb_write()` (nor `handle_write()`) enforces any limit on the number of entries or total allocated bytes in `struct qubesdb`. Every distinct key allocates a `struct qubesdb_entry` (96 bytes on x86_64) plus up to 3071 bytes of heap value in dom0. Writing keys in reverse lexicographical order inserts at the head in O(1) for fast dom0 RAM exhaustion (until dom0 OOM-kills processes), while writing keys in ascending order triggers an O(N) linear traversal in `qubesdb_search()` on every insert -> O(N^2) CPU consumption in dom0. When `calloc()` eventually returns `NULL` in `qubesdb_insert()`, `handle_write()` reconnects vchan (`db-daemon.c:544`) without freeing existing entries; when `malloc(data_len)` fails in `qubesdb_write()`, LEAD Q44-G-0056-03 crashes the daemon.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: Any default running qube. Per-VM `qubesdb-daemon` is launched in dom0 by `qubesvm.py:2657` without a systemd `MemoryMax=` cap, and guest local `qubesdb.sock` defaults to mode `0666`.
  - Unverified assumptions: None regarding code reachability; note that Qubes OS classifies availability-only DoS outside its QSB security-bulletin bar (`ADV:06-LOW-DOS`).

- **Decisive observation for verification:**
  Write increasing numbers of distinct 3,000-byte keys from an unprivileged guest and inspect dom0 `qubesdb-daemon` RSS and entry count: without a quota, RSS grows linearly (~3.1 KiB/entry) without bound and all writes succeed; with a per-VM quota (excluding dom0-originated writes), guest writes above the cap fail cleanly without blocking dom0 writes.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  **Already reported (unfixed in `r44` and `r43`).** Tracked in `history.tsv` as `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion` (Part 2, previously reproduced on bare metal growing dom0 `qubesdb-daemon` from 2,124 KiB to 124,000 KiB across 40,000 writes) and open upstream PR `QubesOS/qubes-core-qubesdb#88` (`[open/bug:low] daemon: limit how much a qube can store in dom0`).

- **`r43` parity:**
  **Same vulnerable code in `r43`.** `daemon/db-core.c` is identical in `r43` and `r44`.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-qubesdb/daemon/db-core.c:qubesdb_insert`: checked `qubes-gui-daemon/common/list.c:list_insert` (unbounded circular linked-list helper, though callers in `xside.c` bind entries to X11 windows/resources rather than arbitrary string keys), `qubes-core-qubesdb/client/qdb-client.c:qdb_write` (client-side wrapper, no daemon-side state), and `qubes-linux-utils/qrexec-lib/unpack.c:create_entry` (file unpacker, bounded by qfile limits).
  - `qubesidx.py query "unbounded memory allocation linked list insert from guest vchan without limit"`: checked `qubes-core-qrexec/libqrexec/buffer.c:limited_malloc` (already enforces `BUFFER_LIMIT 50000000` with overflow checking) and `qubes-gui-daemon/common/list.c:list_insert` (checked above).

- **Confidence:** **High.** Directly verified in `r44`/`r43` source and already corroborated by bare-metal measurement in tracker `ADV:06-LOW-DOS`.

---

## LEAD Q44-G-0056-03 | qubes-core-qubesdb/daemon/db-core.c:145 | qubesdb_write dereferences NULL from failed malloc in memcpy before checking allocation return value

- **Trust boundary & call chain:** `guest -> dom0` (under memory pressure, e.g. induced via LEAD Q44-G-0056-02).
  1. Guest sends `QDB_CMD_WRITE` with `data_len > 0` (`1..3071`) over vchan port 111.
  2. `db-daemon.c:541` (`mainloop`) -> `db-cmds.c:760` (`handle_vchan_data`) -> `db-cmds.c:429` (`handle_write`) -> `db-core.c:132-155` (`qubesdb_write`).

- **Attacker control, vulnerable code, and failure mode:**
  The guest controls `data` and `data_len` (`1..3071`) and can drive dom0 memory exhaustion via LEAD Q44-G-0056-02 so `malloc(data_len)` returns `NULL`.

  Vulnerable code (`qubes-core-qubesdb/daemon/db-core.c:139-154`):
  ```c
      if (db_entry->value) {
          buffer_secure_zero(db_entry->value, db_entry->value_len);
          free(db_entry->value);
      }
      if (data_len) {
          db_entry->value = malloc(data_len);
          memcpy(db_entry->value, data, data_len);
      } else {
          db_entry->value = strdup("");
      }
      if (!db_entry->value) {
          fputs("malloc(3) failed\n", stderr);
          _exit(1);
      }
      db_entry->value_len = data_len;
      return 1;
  ```

  What goes wrong: When `data_len != 0` and `malloc(data_len)` returns `NULL`, line 145 executes `memcpy(NULL, data, data_len)` before the NULL check at line 149, causing immediate Undefined Behavior and a NULL-pointer dereference crash (SIGSEGV). Because `daemon/Makefile:10` compiles with `-O2` and glibc annotates `memcpy` with `__attribute__((nonnull(1, 2)))`, GCC can also treat `db_entry->value` as non-NULL after line 145 and optimize out the NULL check on the `data_len != 0` branch. Additionally, `db_entry->value` is already freed (lines 139-142) and new entries are already linked in `db->entries` before checking allocation, preventing clean error recovery without `_exit(1)`.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: `malloc(data_len)` must fail in dom0 `qubesdb-daemon` (requiring memory exhaustion or `RLIMIT_AS` limit). Note that because line 151 already calls `_exit(1)` on OOM, the security impact beyond LEAD Q44-G-0056-02 is limited to an unclean SIGSEGV/UB crash instead of a logged exit or graceful error return.

- **Decisive observation for verification:**
  In a unit/sanitizer test built with `-fsanitize=address,undefined` and a fault-injected `malloc` returning `NULL`, call `qubesdb_write(db, "/k", "abc", 3)`. Pre-fix triggers UBSan (`null pointer passed as argument 1, which is declared to never be null`) and SIGSEGV at `db-core.c:145` before reaching line 149; post-fix checks `if (!db_entry->value)` (or allocates into a temporary buffer before mutating `db_entry`) before `memcpy`.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  **Already reported (unfixed in `r44` and `r43`).** Tracked in `history.tsv` as `ADV:17-INFO-qubesdb-daemon-cleanup` and open upstream PR `QubesOS/qubes-core-qubesdb#89` (`[open/bug:low] daemon: check the value allocation before copying into it`).

- **`r43` parity:**
  **Same vulnerable code in `r43`.** `daemon/db-core.c` is identical in `r43` and `r44`.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-qubesdb/daemon/db-core.c:qubesdb_write`: checked `daemon/buffer.c:buffer_append` (checks `if (!newbuf)` before `memcpy` at lines 64-68), `client/qdb-client.c:qdb_read` (checks `if (!value)` before reading at line 412), and `daemon/db-core.c:qubesdb_init` (unchecked `strdup("")` at line 34, startup-only and never copied into).
  - `qubesidx.py query "malloc followed by memcpy before checking allocation return value NULL"`: checked `qubes-core-qrexec/libqrexec/exec.c:memdupnul` (checks `if (buf == NULL)` before `memcpy` at lines 526-531), `qubes-gui-daemon/gui-common/double-buffer.c:double_buffer_append` (checks `if (!newbuf)` before `memcpy` at lines 68-73), and `qubes-core-qrexec/libqrexec/buffer.c:limited_malloc` (checks `if (!ret)` and aborts). None of the checked variants repeat the copy-before-NULL-check bug.

- **Confidence:** **High** for the bug itself (obvious source-level UB/NULL dereference, already verified under UBSan in tracker evidence); low standalone security impact because OOM already terminates the per-VM daemon.

---

## LEAD Q44-G-0056-04 | qubes-core-qubesdb/daemon/db-core.c:250 | Directory QDB_CMD_RM silently bypasses watches registered on deeper paths

- **Trust boundary & call chain:** `guest -> dom0` (e.g., `sys-usb`, block backend VM, or `sys-audio` -> dom0 `qubesd` watchers; also affects any local watcher on a deeper path when a parent prefix is removed).
  1. A higher-trust watcher registers a QubesDB watch on a specific key or subdirectory (e.g. `qubesd` watching `/qubes-block-devices`, `/qubes-usb-devices`, `/audio-input-request/`, or `pacat-simple-vchan` watching `/audio-input-config/<vm>`, or `qubes-firewall` watching `/qubes-firewall/`, `/connected-ips`, `/connected-ips6`).
  2. Peer sends `QDB_CMD_RM` with a shorter parent directory prefix ending in `'/'` (such as `"/"` or `"/audio-input-request/"` or `"/qubes-usb-devices/"`).
  3. `db-daemon.c:541` (`mainloop`) -> `db-cmds.c:774` (`handle_vchan_data`) -> `db-cmds.c:481` (`handle_rm`) -> `db-core.c:157-188` (`qubesdb_remove`, deletes every matching descendant entry and returns boolean `1`) -> `db-cmds.c:498` (`qubesdb_fire_watches(d->db, hdr->path)` with only the prefix `"/"`) -> `db-core.c:250`.

- **Attacker control, vulnerable code, and failure mode:**
  The untrusted guest controls `hdr->path` in `QDB_CMD_RM` (any valid path ending in `'/'`, including `"/"`).

  Vulnerable code (`qubes-core-qubesdb/daemon/db-core.c:173-187` and `244-252`):
  ```c
      entry = qubesdb_search(db, path, !remove_dir);
      if (!entry)
          return 0;
      while (entry->next != entry && strncmp(entry->path, path, cmp_len) == 0) {
          tmp_entry = entry;
          entry = entry->next;

          tmp_entry->prev->next = tmp_entry->next;
          tmp_entry->next->prev = tmp_entry->prev;
          buffer_secure_zero(tmp_entry->value, tmp_entry->value_len);
          free(tmp_entry->value);
          free(tmp_entry);
          anything_removed = 1;
      }
      return anything_removed;
  ```
  ```c
  int qubesdb_fire_watches(struct qubesdb *db, char *path) {
      struct qubesdb_watch *watch;
      int fired_anything = 0;

      watch = db->watches;
      while (watch) {
          if (strncmp(watch->path, path, watch->cmp_len) == 0) {
  ```

  What goes wrong: `qubesdb_remove()` frees every entry under the removed directory prefix and discards their individual paths, returning only `anything_removed` (`1`). `handle_rm()` then passes the shorter directory prefix (e.g. `"/"`) to `qubesdb_fire_watches()`. Line 250 tests `strncmp(watch->path, path, watch->cmp_len) == 0`, which checks only whether `watch->path` is a prefix of `path` (not whether the removed directory `path` is a prefix of `watch->path`). Consequently, any watch on a deeper key (e.g. `/qubes-usb-devices`, `cmp_len=19`) or deeper directory (e.g. `/audio-input-request/`, `cmp_len=21`) fails `strncmp` against `"/"` and receives **zero watch notifications** even though its watched keys were deleted from the database. Note also that `qubes-core-admin/qubes/vm/__init__.py:665-669` (`LocalVM._qdb_watch_reader`) repeats the one-way prefix check (`watched_path == path or (watched_path.endswith("/") and path.startswith(watched_path))`), so firing per-deleted-key events (rather than only the removed prefix) is required for `qubesd` to dispatch `domain-qdb-change:*`.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: Any watcher monitoring a child key or subdirectory whose entries can be wiped via a parent-directory `QDB_CMD_RM`.
  - Security impact caveat (important): Across current default Qubes OS watchers audited in `r44`, `BlockDeviceExtension` (`/qubes-block-devices`) and `USBDeviceExtension` (`/qubes-usb-devices`) already rely on the untrusted backend VM explicitly writing the sentinel key to notify dom0, so a compromised backend VM could already omit that write; `MicExtension` (`/audio-input-request/`) only acts on `b"1"` writes; `pacat-simple-vchan` watches `/audio-input-config/<vm>` in its own AudioVM QubesDB (where dom0 removes exact keys, not `/`); and `qubesagent/firewall.py` watches `/qubes-firewall/`, `/connected-ips`, `/connected-ips6` in `sys-firewall` (where dom0 removes `/qubes-firewall/<ip>/`, beneath `/qubes-firewall/`). Thus, while this is a definite violation of the documented QubesDB watch contract (`include/qubesdb.h:48-55,89-90`) and lets a guest silently delete watched keys without firing dom0 watches, its immediate security exploitability on current default Qubes watchers is low unless a consumer relies on watch delivery to detect deletion of a sub-key (or dom0 uses parent-directory removal above a watched subpath).

- **Decisive observation for verification:**
  Register a local watch on `/dir/key` (and on `/dir/`), insert `/dir/key = "1"`, then issue `QDB_CMD_RM "/"` over vchan (or local socket). Verify that `/dir/key` is deleted (`QDB_CMD_READ /dir/key` returns `QDB_RESP_ERROR_NOENT`), yet neither the `/dir/key` watch nor the `/dir/` watch receives any `QDB_RESP_WATCH` notification (`qubesdb_fire_watches` returns `0`).

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  **Previously noted only in archived `ref/tracker/audit/phase1/qubesdb.md` (#8, "Prefix removal misses child watches"); not in `history.tsv`, no standalone advisory, and no upstream issue or PR.** Still unfixed in `r44` and `r43`.

- **`r43` parity:**
  **Same vulnerable code in `r43`.** `daemon/db-core.c` and `daemon/db-cmds.c` are identical in `r43` and `r44`.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-qubesdb/daemon/db-core.c:qubesdb_fire_watches`: checked `qubes-core-admin/qubes/vm/__init__.py:LocalVM._qdb_watch_reader` (lines 665-669: has the same one-way `path.startswith(watched_path)` matching, so it would ignore a parent-prefix event `"/"` unless `qubesdb-daemon` emits per-deleted-key notifications), `daemon/db-core.c:qubesdb_add_watch`, and `client/qdb-client.c:qdb_read_watch`.
  - `qubesidx.py query "watch prefix match strncmp directory remove misses child path notifications"`: checked `daemon/db-core.c:qubesdb_remove` (returns only boolean instead of firing per removed key), `daemon/db-core.c:qubesdb_add_watch` (computes `cmp_len` for one-way matching only), and `qubes-core-vchan-xen/vchan/io.c:libvchan__watch_peer_death` (uses XenStore watches, not QubesDB).

- **Confidence:** **Medium.** The watch-bypass bug in `qubesdb_remove` + `qubesdb_fire_watches` is 100% confirmed in source, rated medium rather than high purely because current default Qubes OS watchers do not rely on guest-initiated key deletion for security enforcement.

---

## LEAD Q44-G-0056-05 | qubes-core-qubesdb/daemon/db-core.c:165 | Empty path in QDB_CMD_RM causes 1-byte out-of-bounds array underflow read at path[-1]

- **Trust boundary & call chain:** `guest -> dom0` (any compromised qube -> its per-VM dom0 `qubesdb-daemon`).
  1. Guest sends a 72-byte `struct qdb_hdr` over Xen vchan port 111 with `type = QDB_CMD_RM` (`4`), `path[0] = '\0'`, `data_len = 0`.
  2. `db-daemon.c:541` (`mainloop`) -> `db-cmds.c:735` (`handle_vchan_data`) -> `db-cmds.c:96-138` (`verify_hdr(&untrusted_hdr, 1)` -> `verify_path("")` at `db-cmds.c:38-72`, which returns `1` because `path_len == 0` skips the validation loop).
  3. `db-cmds.c:774` (`handle_rm(d, NULL, &hdr)`) -> `db-cmds.c:481` (`qubesdb_remove(d->db, hdr->path)`) -> `db-core.c:163-166`.

- **Attacker control, vulnerable code, and failure mode:**
  The untrusted guest supplies `hdr->path = ""` in a `QDB_CMD_RM` header.

  Vulnerable code (`qubes-core-qubesdb/daemon/db-core.c:163-171`):
  ```c
      cmp_len = (int)strlen(path);
      /* check if requested whole dir remove */
      if (path[cmp_len-1] == '/') {
          remove_dir = 1;
      } else {
          /* compare with trailing \0 for exact match */
          cmp_len++;
          remove_dir = 0;
      }
  ```

  What goes wrong: When `path` is `""`, `cmp_len` is `0`, and `path[cmp_len - 1]` evaluates `path[-1]` — a 1-byte out-of-bounds subobject array underflow read (strict C Undefined Behavior, trapping under `-fsanitize=bounds` / `-fsanitize=undefined`, and a heap/stack OOB read if `qubesdb_remove` is ever called with a standalone buffer). Note that `qubesdb_add_watch` (`db-core.c:207`) explicitly guards `if (new_watch->cmp_len >= 2 && ...)`, whereas `qubesdb_remove` omits the length guard.
  **Important mitigation/scope note:** In all current production callers (`handle_rm` via `handle_vchan_data`/`handle_client_data`), `path` is the `char path[64]` member at offset 1 of `struct qdb_hdr` (`include/qubesdb.h:122-133`), immediately preceded by `uint8_t type` at offset 0. Thus in standard non-sanitized builds, `hdr->path[-1]` reads `hdr->type` (`QDB_CMD_RM == 4 != '/'`), taking the `else` branch (`cmp_len = 1`, `remove_dir = 0`), calling `qubesdb_search(db, "", 1)` -> `NULL`, and returning `0` with no crash or information leak.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: Any running qube can trigger the UB path over vchan port 111. However, no crash, memory corruption, or info leak occurs in production non-sanitized GCC builds due to `struct qdb_hdr` field layout (`hdr->type == 4` at offset -1 from `hdr->path`).

- **Decisive observation for verification:**
  Build `db-core.c` and `db-cmds.c` with `-fsanitize=address,undefined` (`-fsanitize=bounds`) and feed a valid `QDB_CMD_RM` frame with `path = ""` and `data_len = 0` to `handle_vchan_data()`. Pre-fix triggers UBSan `index -1 out of bounds for type 'char[64]'` at `db-core.c:165` (and ASan heap-buffer-overflow if `qubesdb_remove` is invoked on a heap-allocated `""`); post-fix returns `0` immediately when `cmp_len == 0` (or rejects empty `QDB_CMD_RM` in `handle_rm`).

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  **Already reported and partially refuted/downgraded (still unfixed in `r44` and `r43`).** Originally reported in `ref/tracker/audit/phase1/qubesdb.md` (#1) and explicitly re-evaluated in `history.tsv` -> `ADV:17-INFO-qubesdb-daemon-cleanup` ("Claim 1: removing an empty key"), which refuted the overstated heap-OOB claim because `path` sits inside stack `struct qdb_hdr` after `hdr->type`. Fixed in local tracker patch `patches/qubes-core-qubesdb.patch`, not merged upstream.

- **`r43` parity:**
  **Same vulnerable code in `r43`.** `daemon/db-core.c` and `daemon/db-cmds.c` are identical in `r43` and `r44`.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-qubesdb/daemon/db-core.c:qubesdb_remove`: checked `daemon/db-core.c:qubesdb_insert` (safe: checks `path[0] != '/'` before `path[strlen(path)-1]`), `daemon/db-core.c:qubesdb_add_watch` (safe: checks `cmp_len >= 2` before `path[cmp_len-2]`), and `client/qdb-client.c:verify_path` (safe: checks `if (path[0] != '/') return 0;`, rejecting empty paths on the client side).
  - `qubesidx.py query "strlen path index minus one without checking empty string length zero"`: checked `daemon/db-cmds.c:verify_path` (confirmed root enabler: accepts `path_len == 0` so empty `QDB_CMD_MULTIREAD` works, without per-command non-empty enforcement in `handle_rm`) and `python/qubesdb.c:parse_handle_path` (checks `strlen(*path) != path_len` and delegates to `qdb-client.c:verify_path`, which rejects empty paths).

- **Confidence:** **Low** (as a security defect: while the C UB at `db-core.c:165` is 100% real and guest-reachable over vchan, the `struct qdb_hdr` layout prevents any crash or info leak in production builds, matching `ADV:17-INFO-qubesdb-daemon-cleanup`'s downgrade).
