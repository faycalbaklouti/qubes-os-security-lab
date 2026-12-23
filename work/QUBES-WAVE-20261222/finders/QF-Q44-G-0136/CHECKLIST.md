# Whole-Chunk Bug-Class Audit Checklist — Q44-G-0136

Target: `qubes-core-admin/qubes/vm/qubesvm.py:1225-2107` (tree `r44`, class `G`, 883 lines, 32 functions).

## a. C memory & integer safety
- **Checked**: All 32 functions are pure Python (`qubes/vm/qubesvm.py`). Inspected integer arithmetic and bounds across `allowed_reboots` / `allowed_reboots_counter` (`qubesvm.py:1991-2007`, `setter_allowed_reboots` at `101-107`), `xid` / `_old_xid_for_qmemman` (`qubesvm.py:1280,1285,1778-1787,1964-1966`), `mem_required` (`qubesvm.py:1539,1618-1620`), and `timeout` (`qubesvm.py:1795,2021,2066-2067`).
- **Findings**: Clean for C memory/integer overflows (Python arbitrary-precision `int`; `allowed_reboots_counter` is blocked from Admin API writes by `PROHIBITED_PROPERTIES` in `qubes/ext/admin.py:38`).

## b. Shared memory & double-fetch / TOCTOU
- **Checked**: Lifecycle state variables and async yields across `start` (`1538-1742`), `_ensure_shutdown_handled` (`1483-1514`), `cancel_start` (`1516-1529`), `change_libvirt_state` (`1790-1809`), `end_lifecycle_waiter` (`1811-1822`), `on_libvirt_domain_*` (`1824-1937`), `_domain_stopped_coro` (`1939-1981`), and `shutdown` (`2021-2107`).
- **Findings**:
  - **LEAD Q44-G-0136-01** (`qubesvm.py:1516-1529, 1727-1735, 1944`): Self-cancellation race in `start()` -> `async_shield(self.kill())` -> `kill()` -> `cancel_start()`, returning before `destroy()` and aborting `kill()` / `_domain_stopped_coro` cleanup on non-`QubesVMError` exceptions; plus `CancelledError` bypassing `except Exception` in `start()` (`1583,1624,1679`) leaving `_power_state = "Transient"`.
  - **LEAD Q44-G-0136-02** (`qubesvm.py:2044,2099-2104,1927-1928,3034`): TOCTOU / state-overwrite in `shutdown()` line 2100 unconditionally restoring `self._power_state = old_power_state` (`"Running"`) after `on_libvirt_domain_stopped` already set `"Halted"` and `_is_running = False`, permanently wedging the VM in `qubesd` and breaking `DispVM._delete_domain()`.
  - **LEAD Q44-G-0136-04** (`qubesvm.py:1927-1937, 1493-1514, 1941`): `on_libvirt_domain_stopped` sets `_power_state = "Halted"` before `_domain_stopped_coro` destroys a preserved rebooted domain or stops storage, and drops assigning `_domain_stopped_future`, making `_ensure_shutdown_handled`'s cancellation check dead code and causing `AssertionError` / preserved-domain collision.

## c. Path, filename & filesystem safety
- **Checked**:
  - `on_property_pre_set_kernel` (`1400-1403`) -> `_setter_kernel` (`69-81`, rejects `/`) + `qubes.app.validate_kernel` (`qubes/app.py:988-1013`, checks `<qubes_kernels_base_dir>/<kernel>` and `vmlinuz` existence).
  - `on_property_pre_set_autostart` (`1405-1434`), `on_property_pre_reset_autostart` (`1436-1451`), `on_remove_from_disk` (`1453-1464`), `on_create_on_disk` (`1466-1477`): interpolate `self.name` into `/etc/systemd/system/multi-user.target.wants/qubes-vm@{self.name}.service` and `qubes-vm@{self.name}.service`. `self.name` is strictly validated by `qubes.vm.validate_name` (`qubes/vm/__init__.py:44-80`, `\A[a-zA-Z][a-zA-Z0-9_.-]*\Z`, len <= 31), preventing `/`, `..` traversal, leading `-`, or `@` injection.
  - `on_property_pre_set_default_user` (`1381-1398`): `default_user` is never used as a dom0 filesystem path; only passed to guest/qrexec (`qubesvm.py:2323,2610,3284`).
- **Findings**: Clean.

