# Security Audit Findings — Chunk Q44-G-0076

Chunk: `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:1-799` (tree `r44`).

---

## LEAD Q44-G-0076-01 | qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:496 | Compromised frontend qube holds `qubes.USBAttach` open to retain `qubes.USB+<port_id>` policy after detach and hijack future USB devices on that port

- **Trust boundary & call chain:**
  `guest (compromised AppVM / DispVM / HVM stubdomain) -> USBVM (sys-usb) and peer qubes via dom0 (qubesd / qrexec-policy-daemon)`.
  Call chain:
  1. `qubes-core-admin/qubes/api/admin.py:2146` (`vm_device_attach`, `cancellable = False` at `qubes/api/__init__.py:227`) -> `qubes/devices.py:239` (`DeviceCollection.attach` firing `device-pre-attach:usb`), OR hotplug auto/ask-attach via `core3ext.py:601` (`on_qdb_change`) -> `qubes/ext/utils.py:107` (`asyncio.ensure_future(resolve_conflicts_and_attach(...))`) -> `core3ext.py:576` (`attach_and_notify`).
  2. `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:670` (`USBDeviceExtension.on_device_attach_usb`) -> `core3ext.py:710` (`allow_usb_service(device.port_id, name, device.backend_domain.name)`).
  3. `core3ext.py:506-509` writes `/run/qubes/policy.d/50-usb-proxy-{port_id}-{uuid.uuid4().hex}.policy` allowing `qubes.USB +{port_id} {source} {target} allow user=root`.
  4. `core3ext.py:714` awaits `vm.run_service_for_stdio("qubes.USBAttach", user="root", ...)` -> `qubes-core-admin/qubes/vm/qubesvm.py:2349` (`await p.communicate(input=input)`, no timeout).
  5. Later, user detaches via `core3ext.py:732` (`on_device_detach_usb`), which calls `backend.run_service_for_stdio("qubes.USBDetach", ...)` on `sys-usb` only and does not cancel `qubes.USBAttach` or remove the runtime policy file.
  6. Compromised frontend subsequently invokes `qrexec-client-vm sys-usb qubes.USB+<port_id>` -> `qubes-core-qrexec/qrexec/policy/parser.py` evaluates `50-usb-proxy-<port_id>-<uuid>.policy` as `AllowResolution(target="sys-usb", user="root")` -> `qubes-app-linux-usb-proxy/qubes-rpc/qubes.USB` -> `src/usb-export:123-143` (unbinds driver, runs `usbguard allow-device "via-port \"$busid\""`, exports whatever USB device currently occupies `<port_id>` without consulting dom0).

