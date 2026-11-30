> **Archived first-pass audit notes.** Written before the hostile reviews. Some claims and severity labels below were later lowered or refuted. Reviewed version: [QubesDB daemon](../../advisories/02-outside-threat-model-worth-fixing/17-INFO-qubesdb-daemon-cleanup.md).

# QubesDB defensive review

Checkout: `0e21ba358084e873812e14065633cbc4d3cf6971`. Paths below are relative to `/srv/qubes-lab/repos/qubes-core-qubesdb`. Source-confirmed; no live protocol tests run. No HIGH or CRITICAL impact established.

**Coverage baseline:** No tracked unit or regression suite. The only in-tree executable test harness is `fuzz/db-daemon_fuzzer.c:127-142`, with seeds `simple_write1`, `double_write1`, and `simple_multiread1`, built by `fuzz/Makefile:7-13`. It exercises vchan dispatch only; its mock always reports write capacity. It skips normal initialization and can spin on incomplete input. External CI coverage was not assessed.

## 1. Empty removal key indexes before the path — MEDIUM | out-of-bounds read
`daemon/db-core.c:163-166`
```c
    cmp_len = (int)strlen(path);
    /* check if requested whole dir remove */
    if (path[cmp_len-1] == '/') {
        remove_dir = 1;
```
Header validation permits empty paths; both dispatchers can reach removal (`daemon/db-cmds.c:122-128`, `daemon/db-cmds.c:456-471`, `daemon/db-cmds.c:745-748`, `daemon/db-cmds.c:830-832`). Unlike empty MULTIREAD, empty RM is not a defined operation. No crash is inferred. **Coverage:** vchan fuzz only, no empty-RM assertion. **Fix/test:** Reject empty RM in the handler with an error and guard zero length inside core before indexing. Check empty rejection, unchanged DB, and unchanged valid exact and directory removal.

## 2. Partial local input stalls the POSIX event loop — MEDIUM | blocking stream I/O
`daemon/db-cmds.c:252-264`
```c
        count = 0;
        while (count < data_len) {
            ret = read(c->fd, data + count, data_len - count);
            if (ret < 0) {
                if (errno == ECONNRESET)
                    return 0;
                perror("client read");
                return 0;
            }
            /* EOF */
            if (ret == 0)
                return 0;
            count += ret;
```
Poll tells the single loop that *some* data is ready; the accepted socket is blocking, and the handler waits inline for the full header and then the body (`daemon/db-daemon.c:169-179`, `daemon/db-daemon.c:549-565`, `daemon/db-cmds.c:407-409`). A pause mid-message stalls unrelated clients and vchan. **Coverage:** no socket-loop tests. **Fix/test:** Use nonblocking accepted sockets and per-client bounded receive state (header then validated body); preserve nonblocking mode during writes, yield on EAGAIN, and drop incomplete frames on EOF. With two socketpairs, hold a partial header or body on one; the other must complete before the remainder arrives and dispatches once.

## 3. Frame length handling leaves connections out of sync — MEDIUM | protocol framing
`daemon/db-cmds.c:834-845`
```c
        case QDB_CMD_WATCH:
            ret = qubesdb_add_watch(d->db, hdr.path, client);
            hdr.type = ret ? QDB_RESP_OK : QDB_RESP_ERROR;
            hdr.data_len = 0;
            if (!write_vchan_or_client(d, client, (char*)&hdr, sizeof(hdr)))
                ret = 0;
            break;

        case QDB_CMD_UNWATCH:
            ret = qubesdb_remove_watch(d->db, hdr.path, client);
            hdr.type = ret ? QDB_RESP_OK : QDB_RESP_ERROR_NOENT;
            hdr.data_len = 0;
```
`daemon/db-cmds.c:750-757`
```c
        case QDB_RESP_OK:
            break;
        case QDB_RESP_ERROR:
            fprintf(stderr, "received error from peer\n");
            if (hdr.data_len) {
                fprintf(stderr, "FATAL: error packet contains some unexpected data\n");
                return 0;
            }
```
WATCH/UNWATCH accept a nonzero body but respond without consuming it. Vchan OK likewise leaves its body unread, unlike ERROR. Leftover bytes may be parsed as a header. Rejected POSIX headers also drain even oversized lengths through a blocking read (`daemon/db-cmds.c:281-289`, `daemon/db-cmds.c:802-810`); an incomplete rejected frame can stall the loop. **Coverage:** no frame-recovery assertions; no socket tests. **Fix/test:** Enforce per-type body rules before side effects, close on oversized frame lengths without draining, and reject invalid vchan/ACK frames. Drain only bounded frames if recovering locally. Test each affected type for no side effects and intact next frame or explicit disconnect.

