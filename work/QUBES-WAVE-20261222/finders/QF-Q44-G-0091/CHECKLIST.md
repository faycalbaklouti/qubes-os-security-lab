# Bug-Class Sweep Checklist: Q44-G-0091

Chunk: `qubes-core-admin/qubes/app.py:1785-2175` (tree `r44`, class `G`, 391 lines, 20 functions).
Comparison tree checked: `/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/app.py`.

## (a) C Memory and Integer Safety
- Checked: `qubes/app.py:1785-2175` (pure Python), plus integer/type handling in `qubes/vm/qubesvm.py:101-107` (`setter_allowed_reboots`, used by `default_allowed_reboots` at `app.py:1295`), `app.py:1843` (`get_pool` string concatenation), and `app.py:2169` (`get_name_from_domid` `domid` formatting).
- Result: Clean. No C/memory safety surface in this chunk. `setter_allowed_reboots` validates `int >= -1`; `domid` in `get_name_from_domid` comes exclusively from `xc.domain_getinfo(0, 1024)` (`app.py:515`, trusted hypervisor integer); `get_pool` callers pass `Pool` or ASCII `str`.

## (b) Shared Memory and Double-Fetch
- Checked: `get_name_from_domid` (`app.py:2156-2175`) XenStore read of `/local/domain/{domid}/name`, `stop_storage` / `stop_storage.stop` (`app.py:1871-1896`), `add_pool` (`app.py:1792-1805`), and `remove_pool` (`app.py:1807-1834`).
- Result: Clean under Qubes OS defaults.
  - Verified via `qubes/vm/qubesvm.py:3261-3276` (`create_xs_entries`) that guest XenStore write permissions are granted only on `/local/domain/{xid}/memory/{meminfo,swapinfo}`, not `/local/domain/{xid}/name` (which is dom0-owned, read-only to the guest).
  - `stop_storage.stop` (`app.py:1876-1879`) acquires `i.startup_lock` before checking `is_running()` and calling `i.storage.stop()`, and runs during `qubesd` startup before API sockets bind (`qubes/tools/qubesd.py:68-70`).
  - Minor non-default TOCTOU notes: `add_pool` checks `name in self.pools` (`app.py:1795`) before `await qubes.utils.coro_maybe(pool.setup())` (`app.py:1802`), and `remove_pool` checks in-use volumes/defaults (`app.py:1811-1827`) before `await self.fire_event_async("pool-pre-delete", ...)` (`app.py:1828-1830`). Both are gated behind `admin.pool.Add`/`admin.pool.Remove` (`scope="global", write=True`), which are denied to all untrusted qubes under default `90-admin-default.policy` (empty `include/admin-global-rwx`).

## (c) Path, Filename, and Filesystem Safety
- Checked: `on_property_pre_set_default_kernel` (`app.py:2137-2143` -> `validate_kernel` at `app.py:988-1013`), `add_pool` / `_get_pool` (`app.py:1792-1805`, `1845-1869`, `admin.py:1020-1024`), and `get_name_from_domid` (`app.py:2169`).
- Result: Clean across default trust boundaries, with two dom0-only hardening observations:
  - `Qubes.default_kernel` (`app.py:1209`) has no `setter=_setter_kernel`, unlike `QubesVM.kernel` (`qubesvm.py:909-918`, `qubesvm.py:69-81`, which rejects `"/"`). Consequently `validate_kernel` (`app.py:992-1012`) uses `os.path.join(..., kernel)` without rejecting `"/"` or `".."`. Not a cross-boundary security issue because `admin.property.Set+default_kernel` requires `admin-global-rwx` (denied to all guests by default).
  - `admin.py:1020-1024` validates pool names with `all(c in allowed_chars for c in untrusted_pool_name)` where `allowed_chars` includes `.` and empty string passes `all(...)` (hitting `assert name` at `app.py:1849`). Also unreachable from untrusted qubes under defaults (`admin-global-rwx`).

