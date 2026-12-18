# <a name="qubes-manager-rich-text-escaping-in-backuprestore--template-manager-dialogs-and-qube-settings-firewall-editor-fixes-non-qsb"></a>Qube Settings can re-grant expired full network access, and dom0 dialogs render qube text as rich text

Saving any change in the Firewall tab of Qube Settings can silently give a qube full network access again after its temporary access has expired. It can also turn some restrictive rules into `accept`, or save an empty address that blocks all traffic for the qube. The backup, restore and Template Manager dialogs in dom0 also show error text from other qubes as formatted HTML with clickable links. Until a fix is released, check `qvm-firewall <vm> list` after you save firewall changes in Qube Settings, and don't click links in those dialogs.

None of these is a security vulnerability under the Qubes threat model. The firewall bugs need the dom0 user to edit rules in Qube Settings, and the dialogs show formatting and links from other qubes, but no harm was demonstrated. Hostile reviews placed all of them below the QSB bar. They are still worth fixing: a user who saves an unrelated change can give a qube more network access than they chose, with nothing on screen to show it.

| Status | 18 December 2026 |
|---|---|
| Severity | MEDIUM for the firewall editor, LOW for the dialogs |
| Threat model | Outside the QSB bar: firewall-editor bugs that the dom0 user triggers, and dom0 GUI spoofing |
| Shown by | Offscreen PyQt6 tests against the source of dom0's `v4.3.25-1` and of `main` |
| Upstream | Re-grant on Apply then OK: issue open, no pull request. The rest not sent. |
| Fix | Patches in this repository |
| Workaround | Check `qvm-firewall <vm> list` after saving in Qube Settings |

## <a name="summary-of-verified-defects--fixes"></a>What goes wrong

### Saving re-grants expired full network access

Saving any unrelated firewall change restarted or re-granted temporary full network access (`action=accept expire=...`), even after an earlier grant had expired. This also happened with **Apply** then **OK** or **Apply** twice without closing the dialog. The editor ignored a shorter spinbox duration unless another rule changed.

