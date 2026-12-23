# Bug-Class Sweep Checklist - Chunk Q43-D-0083

Target: `qubes-core-admin/qubes/vm/qubesvm.py:1224-2082` (tree `r43`, class `R43D`, 859 lines, 29 functions).

## a. C Memory and Integer Safety
- **Checked:** Chunk is pure Python, so no direct C buffers or raw integer overflow allocations occur in `qubesvm.py:1224-2082`. Traced the C boundary where `QubesVM.run_service` (`qubesvm.py:1901-1909`) and `QubesVM.run` (`qubesvm.py:1952-1958`) invoke `/usr/bin/qrexec-client` (`qubes-core-qrexec/daemon/qrexec-client.c:161-420`), including `parse_int` (`qrexec-client.c:119-134`) for `-w` (`connection_timeout`) and `getopt_long` (`qrexec-client.c:188-260`).
- **Result:** Clean in chunk; `connection_timeout` comes from dom0 constants (`qubes.config.suspend_timeout = 60`) or trusted dom0 callers.

## b. Shared Memory and Double-Fetch
- **Checked:** QubesDB and XenStore interaction paths in `on_domain_init_loaded` (`qubesvm.py:1238-1241`), `start` (`qubesvm.py:1551-1560`: `start_qubesdb`, `create_qdb_entries`, `start_qdb_watch`), `on_domain_stopped` (`qubesvm.py:1658`), and `LocalVM._qdb_watch_reader` / `start_qdb_watch` (`qubes/vm/__init__.py:614-659`).
- **Result:** Clean. `start()` initializes QubesDB entries before `libvirt_domain.resume()` (`qubesvm.py:1566`); watch FD cleanup runs on `qubesdb.DisconnectedError` in `LocalVM._qdb_watch_reader` (`qubes/vm/__init__.py:631-634`) and before re-watching (`qubes/vm/__init__.py:643-647`). Note: in `r43`, `on_domain_init_loaded` (`qubesvm.py:1239`) does not catch `qubesdb.Error` if a running VM's `qubesdb-daemon` is already dead on `qubesd` restart (fixed in `r44` by `9078bc63fd`; not directly guest-triggerable without a separate `qubesdb-daemon` crash).

## c. Path, Filename, and Filesystem Safety
- **Checked:**
  - `on_property_pre_set_kernel` (`qubesvm.py:1276-1279`), `_setter_kernel` (`qubesvm.py:69-81`), `qubes.app.validate_kernel` (`qubes/app.py:711-735`), `kernel_path` (`qubesvm.py:2014-2032`), `initramfs_path` (`qubesvm.py:2034-2041`), `LinuxModules.kernels_dir` (`qubes/storage/kernels.py:55-59`), and `use_memory_hotplug` (`qubesvm.py:2071-2075`).
  - `on_property_pre_set_autostart` (`qubesvm.py:1281-1310`), `on_property_pre_reset_autostart` (`qubesvm.py:1312-1327`), `on_remove_from_disk` (`qubesvm.py:1329-1340`), `on_create_on_disk` (`qubesvm.py:1342-1353`), and `validate_name` (`qubes/vm/__init__.py:44-96`).
  - `on_property_pre_set_default_user` (`qubesvm.py:1257-1274`): restricts new `default_user` property values to non-empty `[A-Za-z0-9_.-]+` not starting with `-`; verified across `r43` that `default_user` is never used in dom0 filesystem paths.
- **Result:** Clean. `_setter_kernel` forbids `/` and `validate_kernel` checks dom0 `vm-kernels/<kernel>/vmlinuz` existence (so `.`/`..` cannot select arbitrary kernels unless dom0 created `/var/lib/qubes/vmlinuz` or `/var/lib/qubes/vm-kernels/vmlinuz`). `self.name` matches `\A[a-zA-Z][a-zA-Z0-9_.-]*\Z` (max 31 chars), preventing `/` traversal or leading `-`/`.` in `qubes-vm@{self.name}.service`.

