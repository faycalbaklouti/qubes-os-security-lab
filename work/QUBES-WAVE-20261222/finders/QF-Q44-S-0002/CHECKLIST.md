# Bug-Class Sweep Checklist: Q44-S-0002

Scope: `qubes-core-vchan-xen/windows/src/{dllmain.c,init.c,io.c,libvchan_private.h}` (415 lines, 18 functions/blocks, tree `r44`, class `S`).
Deployment context: Windows guest DLL (`libvchan.dll`, built x64 with VS2022 `v143` per `windows/vs2022/libvchan/libvchan.vcxproj`) wrapping `libxenvchan` and `xencontrol` inside Windows domU processes (`qubesdb-daemon`, `qrexec-agent`, `qrexec-client-vm`, `gui-agent`, `vchan-test`). Never runs in dom0, GuiVM, NetVM, USBVM, or stubdom.
Tree parity: `diff -ru` against `r43` shows all four source files in `windows/src/` are byte-for-byte identical between `r43` and `r44` (only `windows/clean.cmd` differs).

## a. C memory & integer safety
- **Buffer bounds & NUL termination (`init.c:60,67,85-86,89,109,126,128,145-146`, `libvchan_private.h:27-29`):**
  - `init.c:67`: `snprintf(xs_path, sizeof(xs_path), "data/vchan/%d/%d", domain, port)` writes at most 34 bytes + NUL into `xs_path[255]`.
  - `init.c:109`: `XcStoreRead(xc_handle, "domid", sizeof(own_domid), own_domid)` reads the guest's own `domid` key (owned by xenstored/dom0) into `own_domid[16]` with explicit size bound; `xeniface` `IoctlStoreRead` rejects undersized buffers and NUL-terminates.
  - `init.c:126,128`: `xs_path[255]` (`"/local/domain/%d/data/vchan/%s/%d"`) and `xs_path_watch[255]` (`"%s/event-channel"`) reach at most 78 bytes + NUL, well below 255 even under the legacy `_MSC_VER < 1900` `_snprintf` alias (`libvchan_private.h:27-29`), which is inactive under VS2022 `v143`.
  - `init.c:145-146`: Remote peer's `event-channel` key is read into `buf[64]` via `XcStoreRead(xc_handle, xs_path_watch, sizeof(buf), buf)` solely as an existence check; `buf` is never parsed or dereferenced.
- **Format strings (`libvchan_private.h:41`, `init.c:45-57,70,80,95,111,116,122,130,133,140,149,165,175`, `io.c:109`):**
  - Audited all 13 `Log(...)` call sites. Every site uses a compile-time wide string literal (`L"(%p) " L##msg L"\n"`), has an initialized local `ctrl` variable in scope, and matches `%p`, `%u`, `%x`, and MSVC wide-format `%S` (narrow `char *`) specifiers to argument types. No peer-controlled string reaches `_Log()` (only local `xs_path`/`xs_path_watch` formatted from `own_domid` and integers).
- **Integer signedness / truncation (`init.c:59,84`, `io.c:44-58,131-137`):**
  - `libvchan_write/send/read/recv` (`io.c:44-58`) pass `size_t size` directly to `libxenvchan_*` and return `int`; callers supply bounded local buffers (4 KiB-64 KiB) and `libxenvchan` rejects packet sizes exceeding the ring (`<= 1 MiB`).
  - `domain` and `port` in `init.c:59,84` are signed `int` without `< 0` guards (unlike Linux `vchan/init.c:79-87`), but Windows callers source them from dom0 (`qrexec-daemon`, XenStore) or hardcoded constants, and negative values only produce failed XenStore/hypercall lookups without buffer overflow or path traversal.
