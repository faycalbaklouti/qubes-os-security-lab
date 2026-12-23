# Security Audit Findings: Q44-G-0054

Chunk: `Q44-G-0054` | tree `r44` | `qubes-core-qubesdb/daemon/buffer.c:1-112;qubes-core-qubesdb/daemon/buffer.h:1-58`

## LEAD Q44-G-0054-01 | qubes-core-qubesdb/daemon/buffer.c:63 | Signed 32-bit integer overflow in buffer_append() skips reallocation and causes OOB heap write in dom0 qubesdb-daemon

- **Trust boundary and call chain:** `guest -> dom0` (compromised AppVM, DispVM, TemplateVM, USBVM, or NetVM attacking its per-VM root `qubesdb-daemon` in dom0).
  - `qubes-core-qubesdb/daemon/db-daemon.c:542` `mainloop()` -> `qubes-core-qubesdb/daemon/db-cmds.c:707` `handle_vchan_data()` -> `db-cmds.c:465` `handle_rm()` (`db-cmds.c:484`) or `db-cmds.c:405` `handle_write()` (`db-cmds.c:445`) or `db-cmds.c:553` `handle_multiread()` (`db-cmds.c:585,587`) -> `db-cmds.c:162` `write_vchan_or_client()` (`db-cmds.c:201,222`) -> `qubes-core-qubesdb/daemon/buffer.c:61` `buffer_append()` (`buffer.c:63,64,78,79`).
  - Secondary path for local dom0 watch clients: guest `QDB_CMD_WRITE`/`QDB_CMD_RM` -> `db-core.c:236` `qubesdb_fire_watches()` (`db-core.c:254`) -> `db-cmds.c:332` `write_client_buffered()` (`db-cmds.c:345,364`) -> `buffer.c:61` `buffer_append()`.
