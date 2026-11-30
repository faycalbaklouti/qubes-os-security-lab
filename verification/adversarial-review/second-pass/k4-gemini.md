# Cluster K4 Hostile Verification — Gemini Lane

## Verdict Table

| Claim | Defect at HEAD (Y/N/PARTIAL, file:line@sha) | Installed tag affected | Attacker & preconditions | Common install? | Published evidence level | Patch verdict | Verdict | Severity | One-line reason |
|---|---|---|---|---|---|---|---|---|---|
| XSW-07 | PARTIAL (`qubes_config/global_config/usb_devices.py:270,632-640@61f1abe`; `qubes-rpc-dom0/policy.RegisterArgument:67,130-148@662cbf0`) | Yes (`qubes-desktop-linux-manager` `v4.3.26` `usb_devices.py:269,631-639@04cf426`; `qubes-ctap` not installed) | Compromised `sys-usb` after user installs `qubes-ctap` and enables Global Config U2F with `register_some_radio` (plus compromised target VM for any covert channel) | No | SOURCE | BROKEN / REGRESSED (`937e8d2` emits `target=str(vm)` rejected by `load_rules_for_usb_qube()` at `usb_devices.py:488`, breaking UI reload and 2 upstream tests) | MOVE-OUT-OF-QSB (`advisories/02-outside-threat-model-worth-fixing/`) | LOW | `sys-usb -> @anyvm` is intentional upstream U2F design (`u2f.Authenticate` only flows `<vm> -> sys-usb`, never `sys-usb -> vault`), `90-default.policy:32-33` already neutralizes the `deny_all_policy` typo, and the patch breaks Global Config reload. |
| XSW-08 | Y (`qui/decorators.py:306@61f1abe`, `qui/tools/qubes_device_agent.py:162@61f1abe`, `qui/devices/actionable_widgets.py:487,502,553-559@61f1abe`, `qubes_config/global_config/device_attachments.py:742-753@61f1abe`) | Yes (`qubes-desktop-linux-manager` `v4.3.26` `actionable_widgets.py:486,501,552-558@04cf426`; `qubes-usb-proxy` `v4.3.6` `core3ext.py:128-130@207cf66`) | Compromised `sys-usb` or malicious USB descriptor containing `<`/`>`/`&` and `\x20` spaces; admin views Devices Tray, Ask-to-Attach dialog, or Global Config | Yes | HARNESS | INCOMPLETE (`0fdf7f8` + `937e8d2` miss `actionable_widgets.py:487,502` and `qui/tray/domains.py:254`, and bundle regressed XSW-07) | MOVE-OUT-OF-QSB (`advisories/02-outside-threat-model-worth-fixing/`) | LOW | USB descriptors with `<>&` do reach `Gtk.Label.set_markup()`, but Pango markup only alters font/color styling (or blanks one label) on strings the USB device already controls, with no code/file/network primitives. |
| DOM0-BOM-03 | PARTIAL (`qubesmanager/qvm_template_gui.py:214,623-625,802-806@d7d1016`; `qubesadmin/tools/qvm_template.py:621-685@5b0fa85`) | Yes (`qubes-manager` `v4.3.25-1` `qvm_template_gui.py:214,624-626,819-823@15f8d8e`; `python3-qubesadmin` `v4.3.36@57a4b6c`) | Compromised `UpdateVM` or untrusted repo mirror; admin opens `qubes-template-manager` in `dom0` | Yes | HARNESS | INCOMPLETE (`f9149d4` + `17cf778` escape `Template.description` but leave `setHtml(status_text)` at `line 623` and `stderr` at `line 805` unescaped) | MOVE-OUT-OF-QSB (`advisories/02-outside-threat-model-worth-fixing/`) | LOW | `name`/`evr`/`reponame`/`licence` are already regex-sanitized in `qvm_template.py`, Qt6 caps `QImageReader` to 256 MB in offline `dom0`, and unescaped `_description` only enables cosmetic info-pane spoofing prior to GPG-verified install. |
| DOM0-BOM-05 | Y (`qubesmanager/restore.py:80-82,206,235,285-290@d7d1016`) | Yes (`qubes-manager` `v4.3.25-1` `restore.py:80-82,205,234,284-289@15f8d8e`) | Crafted backup archive opened by admin in non-paranoid `dom0` `qubes-backup-restore` GUI instead of documented `qvm-backup-restore --paranoid-mode` | No | SOURCE | INCOMPLETE (`f9149d4` escapes `err_msg` and `update_log` but misses `restore.py:206` `QMessageBox.warning` and `restore.py:235` `confirm_text_edit.setText`) | MOVE-OUT-OF-QSB (`advisories/02-outside-threat-model-worth-fixing/`) | LOW | Unescaped HTML in `dom0` backup-restore error logs is purely cosmetic and sits on the non-paranoid GUI path already outside Qubes's untrusted-backup boundary. |
| DOM0-BOM-08 | Y (`qubesmanager/utils.py:480-483@d7d1016`; `qubesmanager/mount_for_backup.sh:8,20-29@d7d1016`) | Yes (`qubes-manager` `v4.3.25-1` `utils.py:480-483@15f8d8e`) | Compromised backup/CDROM AppVM returning `..` from `qubes.SelectFile`/`SelectDirectory` when queried by `dom0` GUI | Yes | HARNESS | PARTIAL / OK (`f9149d4` cleanly raises `ValueError` via `PurePosixPath.parts`; leaves unused `mount_for_backup.sh` installed) | MOVE-OUT-OF-QSB (`advisories/02-outside-threat-model-worth-fixing/`) | INFO | Zero security impact: `get_path_from_vm()` is never called for `dom0`, the returned path is used inside the same VM that supplied it, `dom0` runs without `python -O`, callers already catch `Exception`, and `mount_for_backup.sh` has zero callers. |
| DOM0-REM-02 | Y (`qubessalt/__init__.py:145-160,345-356@f3619c8`) | PARTIAL / Yes (`qubes-mgmt-salt` `v4.2.4` `qubessalt/__init__.py:138-152@1dbe078`, which lacks `unmask=True`) | Admin creates custom same-class VMs sharing a 21-char prefix, runs multi-target `qubesctl` manually, wins domain reuse race, and untrusted VM exploits `salt-ssh` in `disp-mgmt-*` | No | HARNESS | FAILS ON INSTALLED TAG / PARTIAL (`adf8950` passes on `origin/main` but `git apply --check` fails on shipped `v4.2.4@1dbe078` and keeps `domains[name]` reuse) | MOVE-OUT-OF-QSB (`advisories/02-outside-threat-model-worth-fixing/`) | LOW | Default updates (`qubes-vm-update`) never use `disp-mgmt-*`, `qubesctl:100-117` strictly finishes `TemplateVM` (`whonix-workstation-18`) before `AppVM` (`whonix-workstation-18-dvm`), and shipped `v4.2.4` does not pass `unmask=True`. |
| DOM0-REM-03 | Y (`rpm_spec/qubes-repo-templates.spec.in:26@40d5fc1`) | Yes (`qubes-repo-templates` `v4.3.2` `rpm_spec/qubes-repo-templates.spec.in:26@0dd6655`) | Admin edits `/etc/qubes/repo-templates/qubes-templates.repo` (e.g. `.onion` URLs or community repo state) and later upgrades `qubes-repo-templates` RPM in `dom0` | No | LIVE-PARTIAL | FAILS ON INSTALLED TAG (`1a51cd0` is clean on `origin/main` but `git apply --check` fails on shipped `v4.3.2@0dd6655` context) | MOVE-OUT-OF-QSB (`advisories/02-outside-threat-model-worth-fixing/`) | LOW | Real RPM `%config(noreplace)` omission, but `.onion` template repos only function when `updatevm` is `sys-whonix`, so reverting to `https://yum.qubes-os.org` still transits Tor via `sys-whonix` without leaking the user's real IP. |
| XSW-11 | PARTIAL (`network/qvm-connect-tcp:17@573c5c0`; `dom0` `qubes-rpc/qubes.ConnectTCP:5@afb1946`) | Yes (`qubes-core-agent-linux` `v4.3.48` `network/qvm-connect-tcp:17@e1cf558`; `qubes-core-dom0` `v4.3.53@16d5a73`) | Compromised VM + custom `qubes.ConnectTCP` policy with port-specific `+port deny` ahead of `* allow` targeting `dom0` (VM targets reject non-canonical ports in C) | No | HARNESS | BUGGY / INCOMPLETE (`a36974c` uses unbounded `^[1-9][0-9]*$` so 64-bit Bash wrap accepts `18446744073709551638` = `2^64+22`, and leaves `$DOMAIN` unvalidated) | DOWNGRADE | LOW | `qvm-connect-tcp` is a client-side wrapper inside the untrusted VM (not a trust boundary), VM targets enforce strict C `validate_port()` (`libqrexec/exec.c:704-720`), `dom0` requires a contrived blacklist-before-wildcard policy, and the `qvm-connect-tcp` patch overflows at `2^64`. |
| XSW-12d | Y (`99-qubes-tor-hook.rules:1@c1a9dc8`) | None (`qubes-app-linux-tor` last tagged `v0.1.14` / `R4.0`, unmaintained since 2015/2020, absent from Qubes 4.3.2) | None in Qubes OS 4.3.2 (dead R3.x/R4.0 package replaced by Whonix) | No | SOURCE | MOOT / SUBOPTIMAL (`8628a06` patches an abandoned R3/R4.0 repo not shipped in 4.3.2, and `try-restart` skips stopped `RemainAfterExit=no` units) | REFUTED | INFO | `qubes-app-linux-tor` (`README.md:4@c1a9dc8`) is officially unmaintained since 2015/2020 and is neither built for nor shipped in Qubes OS 4.3.2. |