- **Lifetime, UAF, double-free, uninitialized memory (`init.c:63-81,158-187`, `io.c:107-125`):**
  - `libvchan_server_init` (`init.c:63-79`) sets all fields (`xenvchan`, `xs_path`, `remote_domain`, `xenvchan->blocking = 1`) before returning; `init.c:70-74` frees `ctrl` after logging on failure.
  - `libvchan_client_init` (`init.c:158-187`) initializes `ctrl->xs_path = NULL`, `ctrl->xenvchan`, `ctrl->xenvchan->blocking = 1`, `ctrl->remote_domain`, and frees/closes all resources once along `fail:`.
  - `libvchan_cleanup` (`io.c:107-115`) checks `if (ctrl->xs_path)`, frees `ctrl->xs_path`, and sets it to `NULL`, preventing double-free when called from both `libvchan_wait` (`io.c:103`) and `libvchan_close` (`io.c:122`).
  - `libvchan_close` (`io.c:117-125`) checks `if (!ctrl)` and calls `libvchan_cleanup(ctrl)` BEFORE `libxenvchan_close(ctrl->xenvchan)` so `ctrl->xenvchan->xc` remains valid during `XcStoreRemove`.
  - Non-security observation: `ctrl->xs_path = _strdup(xs_path)` (`init.c:77`) is not NULL-checked, but `libvchan_cleanup` (`io.c:108`) safely skips `NULL` and OOM on ~20 bytes is not peer-triggerable.
- **Uninitialized padding across domains (`libvchan_private.h:31-36`):**
  - `struct libvchan` is purely process-local and never serialized across vchan/XenStore.
- **Result:** Clean.

## b. Shared memory & double-fetch
- **Ring shared memory (`io.c:44-58,131-167`):**
  - All shared-ring page mapping, index masking, and byte copies occur inside `qubes-vmm-xen-windows-pvdrivers` (`libxenvchan`), outside this chunk.
  - `libvchan_is_open` (`io.c:139-167`) reads the peer-controlled liveness state via `libxenvchan_is_open` once into local `int ret` (`io.c:143`) and normalizes `2 -> VCHAN_WAITING`, `0 -> VCHAN_DISCONNECTED`, and all other non-zero values -> `VCHAN_CONNECTED` (`io.c:144-166`).
- **XenStore TOCTOU (`init.c:131-163`):**
  - `libvchan_client_init` probes `/local/domain/<domain>/data/vchan/<own_domid>/<port>/event-channel` (`init.c:146`) only to decide whether to wait one additional 500 ms before calling `libxenvchan_client_init` (`init.c:163`). Because the probed value in `buf` is discarded and `libxenvchan_client_init` independently reads and validates `ring-ref` and `event-channel` via Xen hypercalls, peer modification between line 146 and line 163 cannot bypass validation.
- **Result:** Clean.

## c. Path, filename & filesystem safety
- **Filesystem access:** None in this chunk.
- **XenStore paths (`init.c:67,126,128`, `io.c:111`):**
  - `xs_path` in `libvchan_server_init` (`init.c:67`) uses `"data/vchan/%d/%d"` (numeric formatting only; no `/` or `..` injection).
  - `xs_path` and `xs_path_watch` in `libvchan_client_init` (`init.c:126,128`) use `"/local/domain/%d/data/vchan/%s/%d"` and `"%s/event-channel"`, where `%s` is `own_domid` read from the guest's own XenStore `"domid"` node (written by xenstored/dom0).
  - `libvchan_cleanup` (`io.c:111`) only removes the server's own `ctrl->xs_path`.
- **Result:** Clean.

## d. Protocol framing & escaping
- **Framing:** This chunk implements no wire protocol framing, escaping, or text parsing; it delegates raw stream/packet transport to `libxenvchan` (`io.c:44-58`).
- **Result:** Clean.

## e. Command & option injection (Shell/C/Python)
- **Process execution / environment:** No process spawning, shell invocation, dynamic library loading, or environment variable reads exist in `dllmain.c`, `init.c`, `io.c`, or `libvchan_private.h`.
- **Result:** Clean.

## f. Policy, authorization & state machine
- **Loopback check (`init.c:115-118`):** `libvchan_client_init` rejects self-connections where `atoi(own_domid) == domain`.
- **Blocking mode (`init.c:78,169`):** Both `libvchan_server_init` and `libvchan_client_init` explicitly initialize `ctrl->xenvchan->blocking = 1`, avoiding the uninitialized `blocking` bitfield bug found in Linux `libxenvchan`.
- **Async init (`windows/include/libvchan.h:112-122`, `init.c:68-75,162-166`):** Async client init is not implemented on Windows, so every returned `libvchan_t *` has a valid non-NULL `ctrl->xenvchan`, making direct `ctrl->xenvchan` dereferences in `io.c:44-167` safe for any initialized handle.
- **Dead-peer detection (`io.c:30-42,63-101,144-165`):** `libvchan__check_domain_alive` unconditionally returns `1`, and the `select`/`xc_evtchn_status` dead-peer checks in `libvchan_wait` (`io.c:63-101`) and `libvchan_is_open` (`io.c:152-165`) are `#if 0`'d out. Unprivileged Windows guests lack foreign-domain `EVTCHNOP_status` privileges, a live peer can already stall a single connection without dying, and any stall is confined to the Windows domU (no dom0/GuiVM/other-qube impact).
- **Result:** Clean.

