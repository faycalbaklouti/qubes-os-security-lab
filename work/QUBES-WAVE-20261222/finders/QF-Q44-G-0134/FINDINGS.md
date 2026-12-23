# Security Leads: Q44-G-0134

## LEAD Q44-G-0134-01 | qubes-core-admin/qubes/vm/qubesvm.py:147 | Compromised USBVM or zero-interface USB device can bypass `devices_denied` policies (including `u******` and `*******`)

- **Trust boundary:** `USBVM (sys-usb) -> dom0 / target AppVM` (and malicious USB device -> `sys-usb` -> `dom0` for empty `ID_USB_INTERFACES`).
- **Call chain:**
  1. Policy configuration in dom0: `QubesAdminAPI.vm_property_set` (`qubes-core-admin/qubes/api/admin.py:345-380`) or `vm_device_denied_add` (`qubes-core-admin/qubes/api/admin.py:2251-2288`) -> `QubesVM.devices_denied` (`qubes-core-admin/qubes/vm/qubesvm.py:1058-1064`) or `AdminVM.devices_denied` (`qubes-core-admin/qubes/vm/adminvm.py:111-117`) -> `_setter_denied_list` (`qubes-core-admin/qubes/vm/qubesvm.py:147-174`).
  2. Untrusted USB interface publication from `sys-usb`: `sys-usb` writes `/qubes-usb-devices/<port>/interfaces` in its QubesDB (normally via `qubes-linux-utils/udev/udev-usb-add-change:32-36`, or arbitrarily by a compromised `sys-usb`).
  3. Enforcement in dom0 on manual attach: `admin.vm.device.usb.Attach` -> `AdminExtension.on_device_attach` (`qubes-core-admin/qubes/ext/admin.py:236-265`) -> loads `dest.devices_denied` via `DeviceInterface.from_str_bulk` (`qubes-core-admin/qubes/device_protocol.py:804-821`) -> reads `device.interfaces` via `USBDevice._load_interfaces_from_qubesdb` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:245-262`) -> constructs `DeviceInterface(..., devclass="usb")` (`qubes-core-admin/qubes/device_protocol.py:748-786`) -> evaluates `pattern.matches(devint)` (`qubes-core-admin/qubes/device_protocol.py:918-938`).

- **Attacker-controlled inputs and vulnerable code:**
  A compromised `sys-usb` controls the raw bytes stored at `/qubes-usb-devices/<port>/interfaces` in its `untrusted_qdb` (and on an uncompromised `sys-usb`, a USB device for which udev produces an empty `$ID_USB_INTERFACES` causes `udev-usb-add-change:35` to write `""`).

  In `qubes-core-admin/qubes/vm/qubesvm.py:147-174`:
  ```python
  def _setter_denied_list(self, prop, value):
      """Helper for setting denied list"""
      # Although the property has type str, loading an empty value from XML leads
      # to None.
      if not value:
          return ""

      value = str(value)
      # remove duplicates
      value = "".join(
          sorted(map(repr, set(DeviceInterface.from_str_bulk(value))))
      )

      # The requirements for the interface encoding are more relaxed
      #   in the DeviceInterface class compared to the denied list.
      # allowed classes: block, usb, mic, pci, *
      # allowed interface encoding: hex digits + *
      pattern = r"^([bump\*][0123456789abcdef\*]{6})*$"
      if not re.fullmatch(pattern, value):
          raise qubes.exc.QubesPropertyValueError(
              self,
              prop,
              value,
              "Interface code list should be in the form chhhhhhchhhhhh...,"
              'where c is one of "b", "u", "m", "p", "*" '
              'and h is a hexdigit or "*".',
          )
      return value
  ```

  Paired with `qubes-core-admin/qubes/device_protocol.py:748-763, 918-937`:
  ```python
      def __init__(self, interface_encoding: str, devclass: Optional[str] = None):
          ifc_padded = interface_encoding.ljust(6, "*")
          if devclass:
              if len(ifc_padded) > 6:
                  print(
                      f"{interface_encoding=} is too long "
                      f"(is {len(interface_encoding)}, expected max. 6) "
                      f"for given {devclass=}",
                      file=sys.stderr,
                  )
              if not all(c in string.hexdigits + "*" for c in ifc_padded):
                  raise ProtocolError("Invalid characters in interface encoding")
              devclass_code = devclass[0].lower()
              if devclass_code not in string.ascii_lowercase:
                  raise ProtocolError("Invalid characters in devclass encoding")
              ifc_full = devclass_code + ifc_padded
  ```
  ```python
      def matches(self, other: "DeviceInterface") -> bool:
          pattern = repr(self)
          candidate = repr(other)
          if len(pattern) != len(candidate):
              return False
          for patt, cand in zip(pattern, candidate):
              if patt == "*":
                  continue
              if patt != cand:
                  return False
          return True
  ```

  Paired with `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:245-262` and `qubes-core-admin/qubes/ext/admin.py:260-265`:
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
          for pattern in denied:
              for devint in device.interfaces:
                  if pattern.matches(devint):
                      raise qubes.exc.PermissionDenied(
                          f"Device exposes a banned interface: {devint}"
                      )
  ```

