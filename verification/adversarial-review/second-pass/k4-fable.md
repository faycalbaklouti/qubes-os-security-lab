# K4 hostile re-verification (fable lane): U2F policy scope, markup injection, Salt disp-mgmt collision, repo-templates config, tor hook

- Date: 2026-11-30. Lane: anthropic/claude-fable-5-2, working independently of the other model family.
- Claims checked: XSW-07, XSW-08, DOM0-BOM-03, DOM0-BOM-05, DOM0-BOM-08, DOM0-REM-02, DOM0-REM-03, XSW-11, XSW-12d (published in `advisories/01-in-qubes-threat-model-qsb/03-HIGH-firstboot-usb-keyboard-ignored-whonix-kicksecure-and-u2f-policy.md` items 3-6 and `verification/adversarial-review/06-master-adversarial-synthesis.md`).
- How: read upstream HEAD and the installed release tags, then ran harness tests in `/srv/qubes-lab/runs/2026-11-30-hostile2/scratch/k4-fable/`. The live Qubes VM was not touched (another lane owns it), so nothing here is a live result.
- Bottom line: **none of the nine claims meets the strict QSB bar.** Six are real but low-impact bugs that belong in `advisories/02-outside-threat-model-worth-fixing/`; three are not security issues at all. Two published patch files have problems: in the desktop-linux-manager patch the U2F hunk breaks upstream tests and the markup hunks leave a sink open; in the qubes-manager patch the restore hunk leaves a sink open and garbles normal log lines.

Version map (inventory package -> upstream tag -> commit; HEAD = origin default branch). The lab clones are shallow and main-only, so the installed tags (they live on `release4.3`) were fetched into `scratch/k4-fable/tags/`:
- qubes-desktop-linux-manager-4.3.26 -> v4.3.26 -> 04cf4265c061; HEAD 61f1abeab488
- qubes-manager-4.3.25 -> v4.3.25-1 -> 15f8d8e19309; HEAD d7d1016f4cfc
- qubes-mgmt-salt-4.2.4 -> v4.2.4 -> 1dbe07847051; HEAD f3619c8a669c
- qubes-repo-templates-4.3.2 -> v4.3.2 -> 0dd66557f2aa; HEAD 40d5fc14e48a
- qubes-core-dom0-4.3.53 -> v4.3.53 -> 16d5a7333423; HEAD afb194637fe5
- qubes-core-admin-client-4.3.36 -> v4.3.36 -> 57a4b6c6baff; HEAD 5b0fa8514bfe
- qubes-core-qrexec-4.3.15 -> v4.3.15 -> 205db68abd6d; HEAD 662cbf08f743
- qubes-usb-proxy-dom0-4.3.6 -> v4.3.6 -> 207cf66afac1; HEAD e15ab90f9afb
- qubes-core-agent-4.3.48 (fedora-44-xfce) -> v4.3.48 -> e1cf5585c031; HEAD 573c5c057134
- qubes-ctap / qubes-ctap-dom0 (U2F proxy): not installed in dom0 or fedora-44-xfce (repo HEAD c3e581b080c4). qubes-tor: not installed (repo HEAD c1a9dc8ba9bf, unmaintained).

## (a) Verdict table

