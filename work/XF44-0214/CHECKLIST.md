# Bug-Class Checklist — X44-0214 (`tools/libs/light/libxl_console.c:1-858`)

Chunk: `X44-0214` (tree `r44`, class `G`, 858 lines, 25 functions).
Scope note check against `scope.tsv`: `scope.tsv` describes this file as *"libxl reads xenstore nodes a guest (its own `/local/domain/<id>/` tree), a stub domain (`device-model/<id>/`) or a driver-domain backend (sys-net, sys-usb) can write, or QMP replies"*. Comparing against the code in `libxl_console.c`:
- `libxl_console.c` never reads `device-model/<id>/` or QMP replies directly.
- It reads `/local/domain/<id>/console/tty`, `/local/domain/<id>/serial/<n>/tty`, `/local/domain/<id>/device/console/<n>/tty` (`libxl_console_get_tty:118`, `libxl_device_channel_getinfo:644`), `/local/domain/<id>/console/vnc-{port,listen,pass}` (`libxl_vncviewer_exec:211-228`), guest-writable `/local/domain/<id>/device/console/<n>/{state,ring-ref,port}` (`libxl_device_channel_getinfo:632-639`), and dom0-only `/libxl/<id>/device/console/...` (`libxl__device_channel_from_xenstore:505-518`, `libxl__append_channel_list:545-554`, `libxl_device_channel_getinfo:622`).
- It also *creates* the XenStore frontend directories and XSA-57 read-only frontend nodes (`libxl__device_console_add:271-360`, `libxl__device_vuart_add:385-427`) that determine what a guest or stub domain can write inside `/local/domain/<id>/device/console/<devid>/`. That creation path is what drives `X44-0214-01`.

## a. Sizes, counts, and indices from a guest
- Checked `libxl__console_tty_path:19-52` (`domid`, `cons_num`, `type` from dom0 callers only; formatted via `GCSPRINTF` dynamic allocation).
- Checked `libxl_console_exec:54-102` (fixed 11-slot `args[]`, 6 base slots + at most 2 pairs = 10 entries + NULL terminator, no guest input).
- Checked `libxl_vncviewer_exec:219` (`port = atoi(vnc_port) - 5900` reads `console/vnc-port` under dom0-owned `ro_frontend_perms`; formatted via `GCSPRINTF`).
- Checked `libxl__append_channel_list:537-571` (`n` comes from dom0-only `/libxl/<domid>/device/console`; loop uses `int i` vs `unsigned int n`, and `realloc` multiplies `sizeof(libxl_device_channel) * (*nchannels + devid + 1)`, bounded by dom0-configured channels).
- Checked `libxl_device_channel_getinfo:613-640` (`channelinfo->devid + 1` from dom0 caller; `strtoul` on guest-writable `state`, `ring-ref`, `port` stores into `int` informational fields without using them as sizes or array indices).
- Checked `libxl_xen_console_read_start:783` and `libxl_xen_console_read_line:820-838` (fixed 16385-byte buffer; `nr_chars = cr->size - 1` passed to `xc_readconsolering` which reads from the Xen hypervisor via `XEN_SYSCTL_readconsole`; hypervisor caps output count to input `count`, so `cr->buffer[nr_chars] = '\0'` stays in bounds).
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Userspace dom0 library (`libxenlight`), not hypervisor kernel/speculative-boundary code; no guest-controlled array indices exist in `libxl_console.c`.
- Checked all array indexing in the file: `args[]` (`libxl_console_exec:79-95`, `libxl_vncviewer_exec:204-261`), `dir[i]` (`libxl__append_channel_list:553`), `channels[*num]` (`libxl_device_channel_list:598`), `cr->buffer[nr_chars]` (`libxl_xen_console_read_line:832`). None are indexed by guest-controlled values.
- Leads produced: none.

## c. Guest memory read twice (double fetch) / copy_from_guest / copy_to_guest
- Userspace library; no direct guest-memory mappings or `copy_{from,to}_guest` calls.
- Checked XenStore reads as the untrusted IPC boundary:
  - `libxl_console_get_tty:118` performs a single `libxl__xs_read` of `tty_path` and copies via `libxl__strdup(NOGC, tty)`.
  - `libxl_vncviewer_exec:211-228` reads `vnc-port`, `vnc-listen`, `vnc-pass` once each from dom0-owned `console/`.
  - `libxl_device_channel_getinfo:632-644` reads each frontend key (`state`, `ring-ref`, `port`, `tty`) once.
  - `libxl__append_channel_list:545-566` + `libxl__device_channel_from_xenstore:505-518` perform multiple non-transactional (`XBT_NULL`) reads on `/libxl/<domid>/device/console/<dir[i]>/` (`name` checked at line 554, then `name`, `connection`, `path` re-read in `libxl__device_channel_from_xenstore`). Because the directory is read without a XenStore transaction, concurrent domain teardown (e.g. triggered by a guest shutdown/crash) can remove `<libxl_path>/connection` between line 554 and line 509, yielding `rc == 0` and `tmp == NULL` from `libxl__xs_read_checked` and a NULL pointer dereference in `strcmp(tmp, "pty")` at line 512.