## Per-Claim Notes

### XSW-07
- **Upstream HEAD & Tag:** `qubes-desktop-linux-manager` `qubes_config/global_config/usb_devices.py:270,632-640@61f1abe` (`v4.3.26:269,631-639@04cf426`):
  `270: policy.RegisterArgument +u2f.Register @anyvm @anyvm deny`
  `633: self.policy_manager.new_rule(service=self.POLICY_REGISTER_POLICY, argument=f"+{self.AUTH_POLICY}", source=str(sys_usb), target="@anyvm", action="allow target=dom0")`
- **Upstream Design Comparison:** `qubes-app-u2f` `README.markdown:48@c3e581b` explicitly prescribes `sys-usb $anyvm allow,target=dom0` (and `qubes-ctap-dom0.spec.in:30-40@c3e581b` installs zero policy files on Fedora >= 37). `qubes-core-qrexec` `qubes-rpc-dom0/policy.RegisterArgument:64@662cbf0` writes `u2f.Authenticate +<arg> <frontend> sys-usb allow`, which only permits `<frontend> -> sys-usb` (never `sys-usb -> vault`).
- **`deny_all_policy` Typo Impact:** Real typo (`+u2f.Register` instead of `+u2f.Authenticate`), but zero effect in standard 4.3.2 installs: saving `deny_all_policy` overwrites `50-config-u2f.policy` (removing the `allow` rule), `90-default.policy:32-33` already denies `policy.RegisterArgument *`, and `u2f.Authenticate * @anyvm @anyvm deny` at priority 50 blocks priority-60 registered arguments.
- **Patch Regression:** `qubes-desktop-linux-manager.patch` (`937e8d2`) writes `target=str(vm)`, but `load_rules_for_usb_qube()` (`usb_devices.py:488-490@61f1abe`) enforces `if rule.target not in [str(usb_qube), "@anyvm"]: self.error_handler.add_error(rule)`, immediately flagging its own saved policy as invalid on `save() -> _initialize_data()` and breaking `test_u2f_save_disable` and `test_u2f_handler_save_complex_2`.