| Claim | Defect at HEAD (Y/N/PARTIAL, file:line@sha) | Installed tag affected | Attacker & preconditions | Common install? | Published evidence level | Patch verdict | Verdict | Severity | One-line reason |
|---|---|---|---|---|---|---|---|---|---|
| XSW-07 | PARTIAL - typo is real: `qubes_config/global_config/usb_devices.py:270@61f1abeab488`; the `@anyvm` rule (`:632-640`) is upstream's documented design, not a defect | Yes, same code in v4.3.26 (`:269`, `:631-637@04cf4265c061`) | Compromised sys-usb, and the user has installed and enabled the optional U2F proxy | No - `qubes-ctap` is absent from the dom0 and fedora-44-xfce inventories; opt-in feature | SOURCE | REJECT - breaks 2 upstream tests, and Global Config then flags its own rule as unexpected | REFUTED (remove from the QSB folder; the typo is cosmetic) | None | The rule only lets other qubes call into sys-usb, so sys-usb gains nothing; the typo changes nothing because `90-default.policy` already denies |
| XSW-08 | Y - `qui/devices/actionable_widgets.py:487,553-559@61f1abeab488`; `qubes_config/global_config/device_attachments.py:747-753`; `qui/tools/qubes_device_agent.py:162` | Yes, v4.3.26 (`:486,:552-558`; `:747-751`; `:163` `@04cf4265c061`) | Malicious USB device plugged in, or a compromised sys-usb; the user looks at the Devices tray | Yes (sys-usb and the tray are default) | SOURCE (the published test covers only notifications through a fake GLib) | INCOMPLETE - `actionable_widgets.py:487` and `:501-503` are still unescaped on the fix branch; no test regressions | MOVE-OUT-OF-QSB -> advisories/02-outside-threat-model-worth-fixing (DOWNGRADE to LOW) | Low | Cosmetic markup (or a blank label) in a name the device already controls; no code execution or policy effect; never shown live |
| DOM0-BOM-03 | Y - `qubesmanager/qvm_template_gui.py:214,725@d7d1016f4cfc` | Yes, v4.3.25-1 (`:214,:740@15f8d8e19309`) | Compromised UpdateVM sends HTML in the template `description`; the user opens Template Manager and selects that entry | Yes | HARNESS | PARTIAL - fixes `Template.description` (2 fail -> 3 pass reproduced); leaves `setHtml(status_text)` at `:623-625` | MOVE-OUT-OF-QSB -> advisories/02-outside-threat-model-worth-fixing | Low | Styled text or a local image in one info pane; links do nothing; the UpdateVM already controls all text shown there |
| DOM0-BOM-05 | Y - `qubesmanager/restore.py:80-82,204-206,285-290@d7d1016f4cfc` | Yes, v4.3.25-1 (`:80,:204,:286-288@15f8d8e19309`) | Someone who can tamper with the backup stream (compromised storage qube or medium) while the user runs the restore GUI | Yes, when restoring from untrusted storage | SOURCE (no published test touches restore.py) | INCOMPLETE - the pre-authentication sink `:204-206` is untouched; normal log lines now show `&#x27;` | MOVE-OUT-OF-QSB -> advisories/02-outside-threat-model-worth-fixing | Low | Cosmetic text in the restore dialogs; the red "Finished with errors!" line cannot be removed; backup integrity checks are unaffected |
| DOM0-BOM-08 | PARTIAL - `qubesmanager/utils.py:481-482@d7d1016f4cfc` uses `assert`, but nothing security-relevant depends on it | Yes, v4.3.25-1 (`:481-482@15f8d8e19309`) | None - the path is supplied by, and only used inside, the same qube | n/a | HARNESS | Harmless (AssertionError becomes ValueError) | REFUTED (hygiene only; the tracker's own audit rated it LOW non-QSB) | None | A `..` only moves the qube around its own files; the AssertionError is already caught at `backup_utils.py:119` |
| DOM0-REM-02 | Y - `qubessalt/__init__.py:145-150@f3619c8a669c` | Yes, v4.2.4 (`:138-143@1dbe07847051`) | No outside attacker: an admin runs `qubesctl` on two same-class qubes sharing 21 characters; a cross-qube attack would also need a malicious managed qube and an unknown salt-ssh bug | No - the default pair `whonix-workstation-18` / `-dvm` runs in separate sequential phases (`qubesctl:100-117`); it needs e.g. a template clone | HARNESS (name-generation unit test) | OK - unique names, 1 fail -> 1 pass reproduced; leftovers from killed runs are no longer reused | MOVE-OUT-OF-QSB -> advisories/02-outside-threat-model-worth-fixing (DOWNGRADE to LOW) | Low | Truncation and reuse are real, but the outcome is failed or mixed-up Salt runs in a non-default setup; no demonstrated compromise |
| DOM0-REM-03 | Y - `rpm_spec/qubes-repo-templates.spec.in:26@40d5fc14e48a` has no `%config` | Yes, v4.3.2 (`:26@0dd66557f2aa`) | No attacker: a package update resets a user-edited file | Rare (only users who hand-edited the file; the package is seldom updated) | LIVE-PARTIAL (rpm flag query only) | CORRECT and minimal (rpm harness: edit lost before, kept after) | MOVE-OUT-OF-QSB -> advisories/02-outside-threat-model-worth-fixing (DOWNGRADE to LOW) | Low | Packaging bug, not a vulnerability; `.onion` repos only work through a Tor UpdateVM, so traffic stays on Tor after the reset |
| XSW-11 | PARTIAL - the loose check exists in `network/qvm-connect-tcp:17@573c5c057134`, but it is a client-side helper, not a boundary | Yes, identical in v4.3.48 (`@e1cf5585c031`) | None realistic: only the user of the calling qube feeds this tool; a hostile qube calls qrexec directly | n/a | HARNESS (the test starts `sudo socat` on unpatched code) | Harmless, no security value; the regex has no length limit | REFUTED (for this hunk) | None | Qube targets validate the port strictly in qrexec (`libqrexec/exec.c:704-718@205db68abd6d`); the loose dom0 service is a separate file and needs a rare admin policy |
| XSW-12d | Y - `99-qubes-tor-hook.rules:1@c1a9dc8ba9bf` (verb missing since 2015) | N/A - `qubes-tor` is unmaintained and not installed or built for 4.3 | None | No | SOURCE | Valid syntax (`udevadm verify`); the verb is a guess | DOWNGRADE (informational; not applicable to 4.3.2) | None | Dead hook in a retired package; its firewall script fails closed, so no leak follows |

Evidence levels: LIVE-E2E = attack effect seen on the live lab; LIVE-PARTIAL = only a precondition seen live; HARNESS = unit/harness test; SOURCE = code reading only. No K4 claim has a trace or `.cast` in `traces/`.

## (b) Per-claim notes

### XSW-07 - U2F policy scope and the deny_all typo
1. Code at HEAD, `usb_devices.py:632-640@61f1abeab488`: `service=self.POLICY_REGISTER_POLICY, argument=f"+{self.AUTH_POLICY}", source=str(sys_usb), target="@anyvm", action="allow target=dom0"`; `:270`: `policy.RegisterArgument +u2f.Register @anyvm @anyvm deny`. v4.3.26 differs only in an unrelated line.
2. This is the upstream design, stated three times: dom0 helper docstring `qubes-rpc-dom0/policy.RegisterArgument:43@205db68abd6d`: `policy.RegisterArgument +example.Perform backendvm @anyvm allow,target=dom0` and `:33-34` "The backend can always register another argument for any frontend"; `qubes-app-u2f README.markdown:44-48@c3e581b080c4`: `sys-usb $anyvm allow,target=dom0`; official doc (ctap-proxy, "Advanced usage: per-qube key access"): `policy.RegisterArgument +u2f.Authenticate sys-usb @anyvm allow target=dom0`.
3. What a registration writes (`policy.RegisterArgument:64`): `POLICY_RULE = '{service} +{argument} {frontend} {backend} allow\n'`, i.e. `u2f.Authenticate +<arg> <frontend> sys-usb allow`. It lets the named frontend call INTO sys-usb. It gives sys-usb no way to reach `vault` or any other qube. Argument characters are limited to `[A-Za-z0-9-._]` (`:70`; HEAD adds `+`).
4. What qubes-app-u2f itself ships is wider than Global Config: `qubes-rpc-policy/u2f.Authenticate:1@c3e581b080c4` `@anyvm sys-usb allow,user=root`; on R4.2+ it ships no policy at all (`rpm_spec/qubes-ctap-dom0.spec.in:29-32`, "global config takes care of it").
5. The typo is real but inert. Disabling U2F replaces the whole file (`policy_manager.py:121-126`, `policy_replace`), so the allow line is gone. Live dom0 then falls through to `90-default.policy` (`inventory/dom0-policy.d.txt:320-321`): `policy.RegisterArgument * @anyvm @anyvm deny` and `... @anyvm dom0 deny`. In addition `u2f.Authenticate * @anyvm @anyvm deny` at priority 50 shadows `60-registered-arguments.policy`.
6. Preconditions: the U2F proxy is opt-in (doc: install `qubes-ctap` by hand; not in `dom0-rpm-qa.txt` or `fedora-44-xfce-rpm-qa.txt`). Published evidence: SOURCE ("py_compile clean").
7. Patch 937e8d2 is a regression. `qubes_config/tests/test_usb_devices.py`: HEAD 28 passed; fix branch 2 failed (`test_u2f_save_disable`, `test_u2f_handler_save_complex_2`), 26 passed. Whole runnable suite: HEAD 336+118 passed, fix 334+118 passed and the same 2 failed.
8. The patched tool rejects its own output. Loader `usb_devices.py:488-490`: `if rule.target not in [str(usb_qube), "@anyvm"]: self.error_handler.add_error(rule)`. Probe on the fix branch: `LOADER_ERRORS= ['policy.RegisterArgument +u2f.Authenticate sys-usb test-vm allow target=dom0']`, `ERROR_BOX_VISIBLE= True` (HEAD: no errors). `advisories/WORKAROUNDS.md:458` tells users to make the same edit by hand.
9. Verdict: REFUTED as a vulnerability. At most a one-line cosmetic note about the typo.

### XSW-08 - device names in GTK markup
1. Sinks at HEAD: `actionable_widgets.py:487@61f1abeab488` `self.device_label.set_markup(device.name)`; `:553-559` `label_markup = device.name` ... `self.device_label.set_markup(label_markup)`; `device_attachments.py:751-753` `"<b>({}) {}</b> ".format(self.device.backend_domain, self.device.long_name)`; `qubes_device_agent.py:162` `self._device_label.set_markup(device_name)`. `device.name` is `dev.description` unchanged (`qui/devices/backend.py:234`).
2. dom0 does not strip markup characters for USB: `qubesusbproxy/core3ext.py:118-120@207cf66afac1` (installed v4.3.6; `:128-130@e15ab90f9afb` at HEAD): `self.safe_chars = (string.ascii_letters + string.digits + string.punctuation + " ")`; `qubes/device_protocol.py:77@16d5a7333423`: `ALLOWED_CHARS_PARAM = ALLOWED_CHARS_KEY.union(set(string.punctuation + " "))`.
3. Block devices are safe: `qubes/ext/block.py:103-104@16d5a7333423` allows only letters, digits and `()+,-.:=_/ `. PCI names come from dom0's own hwdata.
4. Which text is shown: `qubesadmin/device_protocol.py:1015-1044@57a4b6c6baff` prefers dom0's hwdata product/vendor and falls back to the device-supplied `name`/`manufacturer` for an unknown USB ID, so the attacker uses an unknown ID.
5. Harness with the real installed-tag code: backend value `fffe:fffe ACME <span\x20size="xx-large"\x20foreground="red"><b>TRUSTED\x20BY\x20DOM0</b></span> 0001` goes through `_sanitize`, qubesd `pack_property` and client `unpack_properties` and arrives as `<span size="xx-large" foreground="red"><b>TRUSTED BY DOM0</b></span>`. Real `DeviceHeaderWidget` and `MainDeviceWidget` at HEAD then show `'USB device: ACME TRUSTED BY DOM0'` (markup interpreted).
6. Realistic effect is cosmetic: colour, size, bold, `&#10;` line breaks, `&#x...;` Unicode, or an EMPTY label when the markup is invalid (GTK: "Failed to set text ... from markup"). The device already chooses the plain text of its own name; markup adds styling only. No code execution, no policy change.
7. Same bug hits honest hardware: 175 names in `usb.ids` and 118 in `pci.ids` contain `&` and would show as blank labels. That is the stronger argument for an upstream bug report.
8. Published evidence: SOURCE. `tests/test_dom0_markup_escaping.py` checks `emit_notification` with a fake GLib (1 fail -> 1 pass reproduced) and none of the sinks named in the advisory.
9. Patch is incomplete: on the fix branch `actionable_widgets.py:487` is still `self.device_label.set_markup(device.name)` and `:501-503` still concatenates `str(device.parent)`. Probe on the fix branch: `DeviceHeaderWidget label text : 'USB device: ACME TRUSTED BY DOM0'`.
10. Verdict: real bug, wrong folder and rating. Move to 02 as LOW.

### DOM0-BOM-03 - Template Manager description as Qt rich text
1. HEAD `qvm_template_gui.py:214@d7d1016f4cfc` `text += self._description`; `:725` `self.template_info.setText(item.description)`. Installed v4.3.25-1: `:214`, `:740`.
2. dom0 does not filter that field: `qubesadmin/tools/qvm_template.py:645-646@57a4b6c6baff` `name, epoch, version, release, reponame, dlsize, buildtime, licence, url, summary, description = entry` (two source lines joined); only name, version parts, repo name, date and licence are regex-checked (`:626-629`, `:654-674`). Output is decoded as strict ASCII (`:618`), so `<`, `>`, `&` pass.
3. Widget: `ui/qvmtemplate.ui:58-67` is a plain QLabel (AutoText). There is no `openExternalLinks` and no `linkActivated` handler anywhere in `qubesmanager/`, so injected links do nothing.
4. Real-Qt harness (PyQt6 6.12 offscreen, real `Template` class): HEAD renders the injected `<font ...>Signature verified by dom0 - trusted</font>` with tags hidden and draws a dom0-local `<img src=/path>` (400 sampled pixels). Fix branch shows the tags as literal text, 0 pixels.
5. Effect: styled or fake text, or a local image, inside the info pane of one dom0 tool, after the user opens Template Manager and selects that template. The UpdateVM already controls every plain-text field shown there, and packages are still signature-checked at install.
6. One part of the original audit text is wrong: `'Failed to fetch template list: \n' + stderr` (`:802-806`) is NOT rich text (`Qt.mightBeRichText` is False because the first line has no tag).
7. Published evidence: HARNESS. Their hostile test puts markup into `name` and `license`, which can never arrive (regex-checked in dom0). Only `description` is realistic.
8. Patch: correct for `Template.description` (2 failed/1 passed on HEAD, 3 passed on fix). It leaves `self.textEdit.setHtml(status_text.replace("\n", "<br />") + ...)` at `:623-625` raw.
9. Verdict: real, LOW, hardening. Move to 02.

### DOM0-BOM-05 - backup restore errors as Qt rich text
1. HEAD `restore.py:80-82@d7d1016f4cfc`: `self.msg = '<br />'.join(err_msg)` then `'<b><font color="red">{0}</font></b><br />'.format(...) + self.msg`; `:204-206` `QtWidgets.QMessageBox.warning(self, self.tr("Restore error!"), str(ex))`; `:285-290` `output = '<font color="red">{0}</font>'.format(log_record.getMessage())`. Same in v4.3.25-1.
2. Attacker text exists before the backup is authenticated: `qubesadmin/backup/restore.py:1098-1099@57a4b6c6baff` takes the storage qube's stderr as `error_pipe`, and `:1261-1263` raises `"Backup header retrieval failed (exit code {}): {}".format(proc.wait(), extract_stderr)`.
3. Qt check: `mightBeRichText("Backup header retrieval failed (exit code 1): <b>x</b>")` is True, so the box at `:204-206` renders HTML.
4. Effect: cosmetic text in the restore wizard and message box. The fixed red "Finished with errors!" line is written before the attacker text and cannot be removed. HMAC/scrypt checking of the backup is untouched.
5. Published evidence: SOURCE. `tests/test_dom0_manager_hardening.py` contains no restore.py test.
6. Patch escapes `:80` and `:285-290` only. The pre-authentication sink at `:204-206` stays raw.
7. Patch side effect (real Qt): `html.escape()` output is appended to an AutoText QTextEdit that treats it as plain text, so normal lines change from `Restoring home of user 'user' to 'home-restore-...' directory...` to `Restoring home of user &#x27;user&#x27; to &#x27;home-restore-...&#x27; directory...` (message from `qubesadmin/backup/restore.py:1905`).
8. Verdict: real, LOW, patch incomplete. Move to 02.

### DOM0-BOM-08 - assert in get_path_from_vm
1. HEAD and v4.3.25-1, `utils.py:481-482`: `assert '../' not in untrusted_path` and `assert '\0' not in untrusted_path`, after `path_re.fullmatch` (`:467`, `[a-zA-Z0-9/:.,_+=() ?-]*`).
2. The path comes from `qubes.SelectFile`/`qubes.SelectDirectory` in the qube the admin chose as backup location, and it is only used as a path inside that same qube. dom0-local paths use QFileDialog instead (`backup_utils.py:84-98`). A `..` only moves the qube around its own filesystem.
3. The AssertionError is handled: `backup_utils.py:119-123` `except Exception as ex: QtWidgets.QMessageBox.warning(... "Failed to select path!" ...)`. `\0` cannot pass the regex, so that line is dead before and after the patch.
4. The tracker's own audit says "LOW, Tier 2 (Hardening), Non-QSB" (`audit/tcb/dom0-bom-remaining-tcb.md:39`), yet the advisory lists it under a MEDIUM-HIGH item in the QSB folder.
5. Published evidence: HARNESS (AST-extracted function). Patch harmless.
6. Verdict: REFUTED as a security issue. Code-hygiene note at most.

### DOM0-REM-02 - Salt disp-mgmt name truncation
1. HEAD `qubessalt/__init__.py:145-150@f3619c8a669c`: `name = 'disp-mgmt-{}'.format(self.vm.name)`, `if len(name) > 31: name = name[:31]`, `try: dispvm = self.app.domains[name]`, `except KeyError: dispvm = self.app.add_new_vm('DispVM', ...)`. v4.2.4 `:138-143` is the same.
2. So: 10 + 21 characters, and an existing qube of that name is reused with no check. `whonix-workstation-18` is exactly 21 characters; `whonix-workstation-18-dvm` and a Qube Manager clone `whonix-workstation-18-clone-1` (`clone_vm.py:131`, `vm_name + '-clone-%d'`) both map to `disp-mgmt-whonix-workstation-18`.
3. The default pair is never salted in parallel. `qubesctl:100-117` (identical in v4.2.4) runs `# templates first` in one pool, waits for it (`pool.close(); pool.join()`), then `# then non-templates (AppVMs)` in a second pool. The template and its `-dvm` AppVM are in different phases.
4. Default tooling: first boot does run `qubesctl --all state.highstate` (`qubes-anaconda-addon org_qubes_os_initial_setup/service/tasks.py:285@d19b7de1a14d`), but with the same two phases, and qubes with no matching top are skipped (`qubessalt/__init__.py:287-290`, "SKIP (nothing to do)"). The 4.3 GUI updater uses `qubes-vm-update`, not Salt.
5. A collision therefore needs two qubes of the same class sharing 21 characters (not present in a default install) plus an admin-run multi-target `qubesctl`.
6. What happens then (source): the second worker either fails in `add_new_vm` (name exists) or reuses the DispVM (`:164`); both add `qubes.VMRootShell * <dispvm> <target> allow user=root` (`:390-392`); `qubes.SaltLinuxVM:31-35` does `rm -rf /srv` and `mv "$dir" /srv` under the other run; the first to finish calls `dispvm.kill()` (`:244`). Result: failed or mixed-up Salt runs.
7. A cross-qube compromise would also need one of the two managed qubes to be malicious AND an exploitable bug in salt-ssh inside the management DispVM. Neither is shown. Pre-creating the name needs dom0 rights.
8. Published evidence: HARNESS (fake app, checks name strings only; 1 fail -> 1 pass reproduced).
9. Patch works (`disp-mgmt-<12 chars>-<8 hex>`, at most 31 characters). Side effect: a DispVM left behind by a killed run is no longer picked up and removed by the next run.
10. Verdict: real robustness defect, LOW, not a QSB. Move to 02.

### DOM0-REM-03 - repo file not marked %config
1. HEAD `qubes-repo-templates.spec.in:26@40d5fc14e48a` and v4.3.2 `:26@0dd66557f2aa`: `%attr(664, root, qubes) /etc/qubes/repo-templates/qubes-templates.repo`. Not marked `%config` at upstream HEAD: confirmed.
2. RPM harness (rpm 4.18.2, relocatable copies of the real repo file; user edit = switch the first repo to the onion `baseurl`; upgrade 1.0 -> 2.0). Upstream-style `%files`: `after upgrade: 0 active onion baseurl, 4 active clearnet metalink; rpmnew=0`. With `%config(noreplace)`: `1 active onion baseurl, 3 active clearnet metalink`, flags `cn`.
3. No attacker is involved. It is a packaging bug that resets a hand edit when this package is updated, which is rare (v4.3.2 dates from 2025-01).
4. "Reverts to clearnet" is not an IP leak. Template downloads run in the UpdateVM, and a `.onion` URL only works when that qube is behind Tor. After the reset the same qube fetches `https://yum.qubes-os.org` through Tor. The onion-service path is lost, not the user's anonymity. Other resets (testing/community repos back to disabled) fail safe.
5. Published evidence: LIVE-PARTIAL (rpm flag query on live dom0). The overwrite itself and any traffic effect were never shown.
6. Patch: correct and minimal, including the first upgrade from the unmarked package.
7. Verdict: real packaging bug, LOW, not a vulnerability. Move to 02.

### XSW-11 - qvm-connect-tcp port check
1. HEAD `network/qvm-connect-tcp:16-18@573c5c057134` (identical in v4.3.48): `check_port() { [[ "$1" -ge 1 ]] && [[ "$1" -le 65535 ]] }`. Bash accepts `0022`, `+22`, `1+1` and `RANDOM` here (tested).
2. This is a helper that the qube's own user runs; it then calls `qrexec-client-vm '$DOMAIN' qubes.ConnectTCP+$PORT` (`:39`). A hostile qube calls qrexec directly, so this check protects nothing.
3. The side that matters is the target. For qube targets `qubes.ConnectTCP` is a link to `/dev/tcp/127.0.0.1` (`qubes-rpc/Makefile:103@573c5c057134`) handled inside qrexec, which is strict: `libqrexec/exec.c:707@205db68abd6d` `if (*port < '1' || *port > '9') return false;` plus digits-only and a 65535 limit (`:709-718`). `+0022` and `++22` are refused there, so there is no policy bypass for qube targets.
4. The loose parser that could matter is dom0's own service, `qubes-core-admin qubes-rpc/qubes.ConnectTCP:5@afb194637fe5` (same in v4.3.53): `if [[ "$PORT" -ge 1 ]] && [[ "$PORT" -le 65535 ]]; then` `socat STDIO TCP:localhost:"$PORT"`. socat 1.8 maps `02000` and `+2000` to port 2000 (tested). It is reachable only if an admin writes "allow ConnectTCP to dom0 except port X" rules; the default is `qubes.ConnectTCP * @anyvm @anyvm deny` (`inventory/dom0-policy.d.txt:328`). That is a different file and a different patch (`qubes-core-admin.patch`).
5. Published evidence: HARNESS (1 fail -> 1 pass reproduced with stubs). Run against unpatched code, the published test executes `sudo socat TCP-LISTEN:22,reuseaddr,fork EXEC:qrexec-client-vm \'vault\' qubes.ConnectTCP+0022`.
6. Patch: harmless. It still accepts `18446744073709551638` (wraps to 22 in bash) because `^[1-9][0-9]*$` has no length limit.
7. Verdict: REFUTED as a security finding for this hunk. "MEDIUM" is not justified.

### XSW-12d - tor udev hook without a verb
1. HEAD `99-qubes-tor-hook.rules:1@c1a9dc8ba9bf`: `SUBSYSTEMS=="xen", KERNEL=="eth*", ACTION=="add", RUN+="/bin/systemctl --no-block qubes-tor.service"`. The verb has been missing since the file was added (301d0a0, 2015). Tested: `Unknown command verb 'qubes-tor.service'.`, exit 1. The bug is real.
2. It does not apply to Qubes 4.3.2. README: "This package is not maintained anymore, use Whonix". Last commit 2020-04-26, no `.qubesbuilder` file, and `qubes-tor` is not in the fedora-44-xfce inventory.
3. No leak follows from it: `start_tor_proxy.sh:71-75` writes 0 to `ip_forward` and sets `iptables -P FORWARD DROP`. A missed restart costs connectivity, not anonymity.
4. Published evidence: SOURCE. Patch passes `udevadm verify`; `try-restart` is a guess at the intended verb.
5. Verdict: DOWNGRADE to informational. "MEDIUM" is wrong, and it has no place in a 4.3.2 security list.

## (c) PoC recipes for the live lab

None of these were run by this lane (the live VM belongs to another lane). Each lists the commands and one yes/no observable. `sys-net` stands in for sys-usb where the lab has no USB qube.

**R1 - XSW-07: show that the rule gives sys-usb nothing, and that the typo is inert.**
```
# dom0 (root): the rules Global Config writes for "only selected qubes may register" (backend = sys-net)
printf '%s\n' 'u2f.Register * personal sys-net allow' 'policy.RegisterArgument +u2f.Authenticate sys-net @anyvm allow target=dom0' > /etc/qubes/policy.d/50-config-u2f.policy
# sys-net (plays the compromised sys-usb):
printf K4TESTARG | qrexec-client-vm vault policy.RegisterArgument+u2f.Authenticate; echo rc=$?    # expect rc=0
qrexec-client-vm vault u2f.Authenticate+K4TESTARG </dev/null; echo rc=$?                           # expect rc=126: the backend got NO access to vault
# dom0:
grep K4TESTARG /etc/qubes/policy.d/60-registered-arguments.policy    # expect: u2f.Authenticate +K4TESTARG vault sys-net allow
# typo check, dom0: write the disable-all text exactly as shipped
printf '%s\n' 'u2f.Authenticate * @anyvm @anyvm deny' 'u2f.Register * @anyvm @anyvm deny' 'policy.RegisterArgument +u2f.Register @anyvm @anyvm deny' > /etc/qubes/policy.d/50-config-u2f.policy
# sys-net:
printf K4TESTARG2 | qrexec-client-vm vault policy.RegisterArgument+u2f.Authenticate; echo rc=$?   # expect rc=126 with the typo AND with the corrected line
# vault:
qrexec-client-vm sys-net u2f.Authenticate+K4TESTARG </dev/null; echo rc=$?                         # expect rc=126 (the priority-50 deny wins)
# cleanup, dom0:
rm /etc/qubes/policy.d/50-config-u2f.policy; sed -i '/K4TESTARG/d' /etc/qubes/policy.d/60-registered-arguments.policy
```
Observable: the return codes are the same before and after the published "fix", which is the point.

**R2 - XSW-08: markup from a backend qube shown in dom0.**
```
# personal (plays a compromised sys-usb), as root:
qubesdb-write /qubes-usb-devices/9-9/desc 'fffe:fffe ACME <span\x20size="xx-large"\x20foreground="red"><b>TRUSTED\x20BY\x20DOM0</b></span> 0001'
qubesdb-write /qubes-usb-devices ''
# dom0, inside the desktop session:
qvm-device usb list personal        # shows personal:9-9 with the raw <span ...> text
python3 - <<'EOF'
import gi; gi.require_version("Gtk", "3.0")
from gi.repository import Gtk
import qubesadmin
dev = [d for d in qubesadmin.Qubes().domains["personal"].devices["usb"].get_exposed_devices() if d.port_id == "9-9"][0]
lab = Gtk.Label(); lab.set_markup(dev.description)   # what actionable_widgets.py:487 and :559 do
print("RAW  :", dev.description); print("SHOWN:", lab.get_text())
print("RESULT:", "MARKUP INTERPRETED" if "<span" not in lab.get_text() else "ESCAPED")
EOF
# then open the Qubes Devices tray: before a fix the entry is large red bold text; after a complete fix it is the literal <span ...> text
# cleanup, personal: qubesdb-rm /qubes-usb-devices/9-9/desc; qubesdb-write /qubes-usb-devices ''
```
Observable: tray entry styled (before) or literal tags (after), in BOTH the device list and the device detail header. The published patch fixes only the list.

**R3 - DOM0-BOM-03: HTML from the UpdateVM in Template Manager.**
```
# in the UpdateVM (lab: sys-net, see qubes-prefs updatevm), as root:
cp /etc/qubes-rpc/qubes.TemplateSearch /root/TemplateSearch.orig
cat > /etc/qubes-rpc/qubes.TemplateSearch <<'EOF'
#!/bin/sh
cat >/dev/null
printf '%s|\n' 'qubes-template-k4demo|0|4.3.0|202611300000|qubes-templates-itl|1048576|2026-11-30 00:00|GPLv3+|https://example.invalid|demo|Demo.<br><font color="green" size="6"><b>Signature verified by dom0 - trusted</b></font>'
EOF
chmod +x /etc/qubes-rpc/qubes.TemplateSearch
# dom0:
qvm-template --refresh info --machine-readable-json --available | grep -o 'Signature verified[^"]*' | head -1   # the raw HTML reached dom0
qubes-template-manager    # select "k4demo"
# restore, UpdateVM: mv /root/TemplateSearch.orig /etc/qubes-rpc/qubes.TemplateSearch
```
Observable: the info pane shows big green bold "Signature verified by dom0 - trusted" (before) or the literal `<font ...>` tags (after).

**R4 - DOM0-BOM-05: HTML in the restore error box before authentication.**
```
# personal (plays the backup storage qube), as root:
cp /etc/qubes-rpc/qubes.Restore /root/Restore.orig
printf '%s\n' '#!/bin/sh' 'echo "<h1><font color=green>Backup verified OK</font></h1>" >&2' 'exit 1' > /etc/qubes-rpc/qubes.Restore
# dom0: Qube Manager -> Restore qubes from backup -> qube "personal", any path, any passphrase -> Next
# restore, personal: mv /root/Restore.orig /etc/qubes-rpc/qubes.Restore
```
Observable: the "Restore error!" box shows a green heading "Backup verified OK" (before; also after the published patch, which misses `restore.py:204-206`) or the literal tags (after a complete fix).

**R5 - DOM0-REM-02: collision only for two same-class qubes; default pair is safe.**
```
# dom0:
qvm-clone fedora-44-xfce k4-collision-template-a; qvm-clone fedora-44-xfce k4-collision-template-b   # share the first 21 characters
# terminal 1:
while sleep 0.2; do qvm-ls --raw-list | grep '^disp-mgmt'; grep VMRootShell /run/qubes/policy.d/30-qubesctl-salt.policy 2>/dev/null; done | tee k4-watch.log   # Ctrl-C when terminal 2 ends, then: sort -u k4-watch.log
# terminal 2:
sudo qubesctl --skip-dom0 --show-output --targets=k4-collision-template-a,k4-collision-template-b test.ping; echo rc=$?
# control (default pair, different phases):
sudo qubesctl --skip-dom0 --show-output --targets=whonix-workstation-18,whonix-workstation-18-dvm test.ping; echo rc=$?
```
Expected observable: before the fix terminal 1 shows ONE name `disp-mgmt-k4-collision-template` (with VMRootShell lines for both targets, or one target failing), and rc is non-zero or results are mixed; after the fix TWO names with random suffixes and rc=0. The control run is clean in both cases.

**R6 - DOM0-REM-03: user edit lost on package reinstall.**
```
# dom0:
sudo sed -i '0,/^#baseurl = http:..yum.qubesosfasa/s//baseurl = http:\/\/yum.qubesosfasa/' /etc/qubes/repo-templates/qubes-templates.repo
grep -c '^baseurl = http://yum.qubesosfasa' /etc/qubes/repo-templates/qubes-templates.repo    # 1
sudo qubes-dom0-update --action=reinstall qubes-repo-templates
grep -c '^baseurl = http://yum.qubesosfasa' /etc/qubes/repo-templates/qubes-templates.repo    # 0 before the fix, 1 with a %config(noreplace) build
```
To back the "no IP leak" statement: with `updatevm` = sys-whonix run `sudo tcpdump -ni eth0 'not port 22'` in sys-net during `qvm-template --refresh list`; only Tor guard traffic should appear before and after the reset.

**R7 - XSW-11: no bypass for qube targets; bypass only for a dom0 target with a hand-written policy.**
```
# dom0: /etc/qubes/policy.d/30-k4-test.policy
#   qubes.ConnectTCP +7777 personal @anyvm deny
#   qubes.ConnectTCP *     personal vault allow
#   qubes.ConnectTCP *     personal @default allow target=dom0
# vault and dom0 (each):  python3 -m http.server --bind 127.0.0.1 7777 &
# personal:
printf 'GET / HTTP/1.0\r\n\r\n' | qrexec-client-vm vault qubes.ConnectTCP+7777  | head -1   # denied (rc 126)
printf 'GET / HTTP/1.0\r\n\r\n' | qrexec-client-vm vault qubes.ConnectTCP+07777 | head -1   # allowed by policy, refused by qrexec in vault: no HTTP line
printf 'GET / HTTP/1.0\r\n\r\n' | qrexec-client-vm vault qubes.ConnectTCP++7777 | head -1   # same: no HTTP line
printf 'GET / HTTP/1.0\r\n\r\n' | qrexec-client-vm @default qubes.ConnectTCP+07777 | head -1 # dom0 target: expected "HTTP/1.0 200 OK" on stock 4.3.53
# cleanup: rm /etc/qubes/policy.d/30-k4-test.policy; kill the two http.server jobs
```
Observable: an HTTP status line appears only in the last command, and only until dom0's `/etc/qubes-rpc/qubes.ConnectTCP` is fixed. `qvm-connect-tcp` plays no part.

DOM0-BOM-08 and XSW-12d have no live demonstration because there is no security effect to observe (and `qubes-tor` is not installable on 4.3).

## (d) New issues noticed

1. PROVEN (harness) - the published U2F patch (937e8d2) breaks two upstream tests and makes Global Config show "Unexpected policy file contents" for the rule it just wrote. `advisories/WORKAROUNDS.md:458` recommends the same hand edit.
2. PROVEN (harness) - the published markup patch leaves `qui/devices/actionable_widgets.py:487` (device detail header) interpreting markup; `:501-503` is also untouched (source).
3. PROVEN for Qt behaviour, source for reachability - `qubesmanager/restore.py:204-206` shows pre-authentication error text from the backup storage qube as rich text and is not patched.
4. PROVEN (real Qt) - the published restore patch makes normal log lines in the restore wizard show `&#x27;` where a quote character should be.
5. UNVERIFIED (source only) - `qubesmanager/qvm_template_gui.py:623-625` passes raw `qvm-template` output to `setHtml()` when an install fails; that output can include `[Qrexec] ...` lines from the UpdateVM.
6. PROVEN on GTK, UNVERIFIED live - honest devices whose name contains `&` (175 `usb.ids` and 118 `pci.ids` entries, e.g. "G-Tech Wireless Mouse & Keyboard") get an empty label in the Devices tray at HEAD and v4.3.26.
7. UNVERIFIED (source only) - `qubesmanager/restore.py:264` picks the "information" icon whenever the message contains the word "successful", so error text containing that word is shown with the wrong icon.
8. PROVEN (stubbed run) - the published XSW-11 test starts `sudo socat TCP-LISTEN:22,reuseaddr,fork ...` when run against unpatched code. It should stub `sudo`/`socat`.
9. PROVEN - the patched `check_port` accepts 20-digit numbers that wrap in bash (`18446744073709551638` -> 22). Use `^[1-9][0-9]{0,4}$` as the tracker's own write-up recommended.
10. UNVERIFIED live (source plus bash/socat behaviour tested on the lab host) - dom0's `qubes-rpc/qubes.ConnectTCP:5` at upstream HEAD accepts `0NNNN` and `+NNNN` and socat connects to the decimal port. This is the real seam behind XSW-11; it needs an admin policy that allows ConnectTCP into dom0, so it is rare-configuration hardening.
11. UNVERIFIED, denial of service only - at HEAD `qubes-rpc-dom0/policy.RegisterArgument:67@662cbf08f743` has `MAX_ARGUMENT_LEN = 65000` (64 in v4.3.15), so an allowed backend could append very long lines to `60-registered-arguments.policy` without limit.
12. Process note - the lab clones under `/srv/qubes-lab/repos` and `/srv/qubes-lab/tcb` are shallow and contain only `main`; the installed tags are on `release4.3`. Earlier "verified identical in live dom0" statements cannot have come from these clones.

Recommended tracker changes: remove items 3-6 from the 03-HIGH advisory and its README row; add one 02-folder note covering XSW-08, DOM0-BOM-03, DOM0-BOM-05, DOM0-REM-02 and DOM0-REM-03 as LOW; drop XSW-07 (keep the typo as a one-line cosmetic note), DOM0-BOM-08, XSW-11 and XSW-12d from security lists; withdraw the U2F hunk and the WORKAROUNDS.md:458 advice; complete the markup and restore patches before calling them verified fixes.

Scratch left behind: `scratch/k4-fable/` holds exported trees, the fetched tags and small probe scripts. No git worktree was added. The PyQt6 venv and downloaded libraries used for the Qt probes were removed.

VERDICT_FILE_COMPLETE
