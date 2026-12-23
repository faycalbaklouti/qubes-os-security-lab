# Bug-Class Audit Checklist: Q44-G-0105

Target chunk: `qubes-core-admin/qubes/api/admin.py:1787-2657` (`r44`, class `G`, 871 lines, 24 functions).

## a. C memory & integer safety
- Checked: Pure Python module (`admin.py` imports `CDLL, c_bool` at module top for `vm_notes_set` outside this chunk at line 2745; no `ctypes` / CFFI / native memory calls occur anywhere in lines 1787-2657).
- Checked integer/numeric parsing and formatting in chunk:
  - `_send_stats_single` (`admin.py:2630-2652`): casts hypervisor/XenStore metrics with `int(...)` and `round(float(x), 1)` and divides `cpu_time` / `cpu_time_internal` by `1000000`. Guest-writable XenStore values (`memory/meminfo`, `memory/swapinfo`) are pre-validated to ASCII digits in `qubes/app.py:567-582` and bounded by XenStore's 4096-byte unprivileged entry quota (< Python's 4300-digit `int()` limit). Note minor non-security bug at `admin.py:2644`: `lambda x: int(value / 1000000)` captures loop variable `value` instead of parameter `x`, which produces the intended value only because `value = vm_info[key]` is assigned immediately before `func(value)` at line 2651.
  - `backup_dom0_home_size` (`admin.py:2601-2606`): returns `str(size)` from `qubes.utils.get_disk_usage`.
- Result: No C memory or integer safety defects in this chunk.

## b. Shared memory & double-fetch
- Checked: No Xen grant rings, X11 SHM, or raw shared memory accessed in lines 1787-2657.
- Checked QubesDB/XenStore double-fetch / TOCTOU paths:
  - `vm_device_available` (`admin.py:1895-1917`), `vm_device_attached` (`admin.py:1989-2034`), and `load_device_info` (`admin.py:2083-2102`) indirectly read untrusted backend VM QubesDB via `devices[devclass]` (`qubes/ext/block.py`, `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py`).
  - In `vm_device_attach` (`admin.py:2147-2160`), `load_device_info` loads a `DeviceInfo` from `backend_domain.devices[devclass][port_id]` for `fire_event_for_permission`, and `DeviceCollection.attach` (`qubes/devices.py:216`) re-queries `assignment.device` from QubesDB. For USB devices, `device_id` embeds the interface list so changing `/interfaces` changes `device_id` (mismatching unless `device_id == "*"`), and a compromised `sys-usb` already controls USB descriptors on the wire regardless of TOCTOU.
  - Note (outside chunk): `BlockDevice.device_id` (`qubes/ext/block.py:259-275`, chunk Q44-G-0109) follows `/qubes-block-devices/<port>/parent` recursively without cycle detection when invoked via `vm_device_available`.
- Result: No shared-memory or exploitable double-fetch defects inside `admin.py:1787-2657`.

## c. Path, filename & filesystem safety
- Checked all filesystem operations in chunk:
  - `vm_remove` (`admin.py:1817-1822`): delegates file removal to `self.dest.remove_from_disk()` (`qubes/vm/qubesvm.py:2693-2747`) under `self.dest.startup_lock` after checking `self.dest.name != "dom0"`, `installed_by_rpm`, halted state, and `domain-pre-delete`.
  - `_load_backup_profile` (`admin.py:2399-2408`), `backup_execute` (`admin.py:2521-2524`), `backup_cancel` (`admin.py:2559-2562`), `backup_info` (`admin.py:2582-2585`): construct `os.path.join(qubes.config.backup_profile_dir, profile_name + ".conf")`. `AbstractQubesAPI.__init__` (`qubes/api/__init__.py:213-220`) restricts `self.arg` to `[a-zA-Z0-9-+_.]`, and all three RPC handlers enforce `"/" not in self.arg`; appending `".conf"` prevents `..` traversal outside `/etc/qubes/backup/`. Profile YAML is dom0-owned and parsed with `yaml.safe_load` (`admin.py:2408`).
  - `backup_dom0_home_size` (`admin.py:2601-2605`): resolves dom0 `qubes` group member's home directory via `grp.getgrnam`/`pwd.getpwnam` and runs `qubes.utils.get_disk_usage(home_dir)` (`qubes/utils.py:301-324`), which uses `os.lstat` and `os.walk` with `followlinks=False` in an executor thread.
