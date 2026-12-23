# Security Findings: Chunk Q44-G-0104

Target chunk: `qubes-core-admin/qubes/api/admin.py:893-1786` (`r44`, class `G`).

---

## LEAD Q44-G-0104-01 | qubes-core-admin/qubes/api/admin.py:1349 | QubesAdminAPI.events serializes device-added:block without exception isolation, allowing any guest to trigger RecursionError in dom0 qubesd via a self-parent BlockDevice QubesDB cycle

- **Trust boundary & call chain**:
  - Boundary: `guest -> dom0` (any running unprivileged AppVM, DispVM, or TemplateVM -> dom0 `qubesd`, dom0 `admin.Events` subscribers, `qvm-block`, `qui-devices`).
  - Call chain:
    1. By default in dom0, `qvm-start-daemon` and `qui-*` widgets maintain persistent `admin.Events` connections handled by `QubesAdminAPI.events` (`qubes-core-admin/qubes/api/admin.py:1349-1393`), which attaches `QubesMgmtEventsDispatcher.vm_handler` (`admin.py:70-86`) to every VM via `vm.add_handler("*", dispatcher.vm_handler)` (`admin.py:1371`) and `on_domain_add` (`admin.py:95-97`).
    2. Every VM watches `/qubes-block-devices` in its `untrusted_qdb` via `BlockDeviceExtension.on_domain_init_load` (`qubes-core-admin/qubes/ext/block.py:340`).
    3. Guest writes `/qubes-block-devices/<dev>/parent` = `<dev>` and triggers `/qubes-block-devices` in QubesDB -> `BaseVM._qdb_watch_reader` (`qubes-core-admin/qubes/vm/__init__.py:650-669`) fires `domain-qdb-change:/qubes-block-devices` -> `BlockDeviceExtension.on_qdb_change` (`qubes/ext/block.py:357-365`) -> `qubes.ext.utils.device_list_change` (`qubes-core-admin/qubes/ext/utils.py:65-69`) fires `vm.fire_event("device-added:block", device=BlockDevice(...))`.
    4. `Emitter._get_sync_effects` (`qubes-core-admin/qubes/events.py:144-152`) invokes `QubesMgmtEventsDispatcher.vm_handler` (`admin.py:70-86`), which calls `self.send_event(subject, event, **kwargs)` (`qubes-core-admin/qubes/api/__init__.py:563-577`) with no `try/except`.
    5. `send_event` evaluates `f"{k}\0{v}\0"` (`qubes/api/__init__.py:573`) -> `VirtualDevice.__str__` (`qubes-core-admin/qubes/device_protocol.py:585-586`) -> `BlockDevice.device_id` (`qubes/ext/block.py:271-287`) -> `self.parent_device` (`block.py:205-240`) -> `p.backend_domain.devices["block"][p.port_id].device_id` -> unbounded recursion (`RecursionError`).

