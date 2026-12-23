# Bug-Class Sweep Checklist: Q43-D-0082

Target: `qubes-core-admin/qubes/vm/qubesvm.py:334-1223` (`r43`, class `R43D`, 890 lines, 15 functions plus class docstring and 20 `qubes.property`/`qubes.VMProperty` declarations in lines 334-970).

## a. C Memory & Integer Safety (and Length/Integer Bounds in Python)
- **Checked**: All numeric properties (`memory`, `maxmem`, `stubdom_mem`, `vcpus`, `qrexec_timeout`, `shutdown_timeout`, `backup_timestamp` at `qubesvm.py:779-917`), XenStore domid integer parsing (`QubesVM.stubdom_xid` at `qubesvm.py:1007-1021`), libvirt ID return (`QubesVM.xid` at `qubesvm.py:976-994`), and kernel command-line length bounds (`QubesVM.kernelopts` at `qubesvm.py:840-848` vs `QubesVM.bootmode_kernelopts` at `qubesvm.py:1040-1056`).
- **Findings**:
  - `stubdom_xid` checks `stubdom_xid_str is None or not stubdom_xid_str.isdigit()` on `bytes` (`qubesvm.py:1018`, ASCII digits only) before `int(stubdom_xid_str)`.
  - Numeric properties `memory`, `stubdom_mem`, `vcpus`, `qrexec_timeout`, `shutdown_timeout` use `_setter_positive_int` (`> 0`), and `maxmem` uses `_setter_non_negative_int` (`>= 0`). `backup_timestamp` (`qubesvm.py:912-917`) has `type=int` without a non-negative setter (metadata only, no cross-boundary impact).
  - **LEAD (`Q43-D-0082-01`)**: `QubesVM.bootmode_kernelopts` (`qubesvm.py:1040-1056`) does not enforce the 512-character maximum length that `_setter_kernelopts` (`qubesvm.py:84-98`) imposes to stay within the 1024-byte Xen boot ABI command-line limit and guard against off-by-one bugs; untrusted `boot-mode.kernelopts.<mode>` values up to 3,071 bytes (`QDB_MAX_DATA - 1` via `qubes.FeaturesRequest`) or unbounded length (via `admin.vm.feature.Set`) are appended verbatim to `<cmdline>`.

## b. Shared Memory & Double-Fetch / TOCTOU
- **Checked**: XenStore reads in `QubesVM.stubdom_xid` (`qubesvm.py:1007-1021`) and `QubesVM.stubdom_uuid` (`qubesvm.py:996-1005`); libvirt domain state checks in `QubesVM.xid` (`qubesvm.py:976-994`) and `QubesVM.libvirt_domain` (`qubesvm.py:1058-1079`); QubesDB lazy connection in `QubesVM.untrusted_qdb` (`qubesvm.py:1088-1096`).
- **Findings**:
  - `QubesVM.xid` handles `VIR_ERR_NO_DOMAIN` if a VM stops between `is_running()` and `libvirt_domain.ID()`.
  - `QubesVM.stubdom_xid` reads `/local/domain/{xid}/image/device-model-domid` (dom0-owned in XenStore); if `self.xid` transitions to `-1` between `is_running()` and `self.xid`, `xs.read` returns `None` and `stubdom_xid` safely returns `-1`.
  - **Reliability note (non-security)**: In `QubesVM.stubdom_uuid` (`qubesvm.py:998-1005`), if the stubdomain exits between `self.stubdom_xid` and `xs.read("", "/local/domain/{}/vm".format(stubdom_xid))`, `stubdom_uuid` is `None` and `_vm_uuid_re.match(None)` raises `TypeError` instead of returning `""`. Also relies on `assert` (`qubesvm.py:1004`), which is stripped under `python -O`. XenStore `/local/domain/<domid>/vm` is dom0-writable only, and callers (`start()` at `qubesvm.py:1582`, Admin API at `qubes/api/__init__.py:399`) catch `Exception`, so this does not crash `qubesd` or cross a trust boundary.
  - **Reliability note (non-security, fixed in r44)**: In `QubesVM.untrusted_qdb` (`qubesvm.py:1088-1096`), if `self.is_running()` is `True` while the domain's QubesDB socket is absent (e.g., during startup between `libvirt_domain.createWithFlags` at `qubesvm.py:1496` and `start_qubesdb()` at `qubesvm.py:1552`, or after `qubesd` restart when a VM dies), `qubesdb.QubesDB(self.name)` raises unhandled `qubesdb.Error` instead of returning `None` (unlike callers such as `qubes/ext/audio.py:43,166` expect; fixed in `r44` by catching `qubesdb.Error`). Checked `qubes-core-qubesdb/daemon/db-daemon.c:509-552`: a running guest cannot kill its dom0 `qubesdb-daemon` while remaining alive because dom0 reconnects vchan.