### XSW-08
- **Upstream HEAD & Tag:** `qubes-desktop-linux-manager` `qui/devices/actionable_widgets.py:487,502,553-559@61f1abe` (`v4.3.26:486,501,552-558@04cf426`), `qui/tools/qubes_device_agent.py:135-139,162@61f1abe`, `qui/decorators.py:306@61f1abe`, `qubes_config/global_config/device_attachments.py:742-753,869@61f1abe`:
  `162: self._device_label.set_markup(device_name)` / `487: self.device_label.set_markup(device.name)` / `559: self.device_label.set_markup(label_markup)`
- **Dom0 Sanitisation Check:** `BlockDevice._sanitize` (`qubes/ext/block.py:111-113@afb1946`) strips `<>&`, but `USBDevice` (`qubesusbproxy/core3ext.py:128-130,315-345@e15ab90`, `v4.3.6@207cf66`) decodes `\x20` to spaces and allows `string.punctuation + " "`, and `DeviceSerializer.ALLOWED_CHARS_PARAM` (`qubes/device_protocol.py:74-77@afb1946`, `v4.3.53@16d5a73`) allows `<>&"`.
- **Realistic Effect & Patch Check:** Realistic impact is strictly LOW cosmetic Pango text styling (`<b>`, `<span>`) or blanking one label on invalid XML (`&`, e.g. `AT&T`) — USB devices already control their plain-text product/manufacturer strings and `VMInfoBox` separately renders VM identity. `qubes-desktop-linux-manager.patch` misses `actionable_widgets.py:487` (`DeviceHeaderWidget`), `502` (`device.parent`), and `qui/tray/domains.py:254`.