## (d) Protocol Framing and Escaping
- Checked: `get_pool` (`app.py:1836-1843`) via `admin.vm.CreateInPool.*` (`admin.py:1658,1678`, reachable from `@tag:backup-restore-mgmt` per `qubes-rpc-policy/85-admin-backup-restore.policy:8-10`), `on_domain_pre_deleted` (`app.py:1966-1979`), and `on_property_set_default_allowed_reboots` (`app.py:2063-2067`) via `QubesDaemonProtocol.send_event` / `send_exception` (`qubes/api/__init__.py:563-588`).
- Result: Clean.
  - `admin.py:1657-1660,1677-1680,1710-1730` catches `QubesException` from `get_pool(untrusted_value)` and defers re-raising it until after `fire_event_for_permission`, preventing pre-auth pool enumeration. Payload size is capped at 64 KiB (`api/__init__.py:383,416`), `QubesException` is not logged in default non-debug mode (`api/__init__.py:500-516`, and uses `%r` in debug mode), and `send_exception` returns the error only to the requesting VM itself.
  - `on_domain_pre_deleted` (`app.py:1966-1970`) intentionally withholds dependent VM names from `QubesVMInUseError` (logging them only to dom0's journal) and at `app.py:1976-1979` lists only `vm`'s own assigned device `port_id`s, not frontend VM names.

## (e) Command and Option Injection (Shell/C/Python)
- Checked: All 20 functions in `qubes/app.py:1785-2175`.
- Result: Clean. No shell invocation, `subprocess`, `eval`, `exec`, or dynamic code execution occurs in this chunk. `_get_pool` (`app.py:1860-1864`) resolves pool driver classes strictly through `qubes.utils.get_entry_point_one(STORAGE_ENTRY_POINT, driver)` (`setup.py:92-98`).

## (f) Policy, Authorization, and State Machine
- Checked: Default policies in `qubes-core-admin/qubes-rpc-policy/` (`90-admin-default.policy.header`, `admin-global-rwx`, `admin-local-rwx`, `85-admin-backup-restore.policy`, `90-default.policy`), `qubes/ext/admin.py:67-218`, `qubes/api/internal.py:40-172`, `qubes/vm/qubesvm.py:1824-2008`, `qubes/vm/dispvm.py:834-870,1150-1185`, and `qubes/vm/mix/dvmtemplate.py:653-712`.
- Result: Clean for cross-boundary security; one clear dom0-only functional bug found:
  - **Dom0-only functional copy-paste bug (not a security issue):** `Qubes.on_property_set_default_allowed_reboots` (`app.py:2063-2067`) fires `"property-reset:allowed_reboots"` with `name="netvm"` instead of `name="allowed_reboots"` (copied from `on_property_set_default_netvm` at `app.py:2048`). Verified in `qubes/ext/admin.py:160-175` that `admin.Events` policy filtering evaluates `event` (`+property-reset_allowed_reboots`), not `kwargs["name"]`, so this causes no policy bypass; and `default_allowed_reboots` is global-rwx dom0-only with no untrusted input.
  - `on_property_set_default_dispvm` (`app.py:2069-2135`) fires `property-reset:default_dispvm` on inheriting VMs, invalidating `SystemInfoCache` (`api/internal.py:52`) and updating global preloaded disposables.
  - `_domain_event_callback` (`app.py:1930-1942`) checks `self.events_enabled`, ignores unknown/stubdom names via `KeyError`, and dispatches to `vm.on_libvirt_domain_lifecycle`; `default_allowed_reboots` defaults to `0` (`app.py:1296`), preventing guest reboot loops, and paused preloaded VMs cannot self-unpause.
  - Minor non-security note: `on_domain_deleted` (`app.py:1982-1994`) only clears 5 global properties (omitting `default_audiovm`, `default_dispvm`, `management_dispvm`), which is harmless because `on_domain_pre_deleted` (`app.py:1954-1970` via `get_qube_prop_deps`) already prevents deleting any VM referenced by any global `VMProperty`.

## (g) Network and Firewall
- Checked: `on_property_pre_set_default_netvm` (`app.py:2015-2034`), `on_property_set_default_netvm` (`app.py:2036-2049`), `_setter_default_netvm` (`app.py:967-985`), and `qubes/vm/mix/net.py:563-650`.
- Result: Clean. NetVM loops are blocked by `_setter_default_netvm` before pre-set runs; `on_property_pre_set_default_netvm` delegates to `NetVMMixin.on_property_pre_set_netvm`, which rejects attaching running VMs to a stopped `newvalue` before detaching and detaches fail-closed prior to post-set reattachment and connected-IP reload. Global `default_netvm` modification is denied to all untrusted qubes under default policy.

## (h) Error Paths and Resource Exhaustion
- Checked: `stop_storage` (`app.py:1871-1896`), `remove_pool` (`app.py:1807-1834`), `_get_pool` (`app.py:1845-1869`), `register_event_handlers` (`app.py:1898-1928`), `on_property_pre_set_clockvm` (`app.py:1996-2002`), `get_name_from_domid` (`app.py:2156-2175`).
- Result: Clean for cross-boundary security/DoS; minor dom0-only error-handling notes:
  - `stop_storage` extends systemd watchdog every 30s and catches/logs per-VM exceptions (including `AttributeError` if a `RemoteVM` lacks `startup_lock`, as `app.py:1884` only filters `i.klass != "AdminVM"`).
  - `remove_pool` (`app.py:1809-1834`) wraps the entire body in `except KeyError: pass`, which would swallow `KeyError` raised by `pool-pre-delete`/`pool-delete` listeners (none currently exist; dom0-only).
  - `_get_pool` (`app.py:1859-1869`) catches `KeyError` around `klass(**kwargs)`, misreporting constructor `KeyError` as missing driver (already documented at `storage/callback.py:221`; dom0-only).
  - `on_property_pre_set_clockvm` (`app.py:1996-2002`) sets `service.clocksync` in a pre-set handler rather than post-set (dom0-only).
  - `get_name_from_domid` (`app.py:2174`) does not catch `libvirtError` on its non-Xen fallback branch (unused on Qubes OS Xen).

## (i) Historical QSB and Duplicate Check
- Checked: `/srv/lanes/qubeswave/history.tsv` (636 entries) and `/srv/lanes/qubeswave/ref/tracker/`, plus `r43` vs `r44` diff of `qubes-core-admin/qubes/app.py:1785-2175`.
- Historical/prior items reviewed for sibling variants or regressions:
  - `QSB-047` (default DispVM networking), `QSB-066` (libvirt XML injection), `QubesOS/qubes-issues#11414` / `QubesOS/qubes-core-admin#1033` (paranoid backup restore `default_dispvm`), `QubesOS/qubes-core-admin#1016` (`clockvm` timeout), `ADV:78-LOW-qubesd-net-qube-keeps-old-firewall-rules` (`QubesOS/qubes-core-admin#1042`, `#1044`), `ADV:67-LOW-qubes-core-admin-1013-sriov-pool-from-paranoid-restore`, and `AUDIT:upstream-delta-2026-12-22` (R1-R5 stats cache regressions in `get_vm_stats` at `app.py:507-623`).
- `r43` vs `r44` changes in this chunk: `register_event_handlers` passes `detail=VIR_DOMAIN_EVENT_STOPPED_SHUTDOWN`, `_domain_event_callback` delegates to `vm.on_libvirt_domain_lifecycle`, `on_domain_pre_deleted` refactors dependency collection into `get_qube_prop_deps`, `on_domain_deleted` drops legacy `default_fw_netvm`, and two new methods were added in `r44`: `on_property_set_default_allowed_reboots` (introducing the dom0-only `name="netvm"` typo at line 2064) and `get_name_from_domid`.
- Result: No unfixed security regressions or cross-boundary sibling variants found in `qubes-core-admin/qubes/app.py:1785-2175`.
