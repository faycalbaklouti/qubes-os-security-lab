# Firstboot ignores the USB-keyboard choice; smaller dom0 packaging and policy fixes

> **Second review pass (30 November 2026): moved out of the Qubes threat-model folder.** The firstboot USB-keyboard choice is really ignored (DOM0-REM-01, MEDIUM), but this was not shown on a live first boot. The other items need dom0 administrator actions or non-default setups, or have no security impact (XSW-04, XSW-08, DOM0-REM-02, DOM0-REM-03, DOM0-BOM-01, DOM0-BOM-03). **The U2F policy claim (XSW-07) is retracted:** it is upstream's intended design, and its patch hunk was removed. The "100%" coverage statements in this file are retracted too. Decisions and evidence for each claim: [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md).

> **Corrected 12 Dec: upstream status per patch.** Which fixes on this page went upstream, which are in end-to-end tests, and why the others were not sent: [unsent patches, 12 Dec](../../docs/not-sent-accounting-2026-12-12.md#3-e-qubes-anaconda-addon).

## Status after the second review pass

| | |
|---|---|
| **Severity** | MEDIUM for the firstboot USB keyboard (DOM0-REM-01), rated MEDIUM by both reviewers; the other items LOW or no security impact demonstrated. The first pass rated several of them HIGH. |
| **Qubes threat model** | Outside. The firstboot bug is real but was not shown on a live first boot. XSW-04, DOM0-BOM-01, DOM0-REM-02 and DOM0-REM-03 need a dom0 administrator action or a non-default setup. XSW-08 and DOM0-BOM-03 are styled text with no security impact demonstrated. The U2F policy claim (XSW-07) is retracted. |
| **How it was shown** | Source reading and unit tests. Nothing on this page was shown on a live system. The first pass's "100%" coverage statement is retracted. |
| **Reviews** | Both reviewers ([second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md), rows DOM0-REM-01 to DOM0-REM-03, XSW-04, XSW-07, XSW-08, DOM0-BOM-01 and DOM0-BOM-03). Their verdicts agree on every row except XSW-07, which the Claude lane refuted and Gemini rated LOW; it is retracted. |
| **Fix** | [`qubes-anaconda-addon.patch`](../../patches/qubes-anaconda-addon.patch), [`qubes-core-admin-addon-whonix.patch`](../../patches/qubes-core-admin-addon-whonix.patch) (the same 4 commits are strict-`git am`-verified as [`pass2-unified/…-main`](../../patches/verified/post-saturation/pass2-unified/qubes-core-admin-addon-whonix-main.patch) / [`-r43`](../../patches/verified/post-saturation/pass2-unified/qubes-core-admin-addon-whonix-r43.patch)), [`qubes-desktop-linux-manager.patch`](../../patches/qubes-desktop-linux-manager.patch) (its U2F changes were removed; rebased as commit 1/2 of [`s4 …desktop-linux-manager-main.patch`](../../patches/verified/saturation/s4-dom0-wm-gui/qubes-desktop-linux-manager-main.patch)), [`qubes-mgmt-salt.patch`](../../patches/qubes-mgmt-salt.patch), [`qubes-repo-templates.patch`](../../patches/qubes-repo-templates.patch). The Qubes Manager and Tor patches were withdrawn ([why](../../patches/WITHDRAWN.md)). |
| **Workaround** | [WORKAROUNDS.md, section 14](../WORKAROUNDS.md#14-firstboot-usb-keyboard-and-optional-e-core-isolation) |
| **14 December 2026** | `DOM0-REM-02`: the `qubesctl` fix in [`qubes-mgmt-salt#50`](https://github.com/QubesOS/qubes-mgmt-salt/pull/50), sent for a different case ([qubes-issues#11412](https://github.com/QubesOS/qubes-issues/issues/11412)), gives every run its own management disposable. In the live run, two targets that share their first 21 characters each got their own disposable with the fix, while current `main` fails the second one cleanly with `already exists` ([proof](../../proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/README.md)). |

## First-pass text, superseded, kept for the record

> The text below is the first-pass advisory as published before the second review pass. Its ratings, threat-model placement, proof claims and patch descriptions are out of date. Where it disagrees with the status above, the status above is correct.

### First-pass title: Firstboot USB Keyboard Trust Ignored, Whonix/Kicksecure Tag Bail-Out, U2F Policy Scope & Remaining `dom0` Fixes

| | |
|---|---|
| **Severity** | **HIGH** (`DOM0-REM-01`, `XSW-04`, `XSW-07`) / **MEDIUM-HIGH** (`DOM0-REM-02`, `XSW-08`) / **MEDIUM** (`DOM0-REM-03`) |
| **Qubes Threat-Model Scope** | **In Qubes Threat Model** (`sys-usb` -> `dom0` keystroke injection policy, Whonix `@tag:anon-vm` Tor confinement, `sys-usb` U2F registration scope, Salt per-VM isolation, Tor `.onion` template updates) |
| **How It Was Proven** | 100% line-by-line review of all 11 remaining live-`dom0` SRPM repositories (395 files / 24,609 lines) + live `dom0` RPM/policy inspection + behavioral `pytest` verification |
| **Interacting Packages** | `qubes-anaconda-addon`, `qubes-core-admin-addon-whonix`, `qubes-desktop-linux-manager`, `qubes-mgmt-salt`, `qubes-repo-templates`, `qubes-manager`, `qubes-app-linux-tor` |
| **Verified Fix** | [`patches/qubes-anaconda-addon.patch`](../../patches/qubes-anaconda-addon.patch), [`patches/qubes-core-admin-addon-whonix.patch`](../../patches/qubes-core-admin-addon-whonix.patch), [`patches/qubes-desktop-linux-manager.patch`](../../patches/qubes-desktop-linux-manager.patch), [`patches/qubes-mgmt-salt.patch`](../../patches/qubes-mgmt-salt.patch), [`patches/qubes-repo-templates.patch`](../../patches/qubes-repo-templates.patch), [`patches/qubes-manager.patch` (withdrawn)](../../patches/WITHDRAWN.md), [`patches/qubes-app-linux-tor.patch` (withdrawn)](../../patches/WITHDRAWN.md) |

### Plain-English summary

Completing 100% coverage of every Qubes-owned SRPM installed in `dom0` and auditing cross-package policy interactions uncovered six concrete security defects that affect real Qubes OS 4.3.2 installations:

1. **Firstboot installer silently ignores unchecking "Allow USB keyboard" (`DOM0-REM-01` — HIGH):**
   In `qubes-anaconda-addon` (`org_qubes_os_initial_setup/gui/spokes/qubes_os.py`), `QubesOsSpoke.apply()` saves `allow_usb_mouse` but **completely omits `self.qubes_data.allow_usb_keyboard = self.choice_allow_usb_keyboard.get_selected()`**. On any machine where a USB device advertises `ID_INPUT_KEYBOARD=1` during Firstboot (including YubiKeys, wireless dongles, or USB-C docks on laptops with a built-in PS/2 keyboard), Firstboot pre-selects `allow_usb_keyboard = True` and silently ignores the user unchecking it — installing `qubes.InputKeyboard * sys-usb dom0 allow` (unprompted BadUSB keystroke injection into `dom0`) and replacing `rd.qubes.hide_all_usb` with `usbcore.authorized_default=0`.

2. **Whonix + Kicksecure extensions mutually bail out, suppressing or leaking `@tag:anon-vm` (`XSW-04` — HIGH):**
   `qubes-core-admin-addon-whonix` (`qubeswhonix/__init__.py:188`) returns immediately if `kicksecure` is set, while `qubes-core-admin-addon-kicksecure` (`qubeskicksecure/__init__.py:35`) returns immediately if `whonix-gw` or `whonix-ws` is set. When both features coexist, `@tag:anon-vm` is never added (bypassing `80-whonix.policy`); when an AppVM switches from Whonix to Kicksecure, `whonix` returns before discarding `@tag:anon-vm`, leaving a clearnet VM tagged as anonymous. (Also fixed in `qubes-core-admin-addon-whonix.patch`: template-switch clearnet leak `DOM0-BOM-01`, `KeyError('whonix-ws')` on unmarked `default_dispvm`, and deferring `netvm` switch while an AppVM is running.)

3. **Global Config U2F proxy grants `sys-usb` `@anyvm` `policy.RegisterArgument` and has a typo in `deny_all_policy` (`XSW-07` — HIGH):**
   In `qubes-desktop-linux-manager` (`qubes_config/global_config/usb_devices.py:270, 632-640`), restricting U2F registration to specific qubes still emits `policy.RegisterArgument +u2f.Authenticate sys-usb @anyvm allow target=dom0` (letting compromised `sys-usb` register auth arguments for **any** qube, including `vault`), and disabling U2F writes `policy.RegisterArgument +u2f.Register @anyvm @anyvm deny` (typo — fails to deny `+u2f.Authenticate`).

4. **Untrusted `sys-usb` / `UpdateVM` strings reach `dom0` GTK Pango and Qt RichText markup unescaped (`XSW-08` & `DOM0-BOM-03/05/08` — MEDIUM-HIGH):**
   - `qubes-desktop-linux-manager`: `qui/devices/actionable_widgets.py:553,559` and `qubes_config/global_config/device_attachments.py:742-753` pass untrusted device names/descriptions directly into `Gtk.Label.set_markup()` without `GLib.markup_escape_text()`.
   - `qubes-manager`: `qubesmanager/qvm_template_gui.py` and `qubesmanager/restore.py` render untrusted `TemplateSearch` metadata and backup-restore errors in Qt RichText without `html.escape()`, and `utils.py` used strippable `assert '../'` instead of `ValueError`. (Second review pass: the patch for this was withdrawn because it garbles normal restore messages, the two display claims have no demonstrated security impact, and the `assert` claim was retracted.)

5. **Parallel `qubesctl` Salt runs collide onto one shared `disp-mgmt-*` DispVM for VMs sharing a 21-char prefix (`DOM0-REM-02` — MEDIUM-HIGH):**
   `qubes-mgmt-salt` (`qubessalt/__init__.py:145-148`) truncates `disp-mgmt-<vm.name>` to 31 chars and reuses an existing domain of that name across its 4-worker parallel pool. Two VMs sharing a 21-char prefix (e.g. `whonix-workstation-18` and `whonix-workstation-18-custom`) share one running `disp-mgmt-*` DispVM, grant it simultaneous `qubes.VMRootShell allow user=root` access to both VMs (breaking QSB-045 per-VM isolation), and race over `/srv/pillar/combined.sls`. Fixed with a unique `secrets.token_hex(4)` suffix per run.

6. **Template repository RPM overwrites user Tor `.onion` mirror settings on update (`DOM0-REM-03` — MEDIUM):**
   `qubes-repo-templates` (`rpm_spec/qubes-repo-templates.spec.in:26`) installs `/etc/qubes/repo-templates/qubes-templates.repo` without `%config(noreplace)` (confirmed on live `dom0`), silently reverting Tor `.onion` template repository URLs back to clearnet URLs whenever the package updates.

### Am I affected? (Safe `dom0` self-checks)

```bash
# 1. Check if Firstboot left unprompted USB keyboard access to dom0 enabled:
grep -rn 'qubes.InputKeyboard' /etc/qubes/policy.d/

# 2. Check if Global Config U2F policy has @anyvm RegisterArgument or +u2f.Register typo:
cat /etc/qubes/policy.d/50-config-u2f.policy 2>/dev/null || echo "No 50-config-u2f.policy"

# 3. Check if qubes-templates.repo lacks RPM %config(noreplace):
rpm -q --qf '[%{FILENAMES} flags=%{FILEFLAGS:fflags}\n]' qubes-repo-templates | grep qubes-templates.repo
```

See [`advisories/WORKAROUNDS.md`](../WORKAROUNDS.md) and [`verification/adversarial-review/06-master-adversarial-synthesis.md`](../../verification/adversarial-review/06-master-adversarial-synthesis.md) for step-by-step workarounds and test evidence.

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A1 / Class A2 (`0` indirect calls across 11 C boundary functions, `0` `eval` across 24 shell scripts, `0` dynamic-code sinks across 249 Python files / 91,373 LOC; `PC_CONTROLLED = 0` pre & post)
- **What the proof shows:** In plain English: across `qrexec` policy, U2F/CTAP, USB proxy, Split-GPG2/`gpg-sign`, `fwupd`/`jcat`, `qubes-pciback.sh`, `split-ssh`, PDF/image converters, `qubes-manager`, opt-in YubiKey PAM (`bin/yk-auth`), and Salt/Ansible/AEM, untrusted cross-qube inputs cannot hijack `RIP` or trigger hidden shell/delegate code execution. `elf_cfg_check.py --assert-zero-indirect-calls` verified **`0` dynamic indirect calls/jumps** across all 11 C boundary functions (`qubes-gpg-signer`, `libjcat`, `input-proxy`, `parse_socket_ident`, `qfile-dom0-unpacker`, `tpm_pcr_extend`); `py_ast_boundary_check.py` scanned **249 Python files (`91,373` LOC)** (`0` `eval`/`exec`/`pickle`, `0` `CFUNCTYPE` callbacks); all **24 shell scripts** have **`0` `eval` calls**; and obscure-mechanism suite [Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) (`M9`/`M10`) proved immunity to Shellshock/`LD_PRELOAD`, GraphicsMagick `msl:`/`ephemeral:`/`-write`, `-oProxyCommand=`, `--checkpoint-action=`, and Qt/GTK markup links (`22/22` `pytest` + `8/8` C `pc_guard` suites pass with `PC_CONTROLLED = 0`).
- **Proof artifacts & recorded trace:** [`lane-15-qrexec-u2f-gpg2-frontiers.md`](../../verification/pc-control-proofs/proofs/lane-15-qrexec-u2f-gpg2-frontiers.md) (JSON verdict: [`lane-15-qrexec-u2f-gpg2-frontiers.json`](../../verification/pc-control-proofs/verdicts/lane-15-qrexec-u2f-gpg2-frontiers.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-15-qrexec-u2f-gpg2-frontiers/tests/run_test.py
  ```

