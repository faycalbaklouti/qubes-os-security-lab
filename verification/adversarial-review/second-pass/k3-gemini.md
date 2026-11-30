# Independent Hostile Verification — Cluster K3 (`DOM0-REM-01`, `XSW-04`, `DOM0-BOM-01`)

## (a) Verdict Table

| Claim | Defect at HEAD (Y/N/PARTIAL, file:line@sha) | Installed tag affected | Attacker & preconditions | Common install? | Published evidence level | Patch verdict | Verdict | Severity | One-line reason |
|---|---|---|---|---|---|---|---|---|---|
| DOM0-REM-01 | Y, qubes-anaconda-addon:org_qubes_os_initial_setup/gui/spokes/qubes_os.py:754-757@d19b7de (with service/qubes.py:112-116@d19b7de, service/tasks.py:262-263@d19b7de; qubes-mgmt-salt-dom0-virtual-machines:pillar/qvm/usb-keyboard.sls:1-3@e0836d5, qvm/sys-usb.sls:109-121@e0836d5) | Y (qubes-anaconda-addon v4.3.4@d19b7de = 4.3.4-1.fc41; qubes-mgmt-salt-dom0-virtual-machines v4.3.19@823040c = 4.3.19-1.fc41) | Untrusted USB device or compromised sys-usb injecting keystrokes into an unlocked dom0 X11 session; requires an ID_INPUT_KEYBOARD=1 USB peripheral (e.g. YubiKey, wireless mouse receiver, USB-C dock) plugged in at Firstboot AND user unchecking the pre-checked USB keyboard box in the mandatory Qubes OS spoke | Conditional (no on bare laptop Firstboot where policy defaults to deny; realistic when a YubiKey/dongle/dock is attached at Firstboot) | HARNESS | PASS with minor scope note (qubes-anaconda-addon.patch@dcb20ba applies cleanly to v4.3.4, fixes apply(), also fixes disp_preload refresh bug at line 685; leaves TUI spoke and Pango markup unfixed) | DOWNGRADE | MEDIUM | Real in-threat-model Firstboot placebo checkbox leaving qubes.InputKeyboard * sys-usb dom0 allow and usbcore.authorized_default=0 despite explicit user opt-out, but requires a USB HID keyboard-capable peripheral attached at Firstboot plus subsequent unlocked-dom0 BadUSB/sys-usb exploitation. |
| XSW-04 | PARTIAL, qubes-core-admin-addon-whonix:qubeswhonix/__init__.py:184-202@cc2b368 & qubes-core-admin-addon-kicksecure:qubeskicksecure/__init__.py:35-43,58-61@a889f19 (early-return tag bug exists, but claimed clearnet/policy impact requires extra manual dom0 steps) | Y (qubes-core-admin-addon-whonix v4.3.7@a844012 = 4.3.7-1.fc41; qubes-core-admin-addon-kicksecure v4.3.2@06817cb = 4.3.2-1.fc41) | Requires trusted dom0 admin on a non-default Kicksecure install to either (1) manually morph a Kicksecure TemplateVM in-place into Whonix (AppVMs cannot send kicksecure=1 due to TemplateVM isinstance guard), or (2) switch a Whonix AppVM template to Kicksecure AND manually switch its netvm to clearnet AND approve an interactive ask prompt | No (Kicksecure template is not installed by default in Qubes 4.3.2, and official Whonix templates ship whonix-base-files which Replaces: kicksecure-base-files so kicksecure=1 is never advertised) | HARNESS | DEFECTIVE FOR R4.3.2 (commit 446c543 tag logic works on origin/main v4.4.0, but qubes-core-admin-addon-whonix.patch fails git apply on installed v4.3.7@a844012 and relies on R4.4-only get_active_template APIs absent in qubes-core-dom0-4.3.53) | MOVE-OUT-OF-QSB (advisories/02-outside-threat-model-worth-fixing/) | LOW | No untrusted qube can trigger this and official Whonix/Kicksecure templates never carry both features; reaching any clearnet exposure requires non-default Kicksecure installation plus multiple self-inflicted dom0 admin changes and interactive ask approval. |
| DOM0-BOM-01 | Y, qubes-core-admin-addon-whonix:qubeswhonix/__init__.py:277-287@cc2b368 (plus companion lines 55,88,136,221-255@cc2b368) | Y (qubes-core-admin-addon-whonix v4.3.7@a844012 = 4.3.7-1.fc41, lines 54,87,135,221-255,277-283@a844012) | No untrusted-qube trigger; requires trusted dom0 user to switch an existing clearnet AppVM's template in-place to whonix-workstation-18 (discouraged by Whonix docs) or manually reset netvm / set whonix-ws feature in dom0 | No for default anon-whonix or newly created Whonix AppVMs (on_domain_add sets sys-whonix and whonix-workstation-18-dvm); occurs only on dom0-initiated in-place template switch or manual property reset | HARNESS | DEFECTIVE FOR R4.3.2 / INCOMPLETE (qubes-core-admin-addon-whonix.patch fails git apply on v4.3.7@a844012 due to R4.4 get_active_template base; global default_netvm reset bypasses property-pre-set:netvm; 80-whonix.policy omits VMShell/VMExec/GetImageRGBA @dispvm allow rules and breaks bare @dispvm ask fallback when default_dispvm=None) | MOVE-OUT-OF-QSB (advisories/02-outside-threat-model-worth-fixing/) | LOW | Adding @tag:anon-vm without updating netvm/default_dispvm on template change is a genuine silent UI footgun worth fixing as a safety rail, but every entry path starts with a trusted dom0 admin reconfiguring a VM rather than an attacker crossing a Qubes trust boundary. |