- Result: No path traversal or symlink-following defects in this chunk.

## d. Protocol framing & escaping
- Checked wire responses and deserialization in chunk:
  - `deviceclass_list` (`admin.py:1842-1878`): outputs dom0 entry point names and static `SUPPORTED_ASSIGNMENT_MODES`.
  - `vm_device_available` (`admin.py:1910-1917`), `vm_device_list` (`admin.py:1961-1972`), `vm_device_attached` (`admin.py:2023-2034`): format `"{port_id} {serialized}\n"`. `DeviceSerializer.pack_property` (`qubes/device_protocol.py:148-166`) enforces `ALLOWED_CHARS_KEY` / `ALLOWED_CHARS_PARAM` (no `\r`, `\n`, `\0`), `serialize_str` escapes every `'` as `\'` (preventing `='` key-injection in `unpack_properties`), and extensions sanitize `port_id` and `device_id` to `[a-zA-Z0-9-_.:]`.
  - `vm_device_denied_list` / `Add` / `Remove` (`admin.py:2245-2332`): strict ASCII decoding, `DeviceInterface.from_str_bulk` multiple-of-7 length check, duplicate rejection, and `_setter_denied_list` regex `^([bump*][0-9a-f*]{6})*$` (`qubes/vm/qubesvm.py:164-173`).
  - `vm_firewall_get` / `Set` (`admin.py:2345-2375`): strict ASCII decoding and per-line `Rule.from_api_string` allowlist validation (`qubes/firewall.py:39-250, 398-425`).
  - `_send_stats_single` (`admin.py:2630-2655`): emits only `int`/`float` ASCII values via `self.send_event`.
  - **Finding (`LEAD Q44-G-0105-02`)**: `_load_backup_profile` (`admin.py:2447-2455`) fetches passphrase bytes from `passphrase_vm` and only checks `b"\n" not in passphrase` after `.strip()`, failing to reject empty passphrases (`b""`), `\r` (translated to `\n` by `ICRNL` on the canonical PTY in `qubes/backup.py:212-230`), TTY control chars (`\x03`, `\x04`, `\x15`, `\x7f`), or lengths exceeding the 4095-byte Linux canonical PTY line limit (silently truncated by `n_tty`).
  - **Finding (`LEAD Q44-G-0105-03`)**: `DeviceAssignment.deserialize` called by `vm_device_assign` (`admin.py:2053`) and `vm_device_attach` (`admin.py:2148`) unpacks arbitrary `frontend_domain` from `untrusted_payload` without validating it equals `self.dest`.
- Result: Passphrase framing/control-character gap (`LEAD Q44-G-0105-02`) and unvalidated `frontend_domain` deserialization (`LEAD Q44-G-0105-03`).

## e. Command & option injection (Shell/C/Python)
- Checked all subprocess / qrexec invocations in chunk:
  - `_load_backup_profile` (`admin.py:2448`): calls `passphrase_vm.run_service_for_stdio("qubes.BackupPassphrase+" + profile_name)`. `profile_name` is constrained to `[a-zA-Z0-9-+_.]` without `/` by `AbstractQubesAPI.__init__` and `self.enforce("/" not in self.arg)`. `run_service` invokes `qrexec-client` via `create_subprocess_exec` (no shell).
  - `_load_backup_profile` (`admin.py:2495-2499`): passes `compression_filter` from dom0-owned YAML profile (`qubes.backup.Backup`). Not attacker-controlled.
  - No `shell=True`, `os.system`, `eval`, or `exec` anywhere in lines 1787-2657.
- Result: No command or option injection defects in this chunk.

