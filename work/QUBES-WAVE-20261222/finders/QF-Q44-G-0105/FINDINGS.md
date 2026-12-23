# Security Audit Findings: Q44-G-0105

Target chunk: `qubes-core-admin/qubes/api/admin.py:1787-2657` (`r44`, 24 functions).

---

## LEAD Q44-G-0105-01 | qubes-core-admin/qubes/api/admin.py:2585 | `admin.backup.Info` ignores its `admin-permission` domain filter for all VMs included in the backup profile

- **Trust boundary & call chain**:
  - Boundary: Limited GuiVM or delegated read-only management qube (allowed `admin.backup.Info` via `admin-global-ro` or an explicit policy rule, with `admin.vm.List` restricted to its own managed VMs) -> `dom0` (`qubesd`).
  - Call chain:
    1. `qubes-core-admin/qubes/api/__init__.py:424` (`QubesDaemonProtocol.respond`) -> `qubes/api/__init__.py:307` (`AbstractQubesAPI.execute`)
    2. `qubes-core-admin/qubes/api/admin.py:2581` (`QubesAdminAPI.backup_info`)
    3. `qubes-core-admin/qubes/api/admin.py:2585` (`self.fire_event_for_filter(self.app.domains)`) -> `qubes-core-admin/qubes/ext/admin.py:127-146` (`AdminExtension.admin_vm_list`, hooked on `"admin-permission:admin.backup.Info"`)
    4. `qubes-core-admin/qubes/api/admin.py:2586` (`self._load_backup_profile(self.arg, skip_passphrase=True)`) -> `admin.py:2468-2501` (`qubes.backup.Backup.__init__`, `qubes/backup.py:384-395`)
    5. `qubes-core-admin/qubes/api/admin.py:2587` (`backup.get_backup_summary(filtered_domains=domains)`) -> `qubes-core-admin/qubes/backup.py:481-574`
- **Attacker control, vulnerable code, and root cause**:
  - The caller supplies `self.arg` (the backup profile name, e.g., `qubes-backup`).
  - Vulnerable code in `qubes-core-admin/qubes/api/admin.py:2581-2588`:
    ```python
    async def backup_info(self):
        self.enforce(
            "/" not in self.arg,
            reason="Backup profile ID must not contain forward slash character",
        )
        domains = self.fire_event_for_filter(self.app.domains)
        backup = await self._load_backup_profile(self.arg, skip_passphrase=True)
        summary = backup.get_backup_summary(filtered_domains=domains)
        return summary
    ```
  - And in `qubes-core-admin/qubes/api/admin.py:2468-2479`:
    ```python
        # handle include
        if include_vms is None:
            vms_to_backup = None
        else:
            vms_to_backup = set(
                vm
                for vm in self.app.domains
                if any(
                    qubes.utils.match_vm_name_with_special(vm, name)
                    for name in include_vms
                )
            )
    ```
  - And in `qubes-core-admin/qubes/backup.py:504-542, 566-573`:
    ```python
        files_to_backup = self._files_to_backup

        for qid, vm_info in files_to_backup.items():
            ...
            summary_line += fmt.format(vm_info.vm.name)
            ...
            summary_line += fmt.format(size_to_human(vm_size))
            if qid != 0 and vm_info.vm.is_running():
                ...
        ...
        vms_not_for_backup = [
            vm.name for vm in filtered_domains if vm not in self.vms_for_backup
        ]
    ```
  - `backup_info` explicitly computes `domains = self.fire_event_for_filter(self.app.domains)` so that `AdminExtension.admin_vm_list` (`ext/admin.py:129`) enforces per-VM `admin.vm.List` visibility. However, `_load_backup_profile` builds `vms_to_backup` (and when `include` is `None`, `Backup.__init__` builds `vms_list`) from the unfiltered `self.app.domains`, and `get_backup_summary` renders the entire `self._files_to_backup` table and `self.total_backup_bytes` without filtering against `filtered_domains`. Only the trailing `"VMs not selected for backup:"` section uses `filtered_domains`.
  - As a result, a caller permitted `admin.backup.Info` (e.g., via `admin-global-ro`) learns the exact name, VM type (`User home` / `Template VM` / `VM + Sys` / `VM`), disk usage, running status, and snapshot status of every out-of-scope VM selected by the backup profile (such as `vault`, templates, and `dom0`).
  - Secondary related defect in the same call chain (`qubes/ext/admin.py:141`): `admin_vm_list` checks `self.policy_allows(vm, "admin.vm.List", "+" + arg, dest_vm.name)`, forwarding the backup profile name (`arg`) as the argument to `admin.vm.List` instead of `"+"`, which causes policies written for `admin.vm.List +` (empty arg) to evaluate differently from `admin.vm.List *`.
