# Audit Summary: Q44-G-0061

- **Chunk:** `Q44-G-0061` (`r44`, class `G`, `qubes-core-qubesdb/python/qubesdb.c:1-600`)
- **Comparison tree (`r43`):** byte-for-byte identical (`0` lines changed)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 19 |
| `clean` | 17 |
| `lead` | 2 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads Grouped by Confidence

### High Confidence (1)
- **LEAD Q44-G-0061-02** (`qubes-core-qubesdb/python/qubesdb.c:112`, `qdbpy_read` / `none`): Stale `errno` inspection on `verify_path()` failure combines with `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:110` unbounded `usb_device_re` so any running untrusted qube writing a 51-63 byte `/qubes-usb-devices/1-...` key triggers unhandled `qubesdb.Error` / spurious `DisconnectedError` in dom0 `qubesd` (`on_qdb_change`, `admin.vm.device.usb.Available`, and `on_domain_init_load` during `qubesd` restart). Same vulnerable code in `r43`. Cross-boundary `core3ext.py` + `qdbpy_read` chain is new; underlying `qdb-client.c` missing `errno = EINVAL` was previously patched only locally in tracker `s6` (`ADV:41`, never submitted upstream).

### Medium Confidence (1)
- **LEAD Q44-G-0061-01** (`qubes-core-qubesdb/python/qubesdb.c:174`, `qdbpy_list`): Unchecked `PyList_New(list_len)` (immediate `NULL` dereference in `PyList_SetItem`) and unchecked `PyUnicode_FromString(list[i])` (`NULL` element stored in returned list with `MemoryError` active) let an untrusted guest abusing unbounded QubesDB entry storage (`qubes.FeaturesRequest`, `/qubes-usb-devices`, `/qubes-block-devices`) crash dom0 `qubesd` with `SIGSEGV` under OOM instead of cleanly raising `MemoryError`. Same vulnerable code in `r43`. Previously included in local tracker patch `s6` (`ADV:41`, never submitted upstream).

### Low Confidence (0)
- None.

## Non-Security / Reliability Bugs Noted (Verdict `clean`)
- `qdbpy_write` (`qubesdb.c:130,141`): implicit 64-to-32-bit truncation of `Py_ssize_t data_len` to `unsigned int` (no untrusted caller passes `>= 4 GiB`).
- `parse_handle_path` (`qubesdb.c:424-436`): dead `if (!qdb)` check instead of `if (!*qdb)`, plus `size_t` signedness mismatch and `strlen(*path)` on `"s#"` read-only buffers (all Qubes callers pass Python `str` and `libqubesdb` checks `if (!h)`).
- `qdbhandle_methods` (`qubesdb.c:463,476-477`): 1-arg `qdbpy_close`/`qdbpy_watch_fd` cast to 2-arg `PyCFunction`.
- `qdbpy_*` GIL release (`qubesdb.c:99-358`): no per-handle lock across `Py_BEGIN_ALLOW_THREADS` vs `close`/`__init__` (all Qubes callers are single-threaded).
- `initqubesdb` (`qubesdb.c:581-595`): unchecked import-time `PyErr_NewException*` / `PyModule_AddObject`.
