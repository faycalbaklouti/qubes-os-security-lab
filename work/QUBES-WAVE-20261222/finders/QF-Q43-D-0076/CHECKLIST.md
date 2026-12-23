# Bug-Class Sweep Checklist — Chunk Q43-D-0076

Target tree: `/srv/lanes/qubeswave/trees/r43` (compared with `/srv/lanes/qubeswave/trees/r44`)
Files audited (490 lines, 11 functions):
- `qubes-core-admin/qubes/tools/qmemmand.py:1-336` (8 functions)
- `qubes-core-admin/qubes/tools/qubes_create.py:1-52` (1 function)
- `qubes-core-admin/qubes/tools/qubesd.py:1-102` (2 functions)

## a. C memory & integer safety
- Checked: All three files are pure Python; no C buffers, pointer arithmetic, or `ctypes` calls exist in this chunk.
- Checked integer/numeric parsing and bounds:
  - `qmemmand.py:146-163` (`XSWatcher.meminfo_changed`): reads untrusted guest bytes from `/local/domain/<domid>/memory/meminfo` and passes them without length or range validation to `system_state.refresh_meminfo()` -> `algo.sanitize_and_parse_meminfo()` (`qubes/qmemman/algo.py:40-44`) -> `int(untrusted_meminfo) * 1024`. Values with >=306 ASCII digits overflow `int * float` (`CACHE_FACTOR`) in `algo.pref_mem()` (`algo.py:56`), raising `OverflowError` which `qmemmand.py:165-166` catches without reverting `dom.mem_used` (tracked as `LEAD Q43-D-0076-02`; primary `OverflowError` balancing freeze already documented in `ADV:06`, still unfixed in `r43` and `r44`).
  - `qmemmand.py:193,215-229` (`QMemmanReqHandler.handle`): parses `int(data_args[0])` and `int(value)` from `/var/run/qubes/qmemman.sock`; single `recv(1024)` without framing loop. Socket is inside dom0 `/var/run/qubes` (`2770 root:qubes`) and only called by dom0 `QMemmanClient` (`qubesvm.py:2104`, `dispvm.py:615`), so no untrusted guest reaches it directly.
  - `qmemmand.py:282-302` (`main`): parses dom0-owned `/etc/qubes/qmemman.conf` (`0664 root:qubes`) via `ConfigParser`, `qubes.utils.parse_size`, `getfloat`, `getint`.
  - `qubes_create.py:35-48`, `qubesd.py:24-98`: no untrusted integer/buffer parsing.

## b. Shared memory & double-fetch / TOCTOU
- Checked: No Xen grant rings, X11 SHM, or shared memory mappings are touched in this chunk.
- Checked XenStore TOCTOU:
  - `qmemmand.py:101-114` (`XSWatcher.domain_list_changed`): lists `/local/domain` and checks `/local/domain/{domid}/domid`. Both nodes are dom0-owned; guests cannot create or modify entries under `/local/domain`.
  - `qmemmand.py:146-163` (`XSWatcher.meminfo_changed`): reads `memory/meminfo` outside `GLOBAL_LOCK` (`qmemmand.py:146-148`), then acquires `GLOBAL_LOCK` and re-checks `domid not in self.watch_token_dict` (`qmemmand.py:159`). Because `XSWatcher` is single-threaded and only `meminfo_changed` reads `memory/meminfo`, no cross-thread double-fetch occurs, and the guest already controls `memory/meminfo` at all times.
- Result: Clean for double-fetch/TOCTOU.

## c. Path, filename & filesystem safety
- Checked `qmemmand.py:58-59` (`get_domain_meminfo_key`): builds `/local/domain/<domid>/memory/meminfo` solely from dom0-owned `/local/domain` directory names verified to have a dom0-owned `domid` child (`qmemmand.py:107-112`). No path traversal possible.
- Checked `qmemmand.py:306-318` (`main`): unlinks `SOCK_PATH` (`/var/run/qubes/qmemman.sock`), sets `os.umask(0)`, binds `UnixStreamServer(SOCK_PATH, QMemmanReqHandler)`, then sets `os.umask(0o077)`. `/var/run/qubes` is `2770 root:qubes` (`linux/system-config/tmpfiles-qubes.conf:1`, `rpm_spec/core-dom0.spec.in:625`), blocking untrusted guests and non-`qubes` dom0 users from traversing the directory or planting symlinks. Setting `os.umask(0)` makes `qmemman.sock` `0777` rather than `0770` (dom0-local defense-in-depth note only; not cross-boundary exploitable).
- Checked `qubes_create.py:29-48`: `args.app` comes from dom0 CLI (`--qubesxml`), invoked in RPM `%post` under `umask 007; sg qubes` (`core-dom0.spec.in:177`).
- Checked `qubesd.py:59-70`: Unix sockets are created by `qubes.api.create_servers()` (`qubes/api/__init__.py:514-540`), which sets `os.umask(0o007)`, validates stale sockets in `cleanup_socket()`, and sets group `qubes`.
- Result: Clean for cross-boundary path/filesystem bugs.