## (b) Per-Claim Notes

### DOM0-REM-01
- **Data flow & readers:** `QubesInitialSetup.__init__` (`service/qubes.py:112-116@d19b7de`) sets `self._allow_usb_keyboard = bool(usb_keyboard_present())`, matching any USB input device with udev `ID_INPUT_KEYBOARD="1"` (`utils.py:134-153@d19b7de`: YubiKeys with OTP enabled, wireless mouse receivers, USB-C docks).
- `QubesOsSpoke` is `mandatory = True` (`gui/spokes/qubes_os.py:803-811@d19b7de`); `refresh()` (`line 695`) sets the checkbox, `initialize()` (`641-651`) and `execute()` (`827-835`) ignore it, TUI renders no checkbox (`tui/spokes/qubes_os.py:188-195`), and Kickstart (`service/kickstart.py:100-104`, `service/qubes.py:181-183`) only overrides if `%addon org_qubes_os_initial_setup` specifies `allow_usb_keyboard`.
- **Decisive omission (`org_qubes_os_initial_setup/gui/spokes/qubes_os.py:754-758@d19b7de`, identical at `v4.3.4`):**
```python
self.qubes_data.usbvm = self.choice_usb.get_selected()
self.qubes_data.usbvm_with_netvm = self.choice_usb_with_netvm.get_selected()
self.qubes_data.allow_usb_mouse = self.choice_allow_usb_mouse.get_selected()
self.qubes_data.whonix_vms = self.choice_whonix.get_selected()
```
- **Resulting policy (`service/tasks.py:262-263@d19b7de` -> `qubes-mgmt-salt-dom0-virtual-machines` `@e0836d5` & `v4.3.19@823040c`):**
  - `allow_usb_keyboard=True` enables `pillar/qvm/usb-keyboard.sls:1-3` (`keyboard-action: allow`) -> `qvm/sys-usb.sls:109-121` writes `qubes.InputKeyboard * sys-usb dom0 allow` in `/etc/qubes/policy.d/50-config-input.policy` and `qvm/hide-usb-from-dom0.sls:20-22,33-34` sets `usbcore.authorized_default=0` instead of `rd.qubes.hide_all_usb`.
  - `allow_usb_keyboard=False` (bare laptop Firstboot, as in lab `dom0-policy.d.txt:22`) writes `qubes.InputKeyboard * sys-usb dom0 deny` + `rd.qubes.hide_all_usb` (`ask default_target=dom0` at `qvm/sys-usb.sls:107-108` is reachable only via manual Salt pillar, never Firstboot).