- **Attacker control, vulnerable code, and what goes wrong:**
  A compromised frontend qube controls its own `/etc/qubes-rpc/qubes.USBAttach` (as root inside the qube; or an HVM stubdomain when `stubdom-qrexec` is enabled).

  Vulnerable code (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:496-513` and `710-730`):
  ```python
  @contextlib.contextmanager
  def allow_usb_service(port_id, source, target):
      """
      Allow *source* to call qubes.USB+*port_id* on *target* while the
      context is active.
      """
      # no VM names here: one invalid file name makes qrexec deny every call
      path = os.path.join(
          RUNTIME_POLICY_DIR, f"50-usb-proxy-{port_id}-{uuid.uuid4().hex}.policy"
      )
      with open(path, "x", encoding="ascii") as policy:
          policy.write(
              f"qubes.USB +{port_id} {source} {target} allow user=root\n"
          )
      try:
          yield
      finally:
          os.unlink(path)
  ```
  ```python
          with allow_usb_service(
              device.port_id, name, device.backend_domain.name
          ):
              try:
                  await vm.run_service_for_stdio(
                      "qubes.USBAttach",
                      user="root",
                      input=f"{device.backend_domain.name} "
                      f"{device.port_id}\n".encode(),
                      **extra_kwargs,
                  )
  ```

  Because `allow_usb_service` ties the lifetime of the `qubes.USB +{port_id}` qrexec `allow` policy to the exit of `qubes.USBAttach` running inside the untrusted frontend VM — with no execution timeout, no Admin API cancellation (`cancellable = False`), and no detach-time revocation — the compromised frontend can complete the initial USB/IP attachment normally (so the device works and `sys-usb` sets `/qubes-usb-devices/<id>/connected-to`, updating the Devices widget) while keeping `qubes.USBAttach` alive indefinitely (ignoring `SIGHUP` from `usb-import`).
  - When the user detaches the device (via `qvm-usb detach` or the Devices widget), `on_device_detach_usb` only runs `qubes.USBDetach` in `sys-usb`, leaving the runtime policy file intact.
  - The compromised frontend can then immediately re-attach the detached USB device without dom0 approval, OR poll `qubes.USB+<port_id>` to silently hijack any different, higher-sensitivity USB device later plugged into the same physical USB port (e.g., YubiKey/FIDO2 token, hardware wallet, encrypted backup drive, webcam/microphone intended for `vault` or another qube). `src/usb-export:131-133` even calls `usbguard allow-device "via-port \"$busid\""` automatically.
  - On hotplug `auto-attach` / `ask-to-attach` (`utils.device_list_change` -> `asyncio.ensure_future(resolve_conflicts_and_attach(...))`), no caller awaits completion of `on_device_attach_usb`, so the user sees no hang at all. On manual CLI attach (`qvm-usb attach`), even if the user interrupts the waiting client (`Ctrl-C`) after seeing the device working, `qubesd` does not cancel `on_device_attach_usb` because `cancellable = False`.
  - Furthermore, if `qubesd` is killed or OOM-killed while `allow_usb_service` is active (see `Q44-G-0076-04`), `finally: os.unlink(path)` never runs and `USBDeviceExtension.__init__` does not sweep stale `50-usb-proxy-*.policy` files, permanently leaving the `allow` rule active even across frontend restarts until dom0 reboots (and across dom0 reboots in `r43`, which writes under `/etc/qubes-rpc/policy/`).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions (100% default Qubes OS): default `sys-usb` setup; the user attaches any USB device on physical port `<port_id>` to the compromised qube once, then detaches/unplugs it and leaves the device connected or later plugs a sensitive USB device into the same physical USB port while the compromised qube remains running (or after `qubesd` is OOM-killed).
  - Unverified assumption: exact UI feedback in `qui-devices` (not in this tree) during manual tray attach while `admin.vm.device.usb.Attach` does not return; however, hotplug `auto-attach`/`ask-to-attach` runs detached via `asyncio.ensure_future` and CLI `Ctrl-C` does not cancel `qubesd`'s non-cancellable handler.

- **Decisive observation for a verification test:**
  1. Attach a USB device on `sys-usb` port `P` to a test AppVM whose `/etc/qubes-rpc/qubes.USBAttach` completes `usb-import` and then sleeps indefinitely.
  2. Detach `sys-usb:P` from the AppVM via `qvm-device usb detach` (succeeds; `/qubes-usb-devices/<P>/connected-to` is removed).
  3. Confirm `/run/qubes/policy.d/50-usb-proxy-<P>-*.policy` still exists in dom0 (or `/etc/qubes-rpc/policy/qubes.USB+<P>` on R4.3).
  4. From inside the AppVM (with no dom0 command running), invoke `qrexec-client-vm sys-usb qubes.USB+<P>` (for the same device or a newly plugged second USB device on physical port `P`) and observe that `qrexec-policy-daemon` allows the call and `sys-usb` exports the USB device to the AppVM without user consent.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  **New.** No entry in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/` reports unbounded `qubes.USBAttach` lifetime retaining `allow_usb_service` / `modify_qrexec_policy` rules after detach or enabling future USB port hijacking.

- **`r43` comparison:**
  **Present in `r43` as well** (`r43/qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:490-546` `modify_qrexec_policy`, `739-764` `on_device_attach_usb`). On `r43` the temporary rule is written to persistent `/etc/qubes-rpc/policy/qubes.USB+<port_id>`, so an unclean `qubesd` exit leaves the allow rule persistent even across dom0 reboots.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:allow_usb_service`: top hits all inside `core3ext.py` and `qubes-rpc/qubes.USB`.
  - `qubesidx.py query --tree r44 "temporary qrexec policy file allow_usb_service run_service_for_stdio"`: top hits are `core3ext.py:allow_usb_service`, `qubes.USB`, `usb-import`, `qubes-rpc-multiplexer`, `find_qrexec_service`, `qubes.USBAttach`. No other repo in `r44` dynamically writes temporary qrexec policy files around `run_service_for_stdio`.

- **Confidence:** `high` — every step (policy file creation, `FilePolicy` evaluation to `AllowResolution`, missing timeout/cancellation in `run_service_for_stdio` and `qubes/api/__init__.py`, lack of detach-time cleanup in `on_device_detach_usb`, and unconditional export in `src/usb-export`) was directly verified in `r44` source code and local Python execution of `qrexec.policy.parser.FilePolicy`.

---

## LEAD Q44-G-0076-02 | qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:638 | Unvalidated `port_id` in `on_device_get_usb` flows into `/run/qubes/policy.d/` filename in `allow_usb_service`, causing persistent host-wide qrexec `AccessDenied` DoS

- **Trust boundary & call chain:**
  `compromised GUI domain (sys-gui*) or scoped management VM (holding admin-local-rwx on managed qubes) -> dom0 (qubesd / qrexec-policy-daemon) and all unrelated qubes on the host`.
  Call chain:
  1. Scoped management VM / `sys-gui` has a managed VM `v` write `/qubes-usb-devices/A` (any uppercase identifier) into `v`'s `untrusted_qdb`.
  2. Caller invokes `admin.vm.device.usb.Attach+v+A+_` (payload `mode='manual'`) targeting `v` (or another managed VM).
  3. `qubes-core-admin/qubes/api/admin.py:2146` (`vm_device_attach`) -> `load_device_info` -> `VirtualDevice.from_qarg("v+A+_", "usb", domains)` produces `port_id = "A"` (uppercase is permitted in `RPCNAME_ALLOWED_CHARSET`).
  4. `qubes-core-admin/qubes/devices.py:212` (`assignment.device`) -> `qubes/device_protocol.py:1406` (`self.backend_domain.devices["usb"]["A"]`) -> `qubes/devices.py:470` (`device-get:usb`).
  5. `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:638` (`USBDeviceExtension.on_device_get_usb`) does not check `usb_device_re`, sees `v.untrusted_qdb.list("/qubes-usb-devices/A")` is truthy, and yields `USBDevice(Port(v, "A", "usb"))`.
  6. `core3ext.py:670` (`on_device_attach_usb`) -> `core3ext.py:710` (`allow_usb_service("A", name, v.name)`) -> `core3ext.py:503-509` creates `/run/qubes/policy.d/50-usb-proxy-A-<uuid>.policy`.
  7. `qrexec-policy-daemon` (`qubes-core-qrexec/qrexec/policy/utils.py:113` `PolicyWatcher.process_IN_CREATE`) marks the cache outdated; the next qrexec request from **any qube on the host** calls `parser.FilePolicy()` -> `filter_filepaths()` (`qubes-core-qrexec/qrexec/policy/parser.py:72, 100-102`), which rejects uppercase `'A'` against `FILENAME_ALLOWED_CHARSET = set(string.digits + string.ascii_lowercase + "_.-")` and raises `AccessDenied("invalid filename: ...")`.

- **Attacker control, vulnerable code, and what goes wrong:**
  Vulnerable code (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:638-647` and `496-513`):
  ```python
      @qubes.ext.handler("device-get:usb")
      def on_device_get_usb(self, vm, event, port_id):
          # pylint: disable=unused-argument
          if not vm.is_running() or vm.untrusted_qdb is None:
              return

          if vm.untrusted_qdb.list(
              "/qubes-usb-devices/" + port_id.replace(".", "_")
          ):
              yield USBDevice(Port(vm, port_id, "usb"))
  ```
  ```python
  @contextlib.contextmanager
  def allow_usb_service(port_id, source, target):
      # no VM names here: one invalid file name makes qrexec deny every call
      path = os.path.join(
          RUNTIME_POLICY_DIR, f"50-usb-proxy-{port_id}-{uuid.uuid4().hex}.policy"
      )
      with open(path, "x", encoding="ascii") as policy:
          policy.write(
              f"qubes.USB +{port_id} {source} {target} allow user=root\n"
          )
  ```

  Whereas `on_device_list_usb` (`core3ext.py:632`) enforces `usb_device_re.match(untrusted_qdb_ident)` (`^[0-9]+-[0-9]+(_[0-9]+)*$`), `on_device_get_usb` performs neither regex validation nor a trailing `"/"` check (so partial prefixes like `""`, `"1"`, or `"1-"` also match existing devices like `1-1`). `allow_usb_service` itself explicitly warns `# no VM names here: one invalid file name makes qrexec deny every call` yet interpolates `port_id` unvalidated into the `.policy` filename.
  - Because `filter_filepaths` in `qubes-core-qrexec` is all-or-nothing, a single file named `50-usb-proxy-A-<uuid>.policy` causes `qrexec-policy-daemon` to deny **every** qrexec service call across the entire host (clipboard, file copy, Split-GPG, Admin API, updates proxy, etc.) — breaking compartments completely outside the caller's `admin-local-rwx` scope.
  - Combined with `v` holding `qubes.USBAttach` open (Lead `Q44-G-0076-01`, since dom0 invokes `qrexec-client -d v` directly without `qrexec-policy-daemon`), the invalid filename persists in `/run/qubes/policy.d/` indefinitely until dom0 manually removes it or shuts down `v`.
  - Note: `/` is rejected by qrexec argument validation, preventing `../` directory traversal via qrexec, though `allow_usb_service` also lacks a direct defense-in-depth check against path separators or newlines if called from Python.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Requires a caller permitted to invoke `admin.vm.device.usb.Attach` (e.g., a GUI domain `sys-gui*` or a limited management VM granted `include/admin-local-rwx` on at least one running VM `v` it controls, or an admin/script passing an uppercase `port_id` to `qvm-device usb attach`). Under a default dom0-only GUI installation with no management VMs or `sys-gui`, an ordinary unprivileged AppVM cannot invoke `admin.vm.device.usb.Attach`.
  - Even without `sys-gui`, `on_device_get_usb` also omits the trailing `"/"` delimiter and `AdminVM` guard, so prefix queries like `""` or `"1"` return bogus `USBDevice` instances whenever any real USB device exists.