- **Attacker control, vulnerable code, and impact**:
  - Any running guest has full read/write control over its own QubesDB (`untrusted_qdb`), including `/qubes-block-devices/<port_id>/parent` and `/qubes-block-devices`.
  - Vulnerable code in chunk (`qubes-core-admin/qubes/api/admin.py:1365-1373`):
    ```python
        dispatcher = QubesMgmtEventsDispatcher(event_filters, self.send_event)
        if self.dest.name == "dom0":
            self.app.add_handler("*", dispatcher.app_handler)
            self.app.add_handler("domain-add", dispatcher.on_domain_add)
            self.app.add_handler("domain-delete", dispatcher.on_domain_delete)
            for vm in self.app.domains:
                vm.add_handler("*", dispatcher.vm_handler)
        else:
            self.dest.add_handler("*", dispatcher.vm_handler)
    ```
  - Event serialization in `QubesDaemonProtocol.send_event` (`qubes-core-admin/qubes/api/__init__.py:572-575`):
    ```python
        data += event.encode("ascii") + b"\0"
        data += "".join(f"{k}\0{v}\0" for k, v in kwargs.items()).encode(
            "ascii"
        )
    ```
  - Unbounded recursion in `BlockDevice.device_id` (`qubes-core-admin/qubes/ext/block.py:271-287`):
    ```python
    def device_id(self) -> str:
        """
        Get identification of a device not related to port.
        """
        parent_identity = ""
        p = self.parent_device
        if p is not None and p.backend_domain:
            p_info = p.backend_domain.devices[p.devclass][p.port_id]
            parent_identity = p_info.device_id
            if p.devclass == "usb":
                parent_identity = f"{parent_identity}"
        if self._interface_num:
            # device interface number (not partition)
            self_id = self._interface_num
        else:
            self_id = str(self._get_possible_partition_number())
        return f"{parent_identity}:{self_id}"
    ```
  - What goes wrong: With zero dom0 interaction, writing a self-parent (or cyclic 2-node) `/qubes-block-devices/<dev>/parent` entry triggers an immediate `RecursionError` inside dom0 `qubesd` via the active `admin.Events` subscription. Because neither `QubesMgmtEventsDispatcher.vm_handler` nor `Emitter._get_sync_effects` catches serialization errors, `fire_event("device-added:block")` aborts before remaining `admin.Events` clients and handlers run, and `device_list_change` aborts before updating `ext.devices_cache[vm.name] = current_devices` (`qubes/ext/utils.py:81`). Repeated QDB writes repeatedly burn CPU/stack in dom0 `qubesd` and break block device event tracking and `admin.vm.device.block.Available` / `qvm-block` / `qui-devices` enumeration for the affected VM.

- **Preconditions & unverified assumptions**:
  - Preconditions under Qubes OS defaults: none beyond running any ordinary unprivileged qube (dom0 always runs `qvm-start-daemon` / `qui-*` subscribed to `admin.Events`, and `BlockDeviceExtension` watches `/qubes-block-devices` on every running VM).
  - Unverified assumption: live runtime behavior under `qubesd` was not executed (source review only); whether `asyncio`'s `add_reader` exception handler keeps `qubesd` alive after `RecursionError` vs tearing down the QDB watch reader has not been observed on a live host.

- **Decisive observation for verification**:
  - In a throwaway AppVM on Qubes OS with dom0 `admin.Events` active, write a `/qubes-block-devices/<dev>/parent` entry pointing to `<dev>` and touch `/qubes-block-devices`. Observe dom0 `qubesd` journal logging `RecursionError: maximum recursion depth exceeded` in `BlockDevice.device_id` via `QubesDaemonProtocol.send_event` -> `QubesMgmtEventsDispatcher.vm_handler`, confirm `device-added:block` is dropped before `devices_cache` updates, and confirm `qvm-block ls` / `admin.vm.device.block.Available` fails on that VM until patched.

- **Duplicate check**:
  - **NEW** for `qubes-core-admin` (`QubesAdminAPI.events` + `BlockDevice.device_id`). Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: no issue, PR, or advisory covers `BlockDevice` self-parent `RecursionError` or `admin.Events` `device-added:block` serialization crashes. (Advisory 33 fixed an analogous `WebcamDevice` self-parent `RecursionError` only in `qubes-video-companion`.)

- **Other tree (`r43`) status**:
  - **YES, vulnerable in `r43`**: identical code at `r43/qubes-core-admin/qubes/api/admin.py:68-86,1038-1075`, `r43/qubes-core-admin/qubes/ext/block.py:266-282`, and `r43/qubes-core-admin/qubes/ext/utils.py:65-81`.

- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-admin/qubes/api/admin.py:QubesAdminAPI.events` and `qubesidx.py similar r44:qubes-core-admin/qubes/ext/block.py:BlockDevice.device_id`, plus `qubesidx.py query --tree r44 "event dispatcher send_event untrusted kwargs serialize recursion or oversized event"`.
  - Checked hits:
    - `qubes-core-admin/qubes/ext/pci.py:PCIDevice.device_id` (295-313): clean (reads dom0 sysfs/udev, does not recurse on `parent_device`).
    - `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:USBDevice.device_id` (393-408): clean against recursion (`parent_device` always returns `None` at line 243).
    - `qubes-gui-daemon/qubesguidaemon/mic.py:MicDevice.device_id` (49-54): clean (returns constant `"dom0:mic::m000000"`).
    - `qubes-core-admin/qubes/api/admin.py:QubesMgmtEventsDispatcher.app_handler` (89-94): also calls `self.send_event` without exception isolation, though app-level events do not serialize untrusted guest `BlockDevice` objects.

- **Confidence**: `high` — every link in the call chain from guest `untrusted_qdb` through `BlockDeviceExtension.on_qdb_change`, `device_list_change`, `QubesAdminAPI.events`, `QubesDaemonProtocol.send_event`, and `BlockDevice.device_id` was read and verified verbatim in both `r44` and `r43`.

---

## LEAD Q44-G-0104-02 | qubes-core-admin/qubes/api/admin.py:1349 | QubesAdminAPI.events forwards unfiltered features-request events, letting any guest kill dom0 qvm-start-daemon and qui-* widgets via LimitOverrunError

- **Trust boundary & call chain**:
  - Boundary: `guest -> dom0` (any running unprivileged AppVM/DispVM/TemplateVM -> dom0 `qvm-start-daemon` and `qui-*` event-stream daemons).
  - Call chain:
    1. Default policy `qubes-core-admin/qubes-rpc-policy/90-default.policy:24` allows `qubes.FeaturesRequest * @anyvm dom0 allow`.
    2. `QubesMiscAPI.qubes_features_request` (`qubes-core-admin/qubes/api/misc.py:42-80`) reads all `/features-request/*` keys from `self.src.untrusted_qdb` (each value up to 3072 bytes) with no key-count cap, and fires `await self.src.fire_event_async("features-request", untrusted_features=untrusted_features)` (`misc.py:77-79`).
    3. `QubesAdminAPI.events` (`qubes-core-admin/qubes/api/admin.py:1349-1393`) attached `QubesMgmtEventsDispatcher.vm_handler` (`admin.py:70-86`) to every VM (`admin.py:1371`).
    4. `vm_handler` does not exclude `features-request`, so `QubesDaemonProtocol.send_event` (`qubes/api/__init__.py:563-577`) serializes the entire `untrusted_features` dict as a single NUL-terminated value field (>64 KiB) to every dom0 `admin.Events` subscriber.
    5. `qubesadmin.events.EventsDispatcher._listen_for_events` reads each field with `await reader.readuntil(b'\0')` using `asyncio.StreamReader`'s default 64 KiB buffer limit and does not catch `asyncio.LimitOverrunError`, crashing `qvm-start-daemon` and `qui-*` tray widgets.

- **Attacker control, vulnerable code, and impact**:
  - Any unprivileged guest controls all `/features-request/*` keys and values in its QubesDB (up to 3072 ASCII safe-set bytes per key, unbounded number of keys) and can invoke `qubes.FeaturesRequest` freely.
  - Vulnerable code in chunk (`qubes-core-admin/qubes/api/admin.py:1365-1373`, wiring `QubesMgmtEventsDispatcher.vm_handler` at `admin.py:70-86`):
    ```python
        dispatcher = QubesMgmtEventsDispatcher(event_filters, self.send_event)
        if self.dest.name == "dom0":
            self.app.add_handler("*", dispatcher.app_handler)
            self.app.add_handler("domain-add", dispatcher.on_domain_add)
            self.app.add_handler("domain-delete", dispatcher.on_domain_delete)
            for vm in self.app.domains:
                vm.add_handler("*", dispatcher.vm_handler)
    ```
    And `QubesMgmtEventsDispatcher.vm_handler` (`admin.py:70-86`):
    ```python
    def vm_handler(self, subject, event, **kwargs):
        # do not send internal events
        if event.startswith("admin-permission:"):
            return
        if event.startswith("device-get:"):
            return
        if event.startswith("device-list:"):
            return
        if event.startswith("device-list-attached:"):
            return
        if event in ("domain-is-fully-usable",):
            return

        if not list(
            qubes.api.apply_filters([(subject, event, kwargs)], self.filters)
        ):
            return
        self.send_event(subject, event, **kwargs)
    ```
  - What goes wrong: One `qubes.FeaturesRequest` with ~24 keys of 3000 bytes produces a >72 KiB `untrusted_features` kwarg in the forwarded `admin.Events` frame, killing dom0's `qvm-start-daemon` (so subsequent qubes fail to start GUI/audio daemons) and `qui-*` widgets (persistent cross-boundary DoS until manual restart/reboot).

- **Preconditions & unverified assumptions**:
  - Preconditions under Qubes OS defaults: none; `qubes.FeaturesRequest` is allowed for `@anyvm` by default and `qvm-start-daemon` subscribes to `admin.Events` in dom0.
  - Unverified assumption: none beyond source verification (live reproduction is already documented in the tracker proof for PR #1022).

- **Decisive observation for verification**:
  - Populate ~24 entries of 3000 bytes under `/features-request/` in an unprivileged qube and call `qubes.FeaturesRequest` to `dom0`; observe dom0 `qvm-start-daemon` and an `admin.Events` listener terminating with `asyncio.exceptions.LimitOverrunError` before the fix and remaining alive after filtering `features-request` in `QubesMgmtEventsDispatcher.vm_handler`.

- **Duplicate check**:
  - **Already reported (unpatched in `r44` and `r43`)**: `QubesOS/qubes-core-admin#1022` (open PR: "api/admin: do not send features-request on admin.Events") and `QubesOS/qubes-core-admin#1023` (open PR limiting feature count in `qubes.FeaturesRequest`) in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/proofs/QubesOS__qubes-core-admin__features-request-events/README.md`.

- **Other tree (`r43`) status**:
  - **YES, vulnerable in `r43`**: identical `QubesMgmtEventsDispatcher.vm_handler` (`r43/qubes-core-admin/qubes/api/admin.py:68-86`) and `QubesAdminAPI.events` (`admin.py:1038-1075`).

- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-admin/qubes/api/admin.py:QubesAdminAPI.events` and `qubesidx.py query --tree r44 "event dispatcher send_event untrusted kwargs serialize recursion or oversized event"`.
  - Checked hits:
    - `qubes-core-admin/qubes/api/misc.py:QubesMiscAPI.qubes_notify_tools` (82-124): also fires `features-request`, but only for 5 fixed keys (`expected_features`), so max payload is ~15 KB (< 64 KiB).
    - `qubes-core-admin/qubes/api/admin.py:QubesAdminAPI.vm_feature_set` (1534-1561): single feature payload is bounded by `QubesDaemonProtocol.buffer_size = 65536` minus connection header (< 65536 bytes), and `EventsDispatcher` calls `readuntil(b'\0')` per field (so `value` and `oldvalue` are read separately, each < 64 KiB).
    - `qubes-core-admin/qubes/ext/admin.py:AdminExtension.admin_events` (148-175): only filters non-AdminVM callers, leaving dom0 `qvm-start-daemon` unfiltered.

- **Confidence**: `high` — confirmed verbatim in `r44` and `r43`, and corroborated by existing tracker evidence for open PR #1022.

---

## LEAD Q44-G-0104-03 | qubes-core-admin/qubes/api/admin.py:1425 | _get_template_feature_options, vm_feature_checkwithtemplate, and vm_feature_checkwithtpladminvm silently ignore unknown +option suffixes, bypassing per-feature qrexec deny rules

- **Trust boundary & call chain**:
  - Boundary: `delegated management / GUI qube -> dom0` (any non-dom0 qube granted wildcard `admin.vm.feature.CheckWithTemplate` or `admin.vm.feature.CheckWithTemplateAndAdminVM` allow rules with specific `+feature` deny rules above them).
  - Call chain:
    1. Caller invokes `admin.vm.feature.CheckWithTemplate+<feature>+<arbitrary>` or `admin.vm.feature.CheckWithTemplateAndAdminVM+<feature>+<arbitrary>`.
    2. qrexec policy evaluates exact argument matching (`+<feature>` deny rules do not match `+<feature>+<arbitrary>`), falling through to a wildcard `* allow` rule.
    3. `QubesAdminAPI.vm_feature_checkwithtemplate` (`admin.py:1435-1456`) or `QubesAdminAPI.vm_feature_checkwithtpladminvm` (`admin.py:1494-1515`) runs `self.fire_event_for_permission()` on raw `self.arg`, then calls `self._get_template_feature_options()` (`admin.py:1425-1433`).
    4. `_get_template_feature_options()` splits on the first `+`, sets `active = False` only if `untrusted_options == "deferred"`, and silently discards any other `untrusted_options`, returning `(untrusted_feature, True)`.
    5. `self.dest.features.check_with_template(untrusted_feature, active=True)` (or `check_with_template_and_adminvm`) returns the denied feature's value (including dom0/AdminVM features for `CheckWithTemplateAndAdminVM`).

- **Attacker control, vulnerable code, and impact**:
  - Attacker controls `self.arg` (any qrexec-safe characters `[a-zA-Z0-9-+_.]`, including `+`).
  - Vulnerable code (`qubes-core-admin/qubes/api/admin.py:1425-1456` and `1494-1515`):
    ```python
    def _get_template_feature_options(self):
        active = True
        if "+" in self.arg:
            untrusted_feature, untrusted_options = self.arg.split("+", 1)
            if untrusted_options == "deferred":
                active = False
        else:
            untrusted_feature = self.arg
        return untrusted_feature, active
    ```
    ```python
    async def vm_feature_checkwithtemplate(self):
        # validation of self.arg done by qrexec-policy is enough

        self.fire_event_for_permission()
        untrusted_feature, active = self._get_template_feature_options()
        try:
            value = self.dest.features.check_with_template(
                untrusted_feature, active=active
            )
    ```
    ```python
    async def vm_feature_checkwithtpladminvm(self):
        # validation of self.arg done by qrexec-policy is enough

        self.fire_event_for_permission()
        untrusted_feature, active = self._get_template_feature_options()
        try:
            value = self.dest.features.check_with_template_and_adminvm(
                untrusted_feature, active=active
            )
    ```
  - What goes wrong: Passing `+<denied_feature>+x` (or `+<denied_feature>+`) bypasses exact-argument deny rules for both `+<denied_feature>` and `+<denied_feature>+deferred`, reading the active value of `<denied_feature>` from the target VM, its template, or (via `CheckWithTemplateAndAdminVM`) dom0. Passing `+deferred` or `+` also produces an empty `untrusted_feature = ""`, bypassing `wants_arg=True`.

- **Preconditions & unverified assumptions**:
  - Precondition: non-default qrexec policy granting a qube `admin.vm.feature.CheckWithTemplate *` or `admin.vm.feature.CheckWithTemplateAndAdminVM *` with specific `+<feature>` deny rules above it (default `admin-local-ro` is empty).
  - Unverified assumption: none (pure argument-parsing and exact-match qrexec policy logic).

- **Decisive observation for verification**:
  - Configure a policy denying `admin.vm.feature.CheckWithTemplate +<secret>` (and `+<secret>+deferred`) above a wildcard `* allow` for a test qube; call `admin.vm.feature.CheckWithTemplate+<secret>+x` and observe it returning `<secret>`'s value instead of raising `ProtocolError`. Repeat for `admin.vm.feature.CheckWithTemplateAndAdminVM` reading a feature set on `dom0`.

- **Duplicate check**:
  - **Already reported (unpatched in `r44`)**: `QubesOS/qubes-issues#11374` (open issue: "admin.vm.feature.CheckWithTemplate silently ignores unknown +options") and `QubesOS/qubes-core-admin#1017` (open PR: "Reject unknown CheckWithTemplate options") in `/srv/lanes/qubeswave/history.tsv`.

- **Other tree (`r43`) status**:
  - **NO — `r44` regression only**: `r43/qubes-core-admin/qubes/api/admin.py:1105-1162` does not have `_get_template_feature_options` and passes `self.arg` verbatim to `check_with_template` / `check_with_template_and_adminvm`.

- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-admin/qubes/api/admin.py:QubesAdminAPI._get_template_feature_options` and `qubesidx.py query --tree r44 "split self.arg on plus sign option parser silently ignoring unknown options"`.
  - Checked hits:
    - `qubes-core-admin/qubes/api/admin.py:vm_shutdown` (1276-1283): splits `self.arg` on `"+"`, enforces `all(arg in ("force", "wait") for arg in args)` — rejects unknown tokens (only duplicates like `force+force` are accepted).
    - `qubes-core-admin/qubes/api/admin.py:vm_device_assigned` (1946) and `vm_device_attached` (2001): split `self.arg` on `"+"` into `(select_backend, select_ident)` and require exact tuple equality — no trailing option stripping.
    - `qubes-core-admin/qubes/api/admin.py:vm_feature_get` (1407), `vm_feature_checkwithnetvm` (1458), `vm_feature_checkwithadminvm` (1476): pass `self.arg` verbatim — not affected.
    - `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:extract_args` (170-178): Assuan command/arg splitter on space; callers validate parsed args separately.

- **Confidence**: `high` — bug is directly visible in lines 1425-1433, 1446-1450, and 1505-1509 of `r44` and matches open PR #1017.

---

## LEAD Q44-G-0104-04 | qubes-core-admin/qubes/api/admin.py:1534 | QubesAdminAPI.vm_feature_set lets a paranoid-backup-restore disposable set privileged dom0-acted features (preload-dispvm-max, tag-created-vm-with, set-created-guivm, qemu-extra-args, input-dom0-proxy, internal) on restored qubes

- **Trust boundary & call chain**:
  - Boundary: `untrusted backup archive -> paranoid-restore DispVM (@tag:backup-restore-mgmt) -> dom0` (and restored qubes after restore completes).
  - Call chain:
    1. When a user runs `qvm-backup-restore --paranoid-mode` on an untrusted backup, dom0 creates a restore DispVM tagged `backup-restore-mgmt` with `tag-created-vm-with=backup-restore-in-progress`.
    2. Shipped default policy `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:5-20` allows `@tag:backup-restore-mgmt` to call `admin.vm.Create.{AppVM,StandaloneVM,TemplateVM}`, `admin.vm.CreateInPool.*`, `admin.vm.property.Set *`, and `admin.vm.feature.Set *` against every newly created qube (`@tag:backup-restore-in-progress`).
    3. `QubesAdminAPI.vm_feature_set` (`qubes-core-admin/qubes/api/admin.py:1534-1561`) validates only syntax (`[a-zA-Z0-9_.+-]+` and printable ASCII `[\x20-\x7E]*`) and fires `self.fire_event_for_permission(value=value)`.
    4. `AdminExtension.on_feature_set_or_remove` (`qubes-core-admin/qubes/ext/admin.py:29-34,81-92`) blocks only four features (`PROHIBITED_FEATURES = ["deferred-netvm-original", "preload-dispvm", "preload-dispvm-completed", "preload-dispvm-in-progress"]`).
    5. `self.dest.features[self.arg] = value` (`admin.py:1560`) writes arbitrary security-sensitive features directly into dom0's `qubes.xml`, triggering dom0-side actions:
       - `preload-dispvm-max` (with `template_for_dispvms=True` via `admin.vm.property.Set`, `qrexec=1`, and `supported-rpc.qubes.WaitFor{RunningSystem,Session}=1`): immediately fires `on_feature_set_preload_dispvm_max` -> `domain-preload-dispvm-start` (`qubes/vm/mix/dvmtemplate.py:248-270,550-600`), spawning concurrent `DispVM.from_appvm(self, preload=True)` volume allocations/failed starts during restore; and once restore finishes and dom0 removes `backup-restore-in-progress`, `qubes-preload-dispvm.service` (`/usr/lib/qubes/preload-dispvm:37-57`) automatically calls `admin.vm.CreateDisposable +preload` at next dom0 boot, launching a disposable executing the untrusted restored qube's private volume even when `autostart=False` and the user never starts the restored qube.
       - `tag-created-vm-with` (`qubes/ext/admin.py:225-232`) and `set-created-guivm` (`qubes/ext/gui.py:213-219`): persist creator-privilege hooks on restored qubes (allowing arbitrary tag stamping or GuiVM reassignment if that qube is later granted VM creation).
       - `qemu-extra-args` (`templates/libvirt/xen.xml:189-217`) and `linux-stubdom`: inject arbitrary arguments into `<emulator cmdline="..."/>`, parsed by `qubes-vmm-xen-stubdom-linux/rootfs/init` (`-qubes-audio:audiovm_xid=...`, `-qubes-net:...`, `$dm_args` passed to `qemu`), altering stubdomain QEMU/audio/network configuration on HVM start.
       - `input-dom0-proxy` (`qubes/ext/gui.py:231-234`): causes dom0 to execute `/usr/bin/qubes-input-trigger --all --dom0` whenever the restored qube starts.
       - `internal` (`qubes/api/internal.py:125`): hides the restored qube from normal GUI qube lists so the user does not see or inspect it after restore.

- **Attacker control, vulnerable code, and impact**:
  - A compromised `@tag:backup-restore-mgmt` DispVM (compromised by a malicious backup archive in paranoid restore mode) controls both the feature name (`self.arg`) and value (`untrusted_payload`) on every restored qube (`@tag:backup-restore-in-progress`).
  - Vulnerable code in chunk (`qubes-core-admin/qubes/api/admin.py:1534-1561`):
    ```python
    @qubes.api.method(
        "admin.vm.feature.Set",
        wants_arg=True,
        wants_payload=None,
        dest_adminvm=None,
        scope="local",
        write=True,
    )
    async def vm_feature_set(self, untrusted_payload):
        _validate_feature_name(self.arg)
        try:
            untrusted_value = untrusted_payload.decode("ascii", errors="strict")
        except UnicodeDecodeError:
            raise qubes.exc.ProtocolError(
                "Feature value contains non-ASCII characters"
            )

        del untrusted_payload
        if re.match(r"\A[\x20-\x7E]*\Z", untrusted_value) is None:
            raise qubes.exc.ProtocolError(
                f"{self.arg} value contains illegal characters"
            )
        value = untrusted_value
        del untrusted_value

        self.fire_event_for_permission(value=value)
        self.dest.features[self.arg] = value
        self.app.save()
    ```
  - Paired with `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:18`:
    ```text
    admin.vm.feature.Set            *   @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0
    ```
    And `qubes-core-admin/qubes/ext/admin.py:29-34`:
    ```python
    PROHIBITED_FEATURES = [
        "deferred-netvm-original",
        "preload-dispvm",
        "preload-dispvm-completed",
        "preload-dispvm-in-progress",
    ]
    ```
  - What goes wrong: Paranoid backup restore is specifically designed to isolate dom0 from an untrusted backup archive, yet `admin.vm.feature.Set *` lets the restore disposable plant persistent privileged features on restored qubes—including hidden (`internal=1`) auto-preloaded (`preload-dispvm-max=1`) disposables that dom0 automatically boots after reboot, arbitrary `qemu-extra-args` on restored HVMs, `input-dom0-proxy` triggering dom0 `qubes-input-trigger --all --dom0`, and `tag-created-vm-with`/`set-created-guivm` persistence.

- **Preconditions & unverified assumptions**:
  - Preconditions under Qubes OS defaults: user runs `qvm-backup-restore --paranoid-mode` on an untrusted backup archive that compromises the restore DispVM (`@tag:backup-restore-mgmt`) or contains crafted backup metadata/features; post-restore auto-boot (`preload-dispvm-max`) requires restore finalization (removal of `backup-restore-in-progress`) and a reboot or preload trigger; `qemu-extra-args` and `input-dom0-proxy` take effect when the restored VM starts (`qubes-input-trigger` requires `qubes-input-proxy-sender` installed in dom0, e.g. `sys-gui-gpu`).
  - Unverified assumption: whether `qvm-backup-restore` client strips or preserves all features on its own does not protect against a compromised `@tag:backup-restore-mgmt` DispVM calling `admin.vm.feature.Set` directly over qrexec, which `85-admin-backup-restore.policy:18` allows by default.

- **Decisive observation for verification**:
  - During a paranoid backup restore, have `@tag:backup-restore-mgmt` call `admin.vm.feature.Set` for `preload-dispvm-max=1`, `internal=1`, `qemu-extra-args=...`, `input-dom0-proxy=1`, `tag-created-vm-with=...`, and `set-created-guivm=...` on a restored qube (`@tag:backup-restore-in-progress`). Confirm dom0 accepts and saves all of them in `qubes.xml`, confirm `preload-dispvm-max` immediately fires `domain-preload-dispvm-start` during restore and causes `/usr/lib/qubes/preload-dispvm` to automatically boot a disposable from the restored qube after `backup-restore-in-progress` is removed, and confirm `qemu-extra-args` appears verbatim in the HVM's generated libvirt XML `<emulator cmdline=...>` while `input-dom0-proxy=1` invokes `/usr/bin/qubes-input-trigger --all --dom0` on start.

- **Duplicate check**:
  - **Partially reported (unpatched upstream; new sinks identified)**: Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
    - `QubesOS/qubes-core-admin#1010` (`tag-created-vm-with`, `#11317`) was closed/withdrawn; `QubesOS/qubes-core-admin#1032` (`#11358`) protects only `backup-restore-*` *tags*, not `admin.vm.feature.Set`.
    - `tracker/advisories/WORKAROUNDS.md:553-562` lists manual user policy denials for `preload-dispvm-max`, `preload-dispvm-delay`, `tag-created-vm-with`, `set-created-guivm`, `internal`, `whonix-*`, and `net.fake-*`, but no upstream `qubes-core-admin` PR exists to restrict `admin.vm.feature.Set` for paranoid restore.
    - `qemu-extra-args` and `input-dom0-proxy` via `admin.vm.feature.Set` in paranoid restore are **NEW** (absent from `history.tsv`, `WORKAROUNDS.md`, and tracker advisories).

- **Other tree (`r43`) status**:
  - **YES, vulnerable in `r43`**: identical code at `r43/qubes-core-admin/qubes/api/admin.py:1177-1193`, `r43/qubes-core-admin/qubes/ext/admin.py:30-35,69-74`, `r43/qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:15`, `r43/qubes-core-admin/templates/libvirt/xen.xml:189`, `r43/qubes-core-admin/qubes/ext/gui.py:207-210`, and `r43/qubes-core-admin/linux/aux-tools/preload-dispvm`.

- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-core-admin/qubes/api/admin.py:QubesAdminAPI.vm_feature_set` and `qubesidx.py query --tree r44 "admin api feature set prohibited features backup restore untrusted payload"`.
  - Checked hits:
    - `qubes-core-admin/qubes/ext/admin.py:AdminExtension.on_feature_set_or_remove` (81-93): root enforcement point alongside `85-admin-backup-restore.policy:18`; blocks only 4 features.
    - `qubes-core-admin/qubes/api/misc.py:QubesMiscAPI.qubes_features_request` (36-80): passes requests to `CoreFeatures` / `SupportedFeaturesExtension` / `ServicesExtension` which explicitly allow-list accepted feature names—safe against setting `qemu-extra-args`, `preload-dispvm-max`, `tag-created-vm-with`, `set-created-guivm`, or `input-dom0-proxy` from ordinary guests.
    - `qubes-core-admin/qubes/ext/vm_config.py:VMConfig.on_domain_feature_set` (45-73): validates `vm-config.*` key length and starting letter (exports only to that VM's own QubesDB).
    - `qubes-core-admin/qubes/ext/custom_persist.py:CustomPersist.on_domain_feature_set` (107-121): validates `custom-persist.*` format (exports only to that VM's own QubesDB).

- **Confidence**: `medium` — reachability and lack of upstream mitigation under shipped `85-admin-backup-restore.policy` are verified with high certainty in both `r44` and `r43`, while practical impact is rated `medium` because it requires paranoid backup restore of an untrusted archive (an uncommon opt-in operation) and, for post-restore code execution (`preload-dispvm-max`) or start-time hooks (`qemu-extra-args`, `input-dom0-proxy`), requires restore finalization plus reboot or VM start.
