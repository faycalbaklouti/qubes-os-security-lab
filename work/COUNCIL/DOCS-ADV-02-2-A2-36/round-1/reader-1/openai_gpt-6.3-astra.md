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
