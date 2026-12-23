# Findings: Q44-G-0061 (`qubes-core-qubesdb/python/qubesdb.c:1-600`)

## LEAD Q44-G-0061-01 | qubes-core-qubesdb/python/qubesdb.c:174 | Unchecked PyList_New and PyUnicode_FromString in qdbpy_list crash dom0 qubesd on guest-driven QubesDB growth/OOM

- **Trust boundary and exact call chain:**
  - Boundary: `guest -> dom0` (any compromised running AppVM, DispVM, TemplateVM, or `sys-usb` -> dom0 `qubesd`).
  - Call chain 1 (RPC-triggered by any VM under default policy):
    - `qubes-core-admin/qubes-rpc-policy/90-default.policy:25` (`qubes.FeaturesRequest * @anyvm dom0 allow`)
    - -> `qubes-core-admin/qubes/api/misc.py:56` (`keys = self.src.untrusted_qdb.list(prefix)` with `prefix = "/features-request/"`)
    - -> `qubes-core-qubesdb/python/qubesdb.c:157-189` (`qdbpy_list`)
    - -> `qubes-core-qubesdb/client/qdb-client.c:436-508` (`qdb_list`)
    - -> `qubes-core-qubesdb/python/qubesdb.c:174-182` (`PyList_New(list_len)` / `PyList_SetItem(val, i, PyUnicode_FromString(list[i]))`).
  - Call chain 2 (watch-triggered by any VM without even calling qrexec):
    - `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:564` (`vm.watch_qdb_path("/qubes-usb-devices")`) or `qubes-core-admin/qubes/ext/block.py:340` (`vm.watch_qdb_path("/qubes-block-devices")`)
    - -> guest writes keys under `/qubes-usb-devices/` or `/qubes-block-devices/` and updates the watched key (`qubes-core-qubesdb/daemon/db-cmds.c:405-451`, `qubes-core-qubesdb/daemon/db-core.c:92-161`)
    - -> `qubes-core-admin/qubes/vm/__init__.py:659,670` (`_qdb_watch_reader` -> `fire_event("domain-qdb-change:...")`)
    - -> `core3ext.py:604,624` (`vm.untrusted_qdb.list("/qubes-usb-devices/")`) or `block.py:362,416` (`vm.untrusted_qdb.list("/qubes-block-devices/")`)
    - -> `qubes-core-qubesdb/python/qubesdb.c:157-189` (`qdbpy_list`).