## d. Protocol framing & escaping
- Checked `qmemmand.py:146-166`: `untrusted_meminfo_key` is raw guest bytes from XenStore; `algo.sanitize_and_parse_meminfo` checks `bytes.isdigit()` (ASCII digits only in Python 3). Logged with `{!r}` only at DEBUG level (`systemstate.py:389`).
- Checked `qmemmand.py:193-233`: ASCII space-delimited protocol over dom0-only `/var/run/qubes/qmemman.sock`; malformed UTF-8/ASCII or colon pairs raise `UnicodeDecodeError`/`ValueError` caught by `except BaseException` (`qmemmand.py:235`).
- Checked `qubesd.py:34-40,57-65`: `--debug` (which sends Python tracebacks to Admin API clients in `qubes/api/__init__.py:463-467`) defaults to `False` and is not passed by `linux/systemd/qubesd.service:9`.
- Result: Clean for protocol injection/escaping.

## e. Command & option injection (Shell/C/Python)
- Checked all three files: zero calls to `subprocess`, `os.system`, `os.popen`, `eval`, `exec`, `compile`, or `pickle`.
- Checked environment variables:
  - `qmemmand.py:321-333`: reads dom0 systemd `NOTIFY_SOCKET` (does not pop it after use, unlike `qubesd.py:84`, but spawns no child processes).
  - `qubesd.py:82-84`: calls `qubes.utils.systemd_notify()` then removes `NOTIFY_SOCKET` via `os.environ.pop("NOTIFY_SOCKET", None)`.
  - `qubes_create.py`: uses only `QubesArgumentParser` CLI flags in dom0.
- Result: Clean.

## f. Policy, authorization & state machine
- Checked `qmemmand.py:144-175` + `qubes/vm/qubesvm.py:2835-2838` + `qubes/qmemman/systemstate.py:160-175`:
  - Every guest with `maxmem != 0` (Qubes default) is given XenStore ownership (`[{"dom": self.xid}]`) of `/local/domain/<xid>/memory/meminfo`.
  - **Finding (`LEAD Q43-D-0076-01`)**: `XSWatcher.watch_loop` (`qmemmand.py:169-175`) ignores the modified path `result[0]` (so writes to guest-created child nodes `/local/domain/<domid>/memory/meminfo/<child>` also fire `meminfo_changed`), lacks coalescing/throttling, and shares one XenStore watch queue with `@introduceDomain` and `@releaseDomain`. Combined with `systemstate.py:170-175` (`clear_outdated_error_markers` resetting `dom.no_progress = False` whenever `dom.mem_actual < pref_mem(dom)`), an uncooperative guest can defeat stuck-donor exclusion on alternating `meminfo` writes.
  - **Finding (`LEAD Q43-D-0076-02`)**: `XSWatcher.meminfo_changed` (`qmemmand.py:163-166`) catches exceptions without reverting `dom.mem_used`, leaving poisoned guest state in `system_state.dom_dict`.
- Checked `qmemmand.py:118-130` (`XSWatcher.domain_list_changed`): `self.watch_token_dict[domid] = watch` is inserted before `self.handle.watch(...)` and `system_state.add_domain(domid)`, which could leave `watch_token_dict` out of sync on an internal XenStore error (non-guest-triggerable error-path bug).
- Checked `qmemmand.py:203-205` (`QMemmanReqHandler.handle`): returning on a second request over the same socket releases `GLOBAL_LOCK` in `finally` but skips setting `force_refresh_domain_list = True` (dom0-only client path).
- Checked `qubesd.py:43-98`: registers `QubesAdminAPI`, `QubesInternalAPI`, `QubesMiscAPI`; qrexec policy enforcement happens upstream in `qrexec-policy-daemon` and `qubesd-query`.

