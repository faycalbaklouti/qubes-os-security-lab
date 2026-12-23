# Findings — Chunk Q43-D-0037

## LEAD Q43-D-0037-01 | qubes-core-admin/qubes/__init__.py:438 | `property.sanitize` allows XML-1.0-illegal VT/FF control characters, enabling persistent `qubesd` save DoS from paranoid backup restore

### Trust boundary and call chain
- **Trust boundary:** `untrusted backup / backup-restore-mgmt DispVM -> dom0 (qubesd)` (also reachable from any delegated admin/GuiVM allowed `admin.vm.property.Set`).
- **Default policy:** `/etc/qubes/policy.d/85-admin-backup-restore.policy:5-7,17` (`qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:17`) grants an untrusted paranoid-mode backup restore DisposableVM (`@tag:backup-restore-mgmt`) unrestricted `admin.vm.property.Set *` on any qube it creates (`@tag:backup-restore-in-progress`):
  - `admin.vm.Create.{AppVM,StandaloneVM,TemplateVM} * @tag:backup-restore-mgmt dom0 allow target=dom0` (`85-admin-backup-restore.policy:5-7`)
  - `admin.vm.property.Set * @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0` (`85-admin-backup-restore.policy:17`)
- **Exact call chain:**
  1. `QubesDaemonProtocol.eof_received` / `respond` (`qubes-core-admin/qubes/api/__init__.py:310-361`) dispatches `admin.vm.property.Set +<prop>` with `untrusted_payload` (up to 64 KiB).
  2. `QubesAdminAPI.vm_property_set` -> `_property_set` (`qubes-core-admin/qubes/api/admin.py:296-319`):
     - `property_def = dest.property_get_def(self.arg)` (`admin.py:313`)
     - `newvalue = property_def.sanitize(untrusted_newvalue=untrusted_payload)` (`admin.py:314`)
     - `self.fire_event_for_permission(newvalue=newvalue)` (`admin.py:316`)
     - `setattr(dest, self.arg, newvalue)` (`admin.py:318`) -> `property.__set__` (`qubes/__init__.py:259-310`) -> `instance._property_init(self, value)` (`qubes/__init__.py:296`)
     - `self.app.save()` (`admin.py:319`)
  3. `Qubes.save` (`qubes-core-admin/qubes/app.py:1213-1240`) acquires the lock (`self._acquire_lock(for_save=True)` at `app.py:1214`) and calls `self.__xml__()` (`app.py:1223`) -> `vm.__xml__()` (`qubes/vm/__init__.py:338`) -> `PropertyHolder.xml_properties` (`qubes/__init__.py:759-790`), which executes `element.text = value` (`qubes/__init__.py:786`).

### Attacker control, vulnerable code, and failure mode
- **What the attacker controls:** When restoring an untrusted backup with `--paranoid-mode`, the isolated `@tag:backup-restore-mgmt` DispVM parses the attacker-controlled backup and can call `admin.vm.property.Set` on any restored qube (`@tag:backup-restore-in-progress`), controlling both the property name (`self.arg`) and raw value bytes (`untrusted_payload`). Several `str` properties have no character allowlist in their setters:
  - `QubesVM.bootmode` (`qubes-core-admin/qubes/vm/qubesvm.py:736-742`, no setter)
  - `TemplateVM.appvm_default_bootmode` (`qubes-core-admin/qubes/vm/templatevm.py:52-58`, no setter)
  - `QubesVM.kernelopts` (`qubes-core-admin/qubes/vm/qubesvm.py:84-99,841-849`, `_setter_kernelopts` checks only `len(value) <= 512`)
- **Vulnerable code (`qubes-core-admin/qubes/__init__.py:436-443`):**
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
- **Crash sink (`qubes-core-admin/qubes/__init__.py:782-787`):**
  ```python
            element = lxml.etree.Element("property", name=prop.__name__)
            if prop.save_via_ref:
                element.set("ref", value)
            else:
                element.text = value
            properties.append(element)
  ```
- **What goes wrong:** Python's `string.printable` includes `0x0b` (vertical tab, `\x0b`) and `0x0c` (form feed, `\x0c`), which are forbidden by the XML 1.0 specification and rejected by `lxml.etree` with `ValueError: All strings must be XML compatible: Unicode or ASCII, no NULL bytes or control characters`. Because `property.sanitize` admits `\x0b`/`\x0c`, `admin.py:318` writes the invalid string into `dest._qubesprop_<prop>` in `qubesd`'s live memory before `self.app.save()` runs. `lxml.etree` then raises `ValueError` inside `Qubes.save()`, which `QubesDaemonProtocol.respond` (`qubes/api/__init__.py:400`) catches and aborts the connection without rolling back the in-memory mutation.
- **Persistent dom0 impact:**
  1. The poisoned property remains in `self.app.domains[dest]` in `qubesd` memory even after the restore aborts and `@tag:backup-restore-mgmt` terminates. Because `Qubes.__xml__()` serializes all domains, **every subsequent `self.app.save()` call across the entire Qubes OS system** (creating, modifying, or removing any unrelated qube, changing firewall/preferences/devices, or cleaning up disposables) fails with `ValueError` at `qubes/__init__.py:786`.
  2. Furthermore, `Qubes.save()` (`qubes/app.py:1213-1240`) has no `try/finally` around `self._release_lock()`, so the exception leaves `qubesd` holding the exclusive lock (`self.__locked_fh`) on `/var/lib/qubes/qubes.xml` until `qubesd` is restarted or the poisoned property/qube is manually identified and cleared. (On-disk `/var/lib/qubes/qubes.xml` stays valid because `qubes.utils.replace_file` does not rename on exception.)