## d. Protocol framing & escaping
- **Checked**:
  - `__xml__` (`1331-1342`): uses `lxml.etree.Element` DOM construction (no raw XML interpolation).
  - `notify_failed_startup` (`1531-1536`): encodes `str(exc)` with `ascii`/`backslashreplace` before firing `domain-start-failed`, preventing `UnicodeEncodeError` in `AbstractQubesAPI.send_event` (`qubes/api/__init__.py:573`).
  - `start` (`1560-1571`): `prohibit-start` rationale comes only from Admin API `admin.vm.feature.Set` (`qubes/api/admin.py:1552`, restricted to `[\x20-\x7E]*`); not writable via `qubes.FeaturesRequest`.
  - `send_qmemman` (`1744-1769`) / `save_mem` (`1771-1788`): sends only `"save <int_xid>\n"` via `QMemmanClient`.
  - `shutdown` (`2094,2102`): sanitizes subprocess stderr with `qubes.utils.sanitize_stderr_for_log` (`qubes/utils.py:377-388`) and fires `domain-shutdown-failed` with ASCII exception strings (`QubesVMShutdownTimeoutError` / `QubesVMInUseError` / `QubesVMNotRunningError`).
- **Findings**: Clean.

## e. Command & option injection (Shell/C/Python)
- **Checked**:
  - `on_property_pre_set_autostart` (`1412-1430`), `on_property_pre_reset_autostart` (`1440-1447`), `on_remove_from_disk` (`1457-1464`), `on_create_on_disk` (`1470-1477`): all use `subprocess.call([...])` with list argv (no `shell=True`) and `self.name` validated by `validate_name` (starts with ASCII letter, cannot start with `-`).
  - `shutdown` (`2061-2077`): uses `asyncio.create_subprocess_exec(*command)` with `["xl", "shutdown", "-F", self.name]` or `["virsh", "-c", uri, "shutdown", self.name]` (no `shell=True`, validated `self.name`, dom0 `libvirt_conn_uri`).
  - `on_property_pre_set_default_user` (`1381-1398`): enforces non-empty `[A-Za-z0-9_.-]+` without leading `-`, preventing CLI option injection in `qrexec-daemon` (which also passes `--` at `qubesvm.py:2607`) and `:`/whitespace smuggling in `qrexec-client` (`qubesvm.py:2323`).
- **Findings**: Clean.

## f. Policy, authorization & state machine
- **Checked**:
  - `on_feature_bootmode_set` (`1367-1373`): only fires `property-reset:bootmode` if `bootmode` is default; `qubes/ext/core_features.py:35` blocks template-based VMs and `181-184` requires existing `boot-mode.kernelopts.<val>` or `"default"`.
  - `on_property_set_label` (`1375-1379`): notification-only (`property-reset:icon`).
  - `start` (`1538-1742`): checks `self not in self.app.domains`, `get_power_state() != "Halted"`, `prohibit-start`, `domain-pre-start` (`BackupRestoreExtension` blocks `backup-restore-in-progress`), required devices (`1593-1603`, fails closed when no known device matches).
  - `_check_and_increment_reboot_counter` (`1983-2007`): denies guest reboots under default `default_allowed_reboots = 0` (`qubes/app.py:1296`); `allowed_reboots_counter` protected by `PROHIBITED_PROPERTIES` (`qubes/ext/admin.py:38`).
  - `on_libvirt_domain_lifecycle` and sub-handlers (`1824-1937`), `_domain_stopped_coro` (`1939-1981`), `change_libvirt_state` (`1790-1809`), `end_lifecycle_waiter` (`1811-1822`), `shutdown` (`2021-2107`).
- **Findings**: Four state-machine defects (**LEAD Q44-G-0136-01**, **LEAD Q44-G-0136-02**, **LEAD Q44-G-0136-03**, **LEAD Q44-G-0136-04**).

## g. Network & firewall
- **Checked**:
  - `start` (`1607-1616`): starts `self.netvm` before starting downstream VM so firewall rules can be loaded during `domain-start` (`qubes/vm/mix/net.py:337`).
  - `start` (`1723-1725`) fires `domain-start` -> `net.py:328-354` (`on_domain_started_net`). Note interaction in **LEAD Q44-G-0136-01**: when a NetVM (`sys-firewall`) starts and calls `vm.apply_deferred_netvm()` (`net.py:349,390-395`), a compromised downstream VM timing out or failing `qubes.WaitForNetworkUplink` raises `asyncio.TimeoutError`/`subprocess.CalledProcessError` uncaught by `net.py:352`, aborting attachment of remaining downstream VMs and triggering the aborted-`kill()` defect in `QubesVM.start:1732`.
  - No direct iptables/nftables/routing rules exist in this chunk (`qubesvm.py:1225-2107`).
