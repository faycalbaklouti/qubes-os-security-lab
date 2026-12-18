# <a name="qubes-manager-rich-text-escaping-in-backuprestore--template-manager-dialogs-and-qube-settings-firewall-editor-fixes-non-qsb"></a>Qube Settings can re-grant expired full network access, and dom0 dialogs render qube text as rich text

Saving any Firewall tab change in Qube Settings can silently restore expired temporary full network access. It can also turn restrictive rules into `accept` or save an empty address that blocks all traffic for the qube. The backup, restore and Template Manager dialogs in dom0 also show error text from other qubes as formatted HTML with clickable links. Until a fix is released, check `qvm-firewall <vm> list` after you save firewall changes in Qube Settings, and don't click links in those dialogs.

None of these is a security vulnerability under the Qubes threat model. The firewall bugs need the dom0 user to edit rules in Qube Settings, and the dialogs show formatting and links from other qubes, but no harm was demonstrated.  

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

Saving any unrelated firewall change restarted or re-granted temporary full network access (`action=accept expire=...`), even after an earlier grant had expired. This also happened with **Apply** then **OK**, or **Apply** twice, in the same open dialog. Shortening the duration in the spinbox without editing another rule was ignored.

The fix restores expired access only on request. This audit reported the **Apply** then **OK** case as [qubes-issues#11395][i11395].

### An empty address blocks all traffic

Saving a blank address wrote an empty `dsthost`. `qubes-firewall` rejects it with `EAI_NONAME` / `RuleParseError`, which drops all traffic for that qube. The fix rejects empty addresses in the dialog.

### Some rules are rewritten into `accept`

Editing a qube's rules in Qube Settings rewrote `0.0.0.0/0` or `::/0` into a dual-stack `accept`, because `qubesadmin.firewall.DstHost` drops `/0`. It also rewrote a temporary `action=drop expire=...` into a temporary `action=accept`, and stripped `proto=icmp` from host-scoped ICMP rules.

The fixed Firewall tab marks rulesets containing `/0`, host-scoped `icmp`, empty hosts or temporary `drop` rules as read-only ("modified outside") instead of rewriting it.

### Dialogs show text from other qubes as formatted HTML

Error and description text from a backup source or target qube or from the UpdateVM went into `QMessageBox`, which has `openExternalLinks() == True`, and into HTML log views without HTML escaping. So the dialogs rendered `<a href=...>` links, formatting tags and numeric bidi entities (`&#x202e;`).

The fix HTML-escapes qube text and wraps it in explicit rich-text tags so `&lt;` and entities display literally. dom0 also decodes images in that text with Qt SVG and Qt PDF, which [Advisory 83][a83] describes.

## <a name="am-i-affected--safe-workarounds"></a>Am I affected?

```bash
# In dom0:
rpm -q qubes-manager
qvm-firewall <vm> list
```

The tests found these bugs in `v4.3.25-1`, the version of dom0's `qubes-manager-4.3.25-1.fc41.noarch`. 

## Workarounds

Don't click links inside backup, restore or Template Manager error dialogs.

Check `qvm-firewall <vm> list` after saving in Qube Settings, and confirm that `expire=` appears only when you intentionally asked for temporary full access.

 Because `qubesadmin.firewall.DstHost` itself drops `/0` prefixes, `qvm-firewall <vm> add accept dst4=0.0.0.0/0` also saves a plain dual-stack `action=accept`. To allow just one IP family, split `/0` into two `/1` rules: `0.0.0.0/1` and `<public-ip>/1` for IPv4 only, or `::/1` and `8000::/1` for IPv6 only. Then check with `qvm-firewall <vm> list`.

## Fix and how it was tested

The patches are [`qubes-manager-main.patch`](../../patches/verified/frontiers/qubes-manager-main.patch) and [`qubes-manager-r43.patch`](../../patches/verified/frontiers/qubes-manager-r43.patch). The dialog fixes change `backup.py`, `restore.py`, `qvm_template_gui.py` and `utils.py`, and the firewall fixes change `firewall.py` and `settings.py`.

Offscreen PyQt6 tests ran on upstream `qubes-manager` `v4.3.25-1`, which matches dom0's `qubes-manager-4.3.25-1.fc41.noarch`, and on `origin/main` (`d7d1016`), against stock `qubesadmin`. On both, `40/67` tests failed before the fix and `73/73` passed after it. The 73 are `15` tests from the audit, `52` from the first hostile review and `6` from the second, which open a real `VMSettingsWindow` and press **Apply** then **OK**.

Before and after the fix, the full upstream CI suite had `406` passes on `main` and `389` on `r43`, with `6` pre-existing stub failures on each. `pylint` showed no new messages.

On 8 December 2026 both `main` files were rebased onto `qubes-manager` `main` `55a87fe7ae`. One `restore.py` conflict was resolved by keeping upstream's new error handling. Before and after the rebase fix, 422 upstream tests passed and 1 skipped. All 80 lab regression tests passed after the fix; 50 failed before. All four `main` and `release4.3` `qubes-manager` files were also re-authored to `faycalbaklouti <faycalbaklouti@users.noreply.github.com>`, with code trees and patch-ids unchanged on `release4.3`. They passed two further [reviews](#review-records) in offscreen container tests.

## Upstream

| Finding | State on 17 December 2026 |
|---|---|
| Re-grant on Apply then OK | [qubes-issues#11395][i11395] is open, and maintainers labelled it `P: minor`. No pull request: the patch also carries the other fixes and would need splitting first. |
| Empty address, `/0` and temporary `drop` rewrites | Not sent: they need the dom0 user to edit rules in Qube Settings. The `/0` widening comes from `qubesadmin.firewall.DstHost`, which the command-line tool shares. |
| Rich-text dialogs | This page's escaping patch was not sent, because no harm was demonstrated. [qubes-manager#488][qm488], the fix for [Advisory 83][a83], shows the text from other qubes as plain text in the same places. It was closed on 15 December 2026 without being merged, with a request for a much shorter description, so no release has it. |

The reasons for each patch are in the [record of unsent patches of 12 December 2026](../../docs/not-sent-accounting-2026-12-12.md#3-f-per-patch-status-for-advisories-that-share-a-repository-with-a-submission).

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

In standalone harnesses and static analysis of `qubes-manager` and the other components below, no tested input from another qube controlled the instruction pointer (`RIP`) or triggered hidden shell or delegate code execution, before or after the fixes (`PC_CONTROLLED = 0`).

[collapsed: Scope, proof files and reproduction command]

## Corrections to this page

The filename retains the earlier LOW rating to preserve links. The firewall editor bugs are MEDIUM.

On 12 December 2026 the page added the upstream status of each patch, from the [record of unsent patches](../../docs/not-sent-accounting-2026-12-12.md#3-f-per-patch-status-for-advisories-that-share-a-repository-with-a-submission).

## Review records

[collapsed: Finding IDs and the hostile reviews (links)]

[i11395]: https://github.com/QubesOS/qubes-issues/issues/11395
[qm488]: https://github.com/QubesOS/qubes-manager/pull/488
[a83]: 83-MEDIUM-qubes-manager-qube-text-images-decoded-in-dom0.md

Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, patch review by Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2, patches by a model the records don't name, text by Claude Opus 5.5.