### Preconditions and unverified assumptions
- **Preconditions under Qubes OS defaults:** User initiates a paranoid-mode backup restore (`qvm-backup-restore --paranoid-mode`) on an untrusted backup archive (the feature explicitly designed to isolate untrusted backups in `@tag:backup-restore-mgmt`), OR any non-dom0 management/GUI qube is granted `admin.vm.property.Set`.
- **Unverified assumptions:** Live end-to-end execution of `qvm-backup-restore --paranoid-mode` against a running `qubesd` was not run (source review only); in-process Python check confirmed `'\x0b' in string.printable`, `'\x0c' in string.printable`, and `lxml.etree.Element(...).text = '\x0b'` raising `ValueError`. It is also not verified here whether the `qvm-backup-restore` client removes partially created `@tag:backup-restore-in-progress` qubes on error (even if it attempts `admin.vm.Remove`, that call is not allowed in `85-admin-backup-restore.policy`, and dom0's own cleanup would still hit `self.app.save()` if the poisoned VM is not removed first).

### Decisive verification observation
- Call `admin.vm.property.Set +bootmode` (or `+kernelopts`) from a qube tagged `backup-restore-mgmt` targeting a qube tagged `backup-restore-in-progress` with payload containing `0x0b` (or `0x0c`):
  - **Pre-fix:** `property.sanitize` accepts the payload, `dest.bootmode` in `qubesd` becomes `"\x0b"`, `self.app.save()` raises `ValueError: All strings must be XML compatible`, and a subsequent unrelated `admin.vm.property.Set` (e.g., setting `memory` on another qube) also fails to save with the same `ValueError` while `self.__locked_fh` remains held.
  - **Post-fix:** `property.sanitize` rejects `0x0b` and `0x0c` (allowing printable ASCII `0x20-0x7e` plus XML-valid whitespace `\t`, `\n`, `\r`, or restricting to `[\x20-\x7e\t\n\r]`) with `QubesValueError("Invalid characters in property value")` before `setattr`, leaving `dest` unchanged and subsequent `Qubes.save()` calls succeeding cleanly.

### Duplicate check (`history.tsv` and `ref/tracker/`)
- **Partially prior-reported (tracker-only, unsent, misclassified):** Listed in `history.tsv` as `ADV:11-LOW-dom0-qubesd-startup-and-save-failures` (`ref/tracker/advisories/02-outside-threat-model-worth-fixing/11-LOW-dom0-qubesd-startup-and-save-failures.md:116`, *"The property check is at `qubes/__init__.py:438-439`"*).
- **Status:** **Not fixed upstream and never submitted upstream** (Advisory 11 explicitly notes *"Neither patch was sent. The `qubes-core-admin` items need the dom0 user or a holder of Admin API rights"*).
- **New security context found here:** Advisory 11 placed this outside the Qubes threat model because it missed that default `/etc/qubes/policy.d/85-admin-backup-restore.policy:17` grants `admin.vm.property.Set *` to the untrusted paranoid-mode backup-restore DispVM (`@tag:backup-restore-mgmt`), making this a genuine cross-boundary (`untrusted backup DispVM -> dom0 qubesd`) persistent DoS under default Qubes OS policy, compounded by `Qubes.save()` (`qubes/app.py:1213-1240`) failing to release `self.__locked_fh` on exception.

### Comparison with `r44`
- **Same vulnerable code in `r44`:** Yes. `/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/__init__.py:380-414` (specifically `:409-413`) has the identical `allowed_set = string.printable` check, `:758` has the identical `element.text = value` sink, and `/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:20` still grants `admin.vm.property.Set * @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0`.

### Cross-repo variant check (`qubesidx.py`)
- Ran `qubesidx.py similar r43:qubes-core-admin/qubes/__init__.py:property.sanitize`, `qubesidx.py query "string.printable XML control characters sanitize property feature value"`, and tree-wide grep for `string.printable` across `r43`:
  - `qubes-core-admin/qubes/api/admin.py:1184` (`vm_feature_set`): **safe** — enforces `r"\A[\x20-\x7E]*\Z"` (rejects all control characters).
  - `qubes-core-admin/qubes/vm/__init__.py:733-743` (`VMProperty.sanitize`): **safe** — validates via `validate_name` (`^[a-zA-Z][a-zA-Z0-9_.-]*$`) or empty string.
  - `qubes-core-admin/qubes/device_protocol.py:234-257` (`DeviceSerializer.sanitize_str`): **safe** — validates against caller-specified `allowed_chars` set (not `string.printable`).
  - `qubes-core-admin/qubes/ext/block.py:294-306` (`BlockDevice._sanitize`): **safe** — uses `string.ascii_letters + string.digits + string.punctuation` (no control characters).
  - `qubes-core-admin/qubes/firewall.py:249-259` (`Comment.__init__`): **safe** — uses `string.ascii_letters + string.digits + ":;,./-_[] "` (no control characters).
  - `qubes-core-admin/qubes/utils.py:356-367` (`sanitize_stderr_for_log`): **safe** — uses `string.ascii_letters + string.digits + string.punctuation + " "` (no control characters).
  - `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:324-360` (`USBDevice._sanitize`): **safe** — filters against explicit `safe_chars` without VT/FF.
  - `qubes-core-admin/qubes/backup.py:812` (`_monitor_process`): uses `c in string.printable and c not in "\r\n%{}"`, but only formats an in-memory `QubesException` error string, never written to XML.
  - No other XML-serialized `string.printable` variant was found in `r43`.

### Confidence
- **high** — Directly verified in source across the entire call chain (`85-admin-backup-restore.policy:17` -> `admin.py:309-319` -> `qubes/__init__.py:438,296,786` -> `qubes/app.py:1213-1240`) and confirmed `lxml.etree` rejects `\x0b` and `\x0c` while `string.printable` includes both; also confirmed identical unfixed code in `r44`.