- **What goes wrong:**
  Four interacting gaps allow bypassing `devices_denied` enforcement on manual USB attachment:
  1. **Unknown-class wildcard mismatch (`?******` vs `u******`):** `_setter_denied_list` (`qubesvm.py:163`) rejects `?` in the devclass position (only `[bump\*]` is allowed), so an administrator cannot deny `?******` without denying every device class via `*******`. Meanwhile, when `/interfaces` is empty or missing (including for a USB device with empty `ID_USB_INTERFACES`, or after open PR `qubes-app-linux-usb-proxy#66` coerces malformed values to unknown), `core3ext.py:246,253` returns `[DeviceInterface.unknown()]` (`"?******"`). `DeviceInterface("u******").matches(DeviceInterface("?******"))` returns `False` because `'u' != '?'`, allowing USB devices to attach to a qube (or `dom0`) whose `devices_denied` forbids all USB devices (`u******`).
  2. **Hex case mismatch (`[0-9a-f*]` vs `string.hexdigits`):** `_setter_denied_list` (`qubesvm.py:163`) allows only lowercase `a-f` and does not normalize case, while `core3ext.py:257` (`string.hexdigits`) and `DeviceInterface.__init__` (`device_protocol.py:758`) preserve uppercase `A-F`, and `matches()` (`device_protocol.py:935`) is case-sensitive. A compromised `sys-usb` writing `:0E0100:` (webcam), `:0B0000:` (smartcard), `:E00101:` (Bluetooth), or `:FF0000:` (vendor-specific) produces `u0E0100` etc., bypassing lowercase denied patterns such as `u0e****`, `u0b****`, `ue0****`, and `uff****`.
  3. **Length-check bypass (`len > 6`):** `DeviceInterface.__init__` (`device_protocol.py:751-757`) logs a stderr warning instead of rejecting or truncating inputs longer than 6 hex digits. A 7-digit value like `:0301010:` produces `"u0301010"` (length 8), causing `DeviceInterface.matches` (`device_protocol.py:930`) to return `False` (`7 != 8`) against every 7-character pattern in `devices_denied`, including `u******` and `*******`.
  4. **Empty interface list bypass (`b":"`):** `core3ext.py:255-261` overrides `DeviceInfo.interfaces` (which guarantees a non-empty list at `device_protocol.py:1093-1102`) and returns `[]` when `untrusted_interfaces` is `b":"` (non-empty bytes, all split elements empty). `on_device_attach` (`ext/admin.py:261`) executes zero iterations and allows attachment even when `devices_denied` is `*******`.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - `devices_denied` defaults to `""` on `QubesVM` (`qubesvm.py:1060`) and `AdminVM` (`adminvm.py:113`), so the victim qube or `dom0` must have `devices_denied` configured by the administrator (e.g., `u******`, `u03****`, `u0e****`, or `*******`).
  - Manual attachment (`mode == "manual"`) must be triggered by a user or tool (e.g., attaching a USB device from `sys-usb` expecting `devices_denied` to block forbidden classes or all USB devices on a sensitive qube).
  - Note on threat model: a compromised `sys-usb` running USB/IP can already lie about specific USB class descriptors (e.g., claiming mass-storage `080650` while exporting HID over USB/IP), so the strongest security boundary broken by `sys-usb` is bypassing `u******` (deny all USB) or `*******` (deny all devices), whereas bypassing `u******` via empty `ID_USB_INTERFACES` also applies to an uncompromised `sys-usb` handling a malicious USB device with no enumerated interfaces.
  - Static review only; not executed on a live Qubes OS dom0 in this session.

