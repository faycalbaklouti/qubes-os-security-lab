1. Qube Settings can silently restore expired network access or change the meaning of firewall rules when saving them. Several dom0 dialogs also interpret text supplied by other qubes as HTML. The advisory describes both problems, workarounds and patches that haven't shipped.

2. Users of `qubes-manager-4.3.25-1.fc41.noarch` can unintentionally grant full network access, widen restrictive rules or block all traffic when editing firewall settings. Users of backup, restore and Template Manager can see misleading formatting and clickable links supplied by other qubes. No security impact from those links was demonstrated.

3. The patches require an explicit request to restore expired access, reject blank addresses and make rulesets the editor can't faithfully represent read-only. They also escape text from other qubes so that HTML markup and entities appear literally.

4. The editor can't safely save certain rules without changing their meaning. Making those rulesets read-only avoids silently weakening the policy. Escaping text prevents Qt from interpreting untrusted content as formatting. Why the dialog fix uses explicit rich-text tags rather than plain text is not stated.

5. I'd check whether the firewall fixes preserve the original expiration time across repeated saves, whether users can still shorten a grant, and whether ordinary rules remain editable. I'd also ask for a live dom0 test, since the reported GUI tests ran offscreen. Before merging the advisory, I'd check whether the workaround for `/0` was tested with both IP families.

6. I would have skimmed these sentences:

   - “The 73 are `15` tests from the audit, `52` from the first hostile review and `6` from the second, which open a real `VMSettingsWindow` and press **Apply** then **OK**.”
   - “On 8 December 2026 both `main` files were rebased onto `qubes-manager` `main` `55a87fe7ae`.”
   - “One `restore.py` conflict was resolved by keeping upstream's new error handling.”
   - “All four `main` and `release4.3` `qubes-manager` files were also re-authored to `faycalbaklouti <faycalbaklouti@users.noreply.github.com>`, with code trees and patch-ids unchanged on `release4.3`.”
   - “They passed two further [reviews](#review-records) in offscreen container tests.”
   - “In standalone harnesses and static analysis of `qubes-manager` and the other components below, no tested input from another qube controlled the instruction pointer (`RIP`) or triggered hidden shell or delegate code execution, before or after the fixes (`PC_CONTROLLED = 0`).”
   - “Upstream status added on 12 December 2026 from the [record of unsent patches](../../docs/not-sent-accounting-2026-12-12.md#3-f-per-patch-status-for-advisories-that-share-a-repository-with-a-submission).”

7. Yes. I'd want to see whether the tests checked the saved firewall policy as well as the dialog state. There is no collapsed “Testing and verification” section in this rendering. “Fix and how it was tested” is already visible.