- Leads produced: `X44-0214-02`.

## d. Locking, races with teardown, and use-after-free
- `libxl_console.c` holds no libxl domain locks directly; all XenStore reads in `libxl_console_get_tty:118`, `libxl__append_channel_list:545-554`, `libxl__device_channel_from_xenstore:505-518`, and `libxl_device_channel_getinfo:622-644` use `XBT_NULL` (no XenStore transaction).
- Checked teardown races:
  - In `libxl_console_get_tty:118-126`: if the domain disappears mid-call, `tty` is NULL and handled cleanly at line 119.
  - In `libxl_device_channel_getinfo:622-668`: if the domain or frontend disappears between reads, `backend` NULL returns `ERROR_FAIL` (line 624), `state`/`ring-ref`/`port` NULL default to `-1` (lines 633, 637, 639), and `tty` NULL defaults to `"/NO-SUCH-PATH"` (line 665).
  - In `libxl__append_channel_list:545-566` -> `libxl__device_channel_from_xenstore:505-523`: concurrent removal of `/libxl/<domid>/device/console/<devid>` between `libxl__xs_read(..., "name")` at line 554 and `libxl__xs_read_checked(..., "connection", &tmp)` at line 509 leaves `tmp == NULL` with `rc == 0`, causing an immediate NULL dereference at `strcmp(tmp, "pty")` (line 512).
  - In `libxl__device_console_add:354`: `libxl__device_generic_add` wraps creation in a XenStore transaction (`libxl_device.c:199-310`), so no creation-time race exists, though an omitted node (`output` when `console->output == NULL`) remains permanently absent after the transaction commits.
- Leads produced: `X44-0214-02`.

## e. Reference counts and resource leaks on error paths
- Checked libxl GC (`GC_INIT` / `GC_FREE`), `NOGC` heap allocations, and file descriptors across every function:
  - `libxl_console_exec:58-101`: `GC_FREE` reached on error (`execv` failure or invalid `type`).
  - `libxl_console_get_tty:107-130`: `GC_FREE` reached on all paths; `NOGC` string only allocated on success.
  - `libxl__primary_console_find:137-168`: `GC_FREE` reached on all paths.
  - `libxl_vncviewer_exec:200-268`: `GC_FREE` reached on `x_fail`; minor dom0-only leak: `autopass_fd` is not closed on `x_fail` after `mkstemp` (lines 240-268) if `unlink`, `libxl_write_exactly`, `lseek`, or `libxl__exec` fails (the process usually exits immediately after `xl vncviewer` fails, and VNC is unused in Qubes).
  - `libxl__append_channel_list:530-576` & `libxl_device_channel_list:578-602`: minor dom0-only leaks on `out_err` — `libxl_device_channel_list` omits `GC_FREE` at lines 594-601, and `libxl__append_channel_list` only updates `*nchannels += devid` at line 571, so if entry `k > 0` fails, `*num` is still `0` in `libxl_device_channel_list`'s `while (*num)` cleanup loop, leaking `NOGC` strings (`name`, `u.socket.path`) of entries `0..k-1`. Not guest-triggerable in normal Qubes configs (no channels configured).
  - `libxl_device_channel_getinfo:622-676`: if `libxl__backendpath_parse_domid` fails at line 630 (`goto out`), `channelinfo->backend` (allocated by `xs_read` at line 622) is left populated for the caller or leaked if caller does not call `libxl_channelinfo_dispose` on error (dom0-only `/libxl` path).
  - `libxl_xen_console_read_start/line/finish:773-850`: `GC_FREE` called on all paths; `cr->buffer` and `cr` freed in `finish`.
- Leads produced: none (no security-relevant leaks; dom0-only error-path leaks noted above).