- **Decisive observation for verification test:**
  Configure a target qube with `devices_denied = "u******"` (and separately `"u0e****"` and `"*******"`), populate a backend USBVM's QubesDB `/qubes-usb-devices/1-1/interfaces` with `b""`, `b":"`, `b":0301010:"`, and `b":0E0100:"`, and invoke `AdminExtension.on_device_attach` (via `admin.vm.device.usb.Attach`, `mode="manual"`). Before a fix, `on_device_attach` returns without raising `PermissionDenied` for `b""` against `u******`, for `b":0E0100:"` against `u0e****`, and for `b":"` and `b":0301010:"` against both `u******` and `*******`. After fixing `_setter_denied_list` / `DeviceInterface` / `on_device_attach` / `core3ext.py` (normalizing hex to lowercase, rejecting or coercing invalid/empty USB interfaces to `u******`, and treating unknown interfaces as fail-closed when matching class/global deny rules), all four cases must raise `qubes.exc.PermissionDenied`.

- **Duplicate check (`history.tsv` and `ref/tracker`):**
  - **New security finding (partial overlap with non-security DoS PR `QubesOS/qubes-app-linux-usb-proxy#66` / `qubes-issues#11339`).**
  - `qubes-issues#11323` covered bypassing `devices_denied` via `mode="auto-attach"`, not via untrusted `interfaces` values.
  - `qubes-issues#11339` / `qubes-app-linux-usb-proxy#66` reported malformed `/interfaces` causing a `ProtocolError` DoS in `qvm-usb list`/`qvm-start`, and its patch converts `:E00101:`, `:03010100:`, and malformed entries to `DeviceInterface.unknown()` (`?******`). That PR did not identify the `devices_denied` bypass, and even with PR #66 applied, mapping malformed or empty USB interfaces to `?******` instead of `u******` still bypasses `devices_denied = "u******"` because `_setter_denied_list` rejects `?` and `u******` does not match `?******`.

- **Comparison with `r43`:**
  **Present identically in `r43`:**
  - `r43/qubes-core-admin/qubes/vm/qubesvm.py:138-165` (`_setter_denied_list`)
  - `r43/qubes-core-admin/qubes/device_protocol.py:748-821, 915-935` (`DeviceInterface.__init__`, `from_str_bulk`, `matches`)
  - `r43/qubes-core-admin/qubes/ext/admin.py:220-232` (`on_device_attach`)
  - `r43/qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:244-261` (`_load_interfaces_from_qubesdb`)

