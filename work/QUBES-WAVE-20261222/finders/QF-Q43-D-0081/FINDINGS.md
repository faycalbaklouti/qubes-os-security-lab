# Security Audit Findings — Chunk Q43-D-0081

## LEAD Q43-D-0081-01 | qubes-core-admin/qubes/vm/qubesvm.py:84 | _setter_kernelopts accepts XML-illegal control characters (\x0b/\x0c), poisoning dom0 qubesd app.save() system-wide

- **Trust boundary:** `untrusted backup / @tag:backup-restore-mgmt DispVM (or delegated admin-local-rwx GuiVM/mgmt VM) -> dom0 (qubesd)`
- **Call chain:**
  1. Untrusted caller sends `admin.vm.property.Set+kernelopts` targeting a VM it can configure (under default policy `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:17`: `admin.vm.property.Set * @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0`; or a delegated GuiVM/mgmt VM granted `include/admin-local-rwx`).
  2. `qubes-core-admin/qubes/api/admin.py:296-301` (`QubesAdminAPI.vm_property_set`) -> `qubes-core-admin/qubes/api/admin.py:309-319` (`_property_set`).
  3. `qubes-core-admin/qubes/api/admin.py:314` calls `property_def.sanitize(untrusted_newvalue=untrusted_payload)` at `qubes-core-admin/qubes/__init__.py:409-443`, which checks `all(x in string.printable for x in untrusted_newvalue)` (line `438-439`). Because Python's `string.printable` includes ASCII `\x0b` (VT) and `\x0c` (FF), the payload passes.
  4. `qubes-core-admin/qubes/api/admin.py:318` runs `setattr(dest, self.arg, newvalue)` -> `qubes.property.__set__` (`qubes-core-admin/qubes/__init__.py:259-296`) -> `_setter_kernelopts` (`qubes-core-admin/qubes/vm/qubesvm.py:84-98`), which accepts any string with `len(value) <= 512`. No `property-pre-set:kernelopts` handler exists, so `instance._property_init(self, value)` (`qubes-core-admin/qubes/__init__.py:296`) commits the value containing `\x0b` or `\x0c` into `dest._qubesprop_kernelopts` in `qubesd`'s live memory.
  5. `qubes-core-admin/qubes/api/admin.py:319` calls `self.app.save()` -> `qubes-core-admin/qubes/app.py:1223` (`lxml.etree.ElementTree(self.__xml__()).write(...)`) -> `PropertyHolder.xml_properties` (`qubes-core-admin/qubes/__init__.py:787`: `element.text = value`), where `lxml.etree` raises `ValueError: All strings must be XML compatible: Unicode or ASCII, no NULL bytes or control characters`.
  6. `qubes-core-admin/qubes/api/__init__.py:399-410` catches `Exception`, logs a traceback, and aborts the client transport without rolling back `dest._qubesprop_kernelopts`.

- **Attacker-controlled input and vulnerable code:**
  The caller controls the raw payload bytes of `admin.vm.property.Set+kernelopts` (up to `QubesDaemonProtocol.buffer_size = 65536` at `qubes/api/__init__.py:267`). Any payload of length 1..512 containing `\x0b` or `\x0c` passes both `property.sanitize` and `_setter_kernelopts`:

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

  Because `setattr(dest, "kernelopts", newvalue)` mutates `qubesd`'s in-memory state before `self.app.save()` validates XML compatibility via `lxml.etree`, `dest` remains in `self.app.domains` with an XML-unserializable `kernelopts` value. Every subsequent `self.app.save()` call in `qubesd` — triggered by dom0 or any other qube creating/modifying properties, tags, features, firewall rules, or volumes on **any** qube — serializes the full `self.app.domains` tree, hits `dest._qubesprop_kernelopts`, and fails with `ValueError`. Persistent cross-domain denial of service in dom0 `qubesd` lasts until `kernelopts` on the poisoned VM is reset (`admin.vm.property.Reset+kernelopts`), the poisoned VM is removed, or `qubesd` is restarted.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Under default Qubes OS 4.3 policy, ordinary AppVMs cannot call `admin.vm.property.Set`. Triggering across a trust boundary requires either:
    1. The user runs `qvm-backup-restore --paranoid-mode` on an untrusted/malicious backup archive (which compromises the `@tag:backup-restore-mgmt` disposable, allowed by default `85-admin-backup-restore.policy:17` to call `admin.vm.property.Set *` on `@tag:backup-restore-in-progress` VMs), OR
    2. An opt-in delegated management or GUI domain granted `include/admin-local-rwx` for its managed qubes calls `admin.vm.property.Set+kernelopts` on one of its own managed qubes to break `app.save()` globally for all other qubes on the system (including dom0-managed qubes outside its scope).
  - Unverified assumption: in `--paranoid-mode`, whether dom0's `qvm-backup-restore` cleanup path removes a newly created `@tag:backup-restore-in-progress` VM if the restore aborts (note that `qvm-backup-restore` lives in `qubes-core-admin-client`, which is not present in `/srv/lanes/qubeswave/trees/r43`). Even if cleanup removes the VM on abort, a malicious `backup-restore-mgmt` can ignore the error from the poisoned `admin.vm.property.Set+kernelopts` call and return exit status 0 so dom0 keeps the restored VM and immediately fails when trying to remove its `backup-restore-in-progress` tag and save `qubes.xml`.