## f. Error paths that leave state half-updated
- Checked every function with state mutation or XenStore writes:
  - `libxl__device_console_add:280-360`: validates `devid/state` and primary `name/path` before touching `device` or XenStore; `libxl__device_generic_add` uses a XenStore transaction so partial XenStore writes abort atomically on failure. However, when `console->output == NULL`, `libxl__xs_writev_perms` (`libxl_xshelp.c:62`) silently skips writing the `output` key-value pair while returning `0`, leaving `/local/domain/<domid>/device/console/<devid>` committed with `frontend_perms` (owned by `domid`) and *no* `output` node.
  - `libxl__init_console_from_channel:436-493`: comment notes *"Perform validation first, allocate second"*; returns `ERROR_INVAL` before allocating `NOGC` strings, though note line 441 mutates `channel->devid = dev_num` before later validation checks (harmless dom0-only mutation).
  - `libxl__device_vfb_setdefault:679-701`: mutates `vfb` defaults and `vfb->vnc.listen` before `libxl__resolve_domid`; caller disposes `vfb` on error.
  - `libxl__append_channel_list:565-575`: on mid-loop failure, `*channels` was reallocated and populated up to `devid`, while `*nchannels` remains unchanged (dom0-only cleanup issue noted under class e).
- Leads produced: `X44-0214-01`.

## g. Hypercall continuations and preemption
- Userspace library; no hypercall continuations or preemption loops.
- Checked `libxl_xen_console_read_line:823` (single `xc_readconsolering` hypercall per caller invocation; dom0-only).
- Checked loops in `libxl__append_channel_list:549` and `libxl_device_channel_list:596` (bounded by dom0-only `/libxl/<domid>/device/console` directory count).
- Leads produced: none.

## h. Checks that exist only as `ASSERT()`, and `BUG()` / `abort()` paths reachable by a guest
- Checked all `assert` / `abort` calls in `libxl_console.c`:
  - `libxl__primary_console_find:161`: `default: abort()` in `switch (libxl__domain_type(gc, domid_vm))` — `libxl__domain_type` (`libxl_dom.c:29-66`) reads `xc_domain_getinfo_single` and dom0-only `/libxl/<domid>/type`, returning only `INVALID`, `HVM`, `PVH`, or `PV` (all handled in the switch). Not guest-reachable.
  - `libxl__init_console_from_channel:485`: `default: abort()` in `switch (channel->connection)` — `channel->connection` is supplied solely by dom0 domain configuration. Not guest-reachable.
  - `libxl_device_channel_getinfo:667-668`: `if (channelinfo->u.pty.path == NULL) abort();` — only on OOM of a short `strdup` (`val` is either a dom0-owned `ro_frontend_perms` tty path or `"/NO-SUCH-PATH"`). Not guest-controlled.
  - `libxl_xen_console_read_start:785-786`: `libxl__zalloc`/`libxl__malloc` abort on OOM of fixed 16 KB buffer. Not guest-controlled.
- Leads produced: none.

## i. Data copied to a guest that wasn't fully initialised
- `libxl_console.c` does not copy C structures into guest memory; it writes XenStore strings via `libxl__device_console_add`, `libxl__device_vuart_add`, and `libxl__set_xenstore_vfb`, all from initialized strings or `GCSPRINTF` integers.
- Checked `libxl_console_add_xenstore:368-375`: uses C99 designated initializers (`{ .backend_domid = ... }`, `{ }`), zero-initializing all unspecified fields (including `devid = 0`, `name = NULL`, `path = NULL`, `console_tty = NULL`).
- Checked `libxl__device_vuart_add:389-402`: all fields of `libxl__device device` used by `libxl__device_generic_add` (`backend_devid`, `backend_domid`, `backend_kind`, `devid`, `domid`, `kind`) are initialized before the call.
- Leads produced: none.