## c. Path, Filename & Filesystem Safety
- **Checked**: `QubesVM.dir_path` (`qubesvm.py:1098-1103`), `QubesVM.conf_file` (`qubesvm.py:1105-1107`), `QubesVM.dir_path_prefix` (`qubesvm.py:731`), `QubesVM.kernel` (`qubesvm.py:828-836`), `QubesVM.block_devices` (`qubesvm.py:1081-1086`), `QubesVM.attached_volumes` (`qubesvm.py:1023-1038`).
- **Findings**:
  - `dir_path` joins dom0 constants `qubes.config.qubes_base_dir` and `self.dir_path_prefix` with `self.name`, which is write-once and validated by `qubes/vm/__init__.py:44-95` (`validate_name`: ASCII letter start, `[a-zA-Z0-9_.-]` only, length `<= 31`, cannot be `.`/`..` or contain `/`). No traversal possible.
  - `conf_file` joins `self.dir_path` with literal `"libvirt.xml"` and has zero callers across `r43` and `r44` (`unreachable`).
  - `kernel` uses `_setter_kernel` (blocks `/`) plus `on_property_pre_set_kernel` -> `qubes.app.validate_kernel` (`qubes/app.py:711-736`), which requires `<qubes_kernels_base_dir>/<kernel>/vmlinuz` to exist.

## d. Protocol Framing & Escaping
- **Checked**: `QubesVM.bootmode_kernelopts` (`qubesvm.py:1040-1056`) rendering into `templates/libvirt/xen.xml:65,67,69,71`; `QubesVM.__xml__` (`qubesvm.py:1212-1223`); `QubesVM.__init__` XML migration/volume parsing (`qubesvm.py:1115-1161`); `QubesVM.bootmode` (`qubesvm.py:736-742`) and `QubesVM.kernelopts` (`qubesvm.py:840-848`) via `qubes.property.sanitize` (`qubes/__init__.py:409-443`).
- **Findings**:
  - `templates/libvirt/xen.xml` is rendered through `jinja2.Environment(..., autoescape=True)` (`qubes/app.py:1028-1036`), which HTML/XML-escapes `<`, `>`, `&`, `"`, `'`, blocking QSB-066-style XML injection via `bootmode_kernelopts` or `kernelopts`.
  - `QubesVM.__xml__` constructs `<volume-config>` and child `<volume>` nodes via `lxml.etree.Element` (XML-safe escaping).
  - `qubes.property.sanitize` (`qubes/__init__.py:438`, outside this chunk) accepts `string.printable`, including XML-illegal `\x0b` and `\x0c`, which affects `str` properties without strict character setters (`bootmode`, `kernelopts`) by causing `Qubes.save()` to fail in memory while leaving `qubes.xml` intact on disk; this is already tracked in `ADV:11-LOW-dom0-qubesd-startup-and-save-failures.md` and `audit/phase1/core-admin.md:44`.

## e. Command & Option Injection (Shell/C/Python)
- **Checked**: `QubesVM.bootmode_kernelopts` (`qubesvm.py:1040-1056`), `QubesVM.bootmode` (`qubesvm.py:736-742`), `QubesVM.default_user` (`qubesvm.py:861-869`), `QubesVM.keyboard_layout` (`qubesvm.py:953-960`), `QubesVM.autostart` (`qubesvm.py:895-902`).
- **Findings**:
  - `default_user` is constrained by `_setter_default_user` (`qubesvm.py:123-135`) and `on_property_pre_set_default_user` (`qubesvm.py:1257-1274`, forbids leading `-` and restricts to `[a-zA-Z0-9_.-]`).
  - `keyboard_layout` is constrained by `_setter_kbd_layout` (`qubesvm.py:187-219`: ASCII, exactly 3 `+`-separated fields, alpha layout, strict regexes for variant/options).
  - **LEAD (`Q43-D-0082-01`)**: `QubesVM.bootmode_kernelopts` appends untrusted `boot-mode.kernelopts.<mode>` directly to the end of the Xen `<cmdline>` in `templates/libvirt/xen.xml:65-71` (after `vm.kernelopts_common`, `vm.kernelopts`, and `apparmor=1 security=apparmor` / `selinux=1 security=selinux`), permitting a StandaloneVM/TemplateVM (via `qubes.FeaturesRequest`) or paranoid backup restore (`@tag:backup-restore-mgmt` via `admin.vm.feature.Set`) to override dom0-configured kernel parameters (`apparmor=0`, `selinux=0`, etc.) and exceed the 512-char cmdline limit.
  - **Out-of-chunk sibling noted**: `QubesVM.get_default_user` (`qubesvm.py:2347-2360`, chunk `Q43-D-0084`) reads `boot-mode.default-user.<mode>` without applying `on_property_pre_set_default_user` checks (allowing leading `-` and spaces from `qubes.FeaturesRequest` into `run_service`/`qrexec-client` and `qrexec-daemon`).

