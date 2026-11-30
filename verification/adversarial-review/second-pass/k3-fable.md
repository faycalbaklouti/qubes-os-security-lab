# K3 hostile review (fable lane): firstboot USB keyboard choice, Whonix/Kicksecure tags, template switch

- Lane: k3-fable, independent review, 2026-11-30. The live Qubes VM was not touched. Everything below is source reading plus scratch runs on the lab host in `/srv/qubes-lab/runs/2026-11-30-hostile2/scratch/k3-fable/`.
- Claims reviewed: DOM0-REM-01, XSW-04, DOM0-BOM-01, as published in `advisories/01-in-qubes-threat-model-qsb/03-HIGH-firstboot-usb-keyboard-ignored-whonix-kicksecure-and-u2f-policy.md` (items 1 and 2), `patches/qubes-anaconda-addon.patch` and `patches/qubes-core-admin-addon-whonix.patch`.
- Bottom line: DOM0-REM-01 is a real installer bug, but it is rated too high and was never shown live. XSW-04 and DOM0-BOM-01 can only be reached through a dom0 administrator's own actions or an unsupported setup; they are hardening items, not security bulletins. The Whonix patch has regressions and does not apply to the installed 4.3.7.

## (a) Verdict table

| Claim | Defect at HEAD (Y/N/PARTIAL, file:line@sha) | Installed tag affected | Attacker & preconditions | Common install? | Published evidence level | Patch verdict | Verdict | Severity | One-line reason |
|---|---|---|---|---|---|---|---|---|---|
| DOM0-REM-01 | Y - org_qubes_os_initial_setup/gui/spokes/qubes_os.py:722-775@d19b7de: apply() never reads the keyboard checkbox (the widget appears only at :540 creation and :695 refresh) | Yes - 4.3.4-1 = v4.3.4 = d19b7de, the same commit as HEAD and the version on the R4.3.2 install media; every tag since v4.1.10 has it (the checkbox was added in Jan 2023) | No attacker can trigger the bug. It needs a USB keyboard-class device seen at first boot and the user unticking the box. After that, whoever can plug a keyboard-like USB device into the unlocked machine, or already controls sys-usb, can type into dom0 with no prompt | Minority: machines with a non-USB keyboard plus a USB keyboard-class device attached at first boot, and only users who untick the box | HARNESS - apply() cut out with ast and run on fake widgets. No live part: the lab was installed with first boot disabled and has no USB controller; its policy says deny | The write-back line is right (pre-fix fails, post-fix passes, re-run here). Not minimal (unrelated disp_preload hunk), adds a lock-out hazard when sys-usb is unticked and later re-ticked, and repairs nothing on installed systems | DOWNGRADE (HIGH to MEDIUM; 01 only with live proof) | MEDIUM | Real installer bug (checkbox never read back since 2023), but harness-only proof; needs a USB keyboard at first boot, a user opt-out and USB access. |
| XSW-04 | PARTIAL - both early returns exist (qubeswhonix/__init__.py:184-185@cc2b368, qubeskicksecure/__init__.py:35-38@a889f19) but stock templates never carry both features | Code present: whonix 4.3.7-1 = v4.3.7 a844012 (:184-185), kicksecure 4.3.2-1 = v4.3.2 06817cb (:35-38) | Needs one template carrying both features: a dom0 admin sets it by hand, or root inside a Whonix template asks for the kicksecure feature, or a template is morphed into Whonix (the Whonix developers decline to support that path). The other direction needs a dom0 admin moving a Whonix qube onto a Kicksecure template | No. Stock Whonix templates ask only for whonix-gw or whonix-ws; the Kicksecure template is optional and not on the install media | HARNESS - test_w7 with dictionary-based fake features. No live run | Hunk 4/4 does what it says (re-run here). It also strips hand-added sdwdate-gui-server and anon-gateway tags from Kicksecure qubes; the patch file fails the upstream pylint job and does not apply to v4.3.7 | MOVE-OUT-OF-QSB (to 02-outside-threat-model-worth-fixing) | LOW | Stock templates never carry both features; reaching it takes a dom0 admin action or an unsupported morph, and Tor routing (net qube) stays intact. |
| DOM0-BOM-01 | Y (behaviour as described) - qubeswhonix/__init__.py:277-287@cc2b368: the template-change handler only re-tags and never calls set_ws_netvm or set_ws_dispvm | Yes - 4.3.7-1 = v4.3.7 a844012 (:277-283, same body) | None. Only a dom0 admin (or a qube already given admin rights) can change a template; that admin must then leave the net qube on clearnet and use the qube as if it were anonymous | The code is in every install with Whonix, but the trigger is a deliberate admin action, not a default state | SOURCE - no test touches this hunk, no packet capture, no saved live artefact | Hunks 2/4 and 3/4 switch the net qube to sys-whonix (re-run here) but ship no test and override the user's net qube on every template change; with hunk 1/4 a Workstation behind a VPN qube that uses sys-whonix no longer starts unless an override feature is set, although Whonix's wiki describes that Workstation-VPN-Gateway chain | MOVE-OUT-OF-QSB (to 02-outside-threat-model-worth-fixing) | LOW | Only a dom0 admin changing a template triggers it; a missing safe default, not an attack path; the net qube stays visible and editable. |