- **Preconditions under Qubes OS defaults**:
  - Opt-in delegated admin or limited GuiVM configuration granting `admin.backup.Info` (included in `include/admin-global-ro` by `generate-admin-policy`, e.g., `admin-global-permissions: ro`) while restricting `admin.vm.List` to a subset of VMs, AND at least one backup profile present in `/etc/qubes/backup/*.conf`. Not reachable by an ordinary unprivileged AppVM under default deny policies.
- **Decisive verification observation**:
  - Configure a caller VM with policy allowing `admin.backup.Info` on `dom0` and `admin.vm.List` only on `work` (denying `vault`), and a backup profile in `/etc/qubes/backup/test.conf` with `include: null` (or listing `vault`). Invoke `admin.backup.Info+test` targeting `dom0` from the caller VM. Before fix: the returned summary table includes `vault`'s name, type, disk size, and running status (and `dom0` if included) despite `admin.vm.List` denying `vault`. After fix: out-of-scope VMs are absent from both the backup table and total size calculation.
- **Duplicate check**:
  - **New**. Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`. `ADV:89-LOW-OPTIN-limited-gui-domain-sees-names-and-activity-of-other-qubes` audited `admin-global-permissions: ro` and found `admin.pool.volume.List` and r43 `admin.vm.Stats`, but did not report `admin.backup.Info`. No upstream issue or PR covers this leak.
- **Presence in `r43`**:
  - **Yes**, identical vulnerable logic exists in `r43/qubes-core-admin/qubes/api/admin.py:1928-1962, 2033-2050` and `r43/qubes-core-admin/qubes/backup.py`.
- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-admin/qubes/api/admin.py:QubesAdminAPI.backup_info` top hits: `QubesAdminAPI._load_backup_profile` (`admin.py:2390`), `QubesAdminAPI.backup_execute` (`admin.py:2510`, `admin-global-rwx`), `Backup.get_backup_summary` (`backup.py:481`, sole implementation of the unfiltered loop), `QubesAdminAPI.backup_cancel` (`admin.py:2548`), `QubesAdminAPI.backup_dom0_home_size` (`admin.py:2590`), `QubesAdminAPI.pool_info` (`admin.py:912`).
  - `qubesidx.py query --tree r44 "fire_event_for_filter domains summary list unfiltered leak"` top hits: `AbstractQubesAPI.fire_event_for_filter` (`api/__init__.py:329`), `QubesAdminAPI.events` (`admin.py:1349`), `AdminExtension.admin_events` (`ext/admin.py:148`, properly filters events), `QubesMgmtEventsDispatcher.vm_handler` (`admin.py:70`). Grep for `get_backup_summary` confirms `admin.py:2587` is its only caller.
- **Confidence**: `high` — the code explicitly invokes `fire_event_for_filter` and registers an `admin-permission:admin.backup.Info` handler specifically to hide unauthorized domains, yet completely bypasses that filter for every VM included in the backup profile.

---

## LEAD Q44-G-0105-02 | qubes-core-admin/qubes/api/admin.py:2448 | Unbounded `passphrase_vm` qrexec read, uncancellable pre-registration await, and missing passphrase validation in backup execution