## f. Policy, Authorization & State Machine
- **Checked**: `QubesVM` properties (`bootmode`, `guivm`, `audiovm`, `virt_mode`, `installed_by_rpm`, `default_dispvm`, `management_dispvm`, `updateable`, `devices_denied` at `qubesvm.py:736-960`), `QubesVM.__init__` (`qubesvm.py:1115-1197`), `qubes/ext/admin.py`, `qubes-rpc-policy/85-admin-backup-restore.policy`, `qubes-rpc-policy/90-default.policy`.
- **Findings**:
  - `updateable` uses `setter=qubes.property.forbidden` (cannot be modified via Admin API).
  - `guivm` loop prevention is enforced by `qubes/ext/gui.py:67-125`; `devices_denied` is enforced by `qubes/ext/admin.py:203-232` and validated by `_setter_denied_list`.
  - In `r43`, `default_dispvm` (`qubesvm.py:919-925`) and `management_dispvm` (`qubesvm.py:927-935`) lack `setter=qubes.vm.setter_disposable_template` (added in `r44`), so `property.Set` accepts non-disposable-template `LocalVM` values (including `AdminVM`/`dom0`); however, actual disposable creation in `DispVM.from_appvm` (`qubes/vm/dispvm.py:803`) and `DispVM.__init__` (`dispvm.py:328`) still enforces `template_for_dispvms=True`, preventing bypass.
  - In `QubesVM.__init__`, all subclasses (`AppVM`, `DispVM`, `TemplateVM`, `StandaloneVM`) create fresh per-instance `self.volume_config` dicts before calling `super().__init__`, so lines `1132-1155` never mutate class-level dicts; `xml` comes only from dom0 `/var/lib/qubes/qubes.xml`, and `admin.vm.Create.*` (`qubes/api/admin.py:1243-1310`) passes only validated `name`, `label`, and `template`.

## g. Network & Firewall
- **Checked**: Class inheritance `QubesVM(qubes.vm.mix.net.NetVMMixin, qubes.vm.LocalVM)` (`qubesvm.py:336`) and all lines `334-1223`.
- **Findings**: No networking, routing, IP/IPv6, DNS, or firewall rule generation code resides in `qubesvm.py:334-1223` (those live in `qubes/vm/mix/net.py` and `qubes/firewall.py`). Clean for this chunk.

## h. Error Paths & Resource Exhaustion
- **Checked**: `QubesVM.xid` (`976-994`), `QubesVM.stubdom_uuid` (`996-1005`), `QubesVM.stubdom_xid` (`1007-1021`), `QubesVM.attached_volumes` (`1023-1038`), `QubesVM.libvirt_domain` (`1058-1079`), `QubesVM.untrusted_qdb` (`1088-1096`), `QubesVM.close` (`1199-1205`), `QubesVM.__init__` (`1115-1197`), `qubes-core-qubesdb/python/qubesdb.c:481-522`.
- **Findings**:
  - `QubesVM.close` explicitly closes `_qdb_connection` and delegates to `LocalVM.close` (`qubes/vm/__init__.py:441-454`) which removes the event-loop reader and closes `_qdb_connection_watch`. `qdbhandle_dealloc` (`qubesdb.c:514-522`) also calls `qdb_close` when `_qdb_connection` is cleared (`qubesvm.py:1658,2220`), preventing FD leaks.
  - `QubesVM.attached_volumes` (`1023-1038`) would raise `AttributeError`/`KeyError`/`IndexError` on halted domains or non-pool backend domains (e.g. `sys-usb`), but is completely unreachable dead code in `r43` and deleted in `r44`.
  - `QubesVM.stubdom_uuid` (`1004`) and `QubesVM.untrusted_qdb` (`1095`) have minor error-path reliability issues on transient domain/QubesDB teardown/startup races (documented under section b above; `untrusted_qdb` fixed in `r44`).

## i. Historical QSB & Duplicate Check
- **Checked**: `/srv/lanes/qubeswave/history.tsv` (636 entries) and `/srv/lanes/qubeswave/ref/tracker/`.
- **Historical QSBs verified in area**:
  - **QSB-066** (XML injection through libvirt domain configuration): mitigated by `jinja2.Environment(..., autoescape=True)` in `qubes/app.py:1036`, confirmed still active for `xen.xml` including `bootmode_kernelopts`.
  - **QSB-013 / QSB-038 / QSB-047**: VM name validation (`validate_name`), DispVM networking/inheritance — not regressed in `qubesvm.py:334-1223`.
- **Prior tracker items checked**:
  - `ADV:02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md` (`qubes-issues#11358`, `#11412`, `#11414`): covers restore tags, `disp-mgmt-*` naming, and `default_dispvm` pointing at existing disposable templates (closed as intended).
  - `ADV:11-LOW-dom0-qubesd-startup-and-save-failures.md` & `audit/phase1/core-admin.md:44`: covers `\x0b`/`\x0c` in `qubes.property.sanitize` affecting `bootmode`/`kernelopts` save behavior.
  - `QubesOS/qubes-core-admin#1023`: limits the *count* of features in `qubes.FeaturesRequest`, not `boot-mode.kernelopts.*` length or cmdline override in `QubesVM.bootmode_kernelopts`.
- **Result**: `LEAD Q43-D-0082-01` (`QubesVM.bootmode_kernelopts`) is new and has no duplicate in `history.tsv` or `ref/tracker/`.