## f. Policy, authorization & state machine
- Checked every `@qubes.api.method` decorator (`wants_arg`, `wants_payload`, `dest_adminvm`, `scope`, `read`/`write`/`execute`), policy inclusion via `generate-admin-policy`, `85-admin-backup-restore.policy`, and every `fire_event_for_permission` / `fire_event_for_filter` call:
  - `vm_remove` (`1788-1822`): `scope="global", write=True`, `fire_event_for_permission()`, `dom0` and `installed_by_rpm` guards, `startup_lock`, halted/in-use checks. Clean.
  - `deviceclass_list` (`1824-1878`): `scope="global", read=True`, `dest_adminvm=True`, `enforce_arg(["", "details"])`, `fire_event_for_filter`. Clean.
  - `vm_device_available` (`1880-1917`), `vm_device_list` (`1919-1972`), `vm_device_attached` (`1974-2034`): `scope="local", read=True`, `fire_event_for_filter`. Clean.
  - **Finding (`LEAD Q44-G-0105-01`)**: `backup_info` (`admin.py:2572-2588`) calls `domains = self.fire_event_for_filter(self.app.domains)` (handled by `AdminExtension.admin_vm_list` at `qubes/ext/admin.py:129`), but `_load_backup_profile` (`admin.py:2468-2499`) computes `vms_to_backup` from unfiltered `self.app.domains` and `Backup.get_backup_summary` (`qubes/backup.py:504-542`) emits all included VMs' names, types, disk sizes, and running/snapshot state without checking `filtered_domains` (which is only used for `"VMs not selected for backup:"` at `qubes/backup.py:567`). Additionally, `ext/admin.py:141` passes `"+" + arg` (the backup profile name) as the argument when evaluating `admin.vm.List`.
  - **Finding (`LEAD Q44-G-0105-03`)**: `load_device_info` (`admin.py:2083`), `vm_device_unassign` (`admin.py:2121`), and `vm_device_set_required` (`admin.py:2225`) resolve caller-controlled `backend_name` in `self.app.domains` via `VirtualDevice.from_qarg` outside `try/except KeyError` and before `fire_event_for_permission`; `vm_device_assign` (`admin.py:2053`) and `vm_device_attach` (`admin.py:2148`) also resolve caller-controlled `frontend_domain` in `self.app.domains` via `DeviceAssignment.deserialize` before `fire_event_for_permission` (creating VM-existence oracles across out-of-scope VMs). `vm_device_assign` also never validates or overrides `assignment.frontend_domain`, allowing a spoofed `frontend_domain` to be stored in `self.dest`'s in-memory `AssignedCollection`.
  - **Finding (`LEAD Q44-G-0105-04`, duplicate/retracted context noted)**: `vm_device_attach` (`admin.py:2148-2160`) passes caller-controlled `assignment.mode.value` from `untrusted_payload` to `fire_event_for_permission` without enforcing `AssignmentMode.MANUAL`, allowing `mode='auto-attach'` to skip `AdminExtension.on_device_attach`'s `devices_denied` check (`ext/admin.py:244`) while `DeviceCollection.attach` still attaches the device; and `vm_device_assign`/`vm_device_attach` perform no authorization check on `dev.backend_domain`. (Previously reported in `QubesOS/qubes-issues#11323`, closed as intended per `RETRACTED-19`, and followed up for limited GuiVM Salt policy in `ADV:92` / `QubesOS/qubes-issues#11423`.)
  - `vm_firewall_set` (`2351-2375`): reachable from untrusted `@tag:backup-restore-mgmt` onto `@tag:backup-restore-in-progress` (`85-admin-backup-restore.policy:19`); validates all lines via `Rule.from_api_string` before `fire_event_for_permission` and `save()`. Clean in `admin.py` (unbounded `call_later` timer accumulation on repeated saves and empty `dsthost=` belong to `qubes/firewall.py`, chunk Q44-G-0098).
  - `_send_stats_single` (`2608-2657`): applies `admin-permission:admin.vm.Stats` filter (`ext/admin.py:177-190`) to every domain name before `send_event`. Clean.

## g. Network & firewall
- Checked `vm_firewall_get` (`2334-2349`), `vm_firewall_set` (`2351-2375`), `vm_firewall_reload` (`2377-2388`):
  - No iptables/nftables rules, routing, conntrack, or interface matching exist in `admin.py`; `vm_firewall_set` delegates rule parsing/serialization to `qubes/firewall.py` and fires `firewall-changed`.
  - Verified `dest_adminvm=False` on all three firewall methods so dom0 cannot be targeted, and `Rule.from_api_string` strictly validates `action`, `proto`, `dsthost`/`dst4`/`dst6`/`dstname`, `dstports`, `icmptype`, `specialtarget`, `expire`, and `comment` before saving.
- Result: Clean in `admin.py:1787-2657`.