- **Trust boundary & call chain**:
  - Boundary: Compromised `passphrase_vm` (domU, e.g., a VaultVM configured in `/etc/qubes/backup/<profile>.conf`) -> `dom0` (`qubesd`).
  - Call chain:
    1. `dom0` (or permitted backup caller) invokes `admin.backup.Execute+<profile>` -> `qubes-core-admin/qubes/api/admin.py:2510` (`QubesAdminAPI.backup_execute`)
    2. `qubes-core-admin/qubes/api/admin.py:2532` (`await self._load_backup_profile(self.arg)`)
    3. `qubes-core-admin/qubes/api/admin.py:2448` (`await passphrase_vm.run_service_for_stdio("qubes.BackupPassphrase+" + profile_name)`) -> `qubes-core-admin/qubes/vm/qubesvm.py:2327-2356` (`p.communicate()`)
    4. `qubes-core-admin/qubes/api/admin.py:2451-2455` (`passphrase = passphrase.strip(); self.enforce(b"\n" not in passphrase, ...)`) -> `qubes-core-admin/qubes/backup.py:199-234` (`launch_scrypt` writing to canonical-mode PTY)
- **Attacker control, vulnerable code, and root cause**:
  - When a backup profile specifies `passphrase_vm`, the untrusted domU controls the stdout, stderr, exit status, and completion timing of `qubes.BackupPassphrase+<profile_name>`.
  - Vulnerable code in `qubes-core-admin/qubes/api/admin.py:2447-2455`:
    ```python
            try:
                passphrase, _ = await passphrase_vm.run_service_for_stdio(
                    "qubes.BackupPassphrase+" + profile_name
                )
                # make it foolproof against "echo passphrase" implementation
                passphrase = passphrase.strip()
                self.enforce(
                    b"\n" not in passphrase,
                    reason="Passphrase must not contain newline character",
                )
    ```
  - And in `qubes-core-admin/qubes/api/admin.py:2532-2546`:
    ```python
        backup = await self._load_backup_profile(self.arg)
        backup.progress_callback = functools.partial(
            self._backup_progress_callback, self.arg
        )

        # forbid running the same backup operation twice at the time
        if self.arg in self.app.api_admin_running_backups:
            raise qubes.exc.BackupAlreadyRunningError()

        backup_task = asyncio.ensure_future(backup.backup_do())
        self.app.api_admin_running_backups[self.arg] = backup_task
    ```
  - Three compounding defects occur at this `domU -> dom0` boundary:
    1. **Unbounded dom0 memory exhaustion (OOM DoS)**: `run_service_for_stdio` (`qubes/vm/qubesvm.py:2349`) calls `await p.communicate(input=b"")` with no byte limit on stdout or stderr and no timeout. A compromised `passphrase_vm` streaming data on stdout or stderr grows `qubesd`'s heap without bound until dom0 OOM-kills `qubesd` or other dom0 processes.
    2. **Uncancellable hang & missing lock/registration during await**: `backup_execute` awaits `_load_backup_profile(self.arg)` *before* checking or populating `self.app.api_admin_running_backups[self.arg]`, and leaves `self.cancellable = False`. If `passphrase_vm` holds stdout open without exiting, the `admin.backup.Execute` coroutine and `qrexec-client` subprocess hang indefinitely, `admin.backup.Cancel+<profile>` fails with `"Backup operation not running"`, client disconnect does not cancel the coroutine, and concurrent calls can spawn additional hung `qubes.BackupPassphrase` executions even while a backup for that profile is already running.
    3. **Missing passphrase content/length validation before canonical PTY write**: Only `b"\n" not in passphrase` is enforced. Empty output (`b""` or whitespace-only -> `b""`) is accepted silently (because `backup.py:827` checks only `self.passphrase is None`), encrypting the backup with an empty passphrase if the `qubes.BackupPassphrase` script fails open with exit 0; TTY control bytes (`\r`, `\x03`, `\x04`, `\x15`, `\x7f`) are not rejected before `launch_scrypt` writes to a canonical-mode Linux PTY (`ICRNL`/`ISIG`/`ICANON` active); and passphrases >4095 bytes are silently truncated by the Linux `n_tty` canonical line buffer.
- **Preconditions under Qubes OS defaults**:
  - Requires a backup profile in `/etc/qubes/backup/<profile>.conf` configured with `passphrase_vm:` (an official documented Qubes feature for scripted/headless backups; not configured by default on a fresh install) and either a compromised `passphrase_vm` (for dom0 OOM/hang) or a misbehaving `qubes.BackupPassphrase` handler (for empty-passphrase or control-char/truncation failure).