- **Decisive observation for a verification test:**
  1. Inside a running managed VM `v`, run `qubesdb-write /qubes-usb-devices/A 1` (and have `qubes.USBAttach` sleep).
  2. Call `admin.vm.device.usb.Attach+v+A+_` targeting `v` with payload `mode='manual'`.
  3. Observe `/run/qubes/policy.d/50-usb-proxy-A-<uuid>.policy` created in dom0 and observe any unrelated qrexec call between two other qubes immediately fail with `AccessDenied: invalid filename`.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  **New for `r44` host-wide qrexec DoS.** An older unsubmitted tracker patch (`ref/tracker/patches/verified/post-saturation/p5-ipc-userspace/qubes-app-linux-usb-proxy-main.patch`) added `usb_device_re.match` and trailing `"/"` to `on_device_get_usb` on `r43`, and `h06-proxies-input-usb-result.json` rejected path traversal in `r43`'s `modify_qrexec_policy`. Neither identified the `r44` `allow_usb_service` -> `/run/qubes/policy.d/` uppercase filename -> host-wide `AccessDenied` DoS, because `allow_usb_service` did not exist on `r43`.

- **`r43` comparison:**
  - `on_device_get_usb` (`r43/qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:667-676`) has the same missing `usb_device_re` check and missing trailing `"/"` prefix match.
  - However, the host-wide qrexec `AccessDenied` DoS is **`r44`-only**: `r43` writes to legacy `/etc/qubes-rpc/policy/qubes.USB+{port_id}` via `modify_qrexec_policy` (`r43:core3ext.py:490-546`), where `parser_compat.py` permits uppercase characters (as `qubes.USB` itself contains uppercase).

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:USBDeviceExtension.on_device_get_usb`: top hits in `core3ext.py`.
  - `qubesidx.py query --tree r44 "device-get untrusted_qdb list port_id validation"`: surfaced `qubes-core-admin/qubes/ext/block.py:389-408` (`BlockDeviceExtension.device_get`). Checked `block.py:389-408`: `block.py` DOES append the trailing `"/"` (`"/qubes-block-devices/{}/".format(port_id)`), does not validate `name_re` in `device_get` either, and does not write `/run/qubes/policy.d/` filenames (so no qrexec policy DoS). Also surfaced `block.py:212-234` (`BlockDevice.parent_device`), which calls `self.backend_domain.devices["usb"][parent_ident]` directly with QubesDB-derived `parent_ident` (allowed to contain uppercase via `DEVICE_ID_SAFE_CHARS`), confirming untrusted QubesDB data can reach `on_device_get_usb` as well.

- **Confidence:** `high` — verified directly against `r44`'s `VirtualDevice.from_qarg` and `qrexec.policy.parser.FilePolicy`, which raised `AccessDenied: invalid filename: .../50-usb-proxy-A-deadbeef.policy`.

---

## LEAD Q44-G-0076-03 | qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:245 | Malformed `/interfaces` and spoofed `connected-to` from any running AppVM crash `Available`/`Attached` APIs on every victim VM, produce empty interface lists (`b":::"`), and inject spoofed devclass interfaces on deserialization

- **Trust boundary & call chain:**
  `guest (any running AppVM or compromised sys-usb) -> dom0 (qubesd) & all victim qubes / GUI device management`.
  Call chains:
  1. `core3ext.py:560` (`on_domain_init_load`) watches `/qubes-usb-devices` on **every** VM.
  2. Any running AppVM `attacker` writes `/qubes-usb-devices/1-1/interfaces` and `/qubes-usb-devices/1-1/connected-to = "<victim_vm>"` (or `"dom0"`) to its own `untrusted_qdb`.
  3. On `admin.vm.device.usb.Available` (`qubes-core-admin/qubes/api/admin.py:1892`) or `admin.vm.device.usb.Attached` on `<victim_vm>` / `dom0` (`admin.py:1986` -> `core3ext.py:660` `on_device_list_attached` -> `core3ext.py:649` `get_all_devices` -> `core3ext.py:363` `USBDevice.attachment`, then `admin.py:2012-2025` `serialize()` -> `device_id` -> `core3ext.py:223` `USBDevice.interfaces` -> `core3ext.py:245` `_load_interfaces_from_qubesdb` -> `core3ext.py:325` `_sanitize`).
  4. On `admin.vm.device.usb.Attach` (`admin.py:2146` -> `qubes/ext/admin.py:242` `on_device_attach`), `devices_denied` iterates `for devint in device.interfaces: if pattern.matches(devint)`.
  5. On client-side deserialization (`qubes/device_protocol.py:1182` `DeviceInfo.deserialize` -> `DeviceInterface.from_str_bulk` at `device_protocol.py:803`).

- **Attacker control, vulnerable code, and what goes wrong:**
  Vulnerable code (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:245-262`, `356-360`, and `363-391`):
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
  ```python
              if c in safe_chars_set:
                  result += c
              else:
                  result += "_"
  ```
  ```python
      @property
      def attachment(self):
          ...
          if not usb_connected_to_re.match(untrusted_connected_to):
              ...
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

  Three distinct defects interact here:
  1. **Unhandled `ProtocolError` DoS amplified across ALL VMs by untrusted `connected-to`:**
     `_sanitize(..., safe_chars=string.hexdigits)` unconditionally emits `"_"` for any non-hex byte (`core3ext.py:359`), violating its own `safe_chars` parameter. `DeviceInterface("_", devclass="usb")` then raises unhandled `qubes.exc.ProtocolError` (`qubes/device_protocol.py:759`). Because `USBDevice.attachment` trusts `connected-to` from **any** running AppVM (even targeting `dom0` or halted VMs, with no check that the VM is an authorized backend or that `connected_to.qid != 0`), any ordinary compromised AppVM can write `connected-to = "vault"` (or `"dom0"`) and `interfaces = b"!"` to crash `admin.vm.device.usb.Attached` on `vault` / `dom0` (as well as `admin.vm.device.usb.Available` on itself and auto-attach loops when `sys-usb` writes malformed interfaces). Additionally, `usb_connected_to_re` uses `$` instead of `\Z`, allowing a trailing `\n` to reach the `KeyError` log line at `core3ext.py:387` (minor log injection).
  2. **Empty interfaces list on colon-only input (`b":::"`) — NOT fixed even in open PR #66:**
     `b":::"` is truthy (passes line 253), and `[... for ifc in b":::".split(b":") if ifc]` sets `self._interfaces = []`, violating `DeviceInfo.interfaces`'s invariant ("Every device should have at least one interface") and causing `for devint in device.interfaces:` in `qubes/ext/admin.py:265` (`devices_denied`) to execute zero iterations, bypassing even catch-all `u******` and `?******` deny rules.
  3. **Oversized (>6 hex chars) interface tokens corrupt serialization and inject spoofed devclasses:**
     `DeviceInterface.__init__` (`qubes/device_protocol.py:751-764`) only prints a stderr warning when `len(ifc_padded) > 6` and still constructs `ifc_full = "u" + ifc_padded`.
     - A 7-hex token (`b"0301010"`) yields `repr = "u0301010"` (len 8), which causes `DeviceInterface.matches` (`len != 7`) to return `False` for `u******` and `?******` and causes client `DeviceInterface.from_str_bulk` to raise `QubesValueError` (degrading the device to `UnknownDevice`).
     - A 13-hex token (`b"080650b000000"`) yields `repr = "u080650b000000"` (len 14 = 2 × 7), which `DeviceInterface.from_str_bulk` deserializes into TWO interfaces: `('u080650', 'usb', 'SCSI')` and a spoofed `('b000000', 'block', 'Block Device')`.
     (Note on maintainer threat-model context from `QubesOS/qubes-issues#11323` and `RETRACTED-19`: `@marmarek` clarified that `devices_denied` is a UI safety rail against accidental manual attach rather than a security boundary against a compromised backend that already controls its descriptors; however, the `ProtocolError` cross-VM `Attached` DoS from any unprivileged AppVM and the empty-list / deserialization-spoofing bugs remain real cross-boundary defects.)

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Under 100% default Qubes OS, any running unprivileged AppVM can write under `/qubes-usb-devices/` in its own QubesDB. No special policy or privileges are required.