- **Attacker-controlled inputs, vulnerable code, and failure mode:**
  - In both `r44` and `r43`, `qubes-core-qubesdb/daemon/db-core.c:92-161` enforces no entry-count or memory cap on guest QubesDB writes, so an untrusted guest controls `list_len` (unbounded) and all key names under `/features-request/`, `/qubes-usb-devices/`, or `/qubes-block-devices/`.
  - Vulnerable code (`qubes-core-qubesdb/python/qubesdb.c:172-185`):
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
        }
    ```
  - What goes wrong:
    1. `PyList_New(list_len)` (`:174`) is never checked for `NULL`. When allocation fails and `list_len > 0`, `PyList_SetItem(val, 0, ...)` (`:177`) immediately dereferences `val == NULL` (`PyList_Check(op)` -> `Py_TYPE(op)`), killing dom0's `qubesd` process with `SIGSEGV` instead of raising `MemoryError` (which `qubesd`'s request/event loop would catch per-request without crashing `qubesd`). It also leaks `list` and all `list[i]`.
    2. `PyUnicode_FromString(list[i])` (`:177`) is never checked for `NULL`. If any string allocation fails (OOM) or encounters invalid UTF-8, `PyList_SetItem(val, i, NULL)` stores a `NULL` pointer in `val->ob_item[i]` and returns `0` without clearing `MemoryError`, after which `qdbpy_list` returns the non-NULL corrupt `PyListObject` with `PyErr_Occurred()` active (`SystemError` or `SIGSEGV` when Python iterates `val`).
    3. By contrast, `qdbpy_multiread` (`python/qubesdb.c:230-249`) explicitly checks both `!val` and `!item || PyDict_SetItemString(...) < 0` and frees all C memory and Python objects cleanly.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: default Qubes OS 4.3/4.4 (`qubes.FeaturesRequest` allowed from `@anyvm` to `dom0` in `90-default.policy:25`; `/qubes-usb-devices` and `/qubes-block-devices` watched on every running VM; `dom0` default `dom0_mem=max:4096M`; `qubesdb-daemon` has no per-qube entry cap in `r44`/`r43`).
  - Unverified assumption: on Linux with default `vm.overcommit_memory=0`, filling dom0 RAM via unbounded QubesDB entries may trigger the kernel OOM killer against `qubesdb-daemon` or `qubesd` before `malloc()` returns `NULL` to `PyList_New()`/`PyUnicode_FromString()`, unless the single large contiguous `PyList_New(list_len)` allocation fails with `ENOMEM` first or memory accounting/overcommit limits (`overcommit_memory=2`, cgroup `MemoryMax`, or `RLIMIT_AS`) cause `malloc()` to return `NULL`. `qubesd.service` has `Restart=on-failure`, so crashing `qubesd` causes transient disruption (dropped admin RPCs, lost transient state) and can be repeated by the guest.

- **Decisive observation for verification testing:**
  - Under a bounded memory limit (or allocator failure injection on `PyList_New` / the Nth `PyUnicode_FromString` call while listing a guest-populated prefix via `qubesdb.QubesDB.list()`), observe pre-fix `SIGSEGV` (or `SystemError` / crash on iterating a returned list containing `NULL` slots) vs. post-fix clean `MemoryError` exception with zero leaked heap blocks under ASan/LeakSanitizer and `qubesd` remaining alive.

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - **Partially tracked in local tracker patch, NOT submitted upstream, NOT fixed in `r44`/`r43`:**
    - `ref/tracker/patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-core-qubesdb-{main,r43,r43-v434}.patch` (summarized in `ADV:41`, `S6-05`) included a defensive hunk adding `if (!val)` and `if (!item)` checks to `qdbpy_list`, but `ADV:41` explicitly lists it as *"No submission recorded"*.
    - Checked `ref/tracker/docs/submissions.md` and `history.tsv`: only `QubesOS/qubes-core-qubesdb#86` (merged, `qdb_hdr` zero-init), `#88` (open, daemon per-qube quota), and `#89` (open, daemon `db-core.c` `malloc` check) were submitted upstream; none touch `python/qubesdb.c`.

- **Other tree (`r43`) status:**
  - **Same vulnerable code:** `r43/qubes-core-qubesdb/python/qubesdb.c` is byte-for-byte identical to `r44` (600 lines, empty `diff -u`), and `r43` `daemon/db-core.c` likewise lacks an entry cap.

- **Cross-repo variant check (`qubesidx.py similar` and `qubesidx.py query`):**
  - Ran `qubesidx.py similar r44:qubes-core-qubesdb/python/qubesdb.c:qdbpy_list` and `qubesidx.py query 'PyList_New PyList_SetItem unchecked NULL allocation Python C extension'`, plus repo-wide grep for `Python.h`, `PyList_New`, and `PyList_SetItem` across `r44`.
  - Checked hits:
    - `qubes-core-qubesdb/python/qubesdb.c` is the **only** CPython C extension in `r44`.
    - `qubes-core-qubesdb/python/qubesdb.c:qdbpy_multiread` (`:212-256`, similarity `0.8244`): checked — properly checks `if (!val)` (`:231`) and `if (!item || PyDict_SetItemString(...) < 0)` (`:240`).
    - `qubes-core-qubesdb/python/qubesdb.c:qdbpy_read` (`:88-114`, similarity `0.8128`) and `qdbpy_read_watch` (`:315-338`, similarity `0.7356`): checked — return `PyBytes_FromStringAndSize` / `PyUnicode_FromString` directly after `free()`, propagating `NULL` cleanly.
    - `qubes-core-qubesdb/client/qdb-client.c:qdb_list` (`:440-520`, similarity `0.8726`): checked — checks every `malloc`/`strdup` and frees `plist` on OOM.
    - `qubes-gui-daemon/common/list.c:list_new` (`:24-35`, query rank 2) and `list_insert` (`:48-61`, query rank 1): checked — both check `if (!ret) return ret;`.
    - `qubes-core-qubesdb/python/qubesdb.c:initqubesdb` (`:581-595`): unchecked `PyErr_NewException`/`PyErr_NewExceptionWithDoc` before `Py_INCREF`, but import-time only with no untrusted input.

