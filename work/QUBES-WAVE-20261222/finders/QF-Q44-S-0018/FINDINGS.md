## LEAD Q44-S-0018-01 | qubes-core-admin/qubes/__init__.py:409 | property.sanitize permits XML-illegal 0x0b/0x0c bytes in string properties, wedging all subsequent qubesd saves

### Trust boundary and call chain
- **Trust boundary**: `guest -> dom0` (specifically an untrusted paranoid-mode backup-restore disposable qube `@tag:backup-restore-mgmt`, or any management qube delegated `admin.vm.property.Set`, attacking `qubesd` in `dom0`).
- **Call chain**:
  1. Default qrexec policy `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:5-10,20` allows `@tag:backup-restore-mgmt` to create a new VM (`admin.vm.Create.{AppVM,StandaloneVM,TemplateVM}`, automatically tagged `backup-restore-in-progress`) and invoke `admin.vm.property.Set * @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0`.
  2. `QubesDaemonProtocol.respond()` (`qubes-core-admin/qubes/api/__init__.py:456-468`) dispatches `QubesAdminAPI.vm_property_set()` (`qubes-core-admin/qubes/api/admin.py:352-356`) -> `QubesAdminAPI._property_set()` (`qubes-core-admin/qubes/api/admin.py:370-380`).
  3. `QubesAdminAPI._property_set()` calls `property_def.sanitize(untrusted_newvalue=untrusted_payload)` (`qubes-core-admin/qubes/api/admin.py:375` -> `qubes-core-admin/qubes/__init__.py:380-414`).
  4. `QubesAdminAPI._property_set()` commits the value into `qubesd`'s live in-memory domain object via `setattr(dest, self.arg, newvalue)` (`qubes-core-admin/qubes/api/admin.py:379` -> `property.__set__` at `qubes-core-admin/qubes/__init__.py:230-281` -> `PropertyHolder._property_init` at `qubes-core-admin/qubes/__init__.py:651-659`).
  5. `QubesAdminAPI._property_set()` then calls `self.app.save()` (`qubes-core-admin/qubes/api/admin.py:380` -> `Qubes.save()` at `qubes-core-admin/qubes/app.py:1532-1565` -> `Qubes.__xml__()` at `qubes/app.py:1508-1526` -> `BaseVM.__xml__()` at `qubes/vm/__init__.py:369-388` -> `PropertyHolder.xml_properties()` at `qubes-core-admin/qubes/__init__.py:730-761`).

### Attacker-controlled input, vulnerable code, and failure mode
- **Attacker-controlled input**: The raw `untrusted_payload` bytes (up to 65,536 bytes) passed to `admin.vm.property.Set` for any `type=str` or untyped VM property lacking a stricter character whitelist in its setter:
  - `QubesVM.kernelopts` (`qubes-core-admin/qubes/vm/qubesvm.py:922`, `_setter_kernelopts` at `qubes/vm/qubesvm.py:84-98` checks only `len(value) <= 512`);
  - `QubesVM.bootmode` (`qubes-core-admin/qubes/vm/qubesvm.py:816`, `type=str, setter=None`);
  - `TemplateVM.appvm_default_bootmode` (`qubes-core-admin/qubes/vm/templatevm.py:52`, `type=str, setter=None`).
- **Vulnerable code (`qubes-core-admin/qubes/__init__.py:406-414` and `753-759`, verbatim)**:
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
  and in `PropertyHolder.xml_properties`:
  ```python
              element = lxml.etree.Element("property", name=prop.__name__)
              if prop.save_via_ref:
                  element.set("ref", value)
              else:
                  element.text = value
              properties.append(element)
  ```