## d. Protocol Framing and Escaping
- **Checked:**
  - `domain-start-failed` event reason sanitization in `QubesVM.start` (`qubesvm.py:1421, 1441, 1483, 1522-1526, 1534, 1584-1589`). Lines `1522` and `1584` ASCII-escape `str(exc)`, while lines `1421`, `1441`, `1483`, and `1534` pass raw `str(exc)` (later unified in `r44`'s `notify_failed_startup`, not guest-controlled since `prohibit-start` is ASCII-only via `admin.vm.feature.Set`).
  - `sanitize_stderr_for_log(e.stderr)` in `QubesVM.suspend` (`qubesvm.py:1753`) and `QubesVM.resume` (`qubesvm.py:1810`): safely strips non-printable bytes and truncates to 4096 bytes (`qubes/utils.py:356-367`), **but only after `run_service_for_stdio` has buffered the entire unbounded stderr stream in memory** (see class `h` and `LEAD Q43-D-0083-01`).
  - `"{}:QUBESRPC {} {}".format(user, service, source)` (`qubesvm.py:1907`) and `"{}:{}".format(user, command)` (`qubesvm.py:1956`): checked against `qubes/ext/core_features.py:155-186` and `qubes/api/misc.py:61`.

## e. Command and Option Injection (Shell/C/Python)
- **Checked:**
  - `subprocess.call` in `on_property_pre_set_autostart` (`qubesvm.py:1288-1306`), `on_property_pre_reset_autostart` (`qubesvm.py:1316-1323`), `on_remove_from_disk` (`qubesvm.py:1333-1340`), `on_create_on_disk` (`qubesvm.py:1346-1353`): all use argv lists (`shell=False`) with `validate_name`-constrained `self.name`.
  - `asyncio.create_subprocess_exec` in `QubesVM.run_service` (`qubesvm.py:1901-1909`) and `QubesVM.run` (`qubesvm.py:1952-1958`): both omit `"--"` before the final positional argument `"{}:QUBESRPC {} {}"` / `"{}:{}"`. Because `boot-mode.default-user.<mode>` via `qubes.FeaturesRequest` (`qubes/api/misc.py:61`, `qubes/ext/core_features.py:156-165`) bypasses `on_property_pre_set_default_user` (`qubesvm.py:1257-1274`) and allows leading `-`, `qrexec-client`'s `getopt_long` (`qrexec-client.c:188`) parses a leading-dash `user` as options.
  - **Verification of impact:** Because the user+command string is always the final single `argv` element (`argv[argc - 1]`), any option parsed from it advances `optind` to `argc`, unconditionally hitting `if (optind >= argc || !domname) usage(argv[0], 1);` at `qrexec-client.c:258` (or `usage(argv[0], 0)` at `qrexec-client.c:255` for `-h`/unknown option) **before** `-l local_cmdline` (`qrexec-client.c:383-389`) or socket connection (`qrexec-client.c:367`). Furthermore, a compromised TemplateVM/StandaloneVM only affects its own `boot-mode.default-user.*` (and VMs derived from that template, which it already controls). Matches prior tracker note `ENTRY-VMDATA-20261217` N1 (defensive gap only, no trust-boundary break).

## f. Policy, Authorization, and State Machine
- **Checked:**
  - `prohibit-start` (`qubesvm.py:1420-1428`), `domain-pre-start` (`qubesvm.py:1432`), required device check (`qubesvm.py:1446-1458`), `domain-pre-spawn` -> `createWithFlags(PAUSED)` -> `start_qubesdb` -> `resume()` -> `start_qrexec_daemon` -> `domain-start` (`qubesvm.py:1490-1580`).
  - `skip_unpause_event` (`qubesvm.py:1565, 1829` and `qubes/app.py:1630-1631`): minor edge case if `libvirt_domain.resume()` raises, not guest-triggerable.
  - `is_memory_balancing_possible` (`qubesvm.py:1982-2012`) and `use_memory_hotplug` (`qubesvm.py:2054-2082`): guest-advertised `supported-service.*` can only lower default `maxmem` to `0`; `supported-feature.memory-hotplug=1` is ignored for HVM and dom0-provided kernels and stays capped at `vm.maxmem` (`templates/libvirt/xen.xml:13-15`, `qubesvm.py:2839-2844`).
  - **FINDING (`LEAD Q43-D-0083-02`):** Shared lifecycle waiter `self.__waiter` state machine across `QubesVM.shutdown` (`qubesvm.py:1685-1699`), `QubesVM.kill` (`qubesvm.py:1719-1730`), `QubesVM._domain_stopped_coro` (`qubesvm.py:1642-1648`), and `QubesVM._ensure_shutdown_handled` (`qubesvm.py:1388-1394`). `await asyncio.wait_for(waiter, timeout=timeout)` at `qubesvm.py:1698` cancels the shared cached `self.__waiter` on guest-induced ACPI shutdown timeout; `_domain_stopped_coro` and `_ensure_shutdown_handled` then hit `asyncio.InvalidStateError` in both `try` and `except` blocks before `self.__waiter = None`, permanently poisoning `self.__waiter` until `qubesd` restarts.

## g. Network and Firewall
- **Checked:**
  - `QubesVM.start` (`qubesvm.py:1462-1470`): ensures `self.netvm` is started before `storage.start()` and `domain-pre-spawn`.
  - `domain-pre-spawn` (`qubesvm.py:1491`): triggers `NetworkedMixin.on_pre_spawn` (`qubes/vm/mix/net.py:768-777`), populating connected IPs, mapped IP info, and firewall rules in `netvm` QubesDB **before** `createWithFlags(VIR_DOMAIN_START_PAUSED)` (`qubesvm.py:1495`) and `resume()` (`qubesvm.py:1566`).
  - `domain-unpaused` (`qubesvm.py:1567, 1831`): triggers `NetworkedMixin.on_domain_unpaused_net` -> `apply_deferred_netvm` (`qubes/vm/mix/net.py:394-399`), which calls `self.run_service_for_stdio("qubes.WaitForNetworkUplink", user="root")` with default unbounded `stdout=PIPE, stderr=PIPE` under a 10s `asyncio.wait_for` (covered by `LEAD Q43-D-0083-01`).
  - `domain-shutdown` (`qubesvm.py:1386, 1640`): triggers `NetworkedMixin.on_domain_shutdown_net` (`qubes/vm/mix/net.py:313-330`) to detach downstream networks.

## h. Error Paths and Resource Exhaustion
- **Checked:**
  - **FINDING (`LEAD Q43-D-0083-01`):** `QubesVM.run_service_for_stdio` (`qubesvm.py:1912-1941`) and `QubesVM.run_for_stdio` (`qubesvm.py:1960-1980`) default `stdout=subprocess.PIPE` and `stderr=subprocess.PIPE` and await unbounded `p.communicate(input=input)` with no byte limit and no `CancelledError` handler to kill/reap the spawned `qrexec-client` subprocess. Reached directly in this chunk from `QubesVM.suspend` (`qubesvm.py:1744-1747`, `qubes.SuspendPre`, 60s timeout) and `QubesVM.resume` (`qubesvm.py:1798-1805`, `qubes.SuspendPost`, 60s timeout), and across dom0 `qubesd` extensions (`qubesusbproxy/core3ext.py:744,786`, `qubes/storage/__init__.py:709`, `qubes/ext/pci.py:506`, `qubes/vm/mix/net.py:395`, `qubesguidaemon/mic.py:139,174`, `qubesappmenusext/__init__.py:74,81,100,107`, `qubes/api/admin.py:1910`) — many with no timeout at all. An untrusted guest, USBVM, AudioVM, or GuiVM can OOM-kill root dom0 `qubesd` via stdout/stderr flooding and leak orphan `qrexec-client` processes on `wait_for` timeout.
  - **FINDING (`LEAD Q43-D-0083-02`):** Error paths in `_domain_stopped_coro` (`qubesvm.py:1645-1649`) and `_ensure_shutdown_handled` (`qubesvm.py:1391-1395`) raise a second `InvalidStateError` inside the `except Exception` handler when `self.__waiter` is cancelled, skipping `self.__waiter = None` permanently.
  - `QubesVM.start` (`qubesvm.py:1439-1597`): rolls back `qmemman_client`, `storage.stop()`, and `self.kill()` on failure (note: `self.kill()` rollback at `qubesvm.py:1594` is also broken once `LEAD Q43-D-0083-02` poisons `self.__waiter`).
  - `QubesVM.suspend` (`qubesvm.py:1761-1772`): if a guest shuts itself off during `qubes.SuspendPre`, `pMSuspendForDuration` raises `VIR_ERR_OPERATION_INVALID` (not `UNSUPPORTED`), causing `internal.SuspendPre` (`qubes/api/internal.py:348-359`) to abort host sleep transiently until retried (minor reliability edge case).

## i. Historical QSB and Duplicate Check
- **Checked:** `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
- **Findings:**
  - `LEAD Q43-D-0083-01` (`run_service_for_stdio` / `run_for_stdio` unbounded pipe OOM & leaked `qrexec-client` on timeout): **New**; zero hits in `history.tsv` or `ref/tracker/`, and identically present in `r44` (`qubesvm.py:2154-2157, 2212-2219, 2327-2356, 2375-2395`).
  - `LEAD Q43-D-0083-02` (`self.__waiter` cancelled on `shutdown(wait=True)` timeout in `r43`): **Missed backport in `r43`**. Fixed on `r44` (`main`) by commit `c4116451` ("vm: do not cancel the shared lifecycle waiter on timeout"), which added `asyncio.shield(waiter)` to `change_libvirt_state()`. In `ref/tracker/work/N2-core-fresh/results.json:354`, `c4116451` was mistakenly marked `"not_applicable": ["c4116451 (no _lifecycle_waiter on release4.3)"]` even though `r43` has the identical bug on `self.__waiter`.
  - Checked prior items touching nearby code so we do not duplicate them: `QubesOS/qubes-core-admin#1045` (DispVM `cleanup()` race during `start()`), `#1005` (halted `auto_cleanup` DispVM on failed start), `#1036` (expired firewall rules on resume), `#1015` (preloaded dispvm outdated firewall), `ENTRY-VMDATA-20261217` N1 (`boot-mode.default-user` / missing `--` in `run_service`/`run`), and QSB-013/038/047/066/118.