- **Decisive verification observation**:
  - Configure `/etc/qubes/backup/test.conf` with `passphrase_vm: test-vault`.
    1. Hang check: have `qubes.BackupPassphrase+test` sleep indefinitely; start `admin.backup.Execute+test` and then call `admin.backup.Cancel+test`. Before fix: `Cancel` fails with `QubesException("Backup operation not running")` and the execute coroutine/subprocess remains wedged even after client disconnect.
    2. Memory cap check: have `qubes.BackupPassphrase+test` stream >100 MiB without EOF; observe `qubesd` RSS growing unboundedly before fix vs bounded read error (e.g., rejecting >4 KiB) after fix.
    3. Empty passphrase check: have `qubes.BackupPassphrase+test` output empty string and exit 0; before fix `_load_backup_profile` returns a `Backup` with `passphrase=b""` and `backup_do()` encrypts with `""` instead of raising an error.
- **Duplicate check**:
  - **New**. Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`. Existing backup PRs `#1024` (cancellation hang inside `backup.py`) and `#1030` (`chown -R` in `backup.py`) do not address `_load_backup_profile`'s `passphrase_vm` handling or `backup_execute`'s pre-registration await.
- **Presence in `r43`**:
  - **Yes**, identical vulnerable code in `r43/qubes-core-admin/qubes/api/admin.py:1901-1921, 1994-2010`.
- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-admin/qubes/api/admin.py:QubesAdminAPI._load_backup_profile` and `qubesidx.py query --tree r44 "run_service_for_stdio communicate passphrase unbounded memory timeout"` plus repo-wide grep for `run_service_for_stdio` show the underlying unbounded `p.communicate()` in `qubes/vm/qubesvm.py:2327` (`QubesVM.run_service_for_stdio`) is shared by multiple dom0 callers (`qubes/ext/pci.py:516`, `qubes/ext/audio.py:109`, `qubes/storage/__init__.py:714`, `qubes/vm/dispvm.py:664`, `qubes/vm/qubesvm.py:2155,2213`, `qubes/vm/mix/net.py:391`, `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:714,752`, `qubes-gui-daemon/qubesguidaemon/mic.py:148,183`, `qubes-desktop-linux-common/qubesappmenusext/__init__.py:74,100`). Adding a size limit/timeout at the `run_service_for_stdio` helper or bounding reads in `_load_backup_profile` mitigates the OOM across callers, while the uncancellable pre-registration await and PTY passphrase validation gaps are specific to `admin.py:2447-2455, 2532-2540` and `qubes/backup.py:199-234`.
- **Confidence**: `medium` — clean `domU -> dom0` OOM and uncancellable hang mechanism verified directly in source (and Linux PTY truncation confirmed), gated on opt-in use of `passphrase_vm` in a backup profile.

---

## LEAD Q44-G-0105-03 | qubes-core-admin/qubes/api/admin.py:2083 | Pre-permission `app.domains` lookups in device APIs expose VM-existence oracles and accept unvalidated spoofed `frontend_domain`

- **Trust boundary & call chain**:
  - Boundary: Delegated management qube or limited GuiVM granted `admin.vm.device.<cls>.{Assign,Unassign,Attach,Detach,Set.assignment}` on at least one managed VM (e.g., `@tag:guivm-*`) but denied visibility into other VMs (`vault`, etc.) -> `dom0` (`qubesd`).
  - Call chains:
    1. **Backend-domain `KeyError` oracle**: `vm_device_assign` (`admin.py:2051`) / `vm_device_attach` (`admin.py:2147`) / `vm_device_detach` (`admin.py:2179`) -> `load_device_info` (`admin.py:2083`), plus directly `vm_device_unassign` (`admin.py:2121`) and `vm_device_set_required` (`admin.py:2225`) -> `VirtualDevice.from_qarg(self.arg, devclass, self.app.domains)` (`qubes/device_protocol.py:589, 639`).
    2. **Payload `frontend_domain` oracle & in-memory spoofing**: `vm_device_assign` (`admin.py:2053`) / `vm_device_attach` (`admin.py:2148`) -> `DeviceAssignment.deserialize(untrusted_payload, expected_device=dev)` (`qubes/device_protocol.py:1519-1559`) -> `DeviceAssignment.frontend_domain.setter` (`qubes/device_protocol.py:1445-1454`, indexing `self.backend_domain.app.domains[frontend_domain]`).
- **Attacker control, vulnerable code, and root cause**:
  - The caller controls `self.arg` (`<backend_name>+<port_id>+<device_id>`) and, for `Assign`/`Attach`, `untrusted_payload` (including arbitrary `frontend_domain='<vm_name>'`).
  - Vulnerable code in `qubes-core-admin/qubes/api/admin.py:2070-2102`:
    ```python
    def load_device_info(
        self, devclass, check_qarg: bool = False
    ) -> VirtualDevice:
        # qrexec already verified that no strange characters are in self.arg
        _dev = VirtualDevice.from_qarg(self.arg, devclass, self.app.domains)
        if _dev.port_id == "*" or _dev.device_id == "*":
            return _dev
        # load all info, may raise KeyError, either on domain or port_id
        try:
            dev = self.app.domains[_dev.backend_domain].devices[devclass][
                _dev.port_id
            ]
            ...
        except KeyError:
            return _dev
    ```
  - Same unguarded lookup before `fire_event_for_permission` in `vm_device_unassign` (`admin.py:2121-2124`) and `vm_device_set_required` (`admin.py:2225-2227`):
    ```python
        dev = VirtualDevice.from_qarg(self.arg, devclass, self.app.domains)
        assignment = DeviceAssignment(dev)

        self.fire_event_for_permission(device=dev)
    ```
  - And in `vm_device_assign` (`admin.py:2051-2067`):
    ```python
        dev = self.load_device_info(devclass, check_qarg=True)

        assignment = qubes.device_protocol.DeviceAssignment.deserialize(
            untrusted_payload, expected_device=dev
        )

        self.fire_event_for_permission(
            device=dev,
            mode=assignment.mode,
            options=assignment.options,
        )

        if not hasattr(self.dest, "devices"):
            raise qubes.exc.QubesException("This qube doesn't support devices")

        await self.dest.devices[devclass].assign(assignment)
        self.app.save()
    ```
  - Look at the comment on `admin.py:2086`: `# load all info, may raise KeyError, either on domain or port_id` — `from_qarg` at line 2083 already indexes `self.app.domains[backend_name]` *outside* the `try ... except KeyError:` block (and *before* `fire_event_for_permission`).
    1. When `backend_name` does not exist in `self.app.domains`, `KeyError` escapes to `QubesDaemonProtocol.respond`'s generic `except Exception:` (`api/__init__.py:471`), which logs a traceback and calls `self.transport.abort()` (sending no `0x32` error frame). When `backend_name` *does* exist, execution continues and returns a structured `0x32` exception (`DeviceNotAssigned`, `QubesValueError`, `ProtocolError`, `QubesVMNotRunningError`, etc.) — distinguishing existing from non-existing out-of-scope VMs.
    2. In `vm_device_assign` and `vm_device_attach`, passing `frontend_domain='<probe>'` in `untrusted_payload` causes `DeviceAssignment.frontend_domain.setter` (`device_protocol.py:1451`) to look up `self.backend_domain.app.domains['<probe>']` before `fire_event_for_permission`: a nonexistent VM raises `ProtocolError("'<probe>'")` whereas an existing VM proceeds past deserialization to a different error or succeeds.
    3. In `vm_device_assign`, `assignment.frontend_domain` is never checked to equal `self.dest` (nor overwritten to `self.dest`), and `DeviceCollection.assign` (`qubes/devices.py:261-296`) stores `assignment` directly in `self._set` without fixing `frontend_domain`. Thus, a caller can store a `DeviceAssignment` on `self.dest` whose in-memory `frontend_domain` points to `dom0` or `vault`, corrupting `admin.vm.device.<cls>.Assigned` responses (which serialize `frontend_domain='vault'`) and `assignment.attached` (`device_protocol.py:1464`) until `qubesd` reloads `qubes.xml`.