## g. Network & firewall
- **Scope:** Not applicable; this chunk contains no networking, routing, DNS, or firewall code (Xen interdomain vchan wrapper only).
- **Result:** Clean (N/A).

## h. Error paths & resource exhaustion
- **Error cleanup (`init.c:63-75,94-187`, `io.c:107-125`):**
  - `libvchan_server_init` (`init.c:64-75`) frees `ctrl` if `libxenvchan_server_init` returns `NULL`. Minor non-security bug: `Log()` and `free()` at `init.c:70-71` run before returning and can overwrite `GetLastError()` (`ERROR_NOT_SUPPORTED`) expected by callers retrying `xeniface` startup.
  - `libvchan_client_init` (`init.c:94-187`) preserves `ERROR_NOT_SUPPORTED` (`init.c:102`, after `Log`, with all cleanup pointers NULL), caps XenStore watch waits to two 500 ms timeouts (`init.c:138,147`), removes the watch and closes `path_watch_event` before `libxenvchan_client_init` (`init.c:153-156`), and frees/closes all handles on `fail:` (`init.c:178-187`) without leaks or double-closes.
  - Peer watch flooding cannot cause unbounded loops or handle leaks because `libvchan_client_init` executes at most two bounded waits and immediately removes the watch.
- **Result:** Clean.

## i. Historical QSB & duplicate check
- **Checked `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/qubes-secpack/QSBs/`, and `/srv/lanes/qubeswave/ref/tracker/`:**
  - `QSB-010` (XSA-86/87) and `QSB-023` (XSA-155/166): affected vchan shared-ring arithmetic and double-fetches in the underlying `libxenvchan` ring layer (on Windows in `qubes-vmm-xen-windows-pvdrivers`), not this wrapper layer.
  - `QSB-089`: `qrexec-daemon` message handling bug on top of `libvchan_recv`, unrelated to Windows `libvchan` wrapper code.
  - `QubesOS/qubes-core-vchan-xen#42` (merged 2025-03-18): fixed the XenStore watch wait sequence in `windows/src/init.c:137-151` to check key existence between the two 500 ms waits.
  - `QubesOS/qubes-core-vchan-xen#49` and `qubes-vmm-xen#224` (`XF44-0246`): Linux `vchan/` (`libxenctrl` lazy open) and Xen `tools/libs/vchan/` (`malloc` uninitialized `ctrl` in `libxenvchan_server_init` / `blocking` bitfield). Verified Windows `init.c:78,169` explicitly sets `blocking = 1` and does not share the Linux `libxenctrl` path.
  - Prior tracker audit `exp-u33-2026-12-14.md` (`U33-F07b`) and `EXP-U11-ver/covered-clean.md:63`: audited Windows vchan (`qubes-core-vchan-xen` Windows parts at `866285adb878`, same commit as `r44`) and found no security issues in `windows/src/*` (`U33-F07b` was in `qubes-vmm-xen-windows-pvdrivers` `libxenvchan`, rated non-security `bug:low`).
- **Cross-repo semantic & call-graph checks (`qubesidx.py`):**
  - Ran `qubesidx.py callers` for all functions in `dllmain.c`, `init.c`, and `io.c`, `qubesidx.py similar` on `libvchan_client_init`, `libvchan_server_init`, `libvchan_wait`, and `libvchan_is_open`, and `qubesidx.py query` on XenStore watch/cleanup/domain-alive patterns; confirmed all Windows wrapper paths match or simplify the audited Linux `vchan/` semantics without introducing Windows-only cross-boundary flaws.
- **Result:** Clean.