- **Findings**: Cross-boundary NetVM startup interaction documented under **LEAD Q44-G-0136-01**.

## h. Error paths & resource exhaustion
- **Checked**:
  - Every `try/except/finally` block in `start` (`1576-1736`), `send_qmemman` (`1753-1763`), `save_mem` (`1784-1788`), `_ensure_shutdown_handled` (`1508-1514`), `cancel_start` (`1525-1528`), `change_libvirt_state` (`1800-1809`), `on_libvirt_domain_suspended`/`pmsuspended`/`resumed` (`1883-1918`), `_domain_stopped_coro` (`1940-1981`), `on_domain_stopped` (`2012-2015`), and `shutdown` (`2045-2105`).
- **Findings**:
  - **LEAD Q44-G-0136-01**: `start()` error path self-cancels via `async_shield(self.kill())`, fails to destroy domain on non-`QubesVMError`, returns before `destroy()` on `QubesVMError`; `CancelledError` skips `except Exception` leaving `_power_state="Transient"`, skipping `storage.stop()` and `qmemman_client.close()`; `_domain_stopped_coro:1944` calls `cancel_start()` outside `try:`, skipping stop/storage/disposable cleanup and hanging `STOPPED` waiters.
  - **LEAD Q44-G-0136-02**: `shutdown()` error path unconditionally overwrites `_power_state` with `old_power_state` even after domain halted, permanently wedging the VM and breaking `DispVM._delete_domain()` disk cleanup.
  - **LEAD Q44-G-0136-03**: `change_libvirt_state` waits indefinitely (`timeout=None`) on non-`STOPPED` events (e.g. `PMSUSPENDED` in `suspend()` -> `internal.SuspendPre` `await asyncio.wait(coros)`), and `_domain_stopped_coro` never fails pending non-`STOPPED` waiters on domain stop/crash, enabling permanent DoS of host S3 suspend by a single compromised HVM qube (`sys-net`, `sys-usb`, etc.).
  - **LEAD Q44-G-0136-04**: `on_libvirt_domain_stopped` drops `_domain_stopped_future` assignment and marks `"Halted"` early; also note `_domain_stopped_coro` does not clear `self._start_requested` in a `finally` block on exception (and `save_mem` uncaught `IOError` / `destroy()` `libvirtError` skipping `domain-stopped`/`domain-shutdown`, already tracked in `upstream-delta-2026-12-14.md`).
  - Minor non-security note: `on_property_pre_set_autostart` / `reset` / `on_remove_from_disk` / `on_create_on_disk` run synchronous `subprocess.call` on the `qubesd` event loop (admin-only paths).

## i. Historical QSB & duplicate check
- **Checked**: `/srv/lanes/qubeswave/history.tsv` (254 related entries inspected; specific keyword search for `qubesvm`, `cancel_start`, `async_shield`, `old_power_state`, `_power_state`, `change_libvirt_state`, `lifecycle_waiter`, `pmsuspend`, `suspendpre`, `_domain_stopped_future`, `_ensure_shutdown_handled`, `reboot`, `save_mem`, `autostart`, `boot-mode`, `default_user`, `validate_kernel`) and `/srv/lanes/qubeswave/ref/tracker/` (`upstream-delta-2026-12-14.md`, `upstream-delta-2026-12-22.md`, `audit/phase1/core-admin.md`).
- **Findings**:
  - Prior tracker audit `AUDIT:upstream-delta-2026-12-14` already covered `qubes-core-admin#810` guest-reboot `save_mem` bugs (`qmemman/systemstate.py` string/int mismatch, `save_mem` `IOError`, and `libvirt_domain.destroy()` raising before `domain-stopped`/`domain-shutdown`), so those are NOT filed as new leads.
  - None of **LEAD Q44-G-0136-01**, **LEAD Q44-G-0136-02**, **LEAD Q44-G-0136-03**, or **LEAD Q44-G-0136-04** appears in `history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`. All four are new `r44` regressions not present in `r43`.