- **Decisive verification observation:**
  1. Invoke `admin.vm.property.Set+kernelopts` on a test VM `vm1` with an ASCII payload containing `\x0b` (for example `a\x0bb`). Observe that `qubesd` fails during `app.save()` with `ValueError: All strings must be XML compatible...` while `vm1.kernelopts` in memory has been mutated to `"a\x0bb"`.
  2. Immediately invoke an unrelated state-saving Admin API call on a different VM `vm2` (for example `admin.vm.tag.Set` or `admin.vm.property.Set` with a valid value). Observe that the unrelated call also fails in `app.save()` with the same `ValueError` and `qubes.xml` on disk is not updated.
  3. After rejecting control characters outside `[\x20-\x7e]` in `property.sanitize` (and/or `_setter_kernelopts`), repeat step 1 and observe `QubesValueError` / `QubesPropertyValueError` with `vm1.kernelopts` unchanged and step 2 succeeding cleanly.

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  **Already tracked (not yet submitted upstream / unfixed).** Matches `ADV:11-LOW-dom0-qubesd-startup-and-save-failures` in `/srv/lanes/qubeswave/history.tsv:153`, `/srv/lanes/qubeswave/ref/tracker/audit/phase1/core-admin.md:35-46` (M3), `/srv/lanes/qubeswave/ref/tracker/verification/03-fable-5-2-adversarial-did-and-vpn-review.md:33` (D5.2, confirmed), and `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/11-LOW-dom0-qubesd-startup-and-save-failures.md`. Listed as not sent upstream in `/srv/lanes/qubeswave/ref/tracker/docs/not-sent-accounting-2026-12-12.md:83`. Note that the prior tracker write-up framed it as requiring dom0/explicit Admin API rights, whereas default `85-admin-backup-restore.policy:17` also exposes it during `--paranoid-mode` backup restore of an untrusted backup.

- **Other tree (`r44`) status:**
  **Present in `r44`.** Both `/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/vm/qubesvm.py:84-98` (`_setter_kernelopts`) and `/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/__init__.py:409` (`property.sanitize` using `allowed_set = string.printable`) contain the identical vulnerable code.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 10 r43:qubes-core-admin/qubes/vm/qubesvm.py:_setter_kernelopts` checked hits:
    1. `qubes-core-admin/qubes/vm/qubesvm.py:_setter_kernel` (lines 69-81) — safe at runtime because `on_property_pre_set_kernel` (`qubesvm.py:1276-1279`) -> `validate_kernel` (`app.py:711-736`) requires `vm-kernels/<kernel>/vmlinuz` to exist on disk before commit.
    2. `qubes-core-admin/qubes/vm/qubesvm.py:_setter_kbd_layout` (lines 188-219) — safe; strict anchored regex allowlist rejects `\x0b`/`\x0c`.
    3. `qubes-core-admin/qubes/app.py:on_property_pre_set_default_kernel` (lines 1836-1842) / `validate_kernel` (lines 711-735) — safe; validates on-disk kernel directory before commit.
    4. `qubes-core-admin/qubes/vm/qubesvm.py:_default_kernelopts`, `QubesVM.kernelopts_common`, `QubesVM.bootmode_kernelopts` — getters, not setters.
  - `qubesidx.py query --tree r43 -k 10 "property sanitize string.printable XML control characters setter without character validation"` checked hits:
    1. `qubes-core-admin/qubes/__init__.py:property.sanitize` (lines 409-443) — **root cause** (`allowed_set = string.printable` at line 438 instead of `[\x20-\x7e]` as used in `admin.vm.feature.Set` at `qubes/api/admin.py:1184`).
    2. `qubes-core-admin/qubes/vm/__init__.py:VMProperty.sanitize` (lines 733-743) — safe; calls `validate_name`.
    3. `qubes-core-admin/qubes/device_protocol.py:DeviceSerializer.sanitize_str` (lines 233-257) — safe; takes explicit `allowed_chars` set.
    4. `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:USBDevice._sanitize` (lines 324-360), `qubes-core-admin/qubes/ext/block.py:BlockDevice._sanitize` (lines 294-306), `qubes-core-qrexec/qrexec/utils.py:_sanitize_name`/`_sanitize_char`, `qrexec-daemon.c:sanitize_name`, `qubes-gui-daemon/gui-daemon/xside.c:sanitize_string_from_vm`, `qubes-linux-utils/qrexec-lib/pack.c:sanitize_remote_filename` — distinct explicit allowlists, not affected by `string.printable`.
  - Direct scan of all non-test `qubes.property(..., type=str)` definitions in `qubes-core-admin/qubes/` found **4 sibling properties** affected by the same `property.sanitize` `string.printable` gap (no character-filtering setter or pre-set handler):
    - `qubes-core-admin/qubes/vm/qubesvm.py:736` (`QubesVM.bootmode`, outside this chunk; also reachable via `85-admin-backup-restore.policy:17`)
    - `qubes-core-admin/qubes/vm/templatevm.py:52` (`TemplateVM.appvm_default_bootmode`; reachable via `85-admin-backup-restore.policy:17` when restoring a TemplateVM)
    - `qubes-core-admin/qubes/vm/remotevm.py:42` (`RemoteVM.transport_rpc`; reachable via delegated `admin-local-rwx`)
    - `qubes-core-admin/qubes/vm/remotevm.py:49` (`RemoteVM.remote_name`; reachable via delegated `admin-local-rwx`)

- **Confidence:** `high`
  **Why:** Directly verified in Python that `"\x0b"` and `"\x0c"` are members of `string.printable` (passing `qubes/__init__.py:438-439`), pass `_setter_kernelopts` (`qubesvm.py:84-98`), are committed by `PropertyHolder._property_init` (`qubes/__init__.py:296`) before `app.save()` (`qubes/api/admin.py:319`), and immediately raise `ValueError` in `lxml.etree.Element.text` (`qubes/__init__.py:787`), which is caught without rollback (`qubes/api/__init__.py:399`); also independently confirmed in prior tracker verification (`D5.2`).
