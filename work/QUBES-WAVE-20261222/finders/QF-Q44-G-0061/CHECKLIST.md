# Bug-Class Sweep Checklist: Q44-G-0061 (`qubes-core-qubesdb/python/qubesdb.c:1-600`)

Target tree: `r44` (`qubes-core-qubesdb/python/qubesdb.c`, 600 lines, identical to `r43`).
Scope: all 19 functions, struct/type definitions, method table, and module initialization in `python/qubesdb.c`, plus direct callees (`include/qubesdb.h`, `include/qubesdb-client.h`, `client/qdb-client.c`, `daemon/db-core.c`, `daemon/db-cmds.c`) and Python callers across `r44` (`qubes-core-admin`, `qubes-app-linux-usb-proxy`, `qubes-gui-daemon`, `qubes-core-agent-linux`).

## a. C memory & integer safety
- **Checked:** All CPython C-API allocations, refcounts, pointer dereferences, C heap `free()` paths, `PyArg_ParseTuple*` format strings/lengths, integer conversions, and `PyCFunction` casts across lines 1-600.
- **Findings:**
  - **LEAD (`Q44-G-0061-01`) — `qdbpy_list` (`python/qubesdb.c:174-184`):**
    - `PyObject *val = PyList_New(list_len);` (`:174`) is never checked for `NULL`. On OOM when `list_len > 0`, `PyList_SetItem(val, i, ...)` (`:177`) immediately dereferences `NULL` (SIGSEGV in dom0 `qubesd`) and leaks `list` and all `list[i]`.
    - `PyUnicode_FromString(list[i])` (`:177`) is never checked for `NULL`. On OOM (or invalid UTF-8), `PyList_SetItem(val, i, NULL)` inserts a `NULL` pointer into `val->ob_item[i]` while leaving `MemoryError` set, and `qdbpy_list` returns a non-NULL corrupt `PyListObject` with an exception active (`SystemError` or SIGSEGV when Python accesses elements).
    - Contrast with `qdbpy_multiread` (`:230-249`), which checks `!val` and `!item || PyDict_SetItemString(...) < 0` and releases all C and Python allocations cleanly.
  - **Integer truncation (non-security / unreachable from untrusted qubes) — `qdbpy_write` (`python/qubesdb.c:130, 141`):**
    - `Py_ssize_t data_len` (64-bit on x86_64, parsed by `"ss#"` with `PY_SSIZE_T_CLEAN` at `:20`) is implicitly truncated to `unsigned int` when passed to `qdb_write(qdb, path, data, data_len)` (`qubesdb-client.h:106`). A `>= 4 GiB` value wraps modulo `2^32` and can pass `value_len <= QDB_MAX_DATA` (`qdb-client.c:667`) writing only a prefix. Checked all Python callers of `.write()` across `r44`; none pass untrusted `>= 4 GiB` buffers.
  - **Dead NULL check & non-NUL-terminated buffer `strlen` (functional/reliability bugs, not cross-boundary triggerable) — `parse_handle_path` (`python/qubesdb.c:424-436`):**
    - Line `:427` checks `if (!qdb)` instead of `if (!*qdb)`. Because `qdb` is the address of the caller's stack local (`&qdb`), the check is always false. On a closed/uninitialized `QdbHandle` (`self->qdb == NULL`), `qdbhandle(self)` sets `qubesdb.Error(EINVAL)`, then `parse_handle_path` calls `PyArg_ParseTuple` and `strlen` with `PyErr_Occurred()` set and returns `1` with `*qdb == NULL`. Downstream `qdb_read`/`qdb_list`/`qdb_multiread`/`qdb__simple_cmd` all check `if (!h)` (`qdb-client.c:381,443,542,699`) so no NULL dereference occurs in `libqubesdb`, and `errno` remains `EINVAL`.
    - Line `:424` declares `size_t path_len` (signedness mismatch with `Py_ssize_t *` for `"s#"`), and line `:433` calls `strlen(*path) != path_len`. `"s#"` accepts read-only buffer objects (e.g., `memoryview` slices or read-only `mmap` pages) not guaranteed to be NUL-terminated, creating a potential CWE-126 over-read in `strlen(*path)` (replacing with `memchr(*path, '\0', path_len) != NULL` or `"s"` avoids this). All Qubes OS callers pass Python `str` paths.
  - **Function-pointer cast UB (non-security) — `qdbhandle_methods` (`python/qubesdb.c:461-479`):**
    - `QDBPY_METH(close, METH_NOARGS)` (`:476`) and `QDBPY_METH(watch_fd, METH_NOARGS)` (`:477`) cast 1-argument functions (`qdbpy_close(QdbHandle *self)` at `:398`, `qdbpy_watch_fd(QdbHandle *self)` at `:372`) to 2-argument `PyCFunction` (`PyObject *(*)(PyObject *, PyObject *)`). Harmless on x86_64 SysV ABI without strict CFI; flagged by `-Wcast-function-type`.
  - **Import-time OOM checks (non-security) — `initqubesdb` / `PyInit_qubesdb` (`python/qubesdb.c:581-595`):**
    - Does not check `qdb_error == NULL`, `qdb_disconnected_error == NULL`, or `PyModule_AddObject` return values. Runs once at module import with static trusted arguments.
  - **GIL release / thread safety (not triggered in Qubes OS) — `python/qubesdb.c:99-101, 140-142, 168-170, 224-226, 275-277, 299-301, 323-325, 356-358`:**
    - `qdb` (`self->qdb`) is copied under the GIL and used after `Py_BEGIN_ALLOW_THREADS` without a per-object lock or busy flag; concurrent `qdbpy_close` (`:405`) or `qdbhandle_init` (`:504`) from another Python thread would cause UAF, and concurrent I/O would race on `h->fd` / `h->watch_list`. Checked all callers in `r44` (`qubesd` is single-threaded `asyncio` and its lone `run_in_executor` at `qubes/api/admin.py:2603` does not use `qubesdb`; `qubesagent/firewall.py` is single-threaded).
  - **Clean checks:** `qdbpy_read` (`:104-109`), `qdbpy_multiread` (`:228-251`), `free_multiread_values` (`:199-210`), `qdbpy_read_watch` (`:332-336`), `qdbpy_close` (`:405-406`), `qdbhandle_new` (`:481-492`), `qdbhandle_init` (`:503-509`), `qdbhandle_dealloc` (`:514-522`) properly manage allocations, `free()`, and Python refcounts without leaks, double-frees, or format-string bugs. No `struct qdb_hdr` stack padding exists in `python/qubesdb.c` (fixed in `client/qdb-client.c` by PR `#86`).