- **Decisive observation for a verification test:**
  1. Inside an ordinary AppVM `untrusted`, run `qubesdb-write /qubes-usb-devices/1-1/connected-to vault`, `qubesdb-write /qubes-usb-devices/1-1/interfaces '!'`, and `qubesdb-write /qubes-usb-devices ''`.
  2. In dom0, query `admin.vm.device.usb.Attached` on `vault` (e.g., `qvm-device usb list` or `qubesd-query dom0 admin.vm.device.usb.Attached vault`) and observe `ProtocolError` breaking `vault`'s attached USB listing.
  3. With `interfaces = b":::"`, observe `dev.interfaces == []` (and `on_device_attach` passing even when `devices_denied = "u******?******"`). With `interfaces = b"080650b000000"`, observe `DeviceInterface.from_str_bulk` deserializing a `block` (`Block Device`) interface.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  - **Partial duplicate of `QubesOS/qubes-issues#11339` / open PR `QubesOS/qubes-app-linux-usb-proxy#66`:** The non-hex `ProtocolError` and >6-hex validation in `_load_interfaces_from_qubesdb` are addressed by open PR #66 (still unmerged on both `r44` and `r43`).
  - **New / unfixed elements:**
    1. Open PR #66's patch (`ref/tracker/work/EXP-U2-ver/patches/qubes-app-linux-usb-proxy-main.patch`) still evaluates `b":::"` to `self._interfaces = []` (the `if not parsed: return result` guard from the older unsubmitted `p5-ipc-userspace` patch was not carried into PR #66).
    2. Cross-VM `admin.vm.device.usb.Attached` DoS amplification via `USBDevice.attachment` trusting `connected-to` from any non-USBVM AppVM (including targeting `dom0` or `vault`) is not covered by `#11339`/PR `#66`.
    3. 13-hex `from_str_bulk` `Block Device` devclass spoofing was not documented in `#11339`/PR `#66`.