- **What goes wrong**: Python's `string.printable` includes `string.whitespace` (`' \t\n\r\x0b\x0c'`), admitting ASCII vertical tab (`0x0b`) and form feed (`0x0c`). Neither byte is a legal XML 1.0 character (`Char ::= #x9 | #xA | #xD | [#x20-#xD7FF] | ...`). When `property.sanitize()` accepts a value containing `0x0b` or `0x0c`, `QubesAdminAPI._property_set()` mutates `dest._qubesprop_<name>` in memory *before* calling `self.app.save()`. `PropertyHolder.xml_properties()` then assigns `element.text = value`, causing `lxml.etree` to raise an unhandled `ValueError: All strings must be XML compatible: Unicode or ASCII, no NULL bytes or control characters`. `QubesDaemonProtocol.respond()` logs `"unhandled exception"` and aborts the client socket without rolling back `dest._qubesprop_<name>`. Because `Qubes.save()` serializes all domains in `self.app.domains` on every save, **every subsequent `self.app.save()` across all of dom0** (creating or removing other qubes, changing preferences, features, tags, or device assignments) fails with the same unhandled `ValueError` until the poisoned property/VM is reset/removed or `qubesd` is restarted.

### Preconditions under Qubes OS defaults and unverified assumptions
- **Preconditions**:
  1. Default Qubes OS policy (`85-admin-backup-restore.policy`) is installed (standard on Qubes OS 4.3 and 4.4).
  2. Either (a) the user runs `qvm-backup-restore --paranoid-mode` on an untrusted backup archive that compromises the untrusted `backup-restore-mgmt` disposable (the exact threat model `--paranoid-mode` and `85-admin-backup-restore.policy` are designed to contain), which then creates a `@tag:backup-restore-in-progress` VM and sends `admin.vm.property.Set+kernelopts` (or `+bootmode`) containing `0x0b`/`0x0c`; or (b) any delegated management qube has `admin.vm.property.Set` permission. (Note: `lxml.etree` rejects `&#x0b;` inside a `qubes.xml` XML 1.0/1.1 document itself, so reaching `admin.vm.property.Set` with `0x0b`/`0x0c` requires code execution inside the `backup-restore-mgmt` disposable or a management qube.)