Evidence levels: LIVE-E2E = effect seen on the live lab; LIVE-PARTIAL = only a precondition seen live; HARNESS = test with fake objects; SOURCE = reading only.

### Versions read

| Component | Lab dom0 (inventory) | R4.3.2 install media | Tag commit | Upstream HEAD read |
|---|---|---|---|---|
| qubes-anaconda-addon | 4.3.4-1 | 4.3.4-1 | v4.3.4 = d19b7de | d19b7de (same commit) |
| qubes-mgmt-salt-dom0-virtual-machines | 4.3.19-1 | 4.3.18-1 | v4.3.19 = 823040c, v4.3.18 = 20dfecc | e0836d5 (4.4.0); keyboard policy text is the same in all three |
| qubes-core-admin-addon-whonix | 4.3.7-1 | 4.3.7-1 | v4.3.7 = a844012 | cc2b368 (4.4.0) |
| qubes-core-admin-addon-kicksecure | 4.3.2-1 | 4.3.2-1 | v4.3.2 = 06817cb | a889f19 |

Templates on the install media: fedora-44-xfce, debian-13-xfce, whonix-gateway-18, whonix-workstation-18. There is no Kicksecure template on it.

## (b) Per-claim notes

### DOM0-REM-01 - first boot ignores the "USB keyboard" checkbox

- Claim: where first boot detects a USB keyboard, the box "Automatically accept USB keyboard" is pre-ticked; unticking it is ignored, and dom0 ends up accepting keystrokes from sys-usb without asking.
- Decisive lines (d19b7de is HEAD, the installed 4.3.4 and the version on the R4.3.2 media):
  - `service/qubes.py:116@d19b7de`: `self._allow_usb_keyboard = bool(self.usb_keyboards_detected)`
  - `gui/spokes/qubes_os.py:695@d19b7de`: `self.choice_allow_usb_keyboard.set_selected(self.qubes_data.allow_usb_keyboard)`
  - `gui/spokes/qubes_os.py:754-756@d19b7de`: apply() stores `usbvm`, `usbvm_with_netvm` and `allow_usb_mouse`; no keyboard line follows. `execute()` is `pass`. `git grep choice_allow_usb_keyboard` finds only :540 and :695.
  - `service/tasks.py:262-263@d19b7de`: `if self.allow_usb_keyboard:` then `states.append("pillar.qvm.usb-keyboard")`
  - `qvm/sys-usb.sls:109-110,121@e0836d5`: `{% set keyboard_action = 'allow' %}` then `qubes.InputKeyboard * {{ ... }} dom0 {{ keyboard_action }}`; `qvm/hide-usb-from-dom0.sls:20-25,33-37@e0836d5` swaps `rd.qubes.hide_all_usb` for `usbcore.authorized_default=0`.