## b. Shared memory & double-fetch
- **Checked:** Lines 1-600 of `python/qubesdb.c` and callees in `client/qdb-client.c`.
- **Findings:** Clean. `python/qubesdb.c` communicates exclusively with the local `qubesdb-daemon` over Unix domain sockets via `libqubesdb`; it never maps Xen grant pages, vchan rings, or X11 SHM. (Caller-level QubesDB TOCTOU between `.list()` and `.read()` in `qubes/api/misc.py:56-59` is outside this chunk; `qdbpy_read` itself accurately returns `None` on `ENOENT`.)

## c. Path, filename & filesystem safety
- **Checked:** `qdbhandle_init` (`:494-512`) passing `vmname` to `qdb_open()`, and all path-taking methods (`parse_handle_path` `:420-439`, `qdbpy_write` `:126-145`).
- **Findings:** Clean. `qdb_open(vmname)` formats `/var/run/qubes/qubesdb.%s.sock` (`qdb-client.c:115,137`), but every caller in `r44` passes either `NULL` (`qubesagent/firewall.py:49`) or a dom0-validated VM name (`qubes/vm/qubesvm.py:1209`, `adminvm.py:326`, `qubes/vm/__init__.py:687`). QubesDB keys are in-memory paths, not filesystem paths; `parse_handle_path` (`:433`) and `qdbpy_write` (`"s"` at `:128,137`) reject embedded NUL bytes.