- **Confidence:** `medium` — the missing NULL checks and crash mechanics in `qdbpy_list` are 100% certain in both `r44` and `r43`, and the guest-to-dom0 call chains are default-enabled, but actually reaching `malloc() == NULL` rather than kernel OOM-kill in dom0 depends on memory pressure / overcommit behavior.

---

## LEAD Q44-G-0061-02 | qubes-core-qubesdb/python/qubesdb.c:112 | Stale errno inspection in qdbpy_read/none on overlong guest-derived paths breaks dom0 USB listing and qubesd restart

- **Trust boundary and exact call chain:**
  - Primary boundary: `guest -> dom0` (any compromised running AppVM, DispVM, TemplateVM, or `sys-usb` -> dom0 `qubesd`).
  - Call chain 1 (live watch / USB device list disruption):
    - Compromised guest writes a 51-63 byte key matching `usb_device_re` under `/qubes-usb-devices/` (e.g., `/qubes-usb-devices/1-` followed by 33-44 digits, valid `< QDB_MAX_PATH = 64`), and updates `/qubes-usb-devices` (`qubes-core-qubesdb/daemon/db-cmds.c:405-451` accepts guest writes to arbitrary valid paths, with no per-VM restriction).
    - `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:560-564` registers `vm.watch_qdb_path("/qubes-usb-devices")` for **every** VM in `app.domains` on `domain-init` / `domain-load`.
    - -> `qubes-core-admin/qubes/vm/__init__.py:659,670` (`_qdb_watch_reader` fires `domain-qdb-change:/qubes-usb-devices`)
    - -> `core3ext.py:599-606` (`on_qdb_change` iterates `self.on_device_list_usb(vm, None)` and accesses `dev.attachment`) — or `qubes-core-admin/qubes/api/admin.py:1892-1915` (`admin.vm.device.usb.Available` calls `dev.serialize()` which accesses `dev.vendor`, `dev.interfaces`, `dev.attachment`)
    - -> `core3ext.py:624-636` (`on_device_list_usb` matches `untrusted_qdb_ident` against `usb_device_re = re.compile(r"^[0-9]+-[0-9]+(_[0-9]+)*$")` at `:110`, which has **no length limit**, and constructs `USBDevice` with `self._qdb_path = "/qubes-usb-devices/" + self._qdb_ident` at `:144`)
    - -> `core3ext.py:367` (`self.backend_domain.untrusted_qdb.read(self._qdb_path + "/connected-to")`, length 64-76 bytes `>= QDB_MAX_PATH`), plus `core3ext.py:250` (`+ "/interfaces"`, up to 74 bytes) and `core3ext.py:278` (`+ "/desc"`, up to 68 bytes)
    - -> `qubes-core-qubesdb/python/qubesdb.c:88-114` (`qdbpy_read`)
    - -> `qubes-core-qubesdb/client/qdb-client.c:375-384` (`qdb_read` calls `verify_path(path)` at `:366-372`, sees `strlen(path) >= QDB_MAX_PATH`, returns `NULL` **without modifying `errno`**)
    - -> `qubes-core-qubesdb/python/qubesdb.c:112` (`return none(errno == ENOENT);`)
    - -> `qubes-core-qubesdb/python/qubesdb.c:442-458` (`none`).
  - Call chain 2 (`qubesd` startup failure on restart while the guest is running):
    - `qubes-core-admin/qubes/tools/qubesd.py:59` (`parser.parse_args(args)` loads `Qubes()`)
    - -> `qubes-core-admin/qubes/app.py:1497-1499` (`for vm in self.domains: vm.events_enabled = True; vm.fire_event("domain-load")` — no `try/except`)
    - -> `core3ext.py:560-573` (`on_domain_init_load` evaluates `{dev.port_id: dev.attachment for dev in self.on_device_list_usb(vm, None)}` for every running VM)
    - -> `core3ext.py:367` -> `python/qubesdb.c:88-114` (`qdbpy_read`) -> `python/qubesdb.c:442-458` (`none`).
  - Secondary boundary (`upstream NetVM / DNS -> sys-firewall`):
    - `qubes-core-agent-linux/qubesagent/firewall.py:173-181` calls `self.qdb.write('/dns/{}/{}'.format(source, host), str(hostaddrs))` (`qdbpy_write`, `python/qubesdb.c:126-145`) and tries to suppress path-length failures with `if len(path) > 64 and err.args == (0, 'Error'):`, which re-raises and crashes `qubes-firewall` whenever stale `errno != 0` (or on glibc where `strerror(0)` is `'Success'`, or when `len(path) == 64`, or when DNS returns enough addresses that `len(str(hostaddrs)) > QDB_MAX_DATA`).

