# Audit Summary: Chunk Q44-G-0053

- **Chunk:** `Q44-G-0053` | tree `r44` | class `G` | `qubes-core-qubesdb/client/qdb-client.c:1-818`
- **Comparison tree (`r43`):** byte-for-byte identical to `r44` (`diff -u` empty)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0053 LEDGER.tsv` -> `OK Q44-G-0053 rows=21` (exit 0)

## Exact Function Counts (`LEDGER.tsv`)
- **Total functions:** 21
- **clean:** 16
- **lead:** 5 (`get_response`, `qdb_read`, `qdb_list`, `qdb_multiread`, `qdb_read_watch`)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md`: 4 leads across 5 ledger functions)

### High confidence (2)
1. **`LEAD Q44-G-0053-01`** (`qubes-core-qubesdb/client/qdb-client.c:800`, `qdb_read_watch`): Partial `AF_UNIX` `SOCK_STREAM` read (`0 < len < 72`) when dom0 `qubesdb-daemon` flushes a `>SO_SNDBUF` `client->write_queue` in a non-multiple-of-72 chunk drops partial header bytes without closing `h->fd` or setting `errno = EPIPE`, desynchronizing `qubesd` into `assert(hdr.type == QDB_RESP_WATCH)` (`SIGABRT`) and systemd `StartLimitBurst` permanent dom0 DoS.
2. **`LEAD Q44-G-0053-02`** (`qubes-core-qubesdb/client/qdb-client.c:325`, `get_response`): Unbounded synchronous `do ... while (hdr->type == QDB_RESP_WATCH)` loop with unbounded `h->watch_list` heap allocation lets a running guest hang and OOM dom0 `qubesd` during `start_qdb_watch()`; and partial header read (`0 < len < 72`) or `EINTR` returns `0` without closing `h->fd`, permanently desynchronizing the handle into `assert()` crashes.

### Medium confidence (2)
3. **`LEAD Q44-G-0053-03`** (`qubes-core-qubesdb/client/qdb-client.c:410` & `591`, `qdb_read` and `qdb_multiread`): Missing `hdr.data_len < QDB_MAX_DATA` check and 32-bit `uint32_t` wraparound in `malloc(hdr.data_len+1)` (`0xFFFFFFFF + 1 == 0` -> `malloc(0)`) produce an arbitrary-length heap buffer overflow upon stream desync into guest-controlled value bytes, paired with unclosed `h->fd` on mid-payload `read <= 0` / `EINTR` / OOM failure and missing forced NUL before `strdup(hdr.path)` in `qdb_multiread`.
4. **`LEAD Q44-G-0053-04`** (`qubes-core-qubesdb/client/qdb-client.c:466`, `qdb_list`): Mid-stream `get_response()` / `EINTR` / OOM error frees `plist` and returns `NULL` while leaving `h->fd` open with remaining `QDB_RESP_LIST` frames still in flight, desynchronizing `qubesd`'s persistent `vm._qdb_connection` into `assert()` `SIGABRT` crashes, alongside unbounded entry accumulation and missing forced NUL before `strdup(hdr.path)`.

### Low confidence (0)
- None.