## 4. Egress queues silently lose bytes under allocation failure — MEDIUM | queue arithmetic and OOM handling
`daemon/buffer.c:61-69`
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
```
`daemon/db-cmds.c:213-219`
```c
        if (ret < 0) {
            if (errno == EAGAIN || errno == EWOULDBLOCK) {
                /* receiver doesn't have space for more data,
                 * buffer remaining requested data and exit */
                buffer_append(write_queue, data+count, data_len-count);
                return 1;
            }
```
Slow receivers grow uncapped queues with potentially overflowing signed additions. Callers may report success after append failure drops frame bytes (also `daemon/db-cmds.c:192-197`, `daemon/db-cmds.c:331-355`). Several vchan send/flush callers also ignore failures (`daemon/db-cmds.c:426-431`, `daemon/db-daemon.c:534-536`). **Coverage:** mock never exercises backpressure or failed allocation. **Fix/test:** Cap queues with checked arithmetic; propagate failures to disconnect locally or reset/resync vchan. Inject allocation failure and test cap−1/cap/cap+1 with a small budget; require intact frames or explicit failure.

## 5. Updating a stored value copies before checking allocation — MEDIUM | null dereference on OOM
`daemon/db-core.c:139-152`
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
```
Nonempty writes reach this code via both transports (`daemon/db-cmds.c:407-419`, `daemon/db-cmds.c:727-731`). If allocation fails, the old value is already freed and the copy runs before the NULL check. **Coverage:** write seeds exercise normal allocations only. **Fix/test:** Allocate and copy before insertion or mutation; return failure without changing the DB. Inject failures on insert and replacement; assert unchanged state and no watch events.

## 6. Client assumes complete headers and trusts response fields — MEDIUM | stream framing / unchecked lengths
`client/qdb-client.c:329-331`
```c
#else
        len = read(h->fd, hdr, sizeof(*hdr));
#endif
```
`client/qdb-client.c:346-351`
```c
        if (len < (int)sizeof(*hdr)) {
            /* partial read?! */
            return 0;
        }
        if (hdr->type == QDB_RESP_WATCH) {
            assert(hdr->data_len == 0);
```
`client/qdb-client.c:408-414`
```c
    assert(hdr.type == QDB_RESP_READ);
    /* +1 for terminating \0 */
    value = malloc(hdr.data_len+1);
    if (!value)
        goto fail;
    got_data = 0;
    while (got_data < hdr.data_len) {
```
POSIX short reads consume a header prefix then leave the handle connected; watch reads repeat this issue (`client/qdb-client.c:795-809`). Writes do not finish short sends, and comparing signed `write()` results with unsigned payload length can miss errors (`client/qdb-client.c:233-259`). Separately, malformed responses from the **local daemon endpoint** are not fully validated: read and multiread size allocations use unchecked `uint32_t` addition; watch/list/multiread use C-string copies without proving termination (`client/qdb-client.c:350-357`, `client/qdb-client.c:475-487`, `client/qdb-client.c:580-598`, `client/qdb-client.c:637-644`). No direct vchan-to-client-field injection established. **Coverage:** no client tests. **Fix/test:** Use exact EINTR-aware I/O, validate response fields, and close desynced streams. Mock split headers, interrupted/short writes, mid-frame EOF, out-of-range lengths, and unterminated paths.

## 7. Python close/reinit can race unlocked I/O — MEDIUM | handle lifetime and data race
`python/qubesdb.c:99-101`
```c
    Py_BEGIN_ALLOW_THREADS
    value = qdb_read(qdb, path, &value_len);
    Py_END_ALLOW_THREADS
```
`python/qubesdb.c:400-406`
```c
    qdb_handle_t qdb = qdbhandle(self);

    if (!qdb)
        return NULL;

    qdb_close(qdb);
    self->qdb = NULL;
```
The GIL is released after copying the native pointer; another thread on the same object can close/free it, or replace it via `__init__` (`python/qubesdb.c:503-505`; native free at `client/qdb-client.c:300-316`). Even two I/O calls can consume one another's replies. **Coverage:** no binding/thread tests. **Fix/test:** Use a per-object busy guard under the GIL for all native operations and handle replacement. Hold a fake native read with a barrier; require overlapping close, reinit, and I/O to fail cleanly and final free to occur once.

## 8. Prefix removal misses child watches — MEDIUM | notification logic
`daemon/db-cmds.c:484-488`
```c
        hdr->type = QDB_RESP_OK;
        hdr->data_len = 0;
        if (!write_vchan_or_client(d, client, (char*)hdr, sizeof(*hdr)))
            return 0;
        qubesdb_fire_watches(d->db, hdr->path);
```
`daemon/db-core.c:244-252`
```c
int qubesdb_fire_watches(struct qubesdb *db, char *path) {
    struct qubesdb_watch *watch;
    struct qdb_hdr hdr;
    int fired_anything = 0;

    watch = db->watches;
    while (watch) {
        if (strncmp(watch->path, path, watch->cmp_len) == 0) {
            hdr.type = QDB_RESP_WATCH;
```
Removal frees every matched entry (`daemon/db-core.c:173-185`) but publishes just the requested prefix. A watch on an actual deleted child does not match that shorter string; the public wire contract describes modified paths (`include/qubesdb.h:48-55`, `include/qubesdb.h:89-90`). **Coverage:** no watch tests. **Fix/test:** Stage removed keys before mutating and notify per key after replying. Test exact/nested/duplicate watches and no events for unrelated or missing keys.

## 9. Linux caller passes NULL to zero-length memcpy — LOW | C undefined behavior
`daemon/db-cmds.c:796-799`
```c
    memcpy(&hdr, data, data_len);
    if (!read_vchan_or_client(d, client,
                    ((char*)&hdr)+data_len, sizeof(hdr)-data_len)) {
        return 0;
```
POSIX calls with `NULL, 0` (`daemon/db-daemon.c:557-558`); Windows supplies its buffered header (`daemon/db-daemon.c:333-347`). Zero bytes are copied, but the C library contract still requires valid pointers. **Coverage:** fuzz bypasses local handler. **Fix/test:** Only copy positive lengths, reject NULL with positive length and invalid prefill sizes. Test zero prefill and valid partial/full prefills with a stub read and sanitizer instrumentation.

## 10. Key termination and value maximum disagree at the boundary — LOW | input validation
`daemon/db-cmds.c:122-127`
```c
    /* ensure path is null terminated */
    untrusted_hdr->path[sizeof(untrusted_hdr->path)-1] = '\0';
    if (!verify_path(untrusted_hdr->path))
        return 0;
    if (untrusted_hdr->data_len >= QDB_MAX_DATA)
        return 0;
```
`client/qdb-client.c:674-677`
```c
    if (!verify_path(path))
        return 0;
    if (!value || value_len > QDB_MAX_DATA)
        return 0;
```
The daemon rewrites an unterminated path into a different, valid key rather than rejecting the header. Separately the client and documented value limit allow exactly 3072 bytes, but daemon rejects it (`include/qubesdb-client.h:28-33`). **Coverage:** no boundary assertions. **Fix/test:** Check termination before using path; retain the valid 63-byte key limit. Honor the documented inclusive value limit in receive checks (fixed buffer fits it), and reject oversized Python `Py_ssize_t` lengths before narrowing (`python/qubesdb.c:128-142`). Cover max terminated key, unterminated field, and max−1/max/max+1 values.

## 11. Python list construction ignores failure — LOW | error propagation and ownership
`python/qubesdb.c:172-184`
```c
    if (list) {
        unsigned int i;
        PyObject *val = PyList_New(list_len);
        for (i = 0; i < list_len; i++) {
#if PY_VERSION_HEX >= 0x03000000
            PyList_SetItem(val, i, PyUnicode_FromString(list[i]));
#else
            PyList_SetItem(val, i, PyString_FromString(list[i]));
#endif
            free(list[i]);
        }
        free(list);
        return val;
```
Unchecked list/item creation and insertion can mask the original exception or return a result with an exception pending. Multiread already checks and unwinds its Python allocations (`python/qubesdb.c:228-250`). **Coverage:** no Python allocation or conversion tests. **Fix/test:** Check each allocation and conversion, honor `PyList_SetItem` reference ownership, and free all native entries and partial Python list on error. Fault-inject list allocation and a later item conversion; assert original exception and no leaks.

## 12. CLI leaks successful results — LOW | heap ownership
`client/qubesdb-cmd.c:109-113`
```c
        if (value) {
            if (opt_fullpath)
                printf("%s = ", args[i]);
            anything_failed |= encode_and_print_value(value);
        } else {
```
`client/qubesdb-cmd.c:149-156`
```c
        j = 0;
        while (path_value[j]) {
            printf("%s = ", path_value[j]+basepath_len);
            anything_failed |= encode_and_print_value(path_value[j+1]);
            free(path_value[j]);
            free(path_value[j+1]);
            j += 2;
        }
```
READ loses its owned result after printing; borrowed default text must not be freed. MULTIREAD and LIST free strings but not the outer arrays (`client/qubesdb-cmd.c:214-220`). Ownership is documented (`include/qubesdb-client.h:61-87`). **Coverage:** no CLI tests. **Fix/test:** Free owned read results and both outer arrays at their final use; use the client allocator's matching free on Windows. Stub successful read/default/list/multiread calls, including output failure, and assert allocation counts return to baseline.

## Static-analysis disposition

- **cppcheck `invalidPrintfArgType_uint`**, `client/qubesdb-cmd.c:49` — dismissed for the POSIX branch: the unsigned conversion with `hh` prints the narrowed unsigned-char value. `cc -fsyntax-only -Wall -Wextra -Wformat=2` accepted it without diagnostics. This does not validate the Windows format branch.
- **cppcheck `unknownMacro`**, `python/qubesdb.c:142` — dismissed as incomplete analyzer configuration: real Python headers provide `Py_END_ALLOW_THREADS`; syntax-only compilation with `python3-config --includes` passed.
- **cppcheck `ctunullpointer`**, `daemon/db-cmds.c:796` — confirmed as zero-length NULL-argument UB, not an observed runtime dereference; see finding 9.
- **bandit.txt** — no warnings to triage: 18 Python lines scanned, zero issues, zero skipped files. Not evidence about the C binding.

**Scope limits:** DB keys are string comparisons, not filesystem paths. Socket/PID/log paths use startup arguments, not wire keys; no untrusted control of startup arguments or runtime directories was established. The shell helper quotes the key but lacks an end-of-options delimiter (`client/qubesdb-read-bool:16-20`); no shell execution via DB values was established.
