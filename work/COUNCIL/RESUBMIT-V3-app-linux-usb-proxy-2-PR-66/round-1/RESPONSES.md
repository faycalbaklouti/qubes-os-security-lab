# RESPONSES, round 1 (plan), RESUBMIT-V3-app-linux-usb-proxy-2-PR-66

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra. Code option A and text option T1 chosen, with the changes below.
The text points are carried into FACTS.md and checked again in the body's prose round (item `-body`).

## BLOCKING
1. One fold per run. Accepted. The body gets the bold Testing and verification fold, then plain folds for the stock run,
   the patched run and the unit test. Each fold holds the command and the decisive lines only. The normal-use check
   (`:030101:`) opens each bare-metal run on the proof page, so its decisive line goes into the stock and patched folds.
   Full logs stay on the proof page.
2. Package scope of the bare-metal run. Accepted. FACTS.md now says the RPM was built from tag `v4.3.6` with the same 12
   code lines, and that the patched run also installed rebuilt qubes-core-dom0 and qubes-core-admin-client packages
   with two unrelated fixes. A new addendum page (proof-for-publish/QubesOS__qubes-app-linux-usb-proxy__66-commit-split)
   shows those two diffs and the per-commit unit runs on unpatched upstream core-admin. The fold says the entries were
   written by hand and that attaching a real device was not tested.
3. Disclosure sentence. Accepted in part. The reporter was librootorg (qubes-issues#11339, 4 Dec), so the sentence no
   longer says an AI found the bug. It says what the AI did: it re-checked the report, wrote the fix and test, ran the
   tests and wrote the text, and nothing was checked by hand. "Them" is gone. Rejected: putting the per-step model list
   on the proof page myself. The brief says the pipeline writes that table from the queue item's `models` field before
   the pre-judge and repoints the body's proof link.
4. The short-input change. Accepted. FACTS.md now describes it as: any nonempty interface code that isn't exactly six
   lower-case hex digits is treated as unknown (short, upper-case, over-long, non-hex). It is one visible clause.

## NON-BLOCKING
- Validation location and reuse: agreed, no change.
- Per-interface fallback: agreed, no change.
- Test placement: agreed. The reverted-fix failure and mypy on base and head were already in NOTES.md. They are now on
  the addendum page as well.
- Commit order and base: accepted. "The judge may rebase" was removed from DECISION.md: a rebase would change the tree
  and need a new shape round. The cherry-pick onto 9d4e53d is recorded as a separate check, not as the shipped tree.
- Opening sentence: accepted as guidance for the writer. FACTS.md leads with the symptom.
- "Real devices never produce them": accepted. FACTS.md now says the agent reports six lower-case hex digits per
  interface (udev's `ID_USB_INTERFACES`).
- P: default: accepted. DECISION.md now says "the issue has `P: default`", not that maintainers chose it.
- Revision scope: agreed. An in-place update, no reply (no reviews or comments on the PR).