## d. Protocol framing & escaping
- **Checked:** Key and value conversions in `qdbpy_read` (`:104`), `qdbpy_write` (`:137`), `qdbpy_list` (`:177`), `qdbpy_multiread` (`:236,240`), `qdbpy_read_watch` (`:332`), and daemon validation in `daemon/db-cmds.c:38-135`.
- **Findings:** Clean for framing/escaping. Values use `PyBytes_FromStringAndSize` (preserving arbitrary non-NUL binary bytes up to `QDB_MAX_DATA - 1 = 3071`), and keys returned by `qubesdb-daemon` are restricted by `daemon/db-cmds.c:38-68` `verify_path()` to pure ASCII `[a-zA-Z0-9_/.:@-]` of length `< 64`, so UTF-8 decoding in `PyUnicode_FromString` / `PyDict_SetItemString` cannot fail on valid daemon responses (OOM failure in `qdbpy_list` is covered under Lead 1).

## e. Command & option injection (Shell/C/Python)
- **Checked:** Lines 1-600 of `python/qubesdb.c`.
- **Findings:** Clean. No shell execution, subprocess spawning, `system()`/`popen()`, `eval`, or environment variable handling exists in `python/qubesdb.c`.

## f. Policy, authorization & state machine
- **Checked:** Error-classification state machine across `qdbpy_read` (`:112`), `qdbpy_write` (`:144`), `qdbpy_list` (`:187`), `qdbpy_multiread` (`:254`), `qdbpy_rm` (`:280`), `qdbpy_watch` (`:304`), `qdbpy_read_watch` (`:327`), `qdbpy_unwatch` (`:361`), `qdbpy_watch_fd` (`:381`), and `none` (`:442-458`), together with `libqubesdb` (`client/qdb-client.c`) and all dom0/NetVM callers.
- **Findings:**
  - **LEAD (`Q44-G-0061-02`) — `qdbpy_read` (`python/qubesdb.c:99-112`) and `none` (`python/qubesdb.c:442-458`):**
    - `python/qubesdb.c` never clears `errno` before calling `libqubesdb`, and `qdb-client.c` returns failure without setting `errno` on `!verify_path(path)` (`qdb-client.c:383,445,544,665,701`), `value_len > QDB_MAX_DATA` (`:667`), and `QDB_RESP_ERROR` (`:462,682,718`).
    - When `qdb_read` returns `NULL` on a path of length `>= QDB_MAX_PATH` (64), `qdbpy_read` (`:112`) evaluates `return none(errno == ENOENT)` against stale thread-local `errno`, and `none()` (`:449-456`) maps stale `EPIPE` to `qubesdb.DisconnectedError`, `EINTR` to `OSError`, `ENOENT` to `None`, and any other stale `errno` (such as `0` or `EAGAIN` from `qubesd`'s `asyncio` loop) to `qubesdb.Error`.
    - Cross-boundary `guest -> dom0` trigger: `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:564` watches `/qubes-usb-devices` on every VM, and `core3ext.py:110` (`usb_device_re = r"^[0-9]+-[0-9]+(_[0-9]+)*$"`) has no length bound. Any running untrusted qube can write a 51-63 byte key `/qubes-usb-devices/1-...` (`daemon/db-cmds.c:405-451` accepts guest writes under `/qubes-usb-devices/`). `core3ext.py:367,250,278` then passes `self._qdb_path + "/connected-to"` / `"/interfaces"` / `"/desc"` (64-76 bytes) to `qdbpy_read`, triggering unhandled `qubesdb.Error` / spurious `DisconnectedError` that breaks `on_qdb_change` (`core3ext.py:599-606`), `admin.vm.device.usb.Available` (`qubes/api/admin.py:1892-1915`), and `qubesd` restart (`qubes/app.py:1499` -> `core3ext.py:568-571`).
    - Same stale-`errno` pattern also affects `qdbpy_list` (`:187`), `qdbpy_multiread` (`:254`), `qdbpy_rm` (`:280`, where stale `errno == ENOENT` silently turns a failed `qdb_rm` into `None` success), and `qdbpy_write` (`:144`, where `qubesagent/firewall.py:173-181` checks `len(path) > 64 and err.args == (0, 'Error')` and re-raises on any other stale `errno` or when `len(path) == 64` or `len(str(hostaddrs)) > 3072`).

## g. Network & firewall
- **Checked:** Interaction with `qubes-core-agent-linux/qubesagent/firewall.py:49,85,117,168,173,190,195,198,286,355-357,380`.
- **Findings:** `python/qubesdb.c` contains no firewall/routing logic. In `sys-firewall`, `firewall.py:173-181` calls `self.qdb.write('/dns/{}/{}'.format(source, host), str(hostaddrs))` and attempts to catch path-length failures via `err.args == (0, 'Error')`, which breaks whenever stale `errno != 0` (see Lead 2) or on glibc where `strerror(0)` is `'Success'`.

## h. Error paths & resource exhaustion
- **Checked:** Every error return and allocation cleanup in lines 1-600.
- **Findings:**
  - `qdbpy_list` (`:174-184`): leaks C heap (`list` and remaining `list[i]`) and crashes (`SIGSEGV`) on OOM in `PyList_New`, and returns a corrupt list with `NULL` pointers on OOM in `PyUnicode_FromString` (Lead 1). Amplified by unbounded guest entry insertion in `r44`/`r43` `daemon/db-core.c:92-161`, reachable from any guest via `qubes.FeaturesRequest` (`90-default.policy:25` -> `qubes/api/misc.py:56`), `/qubes-usb-devices` (`core3ext.py:624`), or `/qubes-block-devices` (`block.py:416`).
  - All other methods (`qdbpy_read`, `qdbpy_multiread`, `qdbpy_read_watch`, `qdbpy_close`, `qdbhandle_init`, `qdbhandle_dealloc`) clean up allocations and FDs properly on error paths.

## i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
- **Findings:**
  - `QubesOS/qubes-issues#11322` / `QubesOS/qubes-core-qubesdb#86` (`ADV:18-MEDIUM-qubesdb-dom0-stack-aslr-leak`): uninitialized `struct qdb_hdr` stack leak in `client/qdb-client.c` and `daemon/db-cmds.c` — **already fixed** in `r44` and `r43` (`v4.3.4`), verified `struct qdb_hdr hdr = { 0 };` in `client/qdb-client.c`.
  - `QubesOS/qubes-core-qubesdb#88` (`ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion`) and `#89` (`ADV:17-INFO`, `ADV:61-MEDIUM`): open PRs touching `daemon/` only; neither touches `python/qubesdb.c` and neither is merged into `r44`/`r43`.
  - `patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-core-qubesdb-{main,r43,r43-v434}.patch` (`ADV:41` / `S6-05`): drafted a local tracker patch adding `data_len` validation in `qdbpy_write`, `PyList_New`/`PyUnicode_FromString` NULL checks in `qdbpy_list`, and `errno = EINVAL` in `client/qdb-client.c`, but `ADV:41` marks it **"No submission recorded"** and upstream `r44`/`r43` remain unpatched.
  - `verification/adversarial-review/fourth-pass/w1-m6-dom0-gui-desktop-result.json:144`: already recorded `parse_handle_path` `if (!qdb)` -> `if (!*qdb)` as `NO SECURITY IMPACT` (dom0-local caller bug only).
  - `audit/phase1/qubesdb.md` item 7: already recorded the `Py_BEGIN_ALLOW_THREADS` unlocked handle concurrency hazard (no multithreaded caller in Qubes OS).
  - The cross-boundary `guest -> dom0` chain in Lead 2 (`core3ext.py` unbounded `usb_device_re` -> `qdbpy_read` / `none()` stale-`errno` failure breaking dom0 USB device enumeration, watch updates, and `qubesd` `domain-load` startup) is **new** (absent from `history.tsv` and `ref/tracker/`).
