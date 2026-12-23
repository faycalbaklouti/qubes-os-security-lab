# Security Audit Findings - Chunk Q43-D-0034

Target: `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:1-833` (tree `r43`, v4.3.8 `ae8b603`).

---

## LEAD Q43-D-0034-01 | qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:698 | Compromised frontend holding `qubes.USBAttach` keeps `qubes.USB+<port_id>` qrexec policy open indefinitely (port hijack, post-detach re-attach, `qubesd` OOM, and R4.3 reboot persistence)

- **Trust boundary & call chain:**
  - Boundary: `guest -> USBVM / dom0 / cross-qube` (compromised frontend AppVM or HVM stubdomain attacking `dom0` qrexec policy lifetime and stealing future USB devices from `sys-usb`; also `USBVM -> dom0` for unbounded `qubes.USBDetach` stdio).
  - Manual attach call chain:
    1. `admin.vm.device.usb.Attach` -> `qubes-core-admin/qubes/api/admin.py:1653-1667` (`QubesAdminAPI.vm_device_attach`; note `AbstractQubesAPI.cancellable = False` at `qubes-core-admin/qubes/api/__init__.py:178,224-227`)
    2. `qubes-core-admin/qubes/devices.py:181-225` (`DeviceCollection.attach` fires `device-pre-attach:usb`)
    3. `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:698-764` (`USBDeviceExtension.on_device_attach_usb`)
    4. `core3ext.py:740` -> `modify_qrexec_policy(f"qubes.USB+{device.port_id}", policy_line, True)` (`core3ext.py:490-541`)
    5. `core3ext.py:744-750` -> `await vm.run_service_for_stdio("qubes.USBAttach", user="root", ...)` -> `qubes-core-admin/qubes/vm/qubesvm.py:1912-1941` (`await p.communicate(input=input)` with no timeout and no output size cap)
  - Auto-attach / hotplug call chain (no API client waiting at all):
    1. `on_domain_start` (`core3ext.py:807-810`) / `on_domain_resumed` (`:824-827`) -> `_auto_attach_devices` (`:556-586`) -> `attach_and_notify` (`:604-619`) -> `on_device_attach_usb` (`:698-764`)
    2. `on_qdb_change` (`core3ext.py:629-637`) -> `qubes-core-admin/qubes/ext/utils.py:33-110` (`device_list_change`) -> `utils.py:154-174` (`resolve_conflicts_and_attach`) -> `attach_and_notify` (`core3ext.py:604-619`) -> `on_device_attach_usb` (`:698-764`)
  - Detach companion path:
    1. `DeviceCollection.detach` (`qubes-core-admin/qubes/devices.py:321-354`) -> `USBDeviceExtension.on_device_detach_usb` (`core3ext.py:766-796`) -> `await backend.run_service_for_stdio("qubes.USBDetach", ...)` (`:786-790`), never revoking `/etc/qubes-rpc/policy/qubes.USB+<port_id>`.