## g. Network & firewall
- Checked all three files: none configures network interfaces, routing, `nftables`/`iptables`, DNS, or proxy services. Only local dom0 AF_UNIX sockets are used (`qmemman.sock`, `NOTIFY_SOCKET`, and via `create_servers` `qubesd*.sock`).
- Result: Not applicable / clean.

## h. Error paths & resource exhaustion
- **Finding (`LEAD Q43-D-0076-01`)**: `qmemmand.py:144-175` (`XSWatcher.meminfo_changed` and `XSWatcher.watch_loop`):
  - No rate-limiting, debouncing, event coalescing, or exact-path filtering on guest-controlled `memory/meminfo` watches.
  - Each event synchronously acquires `GLOBAL_LOCK` and calls `system_state.refresh_meminfo()` -> `system_state.do_balance()`, which executes `xc.domain_getinfo()`, `2 * N_domains` XenStore reads, `xc.physinfo()`, and up to `5 * 0.1s = 0.5s` blocking `time.sleep` loops (`systemstate.py:514-547`) while holding `GLOBAL_LOCK`.
  - Because `QMemmanReqHandler` runs in a single-threaded `socketserver.UnixStreamServer` (`qmemmand.py:317`) and must acquire `GLOBAL_LOCK` (`qmemmand.py:209`), continuous guest `meminfo` writes (even with valid small numbers) can starve VM startup (`request_mem`), preloaded DispVM memory adjustment (`set_mem`), and `@introduceDomain`/`@releaseDomain` processing.
- **Finding (`LEAD Q43-D-0076-02`)**: `qmemmand.py:163-166` (`XSWatcher.meminfo_changed`):
  - Unthrottled `self.log.exception("Updating meminfo for %s failed", domid)` emits full multi-line tracebacks at `ERROR` level (40, bypassing default `log-level = 30` in `/etc/qubes/qmemman.conf`) to `SysLogHandler("/dev/log")` on every watch event while `dom.mem_used` stays poisoned (e.g. via `>=306`-digit `OverflowError`).
- Checked non-security dom0-only error paths:
  - `qmemmand.py:335-336`: `server.serve_forever` runs on a non-daemon thread; an uncaught exception in `watch_loop()` leaves the process running without XenStore watching.
  - `qubesd.py:24-30`: if `app.save()` raises in `sighandler()`, `server.close()`, `server.close_clients()`, and `loop.stop()` are skipped; `qubesd.py:67-70` builds unused `socknames`.
  - `qubesd.py:47-51`: properly closes `loop` if `parser.parse_args()` raises; `qubesd.py:86-94` closes `loop` in `finally`.

## i. Historical QSB & duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` (636 entries) and `/srv/lanes/qubeswave/ref/tracker/`:
  - `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion` (and `audit/phase1/core-admin.md:10-19`): previously reported the `>=306`-digit `OverflowError` in `qubes/qmemman/algo.py:42-56` and noted that `qmemmand.py:167` swallows the exception leaving `dom.mem_used` poisoned (still unfixed in `r43` and `r44`). Did **not** cover the valid-value unthrottled watch-loop / `GLOBAL_LOCK` starvation / child-key mutation / `no_progress` reset (`LEAD Q43-D-0076-01`) or the unthrottled ERROR-level syslog traceback flooding amplification (`LEAD Q43-D-0076-02`).
  - `QubesOS/qubes-core-admin#1006` (closed PR, `perf:mid`): performance change to skip surplus re-balancing on meminfo updates; did not add watch-loop throttling, coalescing, exact-path filtering, or lock isolation.
  - `ADV:60-MEDIUM-xenstored-send-event-stall-xsa514-pad-and-xenconsoled-log-cap`: C `xenstored` watch-event stall in Xen itself (separate component; compounds `qmemmand`'s unthrottled watch loop).
  - `ADV:11-LOW-dom0-qubesd-startup-and-save-failures`: `qubesd` XML load/save bugs in `qubes/vm/__init__.py` and `qubes/__init__.py`; no overlap with `qubesd.py` or `qubes_create.py`.
  - No historical QSBs target `qmemmand.py`, `qubes_create.py`, or `qubesd.py`.