- **Cross-repo variant check (`qubesidx.py similar` and `qubesidx.py query`):**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/vm/qubesvm.py:_setter_denied_list` top hits checked:
    - `qubes-core-admin/qubes/api/admin.py:2251-2288` (`vm_device_denied_add`) and `:2290-2332` (`vm_device_denied_remove`): both parse payloads through `DeviceInterface.from_str_bulk` and assign to `self.dest.devices_denied`, inheriting `_setter_denied_list`'s `[bump\*][0-9a-f\*]{6}` restriction.
    - `qubes-core-admin/qubes/ext/admin.py:236-265` (`AdminExtension.on_device_attach`): directly part of this lead; fails open when `device.interfaces` is empty or contains `?******` against `u******`.
    - `qubes-core-admin/qubes/device_protocol.py:748-786, 803-821, 1093-1102`: `DeviceInterface.__init__` preserves uppercase hex and `len > 6`; `DeviceInfo.interfaces` defaults empty to `[DeviceInterface.unknown()]` (`?******`), which also fails to match class-specific wildcards (`b******`, `p******`, `m******`, `u******`).
    - `qubes-core-admin/qubes/ext/pci.py:237-265` (`PCIDevice.interfaces`): reads `0x...` class from dom0 libvirt XML (`pcidev_interface` at `:105-109`); if libvirt/sysfs ever returned uppercase hex it would hit the same case mismatch, though libvirt is dom0-trusted.
    - `qubes-core-admin/qubes/ext/block.py:195-202` (`BlockDevice.interfaces`): hardcoded `DeviceInterface("******", "block")` (`b******`), clean.
    - `qubes-gui-daemon/qubesguidaemon/mic.py:47`: hardcoded `DeviceInterface("000000", devclass="mic")`, clean.
  - `qubesidx.py query "DeviceInterface devices_denied hex uppercase wildcard interface matching usb"` confirmed `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:245-262` (`_load_interfaces_from_qubesdb`) is the only untrusted-QubesDB producer of `DeviceInterface` objects in `r44`.

- **Confidence:** `high` — every link in the chain (`_setter_denied_list`, `DeviceInterface.__init__`/`matches`, `AdminExtension.on_device_attach`, and `USBDevice._load_interfaces_from_qubesdb`) is directly verified verbatim in both `r44` and `r43`, and all four bypass cases follow deterministically from the code.

---

## LEAD Q44-G-0134-02 | qubes-core-admin/qubes/vm/qubesvm.py:84 | `_setter_kernelopts` accepts XML-1.0-illegal control characters (`\x0b`, `\x0c`), allowing paranoid backup restore to break all `qubesd` saves

- **Trust boundary:** `untrusted paranoid backup-restore dispvm (@tag:backup-restore-mgmt) -> dom0 (qubesd)`.
- **Call chain:**
  1. `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:17`:
     `admin.vm.property.Set * @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0`
  2. `QubesAdminAPI.vm_property_set` -> `QubesAdminAPI._property_set` (`qubes-core-admin/qubes/api/admin.py:345-380`)
  3. `property.sanitize` (`qubes-core-admin/qubes/__init__.py:380-414`) allows `string.printable`, which includes `\x0b` (vertical tab) and `\x0c` (form feed).
  4. `setattr(dest, "kernelopts", newvalue)` -> `property.__set__` (`qubes-core-admin/qubes/__init__.py:230-267`) -> `_setter_kernelopts` (`qubes-core-admin/qubes/vm/qubesvm.py:84-98`) accepts the value and stores it in memory via `instance._property_init(self, value)` (`qubes/__init__.py:267`, no `property-pre-set:kernelopts` handler exists).
  5. `self.app.save()` (`qubes-core-admin/qubes/api/admin.py:380`) -> `Qubes.__xml__` (`qubes/app.py:1508`) -> `QubesVM.__xml__` -> `BaseVM.__xml__` (`qubes/vm/__init__.py:374`) -> `PropertyHolder.xml_properties` (`qubes/__init__.py:758`: `element.text = value`), where `lxml.etree` raises `ValueError: All strings must be XML compatible: Unicode or ASCII, no NULL bytes or control characters`.

- **Attacker-controlled inputs and vulnerable code:**
  During a paranoid backup restore (`qvm-backup-restore --paranoid-mode`), the untrusted restore disposable (`@tag:backup-restore-mgmt`) parses the untrusted backup and is permitted by `85-admin-backup-restore.policy:17` to call `admin.vm.property.Set` for any non-prohibited property (including `kernelopts`) on the restored qube (`@tag:backup-restore-in-progress`).

  In `qubes-core-admin/qubes/vm/qubesvm.py:84-98`:
  ```python
  def _setter_kernelopts(self, prop, value):
      """
      Helper for setting the domain kernelopts and running sanity checks on it.
      """
      if not value:
          return ""
      value = str(value)
      # At least some parts of the Xen boot ABI limits the cmdline to 1024 chars.
      # Limit it here to 512 chars, to leave some space for kernelopts_common
      # and still be safe also against off-by-one errors.
      if len(value) > 512:
          raise qubes.exc.QubesPropertyValueError(
              self, prop, value, "Kernelopts value too long (512 chars max)"
          )
      return value
  ```

  Paired with `qubes-core-admin/qubes/__init__.py:407-414` and `qubes-core-admin/qubes/api/admin.py:370-380`:
  ```python
          else:
              # 'str' or not specified type
              allowed_set = string.printable
              if not all(x in allowed_set for x in untrusted_newvalue):
                  raise qubes.exc.QubesValueError(
                      "Invalid characters in property value"
                  )
              return untrusted_newvalue
  ```
  ```python
      def _property_set(self, dest, untrusted_payload):
          if self.arg not in dest.property_list():
              raise qubes.exc.QubesNoSuchPropertyError(dest, self.arg)

          property_def = dest.property_get_def(self.arg)
          newvalue = property_def.sanitize(untrusted_newvalue=untrusted_payload)

          self.fire_event_for_permission(newvalue=newvalue)

          setattr(dest, self.arg, newvalue)
          self.app.save()
  ```

- **What goes wrong:**
  Because `property.sanitize` allows `\x0b` and `\x0c`, `_setter_kernelopts` performs no character validation, and `_property_set` mutates `dest` in memory before calling `self.app.save()` with no rollback on exception, sending a payload containing `\x0b` or `\x0c` (for example `b"a\x0b"`) poisons the restored VM's `kernelopts` attribute in `qubesd`'s live memory. The `app.save()` call fails with `ValueError` in `lxml.etree`, and every subsequent `app.save()` across all qubes in dom0 continues to fail until `qubesd` is restarted or the poisoned property/VM is reset or removed (persistent dom0 configuration-save DoS; `qubes.xml` on disk remains intact).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Requires the user to run a paranoid-mode backup restore (`qvm-backup-restore --paranoid-mode`) against an attacker-controlled backup (non-default user action, though `85-admin-backup-restore.policy` is shipped by default in `qubes-core-admin`), or a compromised qube granted `admin-local-rwx` (such as an opt-in GUI domain).
  - Impact is availability (denial of service on `qubesd` persistence until `qubesd` restart or property reset), not code execution or data exfiltration.
  - Static review only in this session (behavior of `lxml.etree` rejecting `\x0b`/`\x0c` was previously confirmed in tracker advisory `11-LOW`).

- **Decisive observation for verification test:**
  Invoke `admin.vm.property.Set` for `kernelopts` with payload `b"test\x0b"` from a caller allowed by `85-admin-backup-restore.policy` targeting a `@tag:backup-restore-in-progress` VM, then attempt an unrelated property modification and `app.save()` on a different VM. Before a fix, the first call stores `"test\x0b"` in memory and fails inside `app.save()` with `lxml.etree` `ValueError`, and subsequent `app.save()` calls for unrelated VMs also fail with `ValueError`. After rejecting `\x0b` and `\x0c` in `property.sanitize` (and/or `_setter_kernelopts`), the call raises `QubesValueError`/`QubesPropertyValueError` before mutating state and `app.save()` remains healthy.

- **Duplicate check (`history.tsv` and `ref/tracker`):**
  - **Known in tracker (`ADV:11-LOW-dom0-qubesd-startup-and-save-failures`), NOT fixed upstream in `r44` or `r43`.**
  - Advisory `11-LOW` documented `\x0b`/`\x0c` in `property.sanitize` (`qubes/__init__.py:409`) breaking `app.save()`, but treated it as dom0/admin-only and did not submit an upstream PR. This review identifies that `85-admin-backup-restore.policy:17` exposes `_setter_kernelopts` (and sibling `str` properties without character-filtering setters) directly to the untrusted paranoid backup-restore disposable VM.

- **Comparison with `r43`:**
  **Present identically in `r43`:**
  - `r43/qubes-core-admin/qubes/vm/qubesvm.py:84-98` (`_setter_kernelopts`)
  - `r43/qubes-core-admin/qubes/__init__.py:409-443` (`property.sanitize`)
  - `r43/qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:17`

- **Cross-repo variant check (`qubesidx.py similar` and `qubesidx.py query`):**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/vm/qubesvm.py:_setter_kernelopts` checked:
    - `_setter_kernel` (`qubesvm.py:69-81`): also lacks a control-char check, but `validate_kernel` (`qubes/app.py:988-1013`) blocks non-existent kernel paths at runtime before storage.
    - `_setter_default_user` (`qubesvm.py:132-144`) and `_setter_kbd_layout` (`qubesvm.py:197-228`): strict character allow-lists exclude `\x0b`/`\x0c`, clean.
    - Sibling string properties without character-filtering setters inherit the same root issue from `property.sanitize` (`qubes/__init__.py:409`): e.g., `QubesVM.bootmode` (`qubesvm.py:816-822`) and `TemplateVM.appvm_default_bootmode` (`qubes/vm/templatevm.py:52-58`), both reachable from `@tag:backup-restore-mgmt` via `admin.vm.property.Set`.
  - `qubesidx.py query "string.printable property sanitize xml control character setter"` checked:
    - `qubes-core-admin/qubes/__init__.py:380-414` (`property.sanitize`): the central root cause (`allowed_set = string.printable` includes `\x0b` and `\x0c`).
    - `qubes-core-admin/qubes/device_protocol.py:233-257` (`DeviceSerializer.sanitize_str`): uses explicit `ALLOWED_CHARS_KEY`/`ALLOWED_CHARS_PARAM` without `\x0b`/`\x0c`, clean.
    - `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:325-361` (`USBDevice._sanitize`) and `qubes-core-admin/qubes/ext/block.py:299-311` (`BlockDevice._sanitize`): explicit safe character sets without `\x0b`/`\x0c`, clean.

- **Confidence:** `medium` — the mechanism and untrusted paranoid-restore entry point are 100% verified in source across `r44` and `r43`, while severity is bounded to temporary dom0 `qubesd` save DoS under paranoid backup restore and the underlying `property.sanitize` bug is already catalogued in tracker `ADV:11-LOW`.