- **Preconditions under Qubes OS defaults**:
  - Opt-in delegated admin or limited GuiVM policy granting at least one of `admin.vm.device.<cls>.{Assign,Unassign,Attach,Detach,Set.assignment}` targeting at least one managed VM (not granted to ordinary AppVMs under default policies).
- **Decisive verification observation**:
  - From a caller VM allowed only `admin.vm.device.block.Unassign` (or `Attach`/`Assign`/`Detach`/`Set.assignment`) on a single managed VM `work` (and denied `admin.vm.List` on `vault`):
    1. Call `admin.vm.device.block.Unassign+vault+xvda+_` vs `admin.vm.device.block.Unassign+no-such-vm+xvda+_` targeting `work`. Before fix: `vault` returns `0x32 DeviceNotAssigned`, while `no-such-vm` aborts the connection with empty output (and logs an unhandled `KeyError` in `qubesd`).
    2. Call `admin.vm.device.block.Attach+work+xvda+_` targeting halted `work` with payload `frontend_domain='vault'` vs `frontend_domain='no-such-vm'`. Before fix: `no-such-vm` returns `ProtocolError("'no-such-vm'")`, while `vault` returns `QubesVMNotRunningError` (or `ProtocolError` about unknown device if running).
    3. Call `admin.vm.device.block.Assign+work+xvda+_` targeting `work` with payload `mode='auto-attach' frontend_domain='dom0'`, then query `admin.vm.device.block.Assigned` on `work`: before fix, the returned assignment carries `frontend_domain='dom0'` instead of `'work'`.
- **Duplicate check**:
  - **New**. Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`. Neither `ADV:89`, `ADV:92`, nor `RETRACTED-19` (`#11323`) reports the `from_qarg` `KeyError` oracle, the `frontend_domain` lookup oracle, or the unvalidated/spoofed `frontend_domain` persisted in `AssignedCollection`.
- **Presence in `r43`**:
  - **Yes**, identical code exists in `r43/qubes-core-admin/qubes/api/admin.py:1562-1730`.
- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-admin/qubes/api/admin.py:QubesAdminAPI.load_device_info` (`VirtualDevice.from_qarg`, `VirtualDevice.from_str`, `DeviceCollection.__getitem__`, `DeviceInfo.deserialize`, `DeviceAssignment.device`) and `qubesidx.py query --tree r44 "from_qarg app.domains KeyError before fire_event_for_permission"` plus repo-wide grep for `from_qarg` confirm all three `VirtualDevice.from_qarg(..., self.app.domains)` calls in `r44` are inside this chunk (`admin.py:2083, 2121, 2225`), and `DeviceAssignment.deserialize` is called only by `vm_device_assign` (`2053`) and `vm_device_attach` (`2148`).
- **Confidence**: `medium` — directly verified in code; impact is a low-severity cross-scope VM-name existence oracle plus in-memory `frontend_domain` metadata corruption requiring opt-in single-VM device API access.

---

## LEAD Q44-G-0105-04 | qubes-core-admin/qubes/api/admin.py:2148 | `vm_device_attach` accepts caller-controlled `mode` bypassing `devices_denied`, and `Assign`/`Attach` lack `backend_domain` authorization *(already reported / partially retracted)*

- **Trust boundary & call chain**:
  - Boundary: Caller allowed `admin.vm.device.<cls>.Attach` or `.Assign` on a managed VM (e.g., opt-in limited GuiVM granted `admin-local-rwx` on `@tag:guivm-*`) -> `dom0` / out-of-scope backend VM (`qubesd`).
  - Call chain:
    1. `qubes-core-admin/qubes/api/admin.py:2146-2160` (`QubesAdminAPI.vm_device_attach`) -> `DeviceAssignment.deserialize` (`device_protocol.py:1519`) -> `self.fire_event_for_permission(device=dev, mode=assignment.mode.value, options=assignment.options)` -> `qubes-core-admin/qubes/ext/admin.py:236-265` (`AdminExtension.on_device_attach`) -> `qubes-core-admin/qubes/devices.py:188-248` (`DeviceCollection.attach`).
    2. `qubes-core-admin/qubes/api/admin.py:2050-2067` (`QubesAdminAPI.vm_device_assign`) -> `qubes-core-admin/qubes/devices.py:261-296` (`DeviceCollection.assign`).
- **Attacker control, vulnerable code, and root cause**:
  - Vulnerable code in `qubes-core-admin/qubes/api/admin.py:2146-2160`:
    ```python
    async def vm_device_attach(self, endpoint, untrusted_payload):
        devclass = endpoint
        dev = self.load_device_info(devclass, check_qarg=True)
        assignment = DeviceAssignment.deserialize(
            untrusted_payload, expected_device=dev
        )

        self.fire_event_for_permission(
            device=dev, mode=assignment.mode.value, options=assignment.options
        )

        if not hasattr(self.dest, "devices"):
            raise qubes.exc.QubesException("This qube doesn't support devices")

        await self.dest.devices[devclass].attach(assignment)
    ```
  - Two behaviors are present in the current `r44` code:
    1. `vm_device_attach` does not enforce `assignment.mode == AssignmentMode.MANUAL`. Passing `mode='auto-attach'` (or `'ask-to-attach'`/`'required'`) in `untrusted_payload` causes `AdminExtension.on_device_attach` (`ext/admin.py:244`: `if mode != "manual": return`) to return early without checking `dest.devices_denied`, and `DeviceCollection.attach` (`devices.py:188-248`) never verifies `assignment.mode == AssignmentMode.MANUAL`, attaching a device with a denied interface. Likewise, `vm_device_assign` and auto-attachment (`ext/utils.py`) never check `devices_denied`.
    2. Neither `vm_device_assign` nor `vm_device_attach` verifies that `self.src` is authorized to access `dev.backend_domain`, so a caller granted `admin-local-rwx` on `@tag:guivm-*` can assign or attach `dom0` PCI devices or another qube's block/USB devices to a managed VM.
- **Preconditions under Qubes OS defaults**:
  - Opt-in limited GuiVM or delegated management VM policy granting `admin.vm.device.<cls>.Attach`/`.Assign` with wildcard argument (`*`) on managed VMs.
- **Decisive verification observation**:
  - Set `dest.devices_denied = "u03****"` on a running VM and invoke `admin.vm.device.usb.Attach+<usbvm>+<port>+<devid>` on a USB HID device with payload `b"mode='auto-attach'"` vs empty payload: empty payload is rejected with `PermissionDenied("Device exposes a banned interface: ...")`, whereas `mode='auto-attach'` skips the check and proceeds to `attach()`.
- **Duplicate check**:
  - **Already reported / partially retracted**.
    - `QubesOS/qubes-issues#11323` and `tracker/advisories/retracted/RETRACTED-19-HIGH-OPTIN-sys-gui-device-backend-domain-check.md`: closed by `@marmarek` on 2 Dec 2026 as intended behavior (explaining that `devices_denied` is a UI guardrail against accidental manual attachment rather than an API security boundary, and that a restricted GuiVM should not be granted device-change permissions in policy).
    - `QubesOS/qubes-issues#11423` and `tracker/advisories/02-outside-threat-model-worth-fixing/92-LOW-OPTIN-limited-gui-domain-can-assign-dom0-pci-devices.md`: active low-priority opt-in follow-up tracking the Salt formula granting `admin-local-rwx` (including device assign/attach) even when `admin-global-permissions` is omitted or `ro`.
- **Presence in `r43`**:
  - **Yes**, identical code in `r43/qubes-core-admin/qubes/api/admin.py:1562-1580, 1653-1668`.
- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-admin/qubes/api/admin.py:QubesAdminAPI.vm_device_attach` and `qubesidx.py query --tree r44 "DeviceAssignment deserialize mode manual devices_denied attach assign"` highlight `DeviceCollection.attach` (`qubes/devices.py:188`), `DeviceCollection.assign` (`qubes/devices.py:261`), `USBDeviceExtension.attach_and_notify` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:576`), and `DeviceAssignment._deserialize` (`qubes/device_protocol.py:1533`).
- **Confidence**: `low` — both code behaviors are real and present on `r44`/`r43`, but `#11323` was explicitly closed by the Qubes maintainer as intended for `devices_denied` and `#11423` (`ADV:92`) already tracks the opt-in limited-GuiVM policy exposure.