- **Attacker-controlled inputs, vulnerable code, and failure mode:**
  - The untrusted guest controls the QubesDB key name under `/qubes-usb-devices/` up to 63 bytes (`QDB_MAX_PATH - 1`). Choosing an identifier of 32-44 bytes matching `^[0-9]+-[0-9]+(_[0-9]+)*$` causes `core3ext.py` to construct a 64-76 byte path for `qdbpy_read`.
  - Vulnerable code (`qubes-core-qubesdb/python/qubesdb.c:96-114` and `442-458`):
    ```c
        if (!parse_handle_path(self, args, &qdb, &path))
            return NULL;

        Py_BEGIN_ALLOW_THREADS
        value = qdb_read(qdb, path, &value_len);
        Py_END_ALLOW_THREADS
        if (value) {
    #if PY_VERSION_HEX >= 0x03000000
            PyObject *val = PyBytes_FromStringAndSize(value, value_len);
    #else
            PyObject *val = PyString_FromStringAndSize(value, value_len);
    #endif
            free(value);
            return val;
        }
        else {
            return none(errno == ENOENT);
        }
    ```
    ```c
    static PyObject *none(bool result)
    {
        if (result) {
            Py_INCREF(Py_None);
            return Py_None;
        }
        else {
            if (errno == EPIPE) {
                PyErr_SetString(qdb_disconnected_error, "QubesDB disconnected");
            } else if (errno == EINTR) {
                PyErr_SetFromErrno(PyExc_OSError);
            } else {
                PyErr_SetFromErrno(qdb_error);
            }
            return NULL;
        }
    }
    ```
  - What goes wrong:
    1. `qdbpy_read` (and similarly `qdbpy_write` `:144`, `qdbpy_list` `:187`, `qdbpy_multiread` `:254`, `qdbpy_rm` `:280`, `qdbpy_watch` `:304`, `qdbpy_unwatch` `:361`) never clears `errno` before invoking `libqubesdb`, while `libqubesdb`'s `verify_path()` (`client/qdb-client.c:366-372,383,445,544,665,701`) returns failure without setting `errno`.
    2. `qdbpy_read` then branches on stale thread-local `errno == ENOENT` (`:112`), and `none()` (`:449-456`) turns stale `errno` into exceptions:
       - `errno == EPIPE` (e.g., after another VM's QubesDB disconnected) -> spuriously raises `qubesdb.DisconnectedError` on a live VM's healthy connection.
       - `errno == EINTR` -> raises `OSError(EINTR)`.
       - `errno == ENOENT` -> silently returns `None` (masking invalid-path errors; in `qdbpy_list:187` returning `None` breaks callers that iterate the result, and in `qdbpy_rm:280` `result || errno == ENOENT` reports success on failure).
       - Any other stale `errno` (such as `0` or `EAGAIN` from `qubesd`'s non-blocking `asyncio` socket loop, immediately preceding `on_qdb_change` or `admin.vm.device.usb.Available`) -> raises `qubesdb.Error` (e.g. `[Errno 11] Resource temporarily unavailable` or `[Errno 0] Success`).
    3. Because `core3ext.py` never catches `qubesdb.Error` (or `DisconnectedError`), an unhandled exception is raised in dom0 `qubesd`:
       - `on_qdb_change` (`core3ext.py:599-606`) aborts before `utils.device_list_change()`, stalling USB device/attachment cache updates for that VM.
       - `admin.vm.device.usb.Available` (`qubes/api/admin.py:1892-1915`) fails for that VM (breaking `qvm-usb` and the dom0 Devices widget for `sys-usb` or any affected VM).
       - `on_domain_init_load` (`core3ext.py:568-571`) aborts `Qubes.load()` (`qubes/app.py:1499`), preventing `qubesd` from starting on restart while the offending qube is still running.
    4. Important remediation note: fixing `qdb-client.c`/`python/qubesdb.c` alone to set `errno = EINVAL` on `!verify_path(path)` fixes the stale-`errno` misclassification, but makes `qdbpy_read` **100%-deterministically** raise `qubesdb.Error(EINVAL)` on `core3ext.py`'s 64-76 byte path; `core3ext.py` must also bound `usb_device_re` (so `"/qubes-usb-devices/" + ident + "/connected-to"` is always `< QDB_MAX_PATH`) or handle invalid-length paths cleanly.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: default Qubes OS 4.3/4.4 installation with `qubes-usb-proxy-dom0` installed (default in Qubes OS); any running untrusted qube (not limited to `sys-usb`, since `core3ext.py:564` watches `/qubes-usb-devices` on every domain).
  - Unverified assumption: in `on_domain_init_load` during `qubesd` restart, whether `qdbpy_read` raises `qubesdb.Error` vs. returning `None` depends on thread-local `errno` immediately after `on_device_list_usb`'s `vm.untrusted_qdb.list("/qubes-usb-devices/")` (which succeeds without setting `ENOENT`, so any prior `0`/`EAGAIN`/`EPIPE` triggers the crash; if an earlier loader syscall left `errno == ENOENT` and nothing overwrote it, the first restart might return `None`, whereas `admin.vm.device.usb.Available` and `on_qdb_change` run on `asyncio`'s non-blocking socket loop where `EAGAIN` is routine).

- **Decisive observation for verification testing:**
  - Write a single 56-byte key `/qubes-usb-devices/1-` + 35 digits (and touch `/qubes-usb-devices`) from an unprivileged running AppVM. Observe in dom0 `qubesd` (1) unhandled `qubesdb.Error` / `DisconnectedError` logged during `on_qdb_change`, (2) `admin.vm.device.usb.Available` (`qvm-usb list <vm>`) failing with `qubesdb.Error` carrying a bogus stale errno (`[Errno 0] Success`, `[Errno 11] Resource temporarily unavailable`, or `DisconnectedError`), and (3) `qubesd` failing to start when restarted while the AppVM is running; verify that clearing/setting `errno = EINVAL` in `qubesdb.c`/`qdb-client.c` eliminates spurious `DisconnectedError`/`None`/`Errno 0` results and bounding `usb_device_re` in `core3ext.py` keeps USB listing, watch handling, and `qubesd` restart clean.

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - **Root stale-`errno` defect in `libqubesdb` partially tracked in local patch (never submitted upstream); cross-boundary `guest -> dom0` chain through `core3ext.py` + `qdbpy_read` is NEW:**
    - `ref/tracker/patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-core-qubesdb-{main,r43,r43-v434}.patch` (`ADV:41`, `S6-05`) noted missing `errno = EINVAL` on invalid paths in `client/qdb-client.c` as a non-security item with *"No submission recorded"* and remains unpatched in `r44`/`r43`.
    - Checked `history.tsv` and `ref/tracker/`: no existing advisory, issue, or PR documents the `guest -> dom0` chain from `core3ext.py`'s unbounded `usb_device_re` through `qdbpy_read`/`none()` breaking dom0 USB device enumeration, watch handling, and `qubesd` `domain-load` startup. (Council notes for `qubes-video-companion` PR `#49` briefly remarked in passing that `usb_device_re` had no length bounds while discussing `parent_re`, without identifying this `qubesdb.c`/`qubesd` failure.)

- **Other tree (`r43`) status:**
  - **Same vulnerable code:** `r43/qubes-core-qubesdb/python/qubesdb.c` is identical to `r44`, `r43/qubes-core-qubesdb/client/qdb-client.c` is identical to `r44`, and `r43/qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py` has the exact same unbounded `usb_device_re` (`:109`), `untrusted_qdb.read(self._qdb_path + "/connected-to")` (`:367`), and `on_domain_init_load` (`:589`).

- **Cross-repo variant check (`qubesidx.py similar` and `qubesidx.py query`):**
  - Ran `qubesidx.py similar r44:qubes-core-qubesdb/python/qubesdb.c:qdbpy_read`, `qubesidx.py similar r44:qubes-core-qubesdb/python/qubesdb.c:none`, and `qubesidx.py query 'errno ENOENT EPIPE PyErr_SetFromErrno stale errno'`.
  - Checked hits:
    - `qubes-core-qubesdb/python/qubesdb.c`: sibling wrappers `qdbpy_list` (`:187`), `qdbpy_multiread` (`:254`), `qdbpy_rm` (`:280`), `qdbpy_write` (`:144`), `qdbpy_watch` (`:304`), `qdbpy_unwatch` (`:361`), and `qdbpy_read_watch` (`:327`) all omit `errno = 0` before calling `libqubesdb` and rely on `none()` (`:442-458`).
    - `qubes-core-qubesdb/client/qubesdb-cmd.c:cmd_read` (`:67-129`, similarity `0.7760`): **confirmed sibling variant** — loops over `args[i]` calling `qdb_read(h, args[i], NULL)` and testing `if (!value && errno == ENOENT)` (`:82,88`) without clearing `errno`; if an earlier read sets `ENOENT` and a later path fails `verify_path()`, `cmd_read` misclassifies the invalid path as `ENOENT`.
    - `qubes-core-admin/qubes/ext/block.py` (`:42,106,401`): checked — `name_re = r"\A[a-z0-9-]{1,12}\Z"` bounds `port_id` to 12 chars, so `"/qubes-block-devices/" + port_id + "/desc"` is at most 38 bytes (`< 64`), avoiding the `core3ext.py` overlong-path trigger.
    - `qubes-core-agent-linux/qubesagent/firewall.py:173-181`: checked — calls `qdbpy_write` on `'/dns/{}/{}'.format(source, host)` and explicitly tries to match `(0, 'Error')` for `len(path) > 64`, demonstrating real-world exposure to `qubesdb.c`'s stale-`errno` behavior.

- **Confidence:** `high` — every link in the `guest -> dom0` chain (`daemon/db-cmds.c` guest write -> `core3ext.py` unbounded `usb_device_re` -> `qdbpy_read` `>= 64`-byte path -> `qdb_read` `verify_path` leaving `errno` stale -> `none()` raising unhandled `qubesdb.Error`/`DisconnectedError` in `on_qdb_change`, `admin.vm.device.usb.Available`, and `qubesd` `domain-load` startup) is verified verbatim in both `r44` and `r43` with zero non-default preconditions.
