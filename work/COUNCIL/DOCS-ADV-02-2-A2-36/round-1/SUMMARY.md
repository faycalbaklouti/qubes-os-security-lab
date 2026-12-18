# Council DOCS-ADV-02-2-A2-36, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 36-LOW-qubes-manager-richtext-escaping-and-firewall-editor-fixes.md: openai/gpt-6.3-astra | 18 cuts applied, 0 not found | - | - | 42 s |
| reader 36-LOW-qubes-manager-richtext-escaping-and-firewall-editor-fixes.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 36-LOW-qubes-manager-richtext-escaping-and-firewall-editor-fixes.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-36/round-1/cut-36-LOW-qubes-manager-richtext-escaping-and-firewall-editor-fixes.md` (18 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Saving any change in the Firewall tab of Qube Settings can silently give a qube full network access again after its temporary access has expired." WITH "Saving any Firewall tab change in Qube Settings can silently restore expired temporary full network access."
- REPLACE "It can also turn some restricting rules into `accept`, or save an empty address that blocks all of the qube's traffic." WITH "It can also turn restrictive rules into `accept` or save an empty address that blocks all traffic for the qube."
- DELETE "Hostile reviews placed all of them below the QSB bar."
- DELETE "They are still worth fixing: a user who saves an unrelated change can give a qube more network access than they chose, with nothing on screen to show it."
- REPLACE "This also happened across **Apply** followed by **OK**, or **Apply** twice, while the dialog stayed open." WITH "This also happened with **Apply** then **OK**, or **Apply** twice, in the same open dialog."
- REPLACE "With the fix, an expired deadline is never granted again unless the user asks for it." WITH "The fix restores expired access only on request."
- REPLACE "Saving a rule with an empty address field wrote an empty `dsthost`." WITH "Saving a blank address wrote an empty `dsthost`."
- REPLACE "With the fix, the Firewall tab marks a ruleset that contains" WITH "The fixed Firewall tab marks rulesets containing"
- DELETE ", such as `sys-usb`,"
- REPLACE "The fix HTML-escapes the text from qubes and wraps it in explicit rich-text tags, so `&lt;` and entities show literally as plain characters." WITH "The fix HTML-escapes qube text and wraps it in explicit rich-text tags so `&lt;` and entities display literally."
- DELETE "After you save in Qube Settings, `expire=` should appear in `qvm-firewall <vm> list` only when you asked for temporary full access."
- DELETE "The `/0` problem affects the command line too."
- REPLACE "To allow all of IPv4 without IPv6, or the other way round, split `/0` into two `/1` rules:" WITH "To allow just one IP family, split `/0` into two `/1` rules:"
- REPLACE "The full upstream CI suite was unchanged: on `main`, `406` passed with `6` pre-existing stub failures, and on `r43`, `389` passed with `6` pre-existing stub failures, the same before and after." WITH "Before and after the fix, the full upstream CI suite had `406` passes on `main` and `389` on `r43`, with `6` pre-existing stub failures on each."
- REPLACE "There the upstream suite gives 422 passed and 1 skipped before and after, and 80 of 80 lab regression tests pass after the fix, against 50 failing before." WITH "Before and after the rebase fix, 422 upstream tests passed and 1 skipped. All 80 lab regression tests passed after the fix; 50 failed before."
- REPLACE "They passed two further reviews in offscreen container tests, listed under [Review records](#review-records)." WITH "They passed two further [reviews](#review-records) in offscreen container tests."
- REPLACE "A separate check asked whether untrusted input from other qubes could take control of the instruction pointer (`RIP`) or trigger hidden shell or delegate code execution in the components it covered, `qubes-manager` among them. No tested input did, before or after the fixes (`PC_CONTROLLED = 0`). The check used standalone harnesses and static analysis." WITH "In standalone harnesses and static analysis of `qubes-manager` and the other components below, no tested input from another qube controlled the instruction pointer (`RIP`) or triggered hidden shell or delegate code execution, before or after the fixes (`PC_CONTROLLED = 0`)."
- REPLACE "The file name still says LOW from an earlier rating, so that links keep working. The firewall-editor items are rated MEDIUM." WITH "The filename retains the earlier LOW rating to preserve links. The firewall editor bugs are MEDIUM."

### Reader

1. This advisory covers two problems in Qubes Manager: saving firewall settings can change which traffic a qube may send, and dom0 dialogs can interpret text from other qubes as HTML. It describes local patches and workarounds. Neither fix has shipped upstream.

2. A user editing a qube's firewall in Qube Settings can accidentally restore expired full network access, widen restrictive rules or block all traffic. Users running backups, restoring qubes or managing templates can see misleading formatting and clickable links supplied by another qube. The tests reproduced these problems on `v4.3.25-1` and `main`.

3. The patches require an explicit request to renew expired access, reject blank addresses and make rules the editor can't preserve read-only. They also escape text from other qubes so the dialogs display it literally.

4. Making unsupported rules read-only prevents the editor from silently changing their meaning. Escaping text keeps Qt from interpreting it as markup. The text doesn't explain why the dialog patch uses explicit rich-text tags instead of plain text, especially given the alternative mentioned under Upstream.

5. I'd check whether shortening an existing grant now works without another edit, and whether **Apply** followed by **OK** leaves the original expiry intact. I'd also ask how users should distinguish legitimate temporary `drop` rules from unintended grants when checking `expire=`, and how to repair an existing empty address once the editor becomes read-only. I'd want to see the final patches tested in a live dom0 session and understand which test results apply to each current patch.

6. I would have skimmed or skipped these sentences:

   - “The dialog fixes change `backup.py`, `restore.py`, `qvm_template_gui.py` and `utils.py`, and the firewall fixes change `firewall.py` and `settings.py`.”
   - “The 73 are `15` tests from the audit, `52` from the first hostile review and `6` from the second, which open a real `VMSettingsWindow` and press **Apply** then **OK**.”
   - “On 8 December 2026 both `main` files were rebased onto `qubes-manager` `main` `55a87fe7ae`.”
   - “One `restore.py` conflict was resolved by keeping upstream's new error handling.”
   - “All four `main` and `release4.3` `qubes-manager` files were also re-authored to `faycalbaklouti <faycalbaklouti@users.noreply.github.com>`, with code trees and patch-ids unchanged on `release4.3`.”
   - “They passed two further [reviews](#review-records) in offscreen container tests.”
   - “In standalone harnesses and static analysis of `qubes-manager` and the other components below, no tested input from another qube controlled the instruction pointer (`RIP`) or triggered hidden shell or delegate code execution, before or after the fixes (`PC_CONTROLLED = 0`).”
   - “On 12 December 2026 the page added the upstream status of each patch, from the [record of unsent patches](../../docs/not-sent-accounting-2026-12-12.md#3-f-per-patch-status-for-advisories-that-share-a-repository-with-a-submission).”
   - “Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, patch review by Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2, patches by a model the records don't name, text by Claude Opus 5.5.”

7. Yes, but there is no collapsed “Testing and verification” section here. I read the visible “Fix and how it was tested” section because I wanted to know whether the tests exercised the actual settings dialog and whether anyone verified the saved firewall policy on a running Qubes system. The text establishes the former with offscreen tests, but not the latter.