- Holds: the bug, the resulting `allow` line and the kernel option swap. The write-back was missing from the day the checkbox was added (commit 5574ba8, 2023-01-25), so every 4.2 and 4.3 installer behaves this way, in both directions (ticking the box when nothing was detected is ignored too).
- Does not hold: the HIGH rating; "How It Was Proven: live dom0 RPM/policy inspection" (the lab was installed with `firstboot --disable`, has no USB controller, and its policy file says `deny`); the device list (YubiKey, receivers, docks) is plausible, but nobody checked which devices report `ID_INPUT_KEYBOARD=1`.
- Threat model: inside. sys-usb is untrusted, and the Qubes documentation says a qube holding the keyboard "will effectively have control over your system" (doc.qubes-os.org, Device handling security). Insecure default configurations have had bulletins before (QSB-045, QSB-047). But the bug only weakens the setup of users who opted out, and an attacker still needs USB access to an unlocked machine or control of sys-usb.
- Patch: the added line is correct. The second hunk (disp_preload in refresh()) is unrelated. New hazard: untick sys-usb, leave the screen, come back and re-tick it, and the keyboard box is now silently empty although a USB keyboard was detected (result: `deny` plus hidden controllers, so a machine with only a USB keyboard cannot type its disk passphrase). The test runs a cut-out function on fake widgets. Installed systems are not repaired.
- Verdict: DOWNGRADE to MEDIUM. Keep it in folder 01 only after the live first-boot run below shows `allow` before and `deny` after; until then park it in folder 02, labelled as an installer bug.

### XSW-04 - the Whonix and Kicksecure extensions both step aside

- Claim: when a qube has both the `kicksecure` and a `whonix-*` feature, neither extension tags it, so `anon-vm` is missing; and a Whonix qube moved to a Kicksecure template keeps a stale `anon-vm` tag ("a clearnet VM tagged as anonymous").
- Decisive lines:
  - `qubeswhonix/__init__.py:184-185@cc2b368` (same lines in installed v4.3.7 a844012): `if vm.features.check_with_template("kicksecure", None):` then `return`
  - `qubeskicksecure/__init__.py:35-38@a889f19` (same in installed v4.3.2 06817cb): `if vm.features.check_with_template("whonix-gw", None) or vm.features.check_with_template("whonix-ws", None):` then `return`
  - `qubeswhonix/__init__.py:216-219@cc2b368`: new qubes on a `whonix-ws` template still get `set_ws_netvm()` and `set_ws_dispvm()`; the early return only skips the tags.
  - Guest side (upstream packaging, fetched today): `kicksecure-base-files` ships `/etc/qubes/post-install.d/30-kicksecure.sh` (`qvm-features-request kicksecure=1`); `whonix-base-files` declares `Provides: kicksecure-base-files` and `Replaces: kicksecure-base-files`; `qubes-whonix` asks only for `whonix-gw=1` or `whonix-ws=1`. A stock Whonix template never asks for `kicksecure`.
- Holds: both early returns exist, and my harness reproduces both effects on HEAD and on v4.3.7 (probe T2: no tags at all; T3: stale tag).
- Does not hold: (1) "clearnet VM": after the switch the net qube is still sys-whonix (T3); it becomes clearnet only if the admin also changes the net qube, and doing that in Qube Settings or Qube Manager shows the existing leak warning. (2) "bypassing 80-whonix.policy" needs a template with both features, which no stock install has; the Whonix lead developer calls morphing into Whonix unsupported (forums.whonix.org thread 19607). (3) The cited line `:188` is from the patched file; at HEAD the check is at :184.
- Who can reach it: a dom0 admin (sets features or switches templates), a user doing an unsupported morph, or root inside a Whonix template (which already controls every qube built on it).
- Effect when reached: without `anon-vm`, `qubes.GetDate` is allowed (`inventory/dom0-policy.d.txt:340-341`) and OpenInVM/OpenURL/StartApp to other qubes fall from `deny` to `ask`; Tor routing is unchanged. A stale `anon-vm` only applies stricter rules and makes the qube selectable as an `ask` target.
- Patch (hunk 4/4): the logic is fine for both directions. Side effects: a Kicksecure qube loses hand-added `sdwdate-gui-server` and `anon-gateway` tags at every qubesd start (T6), and the hunk adds an 81-column line that the upstream lint job rejects.
- Verdict: MOVE-OUT-OF-QSB to `02-outside-threat-model-worth-fixing`, LOW. Rare or unsupported configuration, admin-initiated, harness-only.

### DOM0-BOM-01 - switching an existing qube to the Whonix-Workstation template keeps its old net qube

- Claim: changing an existing qube's template to `whonix-workstation-18` tags it `anon-vm` but leaves its net qube (for example sys-firewall) and default disposable unchanged, with no warning. Published as HIGH, "Tier 1 (In Threat Model)".
- Decisive lines:
  - `qubeswhonix/__init__.py:277-287@cc2b368` (installed v4.3.7 a844012: :277-283): the handler for `property-set:template`; its whole body is `self.apply_tags_and_features(vm)`.
  - `qubeswhonix/__init__.py:216-219,234-237@cc2b368`: `on_domain_add` (new qubes) and the feature-set handler call `set_ws_netvm()` and `set_ws_dispvm()`; the template-change handler does not.
  - `qubesmanager/settings.py:586-589,879-902@d7d1016`: the "your IP address will be leaked" warning is wired to net-qube changes only, not to template changes.
  - `whonix-firewall test-output/new/workstation-default.nft@989ce72`: after rejecting non-TCP traffic, `add rule inet filter output counter accept`. A Workstation on a clearnet net qube can open direct TCP connections.