- **Attacker control, vulnerable code, and failure mode:**
  - The attacker controls root inside a frontend AppVM `vm` (or HVM stubdomain when `stubdom-qrexec` is enabled), which executes `/etc/qubes-rpc/qubes.USBAttach`. The attacker controls whether and when `qubes.USBAttach` exits, what it writes to stdout/stderr, and when it invokes `qrexec-client-vm <backend> qubes.USB+<port_id>`.
  - Vulnerable code in `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:739-764`:
    ```python
            # set qrexec policy to allow this device
            policy_line = f"{name} {device.backend_domain.name} allow,user=root\n"
            modify_qrexec_policy(f"qubes.USB+{device.port_id}", policy_line, True)
            try:
                # and actual attach
                try:
                    await vm.run_service_for_stdio(
                        "qubes.USBAttach",
                        user="root",
                        input=f"{device.backend_domain.name} "
                        f"{device.port_id}\n".encode(),
                        **extra_kwargs,
                    )
                except subprocess.CalledProcessError as e:
                    ...
            finally:
                modify_qrexec_policy(
                    f"qubes.USB+{device.port_id}", policy_line, False
                )
    ```
  - Vulnerable R4.3 policy helper in `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:490-541`:
    ```python
    def modify_qrexec_policy(service, line, add):
        path = f"/etc/qubes-rpc/policy/{service}"
        while True:
            with open(path, "a+") as policy:
                fcntl.lockf(policy.fileno(), fcntl.LOCK_EX)
                if os.fstat(policy.fileno()) != os.stat(path):
                    continue
                ...
                if add:
                    policy_rules.insert(0, line)
                else:
                    while line in policy_rules:
                        policy_rules.remove(line)
                if policy_rules:
                    with tempfile.NamedTemporaryFile(
                        prefix=path, delete=False
                    ) as policy_new:
                        policy_new.write("".join(policy_rules).encode())
                        policy_new.flush()
                        ...
                    os.rename(policy_new.name, path)
                else:
                    os.remove(path)
            break
    ```
  - What goes wrong:
    1. **Indefinite policy window controlled by the untrusted frontend:** `dom0` writes `{name} {backend} allow,user=root\n` to `/etc/qubes-rpc/policy/qubes.USB+{port_id}` and relies solely on the untrusted frontend's `qubes.USBAttach` process exiting to trigger `finally:` and remove the rule. Because `run_service_for_stdio` (`qubes/vm/qubesvm.py:1934`) has no timeout and `vm_device_attach` has `self.cancellable == False` (`qubes/api/__init__.py:178`), keeping `qubes.USBAttach` alive keeps the policy rule active indefinitely — even if the user cancels `qvm-usb attach` or the attach was started silently in the background via hotplug auto-attach. Furthermore, the compromised frontend can still invoke `qrexec-client-vm <backend> qubes.USB+<port_id> /usr/lib/qubes/usb-import ...` normally while refusing to exit `qubes.USBAttach`, so the attached USB device functions normally for the user.
    2. **Post-detach re-attachment and cross-device physical port hijacking:** Because the policy is keyed only by physical USB port (`qubes.USB+<port_id>`), is multi-use (not one-shot), and is not revoked by `on_device_detach_usb`, after the user detaches the original low-sensitivity USB device (e.g., flash drive or webcam), the compromised frontend can immediately call `qubes.USB+<port_id>` again to silently re-attach it. Worse, if the user unplugs the original device and later plugs a high-sensitivity USB device (YubiKey, hardware wallet, encrypted backup drive) into that same physical USB port, `sys-usb`'s `src/usb-export:121-130` sees `SDEV_ST_AVAILABLE`, calls `usbguard allow-device "via-port \"$busid\""`, and exports the newly plugged-in sensitive device directly to the compromised frontend without `dom0` authorization.
    3. **R4.3 persistent reboot-surviving policy leak:** On R4.3, `modify_qrexec_policy` stores the transient rule on persistent storage `/etc/qubes-rpc/policy/qubes.USB+<port_id>` (loaded via `/etc/qubes/policy.d/35-compat.policy`'s `!compat-4.0`), and no boot/startup unit cleans `/etc/qubes-rpc/policy/qubes.USB+*`. If `qubesd` restarts, is killed (for example, OOM-killed via unbounded stdout/stderr below), or the host shuts down/reboots while `qubes.USBAttach` is held open before `finally:` runs, `/etc/qubes-rpc/policy/qubes.USB+<port_id>` remains on disk permanently across reboots.
    4. **Unbounded `qubesd` memory consumption (attach & detach):** Both `on_device_attach_usb` (`:744`) and `on_device_detach_usb` (`:786`) call `run_service_for_stdio`, which buffers unbounded stdout/stderr in `qubesd` RAM via `await p.communicate()`. A compromised frontend during attach, or a compromised USBVM (or spoofed AppVM via Lead 02) during detach, can exhaust `dom0` `qubesd` memory; OOM-killing `qubesd` during attach also guarantees the R4.3 persistent policy file is left behind.
    5. **Auxiliary reliability defects in `modify_qrexec_policy`:** `os.stat(path)` at `:507` raises unhandled `FileNotFoundError` if another process unlinks `path` while waiting for `LOCK_EX`; `NamedTemporaryFile(prefix=path, delete=False)` at `:521` leaks a stray policy file in `/etc/qubes-rpc/policy/` if an exception occurs before `os.rename`; and `while line in policy_rules: policy_rules.remove(line)` at `:517-518` deletes all identical lines during concurrent attaches.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Precondition: User attaches any USB device (even a low-trust device on a port later reused for a sensitive device) to an already-compromised frontend AppVM (or auto-attaches a USB device to it) on a default Qubes OS 4.3 install with `sys-usb`.
  - Unverified assumption: Exact `systemd` stop order on clean shutdown (`qubesd.service` vs running VMs) has not been tested live in this source-only audit; however, during active VM lifetime (without reboot) and across `qubesd` restart/crash/OOM, persistence follows directly from the source code.

- **Decisive observation for verification:**
  - Attach a test USB device on port `P` from `sys-usb` to a throwaway AppVM whose `qubes.USBAttach` runs `usb-import` normally and then sleeps without exiting on `SIGHUP`.
  - Observe that: (a) `/etc/qubes-rpc/policy/qubes.USB+P` remains present in `dom0` containing `<vm> sys-usb allow,user=root` even after the client disconnects and after `qvm-usb detach <vm> sys-usb:P` completes; (b) invoking `qrexec-client-vm sys-usb qubes.USB+P` from `<vm>` after detach (or after swapping another USB device onto port `P`) is allowed by `qrexec-policy-daemon` and attaches the device to `<vm>` with zero `dom0` approval; and (c) restarting `qubesd` while `qubes.USBAttach` is held leaves `/etc/qubes-rpc/policy/qubes.USB+P` on disk permanently (surviving reboot on R4.3).

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  - **NEW.** Zero hits in `history.tsv` or `ref/tracker/` for `qubes.USBAttach` stall keeping `qubes.USB+<port_id>` policy open, post-detach re-attachment / port hijacking, or R4.3 `/etc/qubes-rpc/policy/qubes.USB+*` persistent policy leak. (Only the minor `NamedTemporaryFile` leak on exception in `modify_qrexec_policy` was mentioned as a static-analysis note in `audit/phase2/usb-u2f.md:173`.)

- **Comparison with `r44`:**
  - **Partially mitigated for reboots, STILL VULNERABLE live and across `qubesd` restarts.** In `r44/qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:496-513,710-730`, `modify_qrexec_policy` was replaced with `allow_usb_service`, which writes to tmpfs `/run/qubes/policy.d/50-usb-proxy-{port_id}-{uuid}.policy` (so stale files no longer survive full reboot). However, `r44` still runs `await vm.run_service_for_stdio("qubes.USBAttach", ...)` (`r44/core3ext.py:714-720`, `r44/qubes-core-admin/qubes/vm/qubesvm.py:2327-2350`) with no timeout, no stdio cap, and `self.cancellable = False` (`r44/qubes-core-admin/qubes/api/__init__.py:227`), and `on_device_detach_usb` (`r44/core3ext.py:733-762`) still has unbounded `run_service_for_stdio` and does not revoke active allow files. Thus live post-detach re-attachment, future cross-device port hijacking, `qubesd` stdio OOM, and survival across `qubesd` restart all remain present in `r44`.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:USBDeviceExtension.on_device_attach_usb` and `similar modify_qrexec_policy` + `query --tree all "temporary qrexec policy allow before run_service_for_stdio without timeout finally remove policy"`:
    - Checked hits: `r44/qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:allow_usb_service` (same live-hold/OOM vulnerability, tmpfs path), `r43/qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:main` (bounded `sys.stdin.buffer.read(MAX_ARGUMENT_LEN)` at `:104-105`, clean), `r43/qubes-core-qrexec/qrexec/tools/qubes_policy_editor.py:manage_policy` (dom0-local editor, clean), `r43/qubes-core-qrexec/qrexec/policy/parser.py:AllowResolution.execute` (policy engine itself, clean). No other Qubes device extension dynamically grants temporary qrexec `allow` policy around an unbounded guest `run_service_for_stdio`.

- **Confidence:** `high` — every step of the call chain, absence of timeout/cancellation/stdio bounds, policy evaluation via `35-compat.policy`, and `src/usb-export` behavior is verified directly in the `r43` and `r44` source trees.

---

## LEAD Q43-D-0034-02 | qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:362 | Any compromised AppVM can spoof `/qubes-usb-devices/<id>/connected-to` to forge USB attachments on arbitrary victim qubes (`dom0`/`vault`), trigger fake events/notifications, and poison victim `get_attached_devices()`

- **Trust boundary & call chain:**
  - Boundary: `guest -> dom0` and `guest -> cross-qube` (any ordinary compromised AppVM, not just `sys-usb`, spoofing USB attachment state in `dom0` for arbitrary victim qubes such as `vault` or `dom0`).
  - Watch & enumeration registration:
    1. `USBDeviceExtension.on_domain_init_load` (`core3ext.py:588-602`) calls `vm.watch_qdb_path("/qubes-usb-devices")` (`:592`) unconditionally on **every** VM in `app.domains`.
    2. `USBDeviceExtension.on_device_list_usb` (`core3ext.py:639-664`) enumerates `/qubes-usb-devices/` from **every** running VM's `untrusted_qdb` (only gating `AdminVM` at `:647-651`).
  - Attachment spoofing & event injection path:
    1. Compromised AppVM `untrusted` writes `/qubes-usb-devices/1-1/connected-to = b"vault"` (or `b"dom0"`) and `/qubes-usb-devices = b""` in its own QubesDB.
    2. `qubesd` fires `domain-qdb-change:/qubes-usb-devices` -> `USBDeviceExtension.on_qdb_change` (`core3ext.py:629-637`) -> calls `on_device_list_usb(untrusted, None)` and reads `dev.attachment` (`USBDevice.attachment`, `core3ext.py:362-390`).
    3. `qubes-core-admin/qubes/ext/utils.py:33-81` (`device_list_change`) sees `attached["1-1"] = vault` (or `dom0`) and fires `vault.fire_event_async("device-attach:usb", device=device, options={})` (`utils.py:76-78`), broadcasting fake attachment events and notifications to `dom0` / `qui-devices`.
  - Victim `get_attached_devices()` poisoning path (enables cross-qube USB attach/detach bricking when paired with Lead 03):
    1. Any operation calling `victim.devices["usb"].get_attached_devices()` — including `DeviceCollection.attach` (`qubes-core-admin/qubes/devices.py:213`), `DeviceCollection.detach` (`qubes/devices.py:325`), and `admin.vm.device.usb.Attached` (`qubes-core-admin/qubes/api/admin.py:1508`) — fires `device-list-attached:usb` on `victim`.
    2. `USBDeviceExtension.on_device_list_attached` (`core3ext.py:688-696`) calls `self.get_all_devices(vm.app)` (`core3ext.py:677-686`), which iterates **every running domain** in `app.domains` (`untrusted` included) and yields `(dev, {})` whenever `dev.attachment == victim` (`:695`).

- **Attacker control, vulnerable code, and failure mode:**
  - Any compromised running AppVM controls its entire `/qubes-usb-devices/*` QubesDB subtree.
  - Vulnerable code in `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:362-390`, `:588-592`, `:639-664`, and `:688-696`:
    ```python
    @property
    def attachment(self):
        if not self.backend_domain.is_running():
            return None
        untrusted_connected_to = self.backend_domain.untrusted_qdb.read(
            self._qdb_path + "/connected-to"
        )
        if not untrusted_connected_to:
            return None
        if not usb_connected_to_re.match(untrusted_connected_to):
            self.backend_domain.log.warning(
                f"Device {self.port_id} has invalid chars in connected-to "
                "property"
            )
            return None
        untrusted_connected_to = untrusted_connected_to.decode(
            "ascii", errors="strict"
        )
        try:
            connected_to = self.backend_domain.app.domains[
                untrusted_connected_to
            ]
        except KeyError:
            self.backend_domain.log.warning(
                f"Device {self.port_id} has invalid VM name in connected-to "
                f"property: {untrusted_connected_to}"
            )
            return None
        return connected_to
    ```
    ```python
    @qubes.ext.handler("domain-init", "domain-load")
    def on_domain_init_load(self, vm, event):
        vm.watch_qdb_path("/qubes-usb-devices")
    ```
    ```python
    @qubes.ext.handler("device-list-attached:usb")
    def on_device_list_attached(self, vm, event, **kwargs):
        if not vm.is_running():
            return
        for dev in self.get_all_devices(vm.app):
            if dev.attachment == vm:
                yield (dev, {})
    ```
  - What goes wrong:
    1. Unlike `BlockDevice.attachment` (`qubes/ext/block.py:235-263`) and `pci.attached_devices` (`qubes/ext/pci.py:105-132`), which query `dom0`-authoritative libvirt XML or XenStore, `USBDevice.attachment` trusts any running VM's writable QubesDB `connected-to` key as authoritative proof of attachment to any domain in `app.domains` (including `dom0` and `vault`), even though `dom0` never called `on_device_attach_usb` for that backend or frontend.
    2. Any compromised AppVM can spoof USB attachments onto `dom0` or `vault` in `qvm-device usb list` and the `qui-devices` GUI tray, trigger fake `device-attach:usb`/`device-detach:usb` events and desktop notifications in `dom0` (or flood `dom0` with hundreds of rapid add/attach/detach events), and trick a user into invoking `qvm-usb detach` against the attacker's VM (which then executes `qubes.USBDetach` inside the attacker VM under Lead 01's unbounded `run_service_for_stdio`).
    3. Crucially, by writing both `/qubes-usb-devices/1-1/connected-to = b"<victim>"` and a malformed `/qubes-usb-devices/1-1/interfaces = b"X"` (Lead 03), any unrelated compromised AppVM injects a poisoned `USBDevice` into `victim`'s `on_device_list_attached` results, causing `DeviceCollection.get_attached_devices()` (`qubes/devices.py:397` -> `DeviceAssignment.__init__` -> `dev.device_id` -> `dev.interfaces`) to raise `ProtocolError` and **completely brick `qvm-usb attach`, `qvm-usb detach`, and `admin.vm.device.usb.Attached` on `victim`** (preventing the user from detaching even real USB devices already attached to `vault`).
    4. Additionally, `usb_connected_to_re = re.compile(rb"^[a-zA-Z][a-zA-Z0-9_.-]*$")` (`core3ext.py:112`) uses `$` instead of `\Z`, so `b"foo\n"` passes the regex and injects a newline into the `dom0` warning log at `:386-389` (lookup itself still fails closed via `KeyError`).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Precondition: Any running AppVM is compromised on a default Qubes OS 4.3 system. No `sys-usb` compromise, no physical USB device, and no prior USB assignment to the attacker VM is required. To target a specific victim qube name (e.g., `vault`, `work`, `personal`, `dom0`), the attacker writes that VM's name (or multiple candidate names on distinct fake ports `1-1`, `1-2`, ...) into `connected-to`.
  - Unverified assumption: None on the `qubesd` / `core3ext.py` path; exact `qui-devices` visual layout of fake `dom0` attachments was not tested live in this source-only audit.

- **Decisive observation for verification:**
  - From an ordinary throwaway AppVM (not `sys-usb`), write `/qubes-usb-devices/1-1/desc`, `/qubes-usb-devices/1-1/connected-to = b"vault"` (or another throwaway victim VM), and trigger `/qubes-usb-devices = b""`.
  - Observe in `dom0` that: (a) `admin.vm.device.usb.Attached` on the victim VM lists `<attacker_vm>:1-1` as attached even though `dom0` never attached it; (b) `device-attach:usb` fires on the victim VM; and (c) adding `/qubes-usb-devices/1-1/interfaces = b"X"` in `<attacker_vm>` causes `qvm-usb attach <victim> sys-usb:<real_port>` and `qvm-usb detach <victim> sys-usb:<real_port>` to fail with `ProtocolError`.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  - **NEW.** `qubes-app-linux-usb-proxy#65` (listing attachments from `self.devices_cache`) addresses a `main`-only regression (`qubes-issues#11379`), and still populates `self.devices_cache` from untrusted `dev.attachment` in `on_qdb_change` (`core3ext.py:633`) and `on_domain_init_load` (`:597`), so it does not prevent an AppVM from spoofing `connected-to`. `qubes-issues#11339` / PR `#66` only reported `sys-usb` breaking its own listing/assigned VM startup and explicitly marked it non-security; neither report identified arbitrary non-USB AppVM `connected-to` spoofing onto `dom0`/`vault` or cross-qube `attach`/`detach` bricking.

- **Comparison with `r44`:**
  - **Same vulnerable code in `r44`.** `r44/qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py` has identical `USBDevice.attachment` (`:364-391`), unconditional `on_domain_init_load` watch (`:561-574`), unrestricted `on_device_list_usb` (`:612-636`), `get_all_devices` (`:650-658`), and `on_device_list_attached` (`:661-668`).

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:USBDevice.attachment` and `query --tree all "read untrusted_qdb connected-to attachment device list attached across all domains"`:
    - Checked hits: `r43`/`r44` `qubes-core-admin/qubes/ext/block.py:BlockDevice.attachment` (`:234-247`) and `BlockDeviceExtension.get_device_attachments` (`:367-388`) — both query `vm.libvirt_domain.XMLDesc()` in `dom0` (clean, do NOT trust backend QubesDB).
    - Checked hits: `r43`/`r44` `qubes-core-admin/qubes/ext/pci.py:attached_devices` (`:105-132`) — reads `dom0` XenStore `backend/pci` (clean).
    - Checked hit: `r43` `qubes-core-admin/qubes/device_protocol.py:DeviceInfo.attachment` (`:1112-1117`) — base property returning `self._attachment` (clean).
    - Note: `qubes-core-admin/qubes/ext/block.py:on_domain_init_load` (`:340`) also watches `/qubes-block-devices` on all VMs, which is expected for block sharing, and crucially its `attachment` state is backed by `dom0` libvirt XML rather than `untrusted_qdb`.

- **Confidence:** `high` — verified line-by-line across `core3ext.py`, `qubes/devices.py`, `qubes/ext/utils.py`, and `qubes/api/admin.py`, and directly contrasted with `block.py` and `pci.py`.

---

## LEAD Q43-D-0034-03 | qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:244 | Malformed `/qubes-usb-devices/<id>/interfaces` triggers unhandled `ProtocolError` in `dom0`, enabling cross-qube USB attach/detach bricking and `qvm-usb list`/`qvm-start` DoS

- **Trust boundary & call chain:**
  - Boundary: `guest -> dom0 / cross-qube` (any AppVM combined with Lead 02's spoofed `connected-to` bricking USB attach/detach/listing on any victim qube) and `USBVM -> dom0` (`sys-usb` breaking USB listing and startup of qubes with USB assignments).
  - Call chains:
    1. Cross-qube victim attach/detach/attached listing: `DeviceCollection.attach` (`qubes/devices.py:213`) / `DeviceCollection.detach` (`qubes/devices.py:325`) / `admin.vm.device.usb.Attached` (`qubes/api/admin.py:1508`) -> `DeviceCollection.get_attached_devices` (`qubes/devices.py:390-402`) -> `on_device_list_attached` (`core3ext.py:688-696`) -> `DeviceAssignment(dev, ...)` (`qubes/device_protocol.py:1288`) -> `dev.device_id` (`core3ext.py:404`) -> `dev.interfaces` (`:230`) -> `USBDevice._load_interfaces_from_qubesdb` (`core3ext.py:244-261`).
    2. Global device listing: `admin.vm.device.usb.Available` (`qubes/api/admin.py:1433`) -> `dev.device_id` / `dev.serialize()` (`qubes/device_protocol.py:1143`) -> `dev.interfaces` -> `_load_interfaces_from_qubesdb` (`core3ext.py:244-261`).
    3. Auto-attach on VM start/hotplug: `on_domain_start` (`core3ext.py:809`) -> `_auto_attach_devices` (`:563`) / `utils.device_list_change` (`qubes/ext/utils.py:92-94`) -> `assignment.devices` (`qubes/device_protocol.py:1396,1402`) -> `dev.device_id` -> `_load_interfaces_from_qubesdb` (`core3ext.py:244-261`).

- **Attacker control, vulnerable code, and failure mode:**
  - Any running AppVM (or `sys-usb`) controls the raw bytes stored in `/qubes-usb-devices/<ident>/interfaces` in its own QubesDB (up to 3072 non-NUL bytes).
  - Vulnerable code in `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:244-261` and `:356-359`:
    ```python
    def _load_interfaces_from_qubesdb(self) -> List[DeviceInterface]:
        result = [DeviceInterface.unknown()]
        if not self.backend_domain.is_running():
            # don't cache this value
            return result
        untrusted_interfaces: bytes = self.backend_domain.untrusted_qdb.read(
            self._qdb_path + "/interfaces"
        )
        if not untrusted_interfaces:
            return result
        self._interfaces = result = [
            DeviceInterface(
                self._sanitize(ifc, safe_chars=string.hexdigits), devclass="usb"
            )
            for ifc in untrusted_interfaces.split(b":")
            if ifc
        ]
        return result
    ```
    And in `qubes-core-admin/qubes/device_protocol.py:748-759`:
    ```python
    def __init__(self, interface_encoding: str, devclass: Optional[str] = None):
        ifc_padded = interface_encoding.ljust(6, "*")
        if devclass:
            ...
            if not all(c in string.hexdigits + "*" for c in ifc_padded):
                raise ProtocolError("Invalid characters in interface encoding")
    ```
  - What goes wrong:
    1. `_load_interfaces_from_qubesdb` passes `safe_chars=string.hexdigits` to `self._sanitize()`, which replaces every disallowed byte with `"_"` (`core3ext.py:358`). Because `"_"` is not in `string.hexdigits + "*"`, `DeviceInterface(..., devclass="usb")` immediately raises an unhandled `qubes.exc.ProtocolError("Invalid characters in interface encoding")`.
    2. When triggered from an unrelated compromised AppVM that also writes `/qubes-usb-devices/1-1/connected-to = b"<victim>"` (Lead 02), `victim.devices["usb"].get_attached_devices()` raises `ProtocolError` on every call — breaking `qvm-usb attach`, `qvm-usb detach` (locking currently attached USB devices onto `victim`), and `admin.vm.device.usb.Attached` on `victim`.
    3. When triggered from `sys-usb`, `admin.vm.device.usb.Available` fails for `sys-usb` and `qvm-start` fails for every qube holding a USB assignment from `sys-usb`.
    4. Secondary edge cases: writing `b":"` (delimiters only) passes `if not untrusted_interfaces:` and caches `self._interfaces = []`, violating the non-empty interface invariant; writing more than 6 hex digits per interface (e.g., `b"01020304"`) is not rejected by `DeviceInterface.__init__` (only logs to stderr at `device_protocol.py:751-757`), producing an interface representation whose length is not 7, which later causes `DeviceInterface.from_str_bulk` (`device_protocol.py:813-817`) to raise `QubesValueError` on client deserialization (`DeviceInfo.deserialize` downgrades it to `UnknownDevice`).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Precondition: Any compromised AppVM on default Qubes OS 4.3 (to brick USB attach/detach/listing on a targeted victim qube via Lead 02, or break its own `Available` query), or compromised `sys-usb` (to break `sys-usb` listing and dependent VM startup).
  - Unverified assumption: None; exception path is deterministic in source.

- **Decisive observation for verification:**
  - Write `/qubes-usb-devices/1-1/interfaces = b"X"` and `/qubes-usb-devices/1-1/connected-to = b"<victim>"` inside an unrelated throwaway AppVM, then run `qvm-usb detach <victim> sys-usb:<attached_port>` or `qvm-usb attach <victim> sys-usb:<port>`.
  - Observe `qubesd` raising `ProtocolError: Invalid characters in interface encoding` and refusing to attach or detach real `sys-usb` devices on `<victim>` until the unrelated AppVM removes the key or shuts down.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  - **PARTIALLY REPORTED (still unfixed in `r43` and `r44`); cross-qube escalation is NEW.**
  - Reported for the `sys-usb` case in `QubesOS/qubes-issues#11339` and open PR `QubesOS/qubes-app-linux-usb-proxy#66` (`proofs/QubesOS__qubes-app-linux-usb-proxy__malformed-interfaces-11339/README.md`), which marked it non-security because `sys-usb` already controls its own devices. The cross-qube `AppVM -> victim qube` attach/detach DoS via Lead 02 (`connected-to`) was not previously reported. The `b":"` empty-list edge case was patched locally in `patches/verified/post-saturation/p5-ipc-userspace/qubes-app-linux-usb-proxy-r43-v438.patch` (not submitted upstream).

- **Comparison with `r44`:**
  - **Same vulnerable code in `r44`.** `r44/qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:245-262` and `_sanitize` (`:325-361`) are identical to `r43` (PR `#66` is not merged).

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:USBDevice._load_interfaces_from_qubesdb` and `query --tree all "untrusted_qdb read interfaces sanitize DeviceInterface ProtocolError"`:
    - Checked hits: `r43`/`r44` `qubes-core-admin/qubes/ext/block.py:BlockDevice.interfaces` (`:187-194`) — returns constant `[DeviceInterface("******", "block")]` (clean).
    - Checked hits: `r43`/`r44` `qubes-core-admin/qubes/ext/pci.py:PCIDevice.interfaces` (`:228-256`) — parses `dom0` libvirt XML (clean).
    - Checked hit: `r43`/`r44` `qubes-core-admin/qubes/device_protocol.py:DeviceInterface.__init__` (`:748-786`) — enforces `all(c in string.hexdigits + "*")` and raises `ProtocolError`.

- **Confidence:** `high` — deterministic exception path verified in both `core3ext.py` and `device_protocol.py` (and the `sys-usb` half was already proven live in `proofs/QubesOS__qubes-app-linux-usb-proxy__malformed-interfaces-11339`).

---

## LEAD Q43-D-0034-04 | qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:666 | `on_device_get_usb` lacks `usb_device_re` validation, QubesDB trailing slash, and backend checks — prefix collisions, unvalidated `qubes.USB+<port_id>` policy filenames (R4.3), and system-wide qrexec deny-all DoS from a GuiVM (R4.4)

- **Trust boundary & call chain:**
  - Boundary: `GuiVM / delegated management qube -> dom0` (and `USBVM -> dom0` for prefix collisions / phantom devices).
  - Call chain:
    1. Admin API caller (e.g., `sys-gui`, `sys-gui-gpu`, `sys-gui-vnc`, or a delegated management VM permitted `admin.vm.device.usb.Attach`) calls `admin.vm.device.usb.Attach+<backend>+<port_id>+<devid>` (`qubes-core-admin/qubes/api/admin.py:1653-1667`).
    2. `QubesAdminAPI.load_device_info` (`qubes/api/admin.py:1595-1602`) parses `self.arg` (allowed charset `a-zA-Z0-9+-._` per `qubes-core-qrexec/qrexec/__init__.py:50-52`) via `VirtualDevice.from_qarg` and looks up `self.app.domains[backend].devices["usb"][port_id]`.
    3. `DeviceCollection.__getitem__` (`qubes-core-admin/qubes/devices.py:425-443`) fires `device-get:usb` -> `USBDeviceExtension.on_device_get_usb` (`core3ext.py:666-675`).
    4. Returned `USBDevice` flows directly into `on_device_attach_usb` (`core3ext.py:698-764`) -> `modify_qrexec_policy(f"qubes.USB+{device.port_id}", ...)` (in `r43`, `:740`) or `allow_usb_service(device.port_id, ...)` (in `r44`, `:710-712`).

- **Attacker control, vulnerable code, and failure mode:**
  - An Admin API caller (`sys-gui` / management qube) controls `port_id` (any characters in `a-zA-Z0-9-._`, including uppercase letters, empty string `""`, `..`, or prefixes like `"1"`), and because `sys-gui` is itself a running VM with writable `untrusted_qdb`, it also controls its own `/qubes-usb-devices/*` QubesDB keys (QubesDB `verify_path` allows `a-zA-Z0-9_/:\.@` and `-`). Even with an uncompromised `sys-usb` exposing `/qubes-usb-devices/1-1/desc`, any prefix (`""`, `"1"`, `"1-"`) matches.
  - Vulnerable code in `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:666-675`:
    ```python
    @qubes.ext.handler("device-get:usb")
    def on_device_get_usb(self, vm, event, port_id):
        # pylint: disable=unused-argument
        if not vm.is_running():
            return

        if vm.untrusted_qdb.list(
            "/qubes-usb-devices/" + port_id.replace(".", "_")
        ):
            yield USBDevice(Port(vm, port_id, "usb"))
    ```
    Contrast `on_device_list_usb` (`core3ext.py:644-662`), which checks `hasattr(vm, "untrusted_qdb")`, `AdminVM`/`usb_proxy_installed_in_dom0`, and `usb_device_re.match(untrusted_qdb_ident)`.
  - What goes wrong:
    1. **Prefix-match phantom devices (default Qubes OS, no GuiVM needed):** `untrusted_qdb.list("/qubes-usb-devices/" + port_id.replace(".", "_"))` omits the trailing `"/"`. In QubesDB (`qubes-core-qubesdb/daemon/db-core.c:165`), `list()` without a trailing slash is a raw string prefix match. Thus `port_id = "1-1"` matches `/qubes-usb-devices/1-10/desc` or `/qubes-usb-devices/1-1_2/desc`, and `port_id = ""` matches any device under `/qubes-usb-devices/`, fabricating a phantom `USBDevice` (instead of `UnknownDevice`) with default `device_id="0000:0000::?******"`.
    2. **R4.3 unvalidated policy filenames (`modify_qrexec_policy`):** Any `port_id` passing the prefix check (e.g., `""`, `"1"`, `".."`, `"A"` from `sys-gui`'s own QubesDB) bypasses `usb_device_re` and reaches `modify_qrexec_policy(f"qubes.USB+{device.port_id}", ...)` creating `/etc/qubes-rpc/policy/qubes.USB+<unvalidated_port_id>` (path traversal outside `/etc/qubes-rpc/policy/` is blocked because qrexec forbids `/` in `self.arg`).
    3. **R4.4 system-wide qrexec policy deny-all DoS (from compromised GuiVM / delegated admin qube):** In `r44/core3ext.py:502-505`, `allow_usb_service` comments `# no VM names here: one invalid file name makes qrexec deny every call` and writes `os.path.join("/run/qubes/policy.d", f"50-usb-proxy-{port_id}-{uuid.uuid4().hex}.policy")`, assuming `port_id` is lowercase digits/dots/dashes! Because `on_device_get_usb` (`r44/core3ext.py:639-647`) never checks `usb_device_re`, a compromised GuiVM (`sys-gui`) writing `/qubes-usb-devices/A/desc` in its own QubesDB and calling `admin.vm.device.usb.Attach+sys-gui+A+_` targeting any managed VM causes `dom0` to create `/run/qubes/policy.d/50-usb-proxy-A-<uuid>.policy`. Uppercase `'A'` is NOT in `qrexec.policy.parser.FILENAME_ALLOWED_CHARSET` (`a-z0-9_.-`, `r44/qubes-core-qrexec/qrexec/policy/parser.py:72,93-94`), so `filter_filepaths()` raises `AccessDenied` and **denies EVERY qrexec call on the entire Qubes system** while `qubes.USBAttach` is held open (or until reboot if `qubesd` exits before unlink).
    4. **Missing `untrusted_qdb` / `AdminVM` guards in `r43`:** Calling `device-get:usb` on `dom0` (when `usb_proxy_installed_in_dom0` is `False`) or on a VM whose `untrusted_qdb` is `None`/absent raises `AttributeError` (`r44` added `or vm.untrusted_qdb is None` at `:641`, still missing `hasattr`, `AdminVM`, `usb_device_re`, and trailing `/`).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Prefix collision (`1-1` matching `1-10` or `1-1_2`): default Qubes OS 4.3 whenever a user has an assignment/lookup on port `1-1` while `1-10` or `1-1.2` is plugged in.
  - R4.4 system-wide qrexec DoS / R4.3 unvalidated policy filename: requires an opt-in GuiVM (`sys-gui`, `sys-gui-gpu`, `sys-gui-vnc`) or delegated management qube permitted `admin.vm.device.usb.Attach` on at least one managed target VM (plus, for sustained DoS in R4.4, holding `qubes.USBAttach` open in the target VM via Lead 01, or even briefly while `qubes.USBAttach` runs).
  - Unverified assumption: Exact default `sys-gui` policy file for `admin.vm.device.usb.Attach` lives in `qubes-mgmt-salt-dom0-virtual-machines` (not in the `r43` tree snapshot here), though `90-admin-default.policy.header:33` maps `admin.vm.device.usb.Attach *` to `include/admin-local-rwx` (which `sys-gui` receives for its managed qubes).

- **Decisive observation for verification:**
  - (Prefix bug) With only `/qubes-usb-devices/1-10/desc` present in `sys-usb`, query `sys-usb.devices["usb"]["1-1"]` and observe `USBDevice` returned instead of `UnknownDevice`.
  - (R4.4 DoS / R4.3 unvalidated policy name) Write `/qubes-usb-devices/A/desc` in a VM with `admin.vm.device.usb.Attach` permission to a managed target VM, invoke `admin.vm.device.usb.Attach+<caller>+A+_` with valid assignment payload; observe `on_device_get_usb` yielding `port_id="A"`, `r43` creating `/etc/qubes-rpc/policy/qubes.USB+A`, and `r44` creating `/run/qubes/policy.d/50-usb-proxy-A-<uuid>.policy` causing `qrexec-policy-daemon` (`filter_filepaths`) to deny unrelated qrexec calls with `invalid filename`.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  - **PARTIALLY KNOWN LOCALLY (never submitted upstream; unfixed in `r43` & `r44`); R4.4 system-wide qrexec deny-all DoS is NEW.**
  - `patches/verified/post-saturation/p5-ipc-userspace/qubes-app-linux-usb-proxy-r43-v438.patch` (commit 2/2) and `audit/phase2/usb-u2f.md:191` noted adding `usb_device_re` and trailing `/` to `on_device_get_usb` as defense-in-depth / prefix fix, but it was never submitted upstream and is not in `r43` or `r44`. The R4.4 `sys-gui` -> `allow_usb_service` uppercase filename -> system-wide qrexec deny-all DoS chain is completely new.

- **Comparison with `r44`:**
  - **Same vulnerable `on_device_get_usb` in `r44` (`r44/core3ext.py:639-647`), with HIGHER impact in `r44`** because `r44`'s `allow_usb_service` (`:503-505`) places `port_id` directly in a `/run/qubes/policy.d/*.policy` filename where uppercase letters break all qrexec policy evaluation system-wide.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:USBDeviceExtension.on_device_get_usb` and `query --tree all "device-get handler untrusted_qdb list prefix without regex validation port_id"`:
    - Checked hit: `r43`/`r44` `qubes-core-admin/qubes/ext/block.py:BlockDeviceExtension.device_get` (`:390-407`) & `on_device_get_block` (`:435-443`) — properly appends trailing `/` (`"/qubes-block-devices/{}/".format(port_id)`) so prefix collision does NOT occur, though it also omits `name_re` check (lower impact since block devices do not create qrexec policy filenames from `port_id`).

- **Confidence:** `high` — `on_device_get_usb`, `allow_usb_service`, `modify_qrexec_policy`, `VirtualDevice.from_qarg`, `RPCNAME_ALLOWED_CHARSET`, and `FILENAME_ALLOWED_CHARSET` are all directly verified in `r43` and `r44`.

---

## LEAD Q43-D-0034-05 | qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:121 | `USBDevice.safe_chars` and `_sanitize` permit `<`, `>`, `&`, `"`, `'` (and `\xHH` decoding) into `dom0` UI descriptions, enabling zero-click Pango markup and hyperlink injection from any AppVM

- **Trust boundary & call chain:**
  - Boundary: `guest -> dom0 / GuiVM` (any running AppVM or `sys-usb` injecting Pango markup and clickable `<a href=...>` hyperlinks into `dom0` desktop notifications and GTK device dialogs).
  - Call chain:
    1. Any running AppVM writes `/qubes-usb-devices/1-1/desc` containing raw or `\xHH`-encoded `<`, `>`, `&`, `"`, `'` (e.g., `\x3cspan...\x3e`, `\x3ca\x20href=...\x3e`) and triggers `/qubes-usb-devices = b""`.
    2. `on_domain_init_load` (`core3ext.py:592`) watched `/qubes-usb-devices` on that AppVM -> `on_qdb_change` (`core3ext.py:629-637`) -> `on_device_list_usb` (`core3ext.py:639-664`) -> `USBDevice.__init__` (`core3ext.py:121-145`).
    3. `USBDevice.name` / `USBDevice.manufacturer` -> `_load_desc_from_qubesdb` (`core3ext.py:315-318`) -> `USBDevice._sanitize` (`core3ext.py:324-360`), which decodes `\xHH` escapes and keeps every character in `self.safe_chars` (`string.ascii_letters + string.digits + string.punctuation + " "`).
    4. `DeviceInfo.description` (`qubes-core-admin/qubes/device_protocol.py:1034-1072`) embeds `self.name` and `self.manufacturer` verbatim into `description`, which is serialized over `admin.vm.device.usb.Available` and passed into `confirm_device_attachment` (`qubes/ext/utils.py:238`: `"device_name": device.description`) and `qui-devices` notifications / `qubes-device-agent` `set_markup()`.

- **Attacker control, vulnerable code, and failure mode:**
  - Any running AppVM (or `sys-usb`) controls `/qubes-usb-devices/<ident>/desc` (up to 3072 bytes).
  - Vulnerable code in `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:128-131` and `:324-360`:
    ```python
            # the superclass can restrict the allowed characters
            self.safe_chars = (
                string.ascii_letters + string.digits + string.punctuation + " "
            )
    ```
    ```python
        def _sanitize(
            self, untrusted_device_desc: bytes, safe_chars: Optional[str] = None
        ) -> str:
            # rb'USB\x202.0\x20Camera' -> 'USB 2.0 Camera'
            if safe_chars is None:
                safe_chars = self.safe_chars
            safe_chars_set = set(safe_chars)
            ...
                if c in safe_chars_set:
                    result += c
                else:
                    result += "_"
    ```
  - What goes wrong:
    - Unlike `BlockDevice._load_lazily_name_and_serial` (`qubes/ext/block.py:103-105`), which explicitly strips `<`, `>`, `&`, `"`, `'` by whitelisting only `string.ascii_letters + string.digits + "()+,-.:=_/ "`, `USBDevice` permits the entire `string.punctuation` set (including `<`, `>`, `&`, `"`, `'`) and decodes `\xHH` escapes into them. Combined with Lead 02 (watching `/qubes-usb-devices` on all AppVMs), any compromised AppVM can inject formatted Pango markup and clickable hyperlinks into `dom0` notifications and device dialogs (`qui-devices`, `qubes-device-agent`, `qubes-global-config`).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Precondition: Default Qubes OS 4.3 with any running AppVM and unpatched `qubes-desktop-linux-manager` (`qui-devices` / `xfce4-notifyd` rendering markup in notification body or `set_markup()`).
  - Note: `qubes-desktop-linux-manager` is not in the `/srv/lanes/qubeswave/trees/r43` subset snapshot, so consumer-side sink status in this snapshot was cross-checked from the tracker's verified record (`audit/tcb/historical-qsb-gap-components.md:62-86` and `advisories/02-outside-threat-model-worth-fixing/43-LOW-...md`).

- **Decisive observation for verification:**
  - Write `/qubes-usb-devices/1-1/desc = b'0000:0000 <a\x20href="https://example.invalid">Click</a> <b>Spoof</b> 123'` in an ordinary throwaway AppVM and check `USBDevice.description` in `dom0`; observe unescaped `<a href=...>` and `<b>` tags preserved verbatim in `dev.description` and `admin.vm.device.usb.Available` output.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  - **ALREADY REPORTED (unfixed in `core3ext.py` in both `r43` and `r44`).** Previously verified live in `ref/tracker/audit/tcb/historical-qsb-gap-components.md` (Finding 02) and tracked for consumer-side escaping in `qubes-issues#11384` / `qubes-desktop-linux-manager#366` (`advisories/02-outside-threat-model-worth-fixing/43-LOW-...md`). The `core3ext.py` sanitizer itself still permits `<`, `>`, `&`, `"`, `'` in both `r43` and `r44`.

- **Comparison with `r44`:**
  - **Same vulnerable code in `r44`.** `r44/qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:129-131` and `:325-361` are identical to `r43`.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:USBDevice._sanitize` and `query --tree all "safe_chars string punctuation sanitize hex escape untrusted_qdb device description markup"`:
    - Checked hit: `r43`/`r44` `qubes-core-admin/qubes/ext/block.py:BlockDevice._sanitize` (`:294-306`) — default parameter has `string.punctuation`, BUT its caller `_load_lazily_name_and_serial` (`:103-105`) overrides `safe_chars` to `string.ascii_letters + string.digits + "()+,-.:=_/ "` (clean, excludes `<>&"'`).
    - Checked hit: `r43`/`r44` `qubes-core-admin/qubes/device_protocol.py:DeviceSerializer.sanitize_str` (`:233-257`) — `ALLOWED_CHARS_PARAM` (`:74-77`) also allows `<>&"'` (same permissive wire charset).
    - Checked hit: `r43`/`r44` `qubes-gui-daemon/gui-daemon/xside.c:sanitize_string_from_vm` (`:3196-3213`) — strips control chars for X11 window titles (different surface, not Pango markup).

- **Confidence:** `high` — `USBDevice.safe_chars` and `_sanitize` are verified directly in `r43` and `r44` source, and live Pango rendering in `dom0` was already confirmed in `ref/tracker/audit/tcb/historical-qsb-gap-components.md`.