- **Unverified assumptions**: Whether `qvm-backup-restore --paranoid-mode` cleanup in dom0 automatically removes created `@tag:backup-restore-in-progress` qubes when the restore session aborts (`admin.vm.Remove` is dom0-side; if `backup-restore-mgmt` does not or cannot trigger removal, or if dom0's own `admin.vm.Remove` fails if another operation tries `app.save()` before `domains.__delitem__`, the poisoned domain persists in `qubesd` memory).

### Decisive verification observation
- In a unit or live dom0 test where a caller with `85-admin-backup-restore.policy` rights (a qube tagged `backup-restore-mgmt` acting on a newly created qube tagged `backup-restore-in-progress`) invokes `admin.vm.property.Set` for `kernelopts` or `bootmode` with an ASCII payload containing `0x0b` or `0x0c`:
  - **Before fix**: `admin.vm.property.Set` aborts with an unhandled `ValueError` inside `qubesd`, `dest.kernelopts` / `dest.bootmode` in `qubesd` memory retains the `0x0b`/`0x0c` character, and a subsequent unrelated dom0 management write (such as setting a feature or preference on an unrelated qube) also fails in `app.save()` with `ValueError`.
  - **After fix** (restricting `property.sanitize` string characters to `x in "\t\n\r" or 0x20 <= ord(x) <= 0x7E`): `admin.vm.property.Set` cleanly returns `QubesValueError("Invalid characters in property value")` before `setattr`, `dest`'s in-memory property is unchanged, and subsequent `app.save()` calls succeed.

### Duplicate check (`history.tsv` and `ref/tracker/`)
- **Status**: **Previously identified locally in tracker, NOT fixed upstream in `r44` or `r43`, with new default-policy cross-boundary reachability detail.**
- `ADV:11-LOW-dom0-qubesd-startup-and-save-failures` (`tracker/advisories/02-outside-threat-model-worth-fixing/11-LOW-dom0-qubesd-startup-and-save-failures.md`, section *"A control character in a text property breaks later saves"*) and unsent tracker patch `ref/tracker/patches/verified/post-saturation/pass2-unified/qubes-core-admin-main.patch` (lines 39-55) identify the exact `allowed_set = string.printable` bug in `qubes/__init__.py:property.sanitize`.
- However:
  1. `ADV:11-LOW` explicitly notes *"Neither patch was sent"*, so upstream `r44` and `r43` remain unpatched.
  2. `ADV:11-LOW` classified the defect as outside the threat model assuming only dom0 or an explicitly configured Admin API management qube can call `admin.vm.property.Set`, overlooking that Qubes OS's default `85-admin-backup-restore.policy:20` grants `admin.vm.property.Set * @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0` to the untrusted paranoid-mode backup-restore disposable.

### Comparison against `r43`
- **Present in `r43`**: Yes. `trees/r43/qubes-core-admin/qubes/__init__.py:438-443` has the identical `allowed_set = string.printable` check in `property.sanitize` and `element.text = value` in `PropertyHolder.xml_properties` (`trees/r43/qubes-core-admin/qubes/__init__.py:787`), and `trees/r43/qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:17` grants `admin.vm.property.Set` to `@tag:backup-restore-mgmt` (`QubesVM.kernelopts` is reachable in `r43`; `bootmode` and `appvm_default_bootmode` were added in `r44`).

### Cross-repo variant check (`qubesidx.py similar` & `qubesidx.py query`)
- Ran `qubesidx.py similar 'r44:qubes-core-admin/qubes/__init__.py:property.sanitize'` and `qubesidx.py query 'string.printable control character sanitize XML property value' --tree r44`, plus full-tree grep for `string.printable`:
  1. `qubes-core-admin/qubes/vm/__init__.py:769-779` (`VMProperty.sanitize`): Clean — enforces `validate_name` (`\A[a-zA-Z][a-zA-Z0-9_.-]*\Z` or `""`).
  2. `qubes-core-admin/qubes/api/admin.py:1552` (`QubesAdminAPI.vm_feature_set`): Clean — enforces `re.match(r"\A[\x20-\x7E]*\Z", untrusted_value)`, rejecting `0x0b`/`0x0c`.
  3. `qubes-core-admin/qubes/firewall.py:249-259` (`Comment.__init__`): Clean — enforces `string.ascii_letters + string.digits + ":;,./-_[] "`, rejecting `0x0b`/`0x0c`.
  4. `qubes-core-admin/qubes/device_protocol.py:233-257` (`DeviceSerializer.sanitize_str`) and `qubes-core-admin/qubes/ext/block.py:299-311` (`BlockDevice._sanitize`): Clean — caller character sets use `ascii_letters + digits + punctuation` (no `string.whitespace`).
  5. `qubes-core-admin/qubes/utils.py:571-601` (`validate_label_value`) and `556-569` (`validate_label_name`): Clean — hex `0x[0-9a-fA-F]{6}` and `[A-Za-z0-9-_.]+` whitelists.
  6. `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:449-454` (`GpgServer.log_io`): Clean — explicitly strips `\t`, `\n`, `\r`, `\f` (`0x0c`), and `\v` (`0x0b`) from `string.printable`.
  7. `qubes-core-admin/qubes/backup.py:805`: Uses `c in string.printable and c not in "\r\n%{}"` only when formatting subprocess stderr into an exception message (not written to XML).

### Confidence
- **Confidence**: `high` — the behavior of `property.sanitize` (`string.printable` admitting `0x0b`/`0x0c`), in-memory mutation prior to `self.app.save()` in `QubesAdminAPI._property_set`, `lxml.etree` `ValueError` in `PropertyHolder.xml_properties`, and default policy reachability from `@tag:backup-restore-mgmt` in `85-admin-backup-restore.policy:20` are all directly verified in the `r44` and `r43` source trees.