- Holds: the behaviour (probe T4 on HEAD and on v4.3.7: tags added, net qube stays sys-firewall, default disposable stays default-dvm), and that direct TCP from such a qube would leave in the clear.
- Does not hold: "In Threat Model" and HIGH. No untrusted party can change a template; it takes the dom0 admin, who then also has to overlook the net qube shown on the same settings tab. Whonix's own tools are expected to fail visibly without a gateway (time sync and Tor Browser use the gateway's Tor ports); this was not tested. The advertised "6/6 tests" contain no test of this hunk, and nothing was captured live.
- Upstream context: the handler was added on purpose (37845bf, 2026-02-24, for qubes-issues #10645, whose reproduction steps are exactly "change the AppVM's template to whonix-workstation-18"), and upstream chose to re-tag only. Upstream has been moving towards keeping the user's choice: commit c70b357 (2025-09-18) is titled "Respect initial property if it references Whonix".
- Patch (hunks 2/4 and 3/4): sets sys-whonix on the switch as intended. But it does so on every template change, including a routine 17-to-18 upgrade, overriding a net qube the user chose (T5b); and hunk 1/4 refuses to start a Workstation behind a VPN qube that itself uses sys-whonix (T5a), a setup the Whonix wiki documents as "Separate VPN-Gateway". It should act only when the old template was not a Whonix one.
- Verdict: MOVE-OUT-OF-QSB to `02-outside-threat-model-worth-fixing`, LOW. A missing safe default on an admin action; worth proposing upstream as hardening.

## Questions settled

### DOM0-REM-01: from the checkbox to the policy line

1. `utils.py:132-153@d19b7de`, `usb_keyboard_present()`: every input device with the udev property `ID_INPUT_KEYBOARD=1` that hangs off USB, except devices on controllers named in `rd.qubes.dom0_usb=`.
2. `service/qubes.py:112,116`: the list is stored and `_allow_usb_keyboard = bool(list)`. A kickstart line `allow_usb_keyboard true` or `false` in `%addon org_qubes_os_initial_setup` overrides it (`service/qubes.py:181-183`).
3. `gui/spokes/qubes_os.py:695`, refresh(): ticks the box from that value; `:696-709` shows the list of detected keyboards with the text "If you disable the option above, they will not function in Qubes."
4. `gui/spokes/qubes_os.py:722-775`, apply(): never reads the box. There is no other reader: execute() is `pass` (:827-835), initialize() only calls its parent (:641-651), the glade file has a single `on_back_clicked` handler, and the text-mode screen has no keyboard option.
5. `service/qubes.py:243` hands the unchanged value to `ConfigureDefaultQubesTask`; `service/tasks.py:262-263` enables the pillar `qvm.usb-keyboard` (`qvm:sys-usb:keyboard-action: allow`). Pillars are not switched off afterwards (`tasks.py:289-293` disables the states and only the disposable-preload pillar).
6. `qvm/sys-usb.sls:107-113,116-123` writes `/etc/qubes/policy.d/50-config-input.policy`; `:38-40` adds autostart priority for sys-usb; `qvm/hide-usb-from-dom0.sls` picks the kernel option.

| USB keyboard detected at first boot | What the user does with the box | Policy today | Policy with the fix |
|---|---|---|---|
| yes (box pre-ticked) | leaves it ticked | `qubes.InputKeyboard * sys-usb dom0 allow` | `allow` |
| yes (box pre-ticked) | unticks it | `allow` (the bug) | `deny` |
| no (box empty) | leaves it empty | `deny` | `deny` |
| no (box empty) | ticks it | `deny` (the USB keyboard will not work) | `allow` |

First boot never writes `ask`; that needs a hand-written pillar. With `allow` the kernel line gets `usbcore.authorized_default=0`, otherwise `rd.qubes.hide_all_usb`. The mouse stays `ask`, the tablet `deny`.

When is the box pre-ticked, and how common is that on laptops? Whenever step 1 finds a device. That is always the case on desktops with a USB keyboard (those users need the box). On a laptop with a built-in non-USB keyboard it takes an extra device that presents a full keyboard: an external USB keyboard (directly or through a dock), a wireless keyboard receiver, or a security key in keyboard (one-time-password) mode. A bare hub or dock does not qualify. No such hardware was available to this lane, so the share of affected installs is UNVERIFIED; it is a minority, and within it only users who untick the box are affected.

### XSW-04 and DOM0-BOM-01: which realistic configuration?

- Both features on one qube: not in any stock install (see the packaging lines above and the media list). It can be reached by `qvm-features <template> kicksecure 1` in dom0, by installing Whonix packages into a Kicksecure template (unsupported), or by root in a Whonix template calling `qvm-features-request kicksecure=1`. Policy effect: new qubes from that template lack `anon-vm` and `sdwdate-gui-client`, so `qubes.GetDate` is allowed and OpenInVM/OpenURL/StartApp to non-Whonix qubes ask instead of deny. Net qube and default disposable are still the Whonix ones.
- Switching between them: a dom0 admin moves a Whonix qube onto the optional `kicksecure-18` community template. Result: a stale `anon-vm` tag, net qube still sys-whonix. The opposite move (any qube onto a Whonix template) is the DOM0-BOM-01 case: tags are added, the net qube is left alone.

## What this lane ran (scratch on the lab host)

1. Both patch files are byte-identical to `git format-patch origin/main..fix/security-hardening` of their repositories.
2. Anaconda patch: `git apply --check` passes on d19b7de. Published test on d19b7de plus the test file: `1 failed` ("allow_usb_keyboard stayed True despite user unchecking!"). On dcb20ba: `1 passed`.
3. `render_sysusb.py` renders the real `sys-usb.sls` and `hide-usb-from-dom0.sls` with jinja2. Pillar on: `qubes.InputKeyboard * sys-usb dom0 allow` and `usbcore.authorized_default=0`. Pillar off: `deny` and `rd.qubes.hide_all_usb` (the same text as the live lab's policy snapshot).
4. `sim_firstboot.py` drives the real `QubesChoiceBase`/`QubesButtonChoice` classes and the real `refresh()`/`apply()` bodies with a fake Gtk button:

```
pre-fix   F1 user unticks keyboard box            -> allow_usb_keyboard=True  -> InputKeyboard allow
pre-fix   F2 no USB kbd detected, user ticks box  -> allow_usb_keyboard=False -> InputKeyboard deny
pre-fix   F4 user unticks sys-usb                 -> no sys-usb created, keyboard pillar still ENABLED
post-fix  F1 user unticks keyboard box            -> allow_usb_keyboard=False -> InputKeyboard deny
post-fix  F5 untick sys-usb, leave, return, re-tick sys-usb -> keyboard box silently empty -> InputKeyboard deny
```

5. Whonix patch: applies to cc2b368; `git apply --check` fails on the installed tag v4.3.7 (four hunks rejected). Published suite with core-admin afb1946 and core-qrexec 662cbf0 on the path: post-fix `6 passed`, pre-fix `6 failed`. With the repository's own stubs (`PYTHONPATH=.:test-packages`): collection error `No module named 'qubes.exc'`.
6. Upstream CI job `PYTHONPATH=test-packages python3 -m pylint qubeswhonix` (pylint 4.1.5): HEAD scores `10.00/10`, exit 0; the fix branch exits 18 (`E0401`, `E0611`, `E1101` and eight `C0301`, among them :188 from hunk 4/4 and :300 from hunk 3/4).
7. `probe_xsw04_bom01.py` uses the real `qubes.features.Features` class and the real Whonix and Kicksecure extensions with fake qubes. HEAD cc2b368 and the installed v4.3.7 print the same:

```
T1 new qube on stock whonix-ws template:            tags=[anon-vm, sdwdate-gui-client]  netvm=sys-whonix
T2 new qube on template with kicksecure+whonix-ws:  tags=[]                             netvm=sys-whonix
T3 whonix-ws qube switched to kicksecure template:  tags=[anon-vm, sdwdate-gui-client]  netvm=sys-whonix
T4 fedora qube switched to whonix-ws template:      tags=[anon-vm, sdwdate-gui-client]  netvm=sys-firewall default_dispvm=default-dvm
T6 kicksecure qube with hand-added server tags:     tags kept
```

   Fix branch 446c543:

```
T2 tags=[anon-vm, sdwdate-gui-client]    T3 tags=[sdwdate-gui-client]    T4 netvm=sys-whonix default_dispvm=whonix-workstation-18-dvm
T5a start of a whonix-ws qube behind a VPN qube that uses sys-whonix: REFUSED (QubesValueError)
T5b the same qube after a template upgrade 17 -> 18: netvm silently changed from the VPN qube to sys-whonix
T6 hand-added sdwdate-gui-server and anon-gateway tags on a kicksecure qube: removed
```

8. Lab facts read from files, without VM access: `vm/oem/ks.cfg` has `firstboot --disable` and disables the initial-setup services; the QEMU command line of the lab VM has no USB controller or USB keyboard; `inventory/dom0-policy.d.txt:22` reads `qubes.InputKeyboard * sys-usb dom0 deny`; `isoinfo` lists `qubes-anaconda-addon-4.3.4-1.fc41.noarch.rpm` on the R4.3.2 ISO.
9. Read-only trees: no worktree was added (only `git archive`), and `git status` of every repository read is unchanged. The scratch directory keeps the three scripts and the extracted trees for re-runs.

## PoC recipes for the live lab

None of these was executed by this lane (another lane owns the live VM). Each one names a yes/no observable.

### Recipe 1 - DOM0-REM-01 (needs a throwaway VM, not the shared lab VM)

Why a separate VM: the shared lab VM never ran the graphical first boot and has no USB controller. The bug lives in the "QUBES OS" screen of Initial Setup.

Host, new VM with the default PS/2 keyboard plus one emulated USB keyboard (the "laptop keyboard plus one USB keyboard-class device" case):

```
D=/srv/qubes-lab/runs/2026-11-30-hostile2/scratch
qemu-img create -f qcow2 $D/k3-firstboot.qcow2 80G
qemu-system-x86_64 -name k3-firstboot -machine q35,kernel-irqchip=split,accel=kvm -cpu host,+vmx -smp 8 -m 16384 \
  -device intel-iommu,intremap=on,caching-mode=on \
  -device virtio-scsi-pci,id=scsi0 \
  -drive file=$D/k3-firstboot.qcow2,format=qcow2,if=none,id=hd0 -device scsi-hd,bus=scsi0.0,drive=hd0,bootindex=1 \
  -drive file=/srv/qubes-lab/iso/Qubes-R4.3.2-x86_64.iso,media=cdrom,readonly=on,if=none,id=cd0 -device scsi-cd,bus=scsi0.0,drive=cd0,bootindex=2 \
  -netdev user,id=net0 -device e1000e,netdev=net0 \
  -device qemu-xhci,id=xhci -device usb-kbd,bus=xhci.0 \
  -vnc 127.0.0.1:2 -qmp unix:$D/k3-qmp.sock,server=on,wait=off
```

1. Install with the defaults over VNC and create the user in the installer. When the installer offers "Reboot", power the VM off and keep a copy: `cp $D/k3-firstboot.qcow2 $D/k3-installed.qcow2`.
2. Start the VM again. In Initial Setup open "QUBES OS". Expected in both runs: the line "Automatically accept USB keyboard (discouraged if non-USB keyboard is available)" is already ticked and an INFO box names the QEMU USB keyboard.
3. Untick that line, leave "Use a qube to hold all USB controllers" ticked, press Done, then Finish Configuration. (If sys-usb cannot start in the nested VM, setup may end with an error after the settings were written; the files below are still valid.)
4. In a dom0 terminal:

```
cat /etc/qubes/policy.d/50-config-input.policy
grep -o -E 'usbcore.authorized_default=0|rd.qubes.hide_all_usb' /etc/default/grub
sudo qubesctl top.enabled pillar=True | grep -q usb-keyboard && echo PILLAR-ENABLED || echo pillar-not-enabled
```

   - Before the fix: `qubes.InputKeyboard * sys-usb dom0 allow`, `usbcore.authorized_default=0`, `PILLAR-ENABLED`.
   - After the fix: `qubes.InputKeyboard * sys-usb dom0 deny`, `rd.qubes.hide_all_usb`, `pillar-not-enabled`.
5. Real effect, only if sys-usb runs and owns the USB controller (`qvm-ls sys-usb`, `qvm-pci ls | grep -i usb`): keep a dom0 terminal focused with `cat > /tmp/k3-typed.txt`, then press keys on the emulated USB keyboard from the host and read the log in dom0:

```
printf '%s\n' '{"execute":"qmp_capabilities"}' \
  '{"execute":"human-monitor-command","arguments":{"command-line":"sendkey k"}}' \
  '{"execute":"human-monitor-command","arguments":{"command-line":"sendkey 3"}}' | socat - UNIX-CONNECT:$D/k3-qmp.sock
sudo journalctl -b --no-pager | grep 'qubes.InputKeyboard' | tail -3      # in dom0
```

   - Before the fix: `k3` appears in the dom0 terminal without any prompt, and the journal shows the call from sys-usb to dom0 as allowed.
   - After the fix: nothing appears, and the journal shows the call as denied.
   - QEMU sends `sendkey` to the keyboard the guest activated last; confirm the key reached sys-usb with `qvm-run -p -u root sys-usb 'grep -i -A4 "USB Keyboard" /proc/bus/input/devices'`.
6. Fixed run: copy `k3-installed.qcow2` back, boot the ISO, choose Troubleshooting, then "Rescue a Qubes OS system" (mount under /mnt/sysimage), and apply the one-line fix before the first boot (the same sed line made the published test pass in scratch):

```
chroot /mnt/sysimage
sed -i 's/^\( *\)self\.qubes_data\.allow_usb_mouse = .*$/&\n\1self.qubes_data.allow_usb_keyboard = self.choice_allow_usb_keyboard.get_selected()/' \
  /usr/share/anaconda/addons/org_qubes_os_initial_setup/gui/spokes/qubes_os.py
grep -n 'qubes_data.allow_usb_keyboard = ' /usr/share/anaconda/addons/org_qubes_os_initial_setup/gui/spokes/qubes_os.py
```

   Then repeat steps 2 to 5.

### Recipe 2 - XSW-04 (shared lab dom0, throwaway objects, nothing is booted)

```
# direction 1: one template with both features
qvm-create --class TemplateVM --label black k3-tpl-both
qvm-features k3-tpl-both whonix-ws 1
qvm-features k3-tpl-both kicksecure 1
qvm-create --class AppVM --template k3-tpl-both --label red k3-anon-both
qvm-tags k3-anon-both list | grep -c -x anon-vm      # before the fix: 0    after: 1
qvm-prefs k3-anon-both netvm                         # same in both runs: sys-whonix on a standard install, empty on the lab (its default net qube is unset)
qrexec-policy-graph --source k3-anon-both --service qubes.GetDate   # before: an edge to dom0    after: no edge

# direction 2: a Whonix qube moved to a Kicksecure-flagged template
qvm-create --class TemplateVM --label black k3-tpl-ks
qvm-features k3-tpl-ks kicksecure 1
qvm-create --class AppVM --template whonix-workstation-18 --label red k3-switch
qvm-prefs k3-switch template k3-tpl-ks
qvm-tags k3-switch list | grep -c -x anon-vm         # before the fix: 1 (stale)    after: 0
qvm-prefs k3-switch netvm                            # not changed by the switch in either run: the qube does not become clearnet

# clean up
qvm-remove -f k3-anon-both k3-switch && qvm-remove -f k3-tpl-both k3-tpl-ks
```

"After the fix" means: a 4.3.7 backport of hunk 4/4 in the installed `qubeswhonix/__init__.py` (`rpm -ql qubes-core-admin-addon-whonix | grep __init__.py`) and `sudo systemctl restart qubesd`. The published patch file does not apply to 4.3.7 as it is. Restarting qubesd disturbs the other lane, so agree on a time first.

### Recipe 3 - DOM0-BOM-01 (shared lab dom0, one throwaway qube, real packets)

```
qvm-create --class AppVM --template fedora-44-xfce --label red k3-bom01
qvm-prefs k3-bom01 netvm sys-firewall
qvm-prefs k3-bom01 template whonix-workstation-18
qvm-tags k3-bom01 list | grep -x anon-vm      # present in both runs
qvm-prefs k3-bom01 netvm                      # before the fix: sys-firewall    after: sys-whonix
qvm-prefs k3-bom01 default_dispvm             # before: unchanged    after: the Whonix disposable template, if the qube had a non-Whonix one (on the lab it is unset and stays unset)
```

Packet check, two dom0 terminals:

```
# terminal 1: watch the uplink side in sys-net for a direct connection to 1.1.1.1:80
qvm-run -p -u root sys-net 'timeout 25 tcpdump -ni any -c 1 "dst host 1.1.1.1 and tcp dst port 80"; echo tcpdump_rc=$?'
# terminal 2: open a plain TCP connection from the switched qube (no Tor wrapper involved)
qvm-run -p k3-bom01 'timeout 15 bash -c "exec 3<>/dev/tcp/1.1.1.1/80 && printf \"HEAD / HTTP/1.0\r\n\r\n\" >&3 && head -n1 <&3"'
```

- Before the fix: terminal 1 prints one captured packet to 1.1.1.1 port 80 and `tcpdump_rc=0` (the connection left in the clear).
- After the fix: terminal 1 captures nothing and prints `tcpdump_rc=124` (the connection went through Tor).
- Clean up: `qvm-shutdown --wait k3-bom01; qvm-remove -f k3-bom01`.

Even a positive result here shows what an administrator's own template change leads to. It does not show an attack, so it does not change the folder verdict.

## New issues noticed

1. PROVEN (scratch): `patches/qubes-core-admin-addon-whonix.patch` does not apply to the installed tag v4.3.7. The tracker presents it as the fix for Qubes 4.3.2 users; they would need a backport.
2. PROVEN (scratch): the same patch makes the upstream lint job fail (exit 18) and cannot even be imported with the repository's own test stubs, because hunk 1/4 adds `import qubes.exc` without a stub.
3. PROVEN (harness): with the patch a Whonix-Workstation behind a VPN qube that uses sys-whonix no longer starts, and any template change silently rewires it to sys-whonix. The override feature is named `whonix-allow-clearnet-netvm`, which is misleading for a chain that still ends in Tor.
4. PROVEN (harness): with the patch a Kicksecure-based qube loses hand-added `sdwdate-gui-server` and `anon-gateway` tags at every qubesd start. Whether anybody relies on such tags is UNVERIFIED.
5. PROVEN (harness): the anaconda patch adds the lock-out hazard described under DOM0-REM-01 (untick sys-usb, leave, return, re-tick). A guard such as "write the keyboard choice back only while the box is sensitive" avoids it.
6. PROVEN (source): no regression test exercises the DOM0-BOM-01 hunk (`on_property_set_template`), which breaks the repository's own rule of a failing-then-passing test per patch.
7. PROVEN (source): the first-boot bug works in both directions and dates from 2023-01-25 (5574ba8, first tag v4.1.10), so R4.2 installers are affected as well. The advisory mentions neither.
8. PROVEN (source), live effect UNVERIFIED: the published workaround for DOM0-REM-01 (edit the policy line by hand) is incomplete. The pillar `qvm.usb-keyboard` stays enabled, so the next `sudo qubesctl state.sls qvm.sys-usb` or highstate writes `allow` again, and the kernel line keeps `usbcore.authorized_default=0`. A complete version, only for machines with a working non-USB keyboard: `sudo qubesctl top.disable qvm.usb-keyboard pillar=True`, then `sudo qubesctl state.sls qvm.sys-usb`, then check the policy file and `/etc/default/grub`. Global Config edits the same file (`qubes_config/global_config/usb_devices.py:107@61f1abe`).
9. PROVEN (source), consequence UNVERIFIED: unticking "Use a qube to hold all USB controllers" at first boot still leaves the keyboard pillar enabled (F4 above), so creating sys-usb later with `qubesctl state.sls qvm.sys-usb` writes `allow` without asking.
10. UNVERIFIED: text-mode first boot. `tui/spokes/qubes_os.py:207,210,234@d19b7de` use `self.qubes_data.bool_options` and `.seen`, which are not properties of the D-Bus interface (`service/qubes_interface.py:77-228`), so apply() probably raises. Functional only.
11. UNVERIFIED (design note on HEAD, not a finding): any template can give itself `whonix-gw`, `whonix-ws` or `kicksecure` through a feature request (`qubeswhonix/__init__.py:256-268@cc2b368`, `qubeskicksecure/__init__.py:53-61@a889f19`), and its qubes get the matching tags at the next reload. Whether an ordinary template gaining `anon-gateway` for its qubes matters was not analysed.
12. Advisory accuracy: the cited `qubeswhonix/__init__.py:188` is a line of the patched file; the header line "How It Was Proven" and the README row suggest live proof for the whole advisory, while these three claims rest on harness and source only.

VERDICT_FILE_COMPLETE
