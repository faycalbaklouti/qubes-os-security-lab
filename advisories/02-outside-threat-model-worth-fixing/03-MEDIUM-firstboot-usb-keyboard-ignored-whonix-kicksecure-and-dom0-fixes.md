# <a name="firstboot-ignores-the-usb-keyboard-choice-smaller-dom0-packaging-and-policy-fixes"></a>Initial setup ignores the USB-keyboard choice, plus smaller dom0 packaging and policy fixes

Initial setup ignores the "Automatically accept USB keyboard" choice when it detects a USB keyboard: unticking the box has no effect. If you don't use a USB keyboard for dom0, check your policy with [WORKAROUNDS.md, section 14][wa14].

This audit reported the USB-keyboard item upstream as a security issue, and Qubes merged the fix on 16 December 2026. It is in the R4.4 development testing repository. No R4.3 package has it yet. A compromised USB qube can send keystrokes to dom0 without a prompt, on a system where the user declined exactly that during initial setup. The precondition is that initial setup detected a USB keyboard and the user unticked the box.

On 12 December 2026 this was shown in a real Qubes OS 4.3.2 install in a virtual machine. With the box unticked, the stock installer still configured `allow`, and dom0 accepted keyboard input from the USB qube without a prompt ([proof][proof-usb]). The reports are [qubes-issues#11408][i11408] and pull request [qubes-anaconda-addon#30][pr30], both tagged `[sec:mid]` by this audit.

The second review pass had placed this page outside the Qubes threat model on 30 November 2026, because the bug had not been shown on a live first boot. The page stays in this folder so that links to it keep working.

The other items on this page are not security vulnerabilities under the Qubes threat model. They need a dom0 administrator action or a non-default setup, or they have no security impact demonstrated. They are still worth fixing: some silently change something an administrator set, one shows text from a less trusted qube with formatting, and one can stop a Salt run.

| <a name="status-after-the-second-review-pass"></a>Status | 17 December 2026 |
|---|---|
| Severity | MEDIUM for the USB-keyboard item. LOW or no security impact demonstrated for the others. |
| Threat model | Placed outside on 30 November 2026. The report of this audit tags the USB-keyboard item `[sec:mid]`. |
| Shown by | USB keyboard: a Qubes OS 4.3.2 install in a virtual machine. Device names and `qubesctl` names: live runs. The rest: source reading and unit tests. |
| Upstream | USB keyboard: fixed by [anaconda-addon#30][pr30], merged on 16 December 2026, with no R4.3 package yet. Device names: sent, open. The rest not sent. See [Fix](#fix). |
| Workaround | [WORKAROUNDS.md, section 14][wa14] |

## The USB-keyboard choice is ignored

The Qubes OS screen of initial setup saves every option except "Automatically accept USB keyboard". When a USB keyboard was detected, unticking the box has no effect. The `usb-keyboard` setting stays on, so the USB qube (`sys-usb`) may still send keystrokes to dom0. Both reviewers rated this MEDIUM. The checkbox hasn't been read back since 2023, and version 4.3.4 of `qubes-anaconda-addon` still has the bug.

The second review pass could not show it live, because its test system was installed with first boot disabled and no USB keyboard. On 12 December 2026 it was run on a real Qubes OS 4.3.2 install from the official ISO, in a virtual machine with an emulated USB keyboard ([proof][proof-usb]). With the box unticked, the stock package still configured `qubes.InputKeyboard * sys-usb dom0 allow`. After the next boot dom0 accepted keyboard input from `sys-usb` without a prompt. The same install with the fix gave `deny`. Leaving the box ticked still gave `allow`.

Real hardware, a real YubiKey or wireless receiver, and UEFI boot were not tested.

## The other items

### Whonix and Kicksecure tags

Two findings are about the `anon-vm` tag when a qube has both the Whonix and the Kicksecure feature, or when its template is switched. Both reviewers found that the first one needs a dom0 administrator action or an unsupported template change, and that stock templates never carry both features. Only a dom0 administrator changing a template triggers the second one. It is a missing safe default, not an attack path.

### Device names and update text shown with formatting

USB device strings with markup characters reach Gtk `set_markup()` in dom0. The effect is styling or a blank label on text the device already controls. On 12 December 2026, on bare-metal Qubes OS 4.3.2, root in a test qube wrote a USB device entry with a markup name into its own QubesDB, where a USB qube publishes its devices. No physical device was used. The Devices Widget of dom0 showed the name as large red bold "FAKE DOM0" with the official 4.3.26 package, and as plain text with pull request #366 backported to 4.3.26 ([proof][proof366]).

The second item is styled text in one template-manager pane, and the update qube already controls that text. No security impact was demonstrated for either item.

### `qubesctl` management disposables with truncated names

`qubesctl` truncates the name of its management disposable to 31 characters and reuses a qube of that name. Both reviewers found the truncation and reuse real. But default updates never use `disp-mgmt-*`.

On 12 December 2026 a live run on bare metal found no mixed-up Salt run. The default Whonix pair can't collide, because `qubesctl` runs template targets before the other targets. In that pair, `whonix-workstation-18` is a template and `whonix-workstation-18-dvm` its disposable template, an app qube. The run used qubes of the same kinds and name lengths. When one `qubesctl` call targets two app qubes in parallel and their names share their first 21 characters, their management disposables do collide. The second target then fails with `already exists`, and the first one is applied correctly ([proof][proof-t6]).

A different case of the same name reuse is a security issue and has its own report, [qubes-issues#11412][i11412], with the fix [`qubes-mgmt-salt#50`][pr50], both tagged `[sec:mid]` by this audit. That fix gives every run its own management disposable, so it also covers the truncation. In a live run in a virtual machine, two targets that share their first 21 characters each got their own disposable with the fix. The tested `main` revision failed on the second one with `already exists` ([proof](../../proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/README.md)).

### Template repository file reset on update

The template repository package installs its repository file without `%config(noreplace)`. This is a packaging bug. `.onion` repositories only work through a Tor update qube, so traffic stays on Tor after the reset.

## Fix

Which fixes went upstream, and why the others were not sent, is recorded in [unsent patches, 12 Dec](../../docs/not-sent-accounting-2026-12-12.md#3-e-qubes-anaconda-addon).

| Item | Upstream |
|---|---|
| USB-keyboard choice | Fixed: PR [anaconda-addon#30][pr30] was merged on 16 December 2026 and closed [#11408][i11408] |
| Device names as markup | Sent: [#11384][i11384], PR [desktop-linux-manager#366][pr366], `[bug:low]` |
| Update text as markup | Not sent: no security impact demonstrated |
| Whonix and Kicksecure tags | Not sent: every case needs a dom0 user action |
| `qubesctl` disposables | Not sent for this case. Covered by [`mgmt-salt#50`][pr50]. |
| Template repository file | Not sent: packaging only |

The USB-keyboard fix is [`qubes-anaconda-addon.patch`](../../patches/qubes-anaconda-addon.patch).

The Whonix and Kicksecure fixes are in [`qubes-core-admin-addon-whonix.patch`](../../patches/qubes-core-admin-addon-whonix.patch). The same 4 commits are also in [`pass2-unified/…-main`](../../patches/verified/post-saturation/pass2-unified/qubes-core-admin-addon-whonix-main.patch) / [`-r43`](../../patches/verified/post-saturation/pass2-unified/qubes-core-admin-addon-whonix-r43.patch). Those two files are verified with strict `git am`.

The device-name fix is in [`qubes-desktop-linux-manager.patch`](../../patches/qubes-desktop-linux-manager.patch). It was rebased as commit 1/2 of [`s4 …desktop-linux-manager-main.patch`](../../patches/verified/saturation/s4-dom0-wm-gui/qubes-desktop-linux-manager-main.patch).

The other two patches are [`qubes-mgmt-salt.patch`](../../patches/qubes-mgmt-salt.patch) and [`qubes-repo-templates.patch`](../../patches/qubes-repo-templates.patch).

## Workaround

[WORKAROUNDS.md, section 14][wa14] has the check for a USB-keyboard rule left by initial setup, and how to change it if you don't use a USB keyboard for dom0.

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

A separate check asked whether untrusted input from another qube could take over the instruction pointer (`RIP`) of a program, or reach hidden shell or delegate code execution. No tested case did, before or after the fix (`PC_CONTROLLED = 0`). The fold lists the components it covered. Findings in other components were not part of it. The check consists of standalone test harnesses and static analysis of the code and binaries. No live Qubes OS test was run for it.

<details>
<summary>What the check covered, the proof files and the command to re-run it</summary>

The check covers `qrexec` policy, U2F/CTAP, the USB proxy, Split-GPG2 and `gpg-sign`, `fwupd`/`jcat`, `qubes-pciback.sh`, `split-ssh`, the PDF and image converters, `qubes-manager`, opt-in YubiKey PAM (`bin/yk-auth`), and Salt/Ansible/AEM.

`elf_cfg_check.py --assert-zero-indirect-calls` found `0` dynamic indirect calls or jumps across all 11 C boundary functions (`qubes-gpg-signer`, `libjcat`, `input-proxy`, `parse_socket_ident`, `qfile-dom0-unpacker`, `tpm_pcr_extend`).

`py_ast_boundary_check.py` scanned 249 Python files (`91,373` LOC). It found `0` `eval`/`exec`/`pickle` and `0` `CFUNCTYPE` callbacks. All 24 shell scripts have `0` `eval` calls.

In the mechanism suite `M9`/`M10` ([Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md)), none of the tested Shellshock, `LD_PRELOAD` or GraphicsMagick `msl:`, `ephemeral:` and `-write` inputs had an effect. Neither did the tested `-oProxyCommand=`, `--checkpoint-action=` and Qt/GTK markup-link inputs.

`22/22` `pytest` and `8/8` C `pc_guard` suites pass with `PC_CONTROLLED = 0`.

The proof index files this result as Class A1 / Class A2. It counts `0` indirect calls across 11 C boundary functions, `0` `eval` across 24 shell scripts and `0` dynamic-code sinks across 249 Python files / 91,373 LOC, with `PC_CONTROLLED = 0` before and after the fix.

The proof is [`lane-15-qrexec-u2f-gpg2-frontiers.md`](../../verification/pc-control-proofs/proofs/lane-15-qrexec-u2f-gpg2-frontiers.md), with its [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-15-qrexec-u2f-gpg2-frontiers.json). The classes and the mechanism matrix `M1` to `M12` are explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-15-qrexec-u2f-gpg2-frontiers/tests/run_test.py
```

</details>

On this page the check covered `qubes-manager` and the `qubesctl` Salt code. The other components of this page were not part of it.

## Corrections to this page

| Date | Correction |
|---|---|
| 30 November 2026 | The second review pass moved this page out of the Qubes threat-model folder. The first pass had rated several items HIGH. |
| 30 November 2026 | The U2F policy claim is retracted. It is the intended design upstream: `u2f.Authenticate` only flows from a qube to `sys-usb`. The `deny_all` typo changes nothing, because `90-default.policy` already denies. Its patch hunk was removed from `qubes-desktop-linux-manager.patch`. |
| 30 November 2026 | The "100%" coverage statements of the first pass are retracted. |
| 30 November 2026 | The Qube Manager and Tor patches were withdrawn ([why](../../patches/WITHDRAWN.md)). |
| 12 December 2026 | The upstream status per patch was added. |
| 14 December 2026 | The page still said that nothing on it was shown on a live system. That is out of date for the USB-keyboard item since the live install of 12 December, and is corrected above. The `qubesctl` note about `qubes-mgmt-salt#50` was added. |
| 15 December 2026 | The page said that all items other than the USB keyboard rest on source reading and unit tests, and that colliding `qubesctl` names can mix up Salt runs. Live bare-metal runs of 12 December had shown the device-name item, and the `qubesctl` run found nothing mixed up. |

## Review records

<details>
<summary>Second-pass ledger rows and who rated what (links)</summary>

Both reviewers covered every item. The rows of the [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md) are DOM0-REM-01 (USB keyboard), XSW-04 and DOM0-BOM-01 (Whonix and Kicksecure tags), XSW-08 and DOM0-BOM-03 (formatting), DOM0-REM-02 (`qubesctl`), DOM0-REM-03 (repository file) and XSW-07 (U2F policy).

Their verdicts agree on every row except XSW-07, which the Claude reviewer refuted and Gemini rated LOW. It is retracted.

</details>

## First-pass text, superseded, kept for the record

<details>
<summary>The advisory as first published, before the second review pass. Its ratings, threat-model placement, proof claims and patch descriptions are out of date. Where it disagrees with the page above, the page above is correct.</summary>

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

</details>

[wa14]: ../WORKAROUNDS.md#14-firstboot-usb-keyboard-and-optional-e-core-isolation
[proof-usb]: ../../proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/README.md
[i11408]: https://github.com/QubesOS/qubes-issues/issues/11408
[pr30]: https://github.com/QubesOS/qubes-anaconda-addon/pull/30
[i11384]: https://github.com/QubesOS/qubes-issues/issues/11384
[pr366]: https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366
[pr50]: https://github.com/QubesOS/qubes-mgmt-salt/pull/50
[i11412]: https://github.com/QubesOS/qubes-issues/issues/11412
[proof366]: ../../proofs/QubesOS__qubes-desktop-linux-manager__366/README.md
[proof-t6]: ../../proofs/t6-live__mgmt-salt-disp-mgmt-name-collision/README.md

Models used: review by Claude Fable 5.2 and Gemini 4 Carbon, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