### DOM0-BOM-03
- **Upstream HEAD & Tag:** `qubes-manager` `qubesmanager/qvm_template_gui.py:174-177,214,623-625,802-806@d7d1016` (`v4.3.25-1:174-177,214,624-626,819-823@15f8d8e`):
  `174: text = tr("<b>Template name:</b> ") + self.template_name + '<br>' ... 214: text += self._description`
  `623: self.textEdit.setHtml(status_text.replace("\n", "<br />") + "<br /><font color='red'>ERROR PERFORMING OPERATION</font>")`
- **Dom0 Sanitisation Check:** `qubes-core-admin-client` `qubesadmin/tools/qvm_template.py:621-685@5b0fa85` (`v4.3.36@57a4b6c`) strictly regex-validates `name`, `epoch`, `version`, `release`, `reponame`, `buildtime`, and `licence` (`\A[A-Za-z0-9._+()-]*\Z`), leaving only ASCII `description` (`line 649`) and 1 KiB `stderr` (`line 623`) unescaped.
- **Realistic Effect & Patch Check:** Qt6 caps `QImageReader` allocation to 256 MB by default (refuting multi-GB pixmap claims) and `dom0` has no network for file exfiltration; impact is cosmetic RichText spoofing in the Template Manager info panel before `dom0` GPG-verified RPM install. `qubes-manager.patch` fixes `Template.description` but leaves `line 623` (`setHtml`) and `line 805` (`stderr`) unescaped.

### DOM0-BOM-05
- **Upstream HEAD & Tag:** `qubes-manager` `qubesmanager/restore.py:80-82,206,235,285-290@d7d1016` (`v4.3.25-1:80-82,205,234,284-289@15f8d8e`):
  `80: self.msg = '<br />'.join(err_msg)` -> `81: self.msg = '<b><font color="red">{0}</font></b><br />'.format(...) + self.msg`
  `286: output = '<font color="red">{0}</font>'.format(log_record.getMessage())` -> `290: self.append_output(output)`
- **Threat Model & Preconditions:** Qubes OS explicitly requires `qvm-backup-restore --paranoid-mode` (CLI DispVM) for untrusted backups; `qubes-backup-restore` GUI runs `BackupRestore` directly in `dom0` for trusted backups.
- **Realistic Effect & Patch Check:** Even if a user verifies an untrusted archive in the GUI, impact is purely cosmetic HTML formatting inside offline `dom0` error dialogs/logs. `qubes-manager.patch` (`f9149d4`) escapes `restore.py:80,286,289` (and contains zero behavioral tests for `restore.py`), while leaving `restore.py:206` (`QMessageBox.warning`) and `restore.py:235` (`confirm_text_edit.setText`) unpatched.