With the fix, expired access is granted again only when the user asks for it. This audit reported the **Apply** then **OK** case as [qubes-issues#11395][i11395].

### An empty address blocks all traffic

Saving a blank address wrote an empty `dsthost`. `qubes-firewall` rejects it with `EAI_NONAME` / `RuleParseError`, which drops all traffic for that qube. The fix rejects empty addresses in the dialog.

### Some rules are rewritten into `accept`

Editing a qube's rules in Qube Settings rewrote `0.0.0.0/0` or `::/0` into a dual-stack `accept`, because `qubesadmin.firewall.DstHost` drops `/0`. It also rewrote a temporary `action=drop expire=...` into a temporary `action=accept`, and stripped `proto=icmp` from host-scoped ICMP rules.

The fixed Firewall tab marks rulesets containing `/0`, host-scoped `icmp`, empty hosts or temporary `drop` rules as read-only ("modified outside").

### Dialogs show text from other qubes as formatted HTML

Error and description text from a backup source or target qube, such as `sys-usb`, or from the UpdateVM went into `QMessageBox`, which has `openExternalLinks() == True`, and into HTML log views without HTML escaping. So the dialogs rendered `<a href=...>` links, formatting tags and numeric bidi entities (`&#x202e;`).

The fix HTML-escapes the text from qubes and wraps it in explicit rich-text tags, so `&lt;` and entities display literally. dom0 also decodes images in that text with Qt SVG and Qt PDF, which [Advisory 83][a83] describes.

## <a name="am-i-affected--safe-workarounds"></a>Am I affected?

```bash
# In dom0:
rpm -q qubes-manager
qvm-firewall <vm> list
```

The affected dom0 package is `qubes-manager-4.3.25-1.fc41.noarch`.

## Workarounds

Don't click links inside backup, restore or Template Manager error dialogs.

Check `qvm-firewall <vm> list` after saving in Qube Settings. Only requested temporary full access should show `action=accept` with `expire=`. Temporary `drop` rules also carry `expire=`.

 Because `qubesadmin.firewall.DstHost` itself drops `/0` prefixes, `qvm-firewall <vm> add accept dst4=0.0.0.0/0` also saves a plain dual-stack `action=accept`. To allow just one IP family, split `/0` into two `/1` rules: `0.0.0.0/1` and `128.0.0.0/1` for IPv4 only, or `::/1` and `8000::/1` for IPv6 only. Then check with `qvm-firewall <vm> list`.

## Fix and how it was tested

The patches are [`qubes-manager-main.patch`](../../patches/verified/frontiers/qubes-manager-main.patch) and [`qubes-manager-r43.patch`](../../patches/verified/frontiers/qubes-manager-r43.patch). The dialog fixes change `backup.py`, `restore.py`, `qvm_template_gui.py` and `utils.py`, and the firewall fixes change `firewall.py` and `settings.py`.

Offscreen PyQt6 tests ran on upstream `qubes-manager` `v4.3.25-1`, which matches dom0's `qubes-manager-4.3.25-1.fc41.noarch`, and on `origin/main` (`d7d1016`), against stock `qubesadmin`. On both, `40/67` tests failed before the fix and `73/73` passed after it. The 73 are `15` tests from the audit, `52` from the first hostile review and `6` from the second, which open a real `VMSettingsWindow` and press **Apply** then **OK**.

Before and after the fix, the full upstream CI suite had `406` passes on `main` and `389` on `r43`, with `6` pre-existing stub failures on each. `pylint` showed no new messages.

On 8 December 2026 both `main` files were rebased onto `qubes-manager` `main` `55a87fe7ae`. One `restore.py` conflict was resolved by keeping upstream's new error handling. On that base, 422 upstream tests passed and 1 was skipped both times. Of 80 lab regression tests, 50 failed before the fix and all passed after. All four `main` and `release4.3` `qubes-manager` files were also re-authored to `faycalbaklouti <faycalbaklouti@users.noreply.github.com>`, with code trees and patch-ids unchanged on `release4.3`. They passed two further [reviews](#review-records) in offscreen container tests.

## Upstream

| Finding | State on 17 December 2026 |
|---|---|
| Re-grant on Apply then OK | [qubes-issues#11395][i11395] is open, and maintainers labelled it `P: minor`. No pull request: the patch also carries the other fixes and would need splitting first. |
| Empty address, `/0` and temporary `drop` rewrites | Not sent: they need the dom0 user to edit rules in Qube Settings. The `/0` widening comes from `DstHost` in `qubesadmin.firewall`, which the command-line tool shares. |
| Rich-text dialogs | This page's escaping patch was not sent, because no harm was demonstrated. [qubes-manager#488][qm488], the fix for [Advisory 83][a83], shows the text from other qubes as plain text in the same places. It was closed on 15 December 2026 without being merged, with a request for a much shorter description, so no release has it. |

The [record of unsent patches of 12 December 2026](../../docs/not-sent-accounting-2026-12-12.md#3-f-per-patch-status-for-advisories-that-share-a-repository-with-a-submission) has the full reasons.

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

In standalone harnesses and static analysis of `qubes-manager` and the other components below, no tested input from another qube controlled the instruction pointer (`RIP`) or triggered hidden shell or delegate code execution, before or after the fixes (`PC_CONTROLLED = 0`).

<details>
<summary>Scope, proof files and reproduction command</summary>

The proof covers `qrexec` policy, U2F/CTAP, the USB proxy, Split-GPG2 and `gpg-sign`, `fwupd`/`jcat`, `qubes-pciback.sh`, `split-ssh`, the PDF and image converters, `qubes-manager`, opt-in YubiKey PAM (`bin/yk-auth`), and Salt/Ansible/AEM. The proof index files it as Class A1 / Class A2.

`elf_cfg_check.py --assert-zero-indirect-calls` found `0` dynamic indirect calls or jumps across all 11 C boundary functions (`qubes-gpg-signer`, `libjcat`, `input-proxy`, `parse_socket_ident`, `qfile-dom0-unpacker`, `tpm_pcr_extend`). `py_ast_boundary_check.py` scanned 249 Python files (`91,373` LOC) and found `0` `eval`/`exec`/`pickle` and `0` `CFUNCTYPE` callbacks. All 24 shell scripts have `0` `eval` calls.

In the mechanism suite [Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) (`M9`/`M10`), none of the tested Shellshock, `LD_PRELOAD` or GraphicsMagick `msl:`, `ephemeral:` and `-write` inputs had an effect, and neither did the tested `-oProxyCommand=`, `--checkpoint-action=` and Qt/GTK markup-link inputs. `22/22` `pytest` and `8/8` C `pc_guard` suites pass with `PC_CONTROLLED = 0`.

The proof is [`lane-15-qrexec-u2f-gpg2-frontiers.md`](../../verification/pc-control-proofs/proofs/lane-15-qrexec-u2f-gpg2-frontiers.md), with its JSON verdict [`lane-15-qrexec-u2f-gpg2-frontiers.json`](../../verification/pc-control-proofs/verdicts/lane-15-qrexec-u2f-gpg2-frontiers.json). The mechanism matrix `M1`–`M12` is explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-15-qrexec-u2f-gpg2-frontiers/tests/run_test.py
```

</details>

## Corrections to this page

The filename retains the earlier LOW rating to preserve links.

On 12 December 2026 the page added the upstream status of each patch, from the [record of unsent patches](../../docs/not-sent-accounting-2026-12-12.md#3-f-per-patch-status-for-advisories-that-share-a-repository-with-a-submission).

## Review records

<details>
<summary>Finding IDs and the hostile reviews (links)</summary>

The finding IDs are `F3` and `QM-1` (the re-granted temporary access) and `F5` (the empty address).

The audit's own review and two hostile reviews placed the findings below the QSB bar. The hostile reviews are [`03-gemini-hostile-review-qubes-manager.md`](../../verification/verified-patches/frontiers/03-gemini-hostile-review-qubes-manager.md) and [`11-opus-hostile-review-qmgr-and-advisories-32-36.md`](../../verification/verified-patches/frontiers/11-opus-hostile-review-qmgr-and-advisories-32-36.md), which also contributed the **Apply** then **OK** fix. All round-1 and round-2 **Apply** then **OK** edge cases were resolved. A `claude-fable-5-2` review of the first patches was unavailable.

After the rebases of 8 December 2026, the patches passed `claude-fable-5-2` reviews ([`fable-5-2-dec08-rebases-review.md`](../../verification/verified-patches/post-saturation/reviews/fable-5-2-dec08-rebases-review.md) R1–R2, [`fable-5-2-p7-pass2-and-rebases-review.md`](../../verification/verified-patches/post-saturation/reviews/fable-5-2-p7-pass2-and-rebases-review.md) R7–R8) and a `gemini-4-carbon` review ([`gemini-4-carbon-post-saturation-cross-signoff-review.md`](../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-post-saturation-cross-signoff-review.md) R8–R9), in offscreen container tests.

</details>

[i11395]: https://github.com/QubesOS/qubes-issues/issues/11395
[qm488]: https://github.com/QubesOS/qubes-manager/pull/488
[a83]: 83-MEDIUM-qubes-manager-qube-text-images-decoded-in-dom0.md

Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, patch review by Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2, patches by a model the records don't name, text by Claude Opus 5.5, text review by GPT 6.3 Astra.