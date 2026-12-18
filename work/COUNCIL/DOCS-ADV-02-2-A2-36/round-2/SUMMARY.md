# Council DOCS-ADV-02-2-A2-36, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 36-LOW-qubes-manager-richtext-escaping-and-firewall-editor-fixes.md: openai/gpt-6.3-astra | 18 cuts applied, 0 not found | - | - | 40 s |
| reader 36-LOW-qubes-manager-richtext-escaping-and-firewall-editor-fixes.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 44 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 36-LOW-qubes-manager-richtext-escaping-and-firewall-editor-fixes.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-36/round-2/cut-36-LOW-qubes-manager-richtext-escaping-and-firewall-editor-fixes.md` (18 cuts applied, 0 not found in the text).

### Cuts

- DELETE "Hostile reviews placed all of them below the QSB bar."
- DELETE "They are still worth fixing: a user who saves an unrelated change can give a qube more network access than they chose, with nothing on screen to show it."
- DELETE "| Shown by | Offscreen PyQt6 tests against the source of dom0's `v4.3.25-1` and of `main` |"
- DELETE "| Workaround | Check `qvm-firewall <vm> list` after saving in Qube Settings |"
- REPLACE "This also happened with **Apply** then **OK**, or **Apply** twice, in the same open dialog." WITH "This also happened with **Apply** then **OK** or **Apply** twice without closing the dialog."
- REPLACE "Shortening the duration in the spinbox without editing another rule was ignored." WITH "The editor ignored a shorter spinbox duration unless another rule changed."
- REPLACE "With the fix, expired access is granted again only when the user asks for it." WITH "The fix restores expired access only on request."
- DELETE " instead of rewriting it"
- DELETE ", such as `sys-usb`,"
- REPLACE "The tests found these bugs in `v4.3.25-1`, the version of dom0's `qubes-manager-4.3.25-1.fc41.noarch`." WITH "The affected dom0 package is `qubes-manager-4.3.25-1.fc41.noarch`."
- REPLACE "An `action=accept` rule with `expire=` should appear only when you intentionally asked for temporary full access; a temporary `drop` rule carries `expire=` too." WITH "Only requested temporary full access should show `action=accept` with `expire=`. Temporary `drop` rules also carry `expire=`."
- DELETE "The dialog fixes change `backup.py`, `restore.py`, `qvm_template_gui.py` and `utils.py`, and the firewall fixes change `firewall.py` and `settings.py`."
- REPLACE "On that base, the upstream suite gave 422 passed and 1 skipped before and after the fix. All 80 lab regression tests passed after the fix, and 50 of them failed before." WITH "On that base, 422 upstream tests passed and 1 was skipped both times. Of 80 lab regression tests, 50 failed before the fix and all passed after."
- REPLACE "The reasons for each patch are in the [record of unsent patches of 12 December 2026]" WITH "See the [record of unsent patches of 12 December 2026]"
- REPLACE "To re-run it from a clone of this repository:" WITH "To rerun from a repository clone:"
- DELETE "The firewall editor bugs are MEDIUM."
- REPLACE "On 12 December 2026 the page added the upstream status of each patch, from the [record of unsent patches]" WITH "Upstream status added on 12 December 2026 from the [record of unsent patches]"
- REPLACE "The finding IDs are `F3` and `QM-1` (the re-granted temporary access) and `F5` (the empty address)." WITH "Re-granted temporary access: `F3` and `QM-1`. Empty address: `F5`."

### Reader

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