### DOM0-BOM-08
- **Upstream HEAD & Tag:** `qubes-manager` `qubesmanager/utils.py:480-483@d7d1016` (`v4.3.25-1:480-483@15f8d8e`) and `qubesmanager/mount_for_backup.sh:8,20-29@d7d1016`:
  `480: if path_re.fullmatch(untrusted_path):` / `481: assert '../' not in untrusted_path` / `482: assert '\0' not in untrusted_path`
- **Reachability & Boundary Analysis:** `backup_utils.py:84@d7d1016` never calls `get_path_from_vm()` when `vm` is `dom0` (it uses local `QFileDialog`); for an AppVM, `new_path` is only passed back to that same AppVM (`qubes.Backup`/`Restore` or `cdrom:vm:path`), never opened in `dom0`. Furthermore, `dom0` GUI entrypoints use `#!/usr/bin/python3` (no `-O`), both callers (`backup_utils.py:119`, `bootfromdevice.py:193`) catch `except Exception:`, and `mount_for_backup.sh` has zero callers anywhere in Qubes.
- **Verdict & Patch Check:** Pure code-hygiene cleanup (the tracker's own `dom0-bom-remaining-tcb.md:39` rated it `LOW / Tier 2 Non-QSB`, contradicting its inclusion in QSB `03-HIGH`). `qubes-manager.patch` cleanly replaces `assert` with `ValueError` on `PurePosixPath.parts` while leaving dead `mount_for_backup.sh` installed.

### DOM0-REM-02
- **Upstream HEAD & Tag:** `qubes-mgmt-salt` `qubessalt/__init__.py:145-151,345-356@f3619c8` (`v4.2.4:138-144@1dbe078`):
  `145: name = 'disp-mgmt-{}'.format(self.vm.name)` / `147: if len(name) > 31: name = name[:31]` / `150: dispvm = self.app.domains[name]`
- **Default 4.3 Reachability & Tag Discrepancy:** Default Whonix installs define `whonix-workstation-18` (`TemplateVM`, 21 chars) and `whonix-workstation-18-dvm` (`AppVM`, 25 chars), **but default tooling never salts them in parallel**: `qubes-vm-update` (`qubes-core-admin-linux/vmupdate`) never uses `qubessalt`/`disp-mgmt-*`, and `qubesctl:100-117@f3619c8` joins the entire `TemplateVM` pool (killing `disp-mgmt-whonix-workstation-18` in `finally:`) before starting the non-`TemplateVM` pool. Also, shipped `v4.2.4@1dbe078` (`lines 87-90`) does **not** pass `unmask=True` (added post-`4.2.4` on `origin/main`).
- **Patch Check:** `qubes-mgmt-salt.patch` (`adf8950`) appends `secrets.token_hex(4)` (`<=31` chars) and passes on `origin/main`, **but `git apply --check` fails on shipped `v4.2.4@1dbe078`** and retains the `self.app.domains[name]` reuse branch.

### DOM0-REM-03
- **Upstream HEAD & Tag:** `qubes-repo-templates` `rpm_spec/qubes-repo-templates.spec.in:25-26@40d5fc1` (`v4.3.2:25-26@0dd6655`):
  `25: %files` / `26: %attr(664, root, qubes) /etc/qubes/repo-templates/qubes-templates.repo`
- **Threat Model & Impact Analysis:** Confirmed missing `%config(noreplace)` in RPM `%files`, so upgrading `qubes-repo-templates` in `dom0` resets `/etc/qubes/repo-templates/qubes-templates.repo`. However, `qvm-template` executes `qvm-template-repo-query` (`qubes-core-agent-linux:qubes-rpc/qvm-template-repo-query:77-95@573c5c0`) inside `UpdateVM`: `.onion` URLs only resolve when `updatevm` is `sys-whonix`, meaning a reset back to `https://yum.qubes-os.org` **still routes over Tor through `sys-whonix`** (HTTPS over Tor exit rather than `.onion`, with zero real-IP leak).
- **Patch Check:** `qubes-repo-templates.patch` (`1a51cd0`) is minimal and correct on `origin/main@40d5fc1`, **but `git apply --check` fails on shipped `v4.3.2@0dd6655`** due to `RPM-GPG-KEY-qubes-devel-primary` context added after `v4.3.2`.

### XSW-11
- **Upstream HEAD & Tag:** `qubes-core-agent-linux` `network/qvm-connect-tcp:16-18,39@573c5c0` (`v4.3.48:16-18,39@e1cf558`) and `qubes-core-admin` `qubes-rpc/qubes.ConnectTCP:5-6@afb1946` (`v4.3.53:5-6@16d5a73`):
  `16: check_port() { [[ "$1" -ge 1 ]] && [[ "$1" -le 65535 ]] }`
- **Boundary & Preconditions:** `qvm-connect-tcp` runs *inside the client VM* as a local CLI helper — a compromised VM invokes `qrexec-client-vm` directly and never crosses `qvm-connect-tcp`. All VM targets enforce C `validate_port()` (`qubes-core-qrexec` `libqrexec/exec.c:704-720,892@662cbf0`), which rejects leading zeros and `+`. Only `dom0` (`qubes-rpc/qubes.ConnectTCP`) uses Bash + `socat` (verified `socat` connects on `00<port>` and `+<port>`), reachable only if an admin writes a contrived `+22 deny` before `* allow` rule targeting `dom0`.
- **Patch Bug Found:** `qubes-core-agent-linux.patch` (`a36974c`) wrote `[[ "$1" =~ ^[1-9][0-9]*$ ]] && (( 10#$1 >= 1 && 10#$1 <= 65535 ))` without `{0,4}`, so 64-bit signed overflow in Bash accepts `18446744073709551638` (`2^64 + 22`, verified in scratch!), and `$DOMAIN` at line 39 remains unvalidated.

### XSW-12d
- **Upstream HEAD & Tag:** `qubes-app-linux-tor` `99-qubes-tor-hook.rules:1@c1a9dc8` (latest tag `v0.1.14` / `R4.0`):
  `1: SUBSYSTEMS=="xen", KERNEL=="eth*", ACTION=="add", RUN+="/bin/systemctl --no-block qubes-tor.service"`
- **Shipped Status in Qubes 4.3.2:** `qubes-app-linux-tor` (`README.md:4@c1a9dc8`, commit `c1a9dc8` in April 2020; last release `0.1.14` in Dec 2015 for Fedora 23/Debian Jessie) explicitly states `**This package is not maintained anymore, use Whonix for similar functionality**`, lacks `.qubesbuilder`, and is completely absent from Qubes OS 4.3.2 repositories and templates.
- **Patch Check:** `qubes-app-linux-tor.patch` (`8628a06`) is moot for Qubes 4.3.2 (and `try-restart` is a no-op if `qubes-tor.service` with `RemainAfterExit=no` stopped when the prior uplink detached, whereas `restart` is already gated by `ConditionPathExists=/var/run/qubes-service/qubes-tor`); `03-HIGH` lines 9-10 should drop `qubes-app-linux-tor`.

## PoC Recipes for the Live Lab

All recipes below are benign administrative/QA verification checks comparing pre-fix vs post-fix behavior on the live Qubes 4.3.2 lab without destructive side effects.

### 1. XSW-07 — Verify `deny_all_policy` Fallthrough & `U2FPolicyHandler` Patch Self-Rejection
- **In `dom0` (verify `90-default.policy` already blocks `policy.RegisterArgument+u2f.Authenticate` when U2F is disabled):**
  ```bash
  qrexec-policy-exec --just-evaluate sys-usb personal policy.RegisterArgument+u2f.Authenticate
  # Observable: exits non-zero (denied by /etc/qubes/policy.d/90-default.policy:32-33 even with no +u2f.Authenticate rule in 50-config-u2f.policy)
  ```
- **In `dom0` (verify `qubes-desktop-linux-manager.patch` `937e8d2` regression in `load_rules_for_usb_qube`):**
  ```bash
  python3 -c '
  from qrexec.policy.parser import StringPolicy
  p = StringPolicy(policy={"50-config-u2f": "u2f.Register * personal sys-usb allow\npolicy.RegisterArgument +u2f.Authenticate sys-usb personal allow target=dom0\n"})
  bad = [str(r) for r in p.rules if r.target not in ["sys-usb", "@anyvm"]]
  print("RULES_FLAGGED_AS_ERROR_BY_LINE_488:", bad)
  '
  # Observable on patched rule format: RULES_FLAGGED_AS_ERROR_BY_LINE_488 is non-empty (regression); empty only when load_rules_for_usb_qube() is updated to accept per-VM targets on POLICY_REGISTER_POLICY.
  ```

### 2. XSW-08 — Verify Unescaped `&` / Markup Handling in `dom0` Device Widgets
- **In `sys-usb` (benign diagnostic USB QubesDB entry containing `&` like a vendor name `AT&T`):**
  ```bash
  qubesdb-write /qubes-usb-devices/99_1/desc '0000:0000 AT&T\x20Corp Demo_Device 0001'
  qubesdb-write /qubes-usb-devices/99_1/usb-ver '2'
  qubesdb-write /qubes-usb-devices/99_1/interfaces '030000'
  ```
- **In `dom0` (check GTK `Label.set_markup` parse warning vs escaped rendering, then clean up in `sys-usb`):**
  ```bash
  python3 -c '
  import gi; gi.require_version("Gtk", "3.0"); from gi.repository import Gtk, GLib
  import qubesadmin; app = qubesadmin.Qubes()
  desc = app.domains["sys-usb"].devices["usb"]["99_1"].description
  lbl = Gtk.Label(); lbl.set_markup(desc)
  print("UNESCAPED_LABEL_TEXT:", repr(lbl.get_text()))
  lbl.set_markup(GLib.markup_escape_text(desc))
  print("ESCAPED_LABEL_TEXT:", repr(lbl.get_text()))
  '
  # Clean up in sys-usb: qubesdb-rm /qubes-usb-devices/99_1/
  # Binary observable: before fix, Pango emits markup parse warning on "AT&T" and UNESCAPED_LABEL_TEXT is ''; after GLib.markup_escape_text() across both MainDeviceWidget and DeviceHeaderWidget, ESCAPED_LABEL_TEXT preserves 'HID: AT&T Corp 0001'.
  ```

### 3. DOM0-BOM-03 & DOM0-BOM-05 — Verify Qt RichText Escaping in `qubes-manager`
- **In `dom0` (benign diagnostic rendering check on `Template.description`):**
  ```bash
  python3 -c '
  from qubesmanager.qvm_template_gui import Template
  t = Template({"status":"available","name":"fedora-44-xfce","buildtime":"2026-01-01 00:00:00","installtime":"","epoch":"0","version":"4.3.0","release":"1","reponame":"qubes-templates-itl","size":"1048576","license":"GPLv2+","description":"<b>DIAGNOSTIC_TAG</b>"})
  print("RAW_TAG_PRESENT:", "<b>DIAGNOSTIC_TAG</b>" in t.description)
  '
  # Binary observable: RAW_TAG_PRESENT is True before fix and False (&lt;b&gt;DIAGNOSTIC_TAG&lt;/b&gt;) after fix.
  ```

### 4. DOM0-REM-02 — Verify `qubesctl` Phase Serialization vs Same-Class 21-Char Prefix Collision
- **In `dom0` (confirm `whonix-workstation-18` and `whonix-workstation-18-dvm` are in separate `qubesctl` phases, while two same-class clones share `disp-mgmt-*` before fix):**
  ```bash
  python3 -c '
  import qubesadmin
  app = qubesadmin.Qubes()
  for n in ("whonix-workstation-18", "whonix-workstation-18-dvm"):
      if n in app.domains:
          vm = app.domains[n]
          print(n, "klass=", vm.klass, "trunc=", ("disp-mgmt-" + vm.name)[:31])
  '
  # Binary observable: whonix-workstation-18 is TemplateVM and whonix-workstation-18-dvm is AppVM (serialized by qubesctl:100-117). After applying a 4.2.4-rebased random-suffix patch, two concurrent ManageVM calls on same-class 21-char-prefix VMs allocate distinct disp-mgmt-<prefix>-<hex8> domains.
  ```

### 5. DOM0-REM-03 — Verify RPM `%config(noreplace)` Flag on `qubes-templates.repo`
- **In `dom0`:**
  ```bash
  rpm -q --qf '[%{FILENAMES} flags=%{FILEFLAGS:fflags}\n]' qubes-repo-templates | grep qubes-templates.repo
  # Binary observable: before fix prints "flags=" (empty, file overwritten on package upgrade); after rebuilding RPM with %config(noreplace), prints "flags=cn" (config + noreplace, preserving edits).
  ```

### 6. XSW-11 — Verify VM C Rejection, `dom0` `qubes.ConnectTCP`, and `qvm-connect-tcp` 64-Bit Overflow
- **In `personal` (verify `qvm-connect-tcp` port validation on `0022` and `2^64 + 22`):**
  ```bash
  bash /usr/bin/qvm-connect-tcp "22222:vault:0022"
  bash /usr/bin/qvm-connect-tcp "22223:vault:18446744073709551638"
  # Binary observable: unpatched accepts 0022; published patch (a36974c) rejects 0022 (rc=1) but STILL accepts 18446744073709551638 (rc=0, spawns socat); proper fix (^[1-9][0-9]{0,4}$ && (( 10#$1 <= 65535 ))) rejects both with rc=1.
  ```

## New Issues Noticed

1. **PROVEN — `qubes-desktop-linux-manager.patch` (`937e8d2`) Breaks Global Config U2F Reload (`usb_devices.py:488-490@61f1abe`):** Changing `policy.RegisterArgument +u2f.Authenticate` `target` from `@anyvm` to `str(vm)` without updating `U2FPolicyHandler.load_rules_for_usb_qube()` causes line 488 (`if rule.target not in [str(usb_qube), "@anyvm"]: self.error_handler.add_error(rule)`) to immediately mark its own saved policy rules as unexpected errors on `save() -> _initialize_data()`, and breaks `test_u2f_save_disable` and `test_u2f_handler_save_complex_2` in `qubes_config/tests/test_usb_devices.py`.
2. **PROVEN — `qubes-core-agent-linux.patch` (`a36974c`) 64-Bit Integer Overflow in `network/qvm-connect-tcp:17` & Unvalidated `$DOMAIN` at Line 39:** Because the patch regex `^[1-9][0-9]*$` has no digit-length cap, `18446744073709551638` (`2^64 + 22`) wraps 64-bit signed arithmetic in Bash `(( 10#$1 >= 1 && 10#$1 <= 65535 ))` to `22` and spawns `socat` (verified in scratch). Line 39 also interpolates unvalidated `$DOMAIN` into `EXEC:"qrexec-client-vm \'$DOMAIN\' qubes.ConnectTCP+$PORT"`.
3. **PROVEN — `qubes-mgmt-salt.patch` (`adf8950`) and `qubes-repo-templates.patch` (`1a51cd0`) Fail `git apply --check` on Shipped Qubes 4.3.2 Tags:** Both patches were generated against `origin/main` (`4.4` branch context) and fail cleanly applying to shipped `qubes-mgmt-salt` `v4.2.4@1dbe078` and `qubes-repo-templates` `v4.3.2@0dd6655`.
4. **PROVEN — Upstream `USBDevice._load_desc_from_qubesdb()` Overwrites `self._name` with `serial` (`qubes-app-linux-usb-proxy` `qubesusbproxy/core3ext.py:311-312@e15ab90`):** Line 311 sets `self._name = result["name"] = self._sanitize(untrusted_name)` and line 312 immediately writes `self._name = result["serial"] = self._sanitize(untrusted_serial)` instead of `self._serial`, clobbering cached `self._name` with the USB serial number and leaving `self._serial` permanently `None` (uncached).
5. **UNVERIFIED — Potential Literal Entity Display in `qui-devices` Notifications (`qubes-desktop-linux-manager.patch` `0fdf7f8`, `qui/devices/device_widget.py:844`):** `Gio.Notification.set_body()` is called with `GLib.markup_escape_text(message)` in `device_widget.py:844` while `qui/tray/disk_space.py:343` and `qui/tray/domains.py:1029` pass unescaped text; whether `xfce4-notifyd` in live `dom0` renders or literally displays `&amp;`/`&lt;` from `GNotification` requires a live X11 visual check (`UNVERIFIED`).

VERDICT_FILE_COMPLETE
