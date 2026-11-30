> **Adversarial Review Note:** Moved out of `01-in-qubes-threat-model-qsb/` after Fable 5.2 and Gemini 4 Carbon proved the original `db-core.c:165` `path[-1]` underflow and `WATCH`/`UNWATCH` vchan framing claims were not exploitable in `qubesdb-daemon`. Retained here as low-severity daemon hygiene; see `04-MEDIUM-DOS` for the real unbounded dom0 heap growth bug Gemini 4 Carbon discovered.

# QSB-DRAFT-04: Memory-safety defects, protocol framing desynchronization, and Python GIL race in qubes-core-qubesdb

- **Date:** 2026-11-29
- **Component:** `QubesOS/qubes-core-qubesdb` (base `0e21ba3`, fixed in `8364db1`)
- **Severity:** **MEDIUM** (daemon OOB read, OOM NULL deref, protocol framing desync, client/Python concurrency race)
- **Audit Report:** [audit/phase1/qubesdb.md](../../audit/phase1/qubesdb.md)
- **Verified Patch & Evidence:**
  - [patches/qubes-core-qubesdb.patch](../../patches/qubes-core-qubesdb.patch)
  - [patches/qubesdb-linux-utils-evidence.md](../../patches/qubesdb-linux-utils-evidence.md)

## Summary

1. **Heap buffer underflow on empty removal key (`daemon/db-core.c:163-166`) — MEDIUM (CWE-125):**
   `qubesdb_remove()` computes `cmp_len = strlen(path)` and immediately indexes `path[cmp_len - 1] == '/'` without checking `cmp_len == 0`. Both vchan and local socket dispatchers pass empty paths (`""`) into removal. Confirmed via AddressSanitizer (`heap-buffer-overflow` at `db-core.c:165`).
2. **NULL-pointer `memcpy` after freeing stored value under OOM (`daemon/db-core.c:139-152`) — MEDIUM (CWE-476):**
   `qubesdb_write()` frees the existing entry value, calls `malloc(data_len)`, and immediately calls `memcpy(db_entry->value, data, data_len)` *before* checking `if (!db_entry->value)`. Confirmed via UBSan (`null pointer passed as argument 1` at `db-core.c:145`).
3. **Protocol framing desynchronization on `WATCH`/`UNWATCH`/`OK` with non-zero body (`daemon/db-cmds.c:750-757, 834-845`) — MEDIUM:**
   `QDB_CMD_WATCH`, `QDB_CMD_UNWATCH`, and vchan `QDB_RESP_OK` accept headers carrying `data_len > 0` without draining or rejecting the trailing payload, leaving unread payload bytes on the stream to be parsed as subsequent frame headers.
4. **Zero-length NULL `memcpy` UB (`daemon/db-cmds.c:796`) & silent key truncation (`daemon/db-cmds.c:122-127`) — LOW:**
   Linux callers pass `(NULL, 0)` into `memcpy(&hdr, data, data_len)` (confirmed UBSan failure at `db-cmds.c:796`), and `verify_hdr()` silently overwrites byte 63 with `'\0'` instead of rejecting an unterminated key.
5. **Additional tracked findings in audit report:** blocking local socket reads stalling the event loop (`db-cmds.c:252-264`), unchecked egress buffer OOM drops (`buffer.c:61-69`), and Python `qubesdb.c` GIL-released `close()`/`__init__()` race against concurrent I/O (`python/qubesdb.c:99-101, 400-406`).

## Real-Life Impact

- **dom0 & guest QubesDB daemon crash / state corruption:** `qubesdb-daemon` runs in dom0 (one instance per running VM, communicating over Xen vchan with the untrusted guest) as well as inside every guest VM. A malformed empty `QDB_CMD_RM` or unexpected body on `QDB_RESP_OK` from a guest over vchan triggers an out-of-bounds read (`path[-1]`) or desynchronizes the vchan stream between dom0 and the guest, disrupting VM configuration, firewall updates, and device metadata delivery. Under memory pressure, a value replacement crashes `qubesdb-daemon` via NULL dereference.

## Affected Systems

All Qubes OS R4.2 and R4.3 dom0 and VM systems running `qubes-core-qubesdb` up to commit `0e21ba3`.

## Patching & Verification

- Commit `8364db1` fixes F1, F3, F5, F9, and F10 cleanly in `daemon/db-core.c` and `daemon/db-cmds.c` with a 14-case ASan/UBSan C regression harness (`tests/regression/qdb-regression.c`).
- Pre-fix run: 5/14 passed (ASan heap-buffer-overflow at `db-core.c:165`, UBSan NULL `memcpy` at `db-core.c:145` & `db-cmds.c:796`, unread watch body, truncated unterminated path).
- Post-fix independent verification on AWS: **14/14 passed** under `-Wall -Wextra -fsanitize=address,undefined -fno-sanitize-recover=all`.