## h. Error paths & resource exhaustion
- Checked exception handling, partial state mutations, locks, and memory/CPU bounds:
  - **Finding (`LEAD Q44-G-0105-02`)**: `_load_backup_profile` (`admin.py:2448`) calls `await passphrase_vm.run_service_for_stdio("qubes.BackupPassphrase+" + profile_name)` -> `p.communicate()` (`qubes/vm/qubesvm.py:2349`) with no stdout/stderr size limit and no timeout, enabling a compromised `passphrase_vm` (domU) to OOM `qubesd` in dom0 or hang indefinitely. Furthermore, `backup_execute` (`admin.py:2532-2540`) awaits `_load_backup_profile` before checking or registering `self.app.api_admin_running_backups[self.arg]` and leaves `self.cancellable = False`, so a hang in `passphrase_vm` cannot be cancelled via `admin.backup.Cancel` or client disconnect and allows concurrent invocations to launch multiple `qubes.BackupPassphrase` calls.
  - Checked minor non-security error-path issues:
    - `vm_device_list` (`1945`) and `vm_device_attached` (`1999`): `self.arg.split("+", 1)` raises unhandled `ValueError` when `self.arg` has no `+` (caught by `QubesDaemonProtocol.respond`, aborts only the caller's connection).
    - `vm_device_set_required` (`2229`) and `vm_device_denied_*` (`2248, 2283, 2306`) and `vm_firewall_*` (`2346, 2374`): omit `hasattr(self.dest, "devices")` / `RemoteVM` guards (unhandled `AttributeError` on `RemoteVM`, aborts only caller connection).
    - `vm_firewall_set` (`2374-2375`): assigns `self.dest.firewall.rules = rules` before `self.dest.firewall.save()`; if `save()` raises `QubesException` on disk error, in-memory rules diverge from disk (dom0-local I/O error path only).
    - `vm_remove` (`1805-1822`): concurrent `Remove` calls serialize on `startup_lock`; second caller hits `KeyError` on `del self.app.domains[self.dest]` without corrupting state; `remove_from_disk()` errors are caught and logged before `self.app.save()`.
- Result: Cross-boundary dom0 resource exhaustion / uncancellable hang in `_load_backup_profile` + `backup_execute` (`LEAD Q44-G-0105-02`).

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `qubes-core-admin`, `admin.py`, `vm_remove`, `device`, `devices_denied`, `from_qarg`, `frontend_domain`, `firewall`, `backup.Info`, `backup_info`, `get_backup_summary`, `passphrase_vm`, `BackupPassphrase`, and `vm.Stats`.
- Confirmed prior related items:
  - `ADV:89-LOW-OPTIN-limited-gui-domain-sees-names-and-activity-of-other-qubes`: covered `admin.pool.volume.List` and r43 `admin.vm.Stats`, did **not** cover `admin.backup.Info` (`LEAD Q44-G-0105-01` is new).
  - `RETRACTED-19` (`QubesOS/qubes-issues#11323`) and `ADV:92` (`QubesOS/qubes-issues#11423`): covered `backend_domain` authorization in `admin.vm.device.*` and `devices_denied` bypass via `mode='auto-attach'` (`LEAD Q44-G-0105-04` is a documented duplicate/partially retracted issue). Did **not** cover the `from_qarg` `KeyError` VM-existence oracle or unvalidated/spoofable `frontend_domain` in `DeviceAssignment.deserialize` (`LEAD Q44-G-0105-03` is new).
  - `QubesOS/qubes-core-admin#1024`, `#1030`: covered `qubes/backup.py` cancellation hangs and `chown -R` in dom0 home; did **not** cover `passphrase_vm` unbounded `run_service_for_stdio` / pre-registration hang / passphrase validation in `_load_backup_profile` + `backup_execute` (`LEAD Q44-G-0105-02` is new).
  - `QubesOS/qubes-core-admin#1019`: merged fix allowing empty payload in `admin.vm.firewall.Set` (`wants_payload=None` already present at `admin.py:2354`).
  - `ADV:04`, `ADV:05`, `ADV:07`, `QubesOS/qubes-core-admin#999`, `#1000`, `#1015`, `#1036`: firewall persistence/expiry bugs in `qubes/firewall.py` and `qubes/vm/dispvm.py` (outside this chunk).