- **Attacker control, vulnerable code, and failure mode:**
  - By stalling reads from its 4 KiB dom0->guest vchan ring while sending valid `QDB_CMD_RM` (for any nonexistent path) or `QDB_CMD_WRITE` requests, the guest causes dom0's `qubesdb-daemon` to append 72-byte `struct qdb_hdr` replies (containing up to 63 guest-controlled path bytes) into `d->vchan_buffer` without bound, and can also advance `b->data_offset` arbitrarily by reading any prefix of bytes from the vchan ring (`buffer_substract()` at `db-cmds.c:207`).
  - Vulnerable definitions in `qubes-core-qubesdb/daemon/buffer.h:31-36`:
    ```c
    struct buffer {
        char *buffer;
        int buffer_size;
        int data_offset;
        int data_count;
    };
    ```
  - Vulnerable code in `qubes-core-qubesdb/daemon/buffer.c:61-81`:
    ```c
    int buffer_append(struct buffer *b, char *buf, int size)
    {
        if (size + b->data_offset + b->data_count > b->buffer_size) {
            int newsize = b->data_count + size + BUFFER_SIZE_MIN;
            char *newbuf;
            newbuf = malloc(newsize);
            if (!newbuf) {
                perror("malloc");
                return 0;
            }
            memcpy(newbuf, b->buffer + b->data_offset, b->data_count);
            buffer_secure_zero(b->buffer, b->buffer_size);
            free(b->buffer);
            b->buffer = newbuf;
            b->buffer_size = newsize;
            b->data_offset = 0;
        }
        memcpy(b->buffer + b->data_offset + b->data_count, buf, size);
        b->data_count += size;
        return 1;
    }
    ```
  - All three buffer fields (`buffer_size`, `data_offset`, `data_count`) and `size` are signed 32-bit `int`. If `b->buffer_size` reaches just below `INT_MAX` (for example `2,147,483,644`, allocated cleanly from `b->data_count = 2,147,475,380` + `size = 72` + `BUFFER_SIZE_MIN = 8192`) and subsequent appends bring `b->data_offset + b->data_count` within `size` bytes of `INT_MAX` (for example `2,147,483,588`, with 56 bytes free in `b->buffer`):
    1. At `buffer.c:63`, `size + b->data_offset + b->data_count` (`72 + 2,147,483,588 = 2,147,483,660`) overflows signed 32-bit `int` (UB in C; wraps to `-2,147,483,636` in two's complement).
    2. Because `-2,147,483,636 > 2,147,483,644` is false, reallocation is skipped.
    3. At `buffer.c:78`, `(b->buffer + b->data_offset) + b->data_count` evaluates in 64-bit pointer arithmetic without wrapping, and `memcpy()` writes 72 bytes starting 56 bytes before the end of `b->buffer` — a 16-byte heap buffer overflow write.
    4. If `b->data_offset == 0`, `b->data_count += 72` (`buffer.c:79`) wraps `data_count` to `-2,147,483,636`, causing the next `buffer_append()` to write ~2 GiB before `b->buffer`, or causing `write_vchan_or_client()` (`db-cmds.c:190-207`) to see a truthy negative `buf_datacount`, pass it sign-extended to `size_t` into `vchan_write_nonblock()`, and hit `assert(count <= b->data_count)` (`buffer.c:95`) aborting dom0's daemon.
    5. Worse, if the guest first drained any non-zero prefix from the vchan so `b->data_offset > 0` (for example `data_offset = 647,483,600`, `data_count = 1,500,000,000`, `buffer_size = 2,147,483,640`), `b->data_count += 72` stays positive (`1,500,000,072`) while `size + b->data_offset + b->data_count` remains wrapped negative on every subsequent append, producing an arbitrarily long linear out-of-bounds heap overwrite past the end of the `mmap()`-backed `b->buffer` allocation with attacker-controlled `hdr->path` (or DB value) bytes.
- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - Any compromised guest can reach `buffer_append()` on its dom0 `qubesdb-daemon` (started as root by `qubesd` at `qubes-core-admin/qubes/vm/qubesvm.py:2656-2660` with no systemd `MemoryMax` cap).
  - Practical barrier on default Qubes OS installs (`dom0_mem=max:4096M` plus swap): reaching `b->buffer_size ~= 2 GiB` requires ~4 GiB of backed virtual memory in dom0 during the final reallocation (both old and new ~2 GiB buffers are live simultaneously and touched by `memcpy` + `explicit_bzero`) without dom0 OOM-killing `qubesdb-daemon` first, AND surviving ~262,144 linear `+8 KiB` reallocations totaling ~512 TiB of `memcpy` + `explicit_bzero` (hours of dom0 CPU time).
  - Unverified assumption: whether an adjacent writable mapping sits immediately above a ~2 GiB glibc `mmap` chunk in Fedora 41/44 dom0's `qubesdb-daemon` address space versus hitting an unmapped page (SIGSEGV).
- **Decisive verification observation:**
  - In a standalone unit test built with `-fsanitize=address,undefined` linking `daemon/buffer.c`, construct a `struct buffer` whose `buffer_size`, `data_offset`, and `data_count` sit just below `INT_MAX` (e.g., `buffer_size = INT_MAX - 7`, `data_offset = 1000`, `data_count = INT_MAX - 1020`, using a small backing buffer only for the bounds-check arithmetic test or on a 64-bit host with sufficient virtual memory for full backing), call `buffer_append(b, payload, 72)`, and observe: before fix, UBSan reports signed integer overflow at `buffer.c:63`, reallocation is skipped, and ASan reports a heap-buffer-overflow WRITE at `buffer.c:78` (while `b->data_count` remains positive); after switching `struct buffer` sizes to `size_t` with overflow checks and a hard maximum buffer size cap, `buffer_append()` rejects the append cleanly with return `0` and zero OOB writes.
- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - Not in any QSB. Previously patched internally in tracker patches `patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-core-qubesdb-*.patch` ("guard buffer_append() against signed int overflow") and `patches/verified/ecosystem-xenstored-20261211/12-qubes-core-qubesdb-zero-freed-entries-and-slack.patch` (first revision of `QubesOS/qubes-core-qubesdb#89`), and mentioned briefly in `audit/phase1/qubesdb.md` item 4.
  - **Still unfixed upstream and dropped from our open PRs:** `QubesOS/qubes-core-qubesdb#89` rev2 (`GITHUB-SNAPSHOT/QubesOS__qubes-core-qubesdb__89.diff`) dropped all `buffer.c` edits, and `QubesOS/qubes-core-qubesdb#88` rev2 (`QubesOS__qubes-core-qubesdb__88.diff`) dropped all `vchan_buffer` caps. Open PR `QubesOS/qubes-core-qubesdb#80` (`starius`) would eliminate reachability via a 16 MiB cap and `size_t` helpers, but remains unmerged. The `data_offset > 0` continuous linear OOB overwrite behavior was not previously noted.
- **Comparison with `r43`:** Present and byte-identical in `/srv/lanes/qubeswave/trees/r43/qubes-core-qubesdb/daemon/buffer.c` and `buffer.h`.
- **Cross-repo variant check (`qubesidx.py similar` and `qubesidx.py query`):**
  - `qubesidx.py similar r44:qubes-core-qubesdb/daemon/buffer.c:buffer_append` top hits checked:
    - `r44:qubes-core-qrexec/libqrexec/buffer.c:buffer_append` (score 0.8884): **not vulnerable** — enforces `BUFFER_LIMIT = 50000000` (`#if BUFFER_LIMIT >= INT_MAX / 2 #error`), checks `len < 0 || len > BUFFER_LIMIT`, and uses `__builtin_add_overflow()` in `limited_malloc()`.
    - `r44:qubes-gui-daemon/gui-common/double-buffer.c:double_buffer_append` (score 0.8855): **not vulnerable to `INT_MAX` overflow** — enforces `(unsigned)size > BUFFER_SIZE_MAX` and `newsize > BUFFER_SIZE_MAX` where `BUFFER_SIZE_MAX = 10000000` (`<< INT_MAX`), exiting before overflow can occur.
  - `qubesidx.py query --tree r44 'unbounded buffer append signed integer overflow malloc reallocation memcpy'` top hits checked: same two sibling buffer implementations (`double_buffer_append` score 0.7632, `libqrexec/buffer.c` `limited_malloc`/`buffer_append` scores 0.7571/0.7168) plus `qubes-core-qrexec/libqrexec/exec.c:memdupnul` (score 0.6549, unrelated single-string allocator). No other unguarded `int`-overflowing append variant found in `r44`.
- **Confidence:** `medium` — the signed 32-bit `int` overflow skipping reallocation into an OOB heap write is mathematically certain in both `r44` and `r43`, and the guest controls `d->vchan_buffer` growth and `data_offset`, but practical exploitation on default Qubes OS dom0 (`maxmem=4096M`) is heavily constrained by the ~4 GiB peak RAM/swap requirement and hours of quadratic reallocation time before reaching `INT_MAX`.

---

## LEAD Q44-G-0054-02 | qubes-core-qubesdb/daemon/buffer.c:63 | Unbounded linear-growth buffer_append() lets any guest exhaust dom0 memory and CPU (O(N^2) copy/zero) and desynchronize vchan on ignored OOM

- **Trust boundary and call chain:** `guest -> dom0` (any compromised AppVM, DispVM, TemplateVM, USBVM, or NetVM attacking its per-VM root `qubesdb-daemon` in dom0, affecting dom0 memory/CPU availability and local dom0 clients of that daemon).
  - Primary vchan path: guest stops reading dom0->guest vchan ring (4 KiB) and sends repeated `QDB_CMD_RM` (for a nonexistent path) or single-key `QDB_CMD_WRITE` -> `qubes-core-qubesdb/daemon/db-daemon.c:542` `mainloop()` -> `db-cmds.c:707` `handle_vchan_data()` -> `db-cmds.c:484` `handle_rm()` (or `db-cmds.c:445` `handle_write()`, or `db-cmds.c:585,587` `handle_multiread()`) -> `db-cmds.c:162` `write_vchan_or_client()` (`db-cmds.c:201,222`, return value ignored) -> `qubes-core-qubesdb/daemon/buffer.c:61` `buffer_append()`.
  - Secondary watch-client path: guest writes/removes a watched key while a dom0 watch client is slow or paused reading its Unix socket -> `db-core.c:254` `qubesdb_fire_watches()` -> `db-cmds.c:332` `write_client_buffered()` (`db-cmds.c:345,364`, return value ignored) -> `buffer.c:61` `buffer_append()`.
- **Attacker control, vulnerable code, and failure mode:**
  - Any untrusted guest controls both backpressure (by not draining its 4 KiB vchan ring) and the rate/count of reply-producing commands (`QDB_CMD_RM` on a nonexistent key sends a 72-byte `QDB_RESP_OK` at `db-cmds.c:482-484` while adding 0 bytes to `d->db`).
  - Vulnerable code in `qubes-core-qubesdb/daemon/buffer.c:61-81`:
    ```c
    int buffer_append(struct buffer *b, char *buf, int size)
    {
        if (size + b->data_offset + b->data_count > b->buffer_size) {
            int newsize = b->data_count + size + BUFFER_SIZE_MIN;
            char *newbuf;
            newbuf = malloc(newsize);
            if (!newbuf) {
                perror("malloc");
                return 0;
            }
            memcpy(newbuf, b->buffer + b->data_offset, b->data_count);
            buffer_secure_zero(b->buffer, b->buffer_size);
            free(b->buffer);
            b->buffer = newbuf;
            b->buffer_size = newsize;
            b->data_offset = 0;
        }
        memcpy(b->buffer + b->data_offset + b->data_count, buf, size);
        b->data_count += size;
        return 1;
    }
    ```
  - Caller OOM drop in `qubes-core-qubesdb/daemon/db-cmds.c:197-205` (and identical pattern at `db-cmds.c:218-225, 343-347, 362-366`):
    ```c
        if (ret < 0) {
            if (errno == EAGAIN || errno == EWOULDBLOCK) {
                /* receiver doesn't have space for more data,
                 * buffer actual requested data and exit */
                buffer_append(write_queue, data, data_len);
                return 1;
            }
            perror("vchan/client write");
            return 0;
        }
    ```
  - Three compounding failures occur:
    1. **Unbounded dom0 memory exhaustion (bypassing DB quotas):** `buffer_append()` has no upper bound on `b->buffer_size` / `b->data_count`. Using `QDB_CMD_RM` on a nonexistent key (or overwriting one key with 0-byte value) grows `d->vchan_buffer` in dom0's root `qubesdb-daemon` (no cgroup memory cap) until dom0 OOMs, while adding 0 entries to `d->db` (so database-only caps such as PR #88 rev2 do not stop it).
    2. **`O(N^2)` CPU and memory-bandwidth amplification:** `newsize = b->data_count + size + BUFFER_SIZE_MIN` (`buffer.c:64`) grows linearly by only 8 KiB (`BUFFER_SIZE_MIN = 8192`). Every 8 KiB (~114 requests of 72 bytes), `buffer_append()` allocates a new buffer, copies all `b->data_count` bytes (`buffer.c:71`), and zeroes all `b->buffer_size` bytes with `explicit_bzero()` (`buffer.c:72`). Buffering `N` bytes touches `~N^2 / 8192` bytes: buffering 64 MiB (~932k `QDB_CMD_RM` headers) triggers ~8,192 reallocations touching ~512 GiB of RAM in dom0, pegging a dom0 CPU core and blocking the single-threaded per-VM daemon from serving dom0 local clients (`qubesd`, `qubes-guid`, `qvm-*`). Even with a 16 MiB cap (as in PR #80), linear `+8 KiB` growth still touches ~32 GiB of RAM per 16 MiB fill.
    3. **Silent byte loss and stream desynchronization on OOM:** When `malloc(newsize)` fails (`buffer.c:67-70`), `buffer_append()` returns `0`, but all four callers (`db-cmds.c:201,222,345,364`) ignore the return value and `write_vchan_or_client()` returns `1`. For two-call messages (`hdr` at `db-cmds.c:439` / `585`, body at `db-cmds.c:441` / `587`) or partial writes (`db-cmds.c:222,364`), dropping the tail corrupts the binary framing on the vchan or local Unix socket.
- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - Zero user interaction and zero non-default configuration required; any compromised guest with access to its own QubesDB vchan (root or `qubes` group in a Linux guest, or any process connecting to the vchan if the guest's `qubesdb-daemon` is stopped/replaced) can trigger it immediately.
  - Note on Qubes OS threat model: availability-only DoS (memory/CPU exhaustion) is generally treated as outside strict QSB scope (`ADV:06-LOW`), though cross-boundary dom0 resource exhaustion and OOM-induced daemon/framing failure remain real dom0 reliability and availability defects.
- **Decisive verification observation:**
  - Connect a vchan client to a `qubesdb-daemon` instance, leave the daemon->client vchan ring unread, send 100,000 valid 72-byte `QDB_CMD_RM` headers for `"/nonexistent"`, and measure (a) daemon RSS and `d->vchan_buffer->buffer_size` (grows past 7 MiB with 0 DB entries added), (b) total bytes copied/zeroed and CPU time vs linear scaling (shows quadratic growth as message count doubles from 50k to 100k to 200k), and (c) under an artificial `RLIMIT_AS` or allocator failure on `buffer_append()`, observe `write_vchan_or_client()` returning `1` despite `buffer_append()` returning `0`, producing a truncated/desynchronized stream when the client resumes reading.
- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - Partially known / open upstream, not fixed:
    - Unbounded `vchan_buffer` growth for stalled guests is the subject of open PR `QubesOS/qubes-core-qubesdb#80` (`starius`, 2026-10-08, unmerged in `r44` and `r43`).
    - Ignored `buffer_append()` OOM returns and uncapped queues were noted in tracker `audit/phase1/qubesdb.md` item 4 and in `QubesOS/qubes-core-qubesdb#88` rev1 (1 MiB queued-reply cap), but **PR #88 rev2 dropped the `vchan_buffer` cap** and only limits `d->db->size` (`ADV:06-LOW`).
    - The **`O(N^2 / 8192)` linear `+ BUFFER_SIZE_MIN` reallocation + `explicit_bzero()` CPU/memory-bandwidth amplification** in `buffer.c:64-73` is **new** (not reported in `history.tsv`, tracker advisories, or open PRs).
- **Comparison with `r43`:** Present and byte-identical in `/srv/lanes/qubeswave/trees/r43/qubes-core-qubesdb/daemon/buffer.c` and `buffer.h`.
- **Cross-repo variant check (`qubesidx.py similar` and `qubesidx.py query`):**
  - `qubesidx.py similar r44:qubes-core-qubesdb/daemon/buffer.c:buffer_append` top hits checked:
    - `r44:qubes-core-qrexec/libqrexec/buffer.c:buffer_append` (score 0.8884): capped at `BUFFER_LIMIT = 50000000` (50 MB) and aborts cleanly on overflow/OOM (no silent byte drop), though it also reallocates+copies linearly on every append/remove (explicitly noted as a known trade-off in `libqrexec/buffer.c:72-76`, capped at 50 MB and without `explicit_bzero`).
    - `r44:qubes-gui-daemon/gui-common/double-buffer.c:double_buffer_append` (score 0.8855): capped at `BUFFER_SIZE_MAX = 10000000` (10 MB) and exits on overflow/OOM (no silent byte drop); shares the same `+ BUFFER_SIZE_MIN` (8 KiB) linear reallocation growth (`double-buffer.c:61`) up to 10 MB (no `explicit_bzero`, and driven mainly by dom0->guest GUI events/clipboard rather than arbitrary guest reply floods).
  - `qubesidx.py query --tree r44 'quadratic buffer append linear growth explicit_bzero vchan write queue'` top hits checked: `qubes-gui-daemon/gui-common/txrx-vchan.c:write_data` (score 0.7338, delegates to capped `double_buffer_append`), `qubes-core-qrexec/libqrexec/txrx-vchan.c:write_vchan_all` (score 0.7225, blocking write loop, no heap queue), `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:vchan_wr` (score 0.6864, fixed ring/buffer), and `qubes-core-qubesdb/daemon/db-cmds.c:write_vchan_or_client` (score 0.6748, caller of this lead).
- **Confidence:** `high` — directly triggerable by any untrusted guest under Qubes OS defaults with zero preconditions; all code paths, missing bounds, quadratic reallocation math, and ignored return values are verified directly in `r44` and `r43`.