## j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- Userspace 64-bit dom0 library; no 32-bit compat translation or vCPU state handling.
- Checked PV / PVH / HVM / stubdom console path differences:
  - `libxl__primary_console_find:141-163`: stubdom -> `stubdomid`, `STUBDOM_CONSOLE_SERIAL` (3), `PV`; HVM without stubdom -> `domid_vm`, `0`, `SERIAL`; PV/PVH -> `domid_vm`, `0`, `PV`. (Note: under Qubes patches `1003`/`0616` when no serial device is configured on an HVM, stubdom only creates console 0 (`STUBDOM_CONSOLE_LOGGING`), so `libxl_primary_console_*` pointing at `STUBDOM_CONSOLE_SERIAL` fails cleanly with ENOENT; Qubes uses `libxl_console_get_tty(..., 0, PV)` via libvirt's `<console type="pty"><target type="xen" port="0"/>`.)
  - `libxl__device_console_add:271-360` + `libxl_device.c:232-241`: console `devid == 0` sets `ro_frontend_perms` on the entire frontend directory (`/local/domain/<domid>/console`), whereas `devid > 0` (secondary consoles for channels and stubdomain consoles 1, 2, 3+) sets `frontend_perms` (owned by `domid`) on `/local/domain/<domid>/device/console/<devid>` and relies on individual `ro_front` keys (`name`, `limit`, `type`, `output`, `tty`) being created with `ro_frontend_perms`. This PV/stubdom secondary-console difference is the root cause of `X44-0214-01`.
- Leads produced: `X44-0214-01`.

## k. XSM / permission boundary checks
- `libxl_console.c` runs in dom0; its security boundary against guests and stub domains is enforced by XenStore node permissions set in `libxl__device_console_add` -> `libxl__device_generic_add` (`libxl_device.c:188-255`).
- Checked every node written or read:
  - Primary console (`devid == 0`): directory `/local/domain/<domid>/console` has `ro_frontend_perms` (`backend_domid` NONE / owner, `domid` READ). All keys under it (`tty`, `output`, `limit`, `type`, `port`, `ring-ref`, and any later `vnc-*` nodes) inherit or explicitly receive `ro_frontend_perms`, except `backend-id` which receives `frontend_perms` (not trusted by `xenconsoled` or `libxl`).
  - Serial console (`/local/domain/<domid>/serial/<n>/tty`): created by `libxl_dm.c:3235` under `/local/domain/<domid>` (`roperm`: dom0 owner, guest READ), so guest cannot create or modify `/serial/<n>/tty`.
  - Secondary consoles (`devid > 0`): directory `/local/domain/<domid>/device/console/<devid>` has `frontend_perms` (`domid` owner, `backend_domid` READ). `libxl__device_console_add` intends `limit`, `type`, `output`, `tty` (and `name` if set) to be `ro_front` (owned by `backend_domid`, read-only to `domid`). Because `console->output` is not defaulted to `""` when NULL (unlike `tty` at lines 338-341), `libxl__xs_writev_perms` (`libxl_xshelp.c:62`) skips creating `output`, allowing `domid` to create `/local/domain/<domid>/device/console/<devid>/output` itself in its own directory and supply an arbitrary QEMU chardev string when QEMU opens the backend.
  - Note on `backend-id` in `front` (line 325): writable by guest, but neither `xenconsoled` (`tools/console/daemon/io.c`) nor `libxl_device_channel_getinfo` (`libxl_console.c:622`, reads `/libxl/.../backend`) nor QEMU `xen_console.c` reads `frontend/backend-id`.
- Leads produced: `X44-0214-01`.

## l. The chunk's own XSA history
- `xsa-history.tsv` lists `-` for `tools/libs/light/libxl_console.c` (because the file was carved out of `tools/libxl/libxl.c` in commit `a99642bfee` in Feb 2017, after the earlier XSAs).
- Historical XSAs that originally fixed code now living in `libxl_console.c` (verified via `git log` on `/srv/qubes-lab/repos/xen`):
  - **XSA-57** (commit `28d386fc43`, June 2013): moved `limit`, `type`, `output`, `tty`, `port`, `ring-ref` to `ro_front` in `libxl__device_console_add` so guests cannot inject arbitrary `output` (QEMU chardev specs like `file:...`, `exec:...`, `socket:...`) or `tty` paths. Re-checking the XSA-57 fix directly exposed `X44-0214-01`: XSA-57 explicitly appended `""` for `tty`, ensuring the `tty` node always exists with `ro_frontend_perms`, but passed `console->output` verbatim without a NULL fallback, leaving `output` uncreated and guest-creatable whenever `console->output == NULL` (specifically `STUBDOM_CONSOLE_RESTORE` console 2 in `spawn_stub_launch_dm`).
  - **XSA-175** (commits `ca04e01490` & `89ef5dbc16`, May 2016; followup `91fbfc37f5`): moved `libxl__append_channel_list`, `libxl__device_channel_from_xenstore`, and `libxl_device_channel_getinfo` off guest-writable frontend paths onto dom0-only `/libxl/<domid>/device/console/...`. Re-checking those XSA-175 functions verified that `libxl_device_channel_getinfo` reads `backend` from `/libxl` and handles missing `tty` safely, while exposing `X44-0214-02` in `libxl__device_channel_from_xenstore` (`libxl__xs_read_checked` NULL return on `ENOENT` dereferenced by `strcmp`).
- Leads produced: `X44-0214-01`, `X44-0214-02`.