- **`r43` comparison:**
  **Identical vulnerable code in `r43`** (`r43/qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:244-261`, `324-360`, `363-391`).

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:USBDevice._load_interfaces_from_qubesdb` and `USBDevice.attachment`, plus `qubesidx.py query --tree r44 "DeviceInterface _load_interfaces_from_qubesdb _sanitize"` and `"untrusted_qdb connected-to attachment device-list-attached"`:
    - Checked `qubes-core-admin/qubes/ext/block.py:195-202` (`BlockDevice.interfaces` returns constant `[DeviceInterface("******", "block")]` — safe) and `block.py:242-255` (`BlockDevice.attachment` reads trusted libvirt XML, NOT `untrusted_qdb` — safe).
    - Checked `qubes-core-admin/qubes/ext/pci.py:237-265` (`PCIDevice.interfaces` reads trusted dom0 libvirt node device XML — safe).
    - Checked `qubes-core-admin/qubes/device_protocol.py:743-781` (`DeviceInterface.__init__`): shares the root flaw of not rejecting `len(ifc_padded) > 6` with `ProtocolError`.

- **Confidence:** `high` — directly reproduced in Python against `r44`'s `DeviceInterface` and `DeviceInterface.from_str_bulk`.

---

## LEAD Q44-G-0076-04 | qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:714 | Unbounded `run_service_for_stdio` buffering and missing timeout in `on_device_attach_usb` / `on_device_detach_usb` allow `qubesd` OOM DoS in dom0 (and permanent policy-file leak)

- **Trust boundary & call chain:**
  `guest (compromised frontend VM, compromised sys-usb, or attachment-spoofing AppVM) -> dom0 (qubesd)`.
  Call chains:
  1. Attach path: `core3ext.py:670` (`on_device_attach_usb`) -> `core3ext.py:710` (`with allow_usb_service(...)`) -> `core3ext.py:714` (`await vm.run_service_for_stdio("qubes.USBAttach", user="root", ...)`).
  2. Detach path: `core3ext.py:732` (`on_device_detach_usb`) -> `core3ext.py:752` (`await backend.run_service_for_stdio("qubes.USBDetach", user="root", ...)`).
     Note: via `USBDevice.attachment` (`core3ext.py:363-391`), even an ordinary AppVM that spoofs `/qubes-usb-devices/1-1/connected-to = "<victim_vm>"` becomes `backend` if the user attempts to detach the spoofed device.
  3. Both enter `qubes-core-admin/qubes/vm/qubesvm.py:2327-2356` (`QubesVM.run_service_for_stdio`) -> line 2349 `stdouterr = await p.communicate(input=input)` with `stdout=PIPE, stderr=PIPE`, no byte limit, and no execution timeout (only `qrexec-client`'s 10s initial vchan connection timeout in `qubes-core-qrexec/daemon/qrexec-client.c:175`).

- **Attacker control, vulnerable code, and what goes wrong:**
  Vulnerable code (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:710-721` and `751-756`):
  ```python
          with allow_usb_service(
              device.port_id, name, device.backend_domain.name
          ):
              try:
                  await vm.run_service_for_stdio(
                      "qubes.USBAttach",
                      user="root",
                      input=f"{device.backend_domain.name} "
                      f"{device.port_id}\n".encode(),
                      **extra_kwargs,
                  )
  ```
  ```python
          try:
              await backend.run_service_for_stdio(
                  "qubes.USBDetach",
                  user="root",
                  input=f"{attached.port_id}\n".encode(),
              )
  ```

  `p.communicate()` reads all bytes from `stdout` and `stderr` into `qubesd`'s Python heap in `dom0` without any size cap or wall-clock timeout:
  - A compromised frontend VM during `qubes.USBAttach` or a compromised `sys-usb` (or attachment-spoofing AppVM) during `qubes.USBDetach` can stream gigabytes to stdout/stderr, exhausting dom0 RAM and OOM-killing `qubesd` (disrupting all VM management across the system).
  - In `on_device_attach_usb`, OOM-killing `qubesd` (`SIGKILL`) while inside `with allow_usb_service(...):` prevents `finally: os.unlink(path)` from running. When systemd restarts `qubesd` (`Restart=on-failure`, `qubesd.service:10`), `/run/qubes/policy.d/50-usb-proxy-{port_id}-{uuid}.policy` (on `r44`) or `/etc/qubes-rpc/policy/qubes.USB+{port_id}` (on `r43`) remains permanently orphaned — escalating Lead `Q44-G-0076-01` so the unauthorized `qubes.USB+{port_id}` allow rule survives even shutdown/restart of the attacking VM (and survives dom0 reboot on `r43`).
  - On `on_device_detach_usb`, a compromised `sys-usb` (or attachment-spoofing AppVM) can also hang `qubes.USBDetach` indefinitely without ever returning.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions (default Qubes OS): dom0 invokes USB attach to a compromised frontend VM, or USB detach on a compromised `sys-usb` (or on a spoofed attachment from any compromised AppVM).
  - Unverified assumption: dom0 OOM threshold depends on dom0 RAM (commonly 4 GiB) and `qubesd` systemd cgroup/OOM score; however, `p.communicate()` has zero upper bound so streaming arbitrary bytes from a guest will exhaust any finite dom0 memory allocation.