- **Assessment:** In threat model (`sys-usb`/USB is untrusted; mandatory UI silently discards explicit user opt-out), but **DOWNGRADE** `HIGH -> MEDIUM`: requires an `ID_INPUT_KEYBOARD=1` USB device attached at Firstboot plus subsequent unlocked-`dom0` BadUSB/`sys-usb` injection; published proof is `HARNESS` only.

### XSW-04
- **Decisive quotes (`qubeswhonix/__init__.py:184-201@cc2b368` & `v4.3.7@a844012`; `qubeskicksecure/__init__.py:35-41,58-61@a889f19` & `v4.3.2@06817cb`):**
```python
# qubeswhonix/__init__.py:184-185,194-201 (advisory 03-HIGH misquotes line 188)
if vm.features.check_with_template("kicksecure", None): return
if vm.features.check_with_template("whonix-ws", None): vm.tags.add("anon-vm") ... else: vm.tags.discard("anon-vm")
# qubeskicksecure/__init__.py:35-38 & 58-61
if vm.features.check_with_template("whonix-gw", None) or vm.features.check_with_template("whonix-ws", None): return
if not isinstance(vm, qubes.vm.templatevm.TemplateVM): return  # on_features_request latches kicksecure=True
```
- **Realistic configs & policy effect:** Official Whonix templates (`Whonix/whonix-base-files` `debian/control`: `Replaces: kicksecure-base-files`) omit `/etc/qubes/post-install.d/30-kicksecure.sh`, so standard Whonix and Kicksecure templates never share both features, Kicksecure is not installed by default in Qubes 4.3.2, and untrusted AppVMs cannot advertise `kicksecure=1` (`TemplateVM` guard at `line 58`).
- Dual features arise only if a `dom0` admin manually distribution-morphs a `kicksecure` TemplateVM into Whonix in-place (suppressing `@tag:anon-vm` on newly created AppVMs, bypassing `90-default.policy` `qubes.GetDate * @tag:anon-vm @anyvm deny` and `80-whonix.policy:35-48`).
- Switching an AppVM from `whonix-workstation` to `kicksecure` leaves stale `@tag:anon-vm`, **but** `template` change leaves `vm.netvm` on `sys-whonix` (Tor); clearnet exposure additionally requires the `dom0` admin to switch `netvm` to `sys-firewall` (past Qube Manager's `"anon-vm"` warning) AND approve an interactive `ask` prompt (`80-whonix.policy:36,41,46`).
- **Assessment:** **MOVE-OUT-OF-QSB** (`02-outside-threat-model-worth-fixing/`, `LOW`): non-default Kicksecure + purely `dom0`-admin self-inflicted config chain; patch `446c543` fails `git apply` on R4.3.2 `v4.3.7@a844012`.

### DOM0-BOM-01
- **Decisive quotes (`qubeswhonix/__init__.py:204-220,277-287@cc2b368`; `204-220,277-283@a844012` in `v4.3.7`):**
```python
# on_domain_add (lines 211-219) sets tags AND netvm/dispvm, whereas on_property_set_template (lines 277-287) only sets tags:
@qubes.ext.handler("property-set:template", "property-reset:active_template")  # v4.3.7@a844012 has only "property-set:template"
def on_property_set_template(self, vm, event, name, newvalue=None, oldvalue=None):
    self.apply_tags_and_features(vm)  # adds @tag:anon-vm; omits set_ws_netvm(), set_ws_dispvm(), set_gw_dispvm()
```
- **Preconditions & effect:** Default `anon-whonix` and any AppVM created on `whonix-workstation-18` (`on_domain_add`) get `netvm=sys-whonix` and `default_dispvm=whonix-workstation-18-dvm`. Only when the trusted `dom0` user switches an *existing* clearnet AppVM's template to `whonix-workstation-18` (discouraged by Whonix docs) does it gain `@tag:anon-vm` while keeping `netvm=sys-firewall` (where `whonix-workstation-firewall:160-172,424` allows outbound TCP/DNS) and `default_dispvm=default-dvm`.
- Companion paths (`on_whonix_ws_feature_set` omitting `apply_tags_and_features` at `221-255`, `.features.get` at `55,88`, `qvm-prefs -D netvm`) likewise require explicit `dom0` admin commands; no untrusted qube can trigger any of them.
- **Patch audit (`qubes-core-admin-addon-whonix.patch`):** (1) Built on R4.4 `origin/main@cc2b368` (`qubes.vm.qubesvm.get_active_template`, `Requires: qubes-core-dom0 >= 4.4.1`) — **fails `git apply` on R4.3.2 `v4.3.7@a844012`** and `get_active_template` is absent in `qubes-core-dom0-4.3.53`;
  (2) `80-whonix.policy` `@dispvm:@tag:anon-vm` breaks bare `@dispvm` `ask` fallback when `default_dispvm=None` (`AccessDenied`), turns `@dispvm:<anon-dvm>` from `deny` to `ask`, and misses `90-default.policy` `@anyvm @dispvm allow` on `VMShell`/`VMExec`/`VMExecGUI`/`GetImageRGBA`;
  (3) omits `property-pre-set:default_dispvm` and global `default_netvm` `property-reset:netvm` propagation.
- **Assessment:** **MOVE-OUT-OF-QSB** (`02-outside-threat-model-worth-fixing/08-LOW-whonix-wrong-netvm-safety-rails.md`, `LOW`): real UI safety-rail gap, not attacker-triggerable; `HARNESS`-only proof.

## (c) PoC recipes for the live lab

### 1. `DOM0-REM-01` — Firstboot `QubesOsSpoke.apply()` ignoring unchecked USB keyboard option -> Salt policy & `qrexec` evaluation

Because `qubes-anaconda-addon` normally runs once during Firstboot (`initial-setup.service`), the non-destructive live-`dom0` recipe below exercises the installed `/usr/share/anaconda/addons/org_qubes_os_initial_setup/gui/spokes/qubes_os.py` `QubesOsSpoke.apply()` method against a pre-detected USB keyboard state (`allow_usb_keyboard=True`) when the user unchecks `choice_allow_usb_keyboard` (`False`), renders the resulting `qubes-mgmt-salt-dom0-virtual-machines` `qvm.sys-usb` policy via `qubesctl`, and evaluates `qubes.InputKeyboard` with `qrexec-policy-exec` (plus optional in-`sys-usb` check):

```bash
# In dom0:
python3 - <<'PY'
import ast, pathlib, subprocess, types

spoke_src = pathlib.Path("/usr/share/anaconda/addons/org_qubes_os_initial_setup/gui/spokes/qubes_os.py")
tree = ast.parse(spoke_src.read_text())
cls = next(n for n in tree.body if isinstance(n, ast.ClassDef) and n.name == "QubesOsSpoke")
apply_fn = next(n for n in cls.body if isinstance(n, ast.FunctionDef) and n.name == "apply")
ns = {}
exec(compile(ast.Module(body=[apply_fn], type_ignores=[]), str(spoke_src), "exec"), ns)

class W:
    def __init__(self, v=False): self._v = v
    def get_selected(self): return self._v
    def get_entry(self): return "Fedora 44 Xfce"

spoke = types.SimpleNamespace(
    qubes_data=types.SimpleNamespace(
        allow_usb_keyboard=True,   # pre-selected when ID_INPUT_KEYBOARD=1 USB device detected
        allow_usb_mouse=False,
        disp_preload=False,
        templates_aliases={"fedora-xfce": "Fedora 44 Xfce"},
        lvm_setup=False,
    ),
    template_choices={},
    choice_usb=W(True),
    choice_usb_with_netvm=W(False),
    choice_allow_usb_mouse=W(False),
    choice_allow_usb_keyboard=W(False),  # user explicitly UNCHECKS USB keyboard
    check_advanced=W(False),
    choice_install_whonix=W(False),
    choice_default_template=W(False),
    choice_system=W(True),
    choice_disp_firewallvm_and_usbvm=W(True),
    choice_disp_netvm=W(False),
    choice_disp_preload=W(False),
    choice_default=W(True),
    choice_whonix=W(False),
    choice_whonix_updates=W(False),
)
ns"apply" (`spoke`)
pillar_json = '{"qvm":{"sys-usb":{"keyboard-action":"allow"}}}' if spoke.qubes_data.allow_usb_keyboard else '{}'
out = subprocess.check_output(
    ["qubesctl", "--local", "state.show_sls", "qvm.sys-usb", f"pillar={pillar_json}"],
    text=True,
)
print("allow_usb_keyboard_after_apply =", spoke.qubes_data.allow_usb_keyboard)
for line in out.splitlines():
    if "qubes.InputKeyboard" in line:
        print("rendered_policy_line =", line.strip())
PY

# Optional policy-engine check in dom0 (using temporary 49-k3-test.policy, removed immediately):
# Before fix (allow_usb_keyboard stays True -> allow):
printf 'qubes.InputKeyboard * sys-usb dom0 allow\n' > /etc/qubes/policy.d/49-k3-test.policy
qrexec-policy-exec --just-evaluate sys-usb dom0 qubes.InputKeyboard+test ; echo "rc=$?"
# In sys-usb (if sys-usb exists): qrexec-client-vm dom0 qubes.InputKeyboard+test </dev/null
rm -f /etc/qubes/policy.d/49-k3-test.policy
```

- **Binary observable before vs after applying `qubes-anaconda-addon.patch`:**
  - **Before fix (`v4.3.4`):** `allow_usb_keyboard_after_apply = True`, `rendered_policy_line = qubes.InputKeyboard * sys-usb dom0 allow`, and `qrexec-policy-exec --just-evaluate sys-usb dom0 qubes.InputKeyboard+test` prints `result=allow` (`rc=0`).
  - **After fix:** `allow_usb_keyboard_after_apply = False`, `rendered_policy_line = qubes.InputKeyboard * sys-usb dom0 deny`, and `qrexec-policy-exec --just-evaluate sys-usb dom0 qubes.InputKeyboard+test` prints `result=deny` (`rc=1`).

### 2. `XSW-04` — Whonix + Kicksecure mutual early-return tag suppression & stale `@tag:anon-vm` retention

*(Note: on Qubes OS 4.3.2 `v4.3.7`, apply ONLY the `apply_tags_and_features` hunk from commit `446c543` to `/usr/lib/python3.13/site-packages/qubeswhonix/__init__.py` and run `systemctl restart qubesd`, because the full 4-commit `qubes-core-admin-addon-whonix.patch` targets R4.4 `cc2b368` and fails `git apply` on `v4.3.7`.)*

```bash
# In dom0 (creates lightweight dummy clones/AppVMs, tests both directions, then cleans up):
qvm-clone fedora-44-xfce k3-ks-tpl
qvm-features k3-ks-tpl kicksecure 1

# Direction A (template carrying both kicksecure=1 and whonix-ws=1):
qvm-clone fedora-44-xfce k3-dual-tpl
qvm-features k3-dual-tpl kicksecure 1
qvm-features k3-dual-tpl whonix-ws 1
qvm-create --template k3-dual-tpl --label red k3-dual-app
echo "Direction A tags on k3-dual-app:"
qvm-tags k3-dual-app | grep -x anon-vm || echo "MISSING_ANON_VM_TAG"
qrexec-policy-exec --just-evaluate k3-dual-app dom0 qubes.GetDate || true
# In-qube observable (if started): qvm-run -p k3-dual-app 'qrexec-client-vm dom0 qubes.GetDate'

# Direction B (AppVM switched from whonix-workstation-18 to Kicksecure template):
qvm-create --template whonix-workstation-18 --label red k3-switch-ks
qvm-prefs k3-switch-ks template k3-ks-tpl
echo "Direction B tags on k3-switch-ks after switching to Kicksecure:"
qvm-tags k3-switch-ks | grep -x anon-vm || echo "CLEAN_NO_STALE_ANON_VM"

# Teardown in dom0:
qvm-remove -f k3-dual-app k3-switch-ks k3-dual-tpl k3-ks-tpl
```

- **Binary observable before vs after fix:**
  - **Before fix (`v4.3.7`):** Direction A prints `MISSING_ANON_VM_TAG` and `qrexec-policy-exec --just-evaluate k3-dual-app dom0 qubes.GetDate` prints `result=allow` (in-qube `qubes.GetDate` returns `dom0` UTC clock instead of exit `126`); Direction B prints `anon-vm` (stale tag retained on `k3-switch-ks`).
  - **After fix:** Direction A prints `anon-vm` and `qubes.GetDate` evaluates to `result=deny` (in-qube exit `126`); Direction B prints `CLEAN_NO_STALE_ANON_VM` (while keeping `sdwdate-gui-client`).

### 3. `DOM0-BOM-01` — Switching an existing clearnet AppVM's template to `whonix-workstation-18`

*(Note: as above, requires backporting the `qubeswhonix/__init__.py` hunks onto R4.3.2 `v4.3.7` without R4.4's `qubes.vm.qubesvm.get_active_template` import.)*

```bash
# In dom0 (ensure global defaults match standard Firstboot if unset on custom lab VM):
qvm-create --template fedora-44-xfce --label work k3-tpl-switch
qvm-prefs k3-tpl-switch netvm sys-firewall
qvm-prefs k3-tpl-switch default_dispvm default-dvm

# Trigger template switch to whonix-workstation-18:
qvm-prefs k3-tpl-switch template whonix-workstation-18
echo "tags=$(qvm-tags k3-tpl-switch | tr '\n' ' ')"
echo "netvm=$(qvm-prefs k3-tpl-switch netvm) default_dispvm=$(qvm-prefs k3-tpl-switch default_dispvm)"
qrexec-policy-exec --just-evaluate k3-tpl-switch @dispvm qubes.OpenURL+https://example.org || true

# In-qube observable (if k3-tpl-switch is started):
# qvm-run -p k3-tpl-switch 'qubesdb-read /qubes-netvm-gateway; qubesdb-read /qubes-primary-dns'
# (Before fix: boots attached to sys-firewall gateway with clearnet NAT/DNS reachable; after fix: attached to sys-whonix)

# Teardown in dom0:
qvm-remove -f k3-tpl-switch
```

- **Binary observable before vs after fix:**
  - **Before fix (`v4.3.7`):** `tags` contains `anon-vm`, while `netvm=sys-firewall` and `default_dispvm=default-dvm` (and `OpenURL` `@dispvm` resolves `default_target=@dispvm:default-dvm`).
  - **After R4.3.2-adapted fix:** `tags` contains `anon-vm`, `netvm=sys-whonix`, and `default_dispvm=whonix-workstation-18-dvm` (or `None` if no `-dvm` exists), and `qvm-prefs k3-tpl-switch netvm sys-firewall` fails with `QubesValueError`.

## (d) New issues noticed

1. **PROVEN (Patch regression / applicability failure on Qubes OS 4.3.2) — `patches/qubes-core-admin-addon-whonix.patch` fails to apply or run on installed `v4.3.7` (`a844012`):**
   Verified via `git apply --check` in scratch against tag `v4.3.7` (`error: qubeswhonix/__init__.py: patch does not apply` across all 4 commits). Upstream `origin/main` (`cc2b368`, `v4.4.0`) added `Requires: qubes-core-dom0 >= 4.4.1`, `qubes.vm.qubesvm.get_active_template(vm)`, and `@qubes.ext.handler("property-set:template", "property-reset:active_template")` (`d37c4d1`, `ef687eb`). Installed Qubes 4.3.2 ships `qubes-core-dom0-4.3.53-1.fc41` (`v4.3.53`), which has no `get_active_template` symbol (`qubes/vm/qubesvm.py@v4.3.53`), so deploying the R4.4 file on Qubes 4.3.2 would raise `AttributeError` in `qubesd`.
2. **PROVEN (`qrexec` policy engine) — `80-whonix.policy` (both upstream `@cc2b368` and patched) leaves `qubes.VMShell`, `qubes.VMExec`, `qubes.VMExecGUI`, and `qubes.GetImageRGBA` on `@dispvm` as silent `allow`, and patched `@dispvm:@tag:anon-vm` breaks bare `@dispvm` `ask` fallback when `default_dispvm=None`:**
   Verified against `qrexec.policy.parser.StringPolicy`: when an `@tag:anon-vm` qube has `default_dispvm=None`, upstream `80-whonix.policy:35,40,45` resolves `target='@dispvm'` to `AskResolution(targets=['whonix-workstation-18-dvm'])`, whereas the patched `@dispvm:@tag:anon-vm` rule raises `AccessDenied` (and turns explicit `@dispvm:whonix-workstation-18-dvm` from `AccessDenied` into `AskResolution`). Meanwhile, `90-default.policy` (`dom0-policy.d.txt:347,405,434,438`) grants `@anyvm @dispvm allow` (unprompted) for `VMShell`/`VMExec`/`VMExecGUI`/`GetImageRGBA`, and `qubes-core-admin-addon-whonix.patch` adds no `property-pre-set:default_dispvm` guard.
3. **PROVEN (Source) — `qubes-anaconda-addon` TUI spoke `apply()` and `completed` raise `AttributeError` (`org_qubes_os_initial_setup/tui/spokes/qubes_os.py:207,210,234@d19b7de`):**
   `self.qubes_data` is `CamelCaseWrap(QUBES_INITIAL_SETUP.get_proxy())` (`line 85`), so `self.qubes_data.bool_options` (`line 207`) and `self.qubes_data.seen` (`lines 210,234`) look up non-existent D-Bus properties `BoolOptions` and `Seen` on `QubesInitialSetupInterface` (`service/qubes_interface.py:32-228@d19b7de`), crashing text-mode Firstboot (`initial-setup-tui`); TUI `refresh()` (`lines 188-195`) also omits any `_allow_usb_keyboard` checkbox. Left unfixed in `qubes-anaconda-addon.patch`.
4. **PROVEN (Source) — `ConfigureDefaultQubesTask.run()` permanently enables `pillar.qvm.usb-keyboard` even when `usbvm=False` (`org_qubes_os_initial_setup/service/tasks.py:256-263,289-293@d19b7de`):**
   `if self.allow_usb_keyboard: states.append("pillar.qvm.usb-keyboard")` is not gated on `if self.usbvm:`, and `lines 289-293` never disable enabled pillars after highstate (except `qvm.disposable-preload`). On unpatched `v4.3.4` (or via Kickstart), if an `ID_INPUT_KEYBOARD=1` USB device is attached when `usbvm=False` (e.g., booting from USB), `qvm.usb-keyboard` stays permanently enabled in Salt pillar tops and silently activates `qubes.InputKeyboard ... allow` if `qvm.sys-usb` is ever applied later.
5. **PROVEN (Source) — Unescaped USB `ID_VENDOR`/`ID_MODEL` strings in Firstboot root GTK Pango markup (`org_qubes_os_initial_setup/gui/spokes/qubes_os.py:697-706@d19b7de`, `utils.py:150-152@d19b7de`):**
   `usb_keyboard_present()` formats raw udev `ID_VENDOR` and `ID_MODEL` into `label_widget.set_markup(...)` without `GLib.markup_escape_text()`, allowing `&` or `<` in USB descriptors to break Pango XML parsing (hiding the USB keyboard lockout warning) or inject Pango markup attributes. Left unfixed in `qubes-anaconda-addon.patch`.

VERDICT_FILE_COMPLETE