- **Decisive observation for a verification test:**
  1. Replace `/etc/qubes-rpc/qubes.USBAttach` in a test AppVM with a script that writes a large byte stream (e.g., 256 MiB) to stderr before exiting, and observe `qubesd` RSS growing linearly by >=256 MiB in dom0 without any cap or timeout.
  2. In a separate test, send `SIGKILL` to `qubesd` (simulating OOM kill) while `qubes.USBAttach` is open, let systemd restart `qubesd`, and verify `/run/qubes/policy.d/50-usb-proxy-<port_id>-*.policy` remains present and active after `qubesd` restarts.

- **Duplicate check (`history.tsv` & `ref/tracker/`):**
  **New for `core3ext.py`.** No entry in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/` reports unbounded `run_service_for_stdio` memory buffering in `qubes-app-linux-usb-proxy` or the `qubesd` OOM -> orphaned `50-usb-proxy-*.policy` chain.

- **`r43` comparison:**
  **Present in `r43` as well** (`r43/qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:743-749` and `785-790`), where OOM-killing `qubesd` permanently leaves `/etc/qubes-rpc/policy/qubes.USB+{port_id}` on disk across dom0 reboots.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:USBDeviceExtension.on_device_detach_usb` and `qubesidx.py query --tree r44 "run_service_for_stdio without timeout unbounded output"`:
    - Root helper is `qubes-core-admin/qubes/vm/qubesvm.py:2327-2356` (`QubesVM.run_service_for_stdio`) and `adminvm.py:391-417`.
    - Other callers of `run_service_for_stdio` against untrusted VMs in `r44`: `qubes-gui-daemon/qubesguidaemon/mic.py:148,183` (audiovm), `qubes-core-admin/qubes/ext/audio.py:109`, `qubes-core-admin/qubes/ext/pci.py:516`, `qubes-core-admin/qubes/api/admin.py:2448`, `qubes-core-admin/qubes/storage/__init__.py:714`, `qubes-core-admin/qubes/vm/dispvm.py:664`, `qubes-core-admin/qubes/vm/qubesvm.py:2155,2213`, `qubes-core-admin/qubes/vm/mix/net.py:391`, and `qubes-desktop-linux-common/qubesappmenusext/__init__.py:74,100`. Those share the unbounded `p.communicate()` risk, while the orphaned `/run/qubes/policy.d/` privilege-persistence consequence is unique to `core3ext.py`.

- **Confidence:** `medium` — the unbounded `p.communicate()` buffering and missing timeout are confirmed directly in `core3ext.py` and `qubesvm.py`, and the orphaned-policy escalation on `qubesd` death is certain; rated `medium` rather than `high` because actual OOM-kill timing depends on dom0 RAM/OOM-killer policy and `run_service_for_stdio` is a shared `qubes-core-admin` primitive.
